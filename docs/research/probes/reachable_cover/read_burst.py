"""Read simultaneous and order controls without conditioning on successful dispatch."""
import argparse
from collections import Counter
from itertools import combinations
from math import dist
from pathlib import Path

from evidence import require, one, validate_decisions
from measure import paths_from, checked, first, write_table
from design import assignments, GROUP, SMOKE


def validate(meta, data):
    design = meta["design"][3]
    scene = meta["params"][1]
    window = meta["params"][2]
    n = 12 if scene in GROUP else 4
    argv = meta["command"]
    arms = argv[argv.index("--arms")+1:argv.index("--arms")+5] if "--arms" in argv else list("ABCD")
    require(design == assignments(scene,meta["params"][3],arms), "invalid subject assignment")
    require(scene != "townBurst" or meta["world"] == "Altis", "town geography")
    if scene in ("groupReverse","groupWide"):
        for site,_,_,direction,face in design:
            g = one([r for r in data if r[1]==site],"laneObjects")
            require(dist(g[2][:2],[6*direction,0])<.03 and abs(g[3]-(90,270)[face])<.01 and
                    dist(g[4][:2],[14*direction,1.45])<.03 and g[5:]==[0,"Land_CncWall4_F"],"group geometry")
    _, start, frame, last, ms, size = one(data,"burst")
    require(frame == last and ms >= 0 and size == n, "burst dispatch")
    if scene in GROUP:
        order = [r[1] for r in data if r[0]=="adapter"]
        expected = list(range(n))
        if (meta["params"][3]%4 in (0,3)) != (scene=="groupReverse"):
            expected.reverse()
        require(order==expected, "group order")
    _,next_frame,sim,wall = one(data,"afterBurst")
    require(next_frame == frame+1 and sim > 0 and wall >= ms-.001, "burst follow-up")
    _,count,elapsed,shots = one(data,"endBurst")
    require(window <= elapsed <= window + .3 and count == window*10 and not shots, "cutoff")
    require(sorted(r[1] for r in data if r[0]=="subject") == list(range(n)), "roster")
    for i in range(n):
        rows = [r for r in data if r[1]==i and r[0] not in ("burst","endBurst")]
        info = one(rows,"subject")
        site, arm, kind, role = info[2:6]
        require(info[2:5] == design[site][:3] and info[8] > 0 and
                (info[7] < .3 or kind == "continue"), f"inputs {info}")
        if kind in SMOKE:
            _,_,ready,separation,visible = one(rows,"smokeInput")
            require(ready and visible and abs(separation-120)<.5 and info[8] == 4, "smoke controls")
        if kind == "stay":
            require(info[15] and info[9] == "CROUCH", "expected shelter")
        if kind == "locked":
            require(not info[13], "PATH must be disabled")
        if kind == "stop":
            require(info[10] == "STOP", "expected STOP")
        if kind == "continue":
            require(info[10] == "MOVE" and 0 <= info[16] < .3, f"expected prior destination {info}")
        require(one(rows,"adapter")[3] == frame, "not a simultaneous decision")
        seq = [s for s in rows if s[0]=="feet"]
        require(len(seq)==count and all(all(s[15:17]) for s in seq) and
                all(0 < b[2]-a[2] <= .20001 for a,b in zip(seq,seq[1:])), "observation gap or locality")
        require(one(rows,"endSubject")[8:] == [True,True], "lost actor")
        hops, trace = meta["design"][1:3]
        validate_decisions(rows, "A" if not hops and arm in ("G","K","N","M","P","J") else arm, trace, hops)


def body_run(samples, goal):
    if not goal:
        return 0
    best,since = 0,None
    for t,s in samples:
        if not s[5] or dist(goal[:2],s[3][:2]) > 2.2:
            since = None
        elif since is not None:
            best = max(best,t-since)
        elif t <= 10:
            since = t
    return int(round(best,3)>=1)


