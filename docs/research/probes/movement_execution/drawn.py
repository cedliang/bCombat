"""Reads the [DRAWN] lines of probe_task.sqf ("drawn" in the case): what would a player see on each walk to cover?

python3 docs/research/probes/movement_execution/drawn.py [-v] LABEL=DIR...
"""
import collections
import math
from pathlib import Path
import re
import statistics as st
import sys

verbose = "-v" in sys.argv
print(f"{'build':8}{'arm':7}{'walks':>6}{'running s':>10}{'frozen':>8}{'turning':>9}{'jumps':>7}{'snaps':>7}{'sideways':>9}  events by animation")
for arg in [a for a in sys.argv[1:] if a != "-v"]:
    label, folder = arg.split("=")
    walks = collections.defaultdict(list)
    for path in Path(folder).glob("*.rpt"):
        for m in re.finditer(r"\[DRAWN\] (\d+) (\S+) ([^#\n]+) #", path.read_text(errors="replace")):
            walks[path.name, m[1], m[2]] += [f.split(",") for f in m[3].split()]
    arms = collections.defaultdict(lambda: collections.defaultdict(list))
    for (name, lane, arm), rows in walks.items():
        rows = [(float(r[0]) / 1000, float(r[1]), float(r[2]), float(r[3]), r[4], r[5]) for r in rows if len(r) == 6]
        a = arms[arm]
        a["walk"].append(name)
        for i in range(12, len(rows) - 12):
            p, q = rows[i - 1], rows[i]
            dt = q[0] - p[0]
            if dt <= 0:
                continue
            before, after = rows[i - 12], rows[i + 11]
            span = after[0] - before[0]
            pace = math.dist(before[1:3], after[1:3]) / span
            yaw = (q[3] - p[3] + 540) % 360 - 180
            swing = abs((after[3] - before[3] + 540) % 360 - 180) / span
            step = math.dist(p[1:3], q[1:3])
            if step / dt > 9 and step > 0.15:
                a["jump"].append((name, lane, round(q[0] - rows[0][0], 2), f"{step:.2f} m", q[4], q[5]))
            if abs(yaw) / dt > 420 and abs(yaw) > 6:
                a["snap"].append((name, lane, round(q[0] - rows[0][0], 2), f"{yaw:.0f} deg", q[4], q[5]))
            if pace > 1.5:
                a["time"].append(dt)
                a["frozen"].append(step < 0.15 * pace * dt)
                if swing > 40:
                    a["turning"].append(step < 0.15 * pace * dt)
                way = math.degrees(math.atan2(after[1] - before[1], after[2] - before[2]))
                a["side"].append(abs((way - q[3] + 540) % 360 - 180))
    for arm, a in sorted(arms.items()):
        n = len(a["walk"])
        events = collections.Counter(e[4] for e in a["jump"] + a["snap"]).most_common(4)
        print(f"{label:8}{arm:7}{n:6}{sum(a['time']):10.0f}{st.mean(a['frozen']):8.1%}{st.mean(a['turning'] or [0]):9.1%}{len(a['jump']) / n:7.2f}{len(a['snap']) / n:7.2f}"
              f"{st.mean(s > 60 for s in a['side']):9.1%}  {dict(events)}")
        if verbose:
            for kind in ("jump", "snap"):
                for e in a[kind][:14]:
                    print("   ", kind, *e)
