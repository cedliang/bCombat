import sys, collections, math, statistics, pickle
sys.path.insert(0, '.')
from tfload import *
recs = pickle.load(open('eps_0.pkl', 'rb'))
# leader-seconds after 20 s per build pool
lsec = collections.Counter(); nmis = collections.Counter()
for rk, run in RUNS.items():
    for idx, sc, rep in missions(run):
        for side in ('base', 'head'):
            b = BUILDS[rk][side]
            ticks, ev, sq, meta = load(run / f'{side}-s{idx}.log')
            times = sorted(t for t in ticks if t >= 20)
            for a, bb in zip(times, times[1:]):
                lsec[b] += (bb - a) * len(leaders(ticks[bb]))
            nmis[b] += 1
pickle.dump((lsec, nmis), open('lsec.pkl', 'wb'))
by = collections.defaultdict(list)
for r in recs:
    by[r['build']].append(r)
TH = (1, 2.5, 5, 7.5, 10, 15, 20, 30)
print('build missions leader-min stands/leader-min  share of stands lasting >= ' + ' '.join(map(str, TH)) + '   stand-seconds/leader-min')
for b in ('v125', 'ctl5f6d', 'master', 'handback'):
    rs = by[b]
    lm = lsec[b] / 60
    surv = [sum(r['dur'] >= x for r in rs) / len(rs) for x in TH]
    print(f"{b:9s} {nmis[b]:3d} {lm:7.1f} {len(rs)/lm:6.2f}   " + ' '.join(f'{s:.3f}' for s in surv) + f"   {sum(r['dur'] for r in rs)/lm:5.2f}")
    # conditional: of stands that reached x, share that ended within next 2.5 s
print()
print('hazard: of stands still going at x, share ending before x+2.5 s (uncensored ends only)')
for b in ('v125', 'ctl5f6d', 'master', 'handback'):
    rs = by[b]
    row = []
    for x in (0, 2.5, 5, 7.5, 10, 12.5, 15, 20):
        at = [r for r in rs if r['dur'] > x]
        ended = [r for r in at if r['dur'] <= x + 2.5 and not r['censored']]
        row.append(f"{len(ended)}/{len(at)}={len(ended)/len(at):.2f}" if at else 'na')
    print(f"{b:9s} " + '  '.join(row))
