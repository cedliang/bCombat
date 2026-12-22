"""What the squad was doing in its longest near-stall before the edit. Standard library only.

stalls.py RUNS [LEAST_SECONDS]. Quiet-travel missions; five of six soldiers within 5 m of where they stood. Descriptive.
"""
import collections
import math
from pathlib import Path
import sys
from statistics import mean

import read

MOVE = 1
KEYS = dict(span="Mean length, s", leader_ready="Leader held in place with a live MOVE to a point over 40 m off, share of it",
            follower_off="Some follower over 8 m from his place, share of it", followers_off="Followers over 8 m from their place",
            orders="Recovery orders a minute", ended="Ended before the edit")


def main():
    least = float(sys.argv[2]) if len(sys.argv) > 2 else 60
    arms = collections.defaultdict(list)
    for path in sorted(Path(sys.argv[1]).glob("travel-*.rpt.gz")):
        meta, squads, _ = read.load(path)
        if not meta["ok"]:
            continue
        for squad in squads.values():
            times, tracks, goal = squad["times"], squad["tracks"], squad["goal"]
            turn = read.index_at(times, squad["edited"])
            far = [math.dist(p, goal) >= 40 for p in tracks[0]]
            span, a, b = read.longest_hold(times, tracks, read.index_at(times, 0), turn, 5, valid=far)
            if span < least:
                arms[meta["arm"]].append(None)
                continue
            start, stop = times[a], times[b]
            cells = [c for t, c in sorted(squad["slow"].items()) if start + 3 <= t <= stop - 3]
            stayed = max(math.dist(tracks[0][a], tracks[0][k]) for k in range(a, b + 1)) <= 5
            place = [tracks[i][(a + b) // 2] for i in range(6)]
            slots = [[math.dist(place[i], (c[i]["px"], c[i]["py"])) for i in range(1, 6)] for c in cells]
            row = dict(
                span=span,
                # A live MOVE and a planned point more than 40 m off: the leader has somewhere to go and stands.
                leader_ready=mean(stayed and c[0]["command"] == MOVE and math.dist(place[0], (c[0]["px"], c[0]["py"])) > 40 for c in cells),
                follower_off=mean(max(s) > 8 for s in slots), followers_off=mean(sum(v > 8 for v in s) for s in slots),
                orders=60 * sum(start + 3 <= o[0] <= stop - 3 for o in squad["orders"]) / span,
                ended=float(stop < squad["edited"] - 1))
            arms[meta["arm"]].append(row)
    print("| Build | Squads | With one | " + " | ".join(KEYS.values()) + " |\n| --- |" + " ---: |" * (len(KEYS) + 2))
    for arm, rows in arms.items():
        held = [r for r in rows if r]
        if held:
            print(f"| {arm} | {len(rows)} | {len(held)} | " + " | ".join(f"{mean(r[k] for r in held):.2f}" for k in KEYS) + " |")


if __name__ == "__main__":
    main()
