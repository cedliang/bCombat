"""Do soldiers stand still more while the spot they are heading for is moving? Quiet travel before the edit, once a second.

moving_spot.py RUNS ARM...
"""
import collections
import math
from pathlib import Path
import sys

import read


def main():
    runs, arms = Path(sys.argv[1]), sys.argv[2:]
    print("| Arm | Soldier | Planned spot | Seconds | Standing still | Standing, off within 3 s | Walking, stopped within 3 s |")
    print("| --- | --- | --- | ---: | ---: | ---: | ---: |")
    for arm in arms:
        count = collections.defaultdict(lambda: [0, 0, 0, 0, 0])
        for path in sorted(runs.glob(f"travel-*-{arm}.rpt.gz")):
            for squad in read.load(path)[1].values():
                times, tracks, slow = squad["times"], squad["tracks"], squad["slow"]
                at = lambda i, t: tracks[i][min(read.index_at(times, t), len(times) - 1)]
                speed = lambda i, t: math.dist(at(i, t), at(i, t + 1))
                keys = [k for k in sorted(slow) if 0 < k < 146]
                for k, earlier in zip(keys[2:], keys):
                    for i in range(6):
                        now, then = slow[k][i], slow[earlier][i]
                        # Followers in formation, leaders on the route, at least 5 m to go.
                        if not now or not then or now["plan"] != then["plan"] or now["plan"] != (1 if i else 2):
                            continue
                        spot = (now["px"], now["py"])
                        if math.dist(at(i, k), spot) < 5:
                            continue
                        moved = math.dist(spot, (then["px"], then["py"])) / (k - earlier) >= 0.25
                        row, v = count["follower" if i else "leader", "moving" if moved else "fixed"], speed(i, k)
                        soon = [speed(i, k + j) for j in (1, 2, 3)]
                        row[0] += 1
                        if v < 0.3:
                            row[1] += 1
                            row[2] += max(soon) > 1
                        elif v > 1:
                            row[3] += 1
                            row[4] += min(soon) < 0.3
        for (who, spot), (n, still, off, walking, stopped) in sorted(count.items()):
            print(f"| {arm} | {who} | {spot} | {n} | {100 * still / n:.0f}% | {100 * off / max(still, 1):.0f}% | {100 * stopped / max(walking, 1):.0f}% |")


if __name__ == "__main__":
    main()
