"""Describe matched assignments, with separate signs by worker pair and comparison order."""
import argparse
from collections import defaultdict
import csv
import json
import math
from pathlib import Path
import statistics

from audit import check
from read import dump
from review import ORDER


def slices(r, s):
    yield "all"
    scene = r["scenario"]
    if any(int(x["leadIntact"]) for x in (r, s)):
        yield "native-point" if r["point"] == "1" else "native-turn"
    if scene in ("synchronous", "walking"):
        yield "n" + r["n"]
    if r["bench"] == "bench_progress":
        yield "size-"+r["n"]
        if r["gateChanged"]==s["gateChanged"]=="1":
            yield "edited"
    if r["bench"] in ("bench_multiple","bench_distance"):
        if r["role"].endswith("Pair"):
            yield "two-cues"
        else:
            yield "three-cues"
            yield "three-cues-" + r["n"]
            if r["threeOpened"] and s["threeOpened"]:
                yield "three-chosen"
                yield "three-chosen-" + r["n"]
    if scene in ("synchronous", "walking", "overlap"):
        if r["n"] == "2" and r["openedTogether"] and s["openedTogether"]:
            yield "same-opening"
            if r.get("mateGoal") and s.get("mateGoal") and math.dist(r["mateGoal"],s["mateGoal"]) <= 1:
                yield "same-opening-near"
                if {r["mateFirstHop"],s["mateFirstHop"]} == {0,1} and r["mateWalk"]+s["mateWalk"] == 1:
                    yield "same-opening-switch"
    if r["bench"] == "bench_promotion" and all(x["actingAlone"] == x["leaderAway"] == "1" for x in (r,s)):
        yield "promoted-" + r["role"]
    if r["bench"] in ("bench_stride","bench_running","bench_motion"):
        yield "role-" + r["role"]
        if r["flew"] == s["flew"] == "1":
            yield "active-" + r["role"]
    if r["bench"] == "bench_departing":
        yield "role-" + r["role"]
        if r["role"] != "untreated" and all(int(x["followupAlone"]) for x in (r,s)):
            yield "isolated-" + r["role"]
        if all(int(x["onIssue"]) for x in (r,s)):
            yield "issue-" + r["role"]
    if scene == "delayed":
        kind = "short" if r["role"] == "brief" else "timeout" if r["role"] == "long" else "intervention"
        yield kind
        if r["bench"] == "bench_policy" and all(
                m["resumeSeen"] == "1" and m["inputRequired"] == m["inputSeen"] for m in (r,s)):
            yield "observed-"+kind
    if r["bench"] in ("bench_pending", "bench_anchor", "bench_refresh"):
        yield "role-" + r["role"]
        if r["mateHeld"] == s["mateHeld"] == "1":
            yield "partner-claimed-" + r["role"]
        if r["atProbe"] == s["atProbe"] == "1":
            yield "at-probe-" + r["role"]
            if r["leadPending"] == s["leadPending"] == "1":
                yield "leader-pending-" + r["role"]
    if scene == "activity":
        if r["matched"] == "1":
            yield "matched-point" if r["point"] == "1" else "matched-turn"
    if scene == "second" and r["role"] in ("away", "again", "apart"):
        if all(x["firstReturn"] == x["firstFree"] == x["secondAlone"] == x["anchored"] == x["sameGroup"] == "1"
               for x in (r, s)):
            yield "matched-away"
    if r["bench"] in ("bench_returning", "bench_later", "bench_regroup", "bench_rejoined") and r["heldAcross"] == s["heldAcross"] == "1":
        yield "overlapping-" + r["role"]
    if r["bench"] == "bench_cycle" and r["returnAway"] == s["returnAway"] == "1":
        yield "returned-" + r["role"]
    if scene in ("second", "control", "activity", "revision", "restriction", "rivals", "recheck", "inherit", "untouched"):
        yield "personal" if r["personal"] == "1" else "team" if r["point"] == "1" else "turn"
    if scene == "revision" and r["role"] in ("edit", "advance", "replace", "shift", "settled"):
        yield "new-goal"
    if scene in ("second", "inherit", "control", "untouched", "paired", "private", "walking", "synchronous",
                 "overlap", "alternatives", "window"):
        yield "role-" + r["role"]


