"""Summarise probe_crouch rows: the short crouched leg after a launch hop. crouches.py ROWS.csv..."""
import csv
import sys
from collections import Counter, defaultdict
from statistics import median

groups = defaultdict(list)
for path in sys.argv[1:]:
    for r in csv.DictReader(open(path)):
        groups[r["case"], r["arm"]].append(r)
for (case, arm), rows in sorted(groups.items()):
    legs = [r for r in rows if float(r["leg"]) > 0]
    f = lambda k: median(float(r[k]) for r in legs) if legs else -1
    print(f"{case:8} {arm:10} made it {sum(r['outcome'] in ('holding', 'arrived') for r in rows):2}/{len(rows):2}  crouched legs {len(legs):2}  "
          f"stood up in {sum(float(r['stood']) > 0.1 for r in legs):2}  leg {f('leg'):5.2f} s  stood {f('stood'):5.2f} s  still {f('still'):5.2f} s  "
          f"steered {f('steered'):5.2f} s  {dict(Counter(r['reason'] for r in rows if r['outcome'] == 'abandoned'))}")
