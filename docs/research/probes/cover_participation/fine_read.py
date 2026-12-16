"""Offline record of fine poses, assigned interventions and perceived alternatives."""
import argparse
from collections import defaultdict
from math import dist
from pathlib import Path
from statistics import mean

from archive import inventory
from checks import read, require
from episodes import incoming
from fine_design import CASES
from pose_read import stages
from pose_design import FINE
from readout import continuous, subjects, spans, window, write
from travel import progress


def encounter(meta, rows, output):
    _, panel, duration, rotation, _, light, _ = meta["params"]
    require(panel in CASES, "unexpected encounter")
    changes = {s[1]:s[2] for s in rows if s[0]=="change"}
    start, back, gone, order = (changes[k] for k in ("adjust","return","gone","order"))
    if panel=="fineReturn":
        back = next(s[2] for s in rows if s[:2]==["change","return"] and s[3]==22)
    lim = 1.25 if light else .25
    ts = [r[2] for r in rows if r[0]=="tick"]+[duration]
    gap = max(b-a for a,b in zip(ts,ts[1:]))
    require(gap<=lim,"lost interval")
    output["missions"].append(dict(run=meta["run"],panel=panel,rotation=rotation,light=int(light),
                                    gap=gap,polls=len(ts)-1,cost=mean(s[4] for s in rows if s[0]=="tick")))
    for key, plan, seq, events, shots in subjects(meta, rows):
        key["site"],key["arm"] = key["name"].split("-")
        i = key["id"]
        first,last = (s for s in rows if s[:2]==["fine",i])
        goal, = (s for s in rows if s[:2]==["order",i])
        plan_at,gain,visit,distance = progress(seq,goal[3],goal[2])
        def reach(t,b,pose):
            return next((p.t for p in seq if t<=p.t<b and p.body.anim==pose),None)
        entered = reach(start,last[2],first[7]) if not first[5] else None
        restored = reach(last[2],gone,first[6]) if not last[5] else None
        prior = next(p for p in reversed(seq) if p.t<order)
        # Diagnostic opportunity only. A later poll cannot confer authority to reset.
        tail = [p for p in seq if last[2]<p.t<gone]
        def idle(p):
            u = p.body
            return u.anim==first[7] and u.claimed and u.cmd=="STOP" and u.speed<.3 and not u.task
        idle_time = next((g[0].t-last[2] for g in continuous(tail,idle,lim)
                          if g[-1].t-g[0].t>=.49),None) if last[5]=="busy" and not light else None
        record = dict(**key,idleLater=idle_time,travelAdjusted=int(any(p.body.anim.startswith("aadj")
                      and p.t>=order and p.body.speed>.3 for p in seq)),at=start,returnAt=last[2],x=first[11][0],y=first[11][1],initial=first[6],
                      expected=first[7],actualAtReturn=last[6],command=first[4],veto=first[5],
                      held=int(first[9]),permission=int(first[10]),issued=int(not first[5]),
                      entered=entered,reverse=int(not last[5]),miss=last[5],busy=last[8],restored=restored,
                      lean=max(abs(e[3]) for e in rows if e[:2]==["lean",i]),
                      adjustedOrder=int(prior.body.anim.startswith("aadj")),
                      plan=plan_at,gain=gain,visit=visit,remaining=distance,finalClaim=int(seq[-1].body.claimed),
                      adjustedEnd=int(seq[-1].body.anim.startswith("aadj")))
        output["subjects"].append(record)
        output["incoming"].extend(incoming(key,events))
        poses = {e[4]:e[12] for e in events if e[0]=="shot" and not e[3]}
        for shot in shots:
            shot["pose"] = poses[shot["serial"]]
            output["shots"].append(shot)
        for phase,a,b in (("before",start-3,start),("active",start,back),("after",back,gone),
                          ("trial",start,gone),("last",gone-5,gone),("settled",start+2,back)):
            r = window(key,seq,shots,events,phase,a,b,lim)
            polls = list(spans(seq,a,b,lim))
            own = [s for s in shots if a<=s["at"]<b and s["matched"] and s["pose"]==first[7]]
            r.update(expected=sum(u-l for l,u,p in polls if p.body.anim==first[7]),
                     poseHits=len(own),poseScreened=sum(s["screen"] for s in own) if not light else None,
                     twoUse=int(r["twoHits"]>0) if not light else None,
                     lastDist=dist(polls[-1][2].body.pos[:2],first[11][:2]))
            if phase=="active":
                at = next(p for p in seq if p.t>=start)
                output["forecasts"].extend(forecasts(key,rows,first,r,at))
            output["windows"].append(r)


