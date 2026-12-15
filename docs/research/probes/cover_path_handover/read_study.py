"""Regenerate separate direction, ordinary snap and dry-check evidence tables."""
import argparse
from collections import defaultdict, namedtuple
import csv
import json
from pathlib import Path

from run_study import ORDERS, STUDIES, launch
from analyze import first, gap, read, summary, xy

Snap = namedtuple("Snap", """
    arm time frame event details pos yaw speed dist angle issued deadline progress suppression
    tries used next delay command owner move path cap current pressure
""")


def active_window(log, target):
    """Stop at the first loss of the observed order, even if MOVE later returns."""
    isolated = first(log, "isolated")
    if not isolated:
        return [], "no isolation"
    frames = []
    for r in log[log.index(isolated)+1:]:
        if r.tag in ("polling", "owner", "enter"):
            return frames, r.tag
        if r.tag == "CommandChanged" and r.extra != ["MOVE"]:
            return frames, "command event"
        if r.tag != "frame":
            continue
        same, held, issued, move, path = r.extra
        if not (same and held and issued and gap(issued,target)<.01 and move and path and not r.hop):
            return frames, "ownership or permission"
        if r.command != "MOVE" or r.plan != "LEADER PLANNED" or not r.dest or gap(r.dest,target)>.01:
            return frames, "command or destination"
        frames.append(r)
    return frames, "end"


def direction(log, study):
    start, selected = first(log,"enter"), first(log,"selected")
    if not start or not selected:
        return dict(boundary="no dispatch")
    frames, boundary = active_window(log, start.extra)
    d = dict(boundary=boundary, activeFrames=len(frames), fromXY=xy(start.pos),
             original=xy(selected.extra), issueHeading=start.yaw, issueSpeed=start.speed,
             originalMetres=gap(start.pos,selected.extra), actualMetres=gap(start.pos,start.extra))
    assert abs(d["originalMetres"]-d["actualMetres"]) < .01
    assert start.extra[1] == selected.extra[1]
    assert (start.extra[0] > start.pos[0]) == (study=="eastward")
    if not frames:
        return d
    step = next((r for r in frames if gap(r.pos,start.pos)>=.8),None)
    old = first(log,"beforeFree").slot
    dx = [r.pos[0]-start.pos[0] for r in frames]
    calls = [r for r in log[log.index(first(log,"return"))+1:log.index(frames[-1])+1] if r.tag=="path"]
    return dict(d, activeStart=frames[0].t, activeLast=frames[-1].t, endXY=xy(frames[-1].pos),
                activeSeconds=frames[-1].t-frames[0].t, lastState=frames[-1].state,
                firstStep=step.t if step else None, stepXY=xy(step.pos) if step else [],
                minX=min(dx), maxX=max(dx), minSlot=min(gap(r.pos,old) for r in frames),
                minOrder=min(gap(r.pos,start.extra) for r in frames),
                callbacks=[(r.t,xy(r.extra[-1]) if r.extra else []) for r in calls])


def screen(samples, at):
    if at is None:
        return None
    return next((int(not s.exposed) for s in samples if s.t >= at-.0001),None)


def protection(d, samples, shots, window):
    """Keep visibility anywhere separate from screening at the chosen goal."""
    moving = [s for s in samples if d["enter"] <= s.t < d["at"]]
    before = [s for s in moving if s.t < d.get("slowAt", d["at"])]
    # The last 10 Hz sample precedes the end of the observation window.
    release = d["release"]
    d.update(firstScreen=next((s.t for s in moving if not s.exposed),None),
             approachSamples=len(before), approachExposed=sum(s.exposed for s in before),
             screenAtOutcome=screen(samples,d["at"]), screenAtRelease=screen(samples,d["release"]),
             screenEnd=int(not samples[-1].exposed),
             finalDistance=gap([samples[-1].x,samples[-1].y],d["goal"]),
             afterReleaseShots=None if release is None else sum(release <= t < window for t in shots))
    if "slowAt" in d:
        stop = [s for s in samples if d["slowAt"] <= s.t < d["slowAt"]+d["slowSeconds"]-.00001]
        d.update(slowFromEnter=d["slowAt"]-d["enter"], slowSamples=len(stop),
                 screenedSlow=sum(not s.exposed for s in stop))


