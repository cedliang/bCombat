"""How attackers in a 24 against 24 panel stand and move, in the words of read.py.

    python3 -I teamfight_standing.py RUN_DIR [RUN_DIR ...] [--from 20] [--to 60]

Every mission of both sides of each run is pooled, so give it runs of one build against itself. States of a still soldier are
those of larger_fights_baseline/who_stands.py, without its split by role. Moving time is split by stance, with the speed.
"""
import argparse
from collections import Counter
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "larger_fights_baseline"))
import recount as rc  # noqa: E402

parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
parser.add_argument("runs", nargs="+", type=Path)
parser.add_argument("--from", dest="lo", type=float, default=20)
parser.add_argument("--to", dest="hi", type=float, default=60)
args = parser.parse_args()
total, part, metres, missions = 0, Counter(), Counter(), 0
for run in args.runs:
    for log in sorted([*run.glob("base-s*.log"), *run.glob("head-s*.log")]):
        ticks, start = rc.load(log), {}
        times = sorted(ticks)
        missions += 1
        for a, b in zip(times, times[1:]):
            for uid, u in ticks[b].items():
                if uid >= 24:
                    continue
                if not u[11] or u[4] >= 0.3:
                    start.pop(uid, None)
                else:
                    start.setdefault(uid, b)
                if not u[11] or not args.lo <= b < args.hi:
                    continue
                total += b - a
                if u[4] < 0.3:
                    what = {2: "hold", 3: "fire pause"}.get(u[8], "free MOVE" if u[8] == 0 and u[7] == 1 else "other")
                    part["still", what] += b - a
                    part["4 s", what] += (b - a) * (b - start[uid] >= 4)
                else:
                    part["moving", u[5]] += b - a
                    metres[u[5]] += u[4] * (b - a)
print(f"{missions} missions, attackers, {args.lo:g} to {args.hi:g} s. Share of a living soldier's time")
for kind, title in (("still", "below 0.3 m/s"), ("4 s", "the same for 4 s or more")):
    print(f"{title:28}{sum(v for (k, _), v in part.items() if k == kind) / total:6.2f}   "
          + ", ".join(f"{w} {part[kind, w] / total:.2f}" for w in ("hold", "fire pause", "free MOVE", "other")))
for stance in sorted(metres, key=str):
    print(f"moving, {('standing', 'crouched', 'prone', 'other')[stance]}: {part['moving', stance] / total:.2f} at {metres[stance] / part['moving', stance]:.1f} m/s")
