"""Lean opportunities from bench_lean's [lean opp] rows. Usage: python3 opp.py <log>... [--scenario NAME]

One row is logged at 2 Hz while a held neutral kneel has an opportunity: a lean would see the opponent's actual
position, screened, while the kneel does not. Per scenario and lane: the samples, the time span, the soldier's own
opening age at those moments (-1: no usable personal sighting), how often the mechanism itself offered a lean,
and how far his estimate was from the opponent (m, 2D).
"""
import sys
from collections import defaultdict
from math import hypot
sys.path.insert(0, __file__.rsplit("/", 1)[0])
from sqfrows import rows


def main(argv):
    scen = argv[argv.index("--scenario") + 1] if "--scenario" in argv else None
    paths = [a for i, a in enumerate(argv) if not a.startswith("--") and (i == 0 or argv[i - 1] != "--scenario")]
    lanes = defaultdict(list)
    for n, path in enumerate(paths):
        for shard, r in rows(path, "lean opp"):
            if scen and r[0] != scen:
                continue
            lanes[(r[0], n, shard, r[1])].append(r)
    total = defaultdict(lambda: [0, 0, 0, None])
    for key in sorted(lanes):
        rs = lanes[key]
        ages = [r[4] for r in rs]
        known = [a for a in ages if a >= 0]
        errs = [hypot(r[6][0] - r[7][0], r[6][1] - r[7][1]) for r in rs if r[7]]
        offered = sum(1 for r in rs if r[5])
        print(f"{key[0]:18} run {key[1]} {key[2]:8} lane {key[3]}  n={len(rs):3}  t {rs[0][2]:5.1f}-{rs[-1][2]:5.1f}"
              f"  {'/'.join(sorted(set(r[3] for r in rs)))}  age {min(known) if known else -1:5.1f}-{max(known) if known else -1:5.1f}"
              f"  unknown {len(ages) - len(known):3}  offered {offered:3}  estimate off {min(errs) if errs else -1:4.1f}-{max(errs) if errs else -1:4.1f} m")
        t = total[key[0]]
        t[0] += len(rs)
        t[1] += offered
        t[2] += sum(1 for a in known if a <= 2)
        t[3] = min(known) if t[3] is None and known else (min(t[3], min(known)) if known else t[3])
    for name, t in total.items():
        print(f"{name}: {t[0]} samples, {t[2]} with an opening age of 2 s or less, {t[1]} offered, youngest age {t[3]}")


if __name__ == "__main__":
    main(sys.argv[1:])
