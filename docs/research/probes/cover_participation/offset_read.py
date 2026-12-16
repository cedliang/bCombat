"""Reconstruct the value and cost of each assigned adjustment including missed pulses."""
import argparse
from collections import defaultdict
from math import dist
from pathlib import Path
from statistics import mean

from archive import inventory
from offset_design import CASES
from checks import read, require
from episodes import incoming
from readout import spans, subjects, window, write
from travel import progress


PIN = "a5bbdc7344dca26911402fd0a97abbd11a81b20c"
SERIES = {
    "holds": (PIN, {"offset": 12, "offsetLong": 8, "offsetSide": 8, "offset*": 4, "offsetLong*": 4}),
    "challenge": (PIN, {"offsetDuel": 12, "offsetAuto": 8, "offsetOrder": 8,
                        "offsetStock": 8, "offsetDuel*": 4}),
    "timing": ("8790256c659b3afa27a11ca0c330d224c13d3f28", {"offsetBrief": 8, "offsetBriefDuel": 8}),
}


def periods(changes):
    actual = {r[3]: r[2] for r in changes}
    if any(r[1]=="order" and r[3]==32 for r in changes):
        yield "before", 8, actual[12]
        yield "trial", actual[12], actual[32]
        yield "first", actual[12], actual[16]
        yield "after1", actual[16], actual[32]
        yield "last", 22, actual[32]
        return
    for name, start, end in (
        ("before", 8, 12), ("trial", 12, 48), ("last", 38, 48),
        ("first", 12, 16), ("after1", 16, 22), ("second", 22, 26),
        ("after2", 26, 32), ("third", 32, 36), ("after3", 36, 48)
    ):
        if end in actual and (13 not in actual or name in ("before", "trial", "last", "first")):
            yield name, actual.get(start, start), actual[end]
    if 13 in actual:
        yield "short", actual[12], actual[13]
        yield "after1", actual[16], actual[48]
    if 10 in actual:
        yield "opposed", actual[10], actual[43]


def horizontal(a, b):
    return dist(a[:2], b[:2])


def episode(track, begin, end, origin, limit):
    """Use actual displacement in both axes and keep the cost of an open pause."""
    polls = [p for p in track if begin <= p.t < end]
    last = polls[-1].body
    return dict(x=last.pos[0], y=last.pos[1], pose=last.anim,
                offset=horizontal(last.pos, origin),
                peak=max(horizontal(p.body.pos, origin) for p in polls),
                weakStill=sum(r-l for l,r,p in spans(track,begin,end,limit)
                              if p.view and (p.view.wall & 7).bit_count()<2 and p.body.speed<.3))


def pulse_rows(key, plan, pulses, seq, cutoff):
    """Keep eligibility, command, animation and exit distinct. A veto is an observed result."""
    for i, (start, end) in enumerate(plan[11]):
        first, = (p for p in pulses if p[3]==i and not p[4])
        last = next((p for p in pulses if p[3]==i and p[4]), None)
        require(round(first[2])==start and (round(last[2]) if last else -1)==end, "wrong pulse")
        require(first[5]==plan[10] and (not last or last[5]!=first[5]), "wrong direction")
        boundary = next((p[2] for p in pulses if p[3]>i), cutoff)
        direction = "left" if plan[10]=="AdjustL" else "right"
        expected = "aadj"+first[7][4:-3]+direction  # Replace amov...non with aadj...left/right.
        entry = next((p.t for p in seq if first[2]<=p.t<(last[2] if last else boundary)
                      and p.body.anim==expected), None) if not first[6] else None
        back = next((p.t for p in seq if last[2]<=p.t<boundary and p.body.anim==first[7]), None
                    ) if last and not last[6] else None
        require(not last or last[6] or not first[6], "return without entry")
        require(not last or last[6] or last[7]==expected, "wrong pose at return")
        yield dict(**key, cycle=i+1, at=first[2], command=first[5], initial=first[7],
                   task=first[8], issued=int(not first[6]), veto=first[6], adjusted=entry,
                   returnAt=last[2] if last else None, returnTask=last[8] if last else None,
                   reversed=int(not last[6]) if last else None, returnVeto=last[6] if last else None,
                   restored=back, completed=int(back is not None and entry is not None))


def journey(key, records, pulses, seq, events, rows):
    order, = (s for s in rows if s[:2]==["order",key["id"]])
    stamp, target = order[2], order[3]
    plan, gain, visit, remaining = progress(seq, target, stamp)
    prior = next(p.body for p in reversed(seq) if p.t<stamp)
    owner = [e for e in events if e[0]=="owner"]
    start = pulses[0]
    end = next(e[2] for e in rows if e[0]=="change" and e[1]=="gone")
    release = next((e for e in owner if e[2]>=start[2] and e[3][2]=="released"), None)
    return dict(**key, x0=start[14][0], y0=start[14][1], initial=start[7], cmd=start[13],
                stop=int(start[9] and start[13]=="STOP" and start[10]>=0),
                ready=int(not start[8] and start[11] and start[12]),
                offered=len(records), sent=sum(p["issued"] for p in records),
                achieved=sum(p["adjusted"] is not None for p in records),
                returns=sum(p["reversed"] or 0 for p in records),
                complete=sum(p["completed"] for p in records), atOrder=stamp,
                adjustedAtOrder=int(prior.anim.startswith("aadj")), claimedAtOrder=int(order[5]),
                release=release[2] if release else None, reason=release[3][5] if release else None,
                releaseDelay=release[2]-min(stamp,end) if release else None,
                plan=plan, gain3=gain, visit=visit, remaining=remaining,
                adjustedTravel=int(any(p.t>=stamp and p.body.anim.startswith("aadj") and p.body.speed>=.3
                                       for p in seq)),
                finalAdjusted=int(seq[-1].body.anim.startswith("aadj")), finalClaim=int(seq[-1].body.claimed))


