#!/usr/bin/env python3
"""Fire delivered in benchmark runs, per mission pair.

    python3 -I fight_read.py [--together] RUN_DIR ...

For every run directory of `run_tests.py ab --fresh-missions` with bench_teamfight or bench_contact: rounds fired and
hits on the enemy per soldier, and the soldiers alive at the end. bench_contact gives a mean over the trials of a
mission, and a hit there is a Hit event of either side. Base, head, difference with its
standard error over the mission pairs, and how many pairs went up, stayed and went down. --together counts the pairs of
all bench_contact runs named as one set.
"""
import csv
import json
import math
import re
import statistics
import sys
from collections import defaultdict
from pathlib import Path


def mission(path):
    rows = [json.loads(line[line.index("] [") + 2:line.rindex("]") + 1])
            for line in path.open(errors="replace") if '"[BTF_UNIT_SUM] [' in line]
    if not rows:
        return None
    out = {}
    for name, pick in (("all", lambda r: True), ("attackers", lambda r: r[2]), ("defenders", lambda r: not r[2])):
        mine = [r for r in rows if pick(r)]
        out[f"rounds a man, {name}"] = sum(r[17] for r in mine) / len(mine)
        out[f"hits a man, {name}"] = sum(r[19] for r in mine) / len(mine)
        out[f"alive at the end, {name}"] = sum(bool(r[3]) for r in mine) / len(mine)
    return out


def contact(run, pairs):
    """bench_contact writes its counts to rows.csv, one row a trial and column names led by the side."""
    size = {"open_200m": 4, "vanilla_200m": 4, "duel_120m": 1}
    trials = defaultdict(list)
    for row in csv.DictReader((run / "rows.csv").open()):
        if row["bench"] == "bench_contact":
            trials[row["build"], row["scenario"], row["rep"]].append(row)
    for (build, scene, rep), rows in trials.items():
        def mean(column, share=1.0):
            values = [float(r[side + column]) for r in rows for side in "we" if r[side + column] != "na"]
            return share * statistics.mean(values) if values else math.nan
        pairs[scene, rep][build] = {
            f"rounds a man, {scene}": mean("Shots"),
            f"hits a man, {scene}": mean("Hits", 1 / size[scene]),
            f"alive at the end, {scene}": mean("Alive", 1 / size[scene]),
            f"first round, s, {scene}": mean("FirstShot"),
        }


def report(name, pairs):
    whole = [p for p in pairs.values() if len(p) == 2]
    print(f"===== {name}: {len(whole)} mission pairs, {len(pairs) - len(whole)} without a partner")
    if len(whole) < 2:
        return
    for key in whole[0]["base"]:
        diff = [p["head"][key] - p["base"][key] for p in whole]
        mean = statistics.mean(diff)
        se = statistics.stdev(diff) / math.sqrt(len(diff))
        base, head = (statistics.mean(p[b][key] for p in whole) for b in ("base", "head"))
        ups, same = sum(d > 0 for d in diff), sum(d == 0 for d in diff)
        ratio = f"{100 * mean / base:+6.1f}%" if base else ""
        print(f"  {key:32s} {base:8.2f} -> {head:8.2f}  {mean:+7.2f} SE {se:5.2f} {ratio}  up {ups} same {same} down {len(diff) - ups - same}")


runs = [Path(a) for a in sys.argv[1:] if a != "--together"]
if "--together" in sys.argv:
    pool = defaultdict(dict)
    for run in runs:
        pairs = defaultdict(dict)
        contact(run, pairs)
        pool.update({(scene, run.name, rep): p for (scene, rep), p in pairs.items()})
    for scene in sorted({k[0] for k in pool}):
        report(f"{len(runs)} runs {scene}", {k: v for k, v in pool.items() if k[0] == scene})
    sys.exit()
for run in runs:
    pairs = defaultdict(dict)
    for log in sorted(run.glob("*.log")):
        m = re.search(r"(?:^|-)(base|head)-(.+)\.log$", log.name)
        if m:
            got = mission(log)
            if got:
                pairs[m[2]][m[1]] = got
    if not pairs:
        contact(run, pairs)
    for scene in sorted({k[0] for k in pairs if isinstance(k, tuple)}):
        report(f"{run.name} {scene}", {k: v for k, v in pairs.items() if k[0] == scene})
    if not any(isinstance(k, tuple) for k in pairs):
        report(run.name, pairs)
