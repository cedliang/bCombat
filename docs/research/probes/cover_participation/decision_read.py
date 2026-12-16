"""Replay one admitted step or one ordinary task's first eligible peek, retaining non-entries."""
import argparse
from collections import defaultdict
from math import dist
from pathlib import Path
from statistics import mean

from archive import inventory
from checks import read, require
from decision_design import CASES, HEIGHT
from episodes import incoming
from readout import sight, spans, subjects, window, write
from travel import progress

PIN = "fbf6354b3b603728087f32bc22cfd0f35f2c894c"
STUDY = {
    "duration": ("2123c10a3d20b3497b91a0bc8a9000fc012e358b",
                 {"timeWall":8,"timeDuel":8,"timeOrder":4,"timeWall*":4}),
    "steps": (PIN, dict(stepStops=8,stepBand=8,stepRisk=8,stepOrder=4,stepLocks=4,
                        ownerLocks=4,ownerBrake=4,**{"stepStops*":4})),
    "tasks": (PIN, dict(ownerWall=8,ownerStock=8,ownerDuel=8,ownerOrder=8,ownerBase=8,
                        ownerTurn=8,ownerHidden=8,**{"ownerWall*":4})),
}
HIGH = "aadjpknlmstpsraswrfldup"
BASE = "amovpknlmstpsraswrfldnon"


def measure(key, seq, shots, events, phase, a, b, lim):
    r = window(key,seq,shots,events,phase,a,b,lim)
    r["opposingPrimary"] = sum(e[0]=="shot" and e[3] and e[5]=="primary" and a<=e[2]<b for e in events)
    r["opposingOther"] = r["opposing"]-r["opposingPrimary"]
    hit = [s for s in shots if a<=s["at"]<b and s["matched"] and s["pose"]==HIGH]
    polls = list(spans(seq,a,b,lim))
    def clear(p):
        return p.view and max(p.view.eye,p.view.aim)>.5
    r.update(highSight=sum(y-x for x,y,p in polls if p.body.anim==HIGH and p.view and sight(p.view)),
             highClear=sum(y-x for x,y,p in polls if p.body.anim==HIGH and clear(p)),
             high=sum(y-x for x,y,p in polls if p.body.anim==HIGH),
             highHits=len(hit),highScreened=sum(s["screen"] for s in hit) if not key["light"] else None,
             twoUse=int(r["twoHits"]>0) if not key["light"] else None,
             highUse=int(any(s["screen"] for s in hit)) if not key["light"] else None)
    return r


