"""Validate a group panel and align the raw observer, owner and path records."""
import argparse
from collections import namedtuple
import csv
import json
from math import dist
from pathlib import Path

from experiment import OFFSETS, PANEL, launch, replay

reader = replay.check("VR")
Record = namedtuple("Record", """
    arm t frame tag extra pos speed yaw command state plan dest replan slot shape
    leader parent form cap peer known goal hop local stance
""")


def xy(p):
    return p[:2]


def gap(a, b):
    return dist(xy(a), xy(b))


def first(rows, tag):
    return next((r for r in rows if r.tag == tag), None)


def corner_error(path, feet):
    """Farthest interior vertex from any sampled foot position, ignoring visit order."""
    if not path or not feet:
        return None
    return max((min(gap(p,r.pos) for r in feet) for p in path.extra[1:-1]), default=None)


def read(path):
    meta, rows = launch.read(path)
    assert meta["checkout"] == launch.BASE and meta["baseline"] == replay.commit
    (_, condition, offset), = [r for r in rows if r[0] == "fpOffset"]
    assert condition == path.parent.name and offset == OFFSETS[condition]
    _, t0, _, _, _, sign = next(r for r in rows if r[0] == "clock")
    assert sign == -1 and meta["params"][1] == PANEL
    total, = [r[1] for r in rows if r[0] == "fpCount"]
    assert total == sum(r[0] in ("fp", "fpGroup") for r in rows)
    lanes = list(reader.inspect(path))
    assert len(lanes) == 9
    for lane in lanes:
        arm = lane["arm"]
        group, = [r for r in rows if r[:2] == ["fpGroup", arm]]
        assert group[4] == 0
        log = [Record(arm, round(r[2]-t0, 4), *r[3:]) for r in rows if r[:2] == ["fp", arm]]
        frames = [r for r in log if r.tag == "frame"]
        assert all(r.local for r in log)
        assert frames[0].t < -2.8 and frames[-1].t >= 13.9
        assert all(y.frame == x.frame+1 and 0 < y.t-x.t <= .2 for x,y in zip(frames,frames[1:]))
        placed = first(log, "placed")
        free = first(log, "beforeFree")
        assert gap(placed.pos, [0,0]) < .01 and placed.yaw == 270
        assert len(placed.extra) == 3
        assert all(gap(p, ref) < .02 for p, ref in zip(placed.extra, ([0,15],[-14.03,1.72],[-6.03,.27])))
        assert free.cap == 0 and first(log, "free").cap == -1 and free.known == 0
        assert free.frame == first(log, "contact").frame
        assert free.leader == int(arm >= 6)
        if arm >= 3:
            assert first(log, "paired").extra[1] == [False]*5
            intended = offset if arm >= 6 else OFFSETS["base"]
            assert gap(free.peer, intended) < .05
            assert all(gap(r.peer, intended) < .3 for r in frames if r.t >= 0)
        # Independent hook from spawn. Compare all common callbacks with the
        # original observer, which starts later and stores only endpoint range.
        paths = [r for r in log if r.tag == "path" and 0 <= r.t < 14]
        old = [r[3] for r in rows if r[:3] == ["event",arm,"BCR_path"] and 0 <= r[3][0]-t0 < 14]
        assert len(old) == len(paths)
        for (t, size, error), r in zip(old, paths):
            assert abs(t-t0-r.t) < .001 and len(r.extra) == size
            if size:
                assert abs(gap(r.extra[-1], [-14,0])-error) < .002
        assert len([r for r in log if r.tag == "return"]) == lane["nativeMoves"]
        raw = [r[3] for r in rows if r[:3] == ["event",arm,"bcombat_owner_log"] and r[3][1]=="cover"]
        phases = [r for r in log if r.tag=="owner"]
        assert [v[2] for v in raw] == [r.extra[0] for r in phases]
        late = [r for r in log if r.tag == "late"]
        assert len(late) == int(condition == "late" and arm >= 6 and lane["nativeMoves"] > 0)
        if late:
            assert first(log,"enter").t - late[0].t >= .749
        samples = [reader.Sample(*r[2:]) for r in rows if r[:2] == ["sample", arm]]
        wall = next(r[2] for r in rows if r[:2] == ["barrier", arm])
        yield lane, log, samples, (round(group[2]-t0,4),group[3]), wall


def longest_rest(log):
    """Longest slow spell after a step on the first native leg, bounded by its end."""
    moved = False
    start = None
    best = []
    for j,r in enumerate(log):
        end = r.tag == "owner" and r.extra[0] in ("abandoned", "released", "arrived", "holding")
        if r.tag != "frame" and not end:
            continue
        end = end or r.hop or not r.goal or r.command != "MOVE"
        if end or r.speed > .5:
            if start is not None and (not best or r.t-log[start].t > best[-1].t-best[0].t):
                best = log[start:j+1]
            if end:
                break
            start = None
            moved = True
        elif moved and start is None:
            start = j
    return best


