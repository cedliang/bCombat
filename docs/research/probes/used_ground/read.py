"""Tables from the logs of run.py.

    python3 docs/research/probes/used_ground/read.py DIR_OR_LOG... [--routes]

A walk is deflected when its planned route leaves the straight line by more than 28 m. On fresh ground the most is 16 m, except from
one start (lane 8, 600 m east) with exactly 28 m in both arms.
"""
import argparse
from collections import defaultdict
import json
from pathlib import Path
import re

LIMIT = 28
WALK = re.compile(r"\[UG\] walk (\d+) (\w+) wait=(\d+) dx=(\S+) dy=(\S+) x10=(\S+) y10=(\S+) dev=(\S+) n=(\d+) len=(\d+) end=(-?\d+)")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("paths", nargs="+", type=Path)
    parser.add_argument("--routes", action="store_true", help="every route's farthest point off the line instead of counts")
    parser.add_argument("--cases", action="store_true", help="keep a case's number, where it is not a repeat but the seconds of its cleanup")
    args = parser.parse_args()
    cells, before, changed, missions = defaultdict(list), {}, defaultdict(list), defaultdict(set)
    for path in sorted(f for p in args.paths for f in (p.glob("*.rpt") if p.is_dir() else [p])):
        lines = path.read_text(errors="replace").splitlines()
        meta = json.loads(lines[0])
        if not meta["ok"]:
            print("left out, failed:", path.name)
            continue
        arm = meta["arm"] + ("" if meta.get("reset", "none") == "none" else "+" + meta["reset"])
        for line in lines[1:]:
            if "[UG] reset" in line:
                print(path.parent.name, path.name, line[line.index("[UG]") + 5:])
            if not (m := WALK.search(line)):
                continue
            case, wait, at = (m[2] if args.cases else m[2].rstrip("0123456789")), int(m[3]), (int(m[4]), int(m[5]))
            planned = int(m[9]) > 0
            dev = float(m[8]) if planned else None
            cells[arm, case, wait].append((at, dev, float(m[6])))
            missions[arm, case, wait].add(path)
            key = (path, m[1], at)
            before.setdefault(key, dev)
            if None not in (dev, before[key]):
                changed[arm, case, wait].append(abs(dev - before[key]))
    offsets = sorted({at for v in cells.values() for at, _, _ in v}, key=lambda a: (a[1], a[0]))
    print("arm case wait missions | " + " ".join(f"{x},{y}" for x, y in offsets) + " | all | not planned | same route as after the first wait")
    for (arm, case, wait), walks in sorted(cells.items()):
        row = []
        for at in offsets:
            devs = [d for a, d, _ in walks if a == at and d is not None]
            row.append(",".join(f"{d:.0f}" for d in devs) if args.routes else f"{sum(abs(d) > LIMIT for d in devs)}/{len(devs)}")
        devs = [d for _, d, _ in walks if d is not None]
        same = changed[arm, case, wait]
        print(f"{arm} {case} {wait} {len(missions[arm, case, wait])} | {' '.join(row)} | {sum(abs(d) > LIMIT for d in devs)}/{len(devs)} | "
              f"{len(walks) - len(devs)} | {sum(c <= 4 for c in same)}/{len(same)}")


if __name__ == "__main__":
    main()
