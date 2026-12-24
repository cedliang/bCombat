"""Compares the two arms of run.py --extra upright_arms.sqf: the same requests with the upright start and without it.

    python3 -I docs/research/probes/moving_start/fights/upright_arms.py DIR [DIR ...] [--level 98.75]

A request is in the comparison when the dry run, made alike in both arms, would have started the soldier upright, and his
formation leader is not moving to cover himself: the cover task gives such a follower no first hop of any kind. It stays in
whatever became of it. All times run from the request. A soldier who never comes 2 m nearer, or never holds, counts as later
than all others in the medians. Intervals draw whole squads.
"""
import argparse
from collections import Counter, defaultdict
from math import inf
from pathlib import Path
from random import Random
from statistics import mean, median, stdev
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import read as fights  # noqa: E402


def load(folders):
    out, men, count = [], {}, Counter()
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
                values = r["what"].split("#")[1:]
                r["dryRun"] = "not asked"
                if values:
                    assert int(values[0]) == r["arm"], (r["squad"], values)
                    r["dryRun"], r["run"], r["hopEnd"], r["hopT"] = values[1:]
                out.append(r)
            men |= {(*scene, f): meta["lost"][f] for f in range(9)}
    print("missions, by range and frame rate:", dict(count))
    return out, men


def interval(rows, squads, value, stat, rng, level, draws=4000):
    by = defaultdict(list)
    for r in rows:
        if value(r) is not None:
            by[r["squad"]].append(value(r))
    # By range as well, so that every draw has the scenes in the same shares.
    strata = defaultdict(list)
    for s in squads:
        strata[s[0], (s[2] + s[3]) % 2].append(s)

    def one(pick):
        sides = [[v for (_, arm), group in pick.items() if arm == a for s in group for v in by.get(s, ())] for a in (0, 1)]
        if not all(sides):
            return None
        a, b = map(stat, sides)
        return None if inf in (a, b) else b - a
    here = one(strata)
    drawn = sorted(d for d in (one({k: rng.choices(g, k=len(g)) for k, g in strata.items()}) for _ in range(draws)) if d is not None)
    if here is None or not drawn:
        return "-"
    tail = (1 - level / 100) / 2
    return f"{here:+.2f} [{drawn[int(len(drawn) * tail)]:+.2f} to {drawn[int(len(drawn) * (1 - tail))]:+.2f}]"


MEASURES = (
    ("hits until he holds or it ends, mean", lambda r: r["hits"], mean),
    ("dead 10 s after asking, share", lambda r: r["dead10"], mean),
    ("hits in 20 s after asking, mean", lambda r: r["hits20"], mean),
    ("hits a second in his first 10 s at the cover", lambda r: r["atCover"], lambda v: sum(h for h, _ in v) / max(sum(t for _, t in v), 0.1)),
    ("shots in 20 s after asking, mean", lambda r: r["shots20"], mean),
    ("dead 20 s after asking, share", lambda r: r["dead20"], mean),
    ("2 m nearer, median s", lambda r: r["two"] if r["two"] >= 0 else inf, median),
    ("holds, median s", lambda r: r["endT"] if r["end"] == "holding" else inf, median),
    ("holds, share", lambda r: r["end"] == "holding", mean),
    ("holds within 4 s, share", lambda r: r["end"] == "holding" and r["endT"] <= 4, mean),
    ("dies on the way, share", lambda r: r["end"] == "dead", mean),
    ("way to the cover, mean m", lambda r: r["d0"], mean),
)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folders", nargs="+")
    parser.add_argument("--level", type=float, default=98.75)
    args = parser.parse_args()
    rows, men = load(args.folders)
    squads = list(men)
    rng = Random(1)
    good = [r for r in rows if r["dryRun"] == ""]
    chosen = [r for r in good if r["behind"] == "false"]
    print(f"{len(rows)} requests, {sum(r['dryRun'] not in ('not asked', 'not wanted') for r in rows)} from standing upright, {len(good)} admitted by the dry run, "
          f"{len(chosen)} of these with the leader not moving to cover")
    print("not admitted, what instead:", dict(Counter(r["dryRun"] for r in rows if r["dryRun"] not in ("", "not asked", "not wanted")).most_common()))
    for a, name in enumerate(("control", "upright start")):
        some = [r for r in chosen if r["arm"] == a]
        print(f"{name}: {len(some)} runs; first hop", dict(Counter(r["run"] or "none" for r in some).most_common()), "| its end", dict(Counter(r["hopEnd"] or "none" for r in some).most_common(6)))
    idle = sum(r["anim"].lower().startswith("aidl") for r in chosen)
    print(f"in an idle animation when asked: {idle} of {len(chosen)}")
    for title, pick in [("All", lambda r: True)] + [(f"Ambush at {d} m", lambda r, d=d: r["squad"][0] == d) for d in sorted({s[0] for s in squads})]:
        some = [r for r in chosen if pick(r)]
        own = [s for s in squads if title == "All" or s[0] == int(title.split()[2])]
        lines = []
        for what, value, stat in MEASURES:
            sides = [[v for v in (value(r) for r in some if r["arm"] == a) if v is not None] for a in (0, 1)]
            if all(sides):
                lines.append([what, *(f"{stat(s):.2f}" for s in sides), interval(some, own, value, stat, rng, args.level)])
        fights.table(f"{title}, intervals {args.level:g}%", ["", *(f"{n}, {sum(r['arm'] == a for r in some)}" for a, n in enumerate(("control", "upright start"))), "difference"], lines)
        both = [[r["hits"] for r in some if r["arm"] == a] for a in (0, 1)]
        if all(len(b) > 1 for b in both):
            print("spread of the hits:", " / ".join(f"{stdev(b):.2f}" for b in both))
    lost = [dict(squad=s, lost=n) for s, n in men.items()]
    sides = [[r["lost"] for r in lost if (r["squad"][2] + r["squad"][3]) % 2 == a] for a in (0, 1)]
    print(f"men lost a squad of six, whoever they were: {mean(sides[0]):.2f} / {mean(sides[1]):.2f}, {interval(lost, squads, lambda r: r['lost'], mean, rng, args.level)}")


if __name__ == "__main__":
    main()
