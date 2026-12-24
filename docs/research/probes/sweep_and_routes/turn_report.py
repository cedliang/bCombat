"""Hop turns by load, from a log of turn_load.sqf: turn_report.py LOG..."""
import collections
import re
import statistics as st
import sys

for path in sys.argv[1:]:
    rows, info, burn = collections.defaultdict(list), collections.defaultdict(list), None
    for line in open(path, errors="replace"):
        if m := re.search(r"burn (\d+) begins", line):
            burn = int(m[1])
        elif m := re.search(r"burn (\d+) ends: frames \d+, mean ms ([\d.]+), short field ([\d.]+)", line):
            info[burn].append((float(m[2]), float(m[3])))
            burn = None
        elif burn is not None and "BENCH" in line and "long_turn" in line:
            rows[burn].append(line)
    print(path)
    for burn in sorted(rows):
        value = lambda key: [float(m[1]) for line in rows[burn] if (m := re.search(rf"\b{key}=([-\d.]+)", line))]
        delay = value("delay")
        print(f"  held up {burn:2} ms: {len(delay)} hops, frame {st.mean(a for a, _ in info[burn]):.1f} ms, short field {st.mean(b for _, b in info[burn]):.2f};"
              f" turn {st.mean(delay):.3f} s ({min(delay):.3f} to {max(delay):.3f})" if delay else f"  held up {burn}: no rows")
