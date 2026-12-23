import sys, collections, math, pickle, statistics
sys.path.insert(0, '.')
from tfload import *
recs = pickle.load(open('eps_0.pkl', 'rb'))
def q(xs):
    xs = sorted(xs)
    if not xs: return 'na'
    return f"med {statistics.median(xs):.1f} [{xs[len(xs)//4]:.1f},{xs[3*len(xs)//4]:.1f}]"
for minlen in (5, 10):
    print('== stands >=', minlen, 's ended by moving')
    for b in ('v125', 'ctl5f6d', 'master', 'handback'):
        rs = [r for r in recs if r['build'] == b and r['cls'] == 'moved' and r['dur'] >= minlen and r['start_fol'] and r['last_fol'] and r['end_fol']]
        lag0 = [r['start_fol']['med_lag'] for r in rs]
        lag1 = [r['last_fol']['med_lag'] for r in rs]
        dlag = [r['last_fol']['med_lag'] - r['start_fol']['med_lag'] for r in rs]
        mov1 = [r['last_fol']['moving'] / r['last_fol']['n'] for r in rs]
        mov2 = [r['end_fol']['moving'] / r['end_fol']['n'] for r in rs]
        closed = sum(d <= -2 for d in dlag)
        print(f"{b:9s} n={len(rs):3d} lag start {q(lag0)} | lag at last still {q(lag1)} | change {q(dlag)} closed>=2m {closed}/{len(rs)} | fol moving at last still {statistics.mean(mov1):.2f} at restart {statistics.mean(mov2):.2f}")