def observe(path, results):
    meta, rows = read(path)
    _, case, duration, rotation, _, light, _ = meta["params"]
    require(case in CASES, "wrong experiment")
    changes = [s for s in rows if s[0]=="change"]
    end = min(s[2] for s in changes if s[1] in ("gone","order"))
    limit = 1.25 if light else .25
    ticks = [r[2] for r in rows if r[0]=="tick"] + [duration]
    gap = max(b-a for a,b in zip(ticks,ticks[1:]))
    require(gap<=limit,"missing interval")
    costs = [r[4] for r in rows if r[0]=="tick"]
    results["missions"].append(dict(run=meta["run"], panel=case, light=int(light), rotation=rotation,
                                    meanPollMs=mean(costs), maxPollMs=max(costs), maxGap=gap,
                                    polls=len(ticks)-1, pbo=meta["build"]["pbo_sha256"]))
    for key, plan, seq, events, shots in subjects(meta, rows):
        key["site"], key["arm"] = key["name"].split("-")
        pulses = [r for r in rows if r[:2]==["pulse",key["id"]]]
        records = list(pulse_rows(key,plan,pulses,seq,end))
        results["pulses"].extend(records)
        results["orders"].append(journey(key,records,pulses,seq,events,rows))
        results["incoming"].extend(incoming(key,events))
        poses = {e[4]:e[12] for e in events if e[0]=="shot" and not e[3]}
        for shot in shots:
            shot["pose"] = poses[shot["serial"]]
            results["shots"].append(shot)
        for phase,a,b in periods(changes):
            r = window(key,seq,shots,events,phase,a,b,limit)
            r.update(episode(seq,a,b,pulses[0][14],limit))
            adjusted = [s for s in shots if a<=s["at"]<b and s["pose"].startswith("aadj")]
            successes = [s for s in shots if a<=s["at"]<b and s["matched"]]
            r.update(opposingPrimary=sum(e[0]=="shot" and e[3] and e[5]=="primary" and a<=e[2]<b for e in events),
                     firstAdjusted=next((s["at"] for s in adjusted if s["matched"]),None),
                     heldBroad=sum(s["holding"] and (s["mask"] & 7).bit_count()>=2
                                   for s in successes) if not light else None,
                     adjustedShots=len(adjusted), adjustedHits=sum(s["matched"] for s in adjusted),
                     adjustedScreened=sum(s["matched"] and s["screen"] for s in adjusted) if not light else None,
                     broadUse=int(r["twoHits"]>0) if not light else None)
            results["windows"].append(r)


METRICS = ("screen two shoulders stillOpen weakStill joint joint2 gap hold heldIdle shifted fired "
           "used hits fullUse broadUse strictHits twoHits shelteredHits heldHits heldBroad "
           "adjustedShots adjustedHits adjustedScreened opposingPrimary opposing received near offset").split()


def average(records):
    by_arm = defaultdict(list)
    for row in records:
        by_arm[row["panel"], row["light"], row["phase"], row["site"], row["arm"]].append(row)
    for key, actors in sorted(by_arm.items()):
        yield dict(zip(("panel","light","phase","site","arm"),key), missions=len(actors),
                   **{k:mean(r[k] for r in actors) if all(r[k] is not None for r in actors)
                      else None for k in METRICS})


def paired(records, orders):
    # Compare all assignments on the same mission clock. Also flag different initial landings.
    base = {(r["run"],r["phase"],r["site"]):r for r in records if r["arm"]=="stay"}
    initial = {(o["run"],o["id"]):o for o in orders}
    for r in records:
        if r["arm"]=="stay":
            continue
        control = base[r["run"], r["phase"], r["site"]]
        a,b = (initial[x["run"],x["id"]] for x in (control,r))
        comparable = a["stop"] and b["stop"] and a["initial"]==b["initial"]
        distance = dist((a["x0"],a["y0"]),(b["x0"],b["y0"]))
        yield dict(run=r["run"], panel=r["panel"], light=r["light"], rotation=r["rotation"],
                   site=r["site"], arm=r["arm"], phase=r["phase"], actor=r["id"], control=control["id"],
                   initialGap=distance, similar=int(comparable and distance<=.10),
                   **{k:r[k]-control[k] if r[k] is not None else None for k in METRICS})


def process(paths, out):
    results = defaultdict(list)
    for path in sorted(paths):
        observe(path,results)
    missions = results["missions"]
    require(missions and len({(m["panel"],m["light"],m["rotation"]) for m in missions})==len(missions),
            "missing or repeated observation")
    results["means"] = list(average(results["windows"]))
    results["differences"] = list(paired(results["windows"],results["orders"]))
    for name, data in results.items():
        write(out,name,data)
    print(len(missions),"missions,",len(results["orders"]),"actors,",len(results["pulses"]),"scheduled cycles")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("out", type=Path)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--archive", type=Path, help="Validate and replay the recorded follow-up.")
    mode.add_argument("--runs", type=Path, nargs="+", help="Read new batches, without historical pin requirements.")
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=False)
    if args.archive:
        inventory(args.archive, args.out, SERIES)
        sources = [args.archive/name for name in SERIES]
    else:
        sources = args.runs
    process([f for p in sources for f in p.rglob("*.rpt")],args.out)
    if args.archive:
        from offset_view import render
        render(args.archive,args.out)


if __name__=="__main__":
    main()
