"""How soldiers without an order spend a fight: living seconds of the side with no waypoint, by command, screen and view.

    python3 -I docs/research/probes/blind_hold/standing.py RUN_DIR [RUN_DIR ...] [--side head]

RUN_DIR is a run of `tools/run_tests.py ab` over `waypointless_shift_24v24` or `close_free_24v24`, whose squads 0 to 2 have
no orders. Reads the observer's sample of each second (BTF_TICK), from the tenth second on. Screened: two of three torso
points hidden from the enemy that matters most to him. View: a line of sight to one of the enemies the observer tests.
"""
import argparse
import ast
import collections
import re
from pathlib import Path

LINE = re.compile(r'"\[BTF_TICK\] (\[.*\])"')
COMMAND = {0: "no command", 1: "MOVE", 2: "STOP, a hold", 3: "Arma's attack"}

parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
parser.add_argument("runs", nargs="+", type=Path)
parser.add_argument("--side", choices=["base", "head"], default="base")
args = parser.parse_args()

states, commands, fights = collections.Counter(), collections.Counter(), 0
for run in args.runs:
    for log in sorted(run.glob(f"{args.side}-s*.log")):
        fights += 1
        with open(log, errors="replace") as lines:
            for found in filter(None, map(LINE.search, lines)):
                second, squad, soldiers = ast.literal_eval(found[1])
                if second < 10 or squad > 2:
                    continue
                for s in soldiers:
                    if len(s) < 17 or not s[11]:
                        continue
                    states["screened" if s[12] >= 2 else "in the open", "a view" if s[13] else "no view"] += 1
                    commands[COMMAND.get(s[7], "other")] += 1
total = sum(states.values())
print(f"{fights} fights, {total} living seconds")
for (screen, view), n in states.most_common():
    print(f"  {screen}, {view}: {n / total:.0%}")
for name, n in commands.most_common():
    print(f"  {name}: {n / total:.0%}")
