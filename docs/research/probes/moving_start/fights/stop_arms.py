"""Compares the two arms of stop_arms.sqf: the runs in which one more stride would have brought him behind his cover.

    python3 -I docs/research/probes/moving_start/fights/stop_arms.py DIR [DIR ...]

A run counts from the moment the mod answers yes, in both arms, whatever becomes of it. "Open" comes from the hold that
landing.sqf wrote for the same soldier within 4 s: a line from the threat his cover was chosen for reaches a shoulder, or
the middle, 0.6 m above his place. Intervals are 95% and draw whole squads, scene by scene.
"""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
from random import Random
from statistics import mean, median, stdev

import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from landing import load as landings, whole, wide  # noqa: E402


def load(folders):
    out, missions, squads = [], Counter(), []
    for folder in folders:
        for path in sorted(Path(folder).glob("*.rpt")):
            lines = path.read_text(errors="replace").splitlines()
            meta = json.loads(lines[0])
            if not meta["ok"]:
                continue
            scene = f"{'halted' if meta['halt'] else 'walking'} {meta['range']} m"
            missions[scene] += 1
            squads += [(scene, meta["mission"], f) for f in range(9)]
            asked = {}
            for line in lines:
                if "[ST] " not in line:
                    continue
                kind, rest = line.split("[ST] ")[1].strip().split(" ", 1)
                v = rest.split("|")
                if kind == "T":
                    r = asked[v[0]] = dict(who=v[1], squad=(scene, meta["mission"], int(v[2])), arm=int(v[4]), time=float(v[5]), left=float(v[6]), stride=float(v[7]), stance=v[8], dist=float(v[9]))
                    assert r["arm"] == (int(v[2]) + meta["mission"]) % 2
                elif v[0] in asked:
                    asked[v[0]].update({f"alive{v[1]}": v[2] == "1", f"hits{v[1]}": int(v[3]), f"shots{v[1]}": int(v[4])})
            holds = landings([path])
            for r in asked.values():
                r["land"] = next((h for h in holds if h["who"] == r["who"] and 0 <= h["time"] - r["time"] <= 4), None)
            out += asked.values()
    return out, missions, squads


def interval(rows, squads, value, draws=4000):
    by, strata, rng = defaultdict(list), defaultdict(list), Random(1)
    for r in rows:
        if value(r) is not None:
            by[r["squad"]].append(value(r))
    for s in squads:
        strata[s[0], (s[1] + s[2]) % 2].append(s)

    def one(pick):
        a, b = ([v for (_, arm), group in pick.items() if arm == k for s in group for v in by.get(s, ())] for k in (0, 1))
        return mean(b) - mean(a) if a and b else None
    drawn = sorted(d for d in (one({k: rng.choices(g, k=len(g)) for k, g in strata.items()}) for _ in range(draws)) if d is not None)
    return f"{one(strata):+.2f} [{drawn[len(drawn) // 40]:+.2f}, {drawn[-len(drawn) // 40]:+.2f}]" if drawn else "-"


of = lambda key: lambda r: r.get(key)
hold = lambda f: lambda r: f(r["land"]) if r["land"] else None
MEASURES = (
    ("open to his threat at the hold, the middle", hold(lambda h: whole(h["place"]))),
    ("open to his threat at the hold, a shoulder", hold(lambda h: wide(h["place"]))),
    ("an enemy who knows him sees 0.6 m at the hold", hold(lambda h: h["seenPlace"] > 0)),
    ("the same a second later", hold(lambda h: h["seen1"] > 0 if "seen1" in h else None)),
    ("hits in 20 s", of("hits20")),
    ("hits a second in the first 10 s", lambda r: r["hits10"] / 10 if "hits10" in r else None),
    ("shots in 20 s", of("shots20")),
    ("dead after 20 s", lambda r: not r["alive20"] if "alive20" in r else None),
    ("holds", lambda r: r["land"] is not None),
    ("stands at the hold", hold(lambda h: h["stance"] == "STAND")),
    ("stands a second later", hold(lambda h: h["later"] == "STAND" if "later" in h else None)),
    ("metres past the spot at the hold", hold(lambda h: h["along"])),
)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folders", nargs="+")
    rows, missions, squads = load(parser.parse_args().folders)
    print("missions", dict(missions), "| runs that asked", len(rows), dict(Counter((r["squad"][0], r["arm"]) for r in rows)))
    print("stance as he asks", dict(Counter(r["stance"] for r in rows)), "metres left, median", median(r["left"] for r in rows) if rows else "-", "stride", median(r["stride"] for r in rows) if rows else "-")
    for title in ["All", *missions]:
        some = [r for r in rows if title in ("All", r["squad"][0])]
        own = [s for s in squads if title in ("All", s[0])]
        n = [sum(r["arm"] == a for r in some) for a in (0, 1)]
        if min(n) < 5:
            continue
        print(f"\n### {title}\n\n| | Stops, {n[0]} | One more stride, {n[1]} | Difference |\n| --- | ---: | ---: | ---: |")
        for name, value in MEASURES:
            a, b = ([v for v in (value(r) for r in some if r["arm"] == k) if v is not None] for k in (0, 1))
            if a and b:
                print(f"| {name} | {mean(a):.2f} | {mean(b):.2f} | {interval(some, own, value)} |")
    worst = [r["land"]["along"] for r in rows if r["arm"] and r["land"]]
    if worst:
        print(f"\nfarthest past the spot {max(worst):.2f} m, shortest {min(worst):.2f} m; spread of the hits {stdev(r['hits20'] for r in rows if 'hits20' in r):.2f}")


if __name__ == "__main__":
    main()
