"""Summarize duties and events. One row per assignment, episode or mission, never a poll as a replicate."""
from collections import defaultdict
import csv
import json
from pathlib import Path
import statistics
import sys

from journal import CUT, N, Mission, check, distance
from launch import digest, harness, inputs


def key(m, i):
    return dict(run=m.run, case=m.case, control=int(m.control), opening=int(m.opening), rep=m.rep, i=i)


def first(seq, predicate):
    return next((e for e in seq if predicate(e)), None)


def seconds(polls, start, end, test):
    return sum(max(0, min(end,b.t) - max(start,a.t)) for a,b in zip(polls,polls[1:])
               if a.t < end and b.t > start and test(a))


def mask(js):
    return "".join(map(str,sorted(js))) or "-"


def counts(polls, start, end):
    return dict(screen=seconds(polls,start,end,lambda e:e.screens),
                sight=seconds(polls,start,end,lambda e:e.sees),
                joint=seconds(polls,start,end,lambda e:e.useful),
                allScreen=seconds(polls,start,end,lambda e:len(e.screens)==3),
                stillOpen=seconds(polls,start,end,lambda e:e.state.speed<.5 and
                                  any(v.mask&7==0 and v.other&7==0 for v in e.views)))


def use(m, seq):
    """Simultaneous screening and a fresh view to that same opponent or confirmed impact at issue."""
    joint = [e for e in seq if e.kind == "poll" and e.useful]
    shots = [e for e in seq if e.kind == "shot" and m.impacts(e)]
    linked = [e for e in shots if m.impacts(e) & e.screens]
    different = [e for e in shots if e.screens and not (m.impacts(e) & e.screens)]
    return dict(everSeen=any(e.kind=="poll" and e.sees for e in seq), jointPolls=len(joint),
                linked=len(shots), linkedScreen=len(linked), linkedOther=len(different),
                screenedTarget=mask(set().union(*(m.impacts(e) & e.screens for e in linked))))


def movement(m, event, limit=CUT):
    """Bound observation before any scheduled replacement order. Keep late cases explicit."""
    t, i, st = event.t, event.i, event.state
    end = min(t+10,limit)
    tr = [e for e in m.tracks[i] if e.index>event.index and e.t<end]
    polls = [e for e in tr if e.kind=="poll"]
    later = first(tr,lambda e:e.kind=="claim")
    moved = first(polls,lambda e:distance(st.pos,e.state.pos)>3)
    action = first(tr,lambda e:e.kind=="shot" and m.impacts(e))
    response = first(tr,lambda e:e.kind=="shot" and m.impacts(e)&e.screens)
    near = m.pressure(i,t,end)
    diff = lambda e:None if e is None else e.t-t
    return dict(follow=end-t, moved=diff(moved), cmdAt3=moved.state.cmd if moved else "",
                nextClaim=diff(later), nextTrigger=later.state.trigger if later else "",
                beforeClaim=moved is not None and (not later or moved.index<later.index),
                nextHit=diff(action), nextScreenedHit=diff(response), nextPressure=diff(near[0] if near else None),
                peak=max((distance(st.pos,e.state.pos) for e in polls), default=0),
                north=polls[-1].state.pos[1]-st.pos[1] if polls else None,
                newHold=diff(first(tr,lambda e:e.phase=="holding")),
                **{"post"+k:v for k,v in counts(m.polls[i],t,end).items()})


