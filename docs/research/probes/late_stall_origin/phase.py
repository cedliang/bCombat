import sys, collections, math, statistics
sys.path.insert(0, '.')
from tfload import *
from maint2 import marks, cluster
def phases(rk, side, minpause, P, window=9.5):
    run = RUNS[rk]
    out = []
    for idx, sc, rep in missions(run):
        ticks, ev, sq, meta = load(run / f'{side}-s{idx}.log')
        st = cluster(marks(ev))
        starts = {}
        for e in ev:
            if e[1] != 'lpause': continue
            t, uid, (sqi, on) = e[0], e[2], e[3]
            if on == 1: starts[sqi] = t
            elif sqi in starts:
                t0 = starts.pop(sqi)
                dur = t - t0 + 2.0   # lpause opens after 2 s below 0.3 m/s
                if dur < minpause or t < 20: continue
                near = [m for m in st if abs(m - t) <= window]
                if not near: continue
                m = min(near, key=lambda m: abs(m - t))
                out.append(((t - m) % P) / P)
    return out
def rayleigh(ph):
    n = len(ph)
    if not n: return 0, 0, 1
    c = sum(math.cos(2 * math.pi * p) for p in ph); s = sum(math.sin(2 * math.pi * p) for p in ph)
    R = math.hypot(c, s) / n
    z = n * R * R
    pval = math.exp(-z) * (1 + (2 * z - z * z) / (4 * n))
    mean = (math.atan2(s, c) / (2 * math.pi)) % 1
    return R, mean, pval
P = 3.07
if __name__ == "__main__":
    for rk, side in (('f6a5', 'base'), ('f6a5', 'head'), ('56e4', 'base'), ('56e4', 'head'), ('c536', 'base'), ('c536', 'head')):
      for minp in (2, 4, 6):
          ph = phases(rk, side, minp, P)
          R, mean, p = rayleigh(ph)
          hist = collections.Counter(int(x * 6) for x in ph)
          print(f"{rk} {side:4s} {BUILDS[rk][side]:8s} pauses>={minp}s n={len(ph):4d} R={R:.3f} mean phase={mean*P:.2f} s p={p:.3g} hist(6 bins)={[hist[i] for i in range(6)]}")
