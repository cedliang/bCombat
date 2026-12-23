import sys, collections, math
sys.path.insert(0, '.')
from tfload import *
WPS = {0: [(-68, 178)], 1: [(56, 178)], 2: [(0, 86), (0, 174)]}
def at_wp(u, sq):
    return bool(u[16]) and max(map(abs, u[16])) < 500 and any(math.dist(u[16], w) <= 3 for w in WPS[sq])
if __name__ == "__main__":
    res = collections.defaultdict(lambda: collections.Counter())
    permission = collections.defaultdict(list)
    for rk, run in RUNS.items():
        for idx, sc, rep in missions(run):
            for side in ('base', 'head'):
                b = BUILDS[rk][side]
                ticks, ev, sq, meta = load(run / f'{side}-s{idx}.log')
                c = collections.Counter()
                for t in sorted(ticks):
                    if t < 20: continue
                    lead = leaders(ticks[t])
                    for uid, u in ticks[t].items():
                        if uid >= 24 or not u[11]: continue
                        role = 'L' if lead.get(uid // 8) == uid else 'F'
                        c[role + '_n'] += 1
                        if at_wp(u, uid // 8):
                            c[role + '_wp'] += 1
                            if role == 'F': c['F_wp_idx%d' % (uid - lead[uid // 8])] += 1
                res[b].update(c)
                permission[b].append(c['F_wp'] / c['F_n'])
    for b, c in res.items():
        print(b, 'leader frames at wp share', round(c['L_wp'] / c['L_n'], 3), ' follower frames at wp share', round(c['F_wp'] / c['F_n'], 4), c['F_wp'], 'of', c['F_n'],
              ' by index offset', sorted((k, v) for k, v in c.items() if k.startswith('F_wp_idx')))
        print('    per mission follower share', [round(x, 3) for x in permission[b]])
