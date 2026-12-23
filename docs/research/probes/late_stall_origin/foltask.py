"""Followers' frames by task code and stillness, per build (attackers, t >= 20 s, alive, not the squad's leader)."""
import sys, collections
sys.path.insert(0, '.')
from tfload import *
acc = collections.defaultdict(collections.Counter)
for rk, run in RUNS.items():
    for idx, sc, rep in missions(run):
        for side in ('base', 'head'):
            b = BUILDS[rk][side]
            ticks, ev, sq, meta = load(run / f'{side}-s{idx}.log')
            for t in sorted(ticks):
                if t < 20: continue
                fr = ticks[t]; lead = leaders(fr)
                for uid, u in fr.items():
                    if uid >= 24 or not u[11]: continue
                    role = 'leader' if lead.get(uid // 8) == uid else 'follower'
                    c = acc[(b, role)]
                    c['n'] += 1
                    c['task%d' % u[8]] += 1
                    if u[4] < 0.3: c['still_task%d' % u[8]] += 1
names = {0: 'none', 1: 'cover move', 2: 'hold', 3: 'fire', 4: 'peek', 5: 'throw', 6: 'scout', 7: 'other'}
for role in ('follower', 'leader'):
    print('==', role, ' still share of all frames, by task (n frames)')
    for b in ('v125', 'ctl5f6d', 'master', 'handback'):
        c = acc[(b, role)]; n = c['n']
        parts = ' '.join(f"{names[k]} {c['still_task%d' % k]/n:.3f}" for k in range(8) if c['task%d' % k])
        print(f"  {b:8s} n={n:6d} still total {sum(c['still_task%d' % k] for k in range(8))/n:.3f} | {parts}")
