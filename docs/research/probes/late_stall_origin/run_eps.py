import sys, collections, math, statistics, pickle
sys.path.insert(0, '.')
from tfload import *
from episodes import extract, classify
min_len = float(sys.argv[1]) if len(sys.argv) > 1 else 10.0
allrec = []
for rk, run in RUNS.items():
    for idx, sc, rep in missions(run):
        for side in ('base', 'head'):
            recs, ticks, events, sqbeh = extract(run / f'{side}-s{idx}.log', min_len)
            for r in recs:
                r['run'] = rk; r['side'] = side; r['build'] = BUILDS[rk][side]; r['mission'] = idx; r['sc'] = sc
                r['cls'] = classify(r)
            allrec += recs
pickle.dump(allrec, open(f'eps_{int(min_len)}.pkl', 'wb'))
by = collections.defaultdict(list)
for r in allrec:
    key = r['build'] if r['build'] != 'master' else 'master'
    by[(r['run'], r['side'], r['build'])].append(r)
for k in sorted(by):
    rs = by[k]
    c = collections.Counter(r['cls'] for r in rs)
    print(k, 'n', len(rs), 'sec', round(sum(r['dur'] for r in rs)), dict(c))
