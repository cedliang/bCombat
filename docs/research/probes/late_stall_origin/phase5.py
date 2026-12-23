"""Same-destination free leader restarts: tick lock with phase, and with restarts dropped when a squadmate's
hold was released in the 6 s before (a follower released on the tick could set off a waiting leader)."""
import sys, collections, math
sys.path.insert(0, '.')
from tfload import *
from maint2 import marks, cluster, MARK
from phase import rayleigh
def run_one(rk, side, minpause, P=3.07, window=9.5):
    run = RUNS[rk]
    allp, clean = [], []
    for idx, sc, rep in missions(run):
        ticks, ev, sq, meta = load(run / f'{side}-s{idx}.log')
        times = sorted(ticks)
        st = cluster(marks(ev))
        owns = collections.defaultdict(list)
        rel_sq = collections.defaultdict(list)
        for e in ev:
            if e[1] == 'own':
                owns[e[2]].append(e[0])
                if e[3][1] == 'released' and e[2] < 24: rel_sq[e[2] // 8].append(e[0])
        starts = {}
        for e in ev:
            if e[1] != 'lpause': continue
            t, uid, (sqi, on) = e[0], e[2], e[3]
            if on == 1: starts[sqi] = (t, uid)
            elif sqi in starts:
                t0, uid0 = starts.pop(sqi)
                if t - t0 + 2.0 < minpause or t < 20 or uid0 != uid: continue
                fr = [ticks[x][uid] for x in times if t0 - 2 <= x <= t + 0.5 and uid in ticks[x]]
                if not fr or any(u[8] != 0 or u[7] != 1 for u in fr): continue
                if any(t0 - 2 <= x <= t + 0.5 for x in owns[uid]): continue
                after = [ticks[x][uid] for x in times if t + 0.5 < x <= t + 4 and uid in ticks[x]]
                if not after or not dest_ok(fr[-1]) or not dest_ok(after[-1]): continue
                if math.dist(fr[-1][16], after[-1][16]) > 5: continue
                near = [m for m in st if abs(m - t) <= window]
                if not near: continue
                m = min(near, key=lambda m: abs(m - t))
                ph = ((t - m) % P) / P
                allp.append(ph)
                if not any(t - 6 <= x <= t for x in rel_sq[uid // 8]): clean.append(ph)
    return allp, clean
for rk, side in (('f6a5', 'base'), ('f6a5', 'head'), ('56e4', 'base'), ('56e4', 'head'), ('c536', 'base'), ('c536', 'head'), ('cde2', 'base'), ('cde2', 'head')):
    for minp in (4, 6):
        a, c = run_one(rk, side, minp)
        Ra, ma, pa = rayleigh(a); Rc, mc, pc = rayleigh(c)
        print(f"{rk} {side} {BUILDS[rk][side]:8s} >={minp}s  all n={len(a):3d} R={Ra:.2f} phase={ma*3.07:.1f}s p={pa:.3g} | no squad release in 6 s n={len(c):3d} R={Rc:.2f} phase={mc*3.07:.1f}s p={pc:.3g}")
