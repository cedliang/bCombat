"""Survival curve of leader free stands that begin from a walk, split by follower lag at onset."""
import sys, collections, pickle
sys.path.insert(0, '.')
from tfload import *
from afterhold import onset
recs = pickle.load(open('eps_0.pkl', 'rb'))
TS = (1, 2, 3, 4, 5, 6, 8, 10, 15, 20)
for lagsel, lab in ((lambda l: l >= 16, 'lag>=16'), (lambda l: l < 8, 'lag<8')):
    print(lab, 'P(dur >= t):', TS)
    for b in ('v125', 'ctl5f6d', 'master', 'handback'):
        g = [r for r in recs if r['build'] == b and onset(r) == 'walking' and r['start_fol'] and lagsel(r['start_fol']['med_lag'])]
        print(f"  {b:8s} n={len(g):4d} " + ' '.join(f"{sum(r['dur'] >= t for r in g)/len(g):.2f}" for t in TS))
