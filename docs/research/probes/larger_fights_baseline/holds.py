"""How long an attacking follower is held in cover, what lets him go, what he does next, and whether the hold outlasts
the threat.

    python3 -I holds.py RUN_DIR [RUN_DIR ...] [--role follower|leader|all] [--since S] [--leash M] [--json OUT]

Reads worker logs of `tools/run_tests.py ab` teamfight runs, any observer version, and writes nothing but the
optional JSON. Runs are reported separately. A hold is the span from the owner log's "cover holding" to the same
soldier's next "cover released" (its reason is what let him go). It is cut short, with that reason, by his death, by a
new cover move that replaced it without a release, or by the end of the fight. Holds that begin before --since are left out.

Threat evidence, all from the observer:
  near miss   an enemy's shot suppressed him (Suppressed event, enemy shooter, logged at most every 2 s) or hit him
  own sight   a confirmed fresh sighting by the soldier himself (tick field 14)
  open line   any of the enemies the observer checks has a clear line to him or he to them (field 13, observer truth)
"Last threat" is the later of near miss and own sight: what a soldier could know about. Held seconds are split by the
time since it: up to 6 s (the longest quiet window), 6 to 10 s (up to the age at which the exit rule forgets a
threat) and more than 10 s. A hold is said to outlast the threat by the time from its last threat to its end. The
minimum hold is one quiet window (4 to 6 s), so a tail shorter than that is not a fault.

Held seconds are also split by what the soldier has to do there: an enemy near miss or hit in the last 6 s ("under
fire"), else his own shot in the last 6 s ("shooting"), else an own sight in the last 10 s ("saw an enemy"), else
"nothing". Shots are logged at most every 1.2 s.

"Beyond 25 m" counts the held seconds from the first moment he is more than --leash metres from his leader to the end
of the hold: what a 25 m limit on that distance would have cut, had nothing else changed. "Over 15 s" counts the
seconds beyond the fifteenth: what the shorter cap would have cut. The leader is the squad's, not always the man the
hold is tied to.

Observer 2 logs each man's plan mode. Where it is there, holds are also split by his plan in the last frame before the
cover move that led to them was requested. That plan decides what the hold is tied to: under a formation plan his
formation leader (cap 30 s), under a plan of his own his earlier destination (cap 15 s, and back to it when quiet).

The soldier's own record of when he last saw or was endangered by each enemy is not logged. The exit rule reads that,
and it can be fresher than these three signs.
"""
import argparse
import collections
import json
import math
import statistics
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import recount as rc  # noqa: E402

STATE = {0: 'free', 1: 'cover move', 2: 'hold', 3: 'fire', 4: 'peek', 5: 'throw', 6: 'scout', 7: 'other task'}
DUTY = ('under fire', 'shooting', 'saw an enemy', 'nothing')
PLAN = ('no plan', 'formation, no plan', 'own plan', 'own direct', 'formation', 'vehicle', 'other')
TAILS = ('0-6 s', '6-10 s', '10-20 s', '20 s+')


def tail_bin(s):
    return TAILS[0] if s <= 6 else TAILS[1] if s <= 10 else TAILS[2] if s <= 20 else TAILS[3]


