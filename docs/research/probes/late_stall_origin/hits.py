"""What happens to a soldier in the 10 s after an arm's command, against master's soldiers in the same state.

    python3 -I hits.py RUN_DIR [PREFIX]        head is the arm, base is master

Attackers from 20 s. "Same state" is what the logs show of the routine's own test: alive, at rest (< 0.3 m/s), free, on
MOVE, suppression 25 or less, with a readable destination, more than 25 m away for move and follow, nearer for near. It is
read on a clock of the maintenance period at a random phase. Master's log has no formation leader, so the routine's
"leads his own formation" cannot be asked there. A hit is the observer's: one enemy projectile that struck him.
"""
import collections, math, random, statistics, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from tfload import *
from issues import arm_lines
random.seed(5)
SPAN = 10
def look(T, times, hits, kills, uid, t):
    fr = [T[x][uid] for x in times if t - .1 <= x <= t + SPAN and uid in T[x] and T[x][uid][11]]
    at = [x for x in times if x <= t + .2 and uid in T[x]]
    if not at or t + SPAN > times[-1]: return None
    a = T[at[-1]][uid]
    if not a[11]: return None
    b = fr[-1] if fr else a
    return dict(hit=sum(t < h <= t + SPAN for h in hits[uid]), any=any(t < h <= t + SPAN for h in hits[uid]), dead=any(t < k <= t + SPAN for k in kills[uid]),
                fwd=b[2] - a[2], mov=sum(u[4] >= .8 for u in fr) / max(1, len(fr)), seen=sum(u[13] for u in fr) / max(1, len(fr)),
                screened=sum(u[12] >= 2 for u in fr) / max(1, len(fr)), seen0=a[13], scr0=a[12] >= 2)
def boot(rows, key, n=2000):
    ms = sorted({r['m'] for r in rows}); by = {m: [r[key] for r in rows if r['m'] == m] for m in ms}
    v = []
    for _ in range(n):
        s = [x for m in random.choices(ms, k=len(ms)) for x in by[m]]; v.append(sum(s) / len(s))
    v.sort(); return v[n // 40], v[-n // 40]
def main():
    run = Path(sys.argv[1]); prefix = sys.argv[2] if len(sys.argv) > 2 else 'legacy recovery'
    R = collections.defaultdict(list); rate = {s: collections.defaultdict(collections.Counter) for s in ('base', 'head')}
    for side in ('base', 'head'):
        for idx, sc, rep in missions(run):
            log = run / f'{side}-s{idx}.log'; T, ev, _, _ = load(log); times = sorted(T)
            hits, kills = collections.defaultdict(list), collections.defaultdict(list)
            for e in ev:
                if e[1] == 'hit': hits[e[3][0]].append(e[0])
                if e[1] == 'kill': kills[e[2]].append(e[0])
            # hits and time by what the soldier was doing in the last frame
            for a, b in zip(times, times[1:]):
                if b < 20: continue
                L = leaders(T[a])
                for uid, u in T[a].items():
                    if uid >= 24 or not u[11]: continue
                    k = 'cover move' if u[8] == 1 else 'hold' if u[8] == 2 else 'other task' if u[8] else 'free, moving' if u[4] >= .8 else 'free, still' if u[4] < .3 else 'free, slow'
                    r = 'leader' if L.get(uid // 8) == uid else 'follower'
                    for w in (k, 'all', 'all ' + r, 'moving' if u[4] >= .8 else 'not moving'):
                        c = rate[side][w]; c['s'] += b - a; c['hit'] += sum(a < h <= b for h in hits[uid]); c['seen'] += (b - a) * bool(u[13]); c['open'] += (b - a) * (u[12] < 2); c['both'] += (b - a) * (u[12] < 2 and bool(u[13]))
            off = random.random() * 3.06; t = off
            while t < times[-1] - SPAN:
                if t >= 20:
                    f = T[[x for x in times if x <= t][-1]]; L = leaders(f)
                    for uid, u in f.items():
                        if uid < 24 and u[11] and u[4] < .3 and u[8] == 0 and u[7] == 1 and 0 <= u[9] <= 25 and dest_ok(u):
                            o = look(T, times, hits, kills, uid, t)
                            if o: R[(side + ' same state', 'leader' if L.get(uid // 8) == uid else 'follower', 'over 25 m' if far_destination(u) else 'nearer')].append(dict(o, m=idx))
                t += 3.06
            if side == 'head':
                for i in arm_lines(log, prefix)[0]:
                    if i[1] < 24 and i[0] >= 20:
                        o = look(T, times, hits, kills, i[1], i[0])
                        if o: R[('issue', 'leader' if i[7] else 'follower', i[2])].append(dict(o, m=idx))
                        if o and i[2] in ('move', 'follow'): R[('issue', 'leader' if i[7] else 'follower', 'move or follow')].append(dict(o, m=idx))
    print('==', run.name, f'-- in the {SPAN} s after the moment; hits per 100 moments with the 95% interval over missions')
    for k, v in sorted(R.items()):
        if len(v) < 15: continue
        lo, hi = boot(v, 'hit'); m = lambda q: statistics.mean(r[q] for r in v)
        print(f"  {k[0]:16s} {k[1]:8s} {k[2]:14s} n {len(v):4d} hits {100 * m('hit'):5.1f} [{100 * lo:.1f}, {100 * hi:.1f}] struck {100 * m('any'):4.1f}% killed {100 * m('dead'):4.1f}%  forward {m('fwd'):5.1f} m, moving {m('mov'):.2f}, in an enemy's sight {m('seen'):.2f} (at the moment {m('seen0'):.2f}), protected {m('screened'):.2f} (at the moment {m('scr0'):.2f})")
    print('   hits per soldier-minute | share of the time in an enemy\'s sight | unprotected | both; master -> arm')
    for w in ('all', 'all leader', 'all follower', 'moving', 'not moving', 'free, moving', 'free, still', 'hold', 'cover move'):
        a, b = rate['base'][w], rate['head'][w]; g = lambda c, q: c[q] / max(1, c['s'])
        print(f"   {w:14s} {60 * g(a, 'hit'):.2f} -> {60 * g(b, 'hit'):.2f} | {g(a, 'seen'):.3f} -> {g(b, 'seen'):.3f} | {g(a, 'open'):.3f} -> {g(b, 'open'):.3f} | {g(a, 'both'):.3f} -> {g(b, 'both'):.3f} | minutes {a['s'] / 60:.0f} -> {b['s'] / 60:.0f}, hits {a['hit']} -> {b['hit']}")
if __name__ == '__main__': main()
