"""Follower cover holds in a 24v24 run, and what a follower's order is during the quiet part. No trace needed.

    python3 -I holds.py RUN_DIR [RUN_DIR ...]     (both arms pool)
"""
import collections, statistics as st, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from panel_states import D, goal, load
for r in sys.argv[1:]:
    H, C, ends, n = [], collections.Counter(), collections.Counter(), 0
    for p in sorted(Path(r).glob('*-s*.log')):
        m = load(p); n += 1; danger = collections.defaultdict(list); cur = {}; first = {}
        for e in m['evt']:
            if e[1] == 'sup': danger[e[2]].append(e[0]); C['near'] += e[2] < 24 and e[2] % 8 > 0
            elif e[1] == 'hit': danger[e[3][0]].append(e[0])
            elif e[1] == 'own' and e[2] < 24 and e[2] % 8 and e[3][:2] == ['cover', 'released']: ends[e[3][3]] += 1
        for t, sq, tup in m['tick']:
            alive = [u for u in tup if u[11]]
            if sq > 2 or not alive: continue
            L = min(alive, key=lambda u: u[0]); left = D((L[1], L[2]), goal(m, sq, t))
            for u in alive:
                if u is L: continue
                i = u[0]; C['all'] += 1; C['attack order'] += u[7] == 3
                if u[8] != 2:
                    if i in cur: H.append(cur.pop(i))
                    first.pop(i, None); continue
                quiet = min((t - x for x in danger[i] if x <= t), default=99); h = cur.setdefault(i, [t, t, 0]); h[1] = t; h[2] = max(h[2], quiet); C['hold'] += 1
                if quiet < 6: continue
                C['quiet'] += 1; first.setdefault(i, left)
                C['quiet: ' + ('attack order' if u[7] == 3 else 'other order' if u[7] != 2 else 'at the goal' if left <= 10 or D((u[1], u[2]), goal(m, sq, t)) <= 15
                               else 'leader came on 5 m' if first[i] - left >= 5 else 'counted')] += 1
        H += cur.values()
    a = C['all']; L = [h[1] - h[0] for h in H]
    print(f"== {Path(r).name}: {n} missions; {len(H) / n:.1f} holds a mission, mean {st.mean(L):.1f} s, median {st.median(L):.1f} s, {sum(h[2] >= 10 for h in H) / len(H):.2f} of them reach 10 s without a near miss; "
          f"{C['near'] / n / 21:.1f} near misses a follower; on an engine ATTACK order {C['attack order'] / a:.2f} of the time")
    print(f"   shares of follower time: hold {C['hold'] / a:.3f}, quiet {C['quiet'] / a:.3f}; " + ', '.join(f"{k} {v / a:.3f}" for k, v in C.items() if k.startswith('quiet: ')))
    print('   released:', dict(ends.most_common(7)))
