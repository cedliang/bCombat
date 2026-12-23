"""What a standing attacker is doing: shooting, watching an enemy, under fire, or nothing the log can show.

    python3 -I docs/research/probes/alarm_strides/standing.py --recount DIR RUN_DIR [RUN_DIR ...]

DIR holds recount.py of `claude/teamfight_harness`, which finds the real squad leaders. Reads the worker logs of a
`tools/run_tests.py ab` run of bench_teamfight and writes nothing. Each run is reported alone: never pool frame caps.

Still: below 0.3 m/s. Every still second goes to the first of these that holds at the end of its frame:
  fired  he fired any weapon in the last 3 s. The observer logs a rifle shot at most every 1.2 s, so a pause in his
         fire can be counted from up to 1.2 s before his real last shot
  sees   the observer's "own sight": Arma lets him see one of up to three nearest enemies, or his target, within
         300 m, he saw it himself in the last 3 s, and he believes it within 5 m of where it is
  round  a round came close to him in the last 6 s (Arma's Suppressed event, logged at most every 2 s)
  lead   leaders only: he is over 25 m ahead of his living followers' centre, along the attack
  idle   none of these. He may still be reloading, turning, waiting for his squad or watching an empty street
A leader stall is who_stands.py's: the real leader still, no bCombat task, destination over 25 m away, 10 s or more,
after 20 s of fight. With --sustained the standing tables count only a man who has been still in every frame for 4 s or
more, who_stands.py's "sustained".
"""
import argparse
import collections
import statistics
import sys
from pathlib import Path

ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
ap.add_argument('--recount', required=True, type=Path)
ap.add_argument('--sustained', action='store_true')
ap.add_argument('runs', nargs='+', type=Path)
args = ap.parse_args()
sys.path.insert(0, str(args.recount))
import recount as rc  # noqa: E402

WHY = ('fired', 'sees', 'round', 'lead', 'idle')
STATES = ('free MOVE', 'hold', 'fire pause', 'other')


def state_of(u):
    return 'hold' if u[8] == 2 else 'fire pause' if u[8] == 3 else 'free MOVE' if u[8] == 0 and u[7] == 1 else 'other'


