"""Did later orders win? One row per arm and case from the challenge scene. Standard library only.

challenge.py RUNS
"""
import ast
import collections
import gzip
import math
from pathlib import Path
import sys

import read


def cases(path):
    with gzip.open(path, "rt") as f:
        for line in f:
            if "[TF] case " in line:
                yield ast.literal_eval(line.split("[TF] case ", 1)[1].strip().rstrip('"'))


def verdict(squad, case, at, who, to):
    """One value per soldier concerned, true when the later order won."""
    times, tracks = squad["times"], squad["tracks"]
    to = [to[i] - squad["origin"][i] for i in (0, 1)]
    here = lambda i, t: tracks[i][min(read.index_at(times, t), len(times) - 1)]
    end = times[-1]
    plan = lambda t, i: squad["slow"][min(squad["slow"], key=lambda k: abs(k - t))][i]
    old = squad["goal"]
    private = lambda t, i, p: plan(t, i)["plan"] == 2 and math.dist((plan(t, i)["px"], plan(t, i)["py"]), p) < 4
    everyone = range(6)
    if case == "edits":
        return [not private(at + 20, i, old) and not private(end, i, old) for i in everyone]
    if case == "deleted":
        return [math.dist(here(i, at + 5), old) - math.dist(here(i, end), old) < 15 for i in everyone]
    if case == "hold":
        return [math.dist(here(i, end), to) < 25 for i in everyone]
    if case in ("member", "leader"):
        near = min(math.dist(here(who, t), to) for t in times if t > at)
        return [near < 8 or private(end, who, to)]
    if case in ("stop", "path lock"):
        return [math.dist(here(who, end), here(who, at + 3)) < 4]
    if case == "calm":
        return [plan(t, i)["behaviour"] == 2 for i in everyone for t in (at + 10, end)]
    if case == "next":
        first = squad["way"][5]
        return [not private(end, i, first) and math.dist(here(i, end), first) > 8 for i in everyone]


def main():
    won = collections.defaultdict(list)
    gain = collections.defaultdict(list)
    for path in sorted(Path(sys.argv[1]).glob("challenge-*.rpt.gz")):
        meta, squads, _ = read.load(path)
        if not meta["ok"]:
            continue
        for index, case, at, who, to in cases(path):
            squad = squads[index]
            won[meta["arm"], case].append(verdict(squad, case, at / 100, who, to))
            k = read.index_at(squad["times"], at / 100)
            others = [i for i in range(6) if i != who]
            goal = [to[i] - squad["origin"][i] for i in (0, 1)] if case == "edits" else squad["goal"]
            gain[meta["arm"], case].append(sum(math.dist(squad["tracks"][i][k], goal) - math.dist(squad["tracks"][i][-1], goal) for i in others) / len(others))
    arms = list(dict.fromkeys(a for a, _ in won))
    names = list(dict.fromkeys(c for _, c in won))
    print("| Later order | " + " | ".join(arms) + " |\n| --- " + "| ---: " * len(arms) + "|")
    for case in sorted(names):
        cells = []
        for arm in arms:
            rows = won[arm, case]
            flat = [v for r in rows for v in r]
            cells.append(f"{sum(flat)}/{len(flat)}, {sum(gain[arm, case]) / max(1, len(rows)):+.0f} m" if flat else "")
        print(f"| {case} | " + " | ".join(cells) + " |")
    print("\nSoldiers or checks where the later order won, then the mean gain of the rest of the squad on its goal by the end.")


if __name__ == "__main__":
    main()
