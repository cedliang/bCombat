#!/usr/bin/env python3
"""Fire delivered in 24 v 24 benchmark runs, per mission pair.

    python3 -I fight_read.py RUN_DIR ...

For every run directory of `run_tests.py ab -k bench_teamfight --fresh-missions`: rounds fired and hits on the enemy
per soldier, for both sides together and for each, and the soldiers alive at the end. Base, head, difference with its
standard error over the mission pairs, and how many pairs went up, stayed and went down.
"""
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


for run in map(Path, sys.argv[1:]):
    pairs = defaultdict(dict)
    for log in sorted(run.glob("*.log")):
        m = re.search(r"(?:^|-)(base|head)-(.+)\.log$", log.name)
        if m:
            got = mission(log)
            if got:
                pairs[m[2]][m[1]] = got
    whole = [p for p in pairs.values() if len(p) == 2]
    print(f"===== {run.name}: {len(whole)} mission pairs, {len(pairs) - len(whole)} without a partner")
    if len(whole) < 2:
        continue
    for key in whole[0]["base"]:
        diff = [p["head"][key] - p["base"][key] for p in whole]
        mean = statistics.mean(diff)
        se = statistics.stdev(diff) / math.sqrt(len(diff))
        base, head = (statistics.mean(p[b][key] for p in whole) for b in ("base", "head"))
        ups, same = sum(d > 0 for d in diff), sum(d == 0 for d in diff)
        ratio = f"{100 * mean / base:+6.1f}%" if base else ""
        print(f"  {key:30s} {base:8.2f} -> {head:8.2f}  {mean:+7.2f} SE {se:5.2f} {ratio}  up {ups} same {same} down {len(diff) - ups - same}")
