import sys, collections, math, pickle, statistics
sys.path.insert(0, '.')
from tfload import *
from episodes import follower_stats
recs = pickle.load(open('eps_0.pkl', 'rb'))
by_mission = collections.defaultdict(list)
for r in recs:
    by_mission[(r['run'], r['side'], r['mission'])].append(r)
res = collections.defaultdict(list)
for (rk, side, idx), rs in sorted(by_mission.items()):
    ticks, ev, sqb, meta = load(RUNS[rk] / f'{side}-s{idx}.log')
    times = sorted(ticks)
    for r in rs:
        if r['cls'] != 'moved' or not r['start_fol'] or r['start_fol']['med_lag'] < 16: continue
        te = r['end_t']
        later = [t for t in times if t >= te + 10]
        f_end = follower_stats(ticks[te], r['sq'], r['uid'])
        f10 = None
        if later:
            t10 = later[0]
            if ticks[t10].get(r['uid']) and ticks[t10][r['uid']][11]:
                f10 = follower_stats(ticks[t10], r['sq'], r['uid'])
        L0 = ticks[r['start']][r['uid']]; Le = ticks[te][r['uid']]
        Lp = ticks[later[0]][r['uid']] if later and ticks[later[0]].get(r['uid']) else None
        res[r['build']].append((r['dur'], r['start_fol']['med_lag'], f_end['med_lag'] if f_end else None, f10['med_lag'] if f10 else None,
                                (Lp[2] - Le[2]) if Lp else None))
for b, rows in res.items():
    for lo, hi in ((0, 5), (5, 999)):
        g = [x for x in rows if lo <= x[0] < hi]
        if not g: continue
        def med(i):
            v = [x[i] for x in g if x[i] is not None]
            return f"{statistics.median(v):5.1f}" if v else '  na'
        print(f"{b:9s} stands {lo}-{hi} s with lag>=16 at onset n={len(g):3d}  lag at onset {med(1)}  at restart {med(2)}  10 s after restart {med(3)}  leader forward gain in those 10 s {med(4)}")
