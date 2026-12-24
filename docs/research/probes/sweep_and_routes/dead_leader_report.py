"""Per scene and order: accepted before the promotion or not, from the [CM] lines of dead_leader.sqf: dead_leader_report.py LOG..."""
import collections
import re
import sys

rows = collections.defaultdict(list)
named = collections.defaultdict(list)
for path in sys.argv[1:]:
    for line in open(path, errors="replace"):
        m = re.search(r"\| (quiet|combat|apart) \| ([^|]+) \| command before (.*), at once (.*), after 0.5 s (.*)\. \| before the promotion: moved ([\d.]+) m, first step after"
                      r" ([-\d.]+) s, mate moved ([\d.]+) m \| new leader after ([-\d.]+) s, command then (.*), moved ([-\d.]+) m in the next 6 s(, named before)?", line)
        if m:
            scene, order, before, once, later, moved, first, _, after, then, onward, early = m.groups()
            rows[order, scene].append((bool(early), before, once, later, float(moved), float(after), then, float(onward)))
            if not early and float(after) >= 0:
                named[scene].append(float(after))
print("order, scene: lanes with the order before the promotion; command changed at once or within 0.5 s; moved over 1 m before the promotion; command changed after it")
for (order, scene), lanes in rows.items():
    late = [x for x in lanes if not x[0]]
    print(f"{order:22} {scene:7} {len(late)}; {sum(x[2] != x[1] or x[3] != x[1] for x in late)}; {sum(x[4] > 1 for x in late)}; {sum(x[6] != x[1] for x in late)}")
for scene, times in named.items():
    print(f"{scene}: new leader after", " ".join(f"{t:.1f}" for t in sorted(times)))
