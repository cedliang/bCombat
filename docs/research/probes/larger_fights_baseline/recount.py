"""Recount of attacker stillness in the broken-ground teamfight panel, by how far the fight had got.

Adapted from the coordinator's recount of run ab1-e1a6bc5cdf23 (22 December 2026). The pooled
tables use the same definitions, so the numbers compare with that recount. Added here: any run
directory, several runs at once, a table per mission pair with the direction of each difference,
and the stillness split by squad and by leader and follower.

Reads the worker logs of `tools/run_tests.py ab` runs and writes nothing.

    python3 -I recount.py RUN_DIR [RUN_DIR ...] [--json OUT]

Tick tuple, from teamfight_observer.sqf:
  0 uid, 1 x, 2 y, 3 dir, 4 speed, 5 stance, 6 observer state, 7 command, 8 task,
  9 suppression, 10 damage, 11 alive, 12 screened points, 13 sight opportunity
  (observer truth), 14 personal sight, 15 perceived point, 16 expected destination.
Squad line (BTF_SQBEH, logged from the larger-fights baseline on), per squad: 0 Arma's alarm
(combatBehaviour of the group), 1 the leader's order (combatBehaviour of the leader), 2 living
members ordered COMBAT, 3 living members, 4 whether the hand-back record bcombat_combat_order
exists. Behaviour codes: CARELESS 0, SAFE 1, AWARE 2, COMBAT 3, STEALTH 4, other 5, none -1.
Observer state 6 is "blind stationary": still, screened, no fresh personal sight, no shot in 3 s
and no suppression recovery. Task 0 means no recorded bCombat task or cover hold.
Attackers are uid 0-23 in three squads of eight (A1 assault YELLOW, A2 assault RED, A3 support)
and travel north (+y) in both orientations. The leader is approximated as the lowest living uid
in each squad. Descriptive and post hoc. A mission pair is the unit of replication.
"""
import argparse
import collections
import json
import math
import statistics
from pathlib import Path

CMD = {0: 'none', 1: 'MOVE', 2: 'STOP', 3: 'ATTACK', 4: 'FIRE', 5: 'HIDE', 6: 'HEAL', 7: 'other'}
BUCKETS = ('13+', '7-12', '3-6', '0-2')
SQUADS = ('A1_AssaultL', 'A2_AssaultR', 'A3_Support')
WINDOWS = ('0-30', '30-90', '90+')


def load(log):
    ticks = collections.defaultdict(dict)
    for line in log.read_text(errors='replace').splitlines():
        if '[BTF_TICK] ' not in line:
            continue
        raw = line.split('[BTF_TICK] ', 1)[1]
        t, _, tuples = json.loads(raw[:raw.rfind(']') + 1].replace('""', '"'))
        for u in tuples:
            ticks[t][u[0]] = u
    return ticks


def records(log, tag):
    """Decoded [BTF_<tag>] payloads of one log, in order."""
    mark = f'[BTF_{tag}] '
    for line in log.read_text(errors='replace').splitlines():
        if mark in line:
            raw = line.split(mark, 1)[1]
            yield json.loads(raw[:raw.rfind(']') + 1].replace('""', '"'))


def observer_version(log):
    """What the observer that wrote this log calls itself: 1 before it logged a number, 2 with BTF_LEAD."""
    meta = next(records(log, 'META'), [])
    return meta[7] if len(meta) > 7 else 1


def perf(log):
    """Frame rate of the mission: the harness PERF line (whole test) and the observer's own count (the fight only)."""
    out = {}
    for line in log.read_text(errors='replace').splitlines():
        if '[BCOMBAT_TEST] PERF bench_teamfight' in line:
            for pair in line.split('PERF ', 1)[1].rstrip('"').split()[1:]:
                key, _, value = pair.partition('=')
                if key in ('fps', 'fpsmin', 'ratiomin', 'real', 'sim'):
                    out[key] = float(value)
        elif '[BTF_PERF] ' in line:
            raw = line.split('[BTF_PERF] ', 1)[1]
            d = json.loads(raw[:raw.rfind(']') + 1].replace('""', '"'))
            out.update(sim_wall=d[3], fight_fps=d[4], ft_p95=d[7], ft_max=d[9], obs_ms=d[11])
    return out


