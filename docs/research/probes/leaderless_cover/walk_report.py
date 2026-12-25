"""Sums up walk.sqf over any number of RPTs, per case: walk_report.py RPT..."""
import re
import statistics
import sys

LINE = re.compile(
    r"walk (?P<kind>\w+) \| speed \S+, accepted \w+, at the spot (?P<there>\S+) s, over after (?P<over>\S+) s: (?P<end>.*?) \| "
    r"towards the dead man (?P<to>\S+) m \| led again after (?P<named>\S+) s, then (?P<off>\S+) m from the spot, STOP after (?P<stop>\S+) s \| "
    r"left the spot (?P<left>\S+) s after arriving, (?P<after>\S+) s after")
rows = [m.groupdict() for path in sys.argv[1:] for line in open(path, errors="replace") if "[CM]" in line for m in [LINE.search(line)] if m]


def span(values):
    return f"{statistics.median(values):.2f} ({min(values):.2f} to {max(values):.2f})" if values else "-"


for kind in dict.fromkeys(r["kind"] for r in rows):
    mine = [r for r in rows if r["kind"] == kind]
    if kind == "led":
        print(f"led: {len(mine)}, at the spot {sum(float(r['there']) >= 0 for r in mine)}, left after {span([float(r['left']) for r in mine if float(r['left']) >= 0])} s")
        continue
    window = [r for r in mine if float(r["named"]) - max(float(r["there"]), 0) > 6]
    held = [r for r in window if 0 <= float(r["there"]) and 0 <= float(r["off"]) < 2]
    to = [float(r["to"]) for r in window]
    print(f"{kind}: {len(mine)}, with a window {len(window)}, reached the spot {sum(0 <= float(r['there']) < 12 for r in window)}, "
          f"there at the promotion {len(held)}, towards the dead man {span(to)} m, more than 3 m {sum(v > 3 for v in to)}; "
          f"STOP after {span([float(r['stop']) for r in held if float(r['stop']) >= 0])} s, "
          f"left {span([float(r['after']) for r in held if float(r['after']) >= 0])} s after the promotion")
