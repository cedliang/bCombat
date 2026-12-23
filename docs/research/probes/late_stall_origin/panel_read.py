"""One teamfight A/B run, base against head: frame rate first, then the thresholds fixed before the run.

    python3 -I panel_read.py RUN_DIR [RUN_DIR ...]

Stands are the predecessor's free stands (episodes.py). "All" are leader stands of 10 s or more, "lagging" those that
begin with the squad 16 m or more behind. The share is over stands from a walk with that lag. Pauses are the observer's
own events for the real leader, task-free on MOVE in every frame. Ahead is fights.py's measure on claude/alarm_strides.
"""
import collections, math, re, statistics, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from tfload import *
from episodes import extract, classify
from wpdest import at_wp

def walking(r):
    p, s = r['prev_state'], r['start_state']
    return bool(p) and p[0] == s[0] and p[8] == 0 and p[4] >= 0.3
def lag(r):
    return r['start_fol']['med_lag'] if r['start_fol'] else None

def mission(log):
    recs, ticks, ev, sqbeh = extract(log, 0.0)
    for r in recs: r['cls'] = classify(r)
    times = sorted(ticks); m = {'recs': recs, 'ticks': ticks, 'ev': ev}
    late = [t for t in times if t >= 20]
    m['lmin'] = sum((b - a) * len(leaders(ticks[b])) for a, b in zip(late, late[1:])) / 60
    walk = [r for r in recs if walking(r) and lag(r) is not None and lag(r) >= 16]
    m['walk'], m['walk10'] = len(walk), sum(r['dur'] >= 10 for r in walk)
    m['all_s'] = sum(r['dur'] for r in recs if r['dur'] >= 10); m['all_n'] = sum(r['dur'] >= 10 for r in recs)
    m['lag_s'] = sum(r['dur'] for r in recs if r['dur'] >= 10 and lag(r) is not None and lag(r) >= 16)
    m['stands'] = len(recs)
    # real leader's own pauses
    st, free = {}, []
    for e in [e for e in ev if e[1] == 'lpause' and e[3][0] <= 2] + [[times[-1], 'lpause', None, [q, 0]] for q in range(3)]:
        sq, on = e[3]
        if on == 1: st[sq] = (e[0], e[2])
        elif sq in st:
            t0, uid = st.pop(sq)
            if t0 < 20: continue
            fr = [ticks[x][uid] for x in times if t0 - 1.5 <= x <= e[0] - .5 and uid in ticks[x]]
            if fr and all(u[8] == 0 and u[7] == 1 for u in fr): free.append((t0 - 2, e[0], uid, sq, e[2] is not None))
    m['pauses'] = free
    m['p_s'] = sum(b - a for a, b, *_ in free if b - a >= 10); m['p_n'] = sum(b - a >= 10 for a, b, *_ in free)
    c = collections.Counter(); dt = statistics.median(b - a for a, b in zip(times, times[1:]))
    for t in times:
        L = leaders(ticks[t])
        sq = collections.defaultdict(list)
        for uid, u in ticks[t].items():
            if uid < 24 and u[11]: sq[uid // 8].append(u)
        for q, us in sq.items():
            us.sort(key=lambda u: u[0]); lead, mates = us[0], us[1:]
            if mates:
                ah = lead[2] - statistics.mean(u[2] for u in mates)
                slow = lead[2] - min(u[2] for u in mates); m.setdefault('slow', []).append(slow); m.setdefault('ahead', []).append(ah)
                c['a25'] += dt * (ah >= 25); c['a50'] += dt * (ah >= 50); c['a100'] += dt * (ah >= 100)
            if t < 20: continue
            c['Ln'] += 1; c['Lstill'] += lead[4] < .3 and lead[8] == 0
            for u in mates:
                c['Fn'] += 1; c['Fwp'] += at_wp(u, q); c['Fstill'] += u[4] < .3 and u[8] == 0; c['Fhold'] += u[4] < .3 and u[8] == 2
    m['c'] = c
    end = ticks[times[-1]]
    m['atk'] = sum(1 for uid, u in end.items() if uid < 24 and u[11]); m['dfn'] = sum(1 for uid, u in end.items() if uid >= 24 and u[11])
    ys = [u[2] for uid, u in end.items() if uid < 24 and u[11]]; y0 = [u[2] for uid, u in ticks[times[0]].items() if uid < 24]
    m['gain'] = statistics.mean(ys) - statistics.mean(y0) if ys else float('nan')
    return m

def side(run, s):
    return [mission(run / f'{s}-s{idx}.log') for idx, sc, rep in missions(run)]

def perf(run):
    rows = collections.defaultdict(list)
    for log in sorted(run.glob('*-s*.log')):
        for line in log.read_text(errors='replace').splitlines():
            if ' PERF ' in line and 'fps=' in line:
                g = dict(re.findall(r'(\w+)=([\d.]+)', line)); rows[log.name.split('-')[0]].append((float(g.get('fps', 0)), float(g.get('fpsmin', 0)), float(g.get('ratiomin', 0))))
    return rows

def show(run, sides=('base', 'head')):
    run = Path(run); print('==', run.name)
    for k, v in sorted(perf(run).items()):
        print(f"  PERF {k}: fps {min(x[0] for x in v):.1f}-{max(x[0] for x in v):.1f}, lowest fpsmin {min(x[1] for x in v):.1f}, lowest ratiomin {min(x[2] for x in v):.2f}, lines {len(v)}")
    D = {s: side(run, s) for s in sides}; n = len(D[sides[0]])
    f = lambda k, s: sum(m[k] for m in D[s])
    row = lambda name, fn: print(f"  {name:62s} " + '  '.join(f'{fn(s):>22s}' for s in sides))
    row('', lambda s: s)
    row('stands per leader-minute', lambda s: f"{f('stands', s) / f('lmin', s):.2f} ({f('stands', s)})")
    row('share of lagging stands from a walk lasting 10 s', lambda s: f"{f('walk10', s)}/{f('walk', s)} = {f('walk10', s) / max(1, f('walk', s)):.2f}")
    row('all leader stands of 10 s+: count, seconds per ten missions', lambda s: f"{10 * f('all_n', s) / n:.0f}, {10 * f('all_s', s) / n:.0f} s")
    row('lagging ones: seconds per ten missions', lambda s: f"{10 * f('lag_s', s) / n:.0f} s")
    row('real leader free pauses of 10 s+ per ten missions', lambda s: f"{10 * f('p_n', s) / n:.0f}, {10 * f('p_s', s) / n:.0f} s")
    C = {s: sum((m['c'] for m in D[s]), collections.Counter()) for s in sides}
    for nm, a, b in (('followers planning to the waypoint', 'Fwp', 'Fn'), ('followers still, no task', 'Fstill', 'Fn'), ('followers still in a hold', 'Fhold', 'Fn'), ('leaders still, no task', 'Lstill', 'Ln')):
        row(nm, lambda s: f"{C[s][a] / C[s][b]:.3f}")
    for k in ('a25', 'a50', 'a100'): row(f'leader seconds {k[1:]} m+ ahead per mission', lambda s: f"{C[s][k] / n:.1f}")
    for k, nm in (('ahead', "leader ahead of the followers' centre, m: median, 90th percentile"), ('slow', 'slowest living follower behind the leader, m: same')):
        row(nm, lambda s: (lambda v: f"{v[len(v) // 2]:.1f}, {v[len(v) * 9 // 10]:.1f}")(sorted(x for m in D[s] for x in m[k])))
    row('attackers / defenders alive at the end, mean', lambda s: f"{f('atk', s) / n:.1f} / {f('dfn', s) / n:.1f}")
    row('mean gain of living attackers, m', lambda s: f"{statistics.mean(m['gain'] for m in D[s] if m['gain'] == m['gain']):.0f}")
    if len(sides) == 2:
        for k, nm in (('all_s', 'all stands s'), ('lag_s', 'lagging stands s'), ('p_s', 'real leader pauses s')):
            p = [(a[k], b[k]) for a, b in zip(D['base'], D['head'])]
            print(f"  pairs, {nm} base/head: " + ' '.join(f'{a:.0f}/{b:.0f}' for a, b in p) + f"  head lower {sum(b < a for a, b in p)}, equal {sum(a == b for a, b in p)}, higher {sum(b > a for a, b in p)}")
    return D
if __name__ == '__main__':
    for r in sys.argv[1:]: show(r)
