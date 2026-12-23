"""How followers' cover holds end, how long they last and, where the arm logged it, who led the man's formation before.

    python3 -I holds_end.py LABEL=RUN_DIR[:swap] ...        base is master, head the arm; swap when it is the other way

Attackers who are not the squad's leader (lowest living number) when the hold begins. A hold runs from the observer's
"holding" to its "released". Per mission: seconds of ended holds, mean length, share ended "order resumed". The formation
before is the last maintenance pass before the cover move or, with no move, before the hold.
"""
import collections, statistics as st, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from tfload import *
from issues import arm_lines
def holds(log, prefix='legacy recovery'):
    T, ev, _, _ = load(log); times = sorted(T); out = []; start, went = {}, {}
    forms = [(t, dict(map(tuple, f))) for t, f in arm_lines(log, prefix)[1] if f and f[0][0] < 24]
    for e in ev:
        if e[1] != 'own' or not 0 <= e[2] < 24 or e[3][0] != 'cover': continue
        uid, k = e[2], e[3][1]
        if k in ('requested', 'moving'): went.setdefault(uid, e[0])
        elif k == 'holding': start[uid] = e[0], went.pop(uid, e[0])
        elif k in ('released', 'abandoned'):
            went.pop(uid, None)
            if k == 'released' and uid in start:
                a, m = start.pop(uid); f = [x for x in times if x <= a]
                if f and leaders(T[f[-1]]).get(uid // 8) == uid: continue
                p = [x for t, x in forms if t < m and m - t < 4 and uid in x]
                out.append(dict(uid=uid, s=e[0] - a, why=str(e[3][3]) if len(e[3]) > 3 else '', led=None if not p else 'own' if p[-1][uid] == uid else "leader's" if p[-1][uid] == next(iter(p[-1])) else "another's"))
    return out
def main():
    for a in sys.argv[1:]:
        lab, run = a.split('=', 1); sw = run.endswith(':swap'); run = Path(run.removesuffix(':swap')); S = {}
        for s in ('base', 'head'): S[s] = [holds(run / f'{s}-s{i}.log') for i, sc, rep in missions(run)]
        if sw: S = {'base': S['head'], 'head': S['base']}
        print('==', lab, run.name)
        for s, ms in S.items():
            al = [h for m in ms for h in m]; n = len(al); w = collections.Counter(h['why'] for h in al); med = lambda x: st.mean(x) if x else 0
            print(f"  {'master' if s == 'base' else 'arm':6s} holds {n}, mean {med([h['s'] for h in al]):.1f} s; " + '; '.join(f"{k} {100 * v / n:.0f}% at {med([h['s'] for h in al if h['why'] == k]):.1f} s" for k, v in w.most_common(5)))
            if any(h['led'] for h in al):
                for k in ('own', "leader's", "another's"):
                    v = [h for h in al if h['led'] == k]
                    if v: print(f"         before it in {k:10s} formation {len(v):3d}, mean {med([h['s'] for h in v]):.1f} s, order resumed {sum(h['why'] == 'order resumed' for h in v)}")
        for nm, f in (('mean length, s', lambda m: st.mean(h['s'] for h in m)), ('seconds in ended holds', lambda m: sum(h['s'] for h in m)), ('share order resumed', lambda m: sum(h['why'] == 'order resumed' for h in m) / len(m)), ('share to the maximum', lambda m: sum(h['why'] == 'max hold reached' for h in m) / len(m))):
            d = [f(y) - f(x) for x, y in zip(S['base'], S['head']) if x and y]
            print(f"  {nm:24s} arm minus master {st.mean(d):+.2f} (SE {st.stdev(d) / len(d) ** .5:.2f}), lower in {sum(x < 0 for x in d)} of {len(d)}")
        # what one kind of ending does to the mean: put master's share of it back, at the arm's own lengths
        b, h = [x for m in S['base'] for x in m], [x for m in S['head'] for x in m]
        print(f"  mean {st.mean(x['s'] for x in b):.1f} -> {st.mean(x['s'] for x in h):.1f} s")
        for ks in (('order resumed',), ('anchor too far',), ('order resumed', 'anchor too far')):
            r = lambda v: [x['s'] for x in v if x['why'] in ks]; o = lambda v: [x['s'] for x in v if x['why'] not in ks]
            pb = len(r(b)) / len(b); mix = pb * (st.mean(r(h)) if r(h) else st.mean(r(b)) if r(b) else 0) + (1 - pb) * st.mean(o(h))
            print(f"  {' + '.join(ks):32s} {len(r(b))}/{len(b)} -> {len(r(h))}/{len(h)}; with master's share of it the arm's mean would be {mix:.1f} s")
if __name__ == '__main__': main()