def actors(m):
    for i, tr in enumerate(m.tracks):
        p = m.polls[i]
        pre = [e for e in tr if e.t<CUT]
        end = p[-1].state
        origin = p[0].state.pos
        atcut = [e for e in p if e.t<CUT][-1].state
        yield dict(**key(m,i), **counts(p,0,CUT), **use(m,pre),
                   incoming=len(m.pressure(i,0,CUT)), shots=sum(e.kind=="shot" and e.data[1] for e in pre),
                   holds=sum(e.phase=="holding" for e in pre), claims=sum(e.kind=="claim" for e in pre),
                   claimsDuringDuty=sum(e.kind=="claim" and e.t>=CUT for e in tr),
                   requests=sum(e.phase=="requested" for e in pre),
                   halt=sum(e.phase=="requested" and e.data[2]=="halt" for e in pre),
                   attack=seconds(p,0,CUT,lambda e:e.state.cmd.startswith("ATTACK")),
                   moving=seconds(p,0,CUT,lambda e:e.state.speed>=1.5),
                   stop=seconds(p,0,CUT,lambda e:e.state.stop),
                   separated=seconds(p,0,CUT,lambda e:e.state.separation>25),
                   north=atcut.pos[1]-origin[1], maxLeaderGap=max(e.state.separation for e in p if e.t<CUT),
                   maxAnchorGap=max(e.state.gap for e in p if e.t<CUT and e.state.own) if any(e.state.own for e in p if e.t<CUT) else None,
                   endClaim=end.own, endStop=end.stop, endCmd=end.cmd, endForm=end.form, endFl=end.fl,
                   endGap=end.separation, endSlot=distance(end.pos,end.slot) if end.slot else None,
                   endPlan=end.plan[0][:2], private=m.private.i==i)


def planned(state, point):
    return state.plan[1]=="LEADER PLANNED" and distance(state.plan[0],point)<.25


def duty(m):
    leader = m.polls[0]
    north, turn, personal = m.start.data[1:4]
    person = m.private.i
    s = m.private.state
    lp = [p for p in m.tracks[0] if p.index<m.turn.index and p.state][-1]
    followers = [i for i in range(1,N) if i!=person]
    p = m.polls[person]
    last = leader[-1].state
    gain = lambda s,t,x:distance(s.pos,x)-distance(t.pos,x)
    pt = [e for e in p if e.t>=m.private.t and e.t<m.turn.t]
    turnPolls = [e for e in leader if e.t>=m.turn.t]
    def latency(seq,t,cond):
        a = first(seq,cond)
        return a.t-t if a else None
    def followed(i):
        q = m.polls[i]
        before = [e for e in q if e.t<m.turn.t][-1].state
        end = q[-1].state
        return (planned(last,turn) and end.form==end.fl==0 and not end.own and gain(before,end,turn)>10)
    before = lp.state
    oldMoves = [e for e in m.tracks[0] if e.phase=="released" and e.data[3]=="doMove prior move"]
    oldBefore = [e for e in oldMoves if e.index<m.turn.index]
    oldAfter = [e for e in oldMoves if e.index>m.turn.index]
    status = [p for p in leader if p.t<CUT]
    return dict(**key(m,person), allNoWaypoint=all(p.state.wp>=p.state.count for p in status),
                allRoute=all(p.state.wp<p.state.count and p.state.wtype=="MOVE" for p in status),
                oldLP=any(planned(p.state,north) for p in leader if p.t<5),
                beforeTime=lp.t, priorBefore=oldBefore[-1].t if oldBefore else None,
                priorAfter=oldAfter[0].t if oldAfter else None, oldWP=before.wp, oldCount=before.count, beforeCmd=before.cmd, beforeHold=before.stop,
                beforeClaim=before.own, prior=before.prior, prePlan=before.plan[0][:2],
                firstTurnLP=latency(turnPolls,m.turn.t,lambda e:planned(e.state,turn)),
                finalLP=planned(last,turn), finalOld=planned(last,north), finalWP=last.wp, finalCount=last.count,
                finalPlan=last.plan[0][:2], turnGain=gain(before,last,turn),
                afterWithdrawal=gain([e for e in leader if e.t<m.gone.t][-1].state,last,turn),
                leaderHold=last.stop, following=sum(map(followed,followers)),
                privateHold=s.stop, privateCmd=s.cmd,
                clearPrivate=latency(pt,m.private.t,lambda e:not e.state.own),
                firstPrivateLP=latency(pt,m.private.t,lambda e:planned(e.state,personal)),
                privateGain=gain(s,pt[-1].state,personal), finalPrivateLP=planned(p[-1].state,personal),
                finalPrivateGain=gain(s,p[-1].state,personal),
                privateClaim=p[-1].state.own, endingClaims=sum(p[-1].state.own for p in m.polls),
                maxGap=m.maxgap, medianCost=statistics.median(e.data[1] for e in m.ticks if e.t<CUT),
                maxCost=max(e.data[1] for e in m.ticks if e.t<CUT))