def mission(log):
    ticks = rc.load(log)
    times = sorted(ticks)
    lead, _ = rc.real_leaders(log, ticks)
    shots, rounds = collections.defaultdict(list), collections.defaultdict(list)
    for e in rc.records(log, 'EVT'):
        if e[1] == 'shot':
            shots[e[2]].append(e[0])
        elif e[1] == 'sup':
            rounds[e[2]].append(e[0])

    def why(uid, u, t, leader):
        if any(t - 3 <= s <= t for s in shots[uid]):
            return 'fired'
        if u[14]:
            return 'sees'
        if any(t - 6 <= s <= t for s in rounds[uid]):
            return 'round'
        if leader:
            mates = [m[2] for k, m in ticks[t].items() if k // 8 == uid // 8 and k != uid and k < 24 and m[11]]
            if mates and u[2] - statistics.mean(mates) > 25:
                return 'lead'
        return 'idle'

    c, stall, run, start = collections.Counter(), collections.Counter(), {}, {}

    def close(squad, end):
        rows = run.pop(squad)[1]
        if end - rows[0][0] >= 10:
            stall['n'] += 1
            for (t, w), t2 in zip(rows, [r[0] for r in rows[1:]] + [end]):
                stall[w] += t2 - t

    for a, b in zip(times, times[1:]):
        frame = ticks[b]
        for uid, u in frame.items():
            if u[11] and u[4] < 0.3:
                start.setdefault(uid, b)
            else:
                start.pop(uid, None)
        if b < 20:
            continue
        for squad in range(3):
            who = lead[b].get(squad)
            if who is None:
                continue
            u = frame[who]
            if squad in run and run[squad][0] != who:
                close(squad, b)
            if u[4] < 0.3 and u[8] == 0 and rc.far_destination(u):
                run.setdefault(squad, (who, []))[1].append((b, why(who, u, b, True)))
            elif squad in run:
                close(squad, b)
        if a < 20:
            continue
        for uid, u in frame.items():
            if uid >= 24 or not u[11] or lead[b].get(uid // 8) is None:
                continue
            role = 'leader' if lead[b][uid // 8] == uid else 'follower'
            for win in ('20', '90') if a >= 90 else ('20',):
                c[win, 'n'] += b - a
                c[win, 'n', role] += b - a
                c[win, 'firing'] += (b - a) * (why(uid, u, b, False) == 'fired')
                if u[4] < 0.3 and (not args.sustained or b - start[uid] >= 4):
                    c[win, role, state_of(u), why(uid, u, b, role == 'leader')] += b - a
    for squad in list(run):
        close(squad, times[-1])
    return c, stall


def share(c, win, role=None, state=None, w=None, own=False):
    n = c[win, 'n', role] if own else c[win, 'n']
    return sum(v for k, v in c.items() if len(k) == 4 and k[0] == win and role in (None, k[1])
               and state in (None, k[2]) and w in (None, k[3])) / n if n else 0.0


def signs(ds):
    return f"{sum(d < -1e-9 for d in ds)}/{sum(abs(d) <= 1e-9 for d in ds)}/{sum(d > 1e-9 for d in ds)}"


for run_dir in args.runs:
    pairs = [{b: mission(run_dir / f'{b}-s{i}.log') for b in ('base', 'head')} for i, _, _ in rc.missions_of(run_dir)]
    tot = {b: (sum((p[b][0] for p in pairs), collections.Counter()), sum((p[b][1] for p in pairs), collections.Counter()))
           for b in ('base', 'head')}
    print(f'\n## {run_dir.name}, {len(pairs)} mission pairs\n')
    print('Leader stalls of 10 s or more: seconds in all missions, and pairs lower/same/higher on head.\n')
    print('| | Stalls | All | ' + ' | '.join(WHY) + ' |\n| --- | ' + '---: | ' * (len(WHY) + 2))
    for b in ('base', 'head'):
        s = tot[b][1]
        print(f"| {b} | {s['n']} | {sum(s[w] for w in WHY):.0f} | " + ' | '.join(f'{s[w]:.0f}' for w in WHY) + ' |')
    d = lambda f: signs([f(p['head'][1]) - f(p['base'][1]) for p in pairs])
    print(f"| pairs | {d(lambda s: s['n'])} | {d(lambda s: sum(s[w] for w in WHY))} | " + ' | '.join(d(lambda s, w=w: s[w]) for w in WHY) + ' |')
    print('| s per pair, base/head: idle | | | | | | | ' + ' '.join(f"{p['base'][1]['idle']:.0f}/{p['head'][1]['idle']:.0f}" for p in pairs) + ' |')
    for win in ('20', '90'):
        cb, ch = tot['base'][0], tot['head'][0]
        gap = share(ch, win) - share(cb, win)
        fire = {b: tot[b][0][win, 'firing'] / tot[b][0][win, 'n'] for b in ('base', 'head')}
        print(f"\nFired in the last 3 s, standing or not, after {win} s, share of all living attacker time: {fire['base']:.3f} → {fire['head']:.3f}, pairs "
              + signs([p['head'][0][win, 'firing'] / p['head'][0][win, 'n'] - p['base'][0][win, 'firing'] / p['base'][0][win, 'n'] for p in pairs]))
        print(f'\n{"Sustained standing" if args.sustained else "Standing"} after {win} s, share of all living attacker time: base {share(cb, win):.3f}, head {share(ch, win):.3f}, gap {gap:+.3f}. '
              'Cells: base → head (gap, pairs lower/same/higher on head).\n')
        print('| Role | State | All | ' + ' | '.join(w for w in WHY if w != 'lead') + ' | lead |\n| --- | --- | ' + '---: | ' * (len(WHY) + 1))
        order = [w for w in WHY if w != 'lead'] + ['lead']

        def cell(role, state, w):
            x, y = share(cb, win, role, state, w), share(ch, win, role, state, w)
            ds = [share(p['head'][0], win, role, state, w) - share(p['base'][0], win, role, state, w) for p in pairs]
            return f'{x:.3f} → {y:.3f} ({y - x:+.3f}, {signs(ds)})' if x or y else '–'
        for role in (None, 'leader', 'follower'):
            for state in (None, 'free MOVE') + (('hold', 'fire pause', 'other') if role == 'follower' else ()):
                print(f"| {role or 'all'} | {state or 'all'} | {cell(role, state, None)} | " + ' | '.join(cell(role, state, w) for w in order) + ' |')
        print('\nPer pair, followers free on MOVE and idle, share of all attacker time, base/head: '
              + ' '.join(f"{share(p['base'][0], win, 'follower', 'free MOVE', 'idle'):.3f}/{share(p['head'][0], win, 'follower', 'free MOVE', 'idle'):.3f}" for p in pairs))
        own = [(share(p['base'][0], win, 'follower', None, 'idle', True), share(p['head'][0], win, 'follower', None, 'idle', True)) for p in pairs]
        print(f"A follower's own idle rate, any state: {share(cb, win, 'follower', None, 'idle', True):.3f} → {share(ch, win, 'follower', None, 'idle', True):.3f}, pairs {signs([y - x for x, y in own])}")
