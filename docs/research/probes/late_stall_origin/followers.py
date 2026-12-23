"""Followers' still, task-free frames by build, split by whether their leader is in a free stand at that frame.
Shows whether the followers' excess on master sits under a standing leader (downstream) or apart from it."""
import sys, collections
sys.path.insert(0, '.')
from tfload import *
from episodes import free_still
acc = collections.defaultdict(lambda: collections.Counter())
for rk, run in RUNS.items():
    for idx, sc, rep in missions(run):
        for side in ('base', 'head'):
            b = BUILDS[rk][side]
            ticks, ev, sq, meta = load(run / f'{side}-s{idx}.log')
            for t in sorted(ticks):
                if t < 20: continue
                fr = ticks[t]
                lead = leaders(fr)
                for s, luid in lead.items():
                    lstand = free_still(fr[luid])
                    for uid, u in fr.items():
                        if uid >= 24 or uid // 8 != s or uid == luid or not u[11]: continue
                        k = 'leader standing' if lstand else 'leader not standing'
                        c = acc[(b, k)]
                        c['n'] += 1
                        c['still_free'] += (u[4] < 0.3 and u[8] == 0)
                        c['still_free_far'] += (u[4] < 0.3 and u[8] == 0 and far_destination(u))
                        c['still_any'] += (u[4] < 0.3)
for b in ('v125', 'ctl5f6d', 'master', 'handback'):
    tot = acc[(b, 'leader standing')]['n'] + acc[(b, 'leader not standing')]['n']
    for k in ('leader standing', 'leader not standing'):
        c = acc[(b, k)]
        print(f"{b:8s} {k:20s} share of follower frames {c['n']/tot:.3f}  still&free {c['still_free']/c['n']:.3f}  still&free&dest>25m {c['still_free_far']/c['n']:.3f}  still any {c['still_any']/c['n']:.3f}  (n={c['n']})")
    allc = acc[(b, 'leader standing')] + acc[(b, 'leader not standing')]
    print(f"{b:8s} {'all':20s} still&free {allc['still_free']/allc['n']:.3f}  still any {allc['still_any']/allc['n']:.3f}")
