"""What happened in the seconds around each recovery order, against the same soldiers' ticks without one. Standard library only.

orders.py RUNS SCENE. Rows pool soldiers and are descriptive: orders go to men who already met the routine's conditions.
"""
import collections
import math
from pathlib import Path
import sys

import read

NEXT = 6


def effects(squad, stop):
    times, tracks = squad["times"], squad["tracks"]
    given = collections.defaultdict(list)
    for t, who, kind, _, _ in squad["orders"]:
        if kind != "alarm":
            given[who].append((t, kind))
    for who, track in enumerate(tracks):
        moments = [(t, kind) for t, kind in given[who]]
        # Every third second with no order in the window before or after it stands in for "left alone".
        moments += [(t, "none") for t in range(3, int(stop) - NEXT, 3) if all(abs(t - o) > NEXT for o, _ in given[who])]
        for t, kind in moments:
            if not 2 <= t < stop - NEXT:
                continue
            k = read.index_at(times, t)
            speed = lambda i: math.dist(track[i], track[i + 2]) / (times[i + 2] - times[i])
            before = math.dist(track[k - 4], track[k]) / (times[k] - times[k - 4])
            went = max(math.dist(track[k], track[i]) for i in range(k, min(k + 4 * NEXT, len(track))))
            yield ("leader" if who == 0 else "follower", kind, "moving" if before > 1 else "still" if before < 0.3 else "slow",
                   min(speed(i) for i in range(k, k + 6)) < 0.3, went >= 3)


def main():
    runs, scene = Path(sys.argv[1]), sys.argv[2]
    arms = collections.defaultdict(collections.Counter)
    for path in sorted(runs.glob(f"{scene}-*.rpt.gz")):
        meta, squads, _ = read.load(path)
        if meta["ok"]:
            for squad in squads.values():
                for role, kind, state, stopped, went in effects(squad, squad["edited"]):
                    cell = arms[meta["arm"], role, kind, state]
                    cell["n"] += 1
                    cell["stopped"] += stopped
                    cell["went"] += went
    print(f"| Build | Who | Order | State before | Times | Stopped within 1.5 s | Went 3 m within {NEXT} s |\n| --- | --- | --- | --- | ---: | ---: | ---: |")
    for (arm, role, kind, state), c in sorted(arms.items()):
        if state != "slow" and c["n"] >= 20:
            print(f"| {arm} | {role} | {kind} | {state} | {c['n']} | {100 * c['stopped'] / c['n']:.0f}% | {100 * c['went'] / c['n']:.0f}% |")


if __name__ == "__main__":
    main()