def real_leaders(log, ticks):
    """({second: {squad: uid}}, counts) for the attackers. From BTF_LEAD where the observer logs it. Older logs name the
    real leader only in leader-pause events, so it is rebuilt: the squad's first man until he dies, then the last man an
    event named while he lives, else the next one named. A squad whose leader cannot be told is left out of that frame."""
    times = sorted(ticks)
    lead = {t: {} for t in times}
    info = {'source': 'BTF_LEAD', 'frames': 0, 'unknown': 0, 'differs': 0}
    logged = {}
    for r in records(log, 'LEAD'):
        logged[r[0], r[2]] = r[3]
    named = collections.defaultdict(list)
    if not logged:
        info['source'] = 'pause events'
        for e in records(log, 'EVT'):
            if e[1] == 'lpause' and 0 <= e[2] < 24:
                named[e[3][0]].append((e[0], e[2]))
    for squad in range(3):
        for t in times:
            living = [u for u in range(squad * 8, squad * 8 + 8) if u in ticks[t] and ticks[t][u][11]]
            if not living:
                continue
            info['frames'] += 1
            if logged:
                who = logged.get((t, squad))
            else:
                before = [u for at, u in named[squad] if at <= t + 1]
                after = [u for at, u in named[squad] if at > t + 1]
                who = (living[0] if living[0] == squad * 8 or len(living) == 1 else
                       before[-1] if before and before[-1] in living else
                       after[0] if after and after[0] in living else None)
            if who not in living:
                info['unknown'] += 1
                continue
            info['differs'] += who != living[0]
            lead[t][squad] = who
    return lead, info


def load_behaviour(log):
    """[t, [[alarm, leader order, members ordered COMBAT, living, record], ...]] per second, if the observer logged it."""
    rows = {}
    for line in log.read_text(errors='replace').splitlines():
        if '[BTF_SQBEH] ' not in line:
            continue
        raw = line.split('[BTF_SQBEH] ', 1)[1]
        t, squads = json.loads(raw[:raw.rfind(']') + 1])
        rows[t] = squads
    return rows


def behaviour(log):
    """Alarm and order per squad, and the moments an order went back (record gone and fewer ordered COMBAT)."""
    rows = load_behaviour(log)
    if not rows:
        return None
    times = sorted(rows)
    out = {'seconds': len(times), 'squads': []}
    for sq in range(len(rows[times[0]])):
        alive = [t for t in times if rows[t][sq][3] > 0]
        alarm = sum(rows[t][sq][0] == 3 for t in alive)
        order = sum(rows[t][sq][1] == 3 for t in alive)
        held = sum(rows[t][sq][4] == 1 for t in alive)
        returns, drops, lapses = [], [], []
        for a, b in zip(times, times[1:]):
            pa, pb = rows[a][sq], rows[b][sq]
            if pa[4] == 1 and pb[4] == 0 and pb[3] > 0:
                (returns if pb[2] < pa[2] else drops).append(b)
            if pa[0] == 3 and pb[0] not in (3, -1):
                lapses.append(b)
        out['squads'].append({'alive_s': len(alive), 'alarm_s': alarm, 'order_combat_s': order, 'record_s': held,
                              'returns': returns, 'drops': drops, 'alarm_lapses': lapses})
    return out


def bucket(defenders):
    return '0-2' if defenders <= 2 else '3-6' if defenders <= 6 else '7-12' if defenders <= 12 else '13+'


