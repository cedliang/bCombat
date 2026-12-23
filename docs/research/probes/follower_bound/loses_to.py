"""What the best place ahead (within 40 m of the man and of his leader) is weighed against, term by term.

    python3 -I loses_to.py RUN_DIR [RUN_DIR ...]     (runs made with follower_trace.sqf)
"""
import statistics as st, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from read import f, inside, load, med, moments, stay
def parts(c, w):
    """bcombat_fnc_cover_score by term, for a quiet decision, with the sheltered path given back."""
    g = f(c['g']); p = dict(base=55. if c['hi'] == '1' else 45., travel=-f(c['d']), closer=-2 * (1 - w) * max(f(c['cl']), 0), heading=w * min(g, 10),
                            slot=-.25 * max(f(c['ds']) - 8, 0), shelter=f(c['ref']))
    logged = f(c[{0: 'cq', .25: 'cm', 1: 'ca'}[w]]); p['vertical'] = logged + p['shelter'] - sum(p.values()); return p
for r in sys.argv[1:]:
    M = [load(p) for p in sorted(Path(r).glob('*-s*.log'))]; E = [x for m in M for x in moments(m) if x[1]]
    print(f'== {Path(r).name}, {len(M)} missions')
    for k in ('hold', 'free late', 'free early'):
        G = [(v, [c for c in cs if inside(c, 40, 40)]) for e in E if e[0] == k for v, cs in e[4][:1]]; G = [g for g in G if g[1]]
        if not G: continue
        print(f'  {k}: {len(G)} moments with a place, {len(G) / len(M):.2f} a mission, {len(G) / len(M) / 3:.2f} a squad')
        for w in (0, .25, 1):
            row = []
            for v, cs in G:
                P = [parts(c, w) for c in cs]; best = max(P, key=lambda p: sum(p.values())); free = max(P, key=lambda p: sum(p.values()) - p['closer'])
                row.append((stay(v), best, sum(best.values()), sum(free.values()) - free['closer'], free is not best))
            held = [x for x in row if x[0]]; bare = [x for x in row if not x[0]]
            print(f"    cover score, heading weight {w}: median total {med([x[2] for x in row])}; " + ', '.join(f"{n} {med([x[1][n] for x in row])}" for n in row[0][1])
                  + f"; in cover {len(held)}: beats staying {sum(x[2] > x[0] for x in held)}, without the closer charge {sum(x[3] > x[0] for x in held)}, short by {med([x[0] - x[2] for x in held])}"
                  + f"; no cover {len(bare)}: over 10 points {sum(x[2] > 10 for x in bare)}, without the closer charge {sum(x[3] > 10 for x in bare)}; charge changes which place ahead is best {sum(x[4] for x in row)}")
        B = [(v, max(cs, key=lambda c: f(c['pv']))) for v, cs in G]; T = [[f(x) for x in c['pt'].split(',')] for _, c in B]
        fresh = [(v, c) for v, c in B if 0 <= f(v['seen']) < 30]
        print(f"    position score: median {med([f(c['pv']) for _, c in B])}; " + ', '.join(f'{n} {med([t[j] for t in T])}' for j, n in enumerate(('shot', 'screen', 'posture', 'travel', 'open metres', 'short', 'reverse', 'progress')))
              + f"; over 4 {sum(f(c['pv']) > 4 for _, c in B)}, over 8 {sum(f(c['pv']) > 8 for _, c in B)}; can fire from it {sum(c['eng'] != '-' for _, c in B)}; own sighting within 30 s {len(fresh)}, of these over 8 {sum(f(c['pv']) > 8 for _, c in fresh)}")
