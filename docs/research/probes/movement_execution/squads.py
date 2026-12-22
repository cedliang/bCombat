"""Summarise probe_squad rows. squads.py ROWS.csv..."""
import csv
import sys
from collections import defaultdict
from statistics import median

groups = defaultdict(list)
for path in sys.argv[1:]:
    for r in csv.DictReader(open(path)):
        groups[r["case"], r["arm"]].append(r)
print(f"{'case':10} {'arm':6} {'n':>3} {'walks':>6} {'made':>5} {'t/out':>5} {'still':>6} {'2.5s+':>5} {'wp1':>7} {'wp2':>7} {'all men':>8}  finished  route kept  stranded")
for (case, arm), rows in sorted(groups.items()):
    s = lambda k: sum(float(r[k]) for r in rows)
    m = lambda k: median([float(r[k]) for r in rows if float(r[k]) >= 0] or [-1])
    print(f"{case:10} {arm:6} {len(rows):3} {s('walks'):6.0f} {s('made') / max(s('walks'), 1):5.0%} {s('timedOut'):5.0f} "
          f"{s('still') / max(s('walk'), 0.01):6.0%} {s('long'):5.0f} {m('wp1'):7.1f} {m('wp2'):7.1f} {m('men'):8.1f}  "
          f"{sum(float(r['men']) >= 0 for r in rows)}/{len(rows)}      {sum(r['same'] == 'True' for r in rows)}/{len(rows)}       "
          f"{s('locked') + s('steering'):.0f}")
