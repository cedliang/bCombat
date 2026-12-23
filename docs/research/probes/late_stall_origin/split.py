"""Standing time of living attackers after 20 s, by role and state, base against head, with pairs.

    python3 -I split.py RUN_DIR [RUN_DIR ...]

Still is below 0.3 m/s. Sustained is a run of still samples of 4 s or more (first to last sample plus one interval).
Shares are of living attacker time. Leader: the lowest living uid of the squad.
"""
import collections, statistics, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from tfload import *
STATE = {1: 'hold/cover', 2: 'hold/cover', 3: 'fire'}
def state(u):
    if u[8] in STATE: return STATE[u[8]]
    if u[8]: return 'other task'
    return 'free MOVE' if u[7] == 1 else 'free other'
def mission(log):
    ticks, *_ = load(log); times = [t for t in sorted(ticks) if t >= 20]
    dt = statistics.median(b - a for a, b in zip(times, times[1:]))
    c = collections.Counter(); runs = {}
    lead = {t: set(leaders(ticks[t]).values()) for t in times}
    def close(uid):
        r = runs.pop(uid, [])
        if r and r[-1][0] - r[0][0] + dt >= 4:
            for t, k in r: c[('sust',) + k] += 1; c['sust'] += 1
    for t in times:
        for uid, u in ticks[t].items():
            if uid >= 24: continue
            if not u[11]: close(uid); continue
            role = 'leader' if uid in lead[t] else 'follower'
            c['n'] += 1; c[('n', role)] += 1
            if u[4] < .3:
                k = (role, state(u)); c[('still',) + k] += 1; c['still'] += 1; runs.setdefault(uid, []).append((t, k))
            else: close(uid)
    for uid in list(runs): close(uid)
    return c
if __name__ == '__main__':
    for r in sys.argv[1:]:
        run = Path(r); D = {s: [mission(run / f'{s}-s{i}.log') for i, _, _ in missions(run)] for s in ('base', 'head')}
        T = {s: sum(D[s], collections.Counter()) for s in D}
        print('==', run.name)
        for kind in ('sust', 'still'):
            b, h = (T[s][kind] / T[s]['n'] for s in ('base', 'head')); p = [(x[kind] / x['n'], y[kind] / y['n']) for x, y in zip(D['base'], D['head'])]
            print(f"  {'sustained' if kind == 'sust' else 'all still':9s} base {b:.3f} head {h:.3f} diff {h - b:+.3f}  head lower in {sum(y < x for x, y in p)}/{len(p)}  pairs " + ' '.join(f'{x:.2f}/{y:.2f}' for x, y in p))
            keys = sorted({k for s in T for k in T[s] if isinstance(k, tuple) and k[0] == kind}, key=lambda k: k[1:])
            for k in keys:
                b, h = T['base'][k] / T['base']['n'], T['head'][k] / T['head']['n']
                print(f"     {k[1]:8s} {k[2]:11s} base {b:.3f} head {h:.3f} diff {h - b:+.3f}")
        print('  leader share of attacker time', {s: round(T[s][('n', 'leader')] / T[s]['n'], 3) for s in T})
