"""Survival of leader free stands by what preceded the onset: a hold (task 2) or cover move (task 1) in the
previous frame versus walking. Separates a hand-back effect from the at-rest recovery."""
import sys, collections, pickle
sys.path.insert(0, '.')
from tfload import *
recs = pickle.load(open('eps_0.pkl', 'rb'))
def onset(r):
    p, s = r['prev_state'], r['start_state']
    if not p or p[0] != s[0]: return 'other'
    if p[8] in (1, 2): return 'after cover task'
    if p[8] != 0: return 'after other task'
    if p[4] >= 0.3: return 'walking'
    return 'other'
for b in ('v125', 'ctl5f6d', 'master', 'handback'):
    rs = [r for r in recs if r['build'] == b]
    print(b)
    for k in ('walking', 'after cover task', 'after other task', 'other'):
        g = [r for r in rs if onset(r) == k]
        if not g: continue
        lagging = [r for r in g if r['start_fol'] and r['start_fol']['med_lag'] >= 16]
        s10 = sum(r['dur'] >= 10 for r in g) / len(g)
        l10 = (sum(r['dur'] >= 10 for r in lagging) / len(lagging)) if lagging else float('nan')
        print(f"   {k:17s} n={len(g):5d} >=10s {s10:.3f} long-s {sum(r['dur'] for r in g if r['dur']>=10):6.0f} | lagging n={len(lagging):4d} >=10s {l10:.3f}")
