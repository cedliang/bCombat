"""Summarise probe_waypoint rows. waypoints.py ROWS.csv..."""
import csv
import sys
from collections import defaultdict
from statistics import median

groups = defaultdict(list)
for path in sys.argv[1:]:
    for r in csv.DictReader(open(path)):
        groups[r["case"], r["arm"]].append(r)
print(f"{'case':8} {'arm':6} {'n':>3} {'steered':>7} {'edited':>6}  median s after the edit: {'plan':>6} {'cover over':>10} {'on his way':>10}  {'did':>5}  {'peak m':>6}")
for (case, arm), rows in sorted(groups.items()):
    m = lambda k: median([float(r[k]) for r in rows if float(r[k]) >= 0] or [-1])
    print(f"{case:8} {arm:6} {len(rows):3} {sum(float(r['steered']) > 0 for r in rows):7} {sum(r['edited'] == 'True' for r in rows):6}  "
          f"{'':24} {m('plan'):6.2f} {m('over'):10.2f} {m('west'):10.2f}  {sum(float(r['west']) >= 0 for r in rows):2}/{len(rows)}  {m('peak'):6.1f}")