def leaders(frame):
    lead = {}
    for uid, u in frame.items():
        if uid < 24 and u[11]:
            lead[uid // 8] = min(lead.get(uid // 8, 99), uid)
    return lead


def far_destination(u):
    return bool(u[16]) and max(map(abs, u[16])) < 500 and math.dist(u[1:3], u[16]) > 25


def mission(log):
    """Counters for one mission. Every share is over living attacker samples after 20 s."""
    ticks = load(log)
    times = sorted(ticks)
    m = {
        'phase': {k: [0.0, 0.0, 0, 0, 0, 0, 0, 0] for k in BUCKETS},  # fwd m, soldier-s, still, moving, n, free blind, still MOVE no task, still in hold
        'n': 0, 'still': 0, 'still_move_free': 0, 'still_hold': 0, 'free_blind': 0, 'fwd': 0.0, 'sec': 0.0,
        'late_n': 0, 'late_still': 0, 'late_move_free': 0, 'late_hold': 0, 'late_by': collections.Counter(),
        'role': {r: [0, 0, 0] for r in ('leader', 'follower')},  # n, still, still MOVE no task
        'late_role': {r: [0, 0, 0] for r in ('leader', 'follower')},  # the same with six or fewer defenders
        'squad': {s: [0, 0, 0] for s in range(3)},
        'lead90_n': 0, 'lead90_free_still': 0, 'lead90': collections.Counter(), 'fol90_n': 0, 'fol90_free_still': 0,
        'stalls': 0, 'stall_s': 0, 'stalls_all': 0, 'stall_s_all': 0,
        'follow': {'still': [0, 0], 'moving': [0, 0]},
        'first_late': None, 'ticks': len(times), 'last_t': times[-1] if times else None,
        'win': {w: [0, 0, 0, 0] for w in WINDOWS},  # n, moving, still, still MOVE no task
    }
    for a, b in zip(times, times[1:]):
        win = '0-30' if b < 30 else '30-90' if b < 90 else '90+'
        for uid, u in ticks[b].items():
            prev = ticks[a].get(uid)
            if uid >= 24 or not u[11] or not prev or not prev[11]:
                continue
            w = m['win'][win]
            w[0] += 1
            w[1] += u[4] >= 0.8
            w[2] += u[4] < 0.3
            w[3] += u[4] < 0.3 and u[7] == 1 and u[8] == 0
        if a < 20:
            continue
        defenders = sum(1 for u in ticks[b].values() if u[0] >= 24 and u[11])
        key = bucket(defenders)
        if key in ('3-6', '0-2') and m['first_late'] is None:
            m['first_late'] = b
        lead = leaders(ticks[b])
        for uid, u in ticks[b].items():
            prev = ticks[a].get(uid)
            if uid >= 24 or not u[11] or not prev or not prev[11]:
                continue
            still = u[4] < 0.3
            move_free = still and u[7] == 1 and u[8] == 0
            hold = still and u[8] == 2
            g = m['phase'][key]
            g[0] += u[2] - prev[2]
            g[1] += b - a
            g[2] += still
            g[3] += u[4] >= 0.8
            g[4] += 1
            g[5] += u[6] == 6 and u[8] == 0
            g[6] += move_free
            g[7] += hold
            m['n'] += 1
            m['still'] += still
            m['still_move_free'] += move_free
            m['still_hold'] += hold
            m['free_blind'] += u[6] == 6 and u[8] == 0
            m['fwd'] += u[2] - prev[2]
            m['sec'] += b - a
            role = 'leader' if lead.get(uid // 8) == uid else 'follower'
            for tally in (m['role'][role], m['squad'][uid // 8]):
                tally[0] += 1
                tally[1] += still
                tally[2] += move_free
            if key in ('3-6', '0-2'):
                tally = m['late_role'][role]
                tally[0] += 1
                tally[1] += still
                tally[2] += move_free
                m['late_n'] += 1
                m['late_still'] += still
                m['late_move_free'] += move_free
                m['late_hold'] += hold
                if still:
                    m['late_by'][(CMD[u[7]], u[8])] += 1
    # Leaders: whole fight after 20 s for episodes, and after 90 s as in the original recount.
    for since, prefix in ((20, '_all'), (90, '')):
        run = {}
        last = [t for t in times if t >= since]
        for t in last:
            for squad, uid in leaders(ticks[t]).items():
                u = ticks[t][uid]
                still = u[4] < 0.3
                if since == 90:
                    m['lead90_n'] += 1
                    m['lead90'][('still' if still else 'moving', CMD[u[7]], u[8])] += 1
                    m['lead90_free_still'] += still and u[7] == 1 and u[8] == 0
                    for other, f in ticks[t].items():
                        if other < 24 and f[11] and other // 8 == squad and other != uid:
                            tally = m['follow']['still' if still else 'moving']
                            tally[0] += f[4] >= 0.8
                            tally[1] += 1
                            m['fol90_n'] += 1
                            m['fol90_free_still'] += f[4] < 0.3 and f[7] == 1 and f[8] == 0
                if still and u[8] == 0 and far_destination(u):
                    run.setdefault(squad, t)
                elif squad in run:
                    start = run.pop(squad)
                    if t - start >= 10:
                        m['stalls' + prefix] += 1
                        m['stall_s' + prefix] += t - start
        for start in run.values():
            if last and last[-1] - start >= 10:
                m['stalls' + prefix] += 1
                m['stall_s' + prefix] += last[-1] - start
    return m


def share(num, den):
    return num / den if den else None


MEASURES = (
    ('still', 'Standing still (<0.3 m/s)', lambda m: share(m['still'], m['n'])),
    ('still_move_free', 'Still on MOVE without a task', lambda m: share(m['still_move_free'], m['n'])),
    ('still_hold', 'Still in a recorded cover hold', lambda m: share(m['still_hold'], m['n'])),
    ('free_blind', 'Blind, still and without a task', lambda m: share(m['free_blind'], m['n'])),
    ('fwd_speed', 'Forward speed, m/s', lambda m: share(m['fwd'], m['sec'])),
    ('late_still', 'Still, six or fewer defenders alive', lambda m: share(m['late_still'], m['late_n'])),
    ('late_move_free', 'Still on MOVE without a task, six or fewer defenders', lambda m: share(m['late_move_free'], m['late_n'])),
    ('leader_still_free', 'Leader still on MOVE without a task', lambda m: share(m['role']['leader'][2], m['role']['leader'][0])),
    ('follower_still_free', 'Follower still on MOVE without a task', lambda m: share(m['role']['follower'][2], m['role']['follower'][0])),
    ('lead90_free_still', 'Leader still on MOVE without a task, after 90 s', lambda m: share(m['lead90_free_still'], m['lead90_n'])),
    ('fol90_free_still', 'Follower still on MOVE without a task, after 90 s', lambda m: share(m['fol90_free_still'], m['fol90_n'])),
    ('stall_s_all', 'Leader stall seconds (free, still >=10 s, destination >25 m)', lambda m: float(m['stall_s_all'])),
    ('a1_still_free', 'A1 assault YELLOW still on MOVE without a task', lambda m: share(m['squad'][0][2], m['squad'][0][0])),
    ('a2_still_free', 'A2 assault RED still on MOVE without a task', lambda m: share(m['squad'][1][2], m['squad'][1][0])),
    ('a3_still_free', 'A3 support still on MOVE without a task', lambda m: share(m['squad'][2][2], m['squad'][2][0])),
    ('late_leader_free', 'Leader still on MOVE without a task, six or fewer defenders', lambda m: share(m['late_role']['leader'][2], m['late_role']['leader'][0])),
    ('late_follower_free', 'Follower still on MOVE without a task, six or fewer defenders', lambda m: share(m['late_role']['follower'][2], m['late_role']['follower'][0])),
    ('first_late', 'Time six or fewer defenders were left, s', lambda m: m['first_late']),
    ('moving_0_30', 'Moving (>=0.8 m/s), first 30 s', lambda m: share(m['win']['0-30'][1], m['win']['0-30'][0])),
    ('moving_90', 'Moving (>=0.8 m/s), after 90 s', lambda m: share(m['win']['90+'][1], m['win']['90+'][0])),
    ('free_still_90', 'Still on MOVE without a task, after 90 s', lambda m: share(m['win']['90+'][3], m['win']['90+'][0])),
)


def pooled(ms, out):
    phase = {k: [0.0] * 8 for k in BUCKETS}
    agg = collections.Counter()
    late_by = collections.Counter()
    lead90 = collections.Counter()
    role = {r: [0, 0, 0] for r in ('leader', 'follower')}
    late_role = {r: [0, 0, 0] for r in ('leader', 'follower')}
    follow = {'still': [0, 0], 'moving': [0, 0]}
    for m in ms:
        for k in BUCKETS:
            for i, v in enumerate(m['phase'][k]):
                phase[k][i] += v
        for k in ('n', 'still', 'still_move_free', 'still_hold', 'free_blind', 'late_n', 'late_still',
                  'late_move_free', 'late_hold', 'lead90_n', 'stalls', 'stall_s', 'stalls_all', 'stall_s_all'):
            agg[k] += m[k]
        late_by.update(m['late_by'])
        lead90.update(m['lead90'])
        for r in role:
            for i in range(3):
                role[r][i] += m['role'][r][i]
                late_role[r][i] += m['late_role'][r][i]
        for k in follow:
            for i in range(2):
                follow[k][i] += m['follow'][k][i]
    win = {w: [0, 0, 0, 0] for w in WINDOWS}
    for m in ms:
        for w in WINDOWS:
            for i in range(4):
                win[w][i] += m['win'][w][i]
    out('  by time: ' + '  '.join(f'{w} s moving {v[1] / v[0]:.3f} still {v[2] / v[0]:.3f} still MOVE no task {v[3] / v[0]:.3f}'
                                  for w, v in win.items() if v[0]))
    for k in BUCKETS:
        g = phase[k]
        if g[4]:
            out(f'  defenders alive {k:5s} soldier-s {g[1]:6.0f}  forward m/s {g[0] / g[1]:.3f}  still {g[2] / g[4]:.2f}  '
                f'moving {g[3] / g[4]:.2f}  free blind {g[5] / g[4]:.3f}  still MOVE no task {g[6] / g[4]:.3f}  '
                f'still in hold {g[7] / g[4]:.3f}')
    out(f"  overall: still {agg['still'] / agg['n']:.3f}  still MOVE no task {agg['still_move_free'] / agg['n']:.3f}  "
        f"still in hold {agg['still_hold'] / agg['n']:.3f}  free blind {agg['free_blind'] / agg['n']:.4f}")
    if agg['late_n']:
        out(f"  six or fewer defenders: samples {agg['late_n']}  still {agg['late_still'] / agg['late_n']:.3f}  "
            f"still MOVE no task {agg['late_move_free'] / agg['late_n']:.3f}  still in hold {agg['late_hold'] / agg['late_n']:.3f}")
        out('  stationary share with at most six defenders alive, by command and task: '
            + str([(k, round(v / agg['late_n'], 3)) for k, v in late_by.most_common(5)]))
    for r in role:
        n, still, free = role[r]
        ln, lstill, lfree = late_role[r]
        out(f'  {r}s: samples {n}  still {still / n:.3f}  still MOVE no task {free / n:.3f}'
            + (f'  | six or fewer defenders: samples {ln}  still {lstill / ln:.3f}  still MOVE no task {lfree / ln:.3f}' if ln else ''))
    if agg['lead90_n']:
        out('  leaders after 90 s: ' + str([(k, round(v / agg['lead90_n'], 3)) for k, v in lead90.most_common(5)]))
    out(f"  leader free and still for 10 s or more with the destination over 25 m away: after 90 s {agg['stalls']} episodes, "
        f"{agg['stall_s']} s; after 20 s {agg['stalls_all']} episodes, {agg['stall_s_all']} s")
    if follow['still'][1] and follow['moving'][1]:
        out(f"  followers moving while the leader is still / moving (after 90 s): {follow['still'][0] / follow['still'][1]:.3f} "
            f"{follow['moving'][0] / follow['moving'][1]:.3f}")
    return phase


def missions_of(run):
    plan = json.loads((run / 'plan.json').read_text())
    for idx, mapping in enumerate(plan, 1):
        (key, rep), = mapping.items()
        yield idx, key.split('/', 1)[1], rep


def fmt(v, digits=3):
    return 'na' if v is None else f'{v:.{digits}f}'


def main():
    ap = argparse.ArgumentParser(description=__doc__.split('\n\n')[0])
    ap.add_argument('runs', nargs='+', type=Path)
    ap.add_argument('--json', type=Path, help='Write per-mission measures as JSON.')
    args = ap.parse_args()
    lines = []
    out = lines.append
    data = {'base': [], 'head': []}
    pairs = []
    for run in args.runs:
        for idx, scenario, rep in missions_of(run):
            row = {'run': run.name, 'pair': idx, 'scenario': scenario, 'rep': rep}
            for build in ('base', 'head'):
                m = mission(run / f'{build}-s{idx}.log')
                data[build].append(m)
                row[build] = {k: f(m) for k, _, f in MEASURES}
                row[build]['ticks'] = m['ticks']
            pairs.append(row)
    beh = {'base': [], 'head': []}
    for run in args.runs:
        for idx, scenario, rep in missions_of(run):
            for build in ('base', 'head'):
                b = behaviour(run / f'{build}-s{idx}.log')
                if b is not None:
                    beh[build].append((f"{run.name[-6:]}:s{idx}:{scenario[-1]}:r{rep}", b))
    phases = {}
    for build in ('base', 'head'):
        out(f'== {build} ({len(data[build])} missions)')
        phases[build] = pooled(data[build], out)
    # Phase mix: base rates at head mix and head rates at base mix, for the free blind share.
    for meas, idx in (('free blind', 5), ('still MOVE no task', 6)):
        rate = {b: {k: phases[b][k][idx] / phases[b][k][4] for k in BUCKETS if phases[b][k][4]} for b in phases}
        weight = {b: {k: phases[b][k][4] for k in BUCKETS} for b in phases}
        obs = {b: sum(phases[b][k][idx] for k in BUCKETS) / sum(weight[b].values()) for b in phases}
        if set(rate['head']) >= set(k for k in BUCKETS if weight['base'][k]):
            mix = sum(rate['head'][k] * weight['base'][k] for k in rate['base']) / sum(weight['base'].values())
            out(f"== {meas} share: base {obs['base']:.4f} head {obs['head']:.4f} head rates at the base phase mix {mix:.4f}")
    out('')
    out('== per mission pair: base / head / head - base')
    header = 'pair'.ljust(34) + ''.join(k[:14].rjust(16) for k, _, _ in MEASURES[:8])
    out(header)
    for p in pairs:
        cells = []
        for k, _, _ in MEASURES[:8]:
            b, h = p['base'][k], p['head'][k]
            cells.append((f'{fmt(b, 2)}/{fmt(h, 2)}').rjust(16))
        out(f"{p['run'][-6:]}:s{p['pair']}:{p['scenario'][-1]}:r{p['rep']}".ljust(34) + ''.join(cells))
    out('')
    out('== direction across pairs (head - base): mean, median, pairs lower / equal / higher')
    for k, label, _ in MEASURES:
        deltas = [p['head'][k] - p['base'][k] for p in pairs if p['head'][k] is not None and p['base'][k] is not None]
        if not deltas:
            continue
        lo = sum(d < 0 for d in deltas)
        eq = sum(d == 0 for d in deltas)
        hi = sum(d > 0 for d in deltas)
        base_mean = statistics.mean(p['base'][k] for p in pairs if p['base'][k] is not None)
        head_mean = statistics.mean(p['head'][k] for p in pairs if p['head'][k] is not None)
        out(f'  {label[:62]:62s} base {base_mean:7.3f} head {head_mean:7.3f}  delta {statistics.mean(deltas):+7.3f} '
            f'median {statistics.median(deltas):+7.3f}  {lo}/{eq}/{hi} of {len(deltas)}')
    if beh['base'] or beh['head']:
        out('')
        out('== squad alarm and orders (observer squad line): share of living-squad seconds, attackers then defenders')
        for build in ('base', 'head'):
            for side, sqs in (('attackers', range(0, 3)), ('defenders', range(3, 6))):
                alive = sum(b['squads'][q]['alive_s'] for _, b in beh[build] for q in sqs)
                if not alive:
                    continue
                alarm = sum(b['squads'][q]['alarm_s'] for _, b in beh[build] for q in sqs)
                order = sum(b['squads'][q]['order_combat_s'] for _, b in beh[build] for q in sqs)
                held = sum(b['squads'][q]['record_s'] for _, b in beh[build] for q in sqs)
                returns = [(name, q, t) for name, b in beh[build] for q in sqs for t in b['squads'][q]['returns']]
                drops = [(name, q, t) for name, b in beh[build] for q in sqs for t in b['squads'][q]['drops']]
                lapses = sum(len(b['squads'][q]['alarm_lapses']) for _, b in beh[build] for q in sqs)
                out(f'  {build} {side}: missions {len(beh[build])}  alarm up {alarm / alive:.3f}  leader ordered COMBAT {order / alive:.3f}  '
                    f'hand-back record held {held / alive:.3f}  alarm lapses {lapses}  orders given back {len(returns)}  records dropped {len(drops)}')
                if returns:
                    out('    given back (mission, squad, s): ' + str(returns))
    print('\n'.join(lines))
    if args.json:
        args.json.write_text(json.dumps(pairs, indent=1) + '\n')


if __name__ == '__main__':
    main()
