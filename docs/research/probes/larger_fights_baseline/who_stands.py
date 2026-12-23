"""Who stands still, and in what state: the extra standing of one build over another, split by role and state.

    python3 -I who_stands.py RUN_DIR [RUN_DIR ...] [--since 20] [--late 90] [--json OUT]

Reads the worker logs of `tools/run_tests.py ab` teamfight runs and writes nothing but the optional JSON. Every
run is reported by itself. Never pool runs made at different frame caps.

Unit of analysis: the mission pair. Attackers only, living, weighted by the seconds since the previous frame.
Still means below 0.3 m/s. States of a still soldier, from the observer's task code and command:
  hold        a recorded bCombat cover hold (task 2)
  fire pause  bCombat's fire task (task 3)
  free MOVE   no bCombat task, command MOVE
  other       everything else: a cover move not yet under way, a peek, a throw, a scout, ATTACK or STOP without a task
A sample counts as "sustained" when the same soldier has been still in every frame for 4 s or more. The analyzer's
aSustStp uses the observer's finer half-second samples, so it reads lower than the frames do.

The leader is the real one. Observer version 2 logs it (BTF_LEAD). For older logs it is rebuilt: the squad's first
man until he dies, then the soldier named by the squad's next leader-pause event. Frames where neither tells are
counted as "unknown" and their squad is left out of both roles.

Part of the gap: (role's still seconds / all living attacker seconds) on head minus the same on base. The parts of
a table add up to the whole gap. A role's own rate (still seconds / that role's living seconds) answers another
question: whether that role changed more than the other. Both are given.
"""
import argparse
import collections
import json
import statistics
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import recount as rc  # noqa: E402

ROLES = ('leader', 'follower')
STATES = ('hold', 'fire pause', 'free MOVE', 'other')


def state_of(u):
    return 'hold' if u[8] == 2 else 'fire pause' if u[8] == 3 else 'free MOVE' if u[8] == 0 and u[7] == 1 else 'other'