def holds(m):
    for i, tr in enumerate(m.tracks):
        pre = [e for e in tr if e.t<CUT]
        for k, start in enumerate(e for e in pre if e.phase=="holding"):
            last = first(pre,lambda e:e.index>start.index and (e.phase=="released" or e.kind=="claim"))
            finish = last.t if last else CUT
            between = [e for e in pre if start.index<=e.index and (not last or e.index<last.index)]
            polls = [e for e in between if e.kind=="poll"]
            owned = [e for e in polls if e.state.stop]
            displaced = first(owned,lambda e:distance(start.state.pos,e.state.pos)>3)
            reason = last.data[4] if last and last.phase=="released" else ("claim" if last else "cutoff")
            observed = last or between[-1]
            contact = start.state.threat
            gap = start.state.gap
            short = [e for e in between if e.t>=finish-3]
            hits = [e for e in short if e.kind=="shot" and m.impacts(e)]
            recent = [e for e in short if e.kind=="poll" and e.useful]
            shared = set().union(*(e.useful for e in recent),*(e.screens&m.impacts(e) for e in hits))
            new = first(pre,lambda e:e.index>start.index and e.phase=="requested")
            request = new if new and last and new.index<last.index else None
            target = last.state if last else None
            joint = observed.useful if last else set()
            after = movement(m,last) if last else {}
            yield dict(**key(m,i), no=k, at=start.t, end=finish, duration=finish-start.t,
                       trigger=start.data[2], reason=reason, issue=last.data[3] if last and last.phase else "",
                       claimAfterRequest=request.t if request else None, threat=contact, holdPolls=len(owned),
                       whileOwnedPeak=max((distance(start.state.pos,e.state.pos) for e in owned), default=None),
                       whileOwnedCross=displaced.t if displaced else None,
                       whileOwnedCmd=displaced.state.cmd if displaced else "",
                       minimum=min((p.state.level for p in owned),default=None),
                       recovery=seconds(m.polls[i],start.t,finish,lambda p:p.state.stop and p.state.level>25),
                       weapons=sum(e.kind=="shot" and e.data[1] for e in between),
                       originalSeen=any(contact in p.sees for p in polls), originalScreen=any(contact in p.screens for p in polls),
                       arrivalView=mask(start.sees), arrivalScreens=mask(start.screens),
                       atScreen=mask(observed.screens) if last else "", atView=mask(observed.sees) if last else "",
                       atJoint=mask(joint), recentJoint=len(recent), recentHit=len(hits),
                       recentSameShot=sum(bool(e.screens&m.impacts(e)) for e in hits),
                       recentScreenedHit=sum(bool(e.screens) for e in hits),
                       stillJoint=mask(shared&joint), beginPressure=start.state.level, beginPose=start.state.pose,
                       suppression=target.level if last else None, quietAge=target.age if last else None,
                       deadline=start.state.deadline, pose=target.pose if last else "", cmd=target.cmd if last else "",
                       gap0=gap, gap=target.gap if last else None, prior=target.prior if last else None,
                       anchor=start.state.anchor, anchorMoved=target.gap-gap if last and gap>=0 else None,
                       mode=target.plan[1] if last else "", leaderGap=target.separation if last else None,
                       **use(m,between), **counts(m.polls[i],start.t,finish), **after)

