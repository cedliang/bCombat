"""Frame measurements in a quiet lane, relative to a settled pre-command reference."""
from math import dist
from statistics import median

from checks import require
from readout import write


def coordinates(row):
    _,_,_,_,_,_,_,_,root,eye,(left,right,pelvis,chest),*_ = row
    feet = [(a+b)/2 for a,b in zip(left,right)]
    return {"root":root,"eye":eye,"feet":feet,"pelvis":pelvis,"chest":chest,"left":left,"right":right,
            "relative":[e-f for e,f in zip(eye,feet)],"offset":[e-p for e,p in zip(eye,root)]}


def centre(rows):
    require(bool(rows),"empty pose interval")
    values = [coordinates(r) for r in rows]
    return {k:[median(p[a] for p in (v[k] for v in values)) for a in range(3)] for k in values[0]}


def horizontal(point, ref):
    return dist(point[:2], ref[:2])


def stages(meta, rows):
    _,panel,window,rotation,_,_,specs = meta["params"]
    ts = [s[2] for s in rows if s[0]=="tick"]
    require(all(a<b for a,b in zip(ts,ts[1:])) and ts[0]<.25 and ts[-1]>=window-.25,"bad pose clock")
    signals = [r for r in rows if r[0]=="signal"]
    n = {"fineRepeat":6,"fineLock":2,"cycles":6,"restricted":2,"fineAfter":3,"after":3}.get(panel,4)
    require([s[1] for s in signals]==list(range(n)) and
            all(0<=s[2]-s[3]<.2 for s in signals),"pose signals")
    start,reset = (s[2] for s in signals[:2])
    if n==4:
        again,order = (s[2] for s in signals[2:])
    else:
        again = 7
        order = signals[-1][2] if panel in ("after","fineAfter") else window
    for i,spec in enumerate(specs):
        entry, = (s for s in rows if s[:2]==["subject",i])
        require(entry[2]==spec and entry[3] and entry[4],"pose setup")
        track = [s for s in rows if s[:2]==["pose",i]]
        require([r[2] for r in track]==ts and all(r[15] and r[16] for r in track),"pose frames")
        name,pose,verb,token,guard = spec
        label = entry[3].lower()
        def interval(a,b):
            return [t for t in track if a<=t[2]<b]
        before = interval(.5,start)
        neutral = centre(before)
        active = interval(start,reset)
        retry = interval(again,min(8.1,order))
        travel = interval(order,window)
        hit = lambda t:t[3].lower()==label
        def elapsed(tests):
            return next((t[2]-order for t in travel if tests(t)),None)
        key = dict(run=meta["run"],panel=panel,rotation=rotation,id=i,name=name,pose=pose,
                   command=verb,token=token,guard=guard,initial=before[-1][3],requested=label)
        result = dict(**key,frames=len(track),maxGap=max(b-a for a,b in zip(ts,ts[1:])),
            transitions=sum(r[:2]==["changed",i] for r in rows),
            first=next((r[2]-start for r in active if hit(r)),None),
            active=sum(b[2]-a[2] for a,b in zip(track,track[1:]) if start<=a[2]<reset and hit(a)),
            reentered=int(any(hit(r) for r in retry)),atOrder=int(hit(retry[-1])),
            lastAfter=max((r[2]-order for r in travel if hit(r)),default=None),
            plan=elapsed(lambda t:t[11]=="MOVE" and t[17]=="LEADER PLANNED" and t[18]<1.5),
            advance=elapsed(lambda t:t[8][1]-neutral["root"][1]>=3),
            visit=elapsed(lambda t:horizontal(t[8],[0,12])<1.5),
            orderPos=retry[-1][8],endCmd=track[-1][11],path=int(track[-1][13]),endPose=track[-1][3])
        for code,segment in (("on",interval(start+1,reset-.1)),("off",interval(reset+1.2,again-.1)),
                             ("repeat",interval(again+.6,min(8.1,order)))):
            summary = centre(segment)
            result[code+"Pose"] = segment[-1][3]
            result[code+"Lean"] = max(abs(t[6]) for t in segment)
            for limb in ("relative","offset","eye","pelvis","chest","root","feet"):
                result[code+limb+"X"] = summary[limb][0]-neutral[limb][0]
            result[code+"eyeZ"] = summary["eye"][2]-neutral["eye"][2]
            for limb in ("root","left","right"):
                result[code+limb+"Max"] = max(horizontal(coordinates(t)[limb],neutral[limb]) for t in segment)
        for limb in ("relative","offset","eye","feet","root"):
            result["peak"+limb] = max(horizontal(coordinates(t)[limb],neutral[limb]) for t in active)
        result["maxRoot"] = max(horizontal(t[8],neutral["root"]) for t in track if t[2]<order)
        result["normalAfter"] = int(interval(6,7)[-1][3].lower()==entry[4].lower())
        result["normalEnd"] = int(track[-1][3].lower()==entry[4].lower())
        result["adjustedEnd"] = int(track[-1][3].startswith("aadj"))
        result["maxLean"] = max(abs(t[6]) for t in track)
        result["heldStop"] = int(all(t[11]=="STOP" for t in track))
        result["pathLocked"] = int(all(not t[13] for t in track))
        result["firstMove"] = elapsed(lambda t:t[8][1]-neutral["root"][1]>.4)
        result["adjustedTravel"] = int(any(t[3].startswith("aadj") and t[12]>.5 for t in travel))
        result["after"] = horizontal(track[-1][8],neutral["root"])
        yield result


def run(files, out):
    from checks import read
    records = []
    for path in files:
        records.extend(stages(*read(path)))
    require(records and len({(r["panel"],r["rotation"],r["id"]) for r in records})==len(records),
            "missing or repeated pose inputs")
    out.mkdir(parents=True,exist_ok=False)
    write(out,"poses",records)
    print(len(records),"pose sequences")


if __name__=="__main__":
    from pathlib import Path
    import sys
    run(sorted(path for source in sys.argv[2:] for path in Path(source).rglob("*.rpt")),Path(sys.argv[1]))
