"""Tick lock of free leader restarts, split by whether the leader's destination is the same after the restart
(a re-issue of his own point, or Arma resuming) or new (a chase or other new order)."""
import sys, collections, math
sys.path.insert(0, '.')
from tfload import *
from maint2 import marks, cluster
from phase import rayleigh
def phases(rk, side, minpause, P, window=9.5):
    run = RUNS[rk]
    out = collections.defaultdict(list)
    for idx, sc, rep in missions(run):
        ticks, ev, sq, meta = load(run / f'{side}-s{idx}.log')
        times = sorted(ticks)
        st = cluster(marks(ev))
        owns = collections.defaultdict(list)
        for e in ev:
            if e[1] == 'own': owns[e[2]].append(e[0])
        starts = {}
        for e in ev:
            if e[1] != 'lpause': continue
            t, uid, (sqi, on) = e[0], e[2], e[3]
            if on == 1: starts[sqi] = (t, uid)
            elif sqi in starts:
                t0, uid0 = starts.pop(sqi)
                if t - t0 + 2.0 < minpause or t < 20 or uid0 != uid: continue
                fr = [(x, ticks[x][uid]) for x in times if t0 - 2 <= x <= t + 0.5 and uid in ticks[x]]
                if not fr or any(u[8] != 0 or u[7] != 1 for _, u in fr): continue
                if any(t0 - 2 <= x <= t + 0.5 for x in owns[uid]): continue
                after = [ticks[x][uid] for x in times if t + 0.5 < x <= t + 4 and uid in ticks[x]]
                before = fr[-1][1]
                if not after or not dest_ok(before) or not dest_ok(after[-1]): continue
                same = math.dist(before[16], after[-1][16]) <= 5
                near = [m for m in st if abs(m - t) <= window]
                if not near: continue
                m = min(near, key=lambda m: abs(m - t))
                out['same' if same else 'new'].append(((t - m) % P) / P)
    return out
P = 3.07
for rk, side in (('f6a5', 'base'), ('f6a5', 'head'), ('56e4', 'base'), ('56e4', 'head'), ('c536', 'base'), ('c536', 'head')):
    for minp in (4, 6):
        o = phases(rk, side, minp, P)
        row = []
        for k in ('same', 'new'):
            R, mean, p = rayleigh(o[k])
            row.append(f"{k} destination n={len(o[k]):3d} R={R:.2f} p={p:.3g}")
        print(f"{rk} {side} {BUILDS[rk][side]:8s} pauses>={minp}s  " + ' | '.join(row))
