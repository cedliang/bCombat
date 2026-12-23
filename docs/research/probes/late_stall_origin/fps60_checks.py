"""Checks behind the 60 fps reading: does the cover-release clock still place an event at that rate, could a lock as
strong as the 30 fps one have been missed, the mission-level contrast, and the split's footprint in the followers."""
import sys, collections, math, random
sys.path.insert(0, '.')
import io, contextlib
with contextlib.redirect_stdout(io.StringIO()):
    import fps60
    from fps60 import *
from wpdest import at_wp
random.seed(1)
def fisher(a, n, b, m):
    k = a + b; N = n + m
    pr = lambda x: math.comb(n, x) * math.comb(m, k - x) / math.comb(N, k)
    p0 = pr(a); return sum(pr(x) for x in range(max(0, k - m), min(n, k) + 1) if pr(x) <= p0 * (1 + 1e-9))
print('A. Clock check: each release marker placed by the nearest other marker, as a restart is (R, p); distance to it')
for lab, run, side in (('30 v1.25', RUNS['f6a5'], 'base'), ('30 master', RUNS['f6a5'], 'head'), ('60 v1.25', R60ab, 'base'), ('60 master', R60ab, 'head')):
    ph, ds, nm = [], [], 0
    for idx, recs, ticks, ev, _ in data(run, side):
        st = cluster(marks(ev)); nm += len(st)
        for i, t in enumerate(st):
            o = [m for m in st if m != t and abs(m - t) <= 9.5 and abs(m - t) > 1]
            if o:
                m = min(o, key=lambda m: abs(m - t)); ph.append(((t - m) % 3.07) / 3.07); ds.append(abs(m - t))
    R, mean, p = rayleigh(ph); ds.sort()
    print(f"  {lab:10s} markers {nm} ({nm/len(data(run, side)):.1f} a mission) placed {len(ph)} R={R:.2f} phase={mean*3.07:.2f} p={max(p, 0):.2g} median distance {ds[len(ds)//2]:.1f} s")
print('B. Chance of seeing the 60 fps R or less if the lock were as strong as at 30 fps (restarts drawn from the 30 fps phases)')
for minp in (2, 4, 6):
    a, b = restarts(RUNS['f6a5'], 'base', minp, 3.07), restarts(R60ab, 'base', minp, 3.07)
    Rb = rayleigh(b)[0]; hits = sum(rayleigh([random.choice(a) for _ in b])[0] <= Rb for _ in range(20000))
    print(f"  >={minp} s: 30 fps R={rayleigh(a)[0]:.2f} (n={len(a)}), 60 fps R={Rb:.2f} (n={len(b)}), chance {hits/20000:.4f}")
print('C. Lagging stands from a walk that reached 10 s, Fisher two-sided')
def lagset(srcs): return [r for s in srcs for m in data(*s) for r in m[1] if walking(r) and lag(r) is not None and lag(r) >= 16]
S = {k: lagset(v) for k, v in SETS}; c = lambda k: (sum(r['dur'] >= 10 for r in S[k]), len(S[k]))
for x, y in (('30 v1.25', '30 master (all)'), ('60 v1.25', '60 master (same run)'), ('60 v1.25', '60 master (all)'), ('30 v1.25', '60 v1.25'), ('30 master (all)', '60 master (all)')):
    print(f"  {x} {c(x)} vs {y} {c(y)}: p={fisher(*c(x), *c(y)):.3g}")
print('D. Same contrast with missions as the unit (label permutation, v1.25 missions against master missions)')
def perm(f, A, B, n=20000):
    d = f(B) - f(A); pool = A + B; k = 0
    for _ in range(n):
        random.shuffle(pool); k += abs(f(pool[len(A):]) - f(pool[:len(A)])) >= abs(d) - 1e-12
    return d, k / n
def share(ms):
    g = [r for m in ms for r in m[1] if walking(r) and lag(r) is not None and lag(r) >= 16]; return sum(r['dur'] >= 10 for r in g) / max(1, len(g))
stall = lambda ms: sum(r['dur'] for m in ms for r in m[1] if r['dur'] >= 10) / len(ms)
D = dict(SETS)
for a, b in (('30 v1.25', '30 master (all)'), ('60 v1.25', '60 master (all)')):
    A, B = [m for s in D[a] for m in data(*s)], [m for s in D[b] for m in data(*s)]
    print(f"  {a} vs {b}: share d={perm(share, A, B)}  stall s/mission {stall(A):.1f} vs {stall(B):.1f} {perm(stall, A, B)}")
print('E. Lag at onset and at the last still frame, lagging stands from a walk that end in motion after 4-10 s and >= 10 s')
import statistics
for k in ('30 v1.25', '30 master (all)', '60 v1.25', '60 master (all)'):
    for lo, hi in ((4, 10), (10, 999)):
        g = [r for r in S[k] if r['cls'] == 'moved' and lo <= r['dur'] < hi and r.get('last_fol')]
        if g: print(f"  {k:16s} {lo}-{hi}: n={len(g)} {statistics.median(lag(r) for r in g):.1f} -> {statistics.median(r['last_fol']['med_lag'] for r in g):.1f} m, halved {sum(r['last_fol']['med_lag'] <= lag(r)/2 for r in g)}/{len(g)}")
