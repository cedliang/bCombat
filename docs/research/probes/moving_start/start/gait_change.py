"""Counts the takeovers of gait_change.sqf that left the checked ground, by scene and by the animation he was in.

    python3 -I docs/research/probes/moving_start/start/gait_change.py DIR
"""
from collections import Counter, defaultdict
from pathlib import Path
import re
import sys

LINE = re.compile(r"\] S (\d+) (\w+) bearing=(\S+) taken=(\w+) speed=(\S+) anim=(\S+) stand=(\S+) off=(\S+) result=(.*?) note=(.*)")
kinds, anims, left = defaultdict(list), defaultdict(list), Counter()
for log in Path(sys.argv[1]).glob("*.rpt"):
    for line in log.open(errors="replace"):
        m = LINE.search(line)
        if not m:
            continue
        off = float(m[8]) if m[4] == "true" else None
        kinds[m[2]].append(off)
        if off is None:
            left[m[10].strip()] += 1
        else:
            anims[m[6]].append(off)
for table in (kinds, anims):
    print(f"{'':44}{'asked':>7}{'taken':>7}{'>0.3 m':>8}{'>0.6 m':>8}{'most, m':>9}")
    for name, rows in sorted(table.items(), key=lambda kv: -len(kv[1])) + [("all", sum(table.values(), []))]:
        off = [r for r in rows if r is not None]
        print(f"{name:44}{len(rows):7}{len(off):7}{sum(o > .3 for o in off):8}{sum(o > .6 for o in off):8}{max(off, default=0):9.2f}")
print("not taken over:", left.most_common(6))
