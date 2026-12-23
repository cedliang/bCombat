"""What covering fire did in the whole fights of fight.sh: python3 fight_read.py RUN_FOLDER/*.log

Reads only the first bench of each mission (the fights fight_watch.sqf was put into), up to its PERF line.
"""
import re
import sys
from collections import Counter

tot = Counter()
fights = 0
for path in sys.argv[1:]:
    c = Counter()
    for line in open(path, errors="replace"):
        if re.search(r"PERF bench_teamfight(_altis)? ", line):
            break
        if re.search(r"bench=bench_teamfight(_altis)? ", line):
            fights += 1
        if "[CW] cue" in line:
            c["cover moves of 12 m or more"] += 1
            c["  with a squadmate in reach"] += "mates=0 " not in line
        elif "[CW] round" in line:
            c["covering rounds, " + ("remembered place" if "place=true" in line else "enemy")] += 1
            miss = float(re.search(r"miss=(-?[\d.]+)", line).group(1))
            c["covering rounds within 1.5 m of a friendly"] += 0 <= miss < 1.5
        elif "[CW] look" in line:
            c["look, " + re.search(r"why=(.*)", line).group(1).strip()] += 1
        elif "[CW] line" in line:
            m = re.search(r'round=\["([^"]*)","([^"]*)"', line)
            if m.group(1) == "open":
                where = "open"
            elif float(m.group(1)) <= 3:
                where = "stopped within 3 m of the shooter"
            elif float(m.group(2)) <= 6:
                where = "stopped within 6 m of the place"
            else:
                where = "stopped between"
            c["line to a place, " + where] += 1
            c["line to a place, open to rounds and closed to the eye"] += where == "open" and 'eye=["open' not in line
        elif "covering burst" in line:
            c["bursts, " + re.search(r"at=(.*?) age", line).group(1)] += 1
        elif "covering point refused" in line:
            c["place refused, " + re.search(r"reason=(.*?)\"?$", line.strip()).group(1)] += 1
        elif "covering lane-blocked" in line:
            c["corridor refused"] += 1
        elif "covering end" in line:
            c["ended, " + re.search(r"reason=(.*?)\"?$", line.strip()).group(1)] += 1
    print(path.split("/")[-1], dict(c))
    tot += c
print("fights", fights)
for k, v in sorted(tot.items()):
    print(f"{v:5d}  {k}")
