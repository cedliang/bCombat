"""Compares the two arms of walk_arms.sqf: the walks to cover that came within a metre of the spot and were still open.

    python3 -I docs/research/probes/moving_start/fights/walk_arms.py DIR [DIR ...]

DIR holds logs of run.py, or of a fight of run_tests.py ab. A walk counts from the moment the mod answers yes, in both arms,
whatever becomes of it. "Open" comes from the hold that landing.sqf wrote for the same soldier within 5 s: a line from the
threat his cover was chosen for reaches a shoulder, or the middle, 0.6 m above his place. Intervals are 95%. They draw whole
squads, scene by scene.
"""
import argparse
from collections import Counter
from itertools import count
import json
from pathlib import Path
from statistics import mean, median, stdev

import sys
sys.path.insert(0, str(Path(__file__).resolve().parent))
from landing import load as landings, whole, wide  # noqa: E402
from stop_arms import interval  # noqa: E402


def load(folders):
    out, missions, squads, number = [], Counter(), [], count(0, 2)
    for folder in folders:
        for path in sorted(p for p in Path(folder).rglob("*") if p.suffix in (".rpt", ".log")):
            lines = path.read_text(errors="replace").splitlines()
            meta = json.loads(lines[0]) if lines and lines[0].startswith("{") else None
            if meta and not meta["ok"] or not any("[WA] " in line or "[LD] " in line for line in lines):
                continue
            holds = landings([path])
            scene = f"{'halted' if meta['halt'] else 'walking'} {meta['range']} m" if meta else "24 against 24"
            missions[scene] += 1
            if meta:
                squads += [(scene, meta["mission"], f) for f in range(9)]
            asked, drawn = {}, {}
            for line in lines:
                if "[WA] " not in line:
                    continue
                kind, rest = line.split("[WA] ")[1].strip().split(" ", 1)
                v = rest.rstrip('"').split("|")
                if kind == "T":
                    arm = int(v[4])
                    if meta:
                        squad = (scene, meta["mission"], int(v[2]))
                        assert arm == (squad[1] + squad[2]) % 2
                    else:
                        # interval() tells the arms apart by the sum of the last two numbers.
                        if v[2] not in drawn:
                            drawn[v[2]] = (scene, next(number), arm)
                            squads.append(drawn[v[2]])
                        squad = drawn[v[2]]
                    asked[v[0]] = dict(who=v[1], squad=squad, arm=arm, time=float(v[5]), left=float(v[6]), speed=float(v[7]), stance=v[8], since=float(v[9]))
                elif v[0] in asked:
                    asked[v[0]].update({f"alive{v[1]}": v[2] == "1", f"hits{v[1]}": int(v[3]), f"shots{v[1]}": int(v[4])})
            for r in asked.values():
                r["land"] = next((h for h in holds if h["who"] == r["who"] and 0 <= h["time"] - r["time"] <= 5), None)
            out += asked.values()
    return out, missions, squads


of = lambda key: lambda r: r.get(key)
hold = lambda f: lambda r: f(r["land"]) if r["land"] else None
MEASURES = (
    ("open to his threat at the hold, the middle", hold(lambda h: whole(h["place"]))),
    ("open to his threat at the hold, a shoulder", hold(lambda h: wide(h["place"]))),
    ("a second later, the middle", hold(lambda h: whole(h["after"]) if "after" in h else None)),
    ("a second later, a shoulder", hold(lambda h: wide(h["after"]) if "after" in h else None)),
    ("an enemy who knows him sees 0.6 m at the hold", hold(lambda h: h["seenPlace"] > 0)),
    ("the same a second later", hold(lambda h: h["seen1"] > 0 if "seen1" in h else None)),
    ("hits in 20 s", of("hits20")),
    ("hits in 10 s", of("hits10")),
    ("dead after 20 s", lambda r: not r["alive20"] if "alive20" in r else None),
    ("shots in 20 s", of("shots20")),
    ("never holds", lambda r: r["land"] is None),
    ("seconds from the request to the hold", lambda r: r["since"] + r["land"]["time"] - r["time"] if r["land"] and r["since"] >= 0 else None),
    ("seconds from the last metre to the hold", lambda r: r["land"]["time"] - r["time"] if r["land"] else None),
    ("metres past the spot at the hold", hold(lambda h: h["along"])),
    ("stands a second later", hold(lambda h: h["later"] == "STAND" if "later" in h else None)),
)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("folders", nargs="+")
    rows, missions, squads = load(parser.parse_args().folders)
    print("missions", dict(missions), "| walks that asked", len(rows), dict(Counter((r["squad"][0], r["arm"]) for r in rows)))
    if rows:
        print("stance as he asks", dict(Counter(r["stance"] for r in rows)), "metres left, median", median(r["left"] for r in rows), "speed, median", median(r["speed"] for r in rows))
    for title in ["All", *missions]:
        some = [r for r in rows if title in ("All", r["squad"][0])]
        own = [s for s in squads if title in ("All", s[0])]
        n = [sum(r["arm"] == a for r in some) for a in (0, 1)]
        if min(n) < 5:
            continue
        print(f"\n### {title}\n\n| | Stops, {n[0]} | Is sent on, {n[1]} | Difference |\n| --- | ---: | ---: | ---: |")
        for name, value in MEASURES:
            a, b = ([v for v in (value(r) for r in some if r["arm"] == k) if v is not None] for k in (0, 1))
            if a and b:
                print(f"| {name} | {mean(a):.2f} | {mean(b):.2f} | {interval(some, own, value)} |")
    ends = sorted(r["land"]["along"] for r in rows if r["arm"] and r["land"])
    if ends:
        print(f"\npast the spot at the hold, sent on: shortest {ends[0]:.2f}, median {median(ends):.2f}, farthest {ends[-1]:.2f} m; spread of the hits {stdev(r['hits20'] for r in rows if 'hits20' in r):.2f}")


if __name__ == "__main__":
    main()
