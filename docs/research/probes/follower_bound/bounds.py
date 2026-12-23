"""How much standing could a move to protected ground ahead remove at most? Several readings, from loose to generous.

    python3 -I bounds.py RUN_DIR [RUN_DIR ...]     (runs made with follower_trace.sqf)
"""
import statistics as st, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from read import WALK, dist, f, inside, load, med, moments, stay, xy
for r in sys.argv[1:]:
    M = [load(p) for p in sorted(Path(r).glob('*-s*.log'))]
    dt = st.mean(f(b['t']) - f(a['t']) for m in M for a, b in zip(m['n'], m['n'][1:]))
    sec = dt * sum(f(d['all']) for m in M for d in m['n'])
    E = [x for m in M for x in moments(m) if x[1]]
    print(f'== {Path(r).name}: {len(M)} missions, {sec:.0f} living attacking follower seconds')
    for R, L in ((25, 40), (40, 40), (40, 50), (55, 50)):
        out = []
        for ks in (('hold',), ('free late',), ('hold', 'free late', 'free early')):
            w = [min(f(c['d']) for c in cs if inside(c, R, L)) for k, _, _, _, evs in E if k in ks for v, cs in evs[:1] if any(inside(c, R, L) for c in cs)]
            w2 = [min(f(c['d']) for c in cs if inside(c, R, L)) for k, _, _, _, evs in E if k in ks for v, cs in evs if any(inside(c, R, L) for c in cs)]
            out.append(f"{'+'.join(ks) if len(ks) < 3 else 'all three'} {len(w)} moves {sum(w) / WALK / sec:.3f}, a move at every examination {len(w2)} {sum(w2) / WALK / sec:.3f}")
        print(f'  ground within {R} m of him and {L} m of the leader: ' + '; '.join(out))
    # Every second in the state, short stretches included, times the share of examinations that found ground.
    tot = 0
    for k, key, lo, hi in (('hold', 'h', 0, 1e9), ('free late', 's', 90, 1e9), ('free early', 's', 0, 90)):
        secs = dt * sum(f(d[key]) for m in M for d in m['n'] if lo <= f(d['t']) < hi)
        ex = [cs for e in E if e[0] == k for _, cs in e[4]]; p = sum(any(inside(c, 40, 40) for c in cs) for cs in ex) / max(1, len(ex))
        tot += secs * p; print(f'  {k}: {secs / sec:.3f} of living follower time in the state; ground within 40/40 in {p:.2f} of {len(ex)} examinations; product {secs * p / sec:.3f}')
    print(f'  if every such second became walking: {tot / sec:.3f}')
    for k in ('hold', 'free late'):
        F = [(v, cs) for e in E if e[0] == k for v, cs in e[4][:1]]
        still = sum(f(v['lv']) < .3 for v, _ in F)
        wide = [(v, min((c for c in cs if inside(c, 55, 50)), key=lambda c: f(c['d']))) for v, cs in F if any(inside(c, 55, 50) for c in cs)]
        print(f'  {k}: leader standing in {still}/{len(F)}; nearest within 55/50: {len(wide)} of {len(F)}, {med([f(c["d"]) for _, c in wide])} m away, {med([f(c["exp"]) for _, c in wide])} m in the open, '
              f'position score {med([f(c["pv"]) for _, c in wide])}; other known enemies who see it {st.mean([f(c["out"]) for _, c in wide] or [0]):.2f}, see him now {st.mean([f(v["out"]) for v, _ in wide] or [0]):.2f}')
    g = [f(c['g']) for e in E for v, cs in e[4][:1] for c in [min((c for c in cs if inside(c, 40, 40)), key=lambda c: f(c['d']), default=None)] if c]
    men = sum(max(f(d['all']) for d in m['n']) for m in M)
    print(f'  ground gained if each man took the nearest at 40/40 once a moment: {sum(g):.0f} m over {men:.0f} followers, {sum(g) / men:.1f} m a man')