def observation(meta, rows, data):
    _,panel,end,rotation,_,light,_ = meta["params"]
    require(panel in CASES,"wrong panel")
    height = panel in HEIGHT
    changes = {r[1]:r[2] for r in rows if r[0]=="change"}
    order,gone = changes["order"],changes["gone"]
    start,stop = changes.get("adjust",8),min(order,gone)
    lim = 1.25 if light else .25
    ticks = [s for s in rows if s[0]=="tick"]
    times = [s[2] for s in ticks]+[end]
    gap = max(b-a for a,b in zip(times,times[1:]))
    require(gap<=lim,"lost interval")
    data["missions"].append(dict(run=meta["run"],panel=panel,rotation=rotation,light=int(light),
                                 gap=gap,polls=len(ticks),cost=mean(s[4] for s in ticks)))
    for key,plan,seq,events,shots in subjects(meta,rows):
        key["site"],key["arm"] = key["name"].split("-")
        def entry(tag):
            return next((s for s in rows if s[:2]==[tag,key["id"]]),None)
        def poll(t):
            return next(p for p in seq if p.t>=t)
        def first(a,b,fn):
            return next((p.t for p in seq if a<=p.t<b and fn(p.body)),None)
        def held(u):
            return u.claimed and u.cmd=="STOP" and not u.moving
        def adjusted(u):
            return u.anim.startswith("aadj")
        a = entry("offerRise" if height else "step")
        b = entry("clearRise" if height else "brake")
        guard = entry("guard")
        veto = a[5 if height else 4] if a else "no opportunity"
        sent = not veto
        when = a[2] if a else None
        check = b[2] if b else None
        why = (b[4] if height else "" if b[7] else "no brake") if b else None
        extra,late = entry("extend"),entry("lateReturn")
        delayed = late and not late[3]
        actual = late[2] if delayed else check if b and not why else None
        restored = first(actual,end,lambda u:u.anim==BASE) if actual is not None and height else None
        entered = first(when,check or end,lambda u:u.anim==HIGH) if sent and height else None
        origin = poll(start).body
        pos = origin.pos if height else a[8]
        later = poll(start+3).body
        # Isolate the initial movement from later replacement actions. An observed
        # peak is a lower bound. The three-second sample includes any new task.
        cap = min(start+2.5,stop)
        replacement = next((r[2] for r in events if r[0]=="owner" and r[2]>start and
                            r[3][2] in ("requested","released","abandoned")),None)
        if replacement is not None:
            cap = min(cap,replacement)
        track = [p for p in seq if start<=p.t<cap] if not height else []
        peak = max((p.body.pos[0]-pos[0] for p in track),default=None)
        run_at = next((p.t for p in track if p.body.anim=="amovpknlmrunsraswrfldr"),None)
        goal = entry("order")
        at,gain,visit,left = progress(seq,goal[3],goal[2])
        prior = next(p for p in reversed(seq) if p.t<order)
        moves = first(order,end,lambda u:adjusted(u) and u.speed>.3)
        f = a[7] if height and a else []
        forecast = f and f[0]=="ok"
        error = None
        if forecast and poll(when).view:
            p = poll(when)
            error = dist([x+y for x,y in zip(p.body.pos[:2],f[4][:2])],p.view.source[:2])
        marker = a[4 if height else 5] if a else None
        def latency(fn):
            return next((p.t-when for p in seq if when<=p.t<stop and p.view and fn(p)),None) if a else None
        new = latency(lambda p:sight(p.view) and p.view.seen>=when)
        high_new = latency(lambda p:sight(p.view) and p.view.seen>=when and p.body.anim==HIGH)
        clear = latency(lambda p:max(p.view.eye,p.view.aim)>.5)
        issued_hit = next((s["at"]-when for s in shots if when<=s["at"]<stop and s["matched"]),None) if a else None
        data["subjects"].append(dict(**key,offered=int(bool(a)),initial=origin.anim,
            x=pos[0],y=pos[1],held=int(held(origin)),x3=later.pos[0],y3=later.pos[1],
            peak=peak,runAt=run_at,replaced=replacement,dx=later.pos[0]-pos[0],held3=int(held(later)),at=when,stamp=marker,veto=veto,
            issued=int(sent),entered=entered,checked=check,checkPose=b[5 if height else 6] if b else None,
            reason=why,command=int(actual is not None),actual=actual,cause=b[3] if b and height else None,
            delay=check-when if b else None,same=int(b[6]==marker if height else b[3]) if b else None,
            beforeCap=b[8] if b and height else None,afterCap=b[9] if b and height else None,
            restored=restored,returnDelay=restored-actual if restored is not None else None,
            lateWhy=late[3] if late else None,oldEnd=extra[3] if extra else None,newEnd=extra[4] if extra else None,
            hardEnd=extra[5] if extra else None,revoked=int(bool(entry("revoke"))),
            viewDelay=clear,sightDelay=new,highSightDelay=high_new,hitDelay=issued_hit,
            stillHigh=int(poll(check+2).body.anim==HIGH) if b and height and check+2<end else None,
            predicted=int(a[6]) if forecast else None,age=f[1] if forecast else None,
            reportedError=f[2] if forecast else None,observerError=error,
            precise=int(f[7]) if forecast else None,fresh=int(f[8]) if forecast else None,
            guard=plan[11],heldLock=int(guard[4]>=0) if guard else None,
            lockPose=guard[5] if guard else None,order=order,gone=gone,adjustedOrder=int(adjusted(prior.body)),
            adjustedTravel=int(moves is not None),plan=at,gain=gain,visit=visit,remaining=left,
            finalClaim=int(seq[-1].body.claimed),adjustedEnd=int(adjusted(seq[-1].body))))
        poses = {e[4]:e[12] for e in events if e[0]=="shot" and not e[3]}
        for shot in shots:
            shot.update(pose=poses[shot["serial"]],site=key["site"],arm=key["arm"])
        data["shots"].extend(shots)
        data["incoming"].extend(incoming(key,events))
        periods = [("encounter",0,gone),("trial",start,stop)]
        if order<gone:
            periods.append(("redirect",order,gone))
        if panel.startswith("time"):
            periods.append(("compare",start,min(stop,changes["return"])))
        if "away" in changes:
            periods.extend([("away",changes["away"],changes["back"]),("back",changes["back"],gone)])
        if "oppose" in changes:
            periods.extend([("opposed",changes["oppose"],changes["lull"]),("lull",changes["lull"],gone)])
        if when is not None and when<stop:
            periods.append(("first",when,min(when+3,stop)))
        for phase,lo,hi in periods:
            data["windows"].append(measure(key,seq,shots,events,phase,lo,hi,lim))


