"""Timing and physical outcomes missing from the original episode tables."""
from collections import defaultdict
from itertools import pairwise
from statistics import median
from measure import ATTACK, eyes, phase, xy


def details(tables, m, seq):
    _, color, duty, risk, arm = m["params"][1].split("_")
    meta = dict(run=m["run"], arm=arm, color=color, duty=duty)
    mechanics = dict(meta)
    costs = defaultdict(list)
    for r in seq:
        if r.kind == 'cost':
            costs[r.data[0]].append(r.data[1])
    for name, samples in costs.items():
        tables['timing'].append(dict(**meta, kind=name, calls=len(samples), ms=sum(samples),
                                      median=median(samples), maximum=max(samples)))
    for i in range(12):
        track = [r for r in seq if r.st is not None and r.i == i]
        polls = [r for r in track if r.kind == 'poll']
        live = [a for a in polls if a.st.alive]
        tables['motion'].append(dict(**meta,actor=i,animation=polls[0].st.animation,
            static=all(a.st.animation==polls[0].st.animation for a in live),
            farthest=max(xy(polls[0].st.pos,a.st.pos) for a in live),aliveTo=live[-1].t,
            pauses=sum(a.kind=='owner' and a.data[:2]==['attack','paused'] for a in track),
            interrupted=sum(a.kind=='owner' and a.data[:2]==['attack','interrupted'] for a in track),
            endStop=polls[-1].st.cmd=='STOP',endOwned=polls[-1].st.stop))
        stats = defaultdict(float)
        for a, b in pairwise(polls):
            if not a.st.alive or a.t >= 80:
                break
            dt = min(80,b.t)-a.t
            masks, seen = eyes(a)
            if a.st.force == 0.01:
                stats['paused'] += dt
                stats['pausedScreen'] += dt * (a.st.attack >= 0 and masks.get(a.st.attack,0)>=2)
                stats['pausedSeeing'] += dt * bool(seen)
                stats['pausedUnderAttack'] += dt * (a.st.cmd in ATTACK)
            if a.st.stop:
                stats['held'] += dt
                stats['heldJoint'] += dt * any(masks[j]>=2 for j in seen)
                stats['heldFire'] += dt * a.st.task.endswith('_fire')
                stats['heldPeek'] += dt * bool(a.st.peek)
                stats['heldOpenStill'] += dt * (bool(masks) and min(masks.values())==0 and a.st.speed<0.5)
        for name,v in stats.items():
            mechanics[name] = mechanics.get(name,0)+v
        if polls[-1].st.alive:
            for key,v in [('endSlow',polls[-1].st.force==0.01),('endBlue',polls[-1].st.mode=='BLUE'),('unclaimedStop',polls[-1].st.cmd=='STOP' and not polls[-1].st.stop)]:
                mechanics[key] = mechanics.get(key,0)+int(v)
        for index,r in enumerate(track):
            if r.t >= 80:
                break
            if r.kind=='owner' and r.data[0]=='attack':
                later = track[index+1:]
                def first(test):
                    return next((a.t-r.t for a in later if a.st.alive and test(a)),None)
                tables['authority'].append(dict(**meta, actor=i, at=r.t, event=r.data[1], command=r.data[3],
                    reason=r.data[4], mode=r.st.mode, target=r.st.attack, level=r.st.level, speedCap=r.st.force,
                    back=first(lambda a: a.st.cmd in ATTACK), shot=first(lambda a:a.kind=='shot' and a.data[1]),
                    release=first(lambda a:a.kind=='owner' and a.data[:2]==['attack','resumed']),
                    aliveAtEnd=polls[-1].st.alive))
            if r.kind != 'claim':
                continue
            goal = r.data[1]
            # Intent-to-claim, including early replacement and refused movement.
            # Require an actual close body and a screen against every surviving opponent.
            samples = []
            for z in track[index+1:]:
                if z.kind=='claim' or z.t>=min(r.t+15,80) or not z.st.alive:
                    break
                if z.kind=='poll' and xy(z.st.pos,goal)<=2:
                    samples.append(z)
            protected = []
            for a in samples:
                masks,_ = eyes(a)
                if masks and min(masks.values())>=2:
                    protected.append(a)
            tables['landing'].append(dict(**meta,actor=i,at=r.t,initial=r.st.cmd,trigger=r.st.trigger,
                close=samples[0].t-r.t if samples else None,
                protected=protected[0].t-r.t if protected else None))
    tables['service'].append(mechanics)


def withdrawal(rows, m, seq, arm):
    for lane in (r for r in seq if r.kind == 'lane'):
        i = lane.i
        track = [r for r in seq if r.i==i and r.st]
        leave = next(r for r in track if r.kind=='withdraw')
        after = [r for r in track if r.kind=='poll' and leave.t<=r.t<43]
        reopen = [r for r in track if r.kind=='poll' and r.t>=43]
        def view(r):
            return i in eyes(r)[1]
        def first(rs, test, at):
            return next((r.t-at for r in rs if test(r)),None)
        def shot(r):
            return r.kind=='shot' and r.data[1]
        claims = [r for r in track if r.kind=='claim']
        lo = lane.data[0]
        rows.append(dict(build=arm,run=m['run'],slot=lo,actor=i,near=lo<4,metres=18 if lo%2==0 else 8,
                         interrupted=any(r.kind=='owner' and r.data[:2]==['attack','interrupted'] for r in track),
                         pre=claims[0].st.cmd if claims else 'no claim',
                         launched=bool(claims),arrived=any(phase(r) in ['arrived','holding'] for r in track),
                         visit=any(xy(r.st.pos,lane.data[2])<=2 and r.t<leave.t for r in track),
                         hidden=max(after[0].views[i][3:5])<=0.5,blocked=not view(after[0]),
                         sight=first(after,view,leave.t),openSight=first(reopen,view,43),
                         wander=max(xy(r.st.pos,leave.st.pos) for r in after),
                         onAttack=first(after,lambda r:r.st.cmd in ATTACK,leave.t),
                         pause=any(r.st.force==0.01 for r in track),
                         blind=sum(shot(r) and leave.t<=r.t<43 and not view(r) for r in track),
                         seenShots=sum(shot(r) and leave.t<=r.t<43 and view(r) for r in track),
                         openShots=sum(shot(r) and r.t>=43 for r in track)))
