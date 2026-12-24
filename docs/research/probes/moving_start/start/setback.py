"""Counts the set-backs of setback.sqf.

    python3 -I docs/research/probes/moving_start/start/setback.py DIR [DIR ...]
"""
from collections import Counter, defaultdict
from pathlib import Path
import re
import sys

LANE = re.compile(r"LANE (\d+) arm=(\d) end=(\w*) away=([\d.]+) at=(\S+) max=([\d.]+) jumps=(.*?) cmd0=(\w+)")
for folder in sys.argv[1:]:
    count, jumps = defaultdict(Counter), defaultdict(list)
    for log in Path(folder).glob("*.rpt"):
        for line in log.open(errors="replace"):
            m = LANE.search(line)
            if m and "direct hop" in line:
                count[m[2]]["hopped"] += 1
                if m[7] != "[]":
                    count[m[2]]["set back"] += 1
                    jumps[m[2]].append(m[7])
    for arm, name in (("0", "shipped"), ("1", "DoNotPlan at the hand-back")):
        print(f"{folder}  {name}: {count[arm]['set back']} of {count[arm]['hopped']} set back", *jumps[arm])
