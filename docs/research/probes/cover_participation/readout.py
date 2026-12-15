"""Quantify joint state and event sequences in the current-build missions."""
import argparse
from collections import defaultdict, namedtuple
import csv
from pathlib import Path
from statistics import mean

from checks import read, require

State = namedtuple("State", "pos speed stance anim heading cmd order tag peek task moving claimed hopping "
                  "pressure path move cover fire groupMode unitMode forced plan dest ready shift initiative local alive")
View = namedtuple("View", "wall other eye aim group personal seen danger error fix offset knows "
                 "assigned attack source eyes upper estimate pose")
Poll = namedtuple("Poll", "t body view owned", defaults=[False])


def in_order(rows, actor):
    """Owner changes only count once observed. Several events can share a simulation time."""
    holding = False
    for s in rows:
        if s[1]!=actor:
            continue
        if s[0]=="owner":
            stage = s[3][2]
            if stage in ("holding","requested","released","abandoned","arrived"):
                holding = stage=="holding"
        yield s,holding


def samples(rows, i):
    return [Poll(s[2], State(*s[3]), View(*s[4]) if s[4] else None, holding)
            for s,holding in in_order(rows,i) if s[0]=="poll"]


def screen(v):
    return v.wall & 7 == 7


def fresh(v):
    return v.fix and v.offset <= 2


def sight(v):
    return fresh(v) and max(v.eye,v.aim) > .5


def spans(seq, begin, end, gap=.25):
    """Left sample to next, clipped. Never bridge a lost block of samples."""
    for i, p in enumerate(seq):
        a = max(begin,p.t)
        b = min(end,seq[i+1].t if i+1<len(seq) else end)
        if b>a and b-p.t<=gap:
            yield a,b,p


def continuous(seq, condition, gap=.25):
    active = []
    for p in seq:
        if active and (not condition(p) or p.t-active[-1].t>gap):
            yield active
            active = []
        if condition(p):
            active.append(p)
    if active:
        yield active


def gaps(track, events, a, b, limit):
    """Complement of corroborated sight and verified responses, unknowns break the span."""
    cuts = sorted(t for t in events if a<=t<b)
    edges = []
    for l,r,p in spans(track,a,b,limit):
        if p.view and not sight(p.view):
            if edges and edges[-1][1]==l:
                edges[-1][1] = r
            else:
                edges.append([l,r])
    for l,r in edges:
        times = [l,*(t for t in cuts if l<t<r),r]
        yield from zip(times,times[1:])


def evidence_times(shots, events):
    """A corroborated event can fall between polls, even if a shot misses."""
    for s in shots:
        if s["matched"] or s["seen"]:
            yield s["at"]
    for e in events:
        if e[0]=="owner" and e[6] and sight(View(*e[6])):
            yield e[2]


def timing(track, predicate):
    return next((p.t for p in track if predicate(p)),None)


def actions(key, events, light):
    """Count a projectile once even when the engine reports several parts."""
    hits = defaultdict(list)
    for s in events:
        if s[0]=="impact" and s[3] and s[4]>0 and s[5]:
            hits[s[4]].append(s[2])
    for s,holding in in_order(events,key["id"]):
        if s[0]!="shot" or s[3] or s[5]!="primary":
            continue
        v = View(*s[6]) if s[6] else None
        require(not light or v is None, "unexpected shot observer")
        ts = hits.get(s[4],[])
        yield dict(**key,at=s[2],serial=s[4],matched=int(bool(ts)),hitAt=min(ts) if ts else None,
                   callbacks=len(ts),screen=int(screen(v)) if v else None,seen=int(sight(v)) if v else None,
                   identified=int(v.assigned or v.attack) if v else None,mask=v.wall if v else None,
                   x=s[7][0],y=s[7][1],cmd=s[8],stance=s[9],task=s[10],claim=int(s[11]),
                   holding=int(holding and s[11] and s[8]=="STOP") if not light else None)


