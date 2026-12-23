import sys, collections
sys.path.insert(0, '.')
from tfload import *
run = RUNS['f6a5']
for side in ('base', 'head'):
    reasons = collections.Counter()
    for idx, sc, rep in missions(run):
        ticks, ev, sq, meta = load(run / f'{side}-s{idx}.log')
        for e in ev:
            if e[1] == 'own' and e[3][1] in ('released',):
                reasons[(e[3][0], e[3][2], e[3][3].split(' ')[0] if e[3][3][:1].isdigit() else e[3][3])] += 1
    print(side, reasons.most_common(30))
