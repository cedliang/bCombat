"""Separate a requested point from an actual landing and from the next order."""
from math import dist


def delta(p, goal):
    return dist(p[:2],goal[:2])


def stamp(seq, test, t):
    return next((p.t-t for p in seq if p.t>=t and test(p)),None)


def progress(seq, target, when):
    polls = [p for p in seq if p.t>=when]
    if not polls:
        return None,None,None,None
    d0 = delta(polls[0].body.pos,target)
    plan = stamp(polls,lambda p:p.body.cmd=="MOVE" and len(p.body.dest)==3 and
                 p.body.plan=="LEADER PLANNED" and delta(p.body.dest,target)<1.5,when)
    gain = stamp(polls,lambda p:d0-delta(p.body.pos,target)>=3,when)
    visit = stamp(polls,lambda p:delta(p.body.pos,target)<1.5,when)
    return plan,gain,visit,delta(polls[-1].body.pos,target)


def travel(key,plan,seq,events,shots,rows):
    from readout import continuous, sight
    wanted = plan[2]
    start = seq[0].body.pos
    owner = [s for s in events if s[0]=="owner"]
    first = next((s for s in owner if s[3][2]=="requested"),None)
    activity = owner[owner.index(first)+1:] if first else []
    next_request = next((i for i,s in enumerate(activity) if s[3][2]=="requested"),len(activity))
    activity = activity[:next_request]
    issue = next((s for s in activity if s[3][2]=="moving"),None)
    outcome = next((s for s in activity if s[3][2] in ("holding","arrived","abandoned")),None)
    hold = outcome if outcome and outcome[3][2]=="holding" else None
    release = next((s for s in activity if s[3][2]=="released"),None)
    order = next((s for s in rows if s[:2]==["order",key["id"]]),None)
    stages = {s[1]:s[2] for s in rows if s[0]=="change"}
    judged = first[5] if first and first[5] and plan[4]!="walk" else wanted
    length = delta(start,judged)
    direct = [(x-y)/length for x,y in zip(judged,start)] if length>.001 else [0,0]
    lim = 1.25 if key["light"] else .25
    departed = stamp(seq,lambda p:p.t<22 and delta(p.body.pos,start)>.4,0)
    first_leg = [p for p in seq if departed is not None and departed<=p.t<12]
    stop = next((group[0] for group in continuous(first_leg,lambda p:p.body.speed<.3,lim)
                 if group[-1].t-group[0].t>=.49),None)
    label = outcome[3][2] if outcome else None
    sample = next((p for p in seq if p.t>=12),None)
    def errors(pos):
        if not pos:
            return [None]*3
        dx,dy = pos[0]-judged[0], pos[1]-judged[1]
        return [delta(pos,judged),dx*direct[0]+dy*direct[1],dx*direct[1]-dy*direct[0]]
    err,along,across = errors(hold[4] if hold else None)
    final,forward,sideways = errors(sample.body.pos if sample else None)
    dest = order[3] if order else None
    response = progress(seq,dest,order[2]) if dest else [None]*4
    admitted = [s[2] for s in rows if s[0] in ("admission","select") and s[1]==key["id"]]
    offer = next((s for s in rows if s[:2]==["offer",key["id"]]),None)
    first_t = first[2] if first else None
    pre = [s for s in shots if first and s["hitAt"] is not None and s["hitAt"]<first_t]
    logged = [e for e in events if e[0]=="initiative" and e[6]=="shift"]
    opening = [p for p in seq if p.t<2.5]
    result = dict(**key,assigned=wanted,goal=judged,departure=departed,
                  admission=admitted[0] if admitted else None,
                  veto=offer[2] if offer else None,predicted=offer[5] if offer and not offer[2] else None,
                  start=start[:2],request=first_t,trigger=first[3][3] if first else None,
                  priorHits=len(pre) if first else None,priorScreen=int(screen_raw(first[6])) if first and first[6] else None,
                  earlyDisplacement=max(delta(p.body.pos,start) for p in opening),
                  earlyError=delta(opening[-1].body.pos,wanted),earlyXY=opening[-1].body.pos[:2],
                  shift=logged[0][2] if logged else None,lastXY=seq[-1].body.pos[:2],
                  firstStop=stop.t if stop else None,stopXY=stop.body.pos[:2] if stop else None,
                  firstMethod=issue[3][4] if issue else None, outcome=label,
                  reason=outcome[3][5] if outcome else None, held=hold[2] if hold else None,
                  holdXY=hold[4][:2] if hold else None,holdError=err,along=along,across=across,
                  holdScreen=int(screen_raw(hold[6])) if hold and hold[6] else None,
                  at12=sample.body.pos[:2] if sample else None,pose12=sample.body.stance if sample else None,
                  error12=final,along12=forward,across12=sideways,
                  drift=delta(sample.body.pos,hold[4]) if sample and hold and hold[2]<sample.t else None,
                  release=release[2] if release else None,why=release[3][5] if release else None,
                  order=order[2] if order else None,claimedAtOrder=int(order[5]) if order else None,
                  plan=response[0],gain3=response[1],visit=response[2],endDistance=response[3],
                  finalCmd=seq[-1].body.cmd,finalClaim=int(seq[-1].body.claimed))
    result["afterEnd"] = sum(s["at"]>=stages["gone"] for s in shots) if "gone" in stages else None
    for phase in ("away","back","gone","reopen","adjust","return"):
        t = stages.get(phase)
        stop = min((s for s in stages.values() if t is not None and s>t), default=seq[-1].t)
        later = [p for p in seq if t is not None and t<=p.t<stop]
        result[phase+"Update"] = stamp(later,lambda p:p.view and sight(p.view) and p.view.seen>t,t) if phase!="gone" else None
        result[phase+"Hit"] = next((s["at"]-t for s in shots if t is not None and
                                      t<=s["at"]<stop and s["matched"]),None)
        result[phase+"Claim"] = int(later[0].body.claimed) if later else None
        result[phase+"Release"] = stamp(later,lambda p:not p.body.claimed,t) if later and later[0].body.claimed else None
    trial = [s for s in rows if s[:2]==["adjust",key["id"]]]
    for j,phase in enumerate(("adjust","return")):
        pulse = trial[j] if len(trial)>j else None
        result[phase+"Issued"] = int(not pulse[5]) if pulse else None
        result[phase+"Veto"] = pulse[5] if pulse else None
        result[phase+"Path"] = int(pulse[9]) if pulse else None
        result[phase+"Reposition"] = int(pulse[10]) if pulse else None
    for name,ref in (("adjust","return"),("return","gone")):
        t = stages.get(name)
        if t is not None:
            cutoff = stages.get(ref,stages.get("order"))
            mark = [p for p in seq if t<=p.t<cutoff and p.t>t+.9]
        else:
            mark = []
        before = [p for p in seq if p.t<stages.get("adjust",0)]
        start_point = before[-1].body.pos if before else None
        result[name+"Root"] = delta(mark[-1].body.pos,start_point) if mark else None
        result[name+"Pose"] = mark[-1].body.anim if mark else None
        result[name+"Peak"] = max((delta(p.body.pos,start_point) for p in mark),default=None)
    return result


def screen_raw(data):
    return data[0] & 7 == 7
