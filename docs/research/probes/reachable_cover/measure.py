"""Rebuild per-assignment measurements from raw logs, without pooling failed missions."""
import argparse
from collections import Counter, defaultdict
import csv
from hashlib import sha256
import json
from math import dist, hypot
from pathlib import Path
from statistics import mean, median

from evidence import read, require, one


def first(seq, condition=lambda x: True):
    return next((item for item in seq if condition(item)), None)


def kept(samples, goal):
    """Historical definition. The *start* of a sufficiently long span must be by ten."""
    if not goal:
        return 0, None
    since, best, onset = None, 0, None
    for s in samples:
        if not all(s[12:14]):
            break
        if s[8] or dist(s[3][:2], goal[:2]) > 2.2:
            since = None
        elif since is not None:
            span = round(s[2]-since, 3)
            best = max(best, span)
            if onset is None and span >= 1:
                onset = since
        elif s[2] <= 10:
            since = s[2]
    return best, onset


def paused(samples, begin, stop):
    if begin is None:
        return None
    window = [s for s in samples if begin-.001 <= s[2] <= begin+8 and s[2] < stop]
    longest = 0
    for i, a in enumerate(window):
        for s in window[i:]:
            if (s[6] != "STAND" or s[10] or not s[8] or s[11] != a[11] or s[4] > .5
                    or dist(a[3][:2], s[3][:2]) > .4 or abs((s[5]-a[5]+180) % 360-180) > 20):
                break
            longest = max(longest, s[2]-a[2])
    return round(longest, 3)