def requests(m):
    """Separate a request from the later movement claim, first issue and movement."""
    for i, tr in enumerate(m.tracks):
        pre = [e for e in tr if e.t<CUT]
        for r in (e for e in pre if e.phase=="requested"):
            newer = first(pre,lambda e:e.index>r.index and e.phase=="requested")
            window = [e for e in pre if e.index>r.index and (not newer or e.index<newer.index)]
            claim = first(window,lambda e:e.kind=="claim")
            started = first(window,lambda e:e.phase=="moving")
            arrival = first(window,lambda e:e.phase in ("holding","arrived"))
            admission = first(window,lambda e:e.kind=="admit")
            prior = [e for e in pre if e.index<r.index]
            choice = first(reversed(prior),lambda e:e.kind=="choice" and r.t==e.t)
            held = first(reversed(prior),lambda e:e.kind=="held" and r.t==e.t)
            lastExit = first(reversed(prior),lambda e:e.phase=="released")
            outcome = first(window,lambda e:e.kind=="outcome" and e.t==r.t)
            if r.data[2] == "halt":
                choice = held = outcome = None
            data = choice.data if choice else None
            contact = admission.data[2] if admission else -1
            touched = (choice or r)
            s = touched.state
            last = [e for e in prior if r.t-e.t<=3 and e.state and distance(e.state.pos,s.pos)<1.5]
            shots = [e for e in last if e.kind=="shot" and m.impacts(e)]
            seenHere = [e for e in last if e.kind=="poll" and e.useful]
            yield dict(**key(m,i),at=r.t,trigger=r.data[2],stop=s.stop,cmd=s.cmd,pose=s.pose,
                       task=s.task,source=data[2] if data else "",shooter=data[1] if data else None,
                       contact=contact,available=data[6] if data else None,
                       search=data[8] if data else "",choice=data[9] if data else "",
                       pressure=data[4] if data else None, moving=data[11] if data else None,
                       canDuck=data[12] if data else None, scores=data[10] if data else None,
                       stay=any(x[0]=="stay" for x in data[10]) if data else None,
                       rays=held.data[0] if held else None, outcome=outcome.data if outcome else None,
                       admitted=admission.data[0] if admission else None,
                       displaced=admission.data[1] if admission else None, claim=claim.t if claim else None,
                       method=started.data[3] if started else "", arrival=arrival.t if arrival else None,
                       active=mask(touched.sees),screen=mask(touched.screens), joint=mask(touched.useful),
                       current=contact in touched.useful,protected=contact in touched.screens,
                       recentJoint=len(seenHere),priorJoint=any(contact in e.useful for e in seenHere),
                       recentHit=len(shots),sameHit=sum(contact in m.impacts(e) for e in shots),
                       screenedHit=sum(contact in m.impacts(e)&e.screens for e in shots),
                       afterRelease=r.t-lastExit.t if lastExit else None,
                       exitCause=lastExit.data[4] if lastExit else "",**movement(m,touched))


