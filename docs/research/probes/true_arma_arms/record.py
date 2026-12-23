"""Recount the hand-back record's plain rows by whether the squad walked on or turned back after the first contact.

    python3 -I record.py AB_RUN_DIR [AB_RUN_DIR ...]     directories with the rows.csv of bench_combat_order runs
"""
from collections import defaultdict
import csv
from pathlib import Path
import statistics as st
import sys

cells, lanes = defaultdict(list), defaultdict(lambda: [0, 0])
for d in sys.argv[1:]:
    for r in csv.DictReader(open(Path(d) / "rows.csv")):
        if not r["scenario"].endswith("_vanilla"):
            continue
        back = float(r["meanNorth"]) < 0
        lanes[r["scenario"], r["trial"]][back] += 1
        for group in ("all", "turned back" if back else "walked on"):
            cells[r["scenario"], group].append(r)
for (scenario, group), rows in sorted(cells.items()):
    out = []
    for name in ("meanNorth", "shots", "hits", "dead"):
        values = [float(r[name]) for r in rows if r.get(name) not in (None, "", "na")]
        if values:
            out.append(f"{name} {st.mean(values):.1f} (sd {st.pstdev(values):.0f})")
    print(f"{scenario:24}{group:12}{len(rows):4}  " + "  ".join(out))
print("walked on / turned back by lane:", {f"{s} {t}": v for (s, t), v in sorted(lanes.items())})
