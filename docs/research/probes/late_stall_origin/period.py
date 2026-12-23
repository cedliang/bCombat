"""Is the release-marker clock as good on master as on v1.25? Concentration of marker-to-marker gaps
(under 13 s) modulo the best period, per build side."""
import sys, math
sys.path.insert(0, '.')
from tfload import *
from maint2 import marks, cluster
for rk, side in (('f6a5', 'base'), ('f6a5', 'head'), ('56e4', 'base'), ('56e4', 'head'), ('c536', 'base'), ('c536', 'head')):
    run = RUNS[rk]; diffs = []
    for idx, sc, rep in missions(run):
        ticks, ev, sq, meta = load(run / f'{side}-s{idx}.log')
        st = cluster(marks(ev))
        diffs += [b - a for a, b in zip(st, st[1:]) if b - a < 13]
    best = max(((math.hypot(sum(math.cos(2*math.pi*d/P) for d in diffs), sum(math.sin(2*math.pi*d/P) for d in diffs))/len(diffs), P)
                for P in [2.9 + 0.01*i for i in range(60)]))
    print(f"{rk} {side} {BUILDS[rk][side]:8s} gaps n={len(diffs):4d} best period {best[1]:.2f} s R={best[0]:.2f}")
