import sys, collections, math, statistics
sys.path.insert(0, '.')
from tfload import *
from maint2 import marks, cluster
from phase import rayleigh
def phases(rk, side, minpause, P, window=9.5, require_free=True):
    run = RUNS[rk]
    out = []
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
                dur = t - t0 + 2.0
                if dur < minpause or t < 20 or uid0 != uid: continue
                fr = [ticks[x][uid] for x in times if t0 - 2 <= x <= t + 0.5 and uid in ticks[x]]
                if require_free:
                    if not fr or any(u[8] != 0 or u[7] != 1 for u in fr): continue
                    # no owner-log event of the leader itself in the pause
                    if any(t0 - 2 <= x <= t + 0.5 for x in owns[uid]): continue
                near = [m for m in st if abs(m - t) <= window]
                if not near: continue
                m = min(near, key=lambda m: abs(m - t))
                out.append(((t - m) % P) / P)
    return out
P = 3.07
for rk, side in (('f6a5', 'base'), ('f6a5', 'head'), ('56e4', 'base'), ('56e4', 'head'), ('c536', 'base'), ('c536', 'head'), ('cde2', 'base'), ('cde2', 'head')):
    for minp in (2, 4, 6):
        ph = phases(rk, side, minp, P)
        R, mean, p = rayleigh(ph)
        hist = collections.Counter(int(x * 6) for x in ph)
        print(f"{rk} {side:4s} {BUILDS[rk][side]:8s} free pauses>={minp}s n={len(ph):4d} R={R:.3f} mean phase={mean*P:.2f} s p={p:.3g} hist(6 bins)={[hist[i] for i in range(6)]}")
