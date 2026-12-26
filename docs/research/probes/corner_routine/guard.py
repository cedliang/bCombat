"""What guard.sqf logged: the steps with and without an enemy who has the soldier in view, and what the look for one costs.

    python3 -I docs/research/probes/corner_routine/guard.py .hemttout/test/ab/<run>
"""
from collections import Counter
import json
from pathlib import Path
import re
from statistics import median
import sys

LINE = re.compile(r"\[(CGS|CGC)\] (\[.*\])")
steps, costs = [], []
for path in sorted(Path(sys.argv[1]).glob("*-s*.log")):
    for line in path.read_text(errors="replace").splitlines():
        found = LINE.search(line)
        if found:
            (steps if found[1] == "CGS" else costs).append(json.loads(found[2]))

for kind in ("seat", "out", "home"):
    every = [s for s in steps if s[2] == kind]
    seen = [s for s in every if s[9] > 0]
    print(f"{kind}: {len(every)} steps, {len(seen)} in view of another enemy, {sum(s[10] < 0.05 for s in seen)} of them from the start")
    for label, group in (("not in view", [s for s in every if s[9] == 0]), ("in view, as built", [s for s in seen if s[3] == 1]),
                         ("in view, held all the same", [s for s in seen if s[3] == 0])):
        there = [s for s in group if s[4] == "arrived"]
        if there:
            print(f"  {label}: {len(there)} of {len(group)} arrived, {median(s[5] for s in there):.2f} s, {median(s[7] for s in there):.2f} m off the mark,"
                  f" fired during {sum(s[11] for s in group)}; {dict(Counter(s[4] for s in group))}")

looks, ms = sum(c[0] for c in costs), sum(c[1] for c in costs)
print(f"{looks} looks, {ms / looks:.2f} ms by the mean, {max(c[2] for c in costs):.1f} most, over 1 ms {sum(c[3] for c in costs)}, over 2 ms {sum(c[4] for c in costs)}")
print(f"in ten seconds: {looks / len(costs) / 10:.1f} looks and {ms / len(costs) / 10:.1f} ms a second by the mean, {max(c[0] for c in costs) / 10:.1f} and"
      f" {max(c[1] for c in costs) / 10:.1f} most, {max(c[5] for c in costs)} men at most")
