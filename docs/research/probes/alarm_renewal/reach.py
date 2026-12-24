"""What stands between a standing follower and a renewed order: his refusals joined to the observer's frames.

    python3 -I reach.py RUN_DIR[:base|head] [...]

Attacking followers of bench_teamfight, living, from 20 s on. A follower counts as standing free when he is below 0.3 m/s on a
MOVE command with no bCombat task, the men a renewal is meant for. His reason is the last line the maintenance pass wrote for
him in the four seconds before the frame. "not asked" means the pass did not come to the question: he had another action, was in
scope of nobody's alarm, or the pass was not due. "held" men had every condition, ordered or not.

Shares are of all living follower time in the window, taken inside each mission and then averaged. The last column is the share of
all the standing free that the reason accounts for.
"""
import collections
import re
import statistics
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / 'larger_fights_baseline'))
sys.path.insert(0, str(Path(__file__).resolve().parent))
import funnel  # noqa: E402
import recount as rc  # noqa: E402

NAME = re.compile(r'(\w) \w+ (\d+)-(\d+):(\d+)$')


def reasons(log, attack):
    """{uid: [(second, reason)]} for the attackers. Their three groups are the squads in the order of their numbers."""
    now, found = None, collections.defaultdict(list)
    for line in log.read_text(errors='replace').splitlines():
        if m := funnel.TICK.search(line):
            now = int(m[1])
        elif m := funnel.ASKED.search(line):
            n = NAME.match(m[1])
            if n and n[1] == attack:
                found[(int(n[2]), int(n[3])), int(n[4])].append((now or 0, m[2]))
    # The first group of a side can lose its men before any is asked, so the squads are counted from the side's known first group.
    first = 2 if attack == 'B' else 1
    return {(g[1] - first) * 8 + man - 1: rows for (g, man), rows in found.items()}


def mission(log, attack):
    ticks = rc.load(log)
    leads, _ = rc.real_leaders(log, ticks)
    asked = reasons(log, attack)
    out = {w: collections.Counter() for w in ('20 to 90 s', 'after 90 s')}
    for t, frame in ticks.items():
        if t < 20:
            continue
        c = out['20 to 90 s' if t < 90 else 'after 90 s']
        for uid, u in frame.items():
            if uid >= 24 or not u[11] or uid // 8 not in leads[t] or leads[t][uid // 8] == uid:
                continue
            c['all'] += 1
            if u[4] >= 0.3:
                c['moving'] += 1
            elif u[8] or u[7] != 1:
                c['standing with a task or another command'] += 1
            else:
                last = [r for at, r in asked.get(uid, []) if t - 4 <= at <= t]
                c['free'] += 1
                c['  ' + (last[-1] if last else 'not asked')] += 1
    return out


def main():
    for arg in sys.argv[1:]:
        name, _, only = arg.partition(':')
        run = Path(name)
        per = collections.defaultdict(list)
        for i, scenario, _ in rc.missions_of(run):
            for b in ([only] if only else ['base', 'head']):
                got = mission(run / f'{b}-s{i}.log', {'w': 'B', 'e': 'O'}[scenario[-1]])
                for w, c in got.items():
                    per[scenario[:-2], w, b].append(c)
        for (scenario, w, b), ms in sorted(per.items()):
            ms = [m for m in ms if m['all']]
            print(f'== {run.name} {b}, {scenario}, {w}, {len(ms)} missions')
            free = statistics.mean(m['free'] / m['all'] for m in ms)
            for k in sorted({k for m in ms for k in m} - {'all'}, key=lambda k: -sum(m[k] / m['all'] for m in ms)):
                v = statistics.mean(m[k] / m['all'] for m in ms)
                print(f'  {k:44s} {v:.3f}' + (f'  {v / free:5.0%}' if k.startswith('  ') else ''))


if __name__ == '__main__':
    main()
