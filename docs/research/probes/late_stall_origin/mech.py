"""How an arm's commands act: on the leader's restart, on who leads whose formation, and on standing by formation state.

    python3 -I mech.py RUN_DIR [PREFIX]        head is the arm, base is master

Attackers from 20 s. The formation state comes from the arm's own "forms" line at every maintenance pass.
"""
import collections, math, random, statistics, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from panel_read import *
from issues import arm_lines
random.seed(11)
def rayleigh(ph):
    # Concentration of phases in [0, 1): R, mean phase, p by Zar's approximation
    n = len(ph); c = sum(math.cos(2 * math.pi * x) for x in ph) / n; s = sum(math.sin(2 * math.pi * x) for x in ph) / n
    R = math.hypot(c, s); return R, (math.atan2(s, c) / (2 * math.pi)) % 1, math.exp(math.sqrt(1 + 4 * n + 4 * (n * n - (n * R) ** 2)) - (1 + 2 * n))
med = lambda x: statistics.median(x) if x else float('nan')
def km(rows, ts):
    """Share still standing t s after the moment, product-limit; rows are (time to restart or end, restarted)."""
    out = []
    for t in ts:
        s = 1.0
        for x in sorted({r[0] for r in rows if r[1] and r[0] <= t}):
            n = sum(r[0] >= x for r in rows); d = sum(r[0] == x and r[1] for r in rows); s *= 1 - d / n
        out.append(s)
    return out
