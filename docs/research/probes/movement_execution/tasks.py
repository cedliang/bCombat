"""Summarise probe_task rows: how the cover task itself ended. tasks.py ROWS.csv..."""
import csv
import sys
from collections import Counter, defaultdict
from statistics import median

groups = defaultdict(list)
for path in sys.argv[1:]:
    for r in csv.DictReader(open(path)):
        groups[r["case"], r["arm"]].append(r)
print(f"{'case':24} {'arm':6} {'n':>3} {'made it':>7} {'took':>6} {'first':>6} {'stall':>6} {'>=2s':>5} {'total':>6} {'wall':>4}  other endings")
for (case, arm), rows in sorted(groups.items()):
    ok = [r for r in rows if r["outcome"] in ("holding", "arrived")]
    f = lambda k, rs=rows: median(float(r[k]) for r in rs) if rs else -1
    print(f"{case:24} {arm:6} {len(rows):3} {len(ok):7} {f('took', ok):6.2f} {f('first'):6.2f} {f('stall'):6.2f} "
          f"{sum(float(r['stall']) >= 2 for r in rows):5} {f('total'):6.2f} {sum(float(r['pierce']) > 0 for r in rows):4}  "
          f"{dict(Counter(r['reason'] for r in rows if r not in ok))} {dict(Counter(w for r in rows for w in eval(r['why'])))}")
