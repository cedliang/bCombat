import sys, collections, math, pickle, statistics
sys.path.insert(0, '.')
from tfload import *
from wpdest import at_wp
recs = pickle.load(open('eps_0.pkl', 'rb'))
by_mission = collections.defaultdict(list)
for r in recs:
    by_mission[(r['run'], r['side'], r['mission'])].append(r)
out = collections.defaultdict(collections.Counter)
for (rk, side, idx), rs in sorted(by_mission.items()):
    b = BUILDS[rk][side]
    if rk not in ('f6a5', 'c536', '56e4'): continue
    ticks, ev, sqb, meta = load(RUNS[rk] / f'{side}-s{idx}.log')
    times = sorted(ticks)
    pos = {t: i for i, t in enumerate(times)}
    # member-1 transition flags per squad per interval index
    m1t = collections.defaultdict(set)
    for i in range(1, len(times)):
        a, t = times[i-1], times[i]
        if t < 20: continue
        lead = leaders(ticks[t])
        for sq, L in lead.items():
            fols = sorted(uid for uid, u in ticks[t].items() if uid < 24 and uid // 8 == sq and u[11] and uid != L)
            if not fols: continue
            m1 = fols[0]
            p, u = ticks[a].get(m1), ticks[t].get(m1)
            out[b]['intervals'] += 1
            if p and u and at_wp(u, sq) and not at_wp(p, sq):
                m1t[sq].add(i); out[b]['m1_trans'] += 1
    for r in rs:
        if r['cls'] != 'moved' or r['end_t'] is None or not r['start_fol']: continue
        k = pos[r['end_t']]
        hit = any(j in m1t[r['sq']] for j in range(k - 1, k + 3))   # intervals ending at frames k-1..k+2
        lagcat = 'lag>=16' if r['start_fol']['med_lag'] >= 16 else 'lag<16'
        durcat = 'dur>=5' if r['dur'] >= 5 else 'dur<5'
        out[b][(lagcat, durcat, 'n')] += 1
        out[b][(lagcat, durcat, 'hit')] += hit
for b, c in out.items():
    base = c['m1_trans'] / c['intervals']
    print(f"{b:8s} member-1 base rate per interval {base:.4f} -> expected in a 4-interval window {1-(1-base)**4:.3f}")
    for lag in ('lag<16', 'lag>=16'):
        for d in ('dur<5', 'dur>=5'):
            n = c[(lag, d, 'n')]
            if n: print(f"     restarts {lag} {d}: member 1 switches to the waypoint within the window {c[(lag, d, 'hit')]}/{n} = {c[(lag, d, 'hit')]/n:.3f}")
