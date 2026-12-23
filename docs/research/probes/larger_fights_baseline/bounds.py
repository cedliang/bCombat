"""Bounds of the advance-under-contact prototype in the broken-ground teamfight panel, and the leader's lead.

    python3 -I bounds.py RUN_DIR [RUN_DIR ...] [--list late|all|none]

A bound is a bCombat cover task with the trigger "advance". The observer logs every entry of bCombat's owner log as
`BTF_EVT [t, "own", uid, [activity, phase, trigger, reason]]`, so the count needs nothing that both builds would not
log alike: a build without the prototype simply has none. One bound runs from its "requested" entry to the next
request by the same soldier or the end of the fight. Its landing is the first "holding" or "arrived", else the first
"abandoned", "released" or "departed".

For each bound: who (attacker or defender, leader or follower, the leader being the lowest living uid of the squad),
when (seconds, defenders alive), the run (start to landing, gain toward +y for attackers), the place in the squad
(leader's lead over the mean of the other living members, along the axis) and toward the enemy he perceives
(distance to the tick's perceived point) at the start and at the landing, the landing (screened torso points against
the observer's nearest enemy, whether an enemy had a line of sight), and the next 10 s (still moving or walking on,
in a hold, hit or killed). Hits and kills come from the observer's `hit` and `kill` events.

Also, per mission pair, the leader's lead over his followers on every leader sample after 20 s, all of them and with
six or fewer defenders alive: the mean lead in metres and the share more than 5 m ahead. Descriptive, post hoc.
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

LANDING = ('holding', 'arrived')
ENDING = ('abandoned', 'released', 'departed')


def events(log):
    out = []
    for line in log.read_text(errors='replace').splitlines():
        if '[BTF_EVT] ' not in line:
            continue
        raw = line.split('[BTF_EVT] ', 1)[1]
        raw = raw[:raw.rfind(']') + 1].replace('""', '"')
        try:
            out.append(json.loads(raw))
        except json.JSONDecodeError:
            continue
    return out


def at(ticks, times, t):
    """The frame at or just before t, else the first."""
    best = times[0]
    for x in times:
        if x <= t:
            best = x
        else:
            break
    return best


def after(times, t):
    for x in times:
        if x >= t:
            return x
    return times[-1]


def lead(frame, uid):
    """The leader-or-not's lead along +y over the mean of the other living members of his squad, or None."""
    sq = uid // 8
    others = [v for v in frame.values() if v[0] // 8 == sq and v[0] != uid and v[11]]
    if not others or uid not in frame:
        return None
    return frame[uid][2] - sum(v[2] for v in others) / len(others)


def perceived_m(u):
    p = u[15]
    if not p or max(map(abs, p)) > 2000:
        return None
    return math.dist(u[1:3], p)


def mission_bounds(log, trigger='advance'):
    ticks = rc.load(log)
    times = sorted(ticks)
    evs = events(log)
    hits = collections.defaultdict(list)
    kills = {}
    for e in evs:
        if e[1] == 'hit':
            hits[e[3][0]].append(e[0])
        elif e[1] == 'kill':
            kills.setdefault(e[2], e[0])
    own = [e for e in evs if e[1] == 'own' and e[3][0] == 'cover']
    per_uid = collections.defaultdict(list)
    for e in own:
        per_uid[e[2]].append(e)
    bounds = []
    for uid, es in per_uid.items():
        es.sort(key=lambda e: e[0])
        cur = None
        for e in es:
            trig, phase = e[3][2], e[3][1]
            if phase == 'requested':
                if cur:
                    bounds.append(cur)
                cur = {'uid': uid, 't0': e[0], 'phases': [phase]} if trig == trigger else None
                continue
            if cur is None or trig != trigger:
                continue
            cur['phases'].append(phase)
            if phase in LANDING and 'land' not in cur:
                cur['land'] = e[0]
            if phase in ENDING and 'end' not in cur:
                cur['end'] = e[0]
        if cur:
            bounds.append(cur)
    out = []
    for b in bounds:
        uid = b['uid']
        f0 = ticks[at(ticks, times, b['t0'])]
        u0 = f0.get(uid)
        if not u0:
            continue
        atk = uid < 24
        leaders = rc.leaders(f0)
        is_leader = atk and leaders.get(uid // 8) == uid
        if not atk:
            dlead = {}
            for x, v in f0.items():
                if x >= 24 and v[11]:
                    dlead[x // 8] = min(dlead.get(x // 8, 99), x)
            is_leader = dlead.get(uid // 8) == uid
        defenders = sum(1 for v in f0.values() if v[0] >= 24 and v[11])
        r = {'uid': uid, 'attacker': atk, 'leader': is_leader, 't0': b['t0'], 'defenders': defenders,
             'launched': 'moving' in b['phases'], 'phases': b['phases'], 'lead0': lead(f0, uid) if atk else None,
             'enemy0': perceived_m(u0), 'task0': u0[8], 'cmd0': rc.CMD[u0[7]]}
        tl = b.get('land', b.get('end'))
        if tl is not None and r['launched']:
            fl = ticks[after(times, tl)]
            ul = fl.get(uid)
            if ul and ul[11]:
                r.update({'landed': 'land' in b, 'secs': tl - b['t0'], 'run': math.dist(u0[1:3], ul[1:3]),
                          'gain': (ul[2] - u0[2]) if atk else None, 'lead1': lead(fl, uid) if atk else None,
                          'enemy1': perceived_m(ul), 'screen1': ul[12], 'opp1': ul[13], 'stance1': ul[5]})
                later = [x for x in times if tl < x <= tl + 10]
                if later:
                    un = ticks[later[-1]].get(uid)
                    r['alive10'] = bool(un and un[11])
                    if un and un[11]:
                        r['gain10'] = (un[2] - ul[2]) if atk else None
                        r['moved10'] = any(ticks[x].get(uid, [0] * 17)[4] >= 0.8 for x in later)
                        r['task10'] = un[8]
                        r['cmd10'] = rc.CMD[un[7]]
        r['hit'] = any(b['t0'] <= h <= (tl if tl is not None else b['t0']) + 10 for h in hits.get(uid, []))
        r['killed'] = uid in kills and b['t0'] <= kills[uid] <= (tl if tl is not None else b['t0']) + 10
        out.append(r)
    return out


def leader_leads(log):
    """Leader samples after 20 s: [all leads], [leads with six or fewer defenders]."""
    ticks = rc.load(log)
    every, late = [], []
    for t in sorted(ticks):
        if t < 20:
            continue
        frame = ticks[t]
        defenders = sum(1 for v in frame.values() if v[0] >= 24 and v[11])
        for sq, uid in rc.leaders(frame).items():
            d = lead(frame, uid)
            if d is None:
                continue
            every.append(d)
            if defenders <= 6:
                late.append(d)
    return every, late


def phase_of(defenders):
    return '13+' if defenders >= 13 else '7-12' if defenders >= 7 else '0-6'


def window(t):
    return '0-30' if t < 30 else '30-90' if t < 90 else '90+'


def mean(xs):
    xs = [x for x in xs if x is not None]
    return statistics.fmean(xs) if xs else None


def fmt(v, d=2):
    return 'na' if v is None else f'{v:.{d}f}'


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('runs', nargs='+', type=Path)
    ap.add_argument('--list', choices=('late', 'all', 'none'), default='late')
    ap.add_argument('--trigger', default='advance', help='count cover tasks with this trigger instead (a check of the reader)')
    args = ap.parse_args()
    for run in args.runs:
        pairs = []
        print(f'==== {run.name}')
        allb = {'base': [], 'head': []}
        nmiss = collections.Counter()
        for idx, scen, rep in rc.missions_of(run):
            pair = {}
            for build in ('base', 'head'):
                log = run / f'{build}-s{idx}.log'
                bs = mission_bounds(log, args.trigger)
                for b in bs:
                    b['mission'] = f's{idx}'
                allb[build] += bs
                nmiss[build] += 1
                every, late = leader_leads(log)
                pair[build] = {'bounds': len(bs), 'att_leader_launched': sum(b['attacker'] and b['leader'] and b['launched'] for b in bs),
                               'lead': mean(every), 'ahead5': mean([d > 5 for d in every]) if every else None,
                               'late_lead': mean(late), 'late_ahead5': mean([d > 5 for d in late]) if late else None}
            pairs.append((f's{idx} {scen[-1]}', pair))
        for build in ('base', 'head'):
            bs = allb[build]
            n = nmiss[build]
            print(f'== {build}: {n} missions, {len(bs)} bounds requested, {sum(b["launched"] for b in bs)} launched')
            if not bs:
                continue
            c = collections.Counter()
            for b in bs:
                if not b['launched']:
                    continue
                who = ('attacker' if b['attacker'] else 'defender') + (' leader' if b['leader'] else ' follower')
                c[(who, 'all')] += 1
                c[(who, phase_of(b['defenders']))] += 1
                c[(who, window(b['t0']))] += 1
            for who in ('attacker leader', 'attacker follower', 'defender leader', 'defender follower'):
                row = [c[(who, k)] for k in ('all', '13+', '7-12', '0-6', '0-30', '30-90', '90+')]
                print(f'  {who:17s} launched {row[0]:3d} ({row[0] / n:.1f} a mission)  by defenders alive 13+/7-12/0-6 {row[1]}/{row[2]}/{row[3]}'
                      f'  by time 0-30/30-90/90+ {row[4]}/{row[5]}/{row[6]}')
            ends = collections.Counter(next((p for p in b['phases'] if p in LANDING + ENDING), 'none') for b in bs if b['launched'])
            print('  first outcome after launch:', dict(ends.most_common()))
            for label, sel in (('attacker leaders', lambda b: b['attacker'] and b['leader']),
                               ('attacker followers', lambda b: b['attacker'] and not b['leader']),
                               ('attacker leaders, six or fewer defenders', lambda b: b['attacker'] and b['leader'] and b['defenders'] <= 6)):
                g = [b for b in bs if b['launched'] and sel(b) and 'run' in b]
                if not g:
                    continue
                print(f'  {label}: {len(g)} with a landing frame  run m {fmt(mean([b["run"] for b in g]), 1)}'
                      f'  gain m {fmt(mean([b["gain"] for b in g]), 1)}  seconds {fmt(mean([b["secs"] for b in g]), 1)}'
                      f'  landed (hold or arrival) {fmt(mean([b["landed"] for b in g]))}'
                      f'  lead m start/landing {fmt(mean([b["lead0"] for b in g]), 1)}/{fmt(mean([b["lead1"] for b in g]), 1)}'
                      f'  perceived enemy m start/landing {fmt(mean([b["enemy0"] for b in g]), 0)}/{fmt(mean([b["enemy1"] for b in g]), 0)}'
                      f'  screened 2+ at landing {fmt(mean([b["screen1"] >= 2 for b in g]))}  enemy sight at landing {fmt(mean([b["opp1"] for b in g]))}')
                nx = [b for b in g if b.get('alive10') is not None]
                alive = [b for b in nx if b['alive10']]
                print(f'      next 10 s: alive {sum(b["alive10"] for b in nx)}/{len(nx)}  walked on (>=0.8 m/s) {fmt(mean([b["moved10"] for b in alive]))}'
                      f'  further gain m {fmt(mean([b["gain10"] for b in alive]), 1)}  in a hold {fmt(mean([b["task10"] == 2 for b in alive]))}'
                      f'  on MOVE with no task {fmt(mean([b["task10"] == 0 and b["cmd10"] == "MOVE" for b in alive]))}'
                      f'  hit during or after {sum(b["hit"] for b in g)}  killed {sum(b["killed"] for b in g)}')
            if args.list != 'none':
                print(f'  bounds ({args.list}):')
                for b in sorted(bs, key=lambda b: (b['mission'], b['t0'])):
                    if args.list == 'late' and not (b['attacker'] and b['defenders'] <= 6):
                        continue
                    print(f"    {b['mission']} t {b['t0']:6.1f} uid {b['uid']:2d} {'L' if b['leader'] else 'F'} def {b['defenders']:2d} {b['cmd0']}/task{b['task0']}"
                          f"  {'-'.join(b['phases'])}  run {fmt(b.get('run'), 0)} m gain {fmt(b.get('gain'), 0)} in {fmt(b.get('secs'), 1)} s"
                          f"  lead {fmt(b.get('lead0'), 0)}->{fmt(b.get('lead1'), 0)}  enemy {fmt(b.get('enemy0'), 0)}->{fmt(b.get('enemy1'), 0)}"
                          f"  scr {b.get('screen1', 'na')} opp {b.get('opp1', 'na')}  next: gain {fmt(b.get('gain10'), 0)} moved {b.get('moved10', 'na')}"
                          f" task {b.get('task10', 'na')} {b.get('cmd10', '')} hit {b['hit']} killed {b['killed']}")
        print('== leader lead over followers along the axis, after 20 s, per pair: base / head')
        print(f"  {'pair':10s} {'bounds':>9s} {'lead m':>13s} {'ahead >5 m':>13s} {'late lead m':>13s} {'late ahead >5':>14s}")
        for name, p in pairs:
            b, h = p['base'], p['head']
            print(f"  {name:10s} {b['bounds']:4d}/{h['bounds']:<4d} {fmt(b['lead'], 1):>6s}/{fmt(h['lead'], 1):<6s} {fmt(b['ahead5']):>6s}/{fmt(h['ahead5']):<6s}"
                  f" {fmt(b['late_lead'], 1):>6s}/{fmt(h['late_lead'], 1):<6s} {fmt(b['late_ahead5']):>6s}/{fmt(h['late_ahead5']):<7s}")
        for key, label in (('lead', 'lead m'), ('ahead5', 'more than 5 m ahead'), ('late_lead', 'lead m, six or fewer defenders'),
                           ('late_ahead5', 'more than 5 m ahead, six or fewer defenders')):
            ds = [p['head'][key] - p['base'][key] for _, p in pairs if p['head'][key] is not None and p['base'][key] is not None]
            if ds:
                print(f"  {label:45s} mean delta {statistics.fmean(ds):+.2f}  pairs lower/equal/higher {sum(d < 0 for d in ds)}/{sum(d == 0 for d in ds)}/{sum(d > 0 for d in ds)} of {len(ds)}")


if __name__ == '__main__':
    main()