def window(key, seq, shots, events, phase, a, b, limit):
    sample = [p for p in seq if a<=p.t<b]
    covered = list(spans(seq,a,b,limit))

    def seconds(fn):
        return sum(r-l for l,r,p in covered if p.view and fn(p.body,p.view))

    first = next((seg[0].t for seg in continuous(sample, lambda p:p.view and screen(p.view),limit)
                  if seg[-1].t-seg[0].t>=.999),None)
    own = [s for s in shots if a<=s["at"]<b]
    confirmed = [s for s in own if s["matched"]]
    observed = [s for s in own if s["seen"] and s["identified"]]
    blind = list(gaps(seq,evidence_times(own,events),a,b,limit))
    now = lambda p: p.view and sight(p.view)
    later = timing(sample,lambda p:now(p) and p.view.seen>=a)
    held = lambda u:u.claimed and not u.moving and u.cmd=="STOP"
    blue = lambda u:u.groupMode=="BLUE" or u.unitMode=="BLUE"
    checks = [e for e in events if e[0]=="initiative" and a<=e[2]<b]
    attempts = [e for e in checks if e[4]!=e[5]]
    outcome = dict(**key,phase=phase,begin=a,until=b,available=seconds(lambda u,v:True),
        missing=b-a-sum(r-l for l,r,_ in covered),
        firstSample=timing(sample,lambda p:p.view and screen(p.view)),
        firstSecond=first,sustained=int(first is not None),firstSeen=timing(sample,now),firstUpdate=later,
        screen=seconds(lambda u,v:screen(v)), partial=seconds(lambda u,v:(v.wall&7).bit_count()==2),
        torsoOpen=seconds(lambda u,v:(v.wall|v.other)&7==0),stillOpen=seconds(lambda u,v:(v.wall|v.other)&7==0 and u.speed<.3),
        stillScreen=seconds(lambda u,v:screen(v) and u.speed<.3),
        shoulders=seconds(lambda u,v:screen(v) and v.wall&192==192),
        eyeBlocked=seconds(lambda u,v:v.wall&8),legacy=seconds(lambda u,v:v.wall&16),
        floor=seconds(lambda u,v:v.wall&32),other=seconds(lambda u,v:v.other),
        fix=seconds(lambda u,v:v.fix),fresh=seconds(lambda u,v:fresh(v)),
        screenFresh=seconds(lambda u,v:screen(v) and fresh(v)),
        screenEye=seconds(lambda u,v:screen(v) and not v.wall&8),
        behind=seconds(lambda u,v:v.fix and v.wall&8 and max(v.eye,v.aim)<=.5),
        corroborated=seconds(lambda u,v:sight(v)),
        joint=seconds(lambda u,v:screen(v) and sight(v)),
        joint2=seconds(lambda u,v:(v.wall&7).bit_count()>=2 and sight(v)),
        jointShoulders=seconds(lambda u,v:v.wall&199==199 and sight(v)),
        jointHalf=sum(r-l for l,r,p in covered if p.view and screen(p.view) and sight(p.view)
                              and p.t-p.view.seen<=.501),
        legacySight=seconds(lambda u,v:v.wall&16 and sight(v)),
        gap=max((r-l for l,r in blind),default=0),
        unfinished=int(any(r==b for l,r in blind)),
        move=seconds(lambda u,v:u.moving),hold=seconds(lambda u,v:held(u)),
        confirmedHold=sum(r-l for l,r,p in covered if p.view and held(p.body) and p.owned)
                      if not key["light"] else None,
        heldStill=seconds(lambda u,v:held(u) and u.speed<.3),
        heldScreen=seconds(lambda u,v:held(u) and screen(v)),
        two=seconds(lambda u,v:(v.wall&7).bit_count()>=2),
        shifted=seconds(lambda u,v:u.anim.startswith("aadj")),
        heldJoint=seconds(lambda u,v:held(u) and screen(v) and sight(v)),
        canShift=seconds(lambda u,v:u.shift),holdShift=seconds(lambda u,v:held(u) and u.shift),
        checks=len(checks) if not key["light"] else None,
        tries=len(attempts) if not key["light"] else None,
        blank=sum(s[6]=="" for s in attempts) if not key["light"] else None,
        shifts=sum(s[6]=="shift" for s in attempts) if not key["light"] else None,
        crouch=seconds(lambda u,v:u.stance=="CROUCH"),stand=seconds(lambda u,v:u.stance=="STAND"),
        prone=seconds(lambda u,v:u.stance=="PRONE"),peek=seconds(lambda u,v:u.peek),
        peekTask=seconds(lambda u,v:u.task=="bcombat_fnc_task_peek"),
        busy=seconds(lambda u,v:bool(u.task)),
        heldBusy=seconds(lambda u,v:held(u) and bool(u.task)),
        heldIdle=seconds(lambda u,v:held(u) and not u.task and u.speed<.3),
        rising=seconds(lambda u,v:held(u) and u.stance=="STAND" and u.peek),
        pressured=seconds(lambda u,v:u.pressure>0),
        fireTask=seconds(lambda u,v:u.task=="bcombat_fnc_task_fire"),
        fireLocked=seconds(lambda u,v:blue(u) or not u.fire),
        near=sum(s[0]=="near" and not s[3] and a<=s[2]<b for s in events),
        opposing=sum(s[0]=="shot" and s[3] and a<=s[2]<b for s in events),
        received=len({s[4] for s in events if s[0]=="impact" and not s[3] and s[5] and s[4]>0 and a<=s[2]<b}),
        unmatched=sum(s[0]=="impact" and (s[4]<=0 or not s[5]) and a<=s[2]<b for s in events),
        firstPartial=timing(sample,lambda p:p.view and (p.view.wall&7).bit_count()>=2),
        fired=len(own),hits=len(confirmed),firstShot=own[0]["at"] if own else None,
        firstHitShot=confirmed[0]["at"] if confirmed else None,
        used=int(bool(confirmed)))
    light = key["light"]
    for k,val in dict(aimed=len(observed),shelterShots=sum(s["screen"]==1 for s in own),
                      shelteredAimed=sum(s["screen"]==1 for s in observed),
                      shelteredHits=sum(s["screen"]==1 for s in confirmed),
                      twoHits=sum(s["mask"] is not None and (s["mask"]&7).bit_count()>=2 for s in confirmed),
                      strictHits=sum(s["screen"]==s["seen"]==1 for s in confirmed),
                      heldHits=sum(s["screen"]==1 and s["holding"]==1 for s in confirmed),
                      bothShoulderHits=sum(s["mask"] is not None and s["mask"]&199==199 for s in confirmed),
                      fullUse=int(any(s["screen"]==1 for s in confirmed)),
                      jointUse=int(any(s["screen"]==s["seen"]==1 for s in confirmed)),
                      blindHits=sum(s["seen"]==0 for s in confirmed)).items():
        outcome[k] = val if not light else None
    return outcome


