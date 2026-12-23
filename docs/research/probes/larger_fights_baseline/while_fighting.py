"""Attackers' standing counted only while a defender lives, with how many men each side still has.

    python3 -I while_fighting.py RUN_DIR [RUN_DIR ...]

Reads the worker logs of `tools/run_tests.py ab` teamfight runs and writes nothing. Each run is reported alone.

Use it when the builds win or lose at different speeds. A build whose fights are over by 90 s, or whose attackers are
dead, has no late phase to compare: its late rows describe winners standing on the objective and a few survivors.

A fight is over at the first frame without a living defender. "Sustained" is who_stands.py's: below 0.3 m/s in every
frame for 4 s or more. Shares are of living attacker time in the window. Signs are mission pairs lower/equal/higher on
head, leaving out pairs in which a side has no such time. A leader stall is who_stands.py's too: the real leader free,
still for 10 s or more, destination over 25 m away, from 20 s on. It is cut off when the fight is over.
"""
import argparse
import collections
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import recount as rc  # noqa: E402
from who_stands import STATES, signs, state_of  # noqa: E402

WINDOWS = ((20, 45), (45, 60), (60, 90), (90, 1e9), (20, 60))
AT = (45, 60, 90, 120, 148)


def mission(log):
    ticks = rc.load(log)
    times = sorted(ticks)
    lead, _ = rc.real_leaders(log, ticks)
    over = next((t for t in times if not any(u[11] for i, u in ticks[t].items() if i >= 24)), None)
    c, alive, start, run, stalls = collections.Counter(), {}, {}, {}, []
    for a, b in zip(times, times[1:]):
        frame, d, on = ticks[b], b - a, over is None or b < over
        for t in AT:
            if a < t <= b:
                alive[t] = [sum(1 for i, u in frame.items() if u[11] and (i < 24) == side) for side in (True, False)]
        for uid, u in frame.items():
            if uid >= 24:
                continue
            if not u[11] or u[4] >= 0.3:
                start.pop(uid, None)
            else:
                start.setdefault(uid, b)
            if not u[11]:
                continue
            for w in WINDOWS:
                if w[0] <= a and b <= w[1]:
                    c[w, 'all'] += d
                    if on:
                        c[w, 'n'] += d
                        if u[4] < 0.3 and b - start[uid] >= 4:
                            c[w, state_of(u)] += d
        for squad in range(3):
            who = lead[b].get(squad)
            u = frame[who] if who is not None else None
            still = b >= 20 and on and u is not None and u[4] < 0.3 and u[8] == 0 and rc.far_destination(u)
            if squad in run and (not still or run[squad][1] != who):
                stalls.append(b - run.pop(squad)[0])
            if still:
                run.setdefault(squad, (b, who))
            if b >= 20 and on and u is not None:
                c['leader'] += d
    stalls = [s for s in stalls + [times[-1] - t for t, _ in run.values()] if s >= 10]
    return {'c': c, 'alive': alive, 'over': over, 'stalls': stalls}


def share(c, w, state=None):
    return sum(c[w, s] for s in STATES if state in (None, s)) / c[w, 'n'] if c[w, 'n'] else None


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('runs', nargs='+', type=Path)
    for run in ap.parse_args().runs:
        pairs = [[mission(run / f'{b}-s{i}.log') for b in ('base', 'head')] for i, _, _ in rc.missions_of(run)]
        print(f'===== {run.name}: {len(pairs)} mission pairs')
        tot = []
        for k, b in enumerate(('base', 'head')):
            ms = [p[k] for p in pairs]
            c = sum((m['c'] for m in ms), collections.Counter())
            tot.append(c)
            mean = {t: [sum(m['alive'].get(t, [0, 0])[s] for m in ms) / len(ms) for s in (0, 1)] for t in AT}
            print(f"  {b}: attackers / defenders alive at " + ', '.join(f'{t} s {x:.1f} / {y:.1f}' for t, (x, y) in mean.items()))
            print(f"        attackers alive at 90 s, by mission {sorted(m['alive'].get(90, [0])[0] for m in ms)}; "
                  f"fights over {sum(m['over'] is not None for m in ms)} of {len(ms)}, at {sorted(m['over'] for m in ms if m['over'] is not None)} s")
            st = [s for m in ms for s in m['stalls']]
            print(f"        leader stalls while fighting: {len(st)} ({sum(st)} s) in {c['leader'] / 60:.0f} leader-minutes, {sum(st) / c['leader']:.3f} of the time")
        for w in WINDOWS:
            r = [share(c, w) for c in tot]
            if None in r:
                continue
            ds = [y - x for p in pairs if None not in (x := share(p[0]['c'], w), y := share(p[1]['c'], w))]
            label = f'{w[0]:g} to {w[1]:g} s' if w[1] < 1e8 else f'after {w[0]:g} s'
            print(f"  {label:11s} sustained {r[0]:.3f} -> {r[1]:.3f}, pairs {signs(ds)}; " + ', '.join(f'{s} {share(tot[0], w, s):.3f} -> {share(tot[1], w, s):.3f}' for s in STATES)
                  + '; attacker time after the fight ' + ' / '.join(f"{1 - c[w, 'n'] / c[w, 'all']:.0%}" for c in tot))


if __name__ == '__main__':
    main()
