"""Read the actual waypoint, formation plan and physical member trajectory separately."""
from math import dist

from checks import require


def formation(key,seq,rows):
    i = key["id"]
    order, = (r for r in rows if r[:2]==["waypoint",i])
    track = [s for s in rows if s[:2]==["formation",i]]
    require([p.t for p in seq]==[s[2] for s in track],"missing leader")
    require(all(s[10] and s[11] for s in track),"leader lost")
    when = order[2]
    goal = order[3][:2]
    first = next(k for k,p in enumerate(seq) if p.t>=when)
    member = seq[first-1].body.pos
    leader = track[first-1][3]
    slot = track[first-1][4]
    def gain(origin,point):
        return dist(goal,origin[:2])-dist(goal,point[:2])
    def delay(condition):
        return next((p.t-when for s,p in zip(track[first:],seq[first:]) if condition(s,p.body)),None)
    released = [s for s in rows if s[:2]==["owner",i] and s[3][2]=="released"]
    held = [s for s in rows if s[:2]==["owner",i] and s[3][2]=="holding"]
    # Regaining a formation slot can be the slot approaching a stationary member.
    since = None
    centred = None
    for s,p in zip(track[first:],seq[first:],strict=True):
        if (not s[4] or not s[6] or p.body.plan!="FORMATION PLANNED" or
                dist(s[4][:2],p.body.pos[:2])>3):
            since = None
        elif since is None:
            since = p.t
        elif p.t-since>=3:
            centred = p.t-when
            break
    end = seq[-1].body
    result = dict(**key,at=when,waypoint=order[4],
        held=held[0][2] if held else None,released=released[0][2] if released else None,
        why=released[0][3][5] if released else None,claimedBefore=int(seq[first-1].body.claimed),
        observed=delay(lambda s,u:s[9]==order[4] and dist(s[13][:2],goal)<1.5),
        planned=delay(lambda s,u:dist(s[14][:2],goal)<1.5),
        atOrder=member[:2],atEnd=end.pos[:2],
        formationPlan=delay(lambda s,u:u.plan=="FORMATION PLANNED"),
        displaced=delay(lambda s,u:dist(member[:2],u.pos[:2])>=3),
        progress=delay(lambda s,u:gain(member,u.pos)>=3),
        leaderProgress=delay(lambda s,u:gain(leader,s[3])>=3),
        centred=centred,gain=gain(member,end.pos),leadGain=gain(leader,track[-1][3]),
        slotGain=gain(slot,track[-1][4]) if slot and track[-1][4] else None,
        slotGap=dist(end.pos[:2],track[-1][4][:2]) if track[-1][4] else None,
        leaderGap=dist(end.pos[:2],track[-1][3][:2]),sameLeader=int(track[-1][6]),
        claim=int(end.claimed),command=end.cmd,finalPlan=end.plan)
    return result
