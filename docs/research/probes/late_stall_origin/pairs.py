"""Per-pair robustness in f6a5 (v1.25 base, master head) and c536 (5f6d839 base, master head):
seconds of free stands that last >=10 s and begin with followers >=16 m behind, per mission."""
import sys, collections, pickle
sys.path.insert(0, '.')
from tfload import *
recs = pickle.load(open('eps_0.pkl', 'rb'))
for run in ('f6a5', 'c536', '56e4'):
    agg = collections.defaultdict(lambda: [0.0, 0.0, 0.0, 0.0])
    for r in recs:
        if r['run'] != run: continue
        k = agg[r['mission']]
        i = 0 if r['side'] == 'base' else 1
        if r['dur'] >= 10:
            k[i + 2] += r['dur']
            if r['start_fol'] and r['start_fol']['med_lag'] >= 16:
                k[i] += r['dur']
    print(run, 'mission: lagging-long base/head | all-long base/head')
    wins_lag = wins_all = 0
    for m in sorted(agg):
        b, h, ab, ah = agg[m]
        wins_lag += h > b; wins_all += ah > ab
        print(f'  {m:2d}  {b:6.1f} {h:6.1f} | {ab:6.1f} {ah:6.1f}')
    tb = sum(v[0] for v in agg.values()); th = sum(v[1] for v in agg.values())
    print(f'  totals lagging {tb:.0f} vs {th:.0f}; head>base in {wins_lag}/{len(agg)} (lagging), {wins_all}/{len(agg)} (all long)')