def openings(m):
    """First stationary fresh, screened view of one opponent sustained into a second poll per actor."""
    for i, polls in enumerate(m.polls):
        for a,b in zip(polls,polls[1:]):
            focus = a.useful & b.useful
            if not focus or b.t>=CUT or any(e.state.speed>=.5 or e.state.moving or e.state.hop for e in (a,b)):
                continue
            tr = [e for e in m.tracks[i] if b.index<e.index and e.t<min(CUT,b.t+10)]
            move = first(tr,lambda e:e.kind=="poll" and distance(e.state.pos,b.state.pos)>3)
            stop = move or (tr[-1] if tr else b)
            before = [e for e in tr if e.index<=stop.index]
            change = first(before,lambda e:e.kind=="claim" or e.phase=="released")
            request = first(before,lambda e:e.phase=="requested")
            after = first(before,lambda e:e.kind in ("unstuck","refresh"))
            status = "stay"
            if move:
                status = "no claim"
                if change:
                    status = change.state.trigger if change.kind=="claim" else change.data[4]
                elif b.state.stop or move.state.own:
                    status = "still owned"
                elif after:
                    status = after.kind
            distanceAt = lambda e:distance(e.state.pos,b.state.pos)
            hits = [e for e in before if e.kind=="shot" and m.impacts(e) and distanceAt(e)<1.5]
            yield dict(**key(m,i),at=b.t,targets=mask(focus),owned=b.state.own,stop=b.state.stop,cmd=b.state.cmd,
                       mode=b.state.plan[1],pose=b.state.pose,task=b.state.task,status=status,
                       releaseOrClaim=change.t if change else None, requested=request.data[2] if request else "",
                       attack=any(e.kind=="poll" and e.state.cmd.startswith("ATTACK") for e in before),
                       other=any(e.kind=="poll" and (e.state.sidestep or e.state.overwatch or (e.state.pursuit and e.state.pursuit[0] in ("chase","investigate","follow chase"))) for e in before),
                       nearHit=len(hits), nearScreened=sum(bool(focus&m.impacts(e)&e.screens) for e in hits),
                       **movement(m,b))
            break


def switches(m):
    """Consecutive primary events per opponent. Require switched attack target and linked near pass or hit on both."""
    for shooter in range(3):
        fired = [e for e in m.events if e.kind=="enemy" and e.t<CUT and e.i==shooter and e.data[1]]
        for a,b in zip(fired,fired[1:]):
            i,j = a.data[2], b.data[2]
            if i<0 or j<0 or i==j or b.t-a.t>6:
                continue
            def confirmed(e):
                n = e.data[0]
                return any(p.i==e.data[2] and 0<=p.t-e.t<1 for group in (m.hits,m.near) for p in group.get(n,()))
            if not (confirmed(a) and confirmed(b)):
                continue
            p = [e for e in m.polls[i] if e.index<b.index][-1]
            seq = [e for e in m.tracks[i] if b.index<e.index and e.t<min(CUT,b.t+8)]
            move = first(seq,lambda e:e.kind=="poll" and distance(e.state.pos,p.state.pos)>3)
            change = first(seq,lambda e:e.phase=="released" or e.kind=="claim")
            yield dict(**key(m,i),shooter=shooter,fromShot=a.t,at=b.t,to=j,
                       age=b.t-p.t,occupied=p.state.stop,cmd=p.state.cmd,screen=mask(p.screens),view=mask(p.sees),
                       protected=shooter in p.screens,joint=mask(p.useful),follow=min(CUT-b.t,8),
                       moved=move.t if move else None,change=change.t if change else None,
                       pressure=len(m.pressure(i,b.t+1,min(b.t+8,CUT))),**use(m,seq))


