import sys, collections, math, pickle
sys.path.insert(0, '.')
from tfload import *
from wpdest import at_wp
recs = pickle.load(open('eps_0.pkl', 'rb'))
cache = {}
def get(run, side, idx):
    k = (run, side, idx)
    if k not in cache:
        cache.clear()
        cache[k] = load(RUNS[run] / f'{side}-s{idx}.log')
    return cache[k]
recs.sort(key=lambda r: (r['run'], r['side'], r['mission']))
res = collections.defaultdict(collections.Counter)
for r in recs:
    if r['cls'] != 'moved' or r['n_frames'] < 2: continue
    ticks, ev, sqb, meta = get(r['run'], r['side'], r['mission'])
    times = sorted(ticks)
    te = r['end_t']
    k = times.index(te)
    win = times[max(0, k - 2): k + 3]  # two frames before to two after
    sq = r['sq']
    lead = r['uid']
    fols = sorted(uid for uid, u in ticks[te].items() if uid < 24 and uid // 8 == sq and u[11] and uid != lead)
    if not fols: continue
    m1 = fols[0]
    def trans(uid):
        for a, b in zip(win, win[1:]):
            p, u = ticks[a].get(uid), ticks[b].get(uid)
            if p and u and at_wp(u, sq) and not at_wp(p, sq):
                return True
        return False
    c = res[r['build']]
    c['n'] += 1
    c['m1_trans'] += trans(m1)
    c['any_trans'] += any(trans(f) for f in fols)
    c['m1_at_wp_after'] += at_wp(ticks[win[-1]].get(m1, [0]*17) if ticks[win[-1]].get(m1) else [0]*17, sq)
    long_ = r['dur'] >= 5
    c['long'] += long_
    c['long_m1_trans'] += long_ and trans(m1)
    c['long_any'] += long_ and any(trans(f) for f in fols)
for b, c in res.items():
    print(b, dict(c), 'm1 transition share', round(c['m1_trans'] / c['n'], 3), 'any', round(c['any_trans'] / c['n'], 3),
          '| stands>=5s: m1', round(c['long_m1_trans'] / max(1, c['long']), 3), 'any', round(c['long_any'] / max(1, c['long']), 3))
