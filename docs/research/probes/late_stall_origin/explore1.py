import sys, collections, math
sys.path.insert(0, '.')
from tfload import *
CMD = {0: 'none', 1: 'MOVE', 2: 'STOP', 3: 'ATTACK', 4: 'FIRE', 5: 'HIDE', 6: 'HEAL', 7: 'other'}
for rk in ('f6a5', '56e4', 'c536'):
    run = RUNS[rk]
    for side in ('base', 'head'):
        c = collections.Counter(); n = 0
        for idx, sc, rep in missions(run):
            ticks, ev, sq, meta = load(run / f'{side}-s{idx}.log')
            for t in sorted(ticks):
                if t < 20: continue
                for s, uid in leaders(ticks[t]).items():
                    u = ticks[t][uid]
                    n += 1
                    still = u[4] < 0.3
                    d = 'empty' if not u[16] else ('sent' if max(map(abs, u[16])) >= 500 else ('far' if math.dist(u[1:3], u[16]) > 25 else 'near'))
                    c[(('still' if still else 'move'), CMD[u[7]], u[8], d)] += 1
        print(rk, side, BUILDS[rk][side], n)
        for k, v in c.most_common(14):
            print('   ', k, v, round(v / n, 3))
