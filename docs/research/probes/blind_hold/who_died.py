"""Where the soldiers of paired fights died: in a hold, just after one, after a look, or without ever having held.

    python3 docs/research/probes/blind_hold/who_died.py RUN_DIR [RUN_DIR ...]

RUN_DIR as for compare_holds.py. All runs given are pooled, so they must be of one build. Mean per fight with the switch
off, the paired difference on less off, its standard error, and the one over the other. Reads only.
"""
import collections
import statistics
import sys
from pathlib import Path

import compare_holds

held = compare_holds.held
ENDINGS = {"threat lost": "threat lost", "max hold reached": "longest time", "resume duty": "went back to his duty"}


def deaths(m):
    holds, looks = collections.defaultdict(list), collections.defaultdict(list)
    for h in held.holds_of(m):
        holds[h["uid"]].append(h)
    for look in compare_holds.looks_of(m):
        looks[look["uid"]].append(look)
    first = min((h["t0"] for hs in holds.values() for h in hs), default=float("inf"))
    out = collections.Counter()
    for uid, events in m["events"].items():
        t = next((t for t, kind, _ in events if kind == "kill"), None)
        if t is None:
            continue
        out["all"] += 1
        out["attackers" if uid < 24 else "defenders"] += 1
        out["before the switch can act: up to 3 s after the first hold of the fight"] += t <= first + 3
        out["after 20 s"] += t > 20
        before = [h for h in holds[uid] if h["t0"] <= t]
        if any(0 <= t - look["chosen"] <= 10 for look in looks[uid]):
            where = "within 10 s of his own look"
        elif not before:
            where = "had never held"
        elif before[-1]["how"] == "dead" or before[-1]["t1"] >= t:
            where = "in a hold"
        elif t - before[-1]["t1"] <= 10:
            where = f"within 10 s of a hold that ended: {ENDINGS.get(before[-1]['why'], 'other')}"
        else:
            where = "later"
        out[f"where: {where}"] += 1
    return out


def main():
    pairs = []
    for run in map(Path, sys.argv[1:]):
        sides = [collections.defaultdict(list), collections.defaultdict(list)]
        for side, tag in zip(sides, ("base", "head")):
            for log in sorted(run.glob(f"{tag}-s*.log")):
                m = held.load(log)
                if m is not None:
                    side[m["scene"]].append(deaths(m))
        pairs += [pair for scene in sides[0] for pair in zip(sides[0][scene], sides[1][scene])]
    print(f"{len(pairs)} pairs\n\n| Dead | off | on less off | standard error | ratio |\n|---|---|---|---|---|")
    for key in sorted({k for pair in pairs for side in pair for k in side}):
        gaps = [on[key] - off[key] for off, on in pairs]
        error = statistics.stdev(gaps) / len(gaps) ** 0.5
        print(f"| {key} | {statistics.mean(off[key] for off, _ in pairs):.2f} | {statistics.mean(gaps):+.2f} | {error:.2f} | "
              f"{statistics.mean(gaps) / error if error else 0:+.1f} |")


if __name__ == "__main__":
    main()
