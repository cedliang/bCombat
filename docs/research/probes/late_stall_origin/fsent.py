import sys, collections, math
sys.path.insert(0, '.')
from tfload import *
run = RUNS['f6a5']
for idx, sc, rep in missions(run):
    ticks, ev, sq, meta = load(run / f'base-s{idx}.log')
    times = sorted(ticks)
    for i, t in enumerate(times):
        lead = leaders(ticks[t])
        for uid, u in ticks[t].items():
            if uid >= 24 or not u[11] or u[7] != 1 or not u[16] or max(map(abs, u[16])) < 500: continue
            L = ticks[t][lead[uid // 8]]
            prev = ticks[times[i-1]].get(uid) if i else None
            nxt = ticks[times[i+1]].get(uid) if i + 1 < len(times) else None
            print(f"s{idx} t={t} uid={uid} pos={u[1:3]} spd={u[4]} task={u[8]} dest={u[16]} | prev dest={prev[16] if prev else None} cmd={prev[7] if prev else None} | next dest={nxt[16] if nxt else None} | leader {L[0]} spd={L[4]} cmd={L[7]} task={L[8]} dist={round(math.dist(L[1:3], u[1:3]),1)}")