def returns(m):
    """Classify saved personal points by their earliest observed history, never from waypoint absence."""
    north, turn, personal, zero = m.start.data[1:5]
    for i, tr in enumerate(m.tracks):
        for r in tr:
            if r.phase!="released" or not r.state.prior:
                continue
            prior = r.state.prior
            history = [e for e in tr if e.index<r.index]
            capture = [e for e in history if e.kind=="claim" and e.data[2] and distance(prior,e.data[2])<.25]
            check(capture,"prior without claim")
            entry = first(history,lambda e:e.state and planned(e.state,prior))
            tag = entry.state.pursuit if entry else []
            marker = tag[1]-zero if tag else None
            scout = first(history,lambda e:e.kind=="owner" and e.data[:2]==["scout","moving"] and
                          marker is not None and abs(e.t-marker)<.01)
            expired = first(history,lambda e:scout and e.index>scout.index and e.kind=="owner"
                            and e.data[:2]==["scout","released"])
            source = "unknown"
            if m.case!="free" and distance(prior,north)<.25:
                source = "route" if m.case=="route" else "group"
            elif r.t>=m.private.t and m.private.i==i and distance(prior,personal)<.25:
                source = "private"
            elif r.t>=m.turn.t and distance(prior,turn)<.25:
                source = "new group" if m.case=="script" else "new route"
            elif tag and -.01 <= entry.t-marker <= .4 and entry.index<=capture[0].index:
                if tag[0]=="chase":
                    source = "chase"
                if tag[0]=="investigate" and scout:
                    source = "scout"
            nxt = first(tr,lambda e:e.index>r.index and e.kind=="claim")
            future = [e for e in tr if e.index>r.index and (not nxt or e.index<nxt.index) and e.kind=="poll"]
            issued = first(future,lambda e:planned(e.state,prior))
            yield dict(**key(m,i),at=r.t,phase="fight" if r.t<CUT else "later",source=source,point=prior[:2],
                       reason=r.data[4],command=r.data[3],shared=capture[-1].data[3],firstClaim=capture[0].t,
                       claims=len(capture),firstPlan=entry.t if entry else None,
                       marker=tag[0] if tag else "",issued=marker,expired=expired.t if expired else None,
                       restored=issued.t if issued else None,nextClaim=nxt.t if nxt else None,
                       after3=any(e.t-r.t<10 and distance(e.state.pos,r.state.pos)>3 for e in future),
                       atTurn=m.turn.t,finalPlan=m.polls[i][-1].state.plan[0][:2])


def cycles(m):
    """Release, actual departure before another claim, pressure, next claim, and actual return."""
    for i,tr in enumerate(m.tracks):
        pre = [e for e in tr if e.t<CUT]
        for r in pre:
            if r.phase!="released":
                continue
            start = first(reversed(pre),lambda e:e.index<r.index and (e.phase in ("holding","released") or e.kind=="claim"))
            if not start or start.phase!="holding":
                continue
            before = [e for e in pre if start.index<=e.index<r.index]
            ahead = [e for e in pre if e.index>r.index and e.t<r.t+10]
            claim = first(ahead,lambda e:e.kind=="claim")
            walk = [e for e in ahead if (not claim or e.index<claim.index) and e.kind=="poll"]
            move = first(walk,lambda e:distance(r.state.pos,e.state.pos)>3)
            pressure = m.pressure(i,r.t,claim.t if claim else min(CUT,r.t+10))
            crossed = [e for e in pressure if move and e.index>move.index]
            renewed = crossed[0] if crossed else None
            finish = first(pre,lambda e:claim and e.index>claim.index and
                           (e.phase in ("holding","arrived","released","abandoned") or e.kind=="claim"))
            landed = finish and finish.phase in ("holding","arrived")
            recent = [e for e in before if e.t>=r.t-3 and e.state and distance(r.state.pos,e.state.pos)<=1.5]
            close = [e for e in recent if e.kind=="poll" and e.state.speed<.5 and e.useful]
            valid = {j for j in r.useful if sum(j in e.useful for e in close)>=2}
            stamp = lambda e:e.t if e else None
            attacks = [e for e in before if e.kind=="shot" and e.data[1]]
            short = [e for e in recent if e.kind=="shot" and m.impacts(e)&e.screens]
            yield dict(**key(m,i),at=r.t,begin=start.t,duration=r.t-start.t,follow=min(10,CUT-r.t),
                       reason=r.data[4],command=r.data[3],prior=r.state.prior,anchor=r.state.anchor,
                       screen=mask(r.screens),active=mask(r.useful),confirmed=mask(valid),
                       recentScreened=len(short),shots=len(attacks),suppression=r.state.level,
                       peak=max((distance(r.state.pos,e.state.pos) for e in walk),default=0),
                       moved=stamp(move),renewed=stamp(renewed),incoming=len(crossed),
                       prePressure=any(move and e.index<move.index for e in pressure),
                       lostAll=any(not e.screens for e in walk),
                       received=any(e.kind=="impact" and move and move.index<e.index and
                                    e.t<min(CUT,r.t+10) and (not claim or e.index<claim.index) and
                                    e.data[1]>=N and e.data[0] in m.shots and m.shots[e.data[0]].data[1] for e in pre),
                       fromEnemy=m.shots[renewed.data[0] if renewed.kind=="impact" else renewed.data[3]].i if renewed else None,
                       nextClaim=stamp(claim),trigger=claim.state.trigger if claim else "",
                       nextStatus=finish.phase or finish.kind if finish else "",
                       nextHold=stamp(finish) if landed else None,
                       distanceBack=distance(r.state.pos,finish.state.pos) if landed else None,
                       threat=r.state.threat, gap=r.state.gap,
                       nextScreen=mask(finish.screens) if landed else "", nextSeen=mask(finish.sees) if landed else "",
                       **use(m,before))


