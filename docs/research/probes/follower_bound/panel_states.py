"""What attacking followers do while they stand, from the ordinary log of a 24v24 panel run (no trace needed), and a
straight-line estimate of ground ahead from the logged objects.

    python3 -I panel_states.py LABEL=RUN_DIR:ARM[,RUN_DIR:ARM...] ...        ARM is base or head

The estimate places a man 1.6 m behind each logged object, on the far side from the enemy point he is logged to perceive.
It knows nothing of the mod's search, protection rays, occupancy or scores.
"""
import collections, json, math, re, statistics as st, sys
from pathlib import Path
LINE = re.compile(r'\[BTF_(TICK|EVT|OBJ|SQMETA|META)\] (\[.*\])"')
D = lambda a, b: math.hypot(a[0] - b[0], a[1] - b[1])
def load(p):
    m = {'tick': [], 'evt': [], 'obj': [], 'sq': {}}
    for line in p.read_text(errors='replace').splitlines():
        r = LINE.search(line)
        if not r: continue
        d, k = json.loads(r.group(2).replace('""', '"')), r.group(1)
        if k == 'TICK': m['tick'].append(d)
        elif k == 'EVT': m['evt'].append(d)
        elif k == 'OBJ': m['obj'] += d
        elif k == 'SQMETA': m['sq'][d[0]] = d[1]
        else: m['meta'] = d
    return m
def goal(m, sq, t): return [0, 174] if sq == 2 and t >= 70 and 'broken' in m['meta'][0] else m['sq'][sq][7]
def ahead(p, thr, g, leader, objs):
    """Nearest estimated place at least 4 m nearer the goal, half a metre a metre, within 40 m of the leader."""
    best = 999
    for o in objs:
        c = (o[1], o[2]); d = D(c, thr)
        if d < 5: continue
        q = (c[0] + (c[0] - thr[0]) * 1.6 / d, c[1] + (c[1] - thr[1]) * 1.6 / d); r, gain = D(p, q), D(p, g) - D(q, g)
        if r >= 3 and gain >= max(4, r / 2) and D(q, leader) <= 40: best = min(best, r)
    return best
def mission(p):
    m = load(p); C = collections.Counter(); near = collections.defaultdict(list)
    danger = collections.defaultdict(list); shot = collections.defaultdict(list); first = {}
    for e in m['evt']:
        if e[1] == 'sup': danger[e[2]].append(e[0])
        elif e[1] == 'hit': danger[e[3][0]].append(e[0])
        elif e[1] == 'shot': shot[e[2]].append(e[0])
    for t, sq, tup in m['tick']:
        alive = [u for u in tup if u[11] == 1]
        if sq > 2 or t < 20 or not alive: continue
        L = min(alive, key=lambda u: u[0]); g = goal(m, sq, t); LP = (L[1], L[2])
        for u in alive:
            if u is L: continue
            p = (u[1], u[2]); i = u[0]; C['n'] += 1
            if u[8] != 2: first.pop(i, None)
            if u[4] >= .3: C['moving'] += 1; continue
            hot = any(0 <= t - x < 6 for x in danger[i]); fires = any(0 <= t - x < 3 for x in shot[i]); k = 'other'
            if D(LP, g) <= 10 or D(p, g) <= 15: k = 'at the goal'
            elif u[8] == 2: k = 'hold, under fire' if hot else 'hold, quiet'
            elif u[8]: k = 'another task'
            elif u[7] == 3: k = 'engine ATTACK'
            elif hot or fires: k = 'free, firing or under fire'
            elif u[16] and u[16][0] > -2900 and D(p, u[16]) > 10: k = 'free, idle, bound for a point over 10 m away'
            else: k = 'free, idle near his slot'
            C[k] += 1
            if k == 'hold, quiet': first.setdefault(i, D(LP, g)); ok = first[i] - D(LP, g) < 5
            else: ok = k == 'free, idle near his slot' and t >= 90
            if ok and u[15]: near[k].append(ahead(p, u[15], g, LP, m['obj']))
    return C, near
for a in sys.argv[1:] if __name__ == "__main__" else ():
    label, _, spec = a.partition('=')
    R = [mission(p) for s in spec.split(',') for p in sorted(Path(s.rpartition(':')[0]).glob(s.rpartition(':')[2] + '-s*.log'))]
    n = sum(c['n'] for c, _ in R); print(f'== {label}: {len(R)} missions, {n} living attacking follower samples after 20 s')
    for k in sorted({k for c, _ in R for k in c} - {'n'}, key=lambda k: -sum(c[k] for c, _ in R)):
        v = [c[k] / c['n'] for c, _ in R]; print(f'   {k:46s} {st.mean(v):.3f} (standard error {st.stdev(v) / len(v) ** .5:.3f})')
    for k in ('hold, quiet', 'free, idle near his slot'):
        v = [x for _, q in R for x in q[k]]
        print(f"   {k}{' after 90 s' if 'slot' in k else ''}: estimated ground within 25 m {sum(x <= 25 for x in v) / len(v):.2f}, 40 m {sum(x <= 40 for x in v) / len(v):.2f} of {len(v)} samples")
