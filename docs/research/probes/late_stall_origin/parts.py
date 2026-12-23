"""What a leader was doing in his long stands: seconds of leader stands of 10 s+ split by the first sign that applies.

    python3 -I parts.py RUN_DIR [RUN_DIR ...]

Order: a shot of his in the last 3 s, an enemy he sees himself, a round close by in the last 6 s, 25 m or more ahead of his
followers' centre, none of these. Free stands of the leader as in panel_read.py. Seconds per mission.
"""
import collections, statistics, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from panel_read import *
K = ('shooting', 'sees an enemy', 'under fire', 'far ahead', 'none')
for r in sys.argv[1:]:
    run = Path(r); print('==', run.name)
    for s in ('base', 'head'):
        c = collections.Counter(); ms = side(run, s); per = []
        for m in ms:
            T = m['ticks']; shots = collections.defaultdict(list); sup = collections.defaultdict(list); one = collections.Counter()
            for e in m['ev']:
                if e[1] == 'shot': shots[e[2]].append(e[0])
                elif e[1] == 'sup': sup[e[2]].append(e[0])
            for rec in m['recs']:
                if rec['dur'] < 10: continue
                fr = rec['frames'] + [rec['end_t'] if rec['end_t'] is not None else rec['frames'][-1]]
                for a, b in zip(fr, fr[1:]):
                    u = T[a][rec['uid']]; mates = [v for i, v in T[a].items() if i < 24 and i // 8 == rec['sq'] and i != rec['uid'] and v[11]]
                    k = ('shooting' if any(a - 3 <= x <= b for x in shots[rec['uid']]) else 'sees an enemy' if u[14] else 'under fire' if any(a - 6 <= x <= b for x in sup[rec['uid']])
                         else 'far ahead' if mates and u[2] - statistics.mean(v[2] for v in mates) >= 25 else 'none')
                    one[k] += b - a
            c.update(one); per.append(one['none'])
        print(f"  {s}: total {sum(c.values()) / len(ms):.1f} s a mission: " + ', '.join(f'{k} {c[k] / len(ms):.1f}' for k in K) + ' | none by mission ' + ' '.join(f'{x:.0f}' for x in per))
