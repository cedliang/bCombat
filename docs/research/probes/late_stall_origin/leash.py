"""How far from his leader a follower who leads himself goes, and so what a leash would have cut.

    python3 -I leash.py RUN_DIR [PREFIX]        head is the arm, base is master

Attackers from 20 s. Progress is a follower's own metres forward (+y) between frames, counted where the later frame is a
free soldier on MOVE. The formation state comes from the arm's "forms" line at the last maintenance pass.
"""
import collections, math, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from tfload import *
from issues import arm_lines
EDGES = (15, 25, 40, 50)
def main():
    run = Path(sys.argv[1]); prefix = sys.argv[2] if len(sys.argv) > 2 else 'legacy recovery'
    D = collections.defaultdict(list); G = collections.defaultdict(collections.Counter); net = collections.defaultdict(list)
    for side in ('base', 'head'):
        for idx, sc, rep in missions(run):
            T, ev, _, _ = load(run / f'{side}-s{idx}.log'); times = sorted(T)
            forms = [(t, dict(map(tuple, f))) for t, f in arm_lines(run / f'{side}-s{idx}.log', prefix)[1] if f and f[0][0] < 24]
            for a, b in zip(times, times[1:]):
                if b < 20: continue
                L = leaders(T[b]); st = {}
                for t, f in forms:
                    if t > b + .3: break
                    if b - t < 4: st.update(f)
                for uid, u in T[b].items():
                    p = T[a].get(uid)
                    if uid >= 24 or not u[11] or not p or L[uid // 8] == uid: continue
                    ld = T[b][L[uid // 8]]; d = math.dist(u[1:3], ld[1:3]); ahead = u[2] - ld[2]
                    k = [side + ' all'] + ([side + (' own formation' if st[uid] == uid else " in another's")] if uid in st else [])
                    for w in k:
                        D[w].append((d, ahead))
                        if u[8] == 0 and u[7] == 1:
                            g = u[2] - p[2]; net[w].append(g); G[w]['m'] += g; G[w][next((e for e in EDGES if d <= e), 'over')] += g
    print('==', run.name)
    for k, v in sorted(D.items()):
        d = sorted(x[0] for x in v); n = len(d); m = G[k]['m']
        print(f"  {k:22s} frames {n:6d}  distance to the leader: median {d[n // 2]:.0f} m, 90th {d[n * 9 // 10]:.0f} m; beyond " + ', '.join(f"{e} m {sum(x > e for x in d) / n:.2f}" for e in EDGES) + f"; ahead of him {sum(x[1] > 0 for x in v) / n:.2f}, by 15 m or more {sum(x[1] >= 15 for x in v) / n:.2f}")
        print(f"  {'':22s} free metres forward {m:.0f}, made within " + ', '.join(f"{e} m {sum(G[k][x] for x in EDGES if x <= e) / m:.2f}" for e in EDGES))
if __name__ == '__main__': main()
