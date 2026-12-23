"""When a follower stands free on a move order, what is his leader doing? Is his standing a knock-on from the leader's?

    python3 -I followers_by_leader.py RUN_DIR [RUN_DIR ...] [--since 90] [--until 1e9] [--json OUT]

Reads the worker logs of `tools/run_tests.py ab` teamfight runs. Runs are reported separately. Attackers only,
weighted by the seconds since the previous frame. The leader is the real one (see recount.real_leaders).

Follower measure: standing (below 0.3 m/s) with no bCombat task on command MOVE, as a share of living follower time.
"Sustained" asks for 4 s or more of standing in every frame.
Leader's state in the same frame:
  walking        0.3 m/s or more, whatever his task
  standing free  below 0.3 m/s, no bCombat task, command MOVE
  in a hold      below 0.3 m/s, in a recorded cover hold
  standing other below 0.3 m/s with another task or command
  new leader     the squad's leader changed in the last 10 s, whatever he does. The seconds between a leader's
                 death and the next one taking over cannot be told apart in logs of observer version 1.
A second split asks whether the leader is getting on: at least 2 m between his places 5 s ago and now.

Knock-on. The follower's rate is the sum over leader states of (time share of the state) x (rate in the state). The
gap between builds splits into two parts, each weighted by the mean of the builds: "mix", because the leader spends
his time differently, and "rate", because the follower stands more or less while the leader does the same thing. Only
the mix is a knock-on of how much the leader stands. It is an accounting split, not proof of cause: a leader may as well
wait for his followers.

Destination: how far the follower's planned destination (the engine's expectedDestination) is from him, as shares of
all living follower time. Within 5 m he is at his planned place. Observer 2 also logs the kind of plan he holds.
"""
import argparse
import collections
import json
import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import recount as rc  # noqa: E402

STATES = ('walking', 'standing free', 'in a hold', 'standing other', 'new leader')
MOVE = ('getting on', 'not getting on')
DEST = ('up to 5 m', '5 to 25 m', 'over 25 m', 'none')
PLAN = ('no plan', 'formation, no plan', 'own plan', 'own direct', 'formation', 'vehicle', 'other')


def free_still(u):
    return u[4] < 0.3 and u[8] == 0 and u[7] == 1


def mission(log, since, until):
    ticks = rc.load(log)
    times = sorted(ticks)
    lead, _ = rc.real_leaders(log, ticks)
    plan = {(r[0], u[0]): PLAN[u[3]] for r in rc.records(log, 'LEAD') for u in r[5]}
    c = collections.Counter()
    start, took = {}, {}
    for a, b in zip(times, times[1:]):
        frame = ticks[b]
        for uid, u in frame.items():
            if uid < 24 and u[11] and u[4] < 0.3:
                start.setdefault(uid, b)
            else:
                start.pop(uid, None)
        for squad in range(3):
            who = lead[b].get(squad)
            if who is not None and lead[a].get(squad) not in (None, who):
                took[squad] = b
        if a < since or b > until:
            continue
        back = [t for t in times if b - 7 <= t <= b - 5]
        for squad in range(3):
            who = lead[b].get(squad)
            if who is None:
                continue
            ldr = frame[who]
            state = ('new leader' if b - took.get(squad, -99) <= 10 else 'walking' if ldr[4] >= 0.3 else
                     'standing free' if free_still(ldr) else 'in a hold' if ldr[8] == 2 else 'standing other')
            was = ticks[back[-1]].get(who) if back else None
            move = None if was is None else MOVE[math.dist(was[1:3], ldr[1:3]) < 2]
            for uid in range(squad * 8, squad * 8 + 8):
                u = frame.get(uid)
                if uid == who or not u or not u[11]:
                    continue
                d = b - a
                c['n', state] += d
                if move:
                    c['n', move] += d
                far = math.dist(u[16][:2], u[1:3]) if u[16] else None
                dest = DEST[3] if far is None else DEST[0] if far <= 5 else DEST[1] if far <= 25 else DEST[2]
                mode = plan.get((b, uid))
                c['time', mode] += d
                if u[8] == 0 and u[7] == 1:
                    c['free', dest] += d
                if not free_still(u):
                    continue
                keys = ['still'] + (['sustained'] if b - start[uid] >= 4 else [])
                for k in keys:
                    c[k, state] += d
                    if move:
                        c[k, move] += d
                    c[k, dest] += d
                    c[k, 'plan', dest, mode] += d
                    gap = math.dist(u[1:3], ldr[1:3])
                    c[k, 'near'] += d * (gap <= 25)
    return c


def split(b, h, kind, states):
    """(gap, mix part, rate part) of the follower's rate between two counters."""
    nb, nh = sum(b['n', s] for s in states), sum(h['n', s] for s in states)
    if not nb or not nh:
        return None
    mix = rate = 0.0
    for s in states:
        mb, mh = b['n', s] / nb, h['n', s] / nh
        rb = b[kind, s] / b['n', s] if b['n', s] else None
        rh = h[kind, s] / h['n', s] if h['n', s] else None
        rb, rh = rb if rb is not None else (rh or 0), rh if rh is not None else (rb or 0)
        mix += (mh - mb) * (rb + rh) / 2
        rate += (rh - rb) * (mb + mh) / 2
    return mix + rate, mix, rate


