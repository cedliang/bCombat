"""Verify raw mission logs against the A/B bundle and export attempts and pairs."""
import argparse
from collections import defaultdict
import csv
import hashlib
import json
import random
import re
import statistics as stats
import sys
from pathlib import Path

from stage import ROOT, RELEASE, CANDIDATE, RUNNER
from measure import measurements

sys.path.insert(0, str(ROOT / "tools"))
from benchmark_analysis.artifacts import load_inputs, orient
from run_tests import parse_rpt_log, parse_bench_rows

# Both Git builds advertise version 1.26. Check the two distinct loaded mod rows too.
BUILDS = {
    RELEASE: ("75dcf50f88de909d81595e17ccba97a77020f906",
              "19c6369cca3799f9d80d20159858eece0cf5f834ca2550e5d0d02a9355339c18"),
    CANDIDATE: ("9c9f154a0d11d519ba8659b25e7555c9c4b7a185",
                "264bf29b3c634d491ef93eee121639b202a9a6ed1c8b65497b909855d03d3230"),
}
TERMINAL = {"holding", "arrived", "abandoned", "cutoff"}


def require(ok, where):
    if not ok:
        raise ValueError(str(where))


def records(lines, label):
    tag = f"[{label}] "
    for line in lines:
        if tag in line:
            yield json.loads(line.split(tag, 1)[1].rstrip('"').replace('""', '"'))


def read_logs(run, path, scenario):
    live = scenario == "attack_red_damage"
    bench, size = ("bench_attack", 2) if live else ("bench_attack_check", 9)
    case = run.cases[bench, scenario]
    require(not run.problems and run.health == "ok" and case.trials == size, (path, run.problems))
    require(len(run.cases) == 1, "Use a separate invocation per scenario")
    meta = run.manifest["metadata"] if run.manifest else None
    if meta:
        require(meta["checkout"]["revision"] == RUNNER, "Wrong runner")
        digest = hashlib.sha256((path / "bench-1.VR.pbo").read_bytes()).hexdigest()
        require(set(meta["worker_pbos"]) == {digest}, "Packed mission mismatch")
    require(len(list(path.glob("*.log"))) == len(case.workers) * 2, path)
    for rep, worker in sorted(case.workers.items()):
        for idx, side in enumerate(run.sides):
            rev = run.builds[side].commit
            build, = [sha for sha in BUILDS if rev == (sha if meta else sha[:7])]
            header, pbo = BUILDS[build]
            if meta:
                require(meta["builds"][side]["pbo_sha256"] == pbo, path)
            log = path / f"{side}-s{worker}.log"
            lines = log.read_text().splitlines()
            rpt = parse_rpt_log(lines)
            require(rpt.is_success() and rpt.passed == [bench] and not rpt.skipped, log)
            for token in (header, "Arma 3 Console version 2.22.154089", "cba_main.pbo - 3.20.0.261124",
                          f"trial isolation {bench} {scenario} hearing=0 assignedTarget=0 suppressed=0 hit=0"):
                require(any(token in line for line in lines), (log, token))
            start, = [line.split()[0] for line in lines if "[BCOMBAT_TEST] SUITE_START" in line]
            raw = parse_bench_rows(lines)
            require(sorted(int(r["trial"]) for r in raw) == list(range(size)), log)
            for row in raw:
                trial = int(row["trial"])
                fields = {k: v for k, v in row.items() if k not in ("trial", "bench", "scenario")}
                require(fields == case.rows[side, rep, trial], (log, trial))
            aa = run.ids[0] == run.ids[1]
            info = dict(run=run.name, worker=worker, rep=rep, side=side, start=start,
                        order="RR" if aa else "RC" if run.sides[0] == "base" else "CR",
                        arm=("AB" if aa else "RC")[idx])
            yield info, lines, {i: case.rows[side, rep, i] for i in range(size)}


def owner(events):
    # The owner records first retry only. It can also log later hops and releases.
    if not events:
        return dict(status="missing", requested=0, started=0, arrived=0)
    request, = [x for x in events if x[2] == "requested"]
    terminal = next((x for x in events if x[2] in TERMINAL), None)
    require(request == events[0] and all(x[1] == "cover" for x in events)
            and all(a[0] <= b[0] for a, b in zip(events, events[1:])), events)
    moves = [x for x in events if x[2] == "moving" and (not terminal or x[0] <= terminal[0])]
    first = moves[0] if moves else None
    status = "cutoff" if not terminal else terminal[5] if terminal[2] == "abandoned" else terminal[2]
    retry = next((x[0] for x in moves if x[5] == "given again"), None)
    release = next((x for x in events if x[2] == "released"), None)
    return dict(status=status, requested=1, started=int(bool(first)), arrived=int(status in ("holding", "arrived")),
                trigger=request[3], request=request[0], first=first[4] if first else "",
                reason=first[5] if first else "", delay=round(first[0]-request[0], 3) if first else None,
                duration=round(terminal[0]-request[0], 3) if terminal else None,
                retry=round(retry-first[0], 3) if retry is not None else None,
                snap=int(any(x[4] == "direct hop" and "snap" in x[5] for x in moves)),
                released=release[4] if release else "", releaseAt=release[0] if release else None,
                terminal=terminal[0] if terminal else None)


