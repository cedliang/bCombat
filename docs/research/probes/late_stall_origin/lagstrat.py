import sys, collections, math, pickle, statistics
sys.path.insert(0, '.')
from tfload import *
recs = pickle.load(open('eps_0.pkl', 'rb'))
lsec, nmis = pickle.load(open('lsec.pkl', 'rb'))
bins = [(-99, 8, '<8 m'), (8, 16, '8-16 m'), (16, 999, '>=16 m')]
for b in ('v125', 'ctl5f6d', 'master', 'handback'):
    lm = lsec[b] / 60
    rs = [r for r in recs if r['build'] == b and r['start_fol']]
    print(b, 'stands', len(rs))
    for lo, hi, lab in bins:
        g = [r for r in rs if lo <= r['start_fol']['med_lag'] < hi]
        if not g: continue
        s5 = sum(r['dur'] >= 5 for r in g) / len(g)
        s10 = sum(r['dur'] >= 10 for r in g) / len(g)
        s15 = sum(r['dur'] >= 15 for r in g) / len(g)
        print(f"    start lag {lab:7s} onsets/leader-min {len(g)/lm:5.2f}  survive>=5s {s5:.2f}  >=10s {s10:.3f}  >=15s {s15:.3f}  stand-s/leader-min {sum(r['dur'] for r in g)/lm:5.2f}  long(>=10) s/leader-min {sum(r['dur'] for r in g if r['dur']>=10)/lm:5.2f}")
