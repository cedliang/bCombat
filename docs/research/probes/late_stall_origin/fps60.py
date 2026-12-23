"""The same three questions on the 60 fps panel beside the 30 fps one: how often leader stands begin, how long
those that begin from a walk with the squad 16 m or more behind last, and whether free restarts lock to the
maintenance tick. Set BTF_RUNS60_ROOT if the 60 fps logs move."""
import sys, collections, math, os
sys.path.insert(0, '.')
from pathlib import Path
from tfload import *
from episodes import extract, classify
from maint2 import marks, cluster
from phase import rayleigh

W60 = runs_root('BTF_RUNS60_ROOT', '.claude/worktrees/agent-aa25ea32e0e6c4349/tmp/runner/.hemttout/test/ab')
R60ab, R60aa = W60 / 'ab1-02cf63c46ac4', W60 / 'ab1-04223bdcaf62'
SETS = [  # label, [(run, side)]
    ('30 v1.25', [(RUNS['f6a5'], 'base')]),
    ('30 master (same run)', [(RUNS['f6a5'], 'head')]),
    ('30 master (all)', [(RUNS['f6a5'], 'head'), (RUNS['56e4'], 'base'), (RUNS['56e4'], 'head'), (RUNS['cde2'], 'base'), (RUNS['c536'], 'head')]),
    ('60 v1.25', [(R60ab, 'base')]),
    ('60 master (same run)', [(R60ab, 'head')]),
    ('60 master (all)', [(R60ab, 'head'), (R60aa, 'base'), (R60aa, 'head')]),
]
cache = {}
def data(run, side):
    if (run, side) not in cache:
        out = []
        for idx, sc, rep in missions(run):
            recs, ticks, ev, sq = extract(run / f'{side}-s{idx}.log', 0.0)
            for r in recs:
                r['cls'] = classify(r); r['mission'] = idx
            times = sorted(t for t in ticks if t >= 20)
            lsec = sum((b - a) * len(leaders(ticks[b])) for a, b in zip(times, times[1:]))
            out.append((idx, recs, ticks, ev, lsec))
        cache[(run, side)] = out
    return cache[(run, side)]
def walking(r):
    p, s = r['prev_state'], r['start_state']
    return bool(p) and p[0] == s[0] and p[8] == 0 and p[4] >= 0.3
def lag(r):
    return r['start_fol']['med_lag'] if r['start_fol'] else None
TS = (2, 4, 5, 6, 8, 10, 15, 20)
print('1. Stands per leader-minute; stands of 10 s or more')
for lab, srcs in SETS:
    ms = [m for s in srcs for m in data(*s)]
    recs = [r for m in ms for r in m[1]]; lm = sum(m[4] for m in ms) / 60
    lg = [r for r in recs if r['dur'] >= 10]
    print(f"  {lab:21s} missions {len(ms):2d} leader-min {lm:6.1f} stands {len(recs):4d} = {len(recs)/lm:.2f}/min | >=10 s {len(lg):3d} = {len(lg)/len(recs):.3f}, {sum(r['dur'] for r in lg):.0f} s, per ten missions {10*len(lg)/len(ms):.0f} / {10*sum(r['dur'] for r in lg)/len(ms):.0f} s")
for name, sel in (('lag >= 16 m', lambda l: l >= 16), ('lag 8-16 m', lambda l: 8 <= l < 16), ('lag < 8 m', lambda l: l < 8)):
    print(f'2. Stands from a walk, {name}: P(duration >= t), t =', TS)
    for lab, srcs in SETS:
        g = [r for s in srcs for m in data(*s) for r in m[1] if walking(r) and lag(r) is not None and sel(lag(r))]
        n10, n4 = sum(r['dur'] >= 10 for r in g), sum(r['dur'] >= 4 for r in g)
        print(f"  {lab:21s} n={len(g):3d} " + ' '.join(f"{sum(r['dur'] >= t for r in g)/len(g):.2f}" for t in TS) + f" | >=10 s {n10}/{len(g)}; of those alive at 4 s {n10}/{n4}={n10/n4:.2f}")
