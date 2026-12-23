import sys, collections, math, pickle, statistics
sys.path.insert(0, '.')
from tfload import *
recs = pickle.load(open('eps_0.pkl', 'rb'))
by_mission = collections.defaultdict(list)
for r in recs:
    by_mission[(r['run'], r['side'], r['mission'])].append(r)
agg = collections.defaultdict(collections.Counter)
for (rk, side, idx), rs in sorted(by_mission.items()):
    ticks, ev, sqb, meta = load(RUNS[rk] / f'{side}-s{idx}.log')
    for r in rs:
        if r['dur'] < 5: continue
        b = r['build']
        cat = 'long10' if r['dur'] >= 10 else 'mid5'
        c = agg[(b, cat)]
        c['stands'] += 1
        fr = r['frames']
        el_frames = 0
        for t in fr:
            u = ticks[t][r['uid']]
            c['frames'] += 1
            z = u[4] == 0
            s = u[9] <= 25
            v = u[14] == 0
            c['spd0'] += z; c['sup<=25'] += s; c['nosight'] += v
            el = z and s and v
            c['elig'] += el
            el_frames += el
        # longest run of consecutive eligible frames
        c['any_elig'] += el_frames > 0
        c['elig_ge3'] += el_frames >= 3
for k in sorted(agg):
    c = agg[k]
    f = c['frames']
    print(k, 'stands', c['stands'], ' frame shares: speed 0', round(c['spd0']/f, 2), ' sup<=25', round(c['sup<=25']/f, 2), ' no personal sight', round(c['nosight']/f, 2),
          ' all three', round(c['elig']/f, 2), ' | stands with >=3 eligible frames', c['elig_ge3'])
