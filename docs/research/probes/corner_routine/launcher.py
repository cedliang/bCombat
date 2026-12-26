"""The lanes of test_probe_launcher.sqf in a table: when a held man takes his launcher or his rifle to a vehicle.

    python3 -I docs/research/probes/corner_routine/launcher.py <server log> [...]
"""
import json
from pathlib import Path
import re
from statistics import median
import sys

rows = []
for name in sys.argv[1:]:
    for line in Path(name).read_text(errors="replace").splitlines():
        found = re.search(r"\[CLV\] (\[.*\])", line)
        if found:
            rows.append(json.loads(found[1]))


def when(group, column):
    values = [r[column] for r in group if r[column] >= 0]
    return f"{len(values)} of {len(group)}" + (f", {median(values):.1f} s ({min(values):.1f} to {max(values):.1f})" if values else "")


for arm in ("off", "on", "open"):
    for launcher in (True, False):
        for vehicle in ("APC", "Offroad"):
            lanes = [r for r in rows if r[0] == arm and (r[1] != "B_Soldier_F") == launcher and vehicle in r[2]]
            # The trace has three letters a second. The second one is his target as the vehicle came.
            for label, group in (("no target then", [r for r in lanes if r[-1][1] != "m"]), ("the rifleman is his target", [r for r in lanes if r[-1][1] == "m"])):
                if group:
                    print(f"{arm}, {'launcher' if launcher else 'rifle only'}, {vehicle}, {label}: fire his own after {median(r[5] for r in group):.2f} s; "
                          f"launcher in hand {when(group, 6)}; launch {when(group, 8)}; rifle at the vehicle {when(group, 10)}; "
                          f"timer on the launcher for {max(r[13] for r in group)} frames at most")