print('   per mission, seconds of stands >= 10 s that begin with lag >= 16 m (any onset), base/head; then all such stands')
for lab, run in (('30 v1.25/master', RUNS['f6a5']), ('60 v1.25/master', R60ab), ('60 master/master', R60aa)):
    f = lambda recs, need: sum(r['dur'] for r in recs if r['dur'] >= 10 and (not need or (lag(r) is not None and lag(r) >= 16)))
    rows = [(f(b[1], 1), f(h[1], 1), f(b[1], 0), f(h[1], 0)) for b, h in zip(data(run, 'base'), data(run, 'head'))]
    print(f"  {lab:17s} " + ' '.join(f'{a:.0f}/{b:.0f}' for a, b, _, _ in rows) + f"  total {sum(r[0] for r in rows):.0f}/{sum(r[1] for r in rows):.0f}  head higher {sum(r[1] > r[0] for r in rows)}/{len(rows)}"
          + ' || ' + ' '.join(f'{c:.0f}/{d:.0f}' for _, _, c, d in rows) + f"  total {sum(r[2] for r in rows):.0f}/{sum(r[3] for r in rows):.0f}  head higher {sum(r[3] > r[2] for r in rows)}/{len(rows)}")
print('   long stands (>= 10 s) on v1.25 by lag at onset and personal sight at onset')
for lab in ('30 v1.25', '60 v1.25', '60 master (all)'):
    srcs = dict(SETS)[lab]; g = [r for s in srcs for m in data(*s) for r in m[1] if r['dur'] >= 10 and lag(r) is not None]
    print(f"  {lab:17s} n={len(g)} lag>=16 {sum(lag(r) >= 16 for r in g)}  8-16 {sum(8 <= lag(r) < 16 for r in g)}  <8 {sum(lag(r) < 8 for r in g)}  sight at onset {sum(bool(r['start_state'][14]) for r in g)}  from a walk {sum(walking(r) for r in g)}")
def clock(run, side):
    best = []
    diffs = []
    for idx, recs, ticks, ev, _ in data(run, side):
        st = cluster(marks(ev)); diffs += [b - a for a, b in zip(st, st[1:]) if b - a < 13]
    for P in [2.9 + 0.01 * i for i in range(60)]:
        best.append((rayleigh([(d % P) / P for d in diffs])[0], P))
    return len(diffs), max(best)
def restarts(run, side, minp, P, window=9.5):
    """Free pauses of the leader (no task, MOVE, no owner event of his) that end toward the same destination."""
    out = []
    for idx, recs, ticks, ev, _ in data(run, side):
        times = sorted(ticks); st = cluster(marks(ev)); owns = collections.defaultdict(list); starts = {}
        for e in ev:
            if e[1] == 'own': owns[e[2]].append(e[0])
        for e in ev:
            if e[1] != 'lpause': continue
            t, uid, (sqi, on) = e[0], e[2], e[3]
            if on == 1: starts[sqi] = (t, uid); continue
            if sqi not in starts: continue
            t0, uid0 = starts.pop(sqi)
            if t - t0 + 2.0 < minp or t < 20 or uid0 != uid: continue
            fr = [ticks[x][uid] for x in times if t0 - 2 <= x <= t + 0.5 and uid in ticks[x]]
            if not fr or any(u[8] != 0 or u[7] != 1 for u in fr) or any(t0 - 2 <= x <= t + 0.5 for x in owns[uid]): continue
            after = [ticks[x][uid] for x in times if t + 0.5 < x <= t + 4 and uid in ticks[x]]
            if not after or not dest_ok(fr[-1]) or not dest_ok(after[-1]) or math.dist(fr[-1][16], after[-1][16]) > 5: continue
            near = [m for m in st if abs(m - t) <= window]
            if near:
                m = min(near, key=lambda m: abs(m - t)); out.append(((t - m) % P) / P)
    return out
print('3. Clock from cover releases, and lock of same-destination free restarts (R, phase s, p)')
for lab, run, side in (('30 v1.25', RUNS['f6a5'], 'base'), ('30 master', RUNS['f6a5'], 'head'), ('60 v1.25', R60ab, 'base'),
                       ('60 master', R60ab, 'head'), ('60 master A', R60aa, 'base'), ('60 master B', R60aa, 'head')):
    n, (Rc, Pb) = clock(run, side)
    for P, tag in ((3.07, 'P 3.07'), (Pb, f'own P {Pb:.2f}')):
        row = []
        for minp in (2, 4, 6):
            ph = restarts(run, side, minp, P); R, mean, p = rayleigh(ph)
            row.append(f">={minp}s n={len(ph):3d} R={R:.2f} ph={mean*P:.1f} p={p:.3g}")
        print(f"  {lab:12s} clock gaps {n:3d} R={Rc:.2f} | {tag:10s} " + ' | '.join(row))
