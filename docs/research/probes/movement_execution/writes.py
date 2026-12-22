"""Summarise probe_write rows: first step, later standing and arrival per way of writing. writes.py ROWS.csv..."""
import csv
import sys
from collections import defaultdict
from statistics import median

for path in sys.argv[1:]:
    groups, fps = defaultdict(list), []
    for r in csv.DictReader(open(path)):
        groups[r["case"] + " " + r["arm"]].append(r)
        fps.append(float(r["fps"]))
    print(f"{path}  fps median {median(fps):.0f}")
    for arm, rows in sorted(groups.items()):
        first = sorted(float(r["first"]) for r in rows if float(r["first"]) >= 0) or [-1]
        took = [float(r["took"]) for r in rows if float(r["took"]) >= 0]
        print(f"  {arm:20} n={len(rows):3}  first step median {median(first):5.2f} max {first[-1]:5.2f} over 3 s {sum(x > 3 for x in first):2}  "
              f"stood later {median(float(r['still']) for r in rows):5.2f} s  arrived {len(took):2}/{len(rows):2} in {median(took or [-1]):5.2f} s"
              + (f"  in walls {sum(float(r['wall']) > 0 for r in rows)}" if "wall" in rows[0] else ""))
