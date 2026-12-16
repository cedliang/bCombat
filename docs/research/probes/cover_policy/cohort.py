"""Compare the five-build contact matrix or the prespecified extended comparison. Keep control sides and individual workers visible."""
import argparse
from collections import Counter, defaultdict
import csv
from itertools import product
from pathlib import Path
from statistics import fmean

from audit import check
from read import dump


BUILDS = ("A", "B", "CEH", "Guarded", "Combined")
FINALISTS = ("A", "B", "CEH", "Recovery")
EXTENDED = (*BUILDS, "Recovery")
PANELS = {"closeup": ("pressure", ("encounter", "overlap")),
          "multiple": ("multiple", ("synchronous", "walking")),
          "present": ("march", ("battle", "column")),
          "urban": ("town", ("streetsA", "streetsB"))}
IDENTITY = "run side worker scenario rep".split()


def read(table, tag):
    with (table / (tag + ".csv")).open() as f:
        yield from csv.DictReader(f)


def assigned(table, names=BUILDS, panels=PANELS):
    """Select both orientations of every pairing once, including a separate A/A per build."""
    labels = {f"{key}_{a}_{b}": (key, a, b) for key in panels for a, b in product(names, repeat=2)}
    runs = {}
    for r in read(table, "ledger"):
        label = r["label"]
        if label not in labels or r["area"] != "runs":
            continue
        key, a, b = labels.pop(label)
        panel, cases = panels[key]
        check([a, b, panel, "2"] == [r[k] for k in ("base", "head", "panel", "repeat")], r, "matrix")
        check(int(r["jobs"]) == (12 if key == "closeup" else 8), r, "worker budget")
        runs[r["run"]] = (label, a, b, cases)
    check(not labels, "missing runs", list(labels))
    return runs


def partitions(table, runs, repeats=None):
    """One record per original side and scenario. The 2-cue and 3-cue subgroups share the multiple worker."""
    counts = {run:2 for run in runs} if repeats is None else repeats

    def rows(kind):
        for r in read(table, kind):
            if r["run"] not in runs or r["scenario"] not in runs[r["run"]][3]:
                continue
            key = tuple(r[f] for f in IDENTITY)
            yield key, r

    crews = defaultdict(list)
    orders = {}
    requests = defaultdict(list)
    samples = defaultdict(list)
    for key, r in rows("members"):
        crews[key, r["trial"]].append(r)
    for key, r in rows("offers"):
        orders[key, r["trial"], r["member"]] = r
    for key, r in rows("departures"):
        requests[key, r["trial"], r["member"]].append(r)
    for key, g in rows("groups"):
        crew = crews.pop((key,g["trial"]))
        check([m["member"] for m in crew] == list(map(str,range(int(g["n"])))), key, "roster")
        offers = [orders.pop((key,g["trial"],m["member"])) for m in crew]
        tasks = [requests.pop((key,g["trial"],m["member"]),[]) for m in crew]
        check(all(int(m["admitted"]) == len(t) for m,t in zip(crew,tasks)), key, "requests")
        samples[key].append((g, crew, offers, tasks))
    check(not crews and not requests and not orders, "missing group")
    seen = Counter()
    for key, lanes in sorted(samples.items()):
        info = dict(zip(IDENTITY, key, strict=True))
        case, run = info["scenario"], info["run"]
        label, a, b, _ = runs[run]
        check(1<=int(info["rep"])<=counts[run], key)
        seen[run, case, info["rep"], info["side"]] += 1
        build, other = (a,b) if info["side"] == "base" else (b,a)
        n = 4 if case in ("column","streetsA","streetsB") else 9
        check(sorted(int(g["trial"]) for g,*_ in lanes) == list(range(n))
              and all(g["build"] == build for g,*_ in lanes), key, "worker lanes")
        info.update(label=label, build=build, opponent=other, control=int(a == b))
        if case in ("synchronous","walking"):
            for k in (2,3):
                subset = [x for x in lanes if x[0]["role"].endswith("Pair") == (k == 2)]
                check(len(subset) == 3*(k-1), key, "cue sizes")
                yield dict(info, cues=k), subset
        else:
            yield dict(info, cues=0), lanes
    expected = Counter((run,c,r,s) for run, (_,_,_,cases) in runs.items()
                       for c,r,s in product(cases,map(str,range(1,counts[run]+1)),("base","head")))
    check(expected == seen, "scene/worker mismatch", expected-seen, seen-expected)