def windows(meta,rows):
    finish = next((s[2] for s in rows if s[:2]==["change","gone"]),meta["params"][2])
    # A common denominator also covers the tail after a live replacement order.
    yield "encounter",0,finish
    yield "opening",0,min(22,finish)
    if finish>=22:
        yield "late",12,22
    if meta["params"][1] in ("existing","retained"):
        yield "later",22,62
    changes = [s for s in rows if s[0]=="change"]
    if meta["params"][1] in ("lateral","interrupt"):
        after = changes[0][2]
        close = changes[1][2]
        yield "before",after-3,after
        yield "adjust",after,close
        if changes[1][1]=="return":
            yield "returned",close,changes[2][2]
    if changes and changes[0][1]=="oppose":
        yield "before",0,changes[0][2]
        yield "opposed",changes[0][2],changes[1][2]
        yield "quiet",changes[1][2],changes[2][2]
    if changes and changes[0][1]=="lull":
        yield "opposed",0,changes[0][2]
        yield "quiet",changes[0][2],changes[1][2]
    for event, stop in zip(changes,changes[1:]):
        if event[1] in ("away","back","closed","reopen"):
            yield event[1],event[2],stop[2]


def write(out,name,rows):
    if not rows:
        return
    with (out/f"{name}.csv").open("x",newline="") as stream:
        dest = csv.DictWriter(stream, list(rows[0]))
        dest.writeheader()
        for row in rows:
            dest.writerow({k:round(x,5) if isinstance(x,float) else x for k,x in row.items()})


def subjects(meta,rows):
    _,panel,window,rotation,_,light,design = meta["params"]
    for i,plan in enumerate(design):
        key = dict(run=meta["run"],panel=panel,light=int(light),rotation=rotation,id=i,name=plan[0])
        seq = samples(rows,i)
        events = [r for r in rows if r[0] in ("shot","near","impact","owner","initiative") and r[1]==i]
        shots = list(actions(key,events,light))
        yield key,plan,seq,events,shots


