"""What a second of each state costs: hits, deaths and rounds, plain and compared inside strata.

    python3 -I states.py PANELS [--group K80] [--arms B|all] [--until 20]
"""
import argparse
from collections import defaultdict
from math import exp, log
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import fights  # noqa: E402

PARTS = 40    # missions in this many lots; the error comes from leaving out one lot at a time


def tally(m):
    cells = defaultdict(lambda: [0.0, 0, 0, 0])
    for s in m["squads"]:
        for u in s["men"]:
            segs = list(fights.segments(s, u))
            hits, shots = fights.pour(u["hits"], segs), fights.pour(u["shots"], segs)
            for k, (a, b, row, running, held, foes) in enumerate(segs):
                name = fights.state(row, running, held)
                key = (s["arm"], name, row["stance"], max(e for e in fights.EDGES if e <= a + 1e-9), foes, int(row["seen"]), u["i"], int(u["hits"] != [] and u["hits"][0] < a))
                c = cells[key]
                c[0] += b - a
                c[1] += hits[k]
                c[2] += u["died"] is not None and k == len(segs) - 1 and u["died"] <= b + 0.011
                c[3] += shots[k]
    return dict(panel=m["panel"], mission=m["mission"], fps=m["fps"], cells=dict(cells), squads=[s["arm"] for s in m["squads"]])


def lots(ms):
    out = [defaultdict(lambda: [0.0, 0, 0, 0]) for _ in range(PARTS)]
    for k, m in enumerate(sorted(ms, key=lambda m: (m["panel"], m["mission"]))):
        for key, c in m["cells"].items():
            mine = out[k % PARTS][key]
            for j in range(4):
                mine[j] += c[j]
    return out


def jack(fn, parts):
    """fn over all lots, and the error from leaving out each in turn. fn takes the merged cells."""
    def merged(skip):
        out = defaultdict(lambda: [0.0, 0, 0, 0])
        for k, p in enumerate(parts):
            if k != skip:
                for key, c in p.items():
                    mine = out[key]
                    for j in range(4):
                        mine[j] += c[j]
        return out
    value = fn(merged(-1))
    got = [fn(merged(k)) for k in range(len(parts))]
    if value is None or None in got:
        return value, float("nan")
    mu = sum(got) / len(got)
    return value, ((len(got) - 1) / len(got) * sum((x - mu) ** 2 for x in got)) ** 0.5


def ratio(cells, one, other, strata, what=1):
    """Mantel-Haenszel ratio of the rate in state one to that in the other, on the log scale. strata picks from the key."""
    table = defaultdict(lambda: [0.0, 0, 0.0, 0])
    for key, c in cells.items():
        side = 0 if one(key) else 2 if other(key) else None
        if side is not None:
            t = table[strata(key)]
            t[side] += c[0]
            t[side + 1] += c[what]
    up = sum(t[1] * t[2] / (t[0] + t[2]) for t in table.values() if t[0] + t[2])
    down = sum(t[3] * t[0] / (t[0] + t[2]) for t in table.values() if t[0] + t[2])
    return log(up / down) if up and down else None


def show(parts, one, other, strata, what=1):
    v, e = jack(lambda c: ratio(c, one, other, strata, what), parts)
    return "      -       " if v is None else f"{exp(v):5.2f} [{exp(v - 2 * e):.2f}, {exp(v + 2 * e):.2f}]"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("panels", type=Path)
    parser.add_argument("--group", default="K80")
    parser.add_argument("--arms", default="B")
    parser.add_argument("--until", type=float, default=20)
    parser.add_argument("--fps", type=int)
    args = parser.parse_args()
    ms, slow = fights.every(tally, args.panels, args.group.split(","))
    ms = [m for m in ms if not args.fps or m["fps"] == args.fps]
    arms = None if args.arms == "all" else args.arms.split(",")
    keep = lambda key: (arms is None or key[0] in arms) and 0 <= key[3]
    for m in ms:
        m["cells"] = {k: c for k, c in m["cells"].items() if keep(k)}
    men = 6 * sum(arms is None or a in arms for m in ms for a in m["squads"])
    print(f"{args.group}, arms {args.arms}: {len(ms)} missions, {men} soldiers, {len(slow)} left out for frame rate")
    names = ["run", "kneels, sees", "stands, sees", "lies, sees", "held, sees", "kneels, blind", "stands, blind", "lies, blind", "held, blind", "walking"]
    for until in (10, args.until):
        print(f"\nFirst {until:.0f} s. Seconds a soldier, then per second: hits, deaths, rounds; and hits a second while an ambusher has a view of him")
        for name in names:
            t = [0.0, 0, 0, 0]
            v = [0.0, 0]
            for m in ms:
                for key, c in m["cells"].items():
                    if key[1] == name and key[3] < until:
                        t = [x + y for x, y in zip(t, c)]
                        if key[5]:
                            v = [v[0] + c[0], v[1] + c[1]]
            if t[0]:
                print(f"  {name:14s} {t[0] / men:5.2f} s   hits {t[1] / t[0]:.3f}   deaths {t[2] / t[0]:.3f}   rounds {t[3] / t[0]:.2f}   in view {v[0] / t[0]:.0%} of it, hits then {v[1] / max(v[0], 1e-9):.3f}")
    for m in ms:
        m["cells"] = {k: c for k, c in m["cells"].items() if k[3] < args.until}
    parts = lots(ms)
    is_ = lambda *states: lambda key: key[1] in states
    knee = is_("kneels, sees")
    levels = [("nothing", lambda k: 0), ("time", lambda k: k[3]), ("time, ambushers alive", lambda k: k[3:5]),
              ("+ place in the squad, hit before", lambda k: k[3:5] + k[6:8]), ("time, alive, how many view him", lambda k: k[3:6]),
              ("+ place in the squad", lambda k: k[3:7]), ("+ whether hit before", lambda k: k[3:8])]
    pairs = [("run", is_("run")), ("prone, sees", is_("lies, sees")), ("standing, sees", is_("stands, sees")), ("held, sees", is_("held, sees")),
             ("held or prone, blind", is_("held, blind", "lies, blind")), ("held, blind", is_("held, blind")),
             ("at the place, all", is_("held, sees", "held, blind"))]
    for what, word in ((1, "hits"), (2, "deaths")):
        print(f"\n{word} against kneeling with a view, first {args.until:.0f} s, ratio [two standard errors either way], holding equal:")
        print(f"{'':36s}" + "".join(f"{p[0]:>24s}" for p in pairs))
        for label, strata in levels:
            print(f"  {label:34s}" + "".join(f"{show(parts, p[1], knee, strata, what):>24s}" for p in pairs))
        seen = lambda f: lambda k: k[5] > 0 and f(k)
        print(f"  {'only while seen, all the above':34s}" + "".join(f"{show(parts, seen(p[1]), seen(knee), levels[-1][1], what):>24s}" for p in pairs))
    print("\nRun against kneeling with a view, hits, by time since contact (ambushers alive, views, place in the squad held equal)")
    for lo, hi in ((0, 2), (2, 5), (5, 10), (10, 20)):
        inside = lambda f: lambda k: lo <= k[3] < hi and f(k)
        print(f"  {lo:2d}-{hi:<2d} s  {show(parts, inside(is_('run')), inside(knee), lambda k: k[3:7])}")
    print("Run against kneeling with a view, hits, by the stance on the run")
    for st in "SCP":
        print(f"  {st}  {show(parts, lambda k: k[1] == 'run' and k[2] == st, knee, lambda k: k[3:7])}")


if __name__ == "__main__":
    main()
