"""Compares the two arms of arms.sqf: what a soldier for whom a coin was tossed dealt and took afterwards.

    python3 -I docs/research/probes/corner_routine/arms.py .hemttout/test/ab/<run> [...] [--window 30]

Reads the server logs of teamfight runs. A toss counts from its own second for WINDOW seconds, or to the end of the fight. A hit is
one bullet of a soldier of the other side (the observer's "hit"). Intervals are 95%, by drawing whole soldiers.
"""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
from random import Random
import re

LINE = re.compile(r'"?\[(CRA|BTF_META|BTF_EVT)\] (\[.*\])')


def fights(folder):
    for path in sorted(Path(folder).glob("*-s*.log")):
        fight = None
        for line in path.read_text(errors="replace").splitlines():
            found = LINE.search(line)
            if not found or "diag_log" in line:
                continue
            tag, row = found[1], json.loads(found[2].replace('""', '"'))
            if tag == "BTF_META":
                if fight:
                    yield fight
                fight = {"scene": row[0], "seconds": row[4], "tosses": [], "events": [], "name": f"{path}:{row[0]}"}
            elif fight and tag == "CRA":
                kind, at, uid, arm, *more = row
                if uid >= 0 and float(at) >= 0:
                    fight["tosses"].append((kind, float(at), uid, arm, more))
            elif fight and row[1] in ("hit", "kill", "shot"):
                fight["events"].append(row)
        if fight:
            yield fight


def rows(folders, window):
    for folder in folders:
        for fight in fights(folder):
            for kind, at, uid, arm, more in fight["tosses"]:
                after = [e for e in fight["events"] if at < e[0] <= at + window]
                shots = [e[0] for e in after if e[1] == "shot" and e[2] == uid]
                yield {
                    "scene": re.sub("_[we]$", "", fight["scene"]), "kind": kind, "more": more, "arm": arm, "who": (fight["name"], uid),
                    "hits dealt": sum(e[1] == "hit" and e[2] == uid for e in after),
                    "hits taken": sum(e[1] == "hit" and e[3][0] == uid for e in after),
                    "men killed": sum(e[1] == "kill" and e[3][0] == uid for e in after),
                    "killed": sum(e[1] == "kill" and e[2] == uid for e in after),
                    "fired": bool(shots),
                }


def interval(sample, measure, rng, draws=2000):
    by = defaultdict(lambda: [[0, 0], [0, 0]])
    for r in sample:
        cell = by[r["who"]][r["arm"]]
        cell[0] += measure(r)
        cell[1] += 1
    who = list(by.values())

    def difference(chosen):
        sums = [[0, 0], [0, 0]]
        for cells in chosen:
            for arm in (0, 1):
                sums[arm][0] += cells[arm][0]
                sums[arm][1] += cells[arm][1]
        means = [s / n if n else 0 for s, n in sums]
        return means[1] - means[0], means

    centre, means = difference(who)
    drawn = sorted(difference([rng.choice(who) for _ in who])[0] for _ in range(draws))
    return means, centre, drawn[int(draws * 0.025)], drawn[int(draws * 0.975)]


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("runs", nargs="+")
    parser.add_argument("--window", type=float, default=30)
    options = parser.parse_args()
    data = list(rows(options.runs, options.window))
    rng = Random(1)
    print("tosses", Counter((r["kind"], r["arm"]) for r in data))
    parts = [("all", data)] + [(k, [r for r in data if r["kind"] == k]) for k in sorted({r["kind"] for r in data})]
    parts += [(s, [r for r in data if r["scene"] == s]) for s in sorted({r["scene"] for r in data})]
    if any(r["more"] for r in data):
        # known.sqf: who sent him, enemies who could see him where he comes out, metres, age of the sighting, seconds since the find.
        parts += [("not his own", [r for r in data if r["kind"] != "own"])]
        parts += [(f"{k}, sent by {s}", [r for r in data if r["kind"] == k and r["more"][0] == s]) for k in ("own", "other", "reported") for s in ("comparison", "self")]
        parts += [(f"{k}, {n} there", [r for r in data if r["kind"] == k and (r["more"][1] > 0) == (n != "nobody else")])
                  for k in ("own", "other", "reported") for n in ("nobody else", "others see him")]
        parts += [(f"{k}, {s}", [r for r in data if r["kind"] == k and r["scene"] == s]) for k in ("own", "other", "reported") for s in sorted({r["scene"] for r in data})]
    for name, sample in parts:
        counts = Counter(r["arm"] for r in sample)
        if min(counts[0], counts[1]) < 10:
            continue
        print(f"\n{name}: {counts[0]} without, {counts[1]} with the routine")
        for measure in ("hits dealt", "hits taken", "men killed", "killed", "fired"):
            means, centre, low, high = interval(sample, lambda r: r[measure], rng)
            print(f"  {measure:11} {means[0]:.3f} -> {means[1]:.3f}  {centre:+.3f} [{low:+.3f}, {high:+.3f}]")
        means, centre, low, high = interval(sample, lambda r: r["hits dealt"] - r["hits taken"], rng)
        print(f"  {'dealt-taken':11} {means[0]:.3f} -> {means[1]:.3f}  {centre:+.3f} [{low:+.3f}, {high:+.3f}]")


main()
