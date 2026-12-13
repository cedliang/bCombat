"""Validate single-worker decision timings. Keep frame data nested in each mission."""
from collections import Counter, defaultdict
from datetime import datetime
from math import ceil, isfinite
from pathlib import Path
from statistics import mean, median
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from records import read
from reliability.check import BASE, ledger

PHASES = ("cover_situation", "cover_held", "cover_pool", "cover_evaluate")
CHILDREN = ("cover_eval_outdoor", "cover_find_defilade", "cover_path_term", "cover_spot_engage_stance",
            "is_hard_occluded", "cover_anchor", "cover_plan", "can_move_to_cover", "close_cover_probe",
            "cover_pos_clear", "cover_destination_protected", "cover_score", "cover_is_occupied")
WORK = ("placed", "ready", "explicit", "finalists", "priced", "checked", "fight", "rays", "poses", "motion")


def q(xs, fraction):
    return sorted(xs)[ceil(len(xs)*fraction) - 1]


def quiet(x):
    assert x["busy"] <= .10 and x["load_start"] <= 2 and x["max_slots"] == 1, x["worker"]


def single(rows, key):
    row, = [r for r in rows if r[0] == key]
    return row[1:]


def check_sites(rows, scene, n, objects):
    before, after = [[r[1:] for r in rows if r[0] == key] for key in ("before", "after")]
    assert len(before) == len(after) == n
    names = set()
    for i, (a, b) in enumerate(zip(before, after)):
        assert a[0] == b[0] == i and a[1] == b[1]
        for actor in a[1]:
            assert actor[0] not in names and actor[1:] == [2, True, True, True]
            names.add(actor[0])
        assert a[2] <= .15 and a[3] > 19 and a[4] >= 3.9
        assert (a[5] is False) == (scene in ("shelter", "fight")), (scene, a)
        assert a[8] == ("fight" if scene == "fight" else "evade") and a[9] == "ready", a
        assert a[10:15] == ["knowledge", objects, True, False, ""], a
        for site in (a,b):
            assert site[15] == ("YELLOW" if scene == "fight" else "BLUE"), site
            assert site[17] and site[18] <= .2, site
        if scene not in ("runner","dense"):
            assert b[4] >= 3.9 and b[12:15] == [True,False,""], b
            if scene.startswith("m"):
                assert b[9] == "ready" and b[6] == a[6], (a,b)
            assert b[2] <= .2 and b[5] == a[5] and b[8] == a[8] and b[10:12] == a[10:12], (a,b)
    return before, after


def setup(path):
    path = Path(path)
    obs, = ledger(path.with_suffix(".jsonl"))
    quiet(obs)
    meta, rows = read(path)
    assert meta["topic"] == "performance" and meta["baseline"] == BASE and obs["ref"] == meta["checkout"]
    assert obs["tests"] == obs["passed"] == ["test_probe"] and not obs["failed"]
    mode, case, window, cycles, hc = meta["params"]
    assert mode == "detail" and not hc and rows[0][-1] == ["true", "true", "true", "true", "-1", "[]"]
    text = path.read_text()
    assert '[BCR CONFIG] ["Arma 3","Arma3",222,154089,"Stable",true,"Linux","x64"' in text
    assert 'danger.fsm | [3,20,0,261124] | 1.25' in text
    assert "debugEnable=true debugChat=false debugLevels=[0] filePatching=false" in text
    scene, size, meter, pace = case.split("_")
    size = int(size)
    objects = int(scene[1:]) if scene.startswith("m") else (16 if scene == "dense" else int(scene != "open"))
    wall = "Land_CncWall4_F" if scene == "fight" else "Land_Stone_8m_F"
    single(rows, "roster")
    config = single(rows, "config")
    assert config == [2*size, 2*size, wall, objects, size*objects, size*objects, -1, 3,
                      [40,25], 4, 4, 3, 4, 6, True, 1.5, True, 1], config
    solve = scene.startswith("m")
    if solve:
        assert single(rows, "comparison") == [True,False]
        control = single(rows, "control")
        assert control == [False,[[-1,[]]]*size], control
    dispatch = []
    if scene == "dense":
        dispatch = [r[1:] for r in rows if r[0] == "dispatch"]
        assert [x[0] for x in dispatch] == list(range(size))
        for i, enabled, attempt, log, claim, moving in dispatch:
            assert enabled and len(log) <= 10 and all(len(entry) == 6 for entry in log)
    before, after = check_sites(rows, scene, size, objects)
    clock, = single(rows, "clock")
    steps, low, high, span, crossed = clock
    assert 0 < steps <= 3000 and 0 < low <= high <= span + .001 and crossed == 0, clock
    labels, = single(rows, "meters")
    registered = PHASES + CHILDREN if meter == "deep" else PHASES if meter in ("counts", "split") else ()
    assert labels == ["bcombat_fnc_" + name for name in registered], labels
    return obs,meta,rows,before,after,dispatch,clock,registered


