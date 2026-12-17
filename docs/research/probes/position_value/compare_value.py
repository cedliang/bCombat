"""Compare what the soldier could read then with what happened on the same clock."""
import argparse
from collections import defaultdict
from hashlib import sha256
import json
from pathlib import Path
from statistics import mean

from launch_value import digest, harness, inputs, read, require
from readout import State, View, subjects, screen, sight, spans, window, write
from travel import delta, progress

TERMS = "base bonus travel exposure direction vertical slot path engage".split()
CLOCKS = (4, 11.5, 12.5, 20, 30, 34.5, 37.5)


def missions(folder, sides=False):
    """Verify assignments and file identity independently of mission outcomes."""
    seen, runtime = set(), set()
    expected = inputs(sides)
    index_paths = sorted(folder.rglob("index.json"))
    require(index_paths, "no batches")
    for index in index_paths:
        path = index.parent
        files = {f.name:f.read_bytes() for f in (path/"inputs").iterdir()}
        require(files==expected, f"unexpected probe bytes {path.name}")
        plans = json.loads((path/"plan.json").read_text())
        records = json.loads(index.read_text())
        require(sorted(k[0] for k in records)==sorted(f.name for f in path.glob("*.rpt")), "batch files")
        for plan, (name, file_hash, error) in zip(plans, records, strict=True):
            log = path / name
            require(not error and name==plan["run"]+".rpt" and sha256(log.read_bytes()).hexdigest()==file_hash, name)
            meta, rows = read(log)
            require(all(meta[k]==v for k,v in plan.items()), "plan mismatch")
            require(digest(files)==meta["fixture"] and
                    digest({**files, "params.sqf":json.dumps(meta["params"]).encode()})==meta["overlays"],
                    "saved mission inputs")
            require(meta["source"]==harness.artifacts.tree_digest(harness.MISSION_SRC_DIR) and
                    meta["cfg"]==harness.artifacts.file_digest(harness.SERVER_CFG_PATH), "harness drift")
            require(meta.get("sides", False)==sides, "unexpected panel")
            key = meta["params"][3], meta["arm"]
            require(key not in seen, "duplicate assignment")
            seen.add(key)
            runtime.add((meta["build"]["mod_sha256"], meta["build"]["pbo_sha256"], meta["image"], meta["engine"]))
            require(len(runtime)==1, "mixed runtime")
            yield meta, rows
    arms = ("off",) if sides else ("on","off")
    require({(i,b) for i,_ in seen for b in arms}==seen, "missing or unplanned arm")


def evidence(reading):
    """Decode one knowledge read. No observer inputs. Missing rays are unknown."""
    src, rays = reading or ([], [])
    fields = "target group unit age danger error fix ignored side fireAge pressureAge".split()
    result = dict.fromkeys(fields + "anchor low high pelvis spine2 spine3 left right view nominal stances permitted".split())
    if src:
        result.update(zip(fields, src, strict=True))
    if rays:
        anchor, low, high, body, view, nominal, stances, allowed = rays
        result.update(anchor=anchor, low=low, high=high, view=view, nominal=nominal,
                      stances="/".join(stances), permitted=allowed)
        result.update(zip(["pelvis","spine2","spine3","left","right"],body,strict=True))
    result.update(
        lowNear=0<=low<=8 if rays else None, highNear=0<=high<=8 if rays else None,
        bodyNear=sum(0<=d<=8 for d in body[:3]) if rays else None,
        shouldersNear=sum(0<=d<=8 for d in body[3:]) if rays else None,
        freshView=result["fix"] and view>.5 if rays else None)
    return result


def recent(t, xy, current, observations, shots):
    # Primary-weapon observations are indexed by current nearest contact.
    # Association with that contact does not prove the weapon's intended target.
    def close(y):
        stamp, pos, read = y
        return t-3<=stamp<t and delta(pos,xy)<=.3 and current["target"] and read["target"]==current["target"]
    past = [r for r in observations if close(r)]
    issued = [r for r in shots if close(r)]
    return dict(history=len(past), recentView=any(r["freshView"] for _,_,r in past),
                recentPrimary=len(issued), recentApertureShots=sum(bool(r["freshView"]) for _,_,r in issued))


def outcome(t, xy, seq, shots, end):
    # Score the six-second follow-up at this mark. Count movement separately.
    # Split on departure so a later return cannot credit the original position.
    stop = min(t+6, end)
    leave = next((p.t for p in seq if t<p.t<stop and delta(p.body.pos,xy)>.3),stop)
    active = [(b-a,p) for a,b,p in spans(seq,t,leave) if p.view]
    success = [s for s in shots if t<s["at"]<leave and s["matched"] and delta([s["x"],s["y"]],xy)<=.3]
    return dict(horizon=stop-t, here=leave-t,
                nextJoint=sum(d for d,p in active if screen(p.view) and sight(p.view)),
                newJoint=sum(d for d,p in active if p.view.seen>t and screen(p.view) and sight(p.view)),
                nextSight=sum(d for d,p in active if sight(p.view)),
                nextHits=len(success), nextScreenHits=sum(s["screen"] for s in success),
                nextTwoHits=sum((s["mask"]&7).bit_count()>=2 for s in success))