def mission(log, since, late):
    ticks = rc.load(log)
    times = sorted(ticks)
    lead, info = rc.real_leaders(log, ticks)
    c = collections.Counter()
    start = {}
    run, stalls = {}, []
    for a, b in zip(times, times[1:]):
        frame = ticks[b]
        for uid, u in frame.items():
            if uid < 24 and u[11] and u[4] < 0.3:
                start.setdefault(uid, b)
            else:
                start.pop(uid, None)
        if b < since:
            continue
        for squad in range(3):
            who = lead[b].get(squad)
            if who is None:
                continue
            u = frame[who]
            if squad in run and run[squad][1] != who:
                stalls.append(b - run.pop(squad)[0])
            if u[4] < 0.3 and u[8] == 0 and rc.far_destination(u):
                run.setdefault(squad, (b, who))
            elif squad in run:
                stalls.append(b - run.pop(squad)[0])
        if a < since:
            continue
        for uid, u in frame.items():
            if uid >= 24 or not u[11] or lead[b].get(uid // 8) is None:
                continue
            role = 'leader' if lead[b][uid // 8] == uid else 'follower'
            for win in ('all', 'late' if a >= late else 'early'):
                c[win, 'n', role] += b - a
                if u[4] < 0.3:
                    c[win, 'still', role, state_of(u)] += b - a
                    if b - start[uid] >= 4:
                        c[win, 'sustained', role, state_of(u)] += b - a
    stalls += [times[-1] - t for t, _ in run.values()]
    long = [s for s in stalls if s >= 10]
    return {'c': c, 'stall_s': sum(long), 'stalls': len(long), 'leader': info, 'perf': rc.perf(log)}


def part(c, win, kind, role=None, state=None):
    n = c[win, 'n', 'leader'] + c[win, 'n', 'follower']
    return sum(c[win, kind, r, s] for r in ROLES for s in STATES
               if role in (None, r) and state in (None, s)) / n if n else None


def rate(c, win, kind, role, state=None):
    n = c[win, 'n', role]
    return sum(c[win, kind, role, s] for s in STATES if state in (None, s)) / n if n else None


def signs(ds):
    return f"{sum(d < -1e-9 for d in ds)}/{sum(abs(d) <= 1e-9 for d in ds)}/{sum(d > 1e-9 for d in ds)}"


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('runs', nargs='+', type=Path)
    ap.add_argument('--since', type=float, default=20)
    ap.add_argument('--late', type=float, default=90)
    ap.add_argument('--json', type=Path)
    args = ap.parse_args()
    out = {}
    for run in args.runs:
        pairs = [(i, sc, rep, {b: mission(run / f'{b}-s{i}.log', args.since, args.late) for b in ('base', 'head')})
                 for i, sc, rep in rc.missions_of(run)]
        print(f'===== {run.name}: {len(pairs)} mission pairs')
        for b in ('base', 'head'):
            ms = [p[3][b] for p in pairs]
            info = collections.Counter()
            for m in ms:
                info.update({k: v for k, v in m['leader'].items() if k != 'source'})
            fps = sorted(m['perf'].get('fps', 0) for m in ms)
            fmin = sorted(m['perf'].get('fpsmin', 0) for m in ms)
            ftmax = sorted(m['perf'].get('ft_max', 0) for m in ms)
            sim = min(m['perf'].get('sim_wall', 0) for m in ms)
            print(f"  {b}: leader from {ms[0]['leader']['source']}, unknown in {info['unknown']} of {info['frames']} squad-frames, "
                  f"not the lowest living number in {info['differs']}")
            print(f"        fps {fps[0]:.1f}..{fps[-1]:.1f}, harness fpsmin {fmin[0]:.1f}..{fmin[-1]:.1f}, "
                  f"longest fight frame {ftmax[-1]:.0f} ms, simulated against real time at least {sim:.2f}")
        rows = {}
        for win, label in (('all', f'after {args.since:g} s'), ('early', f'{args.since:g} to {args.late:g} s'), ('late', f'after {args.late:g} s')):
            for kind in ('still', 'sustained'):
                tot = {b: sum((p[3][b]['c'] for p in pairs), collections.Counter()) for b in ('base', 'head')}
                gap = part(tot['head'], win, kind) - part(tot['base'], win, kind)
                # A side with no living attacker in the window has no rate, so its pair is left out of the signs.
                live = [p for p in pairs if all(part(p[3][b]['c'], win, kind) is not None for b in ('base', 'head'))]
                whole = [part(p[3]['head']['c'], win, kind) - part(p[3]['base']['c'], win, kind) for p in live]
                n = tot['head'][win, 'n', 'leader'] / (tot['head'][win, 'n', 'leader'] + tot['head'][win, 'n', 'follower'])
                print(f"  -- {kind}, {label}: base {part(tot['base'], win, kind):.3f} head {part(tot['head'], win, kind):.3f} "
                      f"gap {gap:+.3f} pairs {signs(whole)}; leaders are {n:.0%} of attacker time"
                      + (f"; {len(pairs) - len(live)} pairs without living attackers left out of the signs" if len(live) < len(pairs) else ''))
                print('     part of the gap'.ljust(34) + ''.join(s.rjust(24) for s in STATES + ('all',)))
                for role in ROLES + (None,):
                    cells = []
                    for state in STATES + (None,):
                        v = part(tot['head'], win, kind, role, state) - part(tot['base'], win, kind, role, state)
                        ds = [part(p[3]['head']['c'], win, kind, role, state) - part(p[3]['base']['c'], win, kind, role, state) for p in live]
                        rows[f'{win}/{kind}/{role or "all"}/{state or "all"}'] = {'gap': v, 'pairs': ds}
                        share = f'{v / gap:+.0%}' if abs(gap) > 0.02 else ''
                        cells.append(f'{v:+.3f} {share:>5} {signs(ds)}'.rjust(24))
                    print(f"     {(role or 'all'):10s}".ljust(34) + ''.join(cells))
                for role in ROLES:
                    ds = [rate(p[3]['head']['c'], win, kind, role) - rate(p[3]['base']['c'], win, kind, role) for p in pairs
                          if p[3]['head']['c'][win, 'n', role] and p[3]['base']['c'][win, 'n', role]]
                    df = [rate(p[3]['head']['c'], win, kind, role, 'free MOVE') - rate(p[3]['base']['c'], win, kind, role, 'free MOVE') for p in pairs
                          if p[3]['head']['c'][win, 'n', role] and p[3]['base']['c'][win, 'n', role]]
                    print(f"     a {role}'s own rate: {rate(tot['base'], win, kind, role):.3f} -> {rate(tot['head'], win, kind, role):.3f}, "
                          f"mean of pairs {statistics.mean(ds):+.3f}, {signs(ds)}; free on MOVE "
                          f"{rate(tot['base'], win, kind, role, 'free MOVE'):.3f} -> {rate(tot['head'], win, kind, role, 'free MOVE'):.3f}, "
                          f"{statistics.mean(df):+.3f}, {signs(df)}")
        b, h = [p[3]['base'] for p in pairs], [p[3]['head'] for p in pairs]
        ds = [y['stall_s'] - x['stall_s'] for x, y in zip(b, h)]
        print(f"  -- leader free and still 10 s or more, destination over 25 m away, after {args.since:g} s: "
              f"base {sum(m['stalls'] for m in b)} ({sum(m['stall_s'] for m in b)} s) head {sum(m['stalls'] for m in h)} ({sum(m['stall_s'] for m in h)} s), "
              f"pairs by seconds {signs(ds)}")
        print('     per pair, seconds base/head: ' + '  '.join(f"s{p[0]}{p[1][-1]} {p[3]['base']['stall_s']}/{p[3]['head']['stall_s']}" for p in pairs))
        out[run.name] = {'rows': rows, 'stall_s': [[x['stall_s'], y['stall_s']] for x, y in zip(b, h)],
                         'perf': [[x['perf'], y['perf']] for x, y in zip(b, h)]}
    if args.json:
        args.json.write_text(json.dumps(out, indent=1) + '\n')


if __name__ == '__main__':
    main()
