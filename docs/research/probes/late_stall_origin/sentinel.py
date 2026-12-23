import sys, collections, math
sys.path.insert(0, '.')
from tfload import *
CMD = {0: 'none', 1: 'MOVE', 2: 'STOP', 3: 'ATTACK', 4: 'FIRE', 5: 'HIDE', 6: 'HEAL', 7: 'other'}
for rk in ('f6a5', 'c536'):
    run = RUNS[rk]
    for side in ('base', 'head'):
        c = collections.Counter(); vals = collections.Counter(); fol = collections.Counter()
        for idx, sc, rep in missions(run):
            ticks, ev, sq, meta = load(run / f'{side}-s{idx}.log')
            for t in sorted(ticks):
                if t < 20: continue
                lead = leaders(ticks[t])
                for uid, u in ticks[t].items():
                    if uid >= 24 or not u[11]: continue
                    role = 'L' if lead.get(uid // 8) == uid else 'F'
                    d = 'empty' if not u[16] else ('sent' if max(map(abs, u[16])) >= 500 else 'ok')
                    if u[8] == 0:
                        c[(role, CMD[u[7]], d)] += 1
                    if d == 'sent':
                        vals[(role, CMD[u[7]], u[8], tuple(u[16]))] += 1
        print(rk, side, BUILDS[rk][side])
        for k in sorted(c):
            if k[2] != 'ok': print('   ', k, c[k])
        print('    sentinel values', vals.most_common(8))