def main():
    run = Path(sys.argv[1]); prefix = sys.argv[2] if len(sys.argv) > 2 else 'legacy recovery'
    TS = (1, 2, 3, 4, 6, 8, 10)
    after = {'arm, first issue': [], 'arm, first issue, leads somebody before': [], 'arm, first issue, leads nobody before': [], 'master, virtual tick': []}
    ph = {'issued': [], 'not issued': []}; lead_split = collections.Counter(); grew = []; src = collections.Counter(); nsel = 0
    st = collections.defaultdict(collections.Counter); proxy = collections.Counter(); size = collections.Counter(); hold = collections.defaultdict(collections.Counter)
    fl = collections.Counter(); led = collections.Counter(); later = collections.Counter(); led_free = collections.defaultdict(list)
    for idx, sc, rep in missions(run):
        # master: a clock of the arm's period at a random phase, first pass that finds the leader at rest in a free pause
        m = mission(run / f'base-s{idx}.log'); T = m['ticks']; times = sorted(T); off = random.random() * 3.06
        for a, b, uid, sq, ended in m['pauses']:
            k = math.ceil((a + .3 - off) / 3.06)
            while off + k * 3.06 < b:
                t = off + k * 3.06; f = [x for x in times if x <= t]; u = T[f[-1]].get(uid) if f else None
                if u and u[9] <= 25: after['master, virtual tick'].append((b - t, ended)); break
                k += 1
        m = mission(run / f'head-s{idx}.log'); T = m['ticks']; times = sorted(T)
        issues, forms = arm_lines(run / f'head-s{idx}.log', prefix)
        F = [(t, dict(map(tuple, f))) for t, f in forms if f and f[0][0] < 24]
        ticks_t = sorted({t for t, f in forms})
        for a, b, uid, sq, ended in m['pauses']:
            mine = [i for i in issues if i[1] == uid and a - .2 <= i[0] <= b and i[2] in ('move', 'follow')]
            if mine:
                r = (b - mine[0][0], ended); after['arm, first issue'].append(r)
                n = sum(x == uid for x in mine[0][8]) - 1
                after['arm, first issue, leads somebody before' if n else 'arm, first issue, leads nobody before'].append(r)
            if ended:
                last = [t for t in ticks_t if t <= b]
                if last and b - last[-1] < 3.5: ph['issued' if mine and mine[-1][0] >= last[-1] - .3 else 'not issued'].append((b - last[-1]) / 3.06 % 1)
        for i in issues:
            if i[1] >= 24 or i[0] < 20: continue
            ff = [f for t, f in F if abs(t - i[0]) < .5 and i[1] in f and len(f) == len(i[8]) == len(i[9])]
            if not ff: continue
            ids = list(ff[0]); me = ids.index(i[1]); role = 'leader' if i[7] else 'follower'
            self_b = sum(x == y for x, y in zip(ids, i[8])); self_a = sum(x == y for x, y in zip(ids, i[9]))
            if i[7] and i[2] == 'move': grew.append((self_b, self_a, sum(x == i[1] for x in i[8]) - 1, sum(x == i[1] for x in i[9]) - 1))
            if not i[7] and i[2] in ('move', 'follow'):
                a, b = sum(x == i[1] for j, x in zip(ids, i[8]) if j != i[1]), sum(x == i[1] for j, x in zip(ids, i[9]) if j != i[1])
                if a: led[(i[2], 'issues to a follower whom others were following')] += 1; led[(i[2], 'of them: he lost all of those men in the same frame')] += b == 0
                led[(i[2], 'issues')] += 1
            if not i[7]:
                ld = ids[0] if ids[0] in T[min(times, key=lambda x: abs(x - i[0]))] else None
                k = 'own' if i[9][me] == i[1] else "squad leader's" if i[9][me] == ids[0] else "another man's"
                fl[(i[2], 'formation after the command: ' + k)] += 1
                nx = [f for t, f in F if 2 < t - i[0] < 4.2 and i[1] in f]
                if nx: later[(i[2], 'at the next pass: ' + ('own' if nx[0][i[1]] == i[1] else "squad leader's" if nx[0][i[1]] == ids[0] else "another man's"))] += 1
        # who makes a follower lead his own formation: state change between passes
        by = collections.defaultdict(list)
        for t, f in F:
            for uid in f: by[uid].append((t, f[uid], next(iter(f))))
        own = collections.defaultdict(list)
        for e in m['ev']:
            if e[1] == 'own': own[e[2]].append((e[0], e[3]))
        for uid, seq in by.items():
            for (t0, l0, g0), (t1, l1, g1) in zip(seq, seq[1:]):
                if t0 < 20 or uid == g1 or t1 - t0 > 4.5: continue
                if l0 != uid and l1 == uid:
                    sq = uid // 8
                    li = [i for i in issues if i[1] < 24 and i[1] // 8 == sq and t0 - .1 <= i[0] < t1 - .3 and i[8] != i[9]]
                    o = [x for x in own[uid] if t0 <= x[0] <= t1 + .1]
                    k = ('a routine command in his squad, his own event too' if o else 'a routine command in his squad') if li else ('his own cover or task event' if o else 'neither')
                    src[k] += 1
        # standing by formation state: each frame takes the last pass before it
        for t in times:
            if t < 20: continue
            L = leaders(T[t])
            for q in range(3):
                past = [(x, f) for x, f in F if x <= t + .3 and next(iter(f)) // 8 == q]
                if not past or t - past[-1][0] > 4: continue
                f = past[-1][1]; g = next(iter(f))
                if past: size[sum(f[u] == u for u in f if u != g)] += 1
                for uid, l in f.items():
                    u = T[t].get(uid)
                    if not u or not u[11] or uid == g: continue
                    k = 'own' if l == uid else "leader's" if l == g else "another man's"
                    for w in ('all', 'late') if t >= 90 else ('all',):
                        c = st[(w, k)]; c['n'] += 1; c['free'] += u[8] == 0 and u[7] == 1; c['still free'] += u[4] < .3 and u[8] == 0 and u[7] == 1; c['still'] += u[4] < .3; c['hold'] += u[8] == 2
                        c['moving'] += u[4] >= .8
                    proxy[(k, at_wp(u, q))] += 1
    print('==', run.name)
    print('1. Leader still standing t s after the moment, product-limit; t =', TS)
    for k, v in after.items(): print(f'   {k:42s} n={len(v):3d} ' + ' '.join(f'{x:.2f}' for x in km(v, TS)))
    for k, v in ph.items():
        R, mean, p = rayleigh(v) if v else (0, 0, 1); print(f'   restart phase after the last pass, {k:10s} n={len(v):3d} R={R:.2f} at {mean * 3.06:.1f} s p={p:.2g}')
    print('2. Leader "move" issues: men leading themselves (leader included) before -> after', round(statistics.mean(x[0] for x in grew), 2) if grew else '', '->', round(statistics.mean(x[1] for x in grew), 2) if grew else '',
          '| men in his formation', round(statistics.mean(x[2] for x in grew), 2) if grew else '', '->', round(statistics.mean(x[3] for x in grew), 2) if grew else '', '| lost all his men', sum(x[2] > 0 and x[3] == 0 for x in grew), 'of', sum(x[2] > 0 for x in grew), 'who had any; n', len(grew))
    print('   followers of a squad leading themselves, share of squad-frames', {k: round(v / sum(size.values()), 2) for k, v in sorted(size.items())})
    print('3. Follower commands:'); [print('  ', v, k) for k, v in sorted(fl.items())]; [print('  ', v, k) for k, v in sorted(later.items())]
    [print('  ', v, k) for k, v in sorted(led.items())]
    print('4. What came before a follower began to lead himself, between two passes:', dict(src.most_common()))
    print('5. Followers by whose formation they are in')
    for k, c in sorted(st.items()):
        print(f"   {k[0]:4s} {k[1]:14s} share {c['n'] / sum(x['n'] for y, x in st.items() if y[0] == k[0]):.2f} still {c['still'] / c['n']:.3f} free on MOVE {c['free'] / c['n']:.3f}, still while free {c['still free'] / max(1, c['free']):.3f} in a hold {c['hold'] / c['n']:.3f} moving {c['moving'] / c['n']:.3f} n {c['n']}")
    print('   planning to the waypoint, by state', {k: f"{proxy[(k, True)]}/{proxy[(k, True)] + proxy[(k, False)]} = {proxy[(k, True)] / (proxy[(k, True)] + proxy[(k, False)]):.2f}" for k in ('own', "leader's", "another man's") if proxy[(k, True)] + proxy[(k, False)]})
if __name__ == '__main__': main()