def summary(records):
    groups = defaultdict(list)
    for r in records:
        groups[r["panel"],r["light"],r["phase"],r["site"],r["arm"]].append(r)
    for group,data in sorted(groups.items()):
        avg = ("two screen shoulders joint joint2 corroborated gap expected hold stillOpen shifted "
               "busy heldIdle lastDist").split()
        totals = ("used fullUse twoUse jointUse fired hits shelteredHits twoHits strictHits heldHits "
                  "poseHits poseScreened opposing received").split()
        def agg(k,fn):
            return fn(r[k] for r in data) if all(r[k] is not None for r in data) else None
        yield dict(zip(("panel","light","phase","site","arm"),group),n=len(data),
                   **{k:agg(k,mean) for k in avg},**{k:agg(k,sum) for k in totals})


def controls(meta,rows,output):
    from pose_read import centre
    for r in stages(meta,rows):
        track = [s for s in rows if s[:2]==["pose",r["id"]]]
        before = [s for s in track if .5<=s[2]<1.5]
        origin = centre(before)
        for name,a,b in (("pose",3,4.3),("returned",6,6.9)):
            moved = centre([s for s in track if a<=s[2]<b])
            for k in ("eye","chest","pelvis","root"):
                for j,axis in enumerate("XYZ"):
                    r[name+k+axis] = moved[k][j]-origin[k][j]
        r["leanSignals"] = sum(s[6]!=0 for s in track)
        r["adjustedPeak"] = max(abs(s[6]) for s in track if s[2]<7)
        output["neutral"].append(r)


def paired(records,actors):
    """Two different actors with the same site assignment. Never a counterfactual for one actor."""
    baseline = {(r["run"],r["site"]):r for r in records if r["arm"]=="stay" and r["phase"]=="active"}
    start = {(s["run"],s["id"]):s for s in actors}
    for r in records:
        if r["phase"]!="active" or r["arm"]=="stay":
            continue
        ref = baseline.get((r["run"],r["site"]))
        if not ref:
            continue
        a,b = (start[s["run"],s["id"]] for s in (r,ref))
        gap = dist([a["x"],a["y"]],[b["x"],b["y"]])
        same = a["held"] and b["held"] and a["initial"]==b["initial"] and gap<=.10
        yield dict(run=r["run"],panel=r["panel"],light=r["light"],site=r["site"],arm=r["arm"],
                   actor=a["id"],control=b["id"],gap=gap,similar=int(same),issued=a["issued"],
                   **{k:r[k]-ref[k] if r[k] is not None else None for k in
                      ("joint","screen","two","hits","shelteredHits","fullUse","twoUse","received")})


def prediction_table(rows):
    groups = defaultdict(list)
    for r in rows:
        if not r["observed"]:
            continue
        for site in (r["site"],"all"):
            groups[r["panel"],site,r["arm"]].append(r)
    for (panel,site,arm),assigned in sorted(groups.items()):
        for population,group in (("assigned",assigned),("held",[s for s in assigned if s["hold"]]),
                                 ("issued",[s for s in assigned if s["sent"]])):
            for test in ("clear","forecast","extra"):
                for outcome in ("joint","used","both","broad"):
                    true = [r for r in group if r[test]==1]
                    false = [r for r in group if r[test]==0]
                    unknown = [r for r in group if r[test] is None]
                    def count(rows):
                        return sum(r[outcome] for r in rows)
                    if not group or any(r[outcome] is None for r in group):
                        continue
                    yield dict(panel=panel,site=site,arm=arm,population=population,criterion=test,outcome=outcome,
                               n=len(group),tp=count(true),fp=len(true)-count(true),fn=count(false),
                               tn=len(false)-count(false),unknown=len(unknown),unknownSuccess=count(unknown))