def describe(meta, lanes):
    """Summarise original assignments. Keep active travel, exposure, late activity and timing separate."""
    groups = [g for g,*_ in lanes]
    actors = [m for _,crew,_,_ in lanes for m in crew]
    moves = [t for *_,tasks in lanes for requests in tasks for t in requests]
    offers = [o for _,_,crew,_ in lanes for o in crew]
    row = dict(meta, groups=len(groups), actors=len(actors))
    for field in ("groupOK","togetherAtLull","togetherAtEdit","group20","activeOrNear","allUnderOrder",
                  "oldGroup","oldCarriers","oldLeader","oldReplay","oldFlip","oldSingle","oldUntouched"):
        if all(g.get(field) not in (None,"","na") for g in groups):
            row[field] = sum(int(g[field]) for g in groups)
    if all(len(crew) == 2 for _,crew,_,_ in lanes):
        row["joint"] = sum(int(g["bothOK"]) for g in groups)
        row["arrivedJoint"] = sum(int(g["arrivalBothOK"]) for g in groups)
        row["ownedJoint"] = sum(int(g["ownedBothOK"]) for g in groups)
        row["joint3"] = sum(int(g["longPairOrder"]) for g in groups)
    if meta["cues"]:
        count = meta["cues"]
        # The first k are the participants, irrespective of cue order.
        for g,crew,_,tasks in lanes:
            k = tasks[:count]
            opening = [ts[0] for ts in k if ts and float(ts[0]["sec"]) == 0
                       and ts[0]["trigger"] == "incoming fire" and ts[0]["winner"] == "cover"
                       and ts[0]["decision"] == "ready" and ts[0]["placed"] == ts[0]["admits"] == "1"]
            row["opened"] = row.get("opened",0) + int(len(opening)==count)
            good = sum(t["firstScreen"]!="na" for t in opening)
            row["joint"] = row.get("joint",0) + int(good == count and g["groupOK"]=="1")
            for metric,field in (("arrivedJoint","screenArrival"),("ownedJoint","screenBeforeEnd")):
                observed = sum(int(t[field]) for t in opening)
                row[metric] = row.get(metric,0) + int(observed == count and g["groupOK"]=="1")
        row["uncued"] = sum(len(crew)-count for _,crew,_,_ in lanes)
        row["uncuedMiss"] = sum(m["traveled"]=="0" for _,crew,_,_ in lanes for m in crew[count:])
    for role in ("leaders","followers"):
        people = [m for m in actors if (m["member"] == "0") == (role=="leaders")]
        row[role] = len(people)
        row[role+"Screen"] = sum(int(m["strict"]) for m in people)
        row[role+"Travel"] = sum(int(m["traveled"]) for m in people)
    for field in ("selected","admitted","starts","decisions","searches","wait","conditionalWalk","reconsidered",
                  "displaced","cut","hopReplaced","strict","gapScreen","screenArrival","screenBeforeEnd","traveled","contactShots","laterContactShots",
                  "laterHeldScreens","flip","endStop","free"):
        if all(m[field] != "na" for m in actors):
            row[field] = sum(int(m[field]) for m in actors)
    row["extra"] = sum(max(0,int(m["admitted"])-1) for m in actors)
    row["noIssue"] = sum(t["first"]=="na" for t in moves)
    row["cutMiss"] = sum(t["activeCut"]=="1" and t["first"]=="na" for t in moves)
    row["hop"] = sum(t["method"]=="hop" for t in moves)
    row["whole"] = sum(t["hopKind"]=="whole" for t in moves)
    row["opening"] = sum(t["hopKind"]=="opening" for t in moves)
    row["singleHop"] = sum(int(t["singleHop"]) for t in moves)
    row["snap"] = sum(int(t["snap"]) for t in moves)
    row["followedByTravel"] = sum(int(t["followedByTravel"]) for t in moves)
    row["arrived"] = sum(t["arrival"]!="na" for t in moves)
    row["screen3"] = sum(float(m["best"])>=3 for m in actors)
    row["old"] = sum(m["endResult"]=="old goal instead" for m in actors)
    row["slow"] = sum(m["endResult"]=="insufficient gain" for m in actors)
    row["noPlan"] = sum(m["endResult"]=="no active plan" for m in actors)
    row["screenOrder"] = sum(m["strict"]==m["traveled"]=="1" for m in actors)
    row["ownedOrder"] = sum(m["screenBeforeEnd"]==m["traveled"]=="1" for m in actors)
    row["firedAfter"] = sum(int(m["laterContactShots"])>0 for m in actors)
    row["heldFire"] = sum(int(m["laterHeldScreens"])>0 for m in actors)
    row["inactive"] = sum(m["strict"]=="1" and float(m["blindStill"])>=10 and
                          m["laterContactShots"]=="0" for m in actors)
    row["slowLull"] = sum(float(m["lullGain"])<=10 for m in actors)
    for field in ("still","blindStill","exposed","heldTime","visibleTime","lullGain","lullMetres"):
        row[field] = round(fmean(float(m[field]) for m in actors),3)
    row["offered"] = sum(r["window"]!="absent" for r in offers)
    for label, sample in (("early",[o for o in offers if o["window"]=="full"]),
                          ("matched",[o for o in offers if o["matched"]=="1"])):
        row[label] = len(sample)
        row[label+"By5"] = sum(int(o["by5"]) for o in sample)
        row[label+"Owned10"] = sum(int(o["beforeEnd10"]) for o in sample)
        row[label+"By10"] = sum(int(o["by10"]) for o in sample)
        row[label+"Mean10"] = round(fmean(float(o["capped"]) for o in sample),3) if sample else ""
    return row