def snaps(tables, key, d, rows, t0, samples):
    events = [Snap(*r[1:]) for r in rows if r[:2] == ["cp",key["arm"]]]
    attempts = [r for r in events if r.event=="try"]
    results = [r for r in events if r.event=="result"]
    gates = [r for r in events if r.event=="gate"]
    finishes = [r for r in events if r.event=="finish"]
    assert [r.tries for r in attempts] == [r.tries for r in results] == list(range(1,len(results)+1))
    assert len(results)<=4 and len(finishes)<=1
    reasons = []
    for r in events:
        record = r._asdict()
        for field in ("time","issued","deadline","progress","suppression","next"):
            record[field] -= t0
        tables["polls"].append(dict(key,**record))
    for attempt, result in zip(attempts,results):
        why, legs, angle, accepted = result.details
        eligible = attempt.details[0] or 0 <= angle <= 35
        assert result.time >= attempt.time and accepted == (not why and eligible)
        assert attempt.used == (attempt.tries==4)
        reason = why or ("accepted" if accepted else "heading")
        reasons.append(reason)
        tables["attempts"].append(dict(key, number=attempt.tries, left=4-attempt.tries,
            time=attempt.time-t0, fromIssue=attempt.time-attempt.issued,
            toDeadline=attempt.deadline-attempt.time, pos=xy(attempt.pos), speed=attempt.speed,
            yaw=attempt.yaw, goalAngle=attempt.angle, metres=attempt.dist, corner=attempt.details[0],
            progressAge=attempt.time-attempt.progress, suppressionAge=attempt.time-attempt.suppression,
            pressure=attempt.pressure, result=reason, legs=legs, legAngle=angle,
            resultTime=result.time-t0, frames=result.frame-attempt.frame,
            screened=screen(samples,attempt.time-t0)))
    spent = [r for r in events if r.event=="poll" and not r.details[0] and r.used and r.tries==4]
    d.update(gates=len(gates), firstGate=gates[0].time-t0 if gates else None,
             attempts=len(results), reasons=" / ".join(reasons),
             finish=finishes[0].details if finishes else [],
             spentPolls=len(spent),
             stalledSpent=sum(r.time>=r.next and r.time-r.progress>=1 and r.dist<=8 for r in spent))
    if results:
        d.update(firstAttempt=attempts[0].time-t0, lastResult=results[-1].time-t0,
                 deadline=attempts[0].deadline-t0, accepted=results[-1].details[3])
        if "slowAt" in d:
            d["lastMinusSlow"] = d["lastResult"]-d["slowAt"]
    checks = [r for r in rows if r[:2]==["dry",key["arm"]]]
    assert len(checks)<=1
    for _,_,progress,deadline,before,after,why,path,angle,check,cost in checks:
        assert key["study"]=="dry" and len(results)==4 and not d["accepted"]
        assert results[-1].time <= before[0] and before[0]-progress >= 1.499
        valid = all(v[6]=="MOVE" and v[3]<=.5 and v[5]<=8 and v[0]<deadline and
                    v[10:]==[True,True,True,True,False] for v in (before,after))
        valid = valid and gap(before[2],after[2]) <= .1 and (why != "" or
                (bool(path) and gap(path[-1],d["goal"]) < .01))
        tables["feasibility"].append(dict(key,time=before[0]-t0,pos=xy(before[2]),
            dist=before[5],speed=before[3],yaw=before[4],progressAge=before[0]-progress,
            suppressionAge=before[0]-before[9],remaining=deadline-before[0],angle=angle,
            path=path,reason=why,guard=check,valid=valid,ms=cost,frames=after[1]-before[1],
            drift=gap(before[2],after[2]),screened=screen(samples,before[0]-t0)))


def export(root):
    tables = defaultdict(list)
    for study in ("reference", *STUDIES):
        for path in sorted((root/study).glob("*/detail-suddenGroupOn-*.rpt")):
            meta, rows = launch.read(path)
            t0, = [r[1] for r in rows if r[0]=="clock"]
            labels = [r[1:] for r in rows if r[0]=="cpStudy"]
            assert labels == ([] if study=="reference" else [[study,8]])
            if study in ("observe","dry"):
                count, = [r[1] for r in rows if r[0]=="cpCount"]
                assert count == sum(r[0] in ("cp","dry") for r in rows)
            for lane, log, samples, group, _ in read(path):
                d = summary(lane,log,samples,group)
                key = dict(study=study,placement=path.parent.name,rotation=d["rotation"],arm=d["arm"])
                if d["role"]=="member":
                    if study in ORDERS:
                        d.update(direction(log, study))
                    elif study in ("observe","dry"):
                        snaps(tables,key,d,rows,t0,samples)
                        if d.get("at") and d.get("goal"):
                            shots = (r[3]-t0 for r in rows if r[:3]==["event",lane["arm"],"BCR_rounds"])
                            protection(d, samples, shots, meta["params"][2])
                        for s in samples:
                            tables["samples"].append(dict(key,**s._asdict()))
                    trace = path.parent / f"{d['rotation']:02d}-{d['arm']}.jsonl"
                    with trace.open("w") as file:
                        for r in log:
                            print(json.dumps(r._asdict(),separators=(",",":")),file=file)
                tables[study].append({**key,**d})
    for name, data in tables.items():
        fields = list(dict.fromkeys(k for row in data for k in row))
        with (root/(name+".csv")).open("w",newline="") as file:
            writer = csv.DictWriter(file,fieldnames=fields)
            writer.writeheader()
            for row in data:
                writer.writerow({k:round(v,5) if isinstance(v,float) else v for k,v in row.items()})
        print(name,len(data))


if __name__=="__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory",type=Path)
    export(parser.parse_args().directory)
