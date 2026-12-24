"""Results of the two contact postures: kills, deaths and stance changes by arm, against the shipped arm.

    python3 -I read_postures.py DIR [DIR ...] [--window 60] [--ref B] [--contrast A1,A2 B1,B2] [--stance]
                                 [--waves 0]

DIR holds the logs of run.py. The unit is the squad; arms are compared inside each mission and the standard error is
that of the per-mission differences. A mission with any wave below 55 fps (60 fps runs) or 27 fps (30 fps runs) is
left out and named. --contrast gives the mean of the first arms minus the mean of the second, paired the same way.
--waves keeps only the waves
named: a later wave fights beside ground that has already seen a fight. --stance counts changes of stance a soldier, the share of rounds fired within 2 s of one, and hits a round.
"""
import argparse
from collections import defaultdict
from pathlib import Path
from statistics import mean
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
from read_arms import foes_of, measure, read, se  # noqa: E402

KEYS = ["kills", "cleared", "deaths", "hits taken", "rounds", "enemy rounds", "s|still, cannot see"]


def stances(squad, window):
    """Per soldier: changes of stance, rounds, and rounds within 2 s of a change; for the squad: hits on the enemy."""
    events = squad["ev"]
    first = min((min(v) for (kind, i), v in events.items() if kind == "shot" and i >= 10 and v), default=None)
    if first is None:
        return {}
    inside = lambda t: first <= t < first + window
    rows, out = defaultdict(list), defaultdict(float)
    for row in squad["rows"]:
        rows[row["idx"]].append(row)
    for i in range(6):
        changes = [b["t"] for a, b in zip(rows[i], rows[i][1:]) if a["stance"] != b["stance"]]
        out["changes"] += sum(map(inside, changes)) / 6
        for t in filter(inside, events["shot", i]):
            out["fired"] += 1 / 6
            out["soon"] += (min((t - c for c in changes if c <= t), default=99) < 2) / 6
    out["on target"] = sum(sum(map(inside, events["taken", i])) for i in foes_of(squad))
    return out


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("dirs", nargs="+", type=Path)
    parser.add_argument("--window", type=float, default=60)
    parser.add_argument("--ref", default="B")
    parser.add_argument("--contrast", nargs=2, metavar=("ARMS", "ARMS"))
    parser.add_argument("--stance", action="store_true")
    parser.add_argument("--waves", help="comma-separated, for example 0 for first waves only")
    args = parser.parse_args()

    by, slow = defaultdict(lambda: defaultdict(list)), []
    for folder in args.dirs:
        for path in sorted(folder.glob("*.rpt")):
            squads = read(path)
            fps = min(s["perf"][0] for s in squads)
            if fps < (55 if squads[0]["meta"]["fps"] == 60 else 27):
                slow.append(f"{folder.name}/{squads[0]['mission']}")
                continue
            for squad in squads:
                if args.waves and str(squad["wave"]) not in args.waves.split(","):
                    continue
                got = measure(squad, args.window)
                if got:
                    by[folder.name, squad["mission"]][squad["arm"]].append(
                        {**got, **(stances(squad, args.window) if args.stance else {})})
    print(f"{len(by)} missions; left out for their frame rate: {', '.join(slow) or 'none'}")

    def paired(first, second, key):
        side = lambda arms, name: mean(mean(m.get(key, 0) for m in arms[a]) for a in name if arms.get(a))
        diffs = [side(arms, first) - side(arms, second) for arms in by.values()
                 if any(arms.get(a) for a in first) and any(arms.get(a) for a in second)]
        return f"{mean(diffs):+.2f}±{se(diffs):.2f}" if len(diffs) > 1 else ""

    keys = KEYS + (["changes"] if args.stance else [])
    if args.contrast:
        first, second = (names.split(",") for names in args.contrast)
        for key in keys:
            print(f"{key:20s} {paired(first, second, key)}")
        return
    print(f"{'arm':14s}{'n':>4s}" + "".join(f"{k:>20s}" for k in keys)
          + (f"{'share<2s':>10s}{'hits/round':>12s}" if args.stance else ""))
    for arm in sorted({a for arms in by.values() for a in arms}, key=lambda a: (a != args.ref, a)):
        squads = [m for arms in by.values() for m in arms.get(arm, [])]
        cells = [f"{mean(m.get(k, 0) for m in squads):.2f}" + ("" if arm == args.ref else f" ({paired([arm], [args.ref], k)})")
                 for k in keys]
        line = f"{arm:14s}{len(squads):4d}" + "".join(f"{c:>20s}" for c in cells)
        if args.stance:
            fired = mean(m.get("fired", 0) for m in squads)
            line += f"{mean(m.get('soon', 0) for m in squads) / fired:10.2f}{mean(m.get('on target', 0) for m in squads) / 6 / fired:12.3f}"
        print(line)


if __name__ == "__main__":
    main()
