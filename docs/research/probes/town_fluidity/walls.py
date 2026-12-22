"""Where soldiers went through something solid, and whether the path they were on already did. Standard library only.

walls.py DIRECTORY [DIRECTORY ...]     *_paths arms also say what each path looked like
"""
import argparse
import collections
import math
from pathlib import Path
from statistics import median

import read


def off_path(point, line):
    """Metres from a point to a polyline."""
    best = math.inf
    for (ax, ay), (bx, by) in zip(line, line[1:]):
        dx, dy = bx - ax, by - ay
        k = max(0, min(1, ((point[0] - ax) * dx + (point[1] - ay) * dy) / max(dx * dx + dy * dy, 1e-9)))
        best = min(best, math.dist(point, (ax + k * dx, ay + k * dy)))
    return best


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directories", nargs="+", type=Path)
    args = parser.parse_args()
    seen = collections.defaultdict(lambda: collections.defaultdict(list))
    for folder in args.directories:
        for file in sorted(folder.glob("*.rpt.gz")):
            meta, squads, rows = read.load(file)
            if not meta["ok"] or meta["scene"] not in ("travel", "aware", "contact", "march") or not all(s["checked"] for s in squads.values()):
                continue
            out = seen[meta["scene"], meta["arm"]]
            paths = collections.defaultdict(list)
            for who, t, mode, leads, long, bad, points in rows["path"]:
                paths[who].append((t / 100, mode, long, bad, [(x / 10, y / 10) for x, y in points]))
                out["leader" if leads else "follower", mode].append((long, bad >= 0))
            for index, s in squads.items():
                out["walked"].append(6 * read.leg(s["times"], s["tracks"], s["goal"], 0, len(s["times"]))["walked"])
                last = {}
                for t, i, model in sorted(s["crossed"]):
                    if t - last.get(i, -9) > 1.5:
                        out["passages"].append(i == 0)
                        k = read.index_at(s["times"], t)
                        mine = [p for p in paths[6 * index + i] if p[0] <= t]
                        if mine:
                            when, mode, long, bad, line = mine[-1]
                            here = s["tracks"][i][k]
                            out["cause"].append((round(t - when, 1), mode, long, bad >= 0, round(off_path(here, line), 1), model))
                    last[i] = t
    for (scene, arm), out in seen.items():
        n, km = len(out["passages"]), sum(out["walked"]) / 1000
        print(f"\n{scene} {arm}: {n} passages in {km:.0f} km, {n / km:.2f} per km, {sum(out['passages'])} by leaders")
        for key in sorted(k for k in out if isinstance(k, tuple)):
            rows = out[key]
            print(f"  {key[0]} paths planned in {('CARELESS', 'SAFE', 'AWARE', 'COMBAT', 'STEALTH')[key[1]]}: {len(rows)}, median {median(r[0] for r in rows):.0f} m,"
                  f" {100 * sum(r[1] for r in rows) / len(rows):.1f}% run through something solid")
        cause = out["cause"]
        if cause:
            print(f"  passages on such a path {sum(c[3] for c in cause)} of {len(cause)}, within 1 m of the path {sum(c[4] <= 1 for c in cause)},"
                  f" planned in AWARE {sum(c[1] == 2 for c in cause)}, median {median(c[0] for c in cause):.1f} s after planning")


if __name__ == "__main__":
    main()
