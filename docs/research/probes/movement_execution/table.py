"""Summarise probe rows by arm. table.py ROWS.csv [--by case,arm] [--deadline 10]"""
import argparse
import csv
from collections import defaultdict
from statistics import median

p = argparse.ArgumentParser(description=__doc__)
p.add_argument("rows", nargs="+")
p.add_argument("--by", default="case,arm")
p.add_argument("--deadline", type=float, default=10)
a = p.parse_args()
groups = defaultdict(list)
for path in a.rows:
    for r in csv.DictReader(open(path)):
        groups[tuple(r.get(k, "") for k in a.by.split(","))].append(r)
print(f"{'group':34} {'n':>3} {'arr<=%g' % a.deadline:>7} {'t_arr':>6} {'first':>6} {'stall':>6} {'>=2s':>5} {'total':>6} {'path':>6} {'pierce':>6} {'shots':>5}")
for key, rows in sorted(groups.items()):
    f = lambda k: [float(r.get(k) or -1) for r in rows]
    arrived = [t for t in f("arrive") if 0 <= t <= a.deadline]
    print(f"{' '.join(key):34} {len(rows):3} {len(arrived):7} {median(arrived) if arrived else -1:6.2f} {median(f('first')):6.2f} "
          f"{median(f('stall')):6.2f} {sum(s >= 2 for s in f('stall')):5} {median(f('total')):6.2f} {median(f('path')):6.1f} "
          f"{sum(x > 0 for x in f('pierce')):6} {sum(x > 0 for x in f('shots')):5}")
