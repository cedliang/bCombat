import sys, collections, math, pickle, statistics
sys.path.insert(0, '.')
from tfload import *
from wpdest import WPS
recs = pickle.load(open('eps_0.pkl', 'rb'))
by_mission = collections.defaultdict(list)
for r in recs:
    by_mission[(r['run'], r['side'], r['mission'])].append(r)
agg = collections.defaultdict(collections.Counter)
for (rk, side, idx), rs in sorted(by_mission.items()):
    ticks, ev, sqb, meta = load(RUNS[rk] / f'{side}-s{idx}.log')
    times = sorted(ticks)
    for r in rs:
        if r['end_t'] is None or r['dur'] < 5: continue
        b = r['build']; c = agg[b]
        uid, sq = r['uid'], r['sq']
        last = ticks[r['frames'][-1]][uid]
        k = times.index(r['end_t'])
        nxt = [ticks[t].get(uid) for t in times[k:k + 3]]
        nxt = [u for u in nxt if u and u[11]]
        d0 = tuple(last[16])
        wp_last = any(math.dist(d0, w) <= 3 for w in WPS[sq])
        c['n'] += 1
        c['dest_at_wp_during'] += wp_last
        changed = [u for u in nxt if u[16] and tuple(u[16]) != d0 and (not u[16] or max(map(abs, u[16])) >= 500 or math.dist(u[16], d0) > 5)]
        c['dest_changed_at_end'] += bool(changed)
        if changed:
            u = changed[0]
            if u[16] and max(map(abs, u[16])) < 500:
                if any(math.dist(u[16], w) <= 3 for w in WPS[sq]): c['->wp'] += 1
                elif u[15] and math.dist(u[16], u[15]) < 15: c['->near perceived enemy'] += 1
                else: c['->other'] += 1
            else:
                c['->sentinel/empty'] += 1
        c['cls_' + r['cls']] += 1
        c['cmd_end_%d' % (nxt[0][7] if nxt else -1)] += 1
for b, c in agg.items():
    print(b, dict(sorted(c.items())))