def load(table):
    def rows(name):
        with (table / (name + ".csv")).open() as f:
            yield from csv.DictReader(f)
    def key(r):
        return r["run"], r["bench"], r["scenario"], r["rep"], r["trial"]
    members = defaultdict(list)
    for m in rows("members"):
        members[key(m), m["side"]].append(m)
    requests = defaultdict(list)
    for task in rows("departures"):
        requests[key(task), task["side"], int(task["member"])].append(task)
    pairs = defaultdict(list)
    for row in rows("groups"):
        crew = members.pop((key(row), row["side"]))
        check([x["member"] for x in crew] == [str(i) for i in range(int(row["n"]))], row["run"])
        tasks = [requests.pop((key(m), m["side"], i), []) for i, m in enumerate(crew)]
        check(all(int(m["admitted"]) == len(items) for m, items in zip(crew, tasks)), row["run"], "requests")
        row["unissued"] = sum(t["first"] == "na" for items in tasks for t in items)
        row["extraRequests"] = sum(max(0, len(items) - 1) for items in tasks)
        row["noTravelCut"] = sum(int(t["activeCut"]) for items in tasks for t in items if t["first"] == "na")
        row["claimsNoTravel"] = sum(t["claimAt"] != "na" and t["first"] == "na" for items in tasks for t in items)
        row["allArrivals"] = sum(t["arrival"] != "na" for items in tasks for t in items)
        if row["scenario"] in ("synchronous", "walking", "overlap"):
            def opening(items):
                return bool(items and float(items[0]["sec"]) == 0 and items[0]["trigger"] == "incoming fire" and
                            items[0]["winner"] == "cover" and items[0]["decision"] == "ready" and
                            items[0]["placed"] == items[0]["admits"] == "1")
            first = tasks[:2]
            if row["bench"] in ("bench_multiple","bench_distance") and not row["role"].endswith("Pair"):
                selected = [items[0] for items in tasks[:3] if opening(items)]
                row["threeOpened"] = int(len(selected) == 3)
                row["startsOfThree"] = sum(x["first"] != "na" for x in selected)
                row["safeOfThree"] = sum(x["firstScreen"] != "na" for x in selected)
                row["threeOK"] = int(row["safeOfThree"] == 3 and row["groupOK"] == "1")
            row["openedTogether"] = int(len(first) == 2 and all(opening(items) for items in first))
            if row["openedTogether"]:
                for prefix, (task, *_) in zip(("lead", "mate"), first):
                    row[prefix + "Issued"] = int(task["first"] != "na")
                    row[prefix + "Arrived"] = int(task["arrival"] != "na")
                    if row.get("strict"):
                        row[prefix + "OpeningGoal"] = int(task["firstScreen"] != "na")
                        row[prefix + "OpeningDelay"] = task["toFirstScreen"]
                if row.get("strict"):
                    row["openingResult"] = row["leadOpeningGoal"] * row["mateOpeningGoal"] * int(row["groupOK"])
                    row["openingWithArrival"] = row["openingResult"] * row["leadArrived"] * row["mateArrived"]
                    mate = first[1][0]
                    row.update(mateFirstHop=int(mate["method"] == "hop"), mateWalk=int(mate["conditionalWalk"]),
                               mateGoal=json.loads(mate["dest"])[:2], mateWhole=int(mate["hopKind"] == "whole"),
                               mateOpeningHop=int(mate["hopKind"] == "opening"), mateSingleHop=int(mate["singleHop"]),
                               mateReplaced=int("order replaced" in mate["why"]))
                    # Both members chose cover at the opening.
                    # A later request cannot make the first one successful.
                    onset = [float(items[0]["toFirstScreen"]) if items[0]["firstScreen"] != "na"
                             else float("inf") for items in first]
                    check(min(onset) >= 0, row["run"], "screen precedes the request")
                    row["firstPair5"] = int(max(onset) <= 5 and row["openingResult"])
                    row["firstPair10"] = int(max(onset) <= 10 and row["openingResult"])
                    row["firstWait10"] = statistics.fmean(min(10, sec) for sec in onset)
                    row["bothAfterRetry"] = int(row["bothOK"]) - row["openingResult"]
                    check(row["bothAfterRetry"] in (0, 1), row["run"], "first result without a later screen")
        row["hasStart"] = float(row["start"]) > 0
        row["mateStart"] = int(float(row["pStart"]) > 0) if row["pStart"] != "na" else ""
        row["bothEarly"] = int(row["early"]) * int(row["pEarly"]) if row["pEarly"] != "na" else ""
        for field in "selected held shots heldShots displaced cut starts admits decisions searches replayed lost conditionalWalk".split():
            row["all_" + field] = sum(int(r[field]) for r in crew)
        if row.get("strict"):
            for field in "still blindStill exposed heldTime visibleTime screen lullMetres".split():
                row["avg_" + field] = statistics.fmean(float(r[field]) for r in crew)
            if all(m["lullGain"] != "na" for m in crew):
                row["avg_lullGain"] = statistics.fmean(float(m["lullGain"]) for m in crew)
                row["advancedInLull"] = sum(float(m["lullGain"]) > 10 for m in crew)
            for field in ("contactShots", "laterContactShots", "laterHeldScreens"):
                row[field] = sum(int(m[field]) for m in crew)
            row["activeDuringContact"] = sum(int(m["laterContactShots"]) > 0 for m in crew)
            row["activeAndObeyed"] = sum(int(m["laterContactShots"]) > 0 and m["traveled"] == "1" for m in crew)
            row["followers"] = len(crew) - 1
            row["followersStrict"] = sum(int(r["strict"]) for r in crew[1:])
            row["followersOK"] = sum(int(r["traveled"]) for r in crew[1:])
            row["partnerGoal"] = crew[1]["firstGoal"] if len(crew) > 1 else ""
            row["waitToEdge"] = crew[0]["waitToEdge"]
            row["atLeastThree"] = sum(float(m["best"]) >= 3 for m in crew)
            row["activeAfter"] = sum(int(m["laterShots"]) > 0 for m in crew if m["strict"] == "1")
            row["shotAfter"] = sum(int(m["laterShots"]) for m in crew if m["strict"] == "1")
            row["protectedOrder"] = sum(int(m["traveled"]) for m in crew if m["strict"] == "1")
            row["bothReached"] = int(row["reached"]) * int(row["pStrict"]) if row["pStrict"] != "na" else ""
        pairs[key(row)].append(row)
    check(not members and not requests, "missing group or orphan request")
    for pair in pairs.values():
        def order(r):
            build = r["build"]
            rank = ORDER.index(build) if build in ORDER else len(ORDER)
            return rank, build, r["side"]
        a, b = sorted(pair, key=order)
        check(a["worker"] == b["worker"] and a["trial"] == b["trial"] and a["side"] != b["side"], a["run"])
        yield a, b