def mission(path):
    path = Path(path)
    obs, meta, rows, before, after, dispatch, clock, registered = setup(path)
    mode, case, window, cycles, hc = meta["params"]
    scene, size, meter, pace = case.split("_")
    assert pace in ("sync", "spread"), "Use pacing.py for clock diagnostics"
    size = int(size)
    solve = scene.startswith("m")
    objects = int(scene[1:]) if solve else (16 if scene == "dense" else int(scene != "open"))
    first, start, total, (last, stop, elapsed), slow, shots, actors, scheduled = single(rows, "run")
    assert not scheduled and actors == size*2 and shots == 0 and 0 < elapsed <= window*1000 and stop > start
    assert last - first == total == 4*cycles
    frames = [r[1:] for r in rows if r[0] == "frame"]
    bare = [r[1:] for r in rows if r[0] == "bare"]
    assert len(rows) == 6 + 2*solve + len(dispatch) + 2*size + len(frames) + len(bare)
    assert len(frames) == (0 if meter == "bare" else total)
    if frames:
        assert frames[0][1:3] == [start,0]
        ticks = [r[1] for r in frames] + [stop]
        assert all(a < b for a,b in zip(ticks,ticks[1:]))
    starts = [r[2] for r in frames] + [elapsed]
    work = Counter()
    outcomes = Counter()
    counts = Counter()
    ms = Counter()
    durations = []
    active = []
    intervals = []
    passive = []
    data = []
    def expected(i):
        if pace == "spread":
            return size//4
        return size if i % 4 == 0 else 0
    for i, (frame, tick, offset, delta, batch, out, numbers, costs, detail, extra) in enumerate(frames):
        assert first+i == frame and not extra and len(out) == expected(i)
        assert isfinite(delta) and delta > 0 and start <= tick <= stop and batch >= 0
        interval = starts[i+1] - offset
        assert interval > 0 and batch <= interval + .1, (i, batch, interval)
        intervals.append(interval)
        if not out:
            assert not batch and not (numbers or costs or detail)
            passive.append(interval)
            continue
        active.append(interval)
        durations.append(batch)
        outcomes.update(out)
        assert len(detail) == len(WORK) and len(numbers) == len(costs) == len(registered)
        assert all(isinstance(v, int) and v >= 0 for v in numbers + detail)
        assert all(isfinite(v) and v >= 0 for v in costs) and sum(costs[:4]) <= batch + .001
        if meter not in ("split", "deep"):
            assert not any(costs)
        if registered:
            snap, held, pools, ranks = numbers[:4]
            placed, ready, explicit, candidates, prices, checks, fight, rays, poses, motion = detail
            assert 0 <= pools <= ranks <= held <= snap <= len(out)
            assert placed == snap and max(ready, motion, explicit) <= snap
            if scene == "runner":
                if i < 4:
                    assert motion == snap == len(out), (i, detail)
            elif scene == "dense":
                if i < 4:
                    assert motion == explicit == 0 and snap == len(out), (i, detail)
            else:
                assert motion == explicit == 0, (i, detail)
            assert prices <= 4*ranks and checks <= 4*ranks and fight <= ranks
            assert candidates <= min(16, objects)*pools
            if scene.startswith("m"):
                assert len(out) == snap == held == ready == pools == ranks
            if meter == "deep":
                assert numbers[4] == min(16, objects)*pools
                assert numbers[6:8] == [prices, checks]
                assert prices <= rays <= 6*prices and checks <= poses <= 2*checks
        else:
            assert not any(detail)
        counts.update(dict(zip(registered, numbers)))
        ms.update(dict(zip(registered, costs)))
        work.update(dict(zip(WORK, detail)))
        data.append(dict(i=i, ms=batch, interval=interval, out=out, counts=numbers, cost=costs, work=detail))
    if meter == "bare":
        assert [i for i, _ in bare] == [i for i in range(total) if expected(i)]
        for i, out in bare:
            assert len(out) == expected(i)
            outcomes.update(out)
    else:
        assert not bare and len(durations) == (cycles if pace == "sync" else total)
        assert slow == sum(x > 40 for x in durations)
    events = size * cycles
    assert sum(outcomes.values()) == events
    if meter == "idle":
        assert outcomes == {"idle": events}
    stats = dict(file=path.stem, case=case, run=obs["run"], worker=obs, overlay=meta["overlays"], cycles=cycles,
                 events=events, time=stop-start, wall=elapsed, frames=total, width=size, scene=scene, meter=meter,
                 clock=clock, fps=1000*total/elapsed, outcomes=outcomes, counters=counts, phases=ms, work=work,
                 before=before, after=after, dispatch=dispatch, data=data, intervals=intervals, active=active, passive=passive)
    if durations:
        stats.update(cost=sum(durations), per=sum(durations)/events, busy=mean(durations), middle=median(durations),
                     p95=q(durations,.95), peak=max(durations), rest=sum(durations)-sum(ms[h] for h in PHASES))
    return stats


