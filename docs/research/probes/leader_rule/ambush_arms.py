"""Compares the two arms of ambush_arms.sqf: a follower whose leader runs to cover walks first, or makes his direct run.

    python3 -I docs/research/probes/leader_rule/ambush_arms.py DIR [DIR ...] [--level 95]

One count a request in which the question was asked. It stays in whatever became of it, and all times run from the request.
A soldier who never comes 2 m nearer, or never holds, counts as later than all others in the medians. Intervals draw whole
squads. The leaders are those of the same squads, from their request nearest in time before the follower's.
"""
import argparse
from collections import Counter
from math import inf
from pathlib import Path
from random import Random
from statistics import mean, stdev
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "moving_start" / "fights"))
import read as fights  # noqa: E402
from upright_arms import MEASURES, interval  # noqa: E402

NAMES = ("walks first", "runs")


def load(folders):
    asked, leaders, men, count = [], [], {}, Counter()
    for folder in folders:
        for meta, fps, requests in fights.missions(folder, None):
            if not meta["ok"] or meta["stuck"] or fps < (55 if meta["fps"] == 60 else 27):
                print("left out: mission", meta["mission"], "ok" if meta["ok"] else "failed", "stuck" if meta["stuck"] else "", f"{fps} frames a second")
                continue
            scene = (meta["range"], meta["fps"], meta["mission"])
            count[scene[:2]] += 1
            for r in requests:
                r["squad"] = (*scene, int(r["field"]))
                r["arm"] = (int(r["field"]) + meta["mission"]) % 2
            mine = [r for r in requests if "#" in r["what"]]
            for r in mine:
                arm, r["askedAt"], r["pace"] = r["what"].split("#")[1:]
                assert int(arm) == r["arm"], r["squad"]
                before = [q for q in requests if q["squad"] == r["squad"] and q["leads"] == "true" and q["t"] <= r["t"] + 0.05]
                if before and not any(q is before[-1] for q in leaders):
                    leaders.append(before[-1])
            asked += mine
            men |= {(*scene, f): meta["lost"][f] for f in range(9)}
    print("missions, by range and frame rate:", dict(count))
    return asked, leaders, men


def table(title, rows, squads, rng, level):
    lines = []
    for what, value, stat in MEASURES:
        sides = [[v for v in (value(r) for r in rows if r["arm"] == a) if v is not None] for a in (0, 1)]
        if all(sides):
            lines.append([what, *(f"{stat(s):.2f}" for s in sides), interval(rows, squads, value, stat, rng, level)])
    fights.table(f"{title}, intervals {level:g}%", ["", *(f"{n}, {sum(r['arm'] == a for r in rows)}" for a, n in enumerate(NAMES)), "difference"], lines)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folders", nargs="+")
    parser.add_argument("--level", type=float, default=95)
    args = parser.parse_args()
    rows, leaders, men = load(args.folders)
    squads = list(men)
    rng = Random(1)
    for a, name in enumerate(NAMES):
        some = [r for r in rows if r["arm"] == a]
        print(f"{name}: {len(some)} men in {len({r['squad'] for r in some})} of {sum((s[2] + s[3]) % 2 == a for s in squads)} squads; first order", dict(Counter(r["order"] or "none" for r in some)),
              "| his end", dict(Counter(r["end"] for r in some).most_common(6)), "| moving when asked", sum(r["moving"] for r in some))
    table("The men asked", rows, squads, rng, args.level)
    table("Their leaders", leaders, squads, rng, args.level)
    hits = [[r["hits20"] for r in rows if r["arm"] == a and r["hits20"] is not None] for a in (0, 1)]
    if all(len(h) > 1 for h in hits):
        print("spread of the hits in 20 s:", " / ".join(f"{stdev(h):.2f}" for h in hits))
    lost = [dict(squad=s, lost=n) for s, n in men.items()]
    sides = [[r["lost"] for r in lost if (r["squad"][2] + r["squad"][3]) % 2 == a] for a in (0, 1)]
    print(f"men lost a squad of six, whoever they were: {mean(sides[0]):.2f} / {mean(sides[1]):.2f}, {interval(lost, squads, lambda r: r['lost'], mean, rng, args.level)}")


if __name__ == "__main__":
    main()