def attempts(paths, scenario="active_attack"):
    runs = load_inputs(paths, [], [])
    orient(runs, RELEASE[:7], [])
    require(len({run.manifest["metadata"]["options"]["jobs"] for run in runs if run.manifest}) <= 1,
            "Keep workload conditions separate")
    legacy = set()
    for path, run in zip(paths, runs):
        packed = (path / "bench-1.VR.pbo").read_bytes()
        modes = re.findall(rb'AL_mode = "([a-z]+)";', packed)
        if not run.manifest:
            legacy.add(b"[PLAIN] %1" in packed)
            require(len(legacy) == 1, "Separate legacy light and full observers")
        for info, lines, trials in read_logs(run, path, scenario):
            events = defaultdict(list)
            for lane, entry in records(lines, "PLAIN"):
                events[lane].append(entry)
            aix = list(records(lines, "AIX"))
            if aix:
                require(not events, "Ambiguous observer")
                for key, number, t, frame, phase, what, why, *rest in aix:
                    require(number == 1 and key.startswith(scenario + "/"), key)
                    if phase in TERMINAL or phase in ("requested", "moving"):
                        lane = int(key.split("/")[1])
                        events[lane].append([t, "cover", phase, what if phase == "requested" else "", what, why])
            require(set(events) <= trials.keys(), info)
            observer = defaultdict(list)
            headers = list(records(lines, "AL_COUNT"))
            require([mode.encode() for mode, count in headers] == modes, (info, "observer header"))
            if headers:
                (mode, count), = headers
                for lane, *record in records(lines, "AL"):
                    observer[lane].append(record)
                require(set(observer) == set(trials) and sum(map(len, observer.values())) == count, info)
                if mode == "trace":
                    require(list(records(lines, "AL_TRACE")) == [info["arm"] == "C"], info)
            for lane, trial in trials.items():
                result = owner(events[lane])
                if result["requested"]:
                    controlled = headers and mode in ("steady", "shallow", "still")
                    trigger = "request" if controlled or lane not in (3, 4, 5, 6) else "incoming fire"
                    require(result["trigger"] == trigger, (info, lane, "trigger"))
                for metric in ("requested", "started", "arrived"):
                    require(int(trial[metric]) == result[metric], (info, lane, metric, events[lane]))
                if headers:
                    result.update(measurements(mode, observer[lane], result))
                yield dict(**info, lane=lane, left=float(trial["left"]), **result)


def paired(rows):
    groups = defaultdict(dict)
    for row in rows:
        k = row["run"], row["worker"]
        groups[k][row["arm"], row["lane"]] = row
    for (run, worker), data in groups.items():
        order = next(iter(data.values()))["order"]
        a, b = "AB" if order == "RR" else "RC"
        matches = [(data[a, i], data[b, i]) for i in range(9)
                   if data[a, i]["requested"] and data[b, i]["requested"]]
        yield dict(run=run, worker=worker, order=order, control=int(order == "RR"),
                   overlap=len(matches), **{
                       label + key: sum(row[key] for row in selected)
                       for idx, arm in enumerate((a, b)) for label, selected in (
                           (arm + "_", [data[arm, i] for i in range(9)]),
                           (arm + "_matched_", [p[idx] for p in matches]))
                       for key in ("requested", "started", "arrived")
                   }, delta=stats.mean(y["arrived"]-x["arrived"] for x, y in matches) if matches else None)


def interval(values):
    rng = random.Random(913)
    n = len(values)
    draws = sorted(sum(rng.choices(values, k=n))/n for _ in range(10000))
    return tuple(round(100*draws[i], 2) for i in (250, 9749))


def summary(pairs):
    for label in ("RC", "CR", "both", "RR"):
        selected = [p for p in pairs if p["order"] == label or label == "both" and not p["control"]]
        if not selected:
            continue
        arms = "AB" if label == "RR" else "RC"
        counts = [[sum(p[arm+"_"+key] for p in selected) for key in
                   ("requested", "started", "arrived", "matched_requested", "matched_arrived")] for arm in arms]
        print(label, len(selected), "pairs,", 9*len(selected), "sites per arm (req/start/arr, matched req/arr)", counts)
        blocks = defaultdict(list)
        for p in selected:
            if p["delta"] is not None:
                blocks[p["run"]].append(p["delta"])
        values = [x for block in blocks.values() for x in block]
        if not values:
            print("No matched pairs")
            continue
        print("  pairs with overlap", len(values), "lower/tied/higher",
              sum(x < 0 for x in values), values.count(0), sum(x > 0 for x in values),
              "mean pp", round(100*stats.mean(values), 2), "pair bootstrap",
              interval(values) if len(values) > 1 else "one pair")
        if len(blocks) > 1:
            leave = [stats.mean(x for k, block in blocks.items() if k != omit for x in block) for omit in blocks]
            print("  leave-one-block-out pp", round(100*min(leave), 2), round(100*max(leave), 2))
            if len(set(map(len, blocks.values()))) == 1:
                print("  equal blocks bootstrap", interval(list(map(stats.mean, blocks.values()))))


def write_csv(path, rows):
    with path.open("x", newline="") as f:
        writer = csv.DictWriter(f, list(dict.fromkeys(k for row in rows for k in row)))
        writer.writeheader()
        writer.writerows(rows)


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("out", type=Path, help="new output directory")
    ap.add_argument("runs", type=Path, nargs="+", help="original run directories, including A/A")
    ap.add_argument("--scenario", default="active_attack")
    args = ap.parse_args()
    rows = list(attempts(args.runs, args.scenario))
    pairs = list(paired(rows))
    args.out.mkdir(parents=True)
    write_csv(args.out/"attempts.csv", rows)
    write_csv(args.out/"pairs.csv", pairs)
    summary(pairs)
