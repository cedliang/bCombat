"""Strides under the alarm in the 24 against 24 teamfight panel: how often, who, when, and what followed.

Reads the worker logs of a `tools/run_tests.py ab` run of bench_teamfight and writes nothing.

    python3 -I docs/research/probes/alarm_strides/fights.py [--stand S] [--after S] RUN_DIR [RUN_DIR ...]

Strides are the decision-log entries the teamfight observer copies into BTF_EVT "own" lines: activity "stride",
phase "planning" (reason leader or follower, then "assigned" or "attack" when Arma still kept such a target for him) and "walking" (reason path, timeout or fire), trigger "alarm". Once per
long stand that did not lead to one, phase "refused" names the first reason. Only a build with alarm strides logs them. For both builds the reader also takes the moments a leader had stood on MOVE
without a bCombat task for 20 s (a "long stand", the moment the stride rule looks for) and follows the next 10 s.

A man who walks is seen more than one who stands behind a wall, so a long stand alone is an unfair control. The reader
also takes every "set-off": a leader free on MOVE who had stood 5 s and then walks at 0.8 m/s or more, with no stride in
the 6 s before. That is Arma's own next trip, the walk a stride replaces.

The last table counts each leader's hits and deaths over the whole fight by what he was doing, per 100 s.

It also measures cohesion in both builds: each leader's lead over the centre of his living followers, his nearest man, and
what happens to him while he is 50 m or more ahead.

Tick tuple (teamfight_observer.sqf): 0 uid, 1 x, 2 y, 4 speed, 7 command (1 MOVE), 8 task (0 none),
11 alive, 12 torso points screened from the threat, 14 personal sight. Attackers are uid 0-23 in three squads of
eight and travel +y; the leader is the lowest living uid of a squad, as in the baseline recount.
"""
import collections
import json
import math
import statistics
import sys
from pathlib import Path

AFTER = 10.0
STAND = 20.0


def parse(log):
    ticks, evts = {}, []
    for line in log.read_text(errors='replace').splitlines():
        if '[BTF_TICK] ' in line:
            raw = line.split('[BTF_TICK] ', 1)[1]
            t, _, tuples = json.loads(raw[:raw.rfind(']') + 1].replace('""', '"'))
            ticks.setdefault(t, {}).update({u[0]: u for u in tuples})
        elif '[BTF_EVT] ' in line:
            raw = line.split('[BTF_EVT] ', 1)[1]
            evts.append(json.loads(raw[:raw.rfind(']') + 1].replace('""', '"')))
    return ticks, evts


def bucket(d):
    return '0-2' if d <= 2 else '3-6' if d <= 6 else '7-12' if d <= 12 else '13+'


def window(t):
    return '0-30' if t < 30 else '30-90' if t < 90 else '90+'


def far(u):
    """His destination is over 25 m away, as recount.py has it (field 16, the engine's planned end)."""
    return bool(u[16]) and max(map(abs, u[16])) < 500 and math.dist(u[1:3], u[16]) > 25


