"""Footprint of the leader re-issue in the logged destinations at both rates, and how far the 30 fps tick lock
rests on single missions."""
import sys, collections, math, random, io, contextlib
sys.path.insert(0, '.')
with contextlib.redirect_stdout(io.StringIO()):
    from fps60 import *
from wpdest import at_wp
random.seed(1)
print('F. Followers whose own destination is the squad waypoint; task-free MOVE leader frames with no usable destination')
for lab, srcs in SETS:
    per, tot = [], collections.Counter()
    for s in srcs:
        for idx, recs, ticks, ev, _ in data(*s):
            c = collections.Counter()
            for t in ticks:
                if t < 20: continue
                L = leaders(ticks[t])
                for uid, u in ticks[t].items():
                    if uid >= 24 or not u[11]: continue
                    if L[uid // 8] != uid: c['n'] += 1; c['wp'] += at_wp(u, uid // 8)
                    elif u[7] == 1 and u[8] == 0:
                        k = 'still' if u[4] < 0.3 else 'moving'; c['L' + k] += 1; c['bad' + k] += not dest_ok(u)
            per.append(c['wp'] / c['n']); tot.update(c)
    print(f"  {lab:21s} {tot['wp']}/{tot['n']} = {tot['wp']/tot['n']:.3f}, missions {min(per):.2f}-{max(per):.2f} | leader destination unusable: still {tot['badstill']}/{tot['Lstill']} = {tot['badstill']/tot['Lstill']:.3f}, moving {tot['badmoving']}/{tot['Lmoving']} = {tot['badmoving']/tot['Lmoving']:.3f}")
print('G. 30 fps v1.25 lock by mission: restarts, own R and phase; then R and p with each mission left out')
for minp in (2, 4, 6):
    allb = data(RUNS['f6a5'], 'base'); per = []
    for i in range(len(allb)):
        cache[('x', 'x')] = [allb[i]]; per.append(restarts('x', 'x', minp, 3.07))
    loo = [rayleigh([p for j, q in enumerate(per) if j != i for p in q]) for i in range(len(per))]
    print(f"  >={minp} s n by mission {[len(p) for p in per]} phases s {[round(rayleigh(p)[1]*3.07, 1) for p in per]} left-one-out p {min(x[2] for x in loo):.2g}-{max(x[2] for x in loo):.2g}, R {min(x[0] for x in loo):.2f}-{max(x[0] for x in loo):.2f}")
