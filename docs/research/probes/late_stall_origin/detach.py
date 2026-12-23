import sys, collections, math, pickle, statistics
sys.path.insert(0, '.')
from tfload import *
from wpdest import at_wp
recs = pickle.load(open('eps_0.pkl', 'rb'))
by_mission = collections.defaultdict(list)
for r in recs:
    by_mission[(r['run'], r['side'], r['mission'])].append(r)
rows = []
for (rk, side, idx), rs in sorted(by_mission.items()):
    if rk not in ('f6a5', 'c536', '56e4'): continue
    ticks, ev, sqb, meta = load(RUNS[rk] / f'{side}-s{idx}.log')
    for r in rs:
        if not r['start_fol']: continue
        t0 = r['start']
        sq, L = r['sq'], r['uid']
        fols = [u for uid, u in ticks[t0].items() if uid < 24 and uid // 8 == sq and u[11] and uid != L]
        det = sum(at_wp(u, sq) for u in fols)
        r['det'] = det; r['nf'] = len(fols)
        rows.append(r)
pickle.dump(rows, open('eps_det.pkl', 'wb'))
for b in ('v125', 'ctl5f6d', 'master'):
    print(b)
    for lagc in ('lag<16', 'lag>=16'):
        for detc in ('0 detached', '1+ detached', 'half+ detached'):
            g = [r for r in rows if r['build'] == b and ((r['start_fol']['med_lag'] >= 16) == (lagc == 'lag>=16'))
                 and ((detc == '0 detached' and r['det'] == 0) or (detc == '1+ detached' and 0 < r['det'] < r['nf'] / 2) or (detc == 'half+ detached' and r['det'] >= r['nf'] / 2 and r['det'] > 0))]
            if not g: continue
            print(f"   {lagc:8s} {detc:15s} n={len(g):4d}  survive>=5 {sum(r['dur']>=5 for r in g)/len(g):.2f}  >=10 {sum(r['dur']>=10 for r in g)/len(g):.3f}  mean dur {statistics.mean(r['dur'] for r in g):.1f}")