def dispatch_summary(r):
    """Report the first cycle separately so a rare peak survives percentile summaries."""
    initial = [d for d in r["data"] if d["i"] < 4]
    later = [d for d in r["data"] if d["i"] >= 4]
    print("initial ms, interval, outcomes", [(d["ms"],d["interval"],d["out"]) for d in initial])
    if later:
        print("max later ms", max(d["ms"] for d in later))
    if r["counters"]:
        print("initial pools and ms", sum(d["counts"][2] for d in initial), sum(d["cost"][2] for d in initial))
    for (i,enabled,attempt,log,claim,moving), actor in zip(r["dispatch"],r["after"]):
        print("actor",i,"exposed",actor[5],"claim",claim,"moving",moving,"halt retry time",attempt,"owner",log)


def brief(r):
    print(r["file"], r["run"], r["case"], r["events"], dict(r["outcomes"]),
          "wall/fps", round(r["wall"]), round(r["fps"], 2), "clock", r["clock"])
    if r["data"]:
        print("ms event, busy mean/median/p95/max", *(round(r[k], 4) for k in ("per","busy","middle","p95","peak")),
              "wall p50/p95/max", *(round(q(r["intervals"],p),3) for p in (.50,.95,1)))
    if r["counters"]:
        print("calls", list(r["counters"].values()), "ms", [round(x,3) for x in r["phases"].values()])
        print("observations", dict(r["work"]))
    if r["dispatch"]:
        dispatch_summary(r)


def groups(runs):
    seen = set()
    by_case = defaultdict(list)
    order = sorted(runs, key=lambda x: x["worker"]["start"])
    for prev, curr in zip(order,order[1:]):
        assert datetime.fromisoformat(prev["worker"]["end"]) <= datetime.fromisoformat(curr["worker"]["start"])
    for r in order:
        assert r["run"] not in seen
        seen.add(r["run"])
        by_case[r["case"]].append(r)
    for case, group in sorted(by_case.items()):
        assert len({r["overlay"] for r in group}) == 1, "Separate workload lengths and fixture versions"
        print(case, len(group), "IDs", *[r["run"] for r in group])
        def report(label, metric):
            xs = [metric(r) for r in group]
            print(label, "min median max", *(round(x,4) for x in (min(xs),median(xs),max(xs))))
        print("outcomes", [dict(r["outcomes"]) for r in group])
        report("fps",lambda r: r["fps"])
        if not group[0]["data"]:
            continue
        for field in ("per","busy","middle","p95","peak"):
            report(field, lambda r: r[field])
        report("first batch ms", lambda r: r["data"][0]["ms"])
        report("frame interval p95", lambda r: q(r["intervals"],.95))
        report("frame interval max", lambda r: max(r["intervals"]))
        if group[0]["passive"]:
            report("busy minus adjacent quiet ms", lambda r: mean(r["active"])-mean(r["passive"]))
        if not group[0]["counters"]:
            continue
        print("work totals", [dict(r["work"]) for r in group])
        timed = group[0]["meter"] in ("split","deep")
        for key in group[0]["counters"]:
            report(key+" calls/event", lambda r: r["counters"][key]/r["events"])
            if timed:
                report(key+" ms/event", lambda r: r["phases"][key]/r["events"])
        if timed:
            report("remainder ms/event", lambda r: r["rest"]/r["events"])


if __name__ == "__main__":
    if not __debug__ or len(sys.argv) < 2:
        sys.exit("Use python3 measure.py [--groups] LOG.rpt ... with assertions enabled.")
    if sys.argv[1] == "--groups":
        groups([mission(f) for f in sys.argv[2:]])
    else:
        for f in sys.argv[1:]:
            brief(mission(f))
