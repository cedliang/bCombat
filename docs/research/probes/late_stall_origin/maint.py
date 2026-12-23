import sys, collections, math, statistics
sys.path.insert(0, '.')
from tfload import *
MARK = {'threat lost', 'order resumed', 'max hold reached', 'anchor too far', 'leader moved off', 'covered', 'squad moving'}
def markers(events):
    ts = sorted(set(e[0] for e in events if e[1] == 'own' and e[3][1] == 'released' and e[3][3] in MARK))
    return ts
if __name__ == '__main__':
    run = RUNS['f6a5']
    for side in ('base', 'head'):
        diffs = []
        for idx, sc, rep in missions(run):
            ticks, ev, sq, meta = load(run / f'{side}-s{idx}.log')
            ts = markers(ev)
            # cluster within 0.2 s
            cl = []
            for t in ts:
                if cl and t - cl[-1][-1] < 0.25: cl[-1].append(t)
                else: cl.append([t])
            starts = [c[0] for c in cl]
            d = [b - a for a, b in zip(starts, starts[1:])]
            diffs += d
            if idx == 1:
                print(side, 'mission 1 marker clusters', [round(x, 2) for x in starts][:40])
        # residual of diffs modulo candidate periods
        for P in (3.0, 3.03, 3.05, 3.1, 3.15, 3.2, 3.3):
            res = [((x + P / 2) % P) - P / 2 for x in diffs if x < 12]
            print(side, P, 'n', len(res), 'mean |res|', round(statistics.mean(abs(r) for r in res), 3))