def attacks(m):
    """One interval from each actual claim to the next claim, release or observation boundary."""
    attack = lambda e:e.state and e.state.cmd in ("ATTACK","ATTACKFIRE","ATTACK AND FIRE")
    at = lambda e:e.t if e else None
    for i,tr in enumerate(m.tracks):
        for start in (e for e in tr if e.kind=="claim" and e.t<CUT):
            final = first(tr,lambda e:e.index>start.index and (e.kind=="claim" or e.phase=="released"))
            held = [e for e in tr if e.index>=start.index and (not final or e.index<final.index) and e.t<CUT]
            issue = first(held,lambda e:e.phase=="moving")
            arrival = first(held,lambda e:e.phase=="holding")
            stop = [e for e in held if e.kind=="poll" and e.state.stop]
            stops = [e for e in stop if attack(e)]
            whileHeld = [e for e in stops if arrival and e.index>arrival.index]
            acted = [e for e in held if e.kind=="shot" and attack(e) and e.state.stop and e.data[1]]
            hits = [e for e in acted if e.state.attack in m.impacts(e)]
            moved = first(whileHeld,lambda e:distance(arrival.state.pos,e.state.pos)>3)
            holdHits = [e for e in hits if arrival and e.index>arrival.index]
            release = final if final and final.phase=="released" else None
            threat = arrival.state.threat if arrival else None
            after = [e for e in tr if release and e.index>release.index and e.t<min(release.t+10,m.gone.t)]
            replacement = first(after,lambda e:e.kind=="claim")
            after = [e for e in after if not replacement or e.index<replacement.index]
            prevAttack = first(reversed(tr),lambda e:e.index<start.index and e.kind=="poll" and attack(e))
            yield dict(**key(m,i),at=start.t,claimCmd=start.state.cmd,issue=at(issue),
                       issueCmd=issue.state.cmd if issue else "", method=issue.data[3] if issue else "",
                       attackIssue=any(attack(e) and e.phase=="moving" for e in held),
                       lastAttack=at(prevAttack),arrival=at(arrival),arrivalCmd=arrival.state.cmd if arrival else "",
                       arrivalTarget=arrival.state.attack if arrival else None,
                       threat=threat, attackStopPolls=len(stops), attackHoldPolls=len(whileHeld),
                       personal=sum(e.state.attack in e.sees for e in whileHeld),
                       sameScreen=sum(e.state.attack in e.useful for e in whileHeld),
                       threatMatch=sum(threat==e.state.attack>=0 for e in whileHeld),
                       attackShots=len(acted),attackHits=sum(bool(m.impacts(e)) for e in acted),
                       afterLanding=len(holdHits),sameThreat=sum(e.state.attack==threat for e in holdHits),
                       otherScreen=sum(bool(e.screens) and e.state.attack not in e.screens for e in holdHits),
                       farHits=sum(distance(arrival.state.pos,e.state.pos)>3 for e in holdHits),
                       targetHits=len(hits),screened=sum(e.state.attack in e.screens for e in hits),
                       known=sum(e.state.attack in e.sees for e in hits),holdMovement=at(moved),
                       firstShot=at(acted[0] if acted else None),firstHit=at(hits[0] if hits else None),
                       end=at(final),endKind=(final.phase or final.kind) if final else "cutoff",
                       endCmd=final.state.cmd if final else "",endStop=final.state.stop if final else None,
                       handBack=release.data[3] if release else "",reason=release.data[4] if release else "",
                       afterAttack=at(first(after,lambda e:e.kind=="poll" and attack(e))),
                       afterSame=at(first(after,lambda e:e.kind=="poll" and attack(e) and
                                          e.state.attack==release.state.attack>=0)),
                       afterMovement=at(first(after,lambda e:e.kind=="poll" and distance(e.state.pos,release.state.pos)>3)),
                       afterShot=at(first(after,lambda e:e.kind=="shot" and e.data[1])),
                       afterHit=at(first(after,lambda e:e.kind=="shot" and m.impacts(e))),
                       afterSameHit=at(first(after,lambda e:e.kind=="shot" and release.state.attack in m.impacts(e))),
                       afterSeen=at(first(after,lambda e:e.kind=="poll" and release.state.attack in e.sees)))


