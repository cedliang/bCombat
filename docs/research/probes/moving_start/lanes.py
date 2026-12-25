"""Reads the lanes of bench_moving_start (tools/run_tests.py ab) by cell: what the takeover gains over the control build.

    python3 docs/research/probes/moving_start/lanes.py ROWS.CSV [ROWS.CSV ...] [--weights WEIGHTS]

Each file is one run of the bench. A cell is a gait, a bearing and a distance. Printed for each: trials, share taken over
(or, where he stood, share that started upright),
the medians of both builds to 2 m nearer, to standing at the cover and to the hold, and the gain. Then the bearings
pooled, weighted by the refused requests of the fights where --weights names the file fights/read.py --weights writes, and the safety figures
of every takeover. Standard library only.
"""
import argparse
import collections
import csv
import statistics
from pathlib import Path

GAITS = {"sprint": ["sprint"], "run": ["run"], "crouch": ["crouchup"], "slow": ["tactical"]}

STANDING = ("stand", "idle", "kneel", "idle_shut")


def number(value):
    try:
        return float(value)
    except ValueError:
        return None


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("rows", type=Path, nargs="+")
    parser.add_argument("--weights", type=Path)
    args = parser.parse_args()
    weights = collections.Counter()
    if args.weights:
        for line in csv.DictReader(args.weights.open(), delimiter="\t"):
            weights[line["gait"], line["bearing"], line["distance"]] += int(line["refused"])
    for path in args.rows:
        rows = list(csv.DictReader(path.open()))
        cells = collections.defaultdict(lambda: collections.defaultdict(list))
        for row in rows:
            if row["steady"] == "1":
                cells[row["scenario"], int(row["bearing"]), int(row["length"])][row["build"]].append(row)
        print(f"== {path.parent.name}: {len(rows)} trials, {sum(r['steady'] != '1' for r in rows)} never steady")
        print("scenario bearing length | n base/head | taken | t2 base head gain | stand base head gain | hold base head gain | no hold base/head")
        gains = {}
        for key, builds in sorted(cells.items()):
            base, head = builds["base"], builds["head"]
            if not base or not head:
                print(f"{key[0]:17s} {key[1]:4d} {key[2]:3d} | {len(base)}/{len(head)} | nothing to compare")
                continue
            line, gain = [], []
            for name in ("t2", "tStand", "tHold"):
                a, b = ([v for v in (number(r[name]) for r in side) if v is not None] for side in (base, head))
                if not a or not b:
                    gain.append(None)
                    line.append("na")
                    continue
                gain.append(statistics.median(a) - statistics.median(b))
                line.append(f"{statistics.median(a):.2f} {statistics.median(b):.2f} {gain[-1]:+.2f}")
            gains[key] = gain + [statistics.median(v for v in (number(r["t2"]) for r in base) if v is not None)]
            print(f"{key[0]:17s} {key[1]:4d} {key[2]:3d} | {len(base)}/{len(head)} | {sum('1' in (r['taken'], r.get('up')) if key[0] in STANDING else r['taken'] == '1' for r in head) / max(1, len(head)):.2f} | "
                  + " | ".join(line) + f" | {sum(r['tHold'] == 'na' for r in base)}/{sum(r['tHold'] == 'na' for r in head)}")
        print("gain by gait and bearing, mean of the three distances: 2 m nearer / standing at the cover")
        for scenario, bearing in sorted({k[:2] for k in gains}):
            part = [gains[k] for k in gains if k[:2] == (scenario, bearing)]
            means = [statistics.mean(v for v in (g[i] for g in part) if v is not None) for i in (0, 1)]
            print(f"  {scenario:17s} {bearing:4d}  {means[0]:+.2f} / {means[1]:+.2f}")
        if weights:
            total, sums = 0, [0.0, 0.0, 0.0]
            for (scenario, bearing, length), gain in gains.items():
                gait, _, scene = scenario.partition("_")
                share = sum(weights[g, str(bearing), str(length)] for g in GAITS[gait]) if scene == "side" else 0
                if share and None not in gain[:2]:
                    total += share
                    sums = [s + share * g for s, g in zip(sums, [gain[0], gain[1], gain[3]])]
            print(f"weighted by the refused requests, 90 degrees and more: {sums[0] / total:+.2f} s to 2 m nearer, {sums[1] / total:+.2f} s to the cover; the control build is 2 m nearer after {sums[2] / total:.2f} s (weight {total:g})")
        head = [r for r in rows if r["build"] == "head" and r["taken"] == "1"]
        for name, pick in (("90 degrees and more", lambda r: int(r["bearing"]) >= 90), ("below 90 degrees", lambda r: int(r["bearing"]) < 90)):
            part = [r for r in head if pick(r)]
            if not part:
                continue
            off = sorted(number(r["off"]) for r in part)
            ms = sorted(number(r["ms"]) for r in part)
            print(f"taken over, {name}: {len(part)}; off the checked ground: most {off[-1]:.2f} m, over 0.3 m {sum(v > 0.3 for v in off)}; past the spot most "
                  f"{max(number(r['past']) for r in part):.2f} m; largest jump {max(number(r['jump']) or 0 for r in part):.2f} m; arrived "
                  f"{sum(r['result'] == 'arrived' for r in part)}; knelt {sum(r['low'] == '1' for r in part)}; check median {ms[len(ms) // 2]:.1f} ms, "
                  f"99th {ms[int(len(ms) * 0.99)]:.1f}, most {ms[-1]:.1f}")
        for scenario in STANDING:
            sides = [[r for r in rows if r["build"] == b and r["scenario"] == scenario and r["steady"] == "1"] for b in ("base", "head")]
            if not all(sides):
                continue
            part = [r for r in sides[1] if r["up"] == "1"]
            # Every cell counts the same: the mean of the cells' gains.
            means = [statistics.mean(g[i] for k, g in gains.items() if k[0] == scenario and g[i] is not None) for i in (0, 1, 2)]
            print(f"{scenario}: {len(part)} of {len(sides[1])} start upright; sooner by {means[0]:.2f} s at 2 m, {means[1]:.2f} s at the cover, {means[2]:.2f} s to the hold; "
                  f"past the spot most {max([number(r['past']) or 0 for r in part] or [0]):.2f} m, over 0.5 m {sum((number(r['past']) or 0) > 0.5 for r in part)}, "
                  f"the control {max(number(r['past']) or 0 for r in sides[0]):.2f} m and {sum((number(r['past']) or 0) > 0.5 for r in sides[0])} of {len(sides[0])}; "
                  f"arrived {sum(r['result'] == 'arrived' for r in part)}; knelt {sum(r['low'] == '1' for r in part)}")
        for build in ("base", "head"):
            part = [r for r in rows if r["build"] == build]
            print(f"{build}: released {sum(r['released'] == '1' for r in part)} of {len(part)}")


if __name__ == "__main__":
    main()