def summary(lane, log, samples, group):
    free = first(log, "beforeFree")
    enter = first(log, "enter")
    issued = first(log, "return")
    owner = [r for r in log if r.tag == "owner"]
    outcome = next((r for r in owner if r.extra[0] in ("holding","arrived","abandoned")), None)
    pre = [r for r in log[:log.index(free)] if r.tag=="path"]
    d = {k: lane[k] for k in ("rotation","arm","role","maxGap","moveStand","snapped","timedOut",
                              "chosen10","chosenStay","chosenEnd","chosenTime","release","travel","firstKnown")}
    d.update(groupAt=group[0], created=first(log,"created").t, contactPos=xy(free.pos),
             yaw=free.yaw, peer=xy(free.peer), slot=xy(free.slot), dest=xy(free.dest),
             plan=free.plan, state=free.state, preCount=len(pre), preEnd=xy(pre[-1].extra[-1]) if pre and pre[-1].extra else [],
             outcome=outcome.extra[0] if outcome else "", at=outcome.t if outcome else None)
    if not issued:
        return d
    # Use append order even when the frame number or time is shared.
    i,j = log.index(enter),log.index(issued)
    assert i < j and first(log[i:j], "path") is None, "ambiguous order boundary"
    after = log[j+1:]
    interim = [r for r in log[log.index(free):i] if r.tag=="path"]
    route = first(after,"path")
    goal = issued.extra[1]
    d.update(selected=first(log,"selected").t, requested=next(r.t for r in owner if r.extra[0]=="requested"),
             enter=enter.t, returned=issued.t, issued=issued.extra[0], goal=xy(goal),
             beforeState=enter.state, beforePlan=enter.plan, afterPlan=issued.plan,
             span=issued.frame-enter.frame, beforeParent=enter.parent, afterParent=issued.parent,
             interim=[xy(r.extra[-1]) if r.extra else [] for r in interim])
    if not route or not route.extra:
        return d
    endpoint = route.extra[-1]
    feet = []
    for r in after:
        if r.hop or (r.tag=="owner" and r.extra[0] in ("abandoned","released","arrived","holding")):
            break
        if r.tag == "frame" and r.goal and r.command == "MOVE":
            feet.append(r)
    d.update(pathAt=route.t, points=len(route.extra), endpoint=xy(endpoint),
             pathPlan=route.plan, pathState=route.state, pathDest=xy(route.dest),
             toGoal=gap(endpoint,goal), toSlot=gap(endpoint,free.slot),
             toPre=gap(endpoint,pre[-1].extra[-1]) if pre and pre[-1].extra else None,
             preCornerError=corner_error(pre[-1] if pre else None, feet),
             cornerError=corner_error(route, feet), nativeFrames=len(feet),
             firstSpeed=next((r.t for r in feet if r.speed>.5),None),
             planMiss=sum(r.plan!="LEADER PLANNED" or not r.dest or gap(r.dest,goal)>.01 for r in feet),
             selfParent=sum(r.parent==r.form==0 for r in feet),
             slotAtFeet=sum(gap(r.slot,r.pos)<.01 for r in feet))
    d["physical"] = 0
    rest = longest_rest(after)
    if rest:
        stop, edge = rest[0],rest[-1]
        drift = max(gap(r.pos,stop.pos) for r in rest[:-1] if r.tag=="frame")
        resumed = edge.tag=="frame" and edge.command=="MOVE" and edge.goal and not edge.hop and edge.speed>.5
        follow = first(rest,"path")
        d.update(slowAt=stop.t, slowXY=xy(stop.pos), slowSeconds=edge.t-stop.t,
                 physical=int(edge.t-stop.t>=2 and drift<=.4), drift=drift, toEnd=gap(stop.pos,endpoint),
                 left=gap(stop.pos,goal), resume=edge.t if resumed else None,
                 nextAt=follow.t if follow else None, nextEnd=xy(follow.extra[-1]) if follow and follow.extra else [],
                 exposedSamples=sum(s.exposed for s in samples if stop.t<=s.t<edge.t))
    return d


def export(root):
    data = []
    for path in sorted(root.glob("*/detail-suddenGroupOn-*.rpt")):
        mode = path.parent.name
        for lane, log, samples, group, _ in read(path):
            row = dict(condition=mode, **summary(lane,log,samples,group))
            data.append(row)
            trace = path.parent / f"{lane['rotation']:02d}-{lane['arm']}.jsonl"
            with trace.open("w") as file:
                for r in log:
                    print(json.dumps(r._asdict(),separators=(",",":")), file=file)
    if not data:
        raise ValueError(f"no missions under {root}")
    with (root/"lanes.csv").open("w",newline="") as file:
        writer = csv.DictWriter(file,fieldnames=list(dict.fromkeys(k for row in data for k in row)))
        writer.writeheader()
        for row in data:
            writer.writerow({k: round(v,4) if isinstance(v,float) else v for k,v in row.items()})
    print(f"Validated {len(data)//9} missions, {len(data)} lanes")


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    export(parser.parse_args().directory)
