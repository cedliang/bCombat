"""For lagging walking-onset stands that end with the leader moving again: did the squad close up first?"""
import sys, collections, pickle, statistics
sys.path.insert(0, '.')
from tfload import *
from afterhold import onset
recs = pickle.load(open('eps_0.pkl', 'rb'))
for lo, hi in ((2, 999), (4, 10), (10, 999)):
    print(f'duration {lo}-{hi} s')
    for b in ('v125', 'ctl5f6d', 'master', 'handback'):
        g = [r for r in recs if r['build'] == b and onset(r) == 'walking' and r['start_fol'] and r['start_fol']['med_lag'] >= 16
             and r['cls'] == 'moved' and lo <= r['dur'] < hi and r.get('last_fol')]
        if not g: print('  ', b, 'none'); continue
        s = [r['start_fol']['med_lag'] for r in g]; e = [r['last_fol']['med_lag'] for r in g]
        closed = sum(x < 8 for x in e)
        halved = sum(b_ <= a / 2 for a, b_ in zip(s, e))
        print(f"  {b:8s} n={len(g):4d} start lag {statistics.median(s):5.1f}  lag at last still frame {statistics.median(e):5.1f}  closed<8m {closed}/{len(g)}  halved {halved}/{len(g)}")
