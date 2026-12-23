"""Leader stall episodes with Arma's alarm and the leader's order from the squad line.

python3 -I episodes_alarm.py RUN_DIR BUILD   (BUILD = base or head)
Also: share of attacker leader seconds after 20 s with the alarm up, split by still on MOVE without a task or not,
and late (six or fewer defenders) versus earlier."""
import sys, math, collections
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
import recount as rc

run = Path(sys.argv[1]); build = sys.argv[2]
tot = collections.Counter()
eps_all = []
for idx, scen, rep in rc.missions_of(run):
    log = run / f'{build}-s{idx}.log'
    ticks = rc.load(log)
    beh = rc.load_behaviour(log)
    if not beh:
        print('no squad line in', log); continue
    times = sorted(ticks)
    open_ = {}
    eps = []
    for t in [x for x in times if x >= 20]:
        frame = ticks[t]
        defenders = sum(1 for v in frame.values() if v[0] >= 24 and v[11])
        late = defenders <= 6
        lead = rc.leaders(frame)
        b = beh.get(t)
        for sq, uid in lead.items():
            u = frame[uid]
            stall = u[4] < 0.3 and u[8] == 0 and u[7] == 1
            if b:
                alarm = b[sq][0] == 3
                order = b[sq][1] == 3
                k = ('late' if late else 'early', 'stillMOVEfree' if stall else 'other')
                tot[k + ('n',)] += 1
                tot[k + ('alarm',)] += alarm
                tot[k + ('order',)] += order
                tot[k + ('record',)] += b[sq][4] == 1
            cond = u[4] < 0.3 and u[8] == 0 and rc.far_destination(u)
            if cond:
                open_.setdefault(sq, (t, uid, u, defenders))
            elif sq in open_:
                eps.append(open_.pop(sq) + (t,))
    for sq, v in open_.items():
        eps.append(v + (times[-1],))
    for s0, uid, u0, d0, s1 in eps:
        if s1 - s0 < 10:
            continue
        secs = [t for t in range(s0, s1) if t in beh]
        sq = uid // 8
        alarm = sum(beh[t][sq][0] == 3 for t in secs)
        order = sum(beh[t][sq][1] == 3 for t in secs)
        rec = sum(beh[t][sq][4] == 1 for t in secs)
        a0 = beh[s0][sq][0] if s0 in beh else None
        eps_all.append((idx, s0, s1, sq, uid, d0, len(secs), alarm, order, rec, a0, u0[6]))
for e in sorted(eps_all):
    idx, s0, s1, sq, uid, d0, n, alarm, order, rec, a0, st = e
    print(f"s{idx}: {s0:3d}-{s1:3d}s squad A{sq+1} uid {uid} defenders {d0} alarm up {alarm}/{n} s, leader ordered COMBAT {order}/{n}, record {rec}/{n}, alarm at start {a0}, state {st}")
n = len(eps_all); secs = sum(e[6] for e in eps_all)
print(f"episodes {n}, seconds {secs}, alarm up {sum(e[7] for e in eps_all)} s, leader ordered COMBAT {sum(e[8] for e in eps_all)} s, record {sum(e[9] for e in eps_all)} s")
print(f"episodes starting with alarm up: {sum(1 for e in eps_all if e[10] == 3)} of {n}; alarm up throughout: {sum(1 for e in eps_all if e[7] == e[6])}; alarm never up: {sum(1 for e in eps_all if e[7] == 0)}")
for ph in ('early', 'late'):
    for kind in ('stillMOVEfree', 'other'):
        k = (ph, kind)
        nn = tot[k + ('n',)]
        if nn:
            print(f"leader seconds {ph:5s} {kind:13s}: n {nn:5d} alarm up {tot[k+('alarm',)]/nn:.2f} leader ordered COMBAT {tot[k+('order',)]/nn:.2f} record {tot[k+('record',)]/nn:.2f}")