def squad(m):
    polls = list(zip(*m.polls))
    rows = []
    for start,end in ((0,10),(10,30),(30,50),(50,CUT)):
        def mean(pred):
            return statistics.mean(sum(bool(pred(e)) for e in ps) for ps in polls if start<=ps[0].t<end)
        shots = [e for e in m.events if e.kind=="shot" and start<=e.t<end and m.impacts(e)]
        rows.append(dict(**key(m,-1),start=start,end=end,active=mean(lambda e:e.sees),
                         screened=mean(lambda e:e.useful),stopped=mean(lambda e:e.state.stop),
                         blindStop=mean(lambda e:e.state.stop and not e.sees),
                         mobile=mean(lambda e:e.state.speed>=1.5),hits=len(shots),
                         actors=len({e.i for e in shots}), screenedHits=sum(bool(m.impacts(e)&e.screens) for e in shots)))
    return rows


def save(folder, name, rows):
    if not rows:
        (folder/f"{name}.csv").write_text("")
        return
    fields = list(dict.fromkeys(k for r in rows for k in r))
    with (folder/f"{name}.csv").open("w",newline="") as out:
        writer = csv.DictWriter(out, fieldnames=fields)
        writer.writeheader()
        for r in rows:
            writer.writerow({k:round(v,4) if isinstance(v,float) else v for k,v in r.items()})


def build(out, folders):
    tables = defaultdict(list)
    seen = set()
    fixtures = set()
    for folder in folders:
        plan = json.loads((folder/"plan.json").read_text())
        check(plan and len(plan)==len({r["run"] for r in plan}), "invalid run IDs")
        overlays = digest(inputs(plan[0].get("no_cover",False)))
        source = harness.artifacts.tree_digest(harness.MISSION_SRC_DIR)
        config = harness.artifacts.file_digest(harness.SERVER_CFG_PATH)
        check(all(r["source"]==source and r["cfg"]==config and r["fixture"]==overlays for r in plan),
              "fixture drift from archived game")
        check({p.stem for p in folder.glob("*.rpt")}=={r["run"] for r in plan},"incomplete batch")
        for spec in plan:
            m = Mission(folder/(spec["run"]+".rpt"))
            check(m.run not in seen, "duplicate mission")
            seen.add(m.run)
            fixtures.add(m.fixture)
            tables["duties"].append(duty(m))
            for reader in (actors,holds,requests,openings,switches,squad,returns,cycles,attacks):
                tables[reader.__name__].extend(reader(m))
    check(len(fixtures)==1, "mixed fixtures")
    out.mkdir(parents=True,exist_ok=True)
    for name, rows in tables.items():
        print(name,len(rows))
        save(out,name,rows)


if __name__=="__main__":
    build(Path(sys.argv[1]), list(map(Path,sys.argv[2:])))
