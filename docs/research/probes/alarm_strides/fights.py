"""Strides under the alarm in the 24 against 24 teamfight panel: how often, who, when, and what followed.

Reads the worker logs of a `tools/run_tests.py ab` run of bench_teamfight and writes nothing.

    python3 -I docs/research/probes/alarm_strides/fights.py [--stand S] RUN_DIR [RUN_DIR ...]

Strides are the decision-log entries the teamfight observer copies into BTF_EVT "own" lines: activity "stride",
phase "planning" (reason leader or follower, then "assigned" or "attack" when Arma still kept such a target for him) and "walking" (reason path, timeout or fire), trigger "alarm". Once per
long stand that did not lead to one, phase "refused" names the first reason. Only a build with alarm strides logs them. For both builds the reader also takes the moments a leader had stood on MOVE
without a bCombat task for 20 s (a "long stand", the moment the stride rule looks for) and follows the next 10 s.

It also measures cohesion in both builds: each leader's lead over the centre of his living followers, his nearest man, and
what happens to him while he is 50 m or more ahead.

Tick tuple (teamfight_observer.sqf): 0 uid, 1 x, 2 y, 4 speed, 7 command (1 MOVE), 8 task (0 none),
11 alive, 12 torso points screened from the threat, 14 personal sight. Attackers are uid 0-23 in three squads of
eight and travel +y; the leader is the lowest living uid of a squad, as in the baseline recount.
"""
import collections
import json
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
        return {
            'hit': any(t0 < h <= t0 + AFTER for h in hits.get(uid, [])),
            'killed': t0 < deaths.get(uid, -1) <= t0 + AFTER,
            'exposed': sum(1 for u in later if u[12] < 2) / len(later),
            'sees': sum(1 for u in later if u[14]) / len(later),
            'gain': later[-1][2] - base[2],
            'moved': sum(1 for u in later if u[4] >= 0.8) / len(later),
            'ahead': later[-1][2] - statistics.median(u[2] for u in mates) if mates else None,
        }

    strides = []
    for e in evts:
        if e[1] == 'own' and e[3][0] == 'stride' and e[3][1] == 'planning':
            role, _, held = e[3][3].partition(' ')
            strides.append({'t': e[0], 'uid': e[2], 'role': role, 'held': held or 'none', 'trig': e[3][2], 'def': defenders(e[0]),
                            'after': follow(e[2], e[0])})
    ends = collections.Counter(e[3][3] for e in evts if e[1] == 'own' and e[3][0] == 'stride' and e[3][1] == 'walking')
    refused = collections.Counter(e[3][3] for e in evts if e[1] == 'own' and e[3][0] == 'stride' and e[3][1] == 'refused')
    refused_late = collections.Counter(e[3][3] for e in evts if e[1] == 'own' and e[3][0] == 'stride'
                                       and e[3][1] == 'refused' and defenders(e[0]) <= 6)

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
    return {'strides': strides, 'ends': ends, 'stands': stands, 'refused': refused, 'refused_late': refused_late,
            'coh': coh, 'dt': dt}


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
    global STAND
    args = sys.argv[1:]
    if args[:1] == ['--stand']:
        STAND, args = float(args[1]), args[2:]
    by = collections.defaultdict(lambda: {'strides': [], 'ends': collections.Counter(), 'stands': [], 'missions': 0,
                                          'refused': collections.Counter(), 'refused_late': collections.Counter(),
                                          'coh': [], 'dt': 0.5})
    for d in args:
        for log in sorted(Path(d).glob('*-s*.log')):
            m = mission(log)
            agg = by[log.name.split('-')[0]]
            agg['strides'] += m['strides']
            agg['ends'].update(m['ends'])
            agg['refused'].update(m['refused'])
            agg['refused_late'].update(m['refused_late'])
            agg['coh'] += m['coh']
            agg['dt'] = m['dt']
            agg['stands'] += m['stands']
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
    print(f"\n## The 10 s after a stride, and after a leader's long stand ({STAND:g} s still on MOVE, no task)\n")
    print('| Build | Moment | Defenders | n | Hit | Killed | Exposed share | Own sight share | Moving share | Gain, m | Ahead of squad median, m |')
    print('| --- | --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |')
    for b, a in sorted(by.items()):
        held = [('stride, ' + h, [x for x in a['strides'] if x['held'] == h]) for h in ('none', 'assigned', 'attack')]
        for name, rows in [('stride', a['strides'])] + held + [('long stand', a['stands'])]:
            if not rows:
                continue
            print(f"| {b} | {name} | all | {summarise(rows)} |")
            late = [x for x in rows if x['def'] <= 6]
            if late:
                print(f"| {b} | {name} | 6 or fewer | {summarise(late)} |")


if __name__ == '__main__':
    main()