def mission(log, role, since, leash=25):
    ticks = rc.load(log)
    times = sorted(ticks)
    lead, _ = rc.real_leaders(log, ticks)
    own, danger, dead = collections.defaultdict(list), collections.defaultdict(list), {}
    fired = collections.defaultdict(list)
    for t, kind, uid, d in rc.records(log, 'EVT'):
        if kind == 'own' and d[0] == 'cover':
            own[uid].append((t, d[1], d[2], d[3]))
        elif kind == 'sup' and d[0] >= 24:
            danger[uid].append(t)
        elif kind == 'hit' and uid >= 24:
            danger[d[0]].append(t)
        elif kind == 'kill':
            dead[uid] = t
        elif kind == 'shot':
            fired[uid].append(t)
    plans = collections.defaultdict(list)
    for r in rc.records(log, 'LEAD'):
        for u in r[5]:
            plans[u[0]].append((r[1], u[3]))
    end = times[-1]
    holds, secs = [], collections.Counter()
    for uid in range(24):
        open_ = None
        seq = own[uid] + ([(dead[uid], 'dead', '', 'died')] if uid in dead else []) + [(end, 'end', '', 'fight ended')]
        for t, phase, trig, why in sorted(seq, key=lambda e: e[0]):
            if phase == 'holding':
                if open_:
                    holds.append([uid, *open_, t, 'renewed']); open_ = None
                open_ = (t, trig)
            elif open_ and phase in ('released', 'dead', 'end', 'moving', 'abandoned'):
                holds.append([uid, *open_, t, why if phase != 'moving' else 'new cover move'])
                open_ = None
    out = []
    for uid, t0, trig, t1, why in holds:
        if t0 < since:
            continue
        near = [t for t in times if t <= t0 + 1]
        who = lead[near[-1]].get(uid // 8) if near else None
        is_lead = who == uid
        if who is None or (role == 'leader') != is_lead and role != 'all':
            continue
        inside = [t for t in times if t0 <= t <= t1 and uid in ticks[t] and ticks[t][uid][11]]
        sight = [t for t in times if t <= t1 and uid in ticks[t] and ticks[t][uid][11] and ticks[t][uid][14]]
        opened = [t for t in times if t <= t1 and uid in ticks[t] and ticks[t][uid][11] and ticks[t][uid][13]]
        shots = [t for t in danger[uid] if t <= t1]
        known = sorted(shots + sight)
        prev = t0
        for t in inside:
            before = [k for k in known if k <= t]
            secs[tail_bin(t - before[-1]) if before else TAILS[3]] += t - prev
            last = lambda ev, w: any(t - w <= e <= t for e in ev)
            duty = (DUTY[0] if last(danger[uid], 6) else DUTY[1] if last(fired[uid], 6)
                    else DUTY[2] if last(sight, 10) else DUTY[3])
            secs[duty] += t - prev
            prev = t
        h = {'uid': uid, 't0': t0, 't1': t1, 's': t1 - t0, 'trigger': trig, 'why': why,
             'tail': t1 - max(known[-1], t0) if known else t1 - t0,
             'since_shot': t1 - shots[-1] if shots else None,
             'since_open': t1 - opened[-1] if opened else None}
        far = next((t for t in inside if (w := lead[t].get(uid // 8)) is not None and w in ticks[t]
                    and math.dist(ticks[t][uid][1:3], ticks[t][w][1:3]) > leash), None)
        h['beyond'] = 0.0 if far is None else t1 - far
        h['either'] = max(h['beyond'], h['s'] - 15, 0.0)
        asked = [t for t, p, _, _ in own[uid] if p == 'requested' and t <= t0]
        mode = [m for t, m in plans[uid] if asked and t < asked[-1]]
        h['plan'] = PLAN[mode[-1]] if mode else None
        frame0 = ticks[near[-1]]
        ldr = frame0.get(who)
        at = [t for t in times if t <= t1 + 0.6]
        if ldr and uid in frame0 and at:
            f1 = ticks[at[-1]]
            w1 = lead[at[-1]].get(uid // 8)
            h['lag0'] = math.dist(frame0[uid][1:3], ldr[1:3])
            if w1 is not None and w1 in f1 and uid in f1:
                h['lag1'] = math.dist(f1[uid][1:3], f1[w1][1:3])
        # The ten seconds after he is let go.
        if why not in ('died', 'fight ended') and t1 + 10 <= end and at:
            a = ticks[at[-1]].get(uid)
            after = [t for t in times if t1 < t <= t1 + 10 and uid in ticks[t]]
            if a and after:
                live = [ticks[t][uid] for t in after if ticks[t][uid][11]]
                h['next'] = {'gain': (live[-1][2] - a[2]) if live else 0.0,
                             'moved': sum(math.dist(p[1:3], q[1:3]) for p, q in zip([a] + live, live)),
                             'still': statistics.mean(u[4] < 0.3 for u in live) if live else None,
                             'back': any(t1 <= t <= t1 + 10 and p in ('requested', 'moving', 'holding') for t, p, _, _ in own[uid]),
                             'shot_at': any(t1 < t <= t1 + 10 for t in danger[uid]),
                             'dead': uid in dead and dead[uid] <= t1 + 10,
                             'states': collections.Counter(STATE.get(u[8], '?') + (' still' if u[4] < 0.3 else ' moving') for u in live)}
        out.append(h)
    # What everyone of this role was doing, by second, for the comparison with the other build at the same moment.
    doing = {}
    for t in times:
        for uid in range(24):
            u = ticks[t].get(uid)
            if u:
                doing[t, uid] = 'dead' if not u[11] else STATE.get(u[8], '?') + (' still' if u[4] < 0.3 else ' moving')
    n = sum(1 for (t, uid), s in doing.items() if t >= since and s != 'dead' and (role == 'all' or (lead[t].get(uid // 8) == uid) == (role == 'leader')))
    return {'holds': out, 'secs': secs, 'doing': doing, 'times': times, 'samples': n}


def q(v, *ps):
    v = sorted(v)
    return ' / '.join(f'{v[min(len(v) - 1, int(p * len(v)))]:.0f}' for p in ps) if v else 'na'


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('runs', nargs='+', type=Path)
    ap.add_argument('--role', choices=('follower', 'leader', 'all'), default='follower')
    ap.add_argument('--since', type=float, default=0)
    ap.add_argument('--leash', type=float, default=25)
    ap.add_argument('--json', type=Path)
    args = ap.parse_args()
    dump = {}
    for run in args.runs:
        pairs = [(i, sc, {b: mission(run / f'{b}-s{i}.log', args.role, args.since, args.leash) for b in ('base', 'head')})
                 for i, sc, _ in rc.missions_of(run)]
        print(f'===== {run.name}: {len(pairs)} mission pairs, attacking {args.role}s')
        for b in ('base', 'head'):
            hs = [h for p in pairs for h in p[2][b]['holds']]
            held = sum(h['s'] for h in hs)
            print(f"  == {b}: {len(hs)} holds, {held:.0f} s held; length quartiles and 90th percentile {q([h['s'] for h in hs], .25, .5, .75, .9)} s, mean {held / max(1, len(hs)):.1f}")
            why = collections.defaultdict(list)
            for h in hs:
                why[h['why']].append(h)
            print('     let go by               holds   share   seconds   median s   after the last threat, median / 90%   lag to leader start -> end, median m')
            for k, v in sorted(why.items(), key=lambda kv: -sum(h['s'] for h in kv[1]))[:12]:
                l0, l1 = [h['lag0'] for h in v if 'lag0' in h], [h['lag1'] for h in v if 'lag1' in h]
                print(f"     {k[:22]:22s} {len(v):6d} {len(v) / len(hs):7.0%} {sum(h['s'] for h in v):9.0f} {statistics.median(h['s'] for h in v):10.1f}"
                      f"   {q([h['tail'] for h in v], .5, .9):>20s}   {q(l0, .5):>14s} -> {q(l1, .5)}")
            by_plan = collections.defaultdict(list)
            for h in hs:
                if h['plan']:
                    by_plan[h['plan']].append(h)
            for k, v in sorted(by_plan.items(), key=lambda kv: -len(kv[1])):
                ends = collections.Counter(h['why'] for h in v)
                print(f"     plan before the move: {k:18s} {len(v):4d} holds, {sum(h['s'] for h in v):5.0f} s, mean {statistics.mean(h['s'] for h in v):4.1f}, longest {max(h['s'] for h in v):.0f}; "
                      + ', '.join(f'{w} {n}' for w, n in ends.most_common(4)))
            sec = sum((p[2][b]['secs'] for p in pairs), collections.Counter())
            tot = sum(sec[k] for k in TAILS) or 1
            print('     held seconds by time since the last near miss or own sight: '
                  + ', '.join(f'{k} {sec[k]:.0f} ({sec[k] / tot:.0%})' for k in TAILS))
            print('     held seconds by what he had to do: ' + ', '.join(f'{k} {sec[k]:.0f} ({sec[k] / tot:.0%})' for k in DUTY))
            for key, label in (('beyond', f'beyond {args.leash:.0f} m of the leader'), ('over', 'over 15 s'), ('either', 'either')):
                v = [max(h['s'] - 15, 0.0) if key == 'over' else h[key] for h in hs]
                print(f"     held seconds {label}: {sum(v):.0f} ({sum(v) / max(1, held):.0%}), in {sum(x > 0 for x in v)} holds; without them {held - sum(v):.0f} s, mean {(held - sum(v)) / max(1, len(hs)):.1f}")
            tails = [h['tail'] for h in hs if h['why'] not in ('died', 'fight ended')]
            print(f"     holds that ended more than 10 s after the last threat: {sum(t > 10 for t in tails)} of {len(tails)} ({sum(t > 10 for t in tails) / max(1, len(tails)):.0%}); more than 20 s: {sum(t > 20 for t in tails)}")
            nx = [h['next'] for h in hs if 'next' in h]
            if nx:
                st = sum((n['states'] for n in nx), collections.Counter())
                m = sum(st.values()) or 1
                print(f"     ten seconds after ({len(nx)} holds): moved {statistics.median(n['moved'] for n in nx):.0f} m median, gained {statistics.median(n['gain'] for n in nx):+.0f} m, "
                      f"back to cover {sum(n['back'] for n in nx) / len(nx):.0%}, shot at {sum(n['shot_at'] for n in nx) / len(nx):.0%}, dead {sum(n['dead'] for n in nx)}; "
                      + ', '.join(f'{k} {v / m:.0%}' for k, v in st.most_common(5)))
            dump.setdefault(run.name, {})[b] = [{k: v for k, v in h.items() if k != 'next'} for h in hs]
        rows = []
        for p in pairs:
            x, y = p[2]['base'], p[2]['head']
            rows.append((sum(h['s'] for h in x['holds']), sum(h['s'] for h in y['holds']), x['secs'][TAILS[2]] + x['secs'][TAILS[3]], y['secs'][TAILS[2]] + y['secs'][TAILS[3]],
                         len(x['holds']), len(y['holds']), x['secs'][DUTY[3]], y['secs'][DUTY[3]],
                         sum(x['secs'][k] for k in DUTY[1:]), sum(y['secs'][k] for k in DUTY[1:])))
        for label, i in (('seconds held', 0), ('seconds held with no near miss or hit in the last 6 s', 8), ('seconds held more than 10 s after the last threat', 2), ('seconds held with nothing to do', 6), ('holds', 4)):
            ds = [r[i + 1] - r[i] for r in rows]
            print(f"  -- {label}: base {sum(r[i] for r in rows):.0f} head {sum(r[i + 1] for r in rows):.0f}, pairs lower/equal/higher {sum(d < 0 for d in ds)}/{sum(d == 0 for d in ds)}/{sum(d > 0 for d in ds)}   "
                  + ' '.join(f'{r[i]:.0f}/{r[i + 1]:.0f}' for r in rows))
        # The same man at the same second on the other build. The fights part after first contact: this describes, it does not pair moments.
        other = collections.Counter()
        for p in pairs:
            y, x = p[2]['head'], p[2]['base']
            for h in y['holds']:
                for t in y['times']:
                    if h['t0'] <= t <= h['t1']:
                        near = min(x['times'], key=lambda s: abs(s - t))
                        other[x['doing'].get((near, h['uid']), 'dead')] += 1
        m = sum(other.values()) or 1
        print('  -- while a head soldier was held, the same man at the same second on base was: ' + ', '.join(f'{k} {v / m:.0%}' for k, v in other.most_common(8)))
    if args.json:
        args.json.write_text(json.dumps(dump, indent=1) + '\n')


if __name__ == '__main__':
    main()