def analyze(paths, out):
    output = defaultdict(list)
    seen = set()
    for path in sorted(paths):
        meta,rows = read(path)
        _, panel, _, rotation, _, light, _ = meta["params"]
        unique = panel,rotation,light
        require(unique not in seen,"duplicate observation")
        seen.add(unique)
        (controls if panel in FINE else encounter)(meta,rows,output)
    require(seen,"no missions")
    output["pairs"] = list(paired(output["windows"],output["subjects"]))
    output["confusion"] = list(prediction_table(output["forecasts"]))
    output["means"] = list(summary(output["windows"]))
    for k,v in output.items():
        write(out,k,v)
    print(len(seen),"missions,",len(output["neutral"]),"stationary actors,",len(output["subjects"]),"encounter actors")


def forecasts(key, rows, first, r, at):
    """One prospective read at the offer. Never infer unseen outcomes for the unassigned choices."""
    probe = next((s for s in rows if s[:2]==["forecast",key["id"]]),None)
    if probe is None:
        return
    data = probe[3]
    success = data[0]=="ok"
    choices = {name:(n,v>.5,c>.5) for name,n,v,c in data[6]} if success else {}
    # Ex post only. The forecast never sees the true position of an actor.
    target_error = None
    if success:
        require(set(choices)=={"stay","up","rise","edge","nudge"},"bad choice set")
        target_error = dist([x+y for x,y in zip(first[11][:2],data[4][:2])],at.view.source[:2])
    for name in ("stay","up","rise","edge","nudge"):
        served = name==key["arm"] or (name=="stay" and key["arm"]=="repeat")
        n,v,c = choices.get(name,(None,None,None))
        strict = n==3 and v if success else None
        joint = r["joint"]>=2
        got = bool(r["fullUse"]) if r["fullUse"] is not None else None
        yield dict(**key,option=name,observed=int(served),result=data[0],ms=probe[4],observerError=target_error,
                   hold=int(first[9]),permitted=int(first[10]),task=first[8],tag=first[12],
                   age=data[1] if len(data)>1 else None,error=data[2] if len(data)>2 else None,
                   dir=data[3] if success else None,estimate=data[4] if success else None,
                   ordinary=data[5] if success else None,precise=int(data[7]) if success else None,
                   fresh=int(data[8]) if success else None,points=n,
                   clear=int(v) if success else None,margin=int(c) if success else None,
                   forecast=int(strict) if success else None,
                   extra=int(strict and c) if success else None,
                   here=int(choices["stay"][0]==3 and choices["stay"][1]) if success else None,
                   sent=int(first[5]=="") if served else None,seconds=r["joint"] if served else None,
                   joint=int(joint) if served else None,used=int(got) if served and got is not None else None,
                   both=int(joint and got) if served and got is not None else None,
                   broad=r["twoUse"] if served else None,
                   screened=r["shelteredHits"] if served else None,received=r["received"] if served else None)

STUDY = {
    "challenge": ("48c23e697e15d744466848b06bbb283764e9d8a1",{"readLost":8,"fineReturn":8}),
    "neutral": ("4f3a96f1efba8089fe8d080bf33ef2a96ed8eaed",
                {"finePose":8,"fineAfter":8,"fineMove":4,"fineLock":4,"fineRepeat":4,"leanPose":4}),
    "wall": ("28d8247bdc1130c302400e91fb2368ca5274f4ba",
             {"fineWall":8,"fineDuel":8,"fineStand":8,"fineAuto":8,"fineDuck":4,"fineWall*":4}),
    "recognition": ("b0f58f084daf7749415fdad14de41f46fc292227",
                    {k:8 for k in ("readSide","readHeight","readStock","readChanged","readDuel",
                                    "readAuto","readEarly","readCross")})
}


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("out",type=Path)
    source = p.add_mutually_exclusive_group(required=True)
    source.add_argument("--archive",type=Path)
    source.add_argument("--runs",type=Path,nargs="+")
    args = p.parse_args()
    args.out.mkdir(parents=True)
    if args.archive:
        inventory(args.archive,args.out,STUDY,{"22c672a0ff42-1.rpt":"lane assignments"})
        dirs = [args.archive/name for name in STUDY]
    else:
        dirs = args.runs
    analyze([f for folder in dirs for f in folder.rglob("*.rpt")],args.out)
    if args.archive:
        from fine_view import render
        render(args.archive,args.out)


if __name__=="__main__":
    main()
