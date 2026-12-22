"""Summarise probe_start rows: the time to the first step. starts.py ROWS.csv..."""
import csv
import sys
from collections import defaultdict
from statistics import median

for path in sys.argv[1:]:
    groups, fps = defaultdict(list), []
    for r in csv.DictReader(open(path)):
        groups[r["case"], r["arm"]].append(float(r["first"]))
        fps.append(float(r["fps"]))
    print(f"{path}  fps median {median(fps):.0f}")
    for (case, arm), first in sorted(groups.items()):
        went = sorted(x for x in first if x >= 0) or [-1]
        print(f"  {case:16} {arm:6} n={len(first):3}  never {sum(x < 0 for x in first):2}  median {median(went):5.2f}  max {went[-1]:5.2f}  over 3 s {sum(x > 3 for x in went):2}")
