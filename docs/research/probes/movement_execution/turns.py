"""Reads the [TURN] lines of probe_turn.sqf: how evenly is each soldier drawn from frame to frame?

python3 docs/research/probes/movement_execution/turns.py .hemttout/mx/turn/*.rpt
"""
import collections
import math
import re
import statistics as st
import sys

frames = collections.defaultdict(list)
for name in sys.argv[1:]:
    for m in re.finditer(r"\[TURN\] (\S+) (\S+) ([-\d., ]+?) #", open(name, errors="replace").read()):
        frames[m[2], m[1], name] += [[float(v) for v in f.split(",")] for f in m[3].split()]
print(f"{'machine':8}{'arm':13}{'frames/s':>9}{'sim steps/s':>12}{'drawn frozen':>13}{'uneven':>8}{'turn frozen':>12}{'uneven':>8}{'speed':>7}{'turn/s':>8}")
for (machine, arm, name), rows in sorted(frames.items()):
    rows.sort()
    span = (rows[-1][0] - rows[0][0]) / 1e3
    sim = froze = still = 0
    speed, turn = [], []
    for a, b in zip(rows, rows[1:]):
        dt = (b[0] - a[0]) / 1e3
        if dt <= 0:
            continue
        sim += a[1:3] != b[1:3]
        step = math.dist(a[3:5], b[3:5])
        yaw = (b[6] - a[6] + 540) % 360 - 180
        froze += step < 0.002
        still += abs(yaw) < 0.02
        speed.append(step / dt)
        turn.append(yaw / dt)
    n = len(speed)
    # Unevenness: spread of the drawn speed from frame to frame over its mean. 0 is perfectly smooth.
    uneven = lambda v: st.pstdev(v) / abs(st.mean(v)) if abs(st.mean(v)) > 1 else float("nan")
    print(f"{machine:8}{arm:13}{n / span:9.0f}{sim / span:12.1f}{froze / n:13.0%}{uneven(speed):8.2f}{still / n:12.0%}{uneven(turn):8.2f}{st.mean(speed):7.2f}{st.mean(turn):8.1f}")