def track(meta, data, lane):
    clock = one(data, "clock")
    zero = clock[1]
    rows = [x for x in data if x[0] not in ("clock", "tick") and x[1] == lane]
    groups = defaultdict(list)
    for r in rows:
        groups[r[0]].append(r)
    setup = one(rows, "lane")
    pair, arm, model, along, offset, facing, angle, *extra = setup[2]
    finish = one(rows, "finish")
    samples = groups["sample"]
    actions = groups["owner"]
    choices = groups["choose"]
    probes = groups["probe"]
    initial = first(probes, lambda p: p[3] == 2)
    goal = initial[4] if initial else None
    request = first(actions, lambda e: e[2][2] == "requested")
    # Keep a subsequent task from completing the first one.
    first_task = []
    if request:
        for event in actions[actions.index(request):]:
            if first_task and event[2][2] == "requested":
                break
            first_task.append(event)
    move = first(first_task, lambda e: e[2][2] == "moving")
    ended = first(first_task, lambda e: e[2][2] in ("holding", "arrived", "abandoned"))
    arrival = ended if ended and ended[2][2] in ("holding", "arrived") else None
    release = first(first_task, lambda e: e[2][2] == "released")
    def since(event):
        return round(event[2][0]-zero, 3) if event else None
    choice = first(choices)
    apply = first(groups["apply"])
    winner = choice[17] if choice else ""
    proposed = choice[19] if choice and choice[19] else None
    chosen = first(groups["option"], lambda o: o[2] == 1 and o[3] == "cover" and o[5] == proposed)
    duration, onset = kept(samples, goal)
    solid, closest, contacts = None, None, None
    if extra:
        no_people = [s[:8]+[not r[3]]+s[9:] for s,r in zip(samples,groups["nonperson"],strict=True)]
        solid = int(kept(no_people,goal)[0] >= 1)
        _, _, closest, contacts, _ = one(rows,"clearance")
    proposed_run, _ = kept(samples, proposed)
    pause = paused(samples, since(move), since(release) if release else float("inf"))
    last = samples[-1]
    near = lambda s: bool(goal) and dist(s[3][:2], goal[:2]) <= 2.2
    sheltered = lambda s: near(s) and not s[8]
    end_near = near(last)
    screen_final = not last[8]
    start_protected = first(samples, sheltered)
    first_step = first(samples, lambda s: dist(s[3][:2], samples[0][3][:2]) >= .4)
    gained = first(samples, lambda s: goal and dist(s[3][:2], goal[:2]) <= dist(samples[0][3][:2], goal[:2])-.8)
    response = first(groups["response"], lambda e: not e[3])
    exposure = sum((b[2]-a[2])*a[8] for a,b in zip(samples,samples[1:]) if all(a[12:14]))
    actual = [e[2] for e in first_task if e[2][2] == "moving"]
    method = move[2][4] if move else ""
    if method == "direct hop":
        method = "launch" if "launch" in move[2][5] else "turn" if "corner" in move[2][5] else "straight"
    error = dist(arrival[3][:2], goal[:2]) if arrival and goal else None
    short = None
    if error is not None and initial[6]:
        prev = (initial[6][-2] if len(initial[6]) > 1 else samples[0][3])[:2]
        length = dist(prev, goal[:2])
        if length > .1:
            short = sum((goal[i]-prev[i])*(goal[i]-arrival[3][i]) for i in (0,1))/length
    pts = [p for p in groups["point"] if p[2] == 1]
    prices = [p for p in pts if len(p) > 7]
    checked = [p for p in prices if p[11] != "unmeasured"]
    denials = [p for p in checked if p[13]]
    nominal = [p[-1] for p in prices if len(p) == 20 and p[-1]]
    options = [o for o in groups["option"] if o[2] == 1 and o[3] == "cover"]
    floor = sum(p[6] == "scored" and p[8]+p[10] <= 0 for p in pts)
    discarded = sum(p[6] == "scored" for p in pts) - floor - sum(o[8] != -100 for o in options)
    reduction = first(groups["reduce"],lambda r:r[2]==1)
    sample_at_release = first(samples, lambda s: release and s[2] >= since(release))
    samples_after = [s for s in samples if onset is not None and s[2] >= onset+1]
    status = ended[2][2] if ended else ("censored" if request else "no request")
    incident = groups["sweep"]
    cues = groups["cue"]
    end_why = ended[2][5] if ended else ""
    return dict(run=meta["run"], world=meta["world"], panel=meta["params"][1], rotation=meta["params"][3],
        site=lane, pair=pair, arm=arm, model=model, along=along, offset=offset, facing=facing, angle=angle,
        obstacle=extra[0] if extra else "", solid=solid, closest=closest, otherTouch=contacts,
        direction=clock[-1], trace=int(meta["design"][2]), hops=int(meta["design"][1]),
        preknown=setup[-1], emissions=finish[6], cues=len(cues), cue=round(cues[0][2]-zero,3) if cues else None,
        shots=sum(not e[3] for e in groups["response"]), throws=sum(e[3] for e in groups["response"]),
        shot=round(response[2]-zero,3) if response else None, hits=len(groups["hit"]),
        comparisons=len(choices), trigger=choice[7] if choice else "", search=choice[8] if choice else "",
        intent=choice[9] if choice else "", source=choice[10] if choice else "",
        selection=round(choice[3]-zero,3) if choice else None, selectFrame=choice[4] if choice else None,
        selectMs=choice[6] if choice else None, response=first_step[2] if first_step else None,
        gain=gained[2] if gained else None, winner=winner, score=choice[18] if choice else None,
        slot=chosen[8] if chosen else None, bonus=chosen[11][1] if chosen else None,
        credit=chosen[11][7] if chosen else None, refund=chosen[11][9] if chosen else None,
        finalists=len(options), admitted=apply[4] if apply else "", admission=apply[5] if apply else "",
        generated=len(pts), extra=sum(p[4]>=0 for p in pts), priced=len(prices), retained=sum(p[6]=="scored" for p in pts),
        discarded=discarded if pts else None, floor=floor if pts else None,
        reduction=reduction[5] if reduction else None, verified=reduction[6] if reduction else None,
        verifyMs=reduction[7] if reduction else None,
        checked=sum(p[11] not in ("footprint","estimate","estimate exposed","box only") for p in checked),
        corner=sum(p[12] for p in checked),
        shortMiss=sum(p[11]=="exposed short" for p in checked), corrected=len(denials),
        oldBonus=len(nominal), sameBox=sum(p[0] for p in nominal), sameBlocker=sum(p[0] and p[3] for p in nominal),
        boxOnly=sum(p[2] for p in nominal), marginMs=sum(p[18] for p in checked),
        checkMs=sum(p[16] for p in checked), boxMs=sum(p[17] for p in checked),
        request=since(request), issue=since(move), method=method, legs=len(actual), pathCallbacks=len(groups["path"]),
        firstWhy=initial[5] if initial else None, plannedLegs=len(initial[6]) if initial else None,
        goalX=goal[0] if goal else None, goalY=goal[1] if goal else None, distance=hypot(*goal[:2]) if goal else None,
        chosenMatch=int(dist(goal[:2],proposed[:2]) < .05) if goal and proposed else None,
        status=status, reason=end_why, timeout=int(end_why=="timed out"), moveLost=int(end_why in
        ("order replaced","move order dropped","stopped by another order","dragged off by the attack")),
        cutoff=int(status=="censored"), arrival=since(arrival), arrived=int(bool(arrival)),
        landing=arrival[6] if arrival and len(arrival)>6 else None, error=error, short=short, release=since(release),
        releaseScreen=int(sheltered(sample_at_release)) if sample_at_release else None,
        sustain=int(duration>=1), longest=duration, onset=onset, selectedSustain=int(proposed_run>=1),
        early=int(bool(start_protected and start_protected[2]<=10)), final=int(end_near and screen_final),
        everLeft=int(any(not sheltered(s) for s in samples_after)) if samples_after else None,
        nearFinal=int(end_near), screenFinal=int(screen_final), exposed=round(exposure,3),
        pause=pause, paused=int(pause>=2) if pause is not None else None,
        touched=int(any(s[6] for s in incident)), crossed=int(any(s[7] and s[8] for s in incident)),
        peakGap=clock[4], held=int(finish[-1]))