def describe(table):
    grouped = defaultdict(list)
    for a, b in load(table):
        for sub in slices(a, b):
            grouped[a["bench"], a["build"], b["build"], a["scenario"], sub].append((a, b))
    for (bench, base, head, scenario, subset), sample in sorted(grouped.items()):
        info = dict(bench=bench, baseline=base, comparison=head, scenario=scenario, subset=subset,
                    n=len(sample), runs=len({a["run"] for a, _ in sample}),
                    missions=len({(a["run"], a["worker"]) for a, _ in sample}))
        fields = """
            screenArrival screenBeforeEnd gapScreen arrivalBothOK ownedBothOK
            threeOpened startsOfThree safeOfThree threeOK
            mateFirstHop mateWalk mateWhole mateOpeningHop mateSingleHop mateReplaced
            pauseSeen resumeSeen inputSeen inputRequired
            openedTogether leadIssued mateIssued leadArrived mateArrived leadOpeningGoal mateOpeningGoal openingResult openingWithArrival
            firstPair5 firstPair10 bothAfterRetry unissued claimsNoTravel extraRequests allArrivals noTravelCut atLeastThree activeAfter shotAfter protectedOrder
            leader partner joint bothOrder strict pStrict bothOK early pEarly bothEarly hasStart mateStart order
            groupOK allTraveled together clean clear start pStart waited veto partnerVeto partnerLost flip pFlip sharedAgain
            leadIntact intact
            togetherAtLull togetherAtEdit notClearAtEdit advancedInLull longPairOrder
            contactShots laterContactShots laterHeldScreens activeDuringContact activeAndObeyed
            newDecision focusStart latestHold acting mateOK reached bothReached firstReturn secondAlone anchored
            actualReturn withPartner earlierAnchor earlierShared samePartnerClaim partnerEvidence heldAcross
            split absentAtOrder apartBeforeJoin presentAfterJoin namedWhileGone namedOnRejoin issueWhileAlone
            partnerAway partnerSelf partnerFollow inputOnLeader leadPending matePending leadHeld mateHeld mateNamed mateSuspended bothPending
            inputBeforeClaim movesInWindow clearsInWindow
            claimAfter sharedAfter immediateMove moveBeforeClaim
            nextProtectedOrder allThree namedAtReturn namedAtChoice returnPending choicePending movesBetween afterInputMoves
            firstShared firstProtected returnAway beforeIssued afterIssued beforeLoan afterLoan
            turnActors pointActors turnCompleted pointCompleted pointToTurn turnToOld limitedGain
            oldGroup oldCarriers oldLeader oldReplay oldFlip oldSingle oldUntouched
            thirdStopped namedFollower otherNamed stillJoined lastOff leaderAway actingAlone mateShared thirdOK thirdScreen
            gateChanged rejoinedByEnd running actualMatch sawClear strideSeen suppliedOK filledLeg flew advanced ongoing watched passedProbe heardInFlight marked interrupted
            isolatedMove afterOrderAlone flightHold
            callbacks several emptied onIssue interventionOwners interventionNamed interventionPending interventionAlone
            followupNamed followupOwners followupPending followupAlone
            underOrder allUnderOrder nearAfterTravel activeOrNear group20 members20 plans20 laterPlans firstFree endPending endStops stopAfterSelf atProbe hadSmoke hasSmoke membersOK membersStrict followers followersStrict followersOK
            all_selected all_held all_shots all_heldShots all_displaced all_cut all_starts all_admits all_decisions
            all_searches all_replayed all_lost all_conditionalWalk
        """
        for k in (fields + """pauseSeconds breakTime legGain strideGain firstWait10 leadOpeningDelay mateOpeningDelay gain least delay screen newAt firstGoal partnerGoal still waitBlind leadLull tGoal nextMetres beforeNext firstInputMove framesAfterRejoin
                  farthest waitToEdge avg_still avg_blindStill avg_exposed avg_heldTime avg_visibleTime avg_screen avg_lullMetres avg_lullGain""").split():
            matched = [(a, b) for a, b in sample if all(x.get(k, "") not in ("na", "") for x in (a, b))]
            if not matched:
                continue
            binary = k in ("arrivalBothOK","ownedBothOK","screenArrival","screenBeforeEnd","oldGroup","oldLeader","mateFirstHop","mateWalk","mateWhole","mateOpeningHop","mateSingleHop","mateReplaced",
                           "threeOpened", "threeOK", "nextProtectedOrder","allThree","firstPair5","firstPair10","bothAfterRetry","leadIssued","mateIssued","leadArrived","mateArrived","leadOpeningGoal","mateOpeningGoal","openingResult","openingWithArrival",
                           "strict", "pStrict", "bothOK", "leader", "partner", "bothOrder", "groupOK", "allTraveled", "order",
                           "togetherAtLull", "togetherAtEdit", "longPairOrder", "bothReached", "bothEarly", "allUnderOrder", "nearAfterTravel", "activeOrNear", "group20",
                           "early", "pEarly", "hasStart", "mateStart", "reached", "mateOK")
            total = k in fields.split()
            diff = defaultdict(list)
            for a, b in matched:
                diff[a["run"], a["worker"]].append(float(b[k]) - float(a[k]))
            out = dict(info, metric=k, statistic="sum" if total else "mean", matched=len(matched))
            for i, name in enumerate(("before", "after")):
                values = [float(p[i][k]) for p in matched]
                out[name] = int(sum(values)) if total else round(statistics.fmean(values), 4)
            out["delta"] = round(out["after"] - out["before"], 4)
            if binary:
                out["gains"] = sum(x > 0 for v in diff.values() for x in v)
                out["losses"] = sum(x < 0 for v in diff.values() for x in v)
            changes = [sum(v) if total else statistics.fmean(v) for v in diff.values()]
            out.update(lower=sum(x < 0 for x in changes), equal=changes.count(0), higher=sum(x > 0 for x in changes),
                       low=round(min(changes), 4), high=round(max(changes), 4))
            for side in ("base", "head"):
                xs = [float(b[k]) - float(a[k]) for a, b in matched if a["side"] == side]
                if xs:
                    out[side + "N"] = len(xs)
                    out[side + "Delta"] = int(sum(xs)) if total else round(statistics.fmean(xs), 4)
            yield out


if __name__ == "__main__":
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("tables", type=Path)
    args = p.parse_args()
    data = list(describe(args.tables))
    dump(args.tables / "contrasts.csv", data)
    print(len(data), "matched contrasts")