def collect(meta, data):
    _,zero,frame,_,ms,n = one(data,"burst")
    _,_,sim,wall = one(data,"afterBurst")
    for i in range(n):
        rows = [r for r in data if r[1]==i and r[0] not in ("burst","endBurst","afterBurst")]
        info = one(rows,"subject")
        site,arm,kind,role = info[2:6]
        status = one(rows,"endSubject")
        actual = one(rows,"adapter")[2]
        smoke_release = first(rows,lambda s:s[0]=="smokeReleased")
        starts = [r for r in rows if r[0]=="choose"]
        pick = first(starts)
        opts = [r for r in rows if r[0]=="option" and r[2]==1]
        won = first(opts,lambda r: r[3] == "cover" and pick and r[5]==pick[19])
        events = [r[2] for r in rows if r[0]=="owner"]
        move = first(events,lambda r:r[2]=="moving")
        probes = [r for r in rows if r[0]=="probe" and r[3]==2]
        goal = pick[19] if pick and pick[19] else None
        report = first(events,lambda r:r[2] in ("holding","arrived","abandoned"))
        release = first(events,lambda r:r[2]=="released")
        full = [r for r in rows if r[0]=="feet"]
        seq = [s for s in full if s[2]<14]
        step = first(seq, lambda r: dist(r[3][:2],seq[0][3][:2]) >= .4)
        exposure = sum((b[2]-a[2])*(not a[5]) for a,b in zip(seq,seq[1:]))
        near = lambda s: bool(goal and dist(goal[:2],s[3][:2]) <= 2.2)
        final = seq[-1]
        route = sum(dist(a[3][:2],b[3][:2]) for a,b in zip(seq,seq[1:]) if report is None or zero+a[2]<report[0])
        reason = report[5] if report else ""
        position = first(full,lambda s: report and zero+s[2]>=report[0])
        step_end = first(seq, lambda s: near(s) and s[5])
        lost = step_end and any(not (near(x) and x[5]) for x in seq if x[2]>step_end[2])
        requested = first(events,lambda e:e[2]=="requested")
        moving = [e for e in events if e[2]=="moving"]
        first_protection = first(seq,lambda s:s[5])
        goal_abs = [goal[j]+info[6][j] for j in range(2)] if goal else []
        yield dict(run=meta["run"],scene=meta["params"][1],rotation=meta["params"][3],site=site,id=i,
            arm=arm,kind=kind,role=role,leader=int(info[14]),protectedInitially=int(info[15]),stance=info[9],
            smokeStatus=pick[22] if pick else "",smokeOption=int(any(o[3]=="smoke" for o in opts)),
            smokeRelease=round(smoke_release[2]-zero,3) if smoke_release else None,
            oldCommand=info[10],oldMode=info[11],burstMs=ms,nextMs=wall,nextSim=sim,choice=pick[17] if pick else "",
            status=pick[8] if pick else "",targetX=goal_abs[0] if goal else None,targetY=goal_abs[1] if goal else None,
            typed=won[6] if won else None,idx=won[8] if won else None,
            rejected=sum(r[0]=="point" and r[6]=="reserved" for r in rows),applied=actual,
            skipped=first([r[4] for r in rows if r[0]=="skip"]),method=move[4] if move else "",
            issue=round(move[0]-zero,3) if move else None,step=step[2] if step else None,
            firstRefusal=probes[0][5] if probes else None,firstLegs=len(probes[0][6]) if probes else None,
            distance=round(dist(goal[:2],[0,0]),3) if goal else None,path=round(route,3),
            arrival=report[2] if report else "",reason=reason,timeout=int(reason=="timed out"),
            reportTime=round(report[0]-zero,3) if report else None,
            reached=int(bool(report and report[2] in ("arrived","holding"))),
            by14=int(bool(report and report[0]-zero < 14)),
            blockedHop=int(any("after hop" in e[5] and "blocked" in e[5] for e in moving)),
            request=round(requested[0]-zero,3) if requested else None,legs=len(moving),
            left=int(lost) if lost is not None else None,
            release=round(release[0]-zero,3) if release else None,
            screenedAtReport=int(position[5]) if position else None,exposed=round(exposure,3),
            protection=first_protection[2] if first_protection else None,sustain=body_run([(s[2],s) for s in seq],goal),
            final=int(near(final) and final[5]),body=int(final[5]),
            claimed14=int(final[7]),claimEnd=int(status[3]),minSeparation=status[2],wallHit=int(any(r[0]=="contact" for r in rows)),
            priorMet=int(any(s[13]>=0 and s[13]<=1.5 for s in full)) if kind=="continue" else None,
            closestPrior=min(s[13] for s in full) if kind=="continue" else None,
            finalGap=full[-1][14],command=status[4],pathEnd=int(status[5]),moveEnd=int(status[6]),cap=status[7])