def stalls(ticks, evts, times, defenders):
    """Seconds of each leader stall of 10 s or more (recount.py's: still, no task, destination over 25 m), by what held
    him. The first that applies: he fired in the last 3 s, he sees an enemy himself, he is over 25 m ahead of the
    squad's centre, a round or a sighting came in the last 6 s (approximate: suppression events only), nothing seen."""
    shots, rounds = collections.defaultdict(list), collections.defaultdict(list)
    for e in evts:
        if e[1] == 'shot':
            shots[e[2]].append(e[0])
        if e[1] == 'sup':
            rounds[e[2]].append(e[0])
    out, run = collections.Counter(), {}

    def close(sq):
        rows = run.pop(sq, [])
        if rows and rows[-1][0] - rows[0][0] >= 10:
            for (t, what), (t2, _) in zip(rows, rows[1:]):
                out[(what, 'all')] += t2 - t
                if defenders(t) <= 6:
                    out[(what, '6 or fewer')] += t2 - t

    for t in (t for t in times if t >= 20):
        squads = collections.defaultdict(list)
        for uid, u in ticks[t].items():
            if uid < 24 and u[11]:
                squads[uid // 8].append(u)
        for sq in range(3):
            us = sorted(squads.get(sq, []), key=lambda u: u[0])
            u = us[0] if us else None
            if u is None or u[4] >= 0.3 or u[8] != 0 or not far(u):
                close(sq)
                continue
            ahead = u[2] - statistics.mean(m[2] for m in us[1:]) if us[1:] else 0
            what = ('fired in the last 3 s' if any(t - 3 <= s <= t for s in shots[u[0]]) else
                    'sees an enemy himself' if u[14] else
                    'over 25 m ahead of his squad' if ahead > 25 else
                    'a round close by in the last 6 s' if any(t - 6 <= s <= t for s in rounds[u[0]]) else
                    'none of these')
            run.setdefault(sq, []).append((t, what))
    for sq in list(run):
        close(sq)
    return out


def mission(log):
    ticks, evts = parse(log)
    times = sorted(ticks)
    kills = sorted(e[0] for e in evts if e[1] == 'kill' and e[2] >= 24)
    hits = collections.defaultdict(list)
    deaths = {}
    for e in evts:
        if e[1] == 'hit':
            hits[e[3][0]].append(e[0])
        if e[1] == 'kill':
            deaths[e[2]] = e[0]

    def defenders(t):
        return 24 - sum(1 for k in kills if k <= t)

    def follow(uid, t0):
        """What happened to uid in the AFTER seconds from t0."""
        base = next((ticks[t][uid] for t in times if t >= t0 and uid in ticks[t]), None)
        later = [ticks[t][uid] for t in times if t0 < t <= t0 + AFTER and uid in ticks[t] and ticks[t][uid][11]]
        if base is None or not later:
            return None
        end_t = max(t for t in times if t <= t0 + AFTER)
        mates = [u for k, u in ticks[end_t].items() if k // 8 == uid // 8 and k != uid and k < 24 and u[11]]
        # The squad: every follower alive at both ends. In a hold: standing in a recorded bCombat cover hold (task 2).
        first = next(t for t in times if t >= t0 and uid in ticks[t])
        crew = [k for k, u in ticks[first].items() if k // 8 == uid // 8 and k != uid and k < 24 and u[11]
                and k in ticks[end_t] and ticks[end_t][k][11]]
        span = [ticks[t][k] for t in times if t0 < t <= end_t for k in crew if k in ticks[t]]
        held = [k for k in crew if ticks[first][k][8] == 2]
        return {
            'crew': len(crew),
            'crew_moving': sum(u[4] >= 0.8 for u in span) / len(span) if span else None,
            'crew_gain': statistics.mean(ticks[end_t][k][2] - ticks[first][k][2] for k in crew) if crew else None,
            'crew_held': len(held), 'crew_released': sum(ticks[end_t][k][8] != 2 for k in held),
            'crew_held_end': sum(ticks[end_t][k][8] == 2 for k in crew),
            'hit': any(t0 < h <= t0 + AFTER for h in hits.get(uid, [])),
            'killed': t0 < deaths.get(uid, -1) <= t0 + AFTER,
            'exposed': sum(1 for u in later if u[12] < 2) / len(later),
            'sees': sum(1 for u in later if u[14]) / len(later),
            'gain': later[-1][2] - base[2],
            'moved': sum(1 for u in later if u[4] >= 0.8) / len(later),
            'ahead': later[-1][2] - statistics.median(u[2] for u in mates) if mates else None,
        }

    def restless(uid, t0):
        """Distance to his next stop of 2 s or more after t0, or None if he never set off within 10 s."""
        track = [(t, ticks[t][uid]) for t in times if t >= t0 and uid in ticks[t] and ticks[t][uid][11]]
        start = next((i for i, (t, u) in enumerate(track) if u[4] >= 0.8 and t <= t0 + 10), None)
        if start is None:
            return None
        still = None
        for t, u in track[start:]:
            if u[4] >= 0.3:
                still = None
            elif still is None:
                still = (t, u)
            if still and t - still[0] >= 2:
                break
        end = still[1] if still else track[-1][1]
        return ((end[1] - track[0][1][1]) ** 2 + (end[2] - track[0][1][2]) ** 2) ** 0.5

    strides = []
    for e in evts:
        if e[1] == 'own' and e[3][0] == 'stride' and e[3][1] == 'planning':
            role, _, held = e[3][3].partition(' ')
            strides.append({'t': e[0], 'uid': e[2], 'role': role, 'held': held or 'none', 'trig': e[3][2], 'def': defenders(e[0]),
                            'after': follow(e[2], e[0]), 'walk': restless(e[2], e[0])})
    # The defenders hold a position and are not the question: their strides are counted, and left out of every table.
    defending = sum(s['uid'] >= 24 for s in strides)
    strides = [s for s in strides if s['uid'] < 24]
    mine = [e for e in evts if e[1] == 'own' and e[3][0] == 'stride' and e[2] < 24]
    ends = collections.Counter(e[3][3] for e in mine if e[3][1] == 'walking')
    refused = collections.Counter(e[3][3] for e in mine if e[3][1] == 'refused')
    refused_late = collections.Counter(e[3][3] for e in mine if e[3][1] == 'refused' and defenders(e[0]) <= 6)

    # Long stands: a leader still on MOVE with no task for 20 s running, after 20 s of fight. Once per stand.
    stands, since, done = [], {}, set()
    for t in times:
        lead = {}
        for uid, u in ticks[t].items():
            if uid < 24 and u[11]:
                lead[uid // 8] = min(lead.get(uid // 8, 99), uid)
        for sq, uid in lead.items():
            u = ticks[t][uid]
            key = (sq, uid)
            if not (u[4] < 0.3 and u[7] == 1 and u[8] == 0):
                since.pop(key, None)
                done.discard(key)
                continue
            start = since.setdefault(key, t)
            if t >= 20 and t - start >= STAND and key not in done:
                stands.append({'t': t, 'uid': uid, 'def': defenders(t), 'after': follow(uid, t)})
                done.add(key)
    # Set-offs: Arma's own next trip of a leader who had stood free for 5 s.
    setoffs, stood = [], {}
    for t in times:
        lead = {}
        for uid, u in ticks[t].items():
            if uid < 24 and u[11]:
                lead[uid // 8] = min(lead.get(uid // 8, 99), uid)
        for sq, uid in lead.items():
            u = ticks[t][uid]
            free = u[7] == 1 and u[8] == 0
            if free and u[4] < 0.3:
                if stood.get(sq, (None,))[0] != uid:
                    stood[sq] = (uid, t)
                continue
            if free and u[4] < 0.8:
                continue
            was = stood.pop(sq, None)
            if (free and was and was[0] == uid and t >= 20 and t - was[1] >= 5
                    and not any(s['uid'] == uid and t - 6 <= s['t'] <= t for s in strides)):
                setoffs.append({'t': t, 'uid': uid, 'def': defenders(t), 'after': follow(uid, t), 'walk': restless(uid, t)})
    # Leaders over the whole fight, by what they were doing: seconds, hits, deaths, exposed seconds.
    doing = collections.defaultdict(lambda: [0.0, 0, 0, 0.0])
    for a, b in zip(times, times[1:]):
        lead = {}
        for uid, u in ticks[a].items():
            if uid < 24 and u[11]:
                lead[uid // 8] = min(lead.get(uid // 8, 99), uid)
        for uid in lead.values():
            u = ticks[a][uid]
            free = u[7] == 1 and u[8] == 0
            what = 'walking free on MOVE' if free and u[4] >= 0.8 else 'standing free on MOVE' if free and u[4] < 0.3 else 'anything else'
            for key in ((what, 'all'),) + (((what, '6 or fewer'),) if defenders(a) <= 6 else ()):
                d = doing[key]
                d[0] += b - a
                d[1] += sum(a < h <= b for h in hits.get(uid, []))
                d[2] += a < deaths.get(uid, -1) <= b
                d[3] += (b - a) * (u[12] < 2)
    # Cohesion: every sample, each attacking squad's leader against the centre of his living followers. "Ahead" is along
    # the attack (+y). While he is 50 m or more ahead: his hits, death, own sight and exposure.
    coh = []
    dt = statistics.median(b - a for a, b in zip(times, times[1:])) if len(times) > 1 else 0.5
    for t in times:
        squads = collections.defaultdict(list)
        for uid, u in ticks[t].items():
            if uid < 24 and u[11]:
                squads[uid // 8].append(u)
        for sq, us in squads.items():
            us.sort(key=lambda u: u[0])
            lead, mates = us[0], us[1:]
            if not mates:
                continue
            cx = statistics.mean(u[1] for u in mates)
            cy = statistics.mean(u[2] for u in mates)
            near = min(((u[1] - lead[1]) ** 2 + (u[2] - lead[2]) ** 2) ** 0.5 for u in mates)
            coh.append({'t': t, 'uid': lead[0], 'def': defenders(t), 'ahead': lead[2] - cy, 'near': near,
                        'centre': ((cx - lead[1]) ** 2 + (cy - lead[2]) ** 2) ** 0.5, 'sees': bool(lead[14]),
                        'exposed': lead[12] < 2, 'hit': any(t - dt < h <= t for h in hits.get(lead[0], [])),
                        'killed': t - dt < deaths.get(lead[0], -1) <= t})
    stall = stalls(ticks, evts, times, defenders)
    return {'strides': strides, 'defending': defending, 'stall': stall, 'ends': ends, 'stands': stands, 'refused': refused, 'refused_late': refused_late,
            'coh': coh, 'dt': dt, 'setoffs': setoffs, 'doing': doing}


def summarise(rows):
    xs = [x['after'] for x in rows if x['after']]
    if not xs:
        return '– | | | | | | | '

    def m(k):
        return statistics.mean(x[k] for x in xs)
    ah = [x['ahead'] for x in xs if x['ahead'] is not None]
    return (f"{len(xs)} | {sum(x['hit'] for x in xs)} | {sum(x['killed'] for x in xs)} | {m('exposed'):.2f} | "
            f"{m('sees'):.2f} | {m('moved'):.2f} | {m('gain'):.1f} | {statistics.mean(ah) if ah else float('nan'):.1f}")


def main():
    global STAND, AFTER
    args = sys.argv[1:]
    while args[:1] in (['--stand'], ['--after']):
        if args[0] == '--stand':
            STAND = float(args[1])
        else:
            AFTER = float(args[1])
        args = args[2:]
    by = collections.defaultdict(lambda: {'strides': [], 'ends': collections.Counter(), 'stands': [], 'missions': 0,
                                          'refused': collections.Counter(), 'refused_late': collections.Counter(),
                                          'coh': [], 'dt': 0.5, 'setoffs': [], 'defending': 0, 'stall': collections.Counter(),
                                          'doing': collections.defaultdict(lambda: [0.0, 0, 0, 0.0])})
    for d in args:
        for log in sorted(Path(d).glob('*-s*.log')):
            m = mission(log)
            agg = by[log.name.split('-')[0]]
            agg['strides'] += m['strides']
            agg['ends'].update(m['ends'])
            agg['defending'] += m['defending']
            agg['stall'].update(m['stall'])
            agg['refused'].update(m['refused'])
            agg['refused_late'].update(m['refused_late'])
            agg['coh'] += m['coh']
            agg['dt'] = m['dt']
            agg['stands'] += m['stands']
            agg['setoffs'] += m['setoffs']
            for k, v in m['doing'].items():
                for i in range(4):
                    agg['doing'][k][i] += v[i]
            agg['missions'] += 1
    print('## Strides under the alarm, by role and phase of the fight\n')
    print('| Build | Missions | Strides | Leader | Follower | 13+ defenders | 7-12 | 3-6 | 0-2 | 0-30 s | 30-90 s | 90+ s | Ends |')
    print('| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | --- |')
    for b, a in sorted(by.items()):
        s = a['strides']

        def c(f):
            return sum(1 for x in s if f(x))
        print(f"| {b} | {a['missions']} | {len(s)} | {c(lambda x: x['role'] == 'leader')} | {c(lambda x: x['role'] == 'follower')} | "
              + ' | '.join(str(c(lambda x, k=k: bucket(x['def']) == k)) for k in ('13+', '7-12', '3-6', '0-2')) + ' | '
              + ' | '.join(str(c(lambda x, k=k: window(x['t']) == k)) for k in ('0-30', '30-90', '90+'))
              + f" | {dict(a['ends'])} |")
    print('\n## Long stands under the alarm that did not lead to a stride: first reason (all / with 6 or fewer defenders)\n')
    for b, a in sorted(by.items()):
        if a['refused']:
            print(f"- {b}: " + ', '.join(f"{k} {v}/{a['refused_late'][k]}" for k, v in a['refused'].most_common()))
    if any(a['defending'] for a in by.values()):
        print('\nDefenders are left out of every table. Their strides: '
              + ', '.join(f"{b} {a['defending']}" for b, a in sorted(by.items())) + '.')
    print('\n## What held a leader during his stalls of 10 s or more, seconds per mission\n')
    print('The first that applies to each sample; "a round close by" is approximate.\n')
    whats = ['fired in the last 3 s', 'sees an enemy himself', 'over 25 m ahead of his squad', 'a round close by in the last 6 s', 'none of these']
    print('| Build | Defenders | ' + ' | '.join(whats) + ' | All |')
    print('| --- | --- | ' + '---: | ' * (len(whats) + 1))
    for b, a in sorted(by.items()):
        for when in ('all', '6 or fewer'):
            v = [a['stall'][(w, when)] / max(a['missions'], 1) for w in whats]
            print(f"| {b} | {when} | " + ' | '.join(f'{x:.1f}' for x in v) + f' | {sum(v):.1f} |')
    print('\n## Target Arma still kept for the soldier at the stride\n')
    for b, a in sorted(by.items()):
        if a['strides']:
            print(f"- {b}: " + ', '.join(f"{k} {v}" for k, v in collections.Counter(x['held'] for x in a['strides']).most_common()))
    print('\n## Cohesion: each squad leader against the centre of his living followers, every sample\n')
    print('Seconds per mission. "Ahead" is along the attack. While 50 m or more ahead: hits on him and deaths, '
          'and the share of that time he had his own sight of an enemy or was exposed to the threat.\n')
    print('| Build | Phase | Leader-s per mission | Median ahead, m | Median to nearest man, m | Median to centre, m | '
          's 25 m+ ahead | s 50 m+ ahead | s 100 m+ ahead | Hits while 50 m+ | Deaths while 50 m+ | Own sight while 50 m+ | Exposed while 50 m+ |')
    print('| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |')
    for b, a in sorted(by.items()):
        n, dt = max(a['missions'], 1), a['dt']
        phases = (('all', lambda c: True), ('0-30 s', lambda c: c['t'] < 30), ('30-90 s', lambda c: 30 <= c['t'] < 90),
                  ('90+ s', lambda c: c['t'] >= 90), ('6 or fewer defenders', lambda c: c['def'] <= 6))
        for name, f in phases:
            cs = [c for c in a['coh'] if f(c)]
            if not cs:
                continue
            far = [c for c in cs if c['ahead'] >= 50]
            share = lambda k: (sum(c[k] for c in far) / len(far)) if far else float('nan')
            print(f"| {b} | {name} | {len(cs) * dt / n:.0f} | {statistics.median(c['ahead'] for c in cs):.1f} | "
                  f"{statistics.median(c['near'] for c in cs):.1f} | {statistics.median(c['centre'] for c in cs):.1f} | "
                  f"{sum(c['ahead'] >= 25 for c in cs) * dt / n:.1f} | {len(far) * dt / n:.1f} | "
                  f"{sum(c['ahead'] >= 100 for c in cs) * dt / n:.1f} | {sum(c['hit'] for c in far)} | "
                  f"{sum(c['killed'] for c in far)} | {share('sees'):.2f} | {share('exposed'):.2f} |")
    print(f"\n## The {AFTER:g} s after a stride, after a leader's long stand ({STAND:g} s still on MOVE, no task), and after Arma's own set-off\n")
    print('| Build | Moment | Defenders | n | Hit | Killed | Exposed share | Own sight share | Moving share | Gain, m | Ahead of squad median, m |')
    print('| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |')
    for b, a in sorted(by.items()):
        held = [('stride, ' + h, [x for x in a['strides'] if x['held'] == h]) for h in ('none', 'assigned', 'attack')]
        for name, rows in [('stride', a['strides'])] + held + [('long stand', a['stands']), ('set-off', a['setoffs'])]:
            if not rows:
                continue
            print(f"| {b} | {name} | all | {summarise(rows)} |")
            late = [x for x in rows if x['def'] <= 6]
            if late:
                print(f"| {b} | {name} | 6 or fewer | {summarise(late)} |")
    print(f"\n## The squad in the {AFTER:g} s after the same moments\n")
    print('Followers alive at both ends. "In a hold" is a recorded bCombat cover hold.\n')
    print('| Build | Moment | Defenders | n | Followers | Moving share | Gain, m | In a hold at the start | Of those, out of it at the end | In a hold at the end |')
    print('| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |')
    for b, a in sorted(by.items()):
        for name, rows in (('stride', a['strides']), ('long stand', a['stands']), ('set-off', a['setoffs'])):
            for when, some in (('all', rows), ('6 or fewer', [x for x in rows if x['def'] <= 6])):
                xs = [x['after'] for x in some if x['after'] and x['after']['crew']]
                if not xs:
                    continue
                crew = sum(x['crew'] for x in xs)
                w = lambda k: sum(x[k] * x['crew'] for x in xs) / crew
                print(f"| {b} | {name} | {when} | {len(xs)} | {crew} | {w('crew_moving'):.2f} | {w('crew_gain'):.1f} | "
                      f"{sum(x['crew_held'] for x in xs)} | {sum(x['crew_released'] for x in xs)} | {sum(x['crew_held_end'] for x in xs)} |")
    print('\n## Walks: from the moment to his next stop of 2 s or more\n')
    print('| Build | Moment | n | Never set off within 10 s | Median walk, m | 90th pct, m |')
    print('| --- | --- | ---: | ---: | ---: | ---: |')
    for b, a in sorted(by.items()):
        for name, rows in (('stride', a['strides']), ('set-off', a['setoffs'])):
            w = sorted(x['walk'] for x in rows if x['walk'] is not None)
            if rows:
                print(f"| {b} | {name} | {len(rows)} | {len(rows) - len(w)} | {statistics.median(w) if w else float('nan'):.1f} | "
                      f"{w[int(0.9 * (len(w) - 1))] if w else float('nan'):.1f} |")
    print('\n## Leaders over the whole fight, by what they were doing\n')
    print('| Build | Doing | Defenders | Leader-s per mission | Hits | Deaths | Hits per 100 s | Exposed share |')
    print('| --- | --- | --- | ---: | ---: | ---: | ---: | ---: |')
    for b, a in sorted(by.items()):
        tot = [0.0, 0, 0, 0.0]
        for (what, when), v in sorted(a['doing'].items()):
            print(f"| {b} | {what} | {when} | {v[0] / max(a['missions'], 1):.0f} | {v[1]} | {v[2]} | {100 * v[1] / v[0]:.2f} | {v[3] / v[0]:.2f} |")
            if when == 'all':
                tot = [x + y for x, y in zip(tot, v)]
        print(f"| {b} | everything | all | {tot[0] / max(a['missions'], 1):.0f} | {tot[1]} | {tot[2]} | {100 * tot[1] / tot[0]:.2f} | {tot[3] / tot[0]:.2f} |")


if __name__ == '__main__':
    main()