def write_table(path, records):
    if not records:
        return
    with path.open("x", newline="") as out:
        table = csv.DictWriter(out, list(records[0]))
        table.writeheader()
        table.writerows(records)


def paths_from(items):
    return sorted(f for p in items for f in ([p] if p.is_file() else p.rglob("*.rpt")))


def checked(path):
    """Compare the saved inputs and the raw record before including any measured lane."""
    meta, data = read(path)
    folder = path.parent
    index = json.loads((folder / "index.json").read_text())
    indexed, = (i for i in index if i[0] == path.name)
    require(indexed[1] == sha256(path.read_bytes()).hexdigest() and not indexed[2], "invalid indexed log")
    plan = json.loads((folder / "plan.json").read_text())
    scheduled, = (entry for entry in plan if entry["run"] == meta["run"])
    require(all(meta.get(k) == v for k,v in scheduled.items()), "plan mismatch")
    h = sha256()
    for src in sorted((folder / "fixture").iterdir()):
        h.update(src.name.encode()+b"\0"+src.read_bytes())
    require(meta["fixture"] == h.hexdigest(), "saved fixture mismatch")
    return meta, data


def summaries(rows, group):
    sets = defaultdict(list)
    for row in rows:
        sets[tuple(row[k] for k in group)].append(row)
    for keys, subset in sorted(sets.items()):
        record = dict(zip(group, keys))
        record.update(missions=len(set(r["run"] for r in subset)), assignments=len(subset))
        for key in ("sustain","final","screenFinal","arrived","landing","timeout","moveLost","cutoff","everLeft",
                    "paused","touched","crossed","corrected","oldBonus","sameBlocker","shots","throws"):
            measured = [r[key] for r in subset if r[key] is not None]
            record[key] = sum(measured)
            if key in ("landing","paused","everLeft"):
                record[key+"N"] = len(measured)
        for method in ("straight","turn","launch","doMove","moveTo"):
            record[method] = sum(r["method"] == method for r in subset)
        for key in ("exposed","response","selection","issue","shot","onset","selectMs","checkMs"):
            values = [r[key] for r in subset if r[key] is not None]
            record[key+"Median"] = round(median(values),4) if values else None
            record[key+"N"] = len(values)
        yield record


