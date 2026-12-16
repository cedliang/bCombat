"""Describe observed mechanisms and outcomes per arm, preserving separate scenarios and controls."""
import argparse
from collections import Counter, defaultdict
import csv
import json
from pathlib import Path
from statistics import fmean

from audit import check
from read import dump
from review import ORDER

PANELS = {"bench_departing", "bench_basis", "bench_updates", "bench_return", "bench_pressure", "bench_policy", "bench_multiple", "bench_distance", "bench_march", "bench_town"}
KEY = "run side worker bench scenario rep trial".split()


def describe(table):
    def rows(kind):
        with (table / (kind + ".csv")).open() as f:
            for r in csv.DictReader(f):
                if r["bench"] not in PANELS or (r["bench"] == "bench_policy"
                        and r["scenario"] not in ("synchronous", "walking", "delayed")):
                    continue
                yield tuple(r[x] for x in KEY), r

    by_actor = defaultdict(Counter)
    for k, r in rows("events"):
        if r["event"] not in ("claim", "owner"):
            continue
        j = int(r["member"])
        c = by_actor[k, j]
        d = json.loads(r["data"])
        if r["event"] == "claim":
            anchor, spot, point, shared, roster = d
            c["claims"] += 1
            if point and roster[j][3] == 1:
                c["alonePlan"] += 1
                c["aloneShared"] += int(shared)
            # Only the later release can use this particular anchor.
            c["anchored"] = int(anchor >= 0 and anchor != j)
        elif d[0] == "cover":
            c["deferred"] += d[1] == "deferred"
            c["lateVeto"] += d[1] == "abandoned" and d[3] == "movement command before launch"
            c["returnVeto"] += d[1] == "abandoned" and d[3] == "waypoint return changed"
            if d[1] == "released":
                c["anchoredSelf"] += c["anchored"] and d[2] == "doFollow self"
                c["anchored"] = 0
    for k, r in rows("departures"):
        c = by_actor[k, int(r["member"])]
        if r.get("basisUsed"):
            for f in ("basisStored","basisEligible","basisUsed"):
                c[f] += int(r[f])
            if r["basisUsed"]=="1":
                c["basisApproach"] += int(r["basisApproach"])
                c["basisTravel"] += int(r["traveled"])
        c["hop"] += r["method"] == "hop"
        c["native"] += r["method"] not in ("hop","")
        c["noIssue"] += r["first"] == "na"
        c["arrivals"] += r["arrival"] != "na"
        c["cutMiss"] += int(r["activeCut"]) and r["first"] == "na"
    crews = defaultdict(list)
    tags = defaultdict(list)
    for k, m in rows("members"):
        c = by_actor[k, int(m["member"])]
        check(c["claims"] == int(m["claimCount"]) and
              c["hop"] + c["native"] == int(m["starts"]) and
              c["noIssue"] + int(m["starts"]) == int(m["admitted"]), k, m["member"], "call chain")
        for field in ("selected","admitted","starts","searches","decisions","displaced","cut",
                      "wait","conditionalWalk","reconsidered","flip","endStop","free","traveled"):
            c[field] = int(m[field])
        c["repeated"] = max(0, c["admitted"] - 1)
        c["missedDuty"] = 1 - c["traveled"]
        crews[k].append(m)
        tags[k].append(c)
    samples = defaultdict(list)
    for k, g in rows("groups"):
        crew = crews.pop(k)
        check(len(crew) == int(g["n"]) and int(g["groupOK"]) <= min(int(m["traveled"]) for m in crew),
              k, "group result")
        a, b = sorted(g["pair"].split("-"), key=lambda v: (ORDER.index(v) if v in ORDER else len(ORDER),v))
        first = g["build"] == a if a != b else g["side"] == "base"
        arm = "before" if first else "after"
        samples[g["bench"],g["scenario"],a,b,arm].append((g,crew,tags.pop(k)))
    check(not crews and not tags, "orphaned soldiers")
    for (bench, scenario, a, b, arm), sample in sorted(samples.items()):
        groups = [g for g, _, _ in sample]
        people = [m for _, crew, _ in sample for m in crew]
        row = dict(bench=bench, scenario=scenario, baseline=a, comparison=b, arm=arm,
                   build=groups[0]["build"], missions=len({(g["run"],g["worker"]) for g in groups}),
                   groups=len(sample), actors=len(people))
        if bench == "bench_updates":
            for field in ("clockMoves","clockPending","clockHeld","clockDeferred","alignmentVeto","orderVeto"):
                row[field] = sum(int(m[field]) for m in people)
            row["clockActors"] = sum(int(m["clockPending"])>0 for m in people)
            row["changes"] = (0 if scenario=="unchanged" else 15)*len(groups)
            row["worstLag"] = max(float(m["clockLag"]) for m in people)
            row["onEarlierPlan"] = sum(m["endResult"]=="old goal instead" for m in people)
        codes = [c for _,_,role in sample for c in role]
        if bench == "bench_basis":
            for field in ("basisStored","basisEligible","basisUsed","basisApproach","basisTravel"):
                row[field] = sum(c[field] for c in codes)
            row["basisGroups"] = sum(any(c["basisUsed"] for c in group) for _,_,group in sample)
        for field in ("selected admitted claims hop native noIssue arrivals repeated decisions searches displaced cut cutMiss "
                      "wait conditionalWalk alonePlan aloneShared anchoredSelf lateVeto returnVeto deferred reconsidered "
                      "flip endStop free traveled").split():
            row[field] = sum(c[field] for c in codes)
        for field in ("admitted", "wait", "conditionalWalk", "aloneShared", "anchoredSelf", "deferred",
                      "reconsidered", "lateVeto", "missedDuty"):
            row[field+"Groups"] = sum(any(c[field] for c in group) for _,_,group in sample)
        # Successes are counted on all assignments, regardless of which
        # behaviours ran. These are frequencies, not attributed recoveries.
        old = bench == "bench_return"
        for field in ("groupOK","bothOrder","allTraveled","together"):
            row[field] = sum(int(g[field]) for g in groups)
        for label, crew in (("leader", [m for m in people if m["member"] == "0"]),
                            ("followers", [m for m in people if m["member"] != "0"])):
            row[label+"N"] = len(crew)
            row[label+"Screen"] = sum(int(m["safe" if old else "strict"]) for m in crew)
            row[label+"Travel"] = sum(int(m["traveled"]) for m in crew)
        if not old:
            for field in ("bothOK", "longPairOrder", "togetherAtLull", "togetherAtEdit", "activeOrNear"):
                if all(g.get(field, "") not in ("", "na") for g in groups):
                    row[field] = sum(int(g[field]) for g in groups)
            for field in ("exposed", "still", "blindStill", "heldTime", "visibleTime", "lullGain", "lullMetres"):
                times = [float(m[field]) for m in people if m[field] not in ("", "na")]
                if times:
                    row[field] = round(fmean(times), 3)
            row["inactiveHold"] = sum(m["strict"] == "1" and float(m["blindStill"]) >= 10 and
                                      int(m["laterContactShots"]) == 0 for m in people)
            for field in ("hopReplaced", "contactShots", "laterContactShots", "laterHeldScreens"):
                if all(m[field] != "na" for m in people):
                    row[field] = sum(int(m[field]) for m in people)
            row["firedAfter"] = sum(int(m["laterContactShots"]) > 0 for m in people)
            row["firedAndMoved"] = sum(int(m["laterContactShots"]) > 0 and m["traveled"] == "1" for m in people)
        yield row


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("tables", type=Path)
    args = parser.parse_args()
    result = list(describe(args.tables))
    dump(args.tables / "incidence.csv", result)
    print(len(result), "build and assignment summaries")
