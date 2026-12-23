"""What a squad does when its waypoint is moved at 55 s: bench_teamfight/route_edit_24v24_w and _e.

    python3 -I edit_read.py RUN_DIR [RUN_DIR ...]

Attackers. The old goals lie north (y 184), the new ones 150 to 260 m east. Frames count from 4 s after the edit, as the
observer's own editPlan does. A soldier plans to a goal when his expected destination is within 25 m of it.
"""
import collections, math, statistics, sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
from tfload import *
from issues import arm_lines
from panel_read import perf
# The live waypoint itself is moved (setWaypointPosition), not replaced: BTF_setSquadGoal in teamfight_layouts.sqf
OLD = {0: (-64, 184), 1: (48, 184), 2: (-6, 184)}; NEW = {0: (195, 118), 1: (215, 156), 2: (198, 138)}; AT = 55
near = lambda u, g: dest_ok(u) and math.dist(u[16], g) <= 25
def mission(log):
    T, ev, _, _ = load(log); times = sorted(T); c = collections.Counter(); m = {'c': c}
    at = [t for t in times if t <= AT][-1]; P0 = {uid: u for uid, u in T[at].items() if uid < 24 and u[11]}
    for t in times:
        if t < AT + 4: continue
        L = leaders(T[t])
        for uid, u in T[t].items():
            if uid >= 24 or not u[11]: continue
            q = uid // 8; r = 'L' if L[q] == uid else 'F'; w = 'early' if t < AT + 34 else 'late'
            for k in ('', w):
                c[r + k + 'n'] += 1; c[r + k + 'old'] += near(u, OLD[q]); c[r + k + 'new'] += near(u, NEW[q])
                c[r + k + 'pers'] += u[7] == 1 and dest_ok(u) and math.dist(u[1:3], u[16]) > 25
    # men still on the old goal, how long, and whether the routine sent them there again
    olds = {}
    for t in times:
        if t < AT + 4: continue
        for uid, u in T[t].items():
            if uid < 24 and u[11] and near(u, OLD[uid // 8]): olds.setdefault(uid, []).append(t - AT)
    m['olds'] = olds; m['living'] = len(P0); again = collections.Counter()
    for pre in ('legacy recovery', 'leader resume'):
        for i in arm_lines(log, pre)[0]:
            if i[1] < 24 and i[0] >= AT + 4 and i[2] in ('move', 'follow') and i[4] < 1000:
                u = T[min(times, key=lambda x: abs(x - i[0]))].get(i[1])
                if not u: continue
                q = i[1] // 8; a, b = abs(math.dist(u[1:3], OLD[q]) - i[4]), abs(math.dist(u[1:3], NEW[q]) - i[4])
                again[(i[2], 'old goal' if near(u, OLD[q]) or (a < 6 and b > 12) else 'new goal' if near(u, NEW[q]) or (b < 6 and a > 12) else 'other')] += 1
    m['again'] = again
    end = T[times[-1]]; g = {30: [], 60: [], 90: []}; led = {30: [], 60: [], 90: []}; turned = []
    for s in g:
        now = T[min(times, key=lambda x: abs(x - AT - s))]; L = leaders(now)
        for uid, u in now.items():
            if uid in P0 and u[11]: (led if L[uid // 8] == uid else g)[s].append(u[1] - P0[uid][1])
    m['east'], m['east_l'] = g, led
    m['turn'] = [(uid, end[uid][1] - P0[uid][1] >= 20) for uid in P0 if end[uid][11]]
    m['alive'] = sum(u[11] for uid, u in end.items() if uid < 24); m['dfn'] = sum(u[11] for uid, u in end.items() if uid >= 24)
    return m
for r in sys.argv[1:]:
    run = Path(r); print('==', run.name, {k: f"fps {min(x[0] for x in v):.1f}-{max(x[0] for x in v):.1f} ratiomin {min(x[2] for x in v):.2f}" for k, v in sorted(perf(run).items())})
    D = {s: [mission(run / f'{s}-s{i}.log') for i, sc, rep in missions(run)] for s in ('base', 'head')}
    for s, ms in D.items():
        c = sum((m['c'] for m in ms), collections.Counter()); sh = lambda a, b: f"{c[a] / max(1, c[b]):.2f}"
        mean = lambda k, q: statistics.mean([x for m in ms for x in m[k][q]] or [float('nan')])
        print(f"  {s}: leader plans to the new goal {sh('Lnew', 'Ln')} (first 30 s {sh('Learlynew', 'Learlyn')}, later {sh('Llatenew', 'Llaten')}), to the old one {sh('Lold', 'Ln')} ({sh('Learlyold', 'Learlyn')}, {sh('Llateold', 'Llaten')})")
        print(f"        followers: new {sh('Fnew', 'Fn')} ({sh('Fearlynew', 'Fearlyn')}, {sh('Flatenew', 'Flaten')}), old {sh('Fold', 'Fn')} ({sh('Fearlyold', 'Fearlyn')}, {sh('Flateold', 'Flaten')}), any point over 25 m {sh('Fpers', 'Fn')}")
        print(f"        metres east since the edit after 30, 60, 90 s: leaders " + ' '.join(f"{mean('east_l', q):.0f}" for q in (30, 60, 90)) + ', followers ' + ' '.join(f"{mean('east', q):.0f}" for q in (30, 60, 90)) +
              f"; living men 20 m or more east at the end {sum(x[1] for m in ms for x in m['turn'])}/{sum(len(m['turn']) for m in ms)}; alive {statistics.mean(m['alive'] for m in ms):.1f} / {statistics.mean(m['dfn'] for m in ms):.1f}")
        k = [(min(v), max(v), len(v)) for m in ms for v in m['olds'].values()]; ag = sum((m['again'] for m in ms), collections.Counter())
        print(f"        men who planned to the old goal 4 s or more after the edit: {len(k)}/{sum(m['living'] for m in ms)}" + (f"; last seen on it a median {statistics.median(x[1] for x in k):.0f} s after the edit, longest {max(x[1] for x in k):.0f} s; still 30 s after {sum(x[1] >= 30 for x in k)}" if k else '') + (f"; commands after the edit by planned point {dict(ag)}" if ag else ''))
        print('        per mission, leader on the new goal: ' + ' '.join(f"{m['c']['Lnew'] / max(1, m['c']['Ln']):.2f}" for m in ms) + ' | followers on the old one: ' + ' '.join(f"{m['c']['Fold'] / max(1, m['c']['Fn']):.2f}" for m in ms))
