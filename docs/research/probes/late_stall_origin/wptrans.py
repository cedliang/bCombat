import sys, collections, math
sys.path.insert(0, '.')
from tfload import *
from wpdest import at_wp, WPS
out = collections.defaultdict(collections.Counter)
for rk in ('f6a5', 'c536', '56e4'):
    run = RUNS[rk]
    for idx, sc, rep in missions(run):
        for side in ('base', 'head'):
            b = BUILDS[rk][side]
            ticks, ev, sqb, meta = load(run / f'{side}-s{idx}.log')
            owns = collections.defaultdict(list)
            for e in ev:
                if e[1] == 'own': owns[e[2]].append((e[0], e[3]))
            times = sorted(ticks)
            for a, t in zip(times, times[1:]):
                if t < 20: continue
                lead = leaders(ticks[t])
                for uid, u in ticks[t].items():
                    if uid >= 24 or not u[11] or lead.get(uid // 8) == uid: continue
                    p = ticks[a].get(uid)
                    if not p or not p[11]: continue
                    if at_wp(u, uid // 8) and not at_wp(p, uid // 8):
                        L = ticks[a].get(lead[uid // 8])
                        ow = [o for o in owns[uid] if a - 0.7 <= o[0] <= t + 0.3]
                        k = []
                        k.append('own:' + ','.join(sorted(set(o[1][0] + '/' + o[1][1] for o in ow))) if ow else 'no-own')
                        k.append('prevtask%d' % p[8])
                        k.append('prevspd0' if p[4] == 0 else 'prevmoving' if p[4] >= 0.3 else 'prevslow')
                        k.append('far' if L and math.dist(L[1:3], p[1:3]) > 25 else 'near')
                        k.append('cmd%d>%d' % (p[7], u[7]))
                        out[b][tuple(k)] += 1
                        out[b]['_total'] += 1
for b, c in out.items():
    print(b, 'transitions into waypoint destination:', c['_total'])
    for k, v in c.most_common(16):
        if k != '_total': print('    ', v, k)