def details(body, view):
    return dict(x=body.pos[0], y=body.pos[1], stance=body.stance, posture=body.order,
                peek=body.peek, pressure=body.pressure, task=body.task, command=body.cmd, claim=body.claimed,
                observerAttack=view.attack, observerAssigned=view.assigned,
                observerScreen=screen(view), observerSight=sight(view), observerError=view.offset,
                observerWall=view.wall, observerOther=view.other, observerView=max(view.eye,view.aim))


def destination(offer):
    _, _, returned, value, after, result = offer
    fields = "destination material height score engagement engageStatus routeStatus".split()
    output = dict.fromkeys(fields+["term_"+k for k in TERMS])
    if value:
        output.update(zip(fields,value[:-1],strict=True))
        output.update(zip(["term_"+k for k in TERMS],value[-1],strict=True))
    require(result in ("","move") and (not result or value), "unexpected admission")
    return dict(returned=returned, after=after, admitted=result=="move", **output)


def analyse(meta, rows, tables, tracks):
    arm, run, rotation = meta["arm"], meta["run"], meta["params"][3]
    clocks = {s[1]:s[2] for s in rows if s[0]=="change"}
    begin, end, gone = (clocks[k] for k in ("oppose", "lull", "gone"))
    stamps = [s for s in rows if s[0]=="tick"]
    times = [s[2] for s in stamps]+[meta["params"][2]]
    gap = max(b-a for a,b in zip(times,times[1:]))
    require(meta["params"][6] and len(times)>1, "empty schedule")
    require(gap<=.25, "unobserved gap")
    tables["missions"].append(dict(run=run,rotation=rotation,arm=arm,worker=meta["worker"],maxGap=gap,
        meanPollMs=mean(s[4] for s in stamps),maxPollMs=max(s[4] for s in stamps),
        checkout=meta["checkout"]["revision"],dirty=meta["checkout"]["dirty"],fixture=meta["fixture"],
        mission=meta["mission"],pbo=meta["build"]["pbo_sha256"],mod=meta["build"]["mod_sha256"]))
    for actor, plan, seq, events, shots in subjects(meta,rows):
        i, role = actor["id"], actor["name"]
        key = dict(run=run,rotation=rotation,arm=arm,id=i,role=role,hidden=plan[10]=="hidden")
        own = [s for s in rows if len(s)>1 and s[1]==i]
        def by(kind):
            return [s for s in own if s[0]==kind]
        senses = [evidence(s[3]) for s in by("sense")]
        witness = [evidence(s[3]) for s in by("witness")]
        physical = [s[3] for s in by("physical")]
        require([s[2] for s in by("witness")]==([p.t for p in seq] if role=="report" else []), "witness mismatch")
        past = [(p.t,p.body.pos,f) for p,f in zip(seq,senses,strict=True)]
        issues = []
        for r, s in zip(by("issue"),shots,strict=True):
            require(r[3]==s["serial"] and r[2]==s["at"], "issue mapping")
            f = evidence(r[4])
            issues.append((s["at"],[s["x"],s["y"]],f))
            tables["shots"].append(dict(**key,at=s["at"],serial=s["serial"],**f,matched=s["matched"],
                command=s["cmd"],claim=s["claim"],task=s["task"],
                screen=s["screen"],seen=s["seen"],hitAt=s["hitAt"],pose=s["stance"],x=s["x"],y=s["y"]))
        # Select the first sample at or following the stated clock, whatever state was reached.
        for when in CLOCKS:
            j = next(j for j,p in enumerate(seq) if p.t>=when)
            sample, f = seq[j], senses[j]
            t, pos = sample.t, sample.body.pos
            tables["checks"].append(dict(**key,clock=when,at=t,**f,**recent(t,pos,f,past,issues),
                **details(sample.body,sample.view),localWall=physical[j],witnessFix=witness[j]["fix"] if witness else None,
                **outcome(t,pos,seq,shots,gone)))

        # Journal order is local to the actor. An offer may finish one frame later.
        halt = [(s,h) for s,h in zip(by("search"),by("here"),strict=True) if s[5]]
        for n, ((s,h),offer) in enumerate(zip(halt,by("offer"),strict=True),1):
            t = s[2]
            require(arm=="on" and t<=offer[2]<=offer[4] and 0<=h[2]-t<.25, "search order")
            f, body, view = evidence(s[3]), State(*s[4]), View(*h[8])
            pos = body.pos
            prior = [x for x in shots if t-3<=x["at"]<t and x["matched"] and x["screen"]]
            tables["searches"].append(dict(**key,index=n,at=t,observerAt=h[2],intent=h[3],close=h[4],distance=h[5],
                **f,**recent(t,pos,f,past,issues),**details(body,view),priorScreenHits=len(prior),
                **destination(offer),**outcome(t,pos,seq,shots,gone)))

        masks = {p.t:m for p,m in zip(seq,physical,strict=True)}
        # The dependent phases retain all assignments. The observer alone knows the changes.
        for phase, a, b in (("all",0,gone),("before",0,begin),("middle",begin,end),("later",end,gone)):
            # The inherited metric window needs this flag, even on a full trace.
            metrics = window({**key,"light":0},seq,shots,events,phase,a,b,.25)
            metrics["localWall"] = sum(hi-lo for lo,hi,p in spans(seq,a,b) if masks[p.t]==7)
            metrics["pressurePeak"] = max(p.body.pressure for p in seq if a<=p.t<b)
            metrics["primaryAgainst"] = sum(e[0]=="shot" and e[3] and e[5]=="primary" and a<=e[2]<b for e in events)
            tables["windows"].append(metrics)
        # A current attack command differs from the identities attached to the target.
        live = [p for p in seq if p.t<gone]
        attacks = {"ATTACK","ATTACKFIRE","ATTACK AND FIRE"}
        nonempty = {s["target"] for p,s in zip(seq,senses,strict=True) if p.t<gone and s["target"]}
        peak = max(live,key=lambda p:p.body.pressure)
        after = [p for p in live if peak.t <= p.t < peak.t+6]
        peakEnd = after[-1]
        firstStand = next((p.t for p in live if p.body.stance=="STAND" and p.body.peek),None)
        returned = next((p.t for p in live if firstStand is not None and p.t>firstStand
                         and p.body.stance=="CROUCH" and not p.body.peek),None)
        tables["activity"].append(dict(**key,polls=len(live),identified=len(nonempty),
            attackCommand=sum(p.body.cmd in attacks for p in live),attackSame=sum(p.view.attack for p in live),
            assignedSame=sum(p.view.assigned for p in live),primaryCommand=sum(h["cmd"] in attacks for h in shots if h["at"]<gone),
            firstStand=firstStand,returned=returned,
            linksAtPeak=sum(s["matched"] for s in shots if peak.t<=s["at"]<=peakEnd.t),
            peak=peak.body.pressure,at=peak.t,atEnd=peakEnd.t,pressureEnd=peakEnd.body.pressure,
            maxShift=max(delta(p.body.pos,peak.body.pos) for p in after),
            alwaysScreened=all(screen(p.view) for p in after),anyView=any(sight(p.view) for p in after)))
        orders = by("order")
        follow = progress(seq,orders[0][3],orders[0][2]) if orders else (None,)*4
        requests = [e for e in by("owner") if e[3][2]=="requested"]
        holds = [e for e in by("owner") if e[3][2]=="holding"]
        first = requests[0] if requests else None
        moved = max(delta(seq[0].body.pos,p.body.pos) for p in seq if p.t<gone)
        tables["actors"].append(dict(**key,requested=first[2] if first else None,trigger=first[3][3] if first else None,
            start=seq[0].body.pos,firstHold=holds[0][2] if holds else None,peakMove=moved,
            startLinks=sum(s["screen"] and s["matched"] and delta([s["x"],s["y"]],seq[0].body.pos)<=.3
                           for s in shots if s["at"]<gone),
            orders=len(orders),plan=follow[0],gain=follow[1],
            visit=follow[2],endDistance=follow[3],finalClaim=seq[-1].body.claimed))
        for e in by("owner"):
            tables["owners"].append(dict(**key,at=e[2],phase=e[3][2],trigger=e[3][3],command=e[3][4],reason=e[3][5],pos=e[4]))
        if tracks is not None:
            from value_view import track
            tracks.append(track(key,seq,senses,events,shots,physical,clocks,by("offer")))