def contrasts(records,actors):
    """Differences within a mission and site. Never drop a missed opening."""
    base = {(r["run"],r["site"]):r for r in records if r["arm"] in ("stock","stay") and r["phase"]=="trial"}
    positions = {(r["run"],r["id"]):r for r in actors}
    for r in records:
        ref = base.get((r["run"],r["site"]))
        if r["phase"]!="trial" or not ref or ref is r:
            continue
        a,b = (positions[k["run"],k["id"]] for k in (r,ref))
        gap = dist([a["x"],a["y"]],[b["x"],b["y"]])
        same = a["held"] and b["held"] and a["initial"]==b["initial"] and gap<=.10
        yield dict(run=r["run"],panel=r["panel"],light=r["light"],site=r["site"],arm=r["arm"],
                   actor=r["id"],control=ref["id"],gap=gap,similar=int(same),issued=a["issued"],
                   **{k:r[k]-ref[k] if r[k] is not None else None for k in
                      ("joint","screen","two","stillOpen","used","hits","shelteredHits","fullUse",
                       "jointUse","twoUse","received")},gapTime=r["gap"]-ref["gap"])


def summary(records):
    groups = defaultdict(list)
    for r in records:
        groups[r["panel"],r["light"],r["phase"],r["site"],r["arm"]].append(r)
    for group,data in sorted(groups.items()):
        avg = ("two screen shoulders joint joint2 corroborated gap high highClear highSight hold stillOpen shifted "
               "peek rising busy heldIdle available").split()
        totals = ("used fullUse twoUse jointUse fired hits shelteredHits twoHits strictHits heldHits "
                  "highHits highScreened highUse opposing opposingPrimary opposingOther received").split()
        def agg(k,fn):
            return fn(r[k] for r in data) if all(r[k] is not None for r in data) else None
        yield dict(zip(("panel","light","phase","site","arm"),group),n=len(data),
                   **{k:agg(k,mean) for k in avg},**{k:agg(k,sum) for k in totals})


def analyze(files,out):
    data = defaultdict(list)
    seen = set()
    for path in sorted(files):
        meta,rows = read(path)
        _,panel,_,i,_,light,_ = meta["params"]
        require((panel,i,light) not in seen,"duplicate rotation")
        seen.add((panel,i,light))
        observation(meta,rows,data)
    require(seen,"empty series")
    data["means"] = list(summary(data["windows"]))
    data["pairs"] = list(contrasts(data["windows"],data["subjects"]))
    for name,rows in data.items():
        write(out,name,rows)
    print({k:len(v) for k,v in data.items()})


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("out",type=Path)
    source = p.add_mutually_exclusive_group(required=True)
    source.add_argument("--archive",type=Path)
    source.add_argument("--runs",type=Path,nargs="+")
    args = p.parse_args()
    args.out.mkdir(parents=True)
    if args.archive:
        inventory(args.archive,args.out,STUDY)
        dirs = [args.archive/name for name in STUDY]
    else:
        dirs = args.runs
    analyze([f for folder in dirs for f in folder.rglob("*.rpt")],args.out)
    if args.archive:
        from decision_view import render
        render(args.archive,args.out)


if __name__=="__main__":
    main()