def pairs(rows):
    keys = defaultdict(dict)
    for r in rows:
        k = r["run"], r["pair"]
        require(r["arm"] not in keys[k], "duplicate treatment")
        keys[k][r["arm"]] = r
    for (run, pair), by_arm in sorted(keys.items()):
        for arm, left in sorted(by_arm.items()):
            for other, right in sorted(by_arm.items()):
                if arm >= other or ("_repeat" in other and not other.startswith(arm+"_")):
                    continue
                if "_repeat" in arm:
                    continue
                changed = left["winner"] != right["winner"]
                if left["goalX"] is not None and right["goalX"] is not None:
                    delta = dist([left["goalX"], left["goalY"]], [right["goalX"],right["goalY"]])
                    changed |= delta > .15
                else:
                    changed |= left["goalX"] != right["goalX"]
                yield dict(run=run, pair=pair, world=left["world"], panel=left["panel"],
                    rotation=left["rotation"], a=arm, b=other, changed=int(changed),
                    sustain=right["sustain"]-left["sustain"], final=right["final"]-left["final"],
                    exposed=round(right["exposed"]-left["exposed"],3), timeout=right["timeout"]-left["timeout"])


def signs(differences):
    by_pair = defaultdict(list)
    for diff in differences:
        by_pair[(diff["a"],diff["b"])].append(diff)
    for pair, diff in sorted(by_pair.items()):
        by_mission = defaultdict(list)
        for item in diff:
            by_mission[item["run"]].append(item["sustain"])
        mission = [mean(v) for v in by_mission.values()]
        yield dict(a=pair[0], b=pair[1], layouts=len(diff), changed=sum(d["changed"] for d in diff),
                   improved=sum(d["sustain"]>0 for d in diff), worsened=sum(d["sustain"]<0 for d in diff),
                   missions=len(mission), better=sum(m>0 for m in mission), tied=mission.count(0),
                   worse=sum(m<0 for m in mission), differencePP=round(100*mean(mission),2))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    parser.add_argument("input", type=Path, nargs="+")
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=False)
    records, bad, identities, runs, seen = [], [], set(), set(), set()
    for f in paths_from(args.input):
        try:
            m, data = checked(f)
            key = (m["world"], *m["params"][1:4])
            require(m["run"] not in runs and key not in seen, "duplicate mission or rotation")
            identities.add((m["build"]["mod_sha256"], m["build"]["pbo_sha256"], m["fixture"],
                            m["mission_source"], m["image_id"], *m["design"][1:3],
                            tuple(sorted(x[1] for x in m["design"][3]))))
            records.extend([track(m, data, i) for i in range(len(m["design"][3]))])
            runs.add(m["run"])
            seen.add(key)
        except Exception as exc:
            bad.append(dict(path=str(f), issue=str(exc)))
    write_table(args.out / "failures.csv", bad)
    require(records and len(identities)==1 and not bad, f"{len(bad)} invalid, {len(identities)} identities")
    write_table(args.out / "lanes.csv", records)
    for name, grouping in [("missions", ["run","arm"]), ("maps",["panel","world","arm"]),
                           ("layouts",["panel","model","angle","along","obstacle","arm"]), ("overall",["arm"])]:
        results = list(summaries(records, grouping))
        write_table(args.out / (name + ".csv"), results)
        if name == "overall":
            for row in results:
                print(" ".join(f"{k}={v}" for k,v in row.items() if k in ("arm","assignments","sustain","arrived",
                      "landing","final","timeout","moveLost","touched","crossed","turn","exposedMedian","responseMedian")))
    differences = list(pairs(records))
    write_table(args.out / "pairs.csv", differences)
    contrasts = list(signs(differences))
    write_table(args.out / "contrasts.csv", contrasts)
    for row in contrasts:
        print(*row.values())


if __name__ == "__main__":
    main()
