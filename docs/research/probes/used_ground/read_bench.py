"""Chained against fresh missions, from the logs of bench.py.

    python3 docs/research/probes/used_ground/read_bench.py DIR... [--all]

Routes: a soldier's first planned route of 60 m or more is deflected when it leaves the straight line by 24 m or more beyond the most any
route of that scene does in fresh missions, and a leader is aside when he stands 8 m or more farther beside the line to his waypoint
after 15 s than any does in fresh missions. Metrics: the mean of a mission's trials is one value, and a difference is printed from 2.5
standard errors (Welch), or for every metric with --all. The first scene of a chained mission has seen no fight and is the control.
"""
import argparse
from collections import defaultdict
import json
import math
from pathlib import Path
import re
import statistics
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[4] / "tools"))
import run_tests as harness  # noqa: E402

ROUTE = re.compile(r"\[UG\] route (\d+) (\S+) side=(\S+) lead=(\d) t=(\S+) x=(\S+) y=(\S+) ex=\S+ ey=\S+ dev=(\S+) span=(\d+) len=(\d+)")
LEAD = re.compile(r"\[UG\] lead (\d+) (\S+) side=(\S+) x=(\S+) y=(\S+) along=(\S+) beside=(\S+) span=(\d+) mode=(\w+)")
IDS = {"bench", "scenario", "trial", "rep"}


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("paths", nargs="+", type=Path)
    parser.add_argument("--all", action="store_true")
    args = parser.parse_args()
    routes, leads, values, order = defaultdict(list), defaultdict(list), defaultdict(list), {}
    for path in sorted(f for p in args.paths for f in p.glob("*.rpt")):
        lines = path.read_text(errors="replace").splitlines()
        meta = json.loads(lines[0])
        if not meta["ok"]:
            print("left out, failed:", path.parent.name, path.name)
            continue
        if meta["arm"] in ("chained", "reset"):
            order.update({key: i for i, key in enumerate(meta["scenes"])})
        for m in filter(None, map(ROUTE.search, lines)):
            routes[m[2], meta["arm"]].append((abs(float(m[8])), m[3], int(m[4])))
        for m in filter(None, map(LEAD.search, lines)):
            leads[m[2], meta["arm"]].append((abs(float(m[7])), float(m[6])))
        cells = defaultdict(list)
        for row in harness.parse_bench_rows(lines):
            for key, value in row.items():
                try:
                    number = float(value)
                except ValueError:
                    continue
                if key not in IDS:
                    cells[f"{row['bench']}/{row['scenario']}", key].append(number)
        for (scene, key), found in cells.items():
            values[scene, key, meta["arm"]].append(statistics.mean(found))
    lates = sorted({a for *_, a in values if a.startswith("late")})
    for scene in {s for s, *_ in values} - set(order):
        order[scene] = 0
    for scene, at in sorted(order.items(), key=lambda x: (x[0].split("/")[0], x[1])):
        limit = 24 + max((d for d, *_ in routes[scene, "fresh"]), default=0)
        print(f"\n{scene} (scene {at + 1}{', control' if at == 0 else ''})")
        for arm in ("fresh", *lates, "chained", "reset"):
            if found := routes[scene, arm]:
                print(f"  {arm:8} {len(found)} routes, farthest off the line {max(d for d, *_ in found):.0f} m, deflected: "
                      f"{sum(d >= limit for d, *_ in found)} soldiers, {sum(d >= limit for d, _, lead in found if lead)}/{sum(l for *_, l in found)} leaders")
        aside = 8 + max((b for b, _ in leads[scene, "fresh"]), default=0)
        for arm in ("fresh", *lates, "chained", "reset"):
            if found := leads[scene, arm]:
                print(f"  {arm:8} {len(found)} leaders after 15 s: beside the line {statistics.median(b for b, _ in found):.0f} m median, {max(b for b, _ in found):.0f} most, "
                      f"along it {statistics.median(a for _, a in found):.0f} m median, aside {sum(b >= aside for b, _ in found)}")
        tried = 0
        for arm in (*lates, "chained", "reset"):
            for key in sorted({k for s, k, a in values if s == scene and a == arm}):
                a, b = values[scene, key, "fresh"], values[scene, key, arm]
                if min(len(a), len(b)) < 2:
                    continue
                tried += 1
                gap = statistics.mean(b) - statistics.mean(a)
                error = math.sqrt(statistics.variance(a) / len(a) + statistics.variance(b) / len(b))
                if args.all or (gap and abs(gap) >= 2.5 * error):
                    print(f"  {arm:8} {key}: fresh {statistics.mean(a):.2f} (n={len(a)}), {gap:+.2f} ±{error:.2f} (n={len(b)})" + (f" {abs(gap) / error:.1f} SE" if error else ""))
        print(f"  {tried} measures compared")


if __name__ == "__main__":
    main()
