import sys, collections, math, statistics
sys.path.insert(0, '.')
from tfload import *
MARK = {'threat lost', 'order resumed'}
def marks(ev):
    return sorted(set(e[0] for e in ev if e[1] == 'own' and e[3][1] == 'released' and e[3][3] in MARK))
def cluster(ts, gap=0.3):
    cl = []
    for t in ts:
        if cl and t - cl[-1][-1] < gap: cl[-1].append(t)
        else: cl.append([t])
    return [c[0] for c in cl]
if __name__ == '__main__':
    for rk, side in (('f6a5', 'base'), ('f6a5', 'head')):
        run = RUNS[rk]
        diffs = []
        for idx, sc, rep in missions(run):
            ticks, ev, sq, meta = load(run / f'{side}-s{idx}.log')
            st = cluster(marks(ev))
            diffs += [b - a for a, b in zip(st, st[1:]) if b - a < 13]
            if idx <= 2: print(side, idx, [round(x, 2) for x in st])
        print(side, 'n diffs', len(diffs))
        best = []
        for P in [2.95 + 0.01 * i for i in range(40)]:
            # Rayleigh-style concentration of diffs mod P
            cs = sum(math.cos(2 * math.pi * d / P) for d in diffs); sn = sum(math.sin(2 * math.pi * d / P) for d in diffs)
            R = math.hypot(cs, sn) / len(diffs)
            best.append((R, P))
        best.sort(reverse=True)
        print(side, 'best periods (R, P)', [(round(r, 3), round(p, 2)) for r, p in best[:5]])
