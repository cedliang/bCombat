"""What a living soldier who is still and knows of an enemy but cannot see one is doing, and how recently he was shot at.

    python3 -I blind.py DIR [ARM] [--window 60]
"""
import argparse
from bisect import bisect_left
from collections import Counter, defaultdict
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import read_arms  # noqa: E402

parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
parser.add_argument("dir", type=Path)
parser.add_argument("arm", nargs="?", default="B")
parser.add_argument("--window", type=float, default=60)
args = parser.parse_args()

blind, squads, by = 0.0, 0, defaultdict(Counter)
for path in sorted(args.dir.glob("*.rpt")):
    for squad in read_arms.read(path):
        start = min((min(v) for (kind, who), v in squad["ev"].items() if kind == "shot" and who >= 10 and v), default=None)
        if squad["arm"] != args.arm or start is None:
            continue
        squads += 1
        soldiers = defaultdict(list)
        for row in squad["rows"]:
            soldiers[row["idx"]].append(row)
        for who, rows in soldiers.items():
            passes = sorted(squad["ev"]["pass", who])
            for a, b in zip(rows, rows[1:]):
                if not 0 <= a["t"] - start < args.window or read_arms.state(a) != "still, cannot see":
                    continue
                dt = b["t"] - a["t"]
                blind += dt
                k = bisect_left(passes, a["t"])
                since = a["t"] - passes[k - 1] if k else 99
                by["stance"][a["stance"]] += dt
                by["bCombat task"][a["task"] or "none"] += dt
                by["seconds since a round passed close"]["under 3" if since < 3 else "3 to 6" if since < 6 else "over 6"] += dt
                by["suppression level"]["under 30" if a["level"] < 30 else "30 to 65" if a["level"] <= 65 else "over 65"] += dt
print(f"{args.arm}: {squads} squads, {blind / squads / 6:.2f} s per soldier in {args.window:.0f} s")
for name, table in by.items():
    print(f"  {name}: " + ", ".join(f"{k} {v / blind:.0%}" for k, v in table.most_common()))
