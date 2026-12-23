import sys, collections, math, statistics, pickle
sys.path.insert(0, '.')
from tfload import *
recs = pickle.load(open('eps_0.pkl', 'rb'))
lsec, nmis = pickle.load(open('lsec.pkl', 'rb'))
by = collections.defaultdict(list)
for r in recs:
    by[r['build']].append(r)
print('hazard by frames-in-stand k (stand has lasted k frames; ends at frame k+1). counts ended/at-risk')
for b in ('v125', 'ctl5f6d', 'master', 'handback'):
    rs = by[b]
    row = []
    for k in range(1, 16):
        at = [r for r in rs if r['n_frames'] >= k]
        ended = [r for r in at if r['n_frames'] == k and not r['censored']]
        row.append(f"{len(ended)/len(at):.2f}({len(at)})" if at else 'na')
    print(f"{b:9s} " + ' '.join(row))
print()
for b in ('v125', 'ctl5f6d', 'master', 'handback'):
    rs = by[b]
    lm = lsec[b] / 60
    tail = sum(max(0, r['dur'] - 7.5) for r in rs)
    tail5 = sum(max(0, r['dur'] - 5) for r in rs)
    print(f"{b:9s} stand-s beyond 5 s per leader-min {tail5/lm:5.2f}  beyond 7.5 s {tail/lm:5.2f}  total {sum(r['dur'] for r in rs)/lm:5.2f}")