def separate(table):
    """Independent comparisons. Keep the host-pressure measurements and the smaller pool separate."""
    spec = {
        "blocks": ("town", ("streetsB",), 4, 8),
        "farther": ("distance", ("synchronous","walking"), 2, 8),
        "junction": ("multiple", ("synchronous","walking"), 3, 12),
        "holds_pair": ("pressure", ("encounter",), 6, 12),
        "holds_town": ("town", ("streetsA","streetsB"), 3, 12),
        "quiet_town": ("town", ("streetsA","streetsB"), 2, 8),
        "inplay": ("pressure", ("encounter","overlap"), 2, 12),
        "objective": ("updates", ("unchanged","refreshing","drifting"), 2, 12),
    }
    runs, counts, panels = {}, {}, {}
    for receipt in read(table, "ledger"):
        if receipt["area"] != "runs":
            continue
        label = receipt["label"]
        if label.count("_")<2:
            continue
        key,a,b = label.rsplit("_",2)
        if key not in spec:
            continue
        scene,cases,count,jobs = spec[key]
        check([a,b,scene,str(count),str(jobs)]==[receipt[x] for x in ("base","head","panel","repeat","jobs")],
              label, "separate comparison identity")
        run = receipt["run"]
        runs[run] = label,a,b,cases
        counts[run] = count
        panels[run] = key
    samples = defaultdict(list)
    for info,lanes in partitions(table,runs,counts):
        arm,opponent = info["build"],info["opponent"]
        role = info["side"] if info["control"] else "direct"
        samples[panels[info["run"]],arm,opponent,info["scenario"],info["cues"],role].append((info,lanes))
    for (key,arm,opponent,scene,cues,role),cases in sorted(samples.items()):
        labels = sorted({w["label"] for w,_ in cases})
        expected = spec[key][2]
        check(set(labels)=={f"{key}_{arm}_{opponent}", f"{key}_{opponent}_{arm}"}
              and len(cases)==expected*len(labels), labels, scene, "opposite orientation or control absent")
        rows = [lane for _,lanes in cases for lane in lanes]
        out = describe(dict(label=key,scenario=scene,cues=cues,build=arm,opponent=opponent,arm=role,
                            missions=len(cases),commands=" ".join(labels)),rows)
        if key=="farther":
            people = [m for _,crew,_,_ in rows for m in crew]
            uncued = [m for _,crew,_,_ in rows for m in crew[cues:]]
            out["missed20"] = sum(m["traveled20"]=="0" for m in people)
            out["uncuedMiss20"] = sum(m["traveled20"]=="0" for m in uncued)
            out["rightSlow20"] = sum(m["traveled20"]=="0" and m["plan20"]=="1" for m in people)
            out["late"] = sum(m["traveled20"]=="0" and m["traveled"]=="1" for m in people)
            out["uncuedLate"] = sum(m["traveled20"]=="0" and m["traveled"]=="1" for m in uncued)
            out["stillMissed"] = out["missed20"]-out["late"]
            out["newMiss"] = sum(m["traveled20"]=="1" and m["traveled"]=="0" for m in people)
            check(out["stillMissed"]+out["newMiss"]==len(people)-out["traveled"],labels,"late counts")
        yield out


def subset(blocks, names):
    """Include only directed pairings within this set. Preserve the original control sides."""
    all_lanes = defaultdict(list)
    missions = Counter()
    for info, lanes in blocks:
        if info["build"] not in names or info["opponent"] not in names:
            continue
        arm = "direct" if not info["control"] else info["side"]
        key = info["scenario"], info["cues"], info["build"], arm
        all_lanes[key].extend(lanes)
        missions[key] += 1
    summary = []
    for (case, cues, build, arm), group in sorted(all_lanes.items()):
        meta = dict(scenario=case,cues=cues,build=build,arm=arm,missions=4*(len(names)-1) if arm=="direct" else 2)
        check(missions[case,cues,build,arm] == meta["missions"], case, build, arm, "worker count")
        summary.append(describe(meta,group))
    return summary


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("tables", type=Path)
    p.add_argument("--with-recovery", action="store_true",
                   help="Require the full six-build campaign. This was outside the delivered sample.")
    args = p.parse_args()
    sets = [("cohort", BUILDS)]
    if args.with_recovery:
        sets = [("cohort", EXTENDED), ("initial_cohort", BUILDS), ("finalists", FINALISTS)]
    extra = list(separate(args.tables))
    if extra:
        dump(args.tables / "separate.csv", extra)
    blocks = list(partitions(args.tables, assigned(args.tables, sets[0][1])))
    workers = [describe(info, lanes) for info,lanes in blocks]
    dump(args.tables / "contact_missions.csv", workers)
    for tag, names in sets:
        data = subset(blocks, names)
        dump(args.tables / (tag+".csv"), data)
        print(tag, len(names), "builds", len(data), "cohort rows")
