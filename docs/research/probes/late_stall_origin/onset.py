import sys, collections, math, pickle, statistics
sys.path.insert(0, '.')
from tfload import *
recs = pickle.load(open('eps_0.pkl', 'rb'))
CMD = {0: 'none', 1: 'MOVE', 2: 'STOP', 3: 'ATTACK', 4: 'FIRE', 5: 'HIDE', 6: 'HEAL', 7: 'other', -1: 'na'}
for minlen in (0, 10):
    print('== stands >=', minlen)
    for b in ('v125', 'ctl5f6d', 'master'):
        rs = [r for r in recs if r['build'] == b and r['dur'] >= minlen]
        c = collections.Counter()
        for r in rs:
            p, s = r['prev_state'], r['start_state']
            if not p or p[0] != s[0]:
                c['prev: other soldier/none'] += 1; continue
            if p[8] != 0:
                c['prev: task %d' % p[8]] += 1
            elif p[4] >= 0.3:
                c['prev: walking, no task'] += 1
            elif not p[16] or max(map(abs, p[16])) >= 500 or math.dist(p[1:3], p[16]) <= 25:
                c['prev: still, dest near/invalid'] += 1
            else:
                c['prev: other'] += 1
            if p[7] != s[7]: c['cmd changed %s>%s' % (CMD[p[7]], CMD[s[7]])] += 1
            if p[16] and s[16] and max(map(abs, p[16])) < 500 and math.dist(p[16], s[16]) > 5: c['dest changed >5 m'] += 1
        n = len(rs)
        print(f"  {b:8s} n={n:4d} " + '  '.join(f"{k}: {v/n:.2f}" for k, v in sorted(c.items(), key=lambda kv: -kv[1])))
    print()
for b in ('v125', 'ctl5f6d', 'master'):
    rs = [r for r in recs if r['build'] == b and r['dur'] >= 10]
    st = collections.Counter()
    for r in rs:
        s = r['start_state']
        st['stance %d' % s[5]] += 1
        st['obs state %d' % s[6]] += 1
        st['pers sight' if s[14] else 'no sight'] += 1
        st['def alive<=6' if r['def_alive_start'] <= 6 else 'def alive>6'] += 1
    print(b, 'long stands', len(rs), dict(sorted(st.items())))
