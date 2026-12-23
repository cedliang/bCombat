"""Same-build spread and level of every benchmark measure at two frame caps.

usage: python3 -I spread.py 30=RUN[,RUN] 60=RUN[,RUN] [--all]
Runs are same-build `ab` runs. The unit is one worker repeat of one side: the mean of a measure over the trials of a
scenario. Per cap: the standard deviation of the paired difference between the two sides (the same-build spread) and the level over both
sides. Then the ratio of the spreads, and the shift of the level with a two-sided permutation p over units.
Many measures are tested, so the script also prints how many p values fall below 0.05 and 0.005 and how many chance gives.
"""
import csv
import random
import statistics as st
import sys
from collections import defaultdict
from pathlib import Path

SKIP = {"build", "bench", "scenario", "trial", "rep"}


def load(runs):
    units = defaultdict(lambda: defaultdict(list))
    for run in runs:
        for r in csv.DictReader((Path(run) / "rows.csv").open()):
            for k, v in r.items():
                if k in SKIP or not v:
                    continue
                try:
                    units[(r["bench"].replace("bench_", ""), r["scenario"], k)][(run, r["rep"], r["build"])].append(float(v))
                except ValueError:
                    pass
    means = {m: {u: st.mean(v) for u, v in d.items() if v} for m, d in units.items()}  # text columns leave empty lists
    return {m: d for m, d in means.items() if d}


def perm(a, b, n=20000):
    obs, pool, rng, hits = abs(st.mean(b) - st.mean(a)), a + b, random.Random(1), 0
    for _ in range(n):
        rng.shuffle(pool)
        hits += abs(st.mean(pool[len(a):]) - st.mean(pool[:len(a)])) >= obs - 1e-12
    return (hits + 1) / (n + 1)


def main():
    (na, ra), (nb, rb) = [(s.split("=")[0], s.split("=")[1].split(",")) for s in sys.argv[1:3]]
    show = "--all" in sys.argv
    a, b = load(ra), load(rb)
    ps, ratios = [], []
    print(f"{'measure':58} level {na} -> {nb}            shift      p  | spread {na}  {nb}  pairs")
    for m in sorted(set(a) & set(b)):
        va, vb = list(a[m].values()), list(b[m].values())
        if len(set(va + vb)) == 1:
            continue
        sd = []
        for d in (a[m], b[m]):
            diffs = [d[(run, rep, "head")] - d[(run, rep, "base")] for run, rep, side in d
                     if side == "base" and (run, rep, "head") in d]
            sd.append((st.stdev(diffs) if len(diffs) > 1 else float("nan"), len(diffs)))
        p = perm(va, vb)
        ps.append(p)
        if sd[0][0] > 0 and sd[1][0] > 0:
            ratios.append(sd[1][0] / sd[0][0])
        if show or p < 0.05:
            print(f"{'/'.join(m):58} {st.mean(va):9.3f} -> {st.mean(vb):9.3f}  {st.mean(vb) - st.mean(va):+9.3f}  {p:.4f} | "
                  f"{sd[0][0]:8.3f} {sd[1][0]:8.3f}  {sd[0][1]}/{sd[1][1]}")
    print(f"{len(ps)} measures that vary: p < 0.05 in {sum(p < .05 for p in ps)} (chance {len(ps) * .05:.0f}), "
          f"p < 0.005 in {sum(p < .005 for p in ps)} (chance {len(ps) * .005:.1f})")
    if ratios:
        q = st.quantiles(ratios, n=4)
        print(f"spread at {nb} over spread at {na}: median {q[1]:.2f}, quartiles {q[0]:.2f} to {q[2]:.2f}, "
              f"larger at {nb} in {sum(r > 1 for r in ratios)} of {len(ratios)}")


if __name__ == "__main__":
    main()