def comparisons(rows):
    grouped = defaultdict(dict)
    for row in rows:
        grouped[row["role"],row["phase"]][row["rotation"],row["arm"]] = row
    for (role,phase),group in sorted(grouped.items()):
        rotations = sorted({i for i,_ in group})
        for metric in "screen shoulders joint joint2 gap stillOpen peek fired hits shelteredHits strictHits twoHits received primaryAgainst".split():
            on, off = ([group[i,arm][metric] for i in rotations] for arm in ("on", "off"))
            differences = [a-b for a,b in zip(off,on,strict=True)]
            yield dict(role=role,phase=phase,metric=metric,pairs=len(rotations),
                meanOn=mean(on),meanOff=mean(off),totalOn=sum(on),totalOff=sum(off),
                offMinusOn=mean(differences),lower=sum(d<0 for d in differences),
                higher=sum(d>0 for d in differences),minimum=min(differences),maximum=max(differences))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("runs",type=Path)
    parser.add_argument("out",type=Path)
    parser.add_argument("--html", action="store_true")
    parser.add_argument("--sides", action="store_true")
    args = parser.parse_args()
    if args.sides and args.html:
        parser.error("The viewer compares the two settings in the main study.")
    tables = defaultdict(list)
    tracks = [] if args.html else None
    for meta, rows in missions(args.runs,args.sides):
        analyse(meta,rows,tables,tracks)
    if not args.sides:
        tables["comparisons"] = list(comparisons(tables["windows"]))
    args.out.mkdir(parents=True)
    for name,items in tables.items():
        write(args.out,name,items)
        print(name,len(items))
    if args.html:
        from value_view import render
        render(args.out/"index.html",tracks)


if __name__=="__main__":
    main()