def main():
    from travel import travel
    from formation import formation
    from episodes import incoming, probes, reacquisition
    from pricing import compare
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("out",type=Path)
    p.add_argument("sources",nargs="+",type=Path)
    args = p.parse_args()
    results, shots, costs, intervals = [],[],[],[]
    journeys, prices, points, groups = [],[],[],[]
    searches, approaches, losses, received, owner = [],[],[],[],[]
    changes = []
    seen = set()
    for path in sorted(f for root in args.sources for f in ([root] if root.is_file() else root.rglob("*.rpt"))):
        meta,rows = read(path)
        _,panel,window_s,rotation,_,light,_ = meta["params"]
        require((panel,rotation,light) not in seen,"duplicate rotation")
        seen.add((panel,rotation,light))
        limit = 1.25 if light else .25
        ticks = [s for s in rows if s[0]=="tick"]
        ts = [r[2] for r in ticks]+[window_s]
        active = next((s[2] for s in rows if s[:2]==["change","gone"]),window_s)
        for change in (s for s in rows if s[0]=="change"):
            changes.append(dict(run=meta["run"],panel=panel,light=int(light),rotation=rotation,
                                event=change[1],at=change[2],due=change[3]))
        costs.append(dict(run=meta["run"],panel=panel,rotation=rotation,light=int(light),
                          contactEnd=active,cutoff=window_s,ticks=len(ticks),
                          meanMs=mean(s[4] for s in ticks),maxMs=max(s[4] for s in ticks),
                          maxGap=max(b-a for a,b in zip(ts,ts[1:])),fixture=meta["fixture"],
                          pbo=meta["build"]["pbo_sha256"]))
        for key,plan,seq,events,actions_ in subjects(meta,rows):
            if panel in ("formation","depart"):
                groups.append(formation(key,seq,rows))
            if plan[4] in ("halt","fight","evade"):
                prices.extend(compare(key,plan,rows))
                for item in (r for r in rows if r[:2]==["point",key["id"]]):
                    points.append(dict(**key,index=item[2],model=item[3],pos=item[4],status=item[5],
                                       price=item[6] if len(item)>6 else None))
            initial, = (View(*s[5]) for s in rows if s[:2]==["start",key["id"]])
            if window_s>=22:
                journey = travel(key,plan,seq,events,actions_,rows)
                journey.update(preScreen=int(screen(initial)),preFix=int(initial.fix),
                               preFresh=int(fresh(initial)),preSight=int(sight(initial)))
                journeys.append(journey)
            shots.extend(actions_)
            for phase,a,b in windows(meta,rows):
                results.append(window(key,seq,actions_,events,phase,a,b,limit))
            losses.extend(reacquisition(key,seq,actions_,active,limit,sight(initial)))
            received.extend(incoming(key,events))
            for r in probes(key,actions_,rows,events):
                (searches if r["kind"]=="here" else approaches).append(r)
            for e in events:
                if e[0]=="owner":
                    view = View(*e[6]) if e[6] else None
                    owner.append(dict(**key,at=e[2],event=e[3][2],trigger=e[3][3],method=e[3][4],
                                      reason=e[3][5],position=e[4],goal=e[5],
                                      mask=view.wall if view else None,
                                      sight=int(sight(view)) if view else None))
            for l,r in gaps(seq,evidence_times(actions_,events),0,active,limit):
                intervals.append(dict(**key,start=l,end=r,span=r-l,censored=int(r==active)))
    require(costs,"no complete input missions")
    args.out.mkdir(parents=True,exist_ok=False)
    for name, data in (("changes",changes), ("losses",losses), ("incoming",received), ("search",searches),
                       ("walk",approaches), ("owner",owner)):
        write(args.out,name,data)
    write(args.out,"travel",journeys)
    write(args.out,"formation",groups)
    write(args.out,"prices",prices)
    write(args.out,"points",points)
    for name,table in (("subjects",results),("shots",shots),("missions",costs),("gaps",intervals)):
        write(args.out,name,table)
    by_name = defaultdict(list)
    for row in results:
        by_name[row["panel"],row["light"],row["phase"],row["name"]].append(row)
    summary = []
    for group,batch in sorted(by_name.items()):
        summary.append(dict(zip(("panel","light","phase","name"),group),n=len(batch),
                            **{k:mean(r[k] for r in batch) if all(r[k] is not None for r in batch) else None
                               for k in list(batch[0])[list(batch[0]).index("available"):]}))
    write(args.out,"average",summary)
    print(len(costs),"missions,",len(results),"actor windows,",len(shots),"primary shots")


if __name__=="__main__":
    main()