def proximity(meta, data):
    """Distinct pairs in the same group. Absolute horizontal positions at 10 Hz."""
    if meta["params"][1] not in GROUP:
        return
    for site in range(4):
        subjects = [s for s in data if s[0]=="subject" and s[2]==site]
        require(len(subjects)==3, "wrong group size")
        for a,b in combinations(subjects,2):
            pair = dict(run=meta["run"],scene=meta["params"][1],site=site,arm=a[3],a=a[1],b=b[1])
            seq = [[s for s in data if s[:2]==["feet",x[1]]] for x in (a,b)]
            samples = []
            for left,right in zip(*seq,strict=True):
                require(left[2]==right[2] and left[17]==right[17], "unaligned teammates")
                points = [[sub[6][j]+s[3][j] for j in range(2)] for sub,s in ((a,left),(b,right))]
                samples.append((dist(*points),left[2],left[6] or right[6],left[8] or right[8]))
            for mode,select in (("before",lambda t,m,h:t<14),("moving",lambda t,m,h:t<14 and (m or h)),
                                ("hop",lambda t,m,h:t<14 and h),("later",lambda t,m,h:t>=14)):
                closest = min(((gap,t) for gap,t,m,h in samples if select(t,m,h)), default=(None,None))
                pair[mode],pair[mode+"Time"] = closest
            yield pair


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out",type=Path)
    parser.add_argument("inputs",type=Path,nargs="+")
    args = parser.parse_args()
    args.out.mkdir(parents=True,exist_ok=False)
    all_rows, missions, ids, distances = [],[],set(),[]
    for path in paths_from(args.inputs):
        meta,data = checked(path)
        key = (meta["params"][1],meta["params"][3],meta["world"],meta["design"][1])
        require(key not in ids, "duplicate observation")
        ids.add(key)
        rows = list(collect(meta,data))
        distances.extend(proximity(meta,data))
        all_rows.extend(rows)
        for arm in sorted({r["arm"] for r in rows}):
            group = [r for r in rows if r["arm"] == arm]
            pairs = [[u,v] for u in group for v in group if u["id"]<v["id"] and u["site"]==v["site"]
                     and u["targetX"] is not None and v["targetX"] is not None]
            close = sum(dist([u["targetX"],u["targetY"]],[v["targetX"],v["targetY"]])<1.73 for u,v in pairs)
            m = dict(run=meta["run"],panel=key[0],rotation=key[1],arm=arm,actors=len(group),pairs=len(pairs),near=close,
                     ms=group[0]["burstMs"],nextMs=group[0]["nextMs"],steps=sum(r["step"] is not None for r in group),
                     contacts=sum(r["minSeparation"]<.6 for r in group))
            for metric in ("sustain","final","body","timeout","reached","exposed","claimEnd","wallHit","rejected"):
                m[metric] = sum(r[metric] for r in group)
            missions.append(m)
    print(len(ids),"missions",len(all_rows),"subjects")
    for kind,arm in sorted({(r["kind"],r["arm"]) for r in all_rows}):
        group = [r for r in all_rows if (r["kind"],r["arm"])==(kind,arm)]
        print(kind,arm,len(group),Counter(r["applied"] for r in group),
              *(sum(r[metric] for r in group) for metric in ("sustain","final","body","timeout","reached","wallHit")))
    write_table(args.out/"subjects.csv",all_rows)
    write_table(args.out/"missions.csv",missions)
    write_table(args.out/"pairs.csv",distances)


if __name__ == "__main__":
    main()
