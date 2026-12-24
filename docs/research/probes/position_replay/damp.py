"""Does his fire lower theirs without a kill? Hits on men in the open by how suppressed the living ambushers are.

    python3 -I damp.py PANELS [--groups U80,U200,K80,K200]

Men on one knee, standing or lying in the open, outside a run and a hold, whom an ambusher can see. All arms that fight.
Also what a place at a barrier gives: seconds seen and unseen, and hits, after a run that arrived.
"""
import argparse
from bisect import bisect_right
from collections import defaultdict
from math import exp
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import fights  # noqa: E402
from states import jack, lots, ratio  # noqa: E402

BANDS = (0, 0.05, 0.2, 0.5)


def tally(m):
    cells = defaultdict(lambda: [0.0, 0, 0, 0])
    after = defaultdict(lambda: [0.0, 0, 0, 0])
    for s in m["squads"]:
        clock, level = [t for t, _ in s["foe_sup"]], [v for _, v in s["foe_sup"]]
        band = lambda t: max(b for b in BANDS if b <= max(0.0, level[max(0, bisect_right(clock, t) - 1)] if level else 0.0))
        men = [list(fights.segments(s, u, 0, 20)) for u in s["men"]]
        for u, segs in zip(s["men"], men):
            hits = fights.pour(u["hits"], segs)
            for (a, b, row, running, held, foes), h in zip(segs, hits):
                name = fights.state(row, running, held)
                if name in ("kneels, sees", "stands, sees", "lies, sees") and row["seen"] and foes:
                    c = cells[band(a), max(e for e in fights.EDGES if e <= a + 1e-9), foes, u["i"], int(bool(u["hits"]) and u["hits"][0] < a), row["stance"],
                              sum(o["died"] is None or o["died"] > a for o in s["men"])]
                    c[0] += b - a
                    c[1] += h
            if s["arm"] == "B":
                for r in u["runs"]:
                    if r["end"] == "arrived" and 0 <= r["t"] < 20:
                        segs2 = list(fights.segments(s, u, r["ended"], r["ended"] + 7))
                        for (a, b, row, running, held, foes), h in zip(segs2, fights.pour([t for t in u["hits"] if t > r["ended"]], segs2)):
                            name = "holds and is seen" if held and row["seen"] else "holds unseen" if held else "gone on, seen" if row["seen"] else "gone on, unseen"
                            c = after[(name,)]
                            c[0] += b - a
                            c[1] += h
                        after[("runs",)][0] += 1
    return dict(panel=m["panel"], mission=m["mission"], cells=dict(cells), after=dict(after))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("panels", type=Path)
    parser.add_argument("--groups", default="U80,K80,U200,K200")
    args = parser.parse_args()
    for g in args.groups.split(","):
        ms, _ = fights.every(tally, args.panels, [g])
        print(f"\n{g}: {len(ms)} missions. Men seen in the open, first 20 s, by the mean suppression of the living ambushers.\n"
              "  All else equal: time, ambushers alive, place in the squad, earlier hits, stance, comrades alive")
        parts = lots(ms)
        for lo, hi in zip(BANDS, BANDS[1:] + (1.01,)):
            t = [sum(c[j] for p in parts for k, c in p.items() if k[0] == lo) for j in (0, 1)]
            line = f"  {lo:.2f}-{min(hi, 1):.2f}  {t[0]:7.0f} s  {t[1] / max(t[0], 1e-9):.3f} hits a second"
            if lo:
                v, e = jack(lambda c, lo=lo: ratio(c, lambda k: k[0] == lo, lambda k: k[0] == 0, lambda k: k[1:7]), parts)
                line += "   -" if v is None else f"   against 0-0.05, all else equal: {exp(v):.2f} [{exp(v - 2 * e):.2f}, {exp(v + 2 * e):.2f}]"
            print(line)
        total = defaultdict(lambda: [0.0, 0])
        for m in ms:
            for (k,), c in m["after"].items():
                total[k][0] += c[0]
                total[k][1] += c[1]
        n = total.pop("runs")[0]
        print(f"  Shipped, the 7 s after {n:.0f} runs that arrived: " + ", ".join(f"{k} {c[0] / n:.2f} s at {c[1] / max(c[0], 1e-9):.3f} hits a second" for k, c in sorted(total.items())))


if __name__ == "__main__":
    main()