def signs(ds):
    return f"{sum(d < -1e-9 for d in ds)}/{sum(abs(d) <= 1e-9 for d in ds)}/{sum(d > 1e-9 for d in ds)}"


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('runs', nargs='+', type=Path)
    ap.add_argument('--since', type=float, default=90)
    ap.add_argument('--until', type=float, default=1e9)
    ap.add_argument('--json', type=Path)
    args = ap.parse_args()
    out = {}
    for run in args.runs:
        pairs = [{b: mission(run / f'{b}-s{i}.log', args.since, args.until) for b in ('base', 'head')} for i, _, _ in rc.missions_of(run)]
        tot = {b: sum((p[b] for p in pairs), collections.Counter()) for b in ('base', 'head')}
        window = f'after {args.since:g} s' + ('' if args.until > 1e8 else f' up to {args.until:g} s')
        print(f'===== {run.name}: {len(pairs)} mission pairs, attacking followers {window}')
        for kind in ('still', 'sustained'):
            for states, title in ((STATES, "leader's state"), (MOVE, 'leader over 5 s')):
                n = {b: sum(tot[b]['n', s] for s in states) for b in tot}
                r = {b: sum(tot[b][kind, s] for s in states) / n[b] for b in tot}
                gap, mix, rate = split(tot['base'], tot['head'], kind, states)
                each = [x for p in pairs if (x := split(p['base'], p['head'], kind, states))]
                print(f"  -- free on MOVE, {kind}: base {r['base']:.3f} head {r['head']:.3f} gap {gap:+.3f} pairs {signs([e[0] for e in each])}")
                print(f"     {title:16s} time share base -> head   pairs     follower's rate base -> head   pairs     share of his standing base / head")
                for s in states:
                    sh = [p[b]['n', s] / max(1e-9, sum(p[b]['n', k] for k in states)) for p in pairs for b in ('base', 'head')]
                    rs = [(p['head'][kind, s] / p['head']['n', s] - p['base'][kind, s] / p['base']['n', s]) for p in pairs if p['base']['n', s] and p['head']['n', s]]
                    f = lambda b: tot[b][kind, s] / tot[b]['n', s] if tot[b]['n', s] else float('nan')
                    w = lambda b: tot[b][kind, s] / max(1e-9, sum(tot[b][kind, k] for k in states))
                    print(f"     {s:16s} {tot['base']['n', s] / n['base']:9.3f} -> {tot['head']['n', s] / n['head']:.3f}   {signs([y - x for x, y in zip(sh[::2], sh[1::2])]):>8s}"
                          f"   {f('base'):15.3f} -> {f('head'):.3f}   {signs(rs):>8s}   {w('base'):18.0%} / {w('head'):.0%}")
                print(f"     knock-on (mix) {mix:+.3f}, {mix / gap if abs(gap) > 0.005 else float('nan'):.0%} of the gap, pairs {signs([e[1] for e in each])}; "
                      f"same leader state (rate) {rate:+.3f}, {rate / gap if abs(gap) > 0.005 else float('nan'):.0%}, pairs {signs([e[2] for e in each])}")
                out[f'{run.name}/{kind}/{title}'] = {'gap': gap, 'mix': mix, 'rate': rate, 'pairs': each}
            n = {b: sum(tot[b]['n', s] for s in STATES) for b in tot}
            for d in DEST:
                each = [p['head'][kind, d] / max(1, sum(p['head']['n', s] for s in STATES)) - p['base'][kind, d] / max(1, sum(p['base']['n', s] for s in STATES)) for p in pairs]
                x, y = tot['base'][kind, d] / n['base'], tot['head'][kind, d] / n['head']
                modes = {b: ', '.join(f"{m} {v / n[b]:.3f}" for m, v in sorted(((k[3], v) for k, v in tot[b].items() if k[0] == kind and len(k) == 4 and k[2] == d and k[3]), key=lambda e: -e[1])[:3]) for b in tot}
                print(f"     destination {d:10s} {x:.3f} -> {y:.3f}  {y - x:+.3f}  pairs {signs(each)}   free on MOVE at all {tot['base']['free', d] / n['base']:.3f} -> {tot['head']['free', d] / n['head']:.3f}"
                      + (f"   plan: base {modes['base']} | head {modes['head']}" if any(modes.values()) else ''))
            for b in ('base', 'head'):
                print(f"     {b}: within 25 m of the leader in {tot[b][kind, 'near'] / (sum(tot[b][kind, s] for s in STATES) or 1):.0%} of that standing")
        for b in ('base', 'head'):
            t = {k[1]: v for k, v in tot[b].items() if k[0] == 'time' and k[1]}
            if t:
                print(f"  {b}: a living follower's plan, share of time: " + ', '.join(f'{k} {v / sum(t.values()):.2f}' for k, v in sorted(t.items(), key=lambda e: -e[1])))
    if args.json:
        args.json.write_text(json.dumps(out, indent=1) + '\n')


if __name__ == '__main__':
    main()
