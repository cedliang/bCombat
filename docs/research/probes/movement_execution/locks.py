"""Summarise probe_lock rows. locks.py ROWS.csv..."""
import csv
import sys
from collections import defaultdict
from statistics import median

groups = defaultdict(list)
for path in sys.argv[1:]:
    for r in csv.DictReader(open(path)):
        groups[r["case"], r["arm"]].append(r)
for (case, arm), rows in sorted(groups.items()):
    cut = [r for r in rows if float(r["cut"]) > 0]
    over = sorted(float(r["over"]) for r in cut) or [-1]
    print(f"{case:14} {arm:6} locked {len(cut):3}/{len(rows):3}  ran on: median {median(over):5.2f} m, max {over[-1]:5.2f} m, "
          f"over 2 m {sum(x > 2 for x in over):3}  went back after {sum(float(r['back']) > 4 for r in cut):3}")
