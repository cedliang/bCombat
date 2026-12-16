"""Derive route and point results, choices, and physical outcomes for every original actor."""
import argparse
from bisect import bisect_right
from collections import defaultdict
from contextlib import ExitStack
import csv
import json
import math
from pathlib import Path
import statistics
import tempfile

from audit import check, verified, HERE


def of(seq, label):
    return [(t, data) for t, _, event, data in seq if event == label]


def one(seq, label):
    item, = of(seq, label)
    return item


def delta(x, origin):
    return round(x - origin, 3) if x is not None else "na"


def gain(a, b, dest):
    return round(math.dist(a[:2], dest[:2]) - math.dist(b[:2], dest[:2]), 3)


def dump(path, rows):
    fields = list(dict.fromkeys(k for row in rows for k in row))
    with path.open("x", newline="") as out:
        w = csv.DictWriter(out, fields)
        w.writeheader()
        w.writerows(rows)


def expose(seq, origin, after, issue, gap):
    """Check the sampled run near a reached detour after a specific cue, even in a multi-trip case."""
    since = first = None
    longest = 0
    previous = None
    for t, (who, speed, flags, stance) in of(seq, "sample"):
        lit, chest, torso, seen, near, held, moving, hop, still = flags
        if issue is None or t < issue or not (lit and chest and torso and near):
            since = None
        else:
            if since is None or t - previous > gap:
                since = t
            longest = max(longest, t - since)
            if t - since >= 1 and first is None:
                first = since
        previous = t
    return dict(nearSec=round(longest, 3), atGoal=int(first is not None),
                cueToGoal=delta(first, after), startToGoal=delta(first, origin))


def history(seq, who, old, start, focus, edit, at_edit, goals, all_last, pre_goal, choices, events):
    idx = who["member"]
    end, obs = one(seq, "end")
    last, progress, clean, counts = obs[:4]
    stats = dict(counts)
    check(len(of(seq, "issue")) == stats["starts"] and len(of(seq, "choice")) == stats["decisions"]
          and len(of(seq, "shot")) == stats["shots"], who, "totals")
    check(end - edit > 19, who, "travel window")
    changes = [d for _, d in of(seq, "admit") if d[0] == "bcombat_fnc_task_move_to_cover" and d[2]]
    check(len(changes) == stats["admits"] and sum(int(bool(d[3])) for d in changes) == stats["displaced"]
          and sum(int(d[4]) for d in changes) == stats["cut"], who, "task handoff")
    target = goals[idx]
    check(abs(gain(at_edit[5], last[5], target) - progress) < .25, who, "displacement")
    carrier = last[1]
    plan = all_last[carrier] if 0 <= carrier < len(all_last) else None
    plan_ok = bool(plan and carrier == last[2] and plan[0] == "MOVE" and plan[4][1] == "LEADER PLANNED"
                   and math.dist(plan[4][0][:2], target[:2]) < .15)
    physical = plan_ok and progress > 10
    if not old:
        check(physical == obs[4], who, "plan or travel disagrees")
    issues = [d for t, d in of(seq, "issue")]
    order = [(t, d) for t, d in of(seq, "owner") if d[0] == "cover"]
    claims = of(seq, "claim")
    releases = [(t, d[2]) for t, d in order if d[1] == "released"]
    declines = [d[3] for t, d in order if d[1] == "abandoned" and len(d) > 3]
    requests = [t for t, d in order if d[1] == "requested"]
    holds = [t for t, d in order if d[1] == "holding"]
    waits = [t for t, d in order if d[1:] == ["waiting", "none", "pending follower"]]
    checks = [t for t, d in order if d[1] == "reconsidered"]
    cues = of(seq, "cue")
    replays = [t for t, how in releases if how == "doMove prior move"]
    observations = of(seq, "choice")
    for t, d in observations:
        trigger, source, age, anchor, pressure, intent, speed, task, search, match, alone, peer, status, best, scores, smoke, team = d
        choices.append(dict(**who, sec=delta(t, start), trigger=trigger, source=source, age=age,
                            pressure=pressure, intent=intent, speed=speed, task=task, ready=search, match=int(match),
                            alone=int(alone), linked=peer, status=status, winner=best, scores=json.dumps(scores),
                            evidence=json.dumps(anchor), smoke=" ".join(smoke),
                            parents=" ".join(f"{p[1]}/{p[2]}" for p in team)))
    for t, frame, kind, data in seq:
        if kind not in ("sample", "shot"):
            events.append(dict(**who, sec=delta(data[1] if kind == "issue" else t, start), event=kind,
                               logFrame=frame, data=json.dumps(data, separators=(",", ":"))))
    opening = next((t for t, d in of(seq, "react") if t >= start), None)
    first = issues[0][1] if issues else None
    launched = [d for d in issues if d[1] >= focus]
    ordered = [d for t, d in claims if t >= focus]
    returned = [how for t, how in releases]
    after = launched[0][1] if launched else None
    # Preserve witnesses of two different completed claims, distinct from a
    # continuing move out of a hold and from two unrelated requests.
    same_return = False
    flip = False
    for (t1, a), (t2, b) in zip(claims, claims[1:]):
        if (a[3] and a[2] and b[2] and a[2][:2] == b[2][:2] and
                any(t1 < t <= t2 and what == "doFollow self" for t, what in releases)):
            same_return = True
            flip |= not b[3] and any(t > t2 for t in replays)
    eligible_wait = next((t for t, d in order if d[1] in ("moving", "abandoned") and waits and t >= waits[0]), None)
    info = dict(**who, **stats, command=last[0], form=last[1], formation=last[2],
                destination=last[4][0], mode=last[4][1], objective=target, planOK=int(plan_ok),
                progress=progress, traveled=int(physical), free=int(clean), stanceTag=int(obs[-2 if old else 5]),
                suppression=int(obs[-1 if old else 6]), pending="na" if old else int(obs[7]),
                firstCue=delta(opening, start), cues=len(cues), choices=len(observations),
                selected=sum(d[13] == "cover" for _, d in observations),
                admitted=len(requests), firstLaunch=delta(first, start),
                cueLaunch=delta(first, opening) if opening is not None else "na",
                launchedEarly=int(first is not None and first < start + 1.5),
                method=issues[0][0] if issues else "-", claimCount=len(claims),
                firstClaim=delta(claims[0][0], start) if claims else "na",
                claimShared=int(ordered[0][3]) if ordered else "na",
                held=len(holds), laterHold=int(any(t >= focus for t in holds)), replayed=len(replays),
                nativeIntact=sum(d[1:] == ["released", "none", "native move intact"] for t, d in order),
                releases=" / ".join(returned), release=delta(releases[-1][0], start) if releases else "na",
                decline=" / ".join(declines), orderVeto=declines.count("new order before launch"),
                returnVeto=declines.count("waypoint return changed"), alignmentVeto=declines.count("waypoint alignment changed"),
                lost=declines.count("order replaced"), wait=len(waits), reconsidered=len(checks),
                conditionalWalk=sum(d[1] == "moving" and "leader moving to cover" in d[3] for _, d in order),
                waitToEdge=delta(eligible_wait, waits[0]) if waits else "na",
                afterClaims=len(ordered), laterReplays=sum(int(t >= focus) for t in replays),
                afterCue=sum(int(t >= focus) for t, _ in cues),
                replanAt=delta(checks[0], start) if checks else "na", sameXY=int(same_return), flip=int(flip),
                heldShots=sum(int(d[1]) for t, d in of(seq, "shot") if t >= start),
                afterIssue=delta(after, focus), nextStarted=int(after is not None))
    info.update(stopAtEdit=int(at_edit[0] == "STOP"), endStop=int(last[0] == "STOP"),
                stopAfterSelf=int(bool(clean and last[0] == "STOP" and releases and releases[-1][1] == "doFollow self")),
                endAfterRelease=delta(end, releases[-1][0]) if releases else "na")
    if not old:
        # The pressure observer reuses the original encounter setup. It
        # never installs the extra interruption wrapper in policy_field.
        info.update(hopReplaced="na" if who["bench"] in ("bench_pressure","bench_basis") else len(of(seq, "interrupted")),
                    endAfter=delta(end, start))
        # The engine-side strict result uses all samples. Also derive a
        # separate check after the focused issue, including second detours.
        dense = who["bench"] in ("bench_separation", "bench_cycle", "bench_returning", "bench_later", "bench_regroup", "bench_rejoined") and focus > start
        info.update(expose(seq, start, focus, after, .301 if dense else .8))
        at_goal = stats["tStrict"] if stats["strict"] else None
        info.update(firstGoal=delta(at_goal, start),
                    cueGoal=delta(at_goal, opening) if opening is not None and at_goal is not None and at_goal >= opening else "na")
        lull, (at_lull, free, *_) = one(seq, "lull")
        # Actual shots while the opponent was still present. Do not credit
        # later fire during the withdrawal or unrelated mission travel.
        active = [(t, d) for t, d in of(seq, "shot") if start <= t < lull]
        follow_up = [data for t, data in active if at_goal is not None and t >= at_goal + 1]
        info.update(contactShots=len(active), laterContactShots=len(follow_up),
                    laterHeldScreens=sum(int(blocked and held) for blocked, held in follow_up),
                    attachedAtLull=int(at_lull[1:3] == [0, 0]), attachedAtEdit=int(at_edit[1:3] == [0, 0]))
        replace = of(seq, "replace")
        if replace:
            t, (_, from_probe, _) = replace[0]
            info.update(replacedAt=delta(t, start), atProbe=int(from_probe))
        supply = of(seq, "smokeOptions")
        if supply:
            _, (had, has) = supply[0]
            info.update(hadSmoke=int(bool(had)), hasSmoke=int(bool(has)))
        info.update(earlyInput=int(bool(of(seq, "newInput"))), settledProbe=int(bool(of(seq, "settledProbe"))),
                    laterShots=sum(t >= at_goal + 1 for t, _ in of(seq, "shot")) if at_goal is not None else "na",
                    firstReady=delta(next((t for t, d in observations if d[8] == "ready" and d[3][0]), None), start))
        info.update(lullGain=gain(at_lull[5], at_edit[5], pre_goal) if pre_goal else "na",
                    lullMetres=round(math.dist(at_lull[5][:2], at_edit[5][:2]), 3),
                    lullFrom=at_lull[5], atEdit=at_edit[5], finalPos=last[5],
                    lullAt=delta(lull, start), editAt=delta(edit, start),
                    freeAtLull=int(free), clearAtEdit=int(one(seq, "edit")[1][1]))
        if idx == 0:
            if who["bench"] == "bench_exchange":
                out, left = one(seq, "exchangeOut")
                back, joined = one(seq, "exchangeBack")
                check(out <= back, who, "exchange")
                info.update(leaderOut=int(not left[0]), partnerOut=int(not left[1]), sameLeader=int(left[2]),
                            watchOutside=int(left[3]), watchOnReturn=int(joined[3]), rosterBack=int(all(joined[:3])))
            if who["bench"] == "bench_handoff":
                boundary = one(seq, "boundary")[0]
                intervention, (role, frames, confirmed, _) = one(seq, "gapInput")
                check(of(seq, "newInput") and boundary <= intervention and role == who["role"] and
                      frames == int(who["scenario"] == "recheck"), who, "replacement frame")
                info.update(inputFrame=frames, inputAt=delta(intervention, start), alreadyConfirmed=int(confirmed))
            snap = one(seq, "snapshot")[1]
            info.update(snapCmd=snap[0][0], snapStamp=delta(snap[3], start))
            spot = of(seq, "spot")
            if spot:
                orig, reserved, occupied = spot[0][1]
                info.update(reserved=int(reserved), occupied=int(occupied), proposal=orig,
                            changedBy=round(math.dist(orig[:2], issues[0][3][:2]), 2) if orig and issues else "na")
    return info


def basis(seq, who, span, claims, issued, edge):
    """A second read on a separate observer after the choice. Never infer use from possession alone."""
    observations = [(t,d) for t,k,d in span if k == "basis"]
    check(len(claims)==len(observations)<=1, who, "basis claims")
    if not observations:
        return {}
    at, (trigger, command, plain, evidence, stopped, owned) = observations[0]
    when, (anchor, spot, saved, shared, team) = claims[0]
    j = who["member"]
    check(when == at, who, "different claim time")
    eligible = bool(command=="MOVE" and trigger=="incoming fire" and saved and
                    not stopped and not owned and plain and plain[1] and not plain[2] and
                    team[j][3]==1 and math.dist(plain[0][:2],saved[:2])<.1)
    used = eligible and shared
    if used:
        check(j==0 and evidence and evidence[0] and evidence[1]==1 and evidence[3] and
              evidence[4]>0 and math.dist(evidence[2][:2],saved[:2])<.1, who, "unexplained new return")
    # Unlike the full-cadence first screen, this secondary measurement
    # uses retained changes and half-second samples until the next request.
    near = expose([s for s in seq if s[0]<edge], at, at, issued, .8)
    return dict(basisPlain=plain, basisStored=int(bool(evidence)), basisEligible=int(eligible),
                basisRemaining=evidence[4] if evidence else "", basisUsed=int(used),
                basisApproach=near["atGoal"], basisDuration=near["nearSec"])


def movements(seq, who, start, actor):
    """One row per requested departure. Do not attribute a later issue to a vetoed proposal."""
    journal = [(t, e, d) for t, _, e, d in seq if e != "sample"]
    requests = [i for i, (_, kind, d) in enumerate(journal) if kind == "owner" and d[:2] == ["cover", "requested"]]
    goal = actor.get("tStrict", -1)
    for n, index in enumerate(requests):
        t = journal[index][0]
        stop = requests[n+1] if n+1 < len(requests) else len(journal)
        edge = journal[stop][0] if stop < len(journal) else float("inf")
        span = journal[index:stop]
        prior = [(u, d) for u, kind, d in journal[:index] if kind == "choice" and u == t]
        choice = prior[-1][1] if prior else None
        changes = [d for _, k, d in span if k == "admit" and d[0] == "bcombat_fnc_task_move_to_cover" and d[2]]
        claims = [(u, d) for u, k, d in span if k == "claim"]
        order = [(u, d) for u, k, d in span if k == "owner" and d[0] == "cover"]
        moves = [d for _, d in of(seq, "issue") if t <= d[1] < edge]
        issued = moves[0][1] if moves else None
        risk = [u for u, k, d in journal[:index] if k == "react" and u <= t]
        departures = [u for u, d in order if d[1] == "moving"]
        holds = [u for u, d in order if d[1] == "holding"]
        arrivals = [u for u, d in order if issued is not None and u >= issued and
                    d[1] in ("holding", "arrived") and d[3] != "stayed at current cover"]
        ended = [(u, d[2]) for u, d in order if d[1] == "released"]
        abandon = [d[3] for u, d in order if d[1] == "abandoned"]
        first = issued is not None and issued <= goal < edge
        closed = [u for u,d in order if d[1] in ("abandoned","released") and issued is not None and u>=issued]
        boundary = min([edge] + closed)
        reached = first and bool(arrivals) and arrivals[0]<=boundary and goal<boundary
        # A second real screen may follow the first already scored
        # interval. Retain the sample cadence and stop on any hand-back.
        repeat = {"atGoal":0,"nearSec":0}
        if n>0 and issued is not None and "strict" in actor:
            repeat = expose([v for v in seq if issued<=v[0]<boundary], start, t, issued, .8)
        shots = [(u, d) for u, k, d in span if k == "shot"]
        # An actual animation request can precede the owner's "moving"
        # log. Without that log do not guess which plan ran. A snap may
        # follow a native leg and cannot count as a first hop.
        legs = [d for _, d in order if d[1] == "moving"]
        kind = ""
        if moves and moves[0][0] == "hop":
            kind = "unlogged"
            if legs and legs[0][2] == "direct hop" and "snap" not in legs[0][3]:
                kind = "opening" if "launch" in legs[0][3] else "whole"
        single = kind == "whole" and len(legs) == 1 and bool(arrivals) and first
        status = basis(seq, who, span, claims, issued, edge) if who["bench"] == "bench_basis" else {}
        yield dict(**who, request=n+1, sec=delta(t, start), sameTick=int(t == edge),
                   lastReaction=delta(risk[-1], start) if risk else "na",
                   trigger=choice[0] if choice else "", source=choice[1] if choice else "",
                   placed=int(bool(choice and choice[3][0])), winner=choice[13] if choice else "",
                   decision=choice[12] if choice else "", priorTask=changes[0][3] if changes else "",
                   admits=len(changes), activeCut=int(any(d[4] for d in changes)),
                   claimAt=delta(claims[0][0], start) if claims else "na",
                   saved=claims[0][1][2] if claims else [], shared=int(claims[0][1][3]) if claims else "na",
                   hopKind=kind, singleHop=int(single) if "strict" in actor else "na",
                   snap=sum(d[2] == "direct hop" and "snap" in d[3] for d in legs),
                   followedByTravel=int(bool(kind) and any(d[2] in ("doMove","moveTo") for d in legs)),
                   commands=len(departures), logged=delta(departures[0], start) if departures else "na",
                   conditionalWalk=sum(d[1] == "moving" and "leader moving to cover" in d[3] for _, d in order),
                   waiting=int(any(d[1] == "waiting" for _, d in order)),
                   first=delta(issued, start), fromAdmission=delta(issued, t),
                   method=moves[0][0] if moves else "", dest=moves[0][3] if moves else [],
                   arrival=delta(arrivals[0], start) if arrivals else "na",
                   hold=delta(holds[0], start) if holds else "na", firstScreen=delta(goal, start) if first else "na",
                   toFirstScreen=delta(goal, t) if first else "na",
                   repeatNear=repeat["atGoal"], repeatSeconds=repeat["nearSec"],
                   screenArrival=int(reached), screenBeforeEnd=int(reached and goal+1<=boundary),
                   shotsAfterScreen=sum(u >= goal + 1 for u, d in shots) if first else "na",
                   shotsHeld=sum(d[1] for _, d in shots), why=" / ".join(abandon),
                   release=delta(ended[-1][0], start) if ended else "na", handedBack=ended[-1][1] if ended else "",
                   traveled=actor["traveled"], free=actor["free"], **status)


def screen_credit(seq, who, actor, tickets):
    """Protect the original physical measure, including screens without an attributable task."""
    goal = actor["tStrict"]
    linked = [t for t in tickets if t["firstScreen"] != "na"]
    gap = 0
    if actor["strict"] and not linked:
        # CP_sample uses the last issued destination, even after a
        # later request was admitted and vetoed. Assign it to neither.
        requests = [t for t,d in of(seq,"owner") if d[:2] == ["cover","requested"] and t<=goal]
        issues = [d for _,d in of(seq,"issue") if d[1]<=goal]
        check(issues and requests and issues[-1][1] < requests[-1],who,"screen without earlier travel")
        last = issues[-1][1]
        ended = [t for t,d in of(seq,"owner") if last <= t <= requests[-1] and d[0]=="cover"
                 and d[1] in ("abandoned","released")]
        check(ended and any(goal<=t<=goal+1.05 and all(data[2][j] for j in (0,1,2,4))
                            for t,data in of(seq,"sample")),who,"unexplained screen between requests")
        gap = 1
        actor.update(gapAfterEnd=delta(goal,ended[-1]), gapAfterRequest=delta(goal,requests[-1]))
    check(len(linked)+gap == int(actor["strict"]),who,"screen count")
    actor.update(gapScreen=gap, screenArrival=sum(x["screenArrival"] for x in tickets),
                 screenBeforeEnd=sum(x["screenBeforeEnd"] for x in tickets))
    check(0<=actor["screenBeforeEnd"]<=actor["screenArrival"]<=len(linked), who, "attribution")


def after_turn(seq, edit):
    samples = [(t, data[0]) for t, data in of(seq, "sample") if t > edit]
    for name in ("twenty", "end"):
        t, data = one(seq, name)
        samples.append((t, data[0]))
    return sorted(samples, key=lambda q: q[0])


def under_order(seq, leader, edit, previous, goal):
    """Supplement the end checks only on the long field and town trials."""
    samples = after_turn(seq, edit)
    initial = math.dist(previous[5][:2], goal[:2])
    closest = min(math.dist(s[5][:2], goal[:2]) for _, s in samples)
    first = None
    for t, actor in samples:
        if actor[1:3] != [0, 0] or initial - math.dist(actor[5][:2], goal[:2]) <= 10:
            continue
        i = bisect_right(leader, t, key=lambda q: q[0]) - 1
        if i < 0 or t - leader[i][0] > 0.8:
            continue
        commander = leader[i][1]
        if (commander[1:3] == [0, 0] and commander[0] == "MOVE" and commander[4][1] == "LEADER PLANNED"
                and math.dist(commander[4][0][:2], goal[:2]) < .15):
            first = t
            break
    end = one(seq, "end")[1][0]
    return dict(underOrder=int(first is not None), orderAt=delta(first, edit), closestGoal=round(closest, 3),
                finalRange=round(math.dist(end[5][:2], goal[:2]), 3))


def simultaneous(team, start, group, table):
    """Compare both sides of each unscheduled group callback by position in the journal."""
    n = len(team)
    case = group["scenario"]
    check(n == (6 if case == "squad" else 3), group["run"], "departure roster")
    mark, (role,timing,roster) = one(team[0],"intervention")
    check(role == group["role"] and len(roster)==n, group["run"], "orders")
    announced = role!="untreated"
    events = []
    for j,m in enumerate(team):
        check(len(of(m,"cue"))==len(of(m,"after"))==int(announced), group["run"], role, j, "cue")
        events.append([(t,f,d) for t,f,e,d in m if e=="peers"])
    clocks = [[(t,f,d[0]) for t,f,d in log] for log in events]
    check(all(c == clocks[0] for c in clocks), group["run"], "missing callbacks")
    check(all(sum(e[2]==k for e in clocks[0])==1 for k in ("followup","intervention")),group["run"])
    group["onIssue"] = int(timing=="issue")
    group["atCommand"] = delta(mark,start)
    key = {k:group[k] for k in "run pair side build worker bench scenario rep trial role n".split()}
    pending = None
    group.update(callbacks=0, several=0, emptied=0)
    for i,(t,frame,phase) in enumerate(clocks[0]):
        states = [seq[i][2] for seq in events]
        names = [j for j,s in enumerate(states) if s[2]==0 and s[3]!=-2 and s[5]]
        if phase in ("intervention","followup"):
            group[phase+"Named"] = len(names)
            group[phase+"Owners"] = sum(s[5] for s in states[1:])
            group[phase+"Pending"] = int(states[0][6])
            group[phase+"Alone"] = int(states[0][1][3]==1)
            continue
        if phase=="input":
            check(pending is None, key, "unexpected nested callback")
            pending = (t,frame,names,states)
            continue
        check(phase=="output" and pending is not None and (t,frame)==pending[:2],key,"unpaired command")
        _, _, before, old = pending
        pending = None
        due = [j for j in before if old[j][3]+1==frame and old[j][4] and old[j][1][0]=="MOVE"]
        exact = [j for j in due if old[j][1][4][1]=="LEADER PLANNED" and
                 math.dist(old[j][4][:2],old[j][1][4][0][:2]) < .1]
        group["callbacks"] += 1
        group["several"] += int(len(due)>=2)
        group["emptied"] += int(len(before)>=2 and not any(s[2]==0 for s in states))
        table.append(dict(**key, phase=timing, callback=group["callbacks"], sec=delta(t,start),frame=frame,
                          before=before, due=due, exact=exact, after=names,
                          suspended=[j for j in before if states[j][3]==-2],
                          consumed=[j for j in due if states[j][3] in (-1,-2)],
                          removed=[j for j in before if states[j][2]<0],
                          pending=int(old[0][6]), leaderBefore=old[0][7], leaderAfter=states[0][7]))
    check(pending is None, key)


def episode(key, r, team, tables):
    """Recover all members. Keep a leader-only turn distinct from group success."""
    old = key["bench"] == "bench_return"
    start, d = one(team[0], "start")
    if old:
        case, role, _, north, turn, point, keep, initial = d
        check(case == key["scenario"], key)
        edit, (before, clear) = one(team[0], "edit")
        separate = role in ("individual", "offpoint")
    else:
        role, north, turn, point, keep, separate, initial = d
        turn = one(team[0], "turn")[1][1]
        edit = one(team[0], "edit")[0]
        before = [one(q, "edit")[1][0] for q in team]
        clear = [one(q, "edit")[1][1] for q in team]
    check(str(int(keep)) == r["point"] and role == r["role"] and len(initial) == len(team), key)
    if key["bench"] in ("bench_multiple","bench_distance"):
        size = {"three": 3, "four": 4, "six": 6}[role.removesuffix("First").removesuffix("Last").removesuffix("Pair")]
        order = [0, 1] if role.endswith("Pair") else [2, 1, 0] if role.endswith("Last") else [0, 1, 2]
        recipients = [item for _, item in of(team[0], "recipient")]
        check(len(team) == size and [i for i, _ in recipients] == order and len({n for _, n in recipients}) == 1,
              key, role, "different cues")
        check(all(len(of(q, "cue")) == len(of(q, "after")) == int(i in order) for i, q in enumerate(team)),
              key, role, "cue accounting")
    progress = key["bench"]=="bench_progress"
    if progress:
        check(len(team)==(2,6,12)[key["trial"]%3],key,"progress roster")
        check([len(of(member,"cue")) for member in team]==[1]+[0]*(len(team)-1),key,"individual cue")
        changes = of(team[0],"atChange")
        check(len(changes)==len(of(team[0],"atGate"))<=1,key,"one edit at most")
        if changes:
            new = changes[0][1][0]
            check(math.dist(new[:2],[north[0]-190,north[1]-225])<.1,key,"wrong edit")
    objectives = [north]
    updates = key["bench"] == "bench_updates"
    if updates:
        observed = of(team[0], "objective")
        check(len(team)==2 and len(observed)==15, key, "objective schedule")
        for step,(at,(number,xy)) in enumerate(observed,1):
            shift = 5*step if key["scenario"] == "drifting" else 0
            check(number==step and at-start >= 2+2*step-0.005 and at < one(team[0],"lull")[0]
                  and math.dist(xy[:2],[north[0]+shift,north[1]])<0.15, key, "change", step)
            objectives.append(xy)
        for m in team:
            clocks = of(m,"clock")
            check(len(clocks)==15, key, "actor observations")
            for j,(at,v) in enumerate(clocks):
                check(len(v)==7 and v[0]==j+1 and at==observed[j][0]
                      and math.dist(v[1][:2],objectives[j][:2])<0.15, key, j, "pre-edit observation")
    base = dict(**key, role=role, point=int(keep))
    mate = key["bench"] in ("bench_stride","bench_running","bench_motion") and role in ("matePrivate","mateOffset")
    individual = 1 if mate or key["scenario"] in ("inherit", "untouched") else 0
    goals = [point if keep and (i == individual or not separate) else turn for i in range(len(team))]
    all_last = [one(q, "end")[1][0] for q in team]
    interim = [one(q, "twenty")[1][0] for q in team] if of(team[0], "twenty") else []
    seq = team[0]
    second = of(seq, "second")
    if interim:
        check(not keep and len(team) >= 2, key, "expected a group turn")
        leader = after_turn(seq, edit)
    members = []
    for i, journal in enumerate(team):
        who = dict(**base, member=i)
        focus = start
        if second and i == 0:
            focus = second[0][0]
        elif key["scenario"] == "activity" and i == 0:
            focus = float(r["focus"])
        # Normal route until the final turn. A private order overrides only
        # that subject. In the edit challenges a second change, deletion etc.
        # can leave no simple goal for the interval, so retain distance only.
        pre_goal = None if key["scenario"] in ("revision", "restriction", "rivals", "recheck") else north
        if key["bench"] in ("bench_stride","bench_running","bench_motion") and role == "edited":
            pre_goal = None
        if updates:
            pre_goal = objectives[-1]
        if progress and changes:
            pre_goal = new
        if key["bench"] == "bench_anchor":
            pre_goal, _ = one(team[0], "anchorGoal")[1]
        if keep and (i == individual or not separate):
            pre_goal = point
        actor = history(journal, who, old, start, focus, edit, before[i], goals, all_last, pre_goal,
                        tables["choices"], tables["events"])
        fixed = keep and (i == individual or not separate)
        actor["duty"] = ("personal" if separate else "team") if fixed else "turn"
        # Use the actual formation parent's plan. A following soldier can
        # be on the right route without personally displaying its endpoint.
        carrier = all_last[i][1]
        plan = all_last[carrier] if 0 <= carrier < len(team) else None
        actor["carrierPlan"] = plan[4][0] if plan else []
        if actor["traveled"]:
            status = "travelled"
        elif actor["planOK"]:
            status = "insufficient gain"
        elif not plan or carrier != all_last[i][2]:
            status = "no common parent"
        elif plan[0] != "MOVE" or plan[4][1] != "LEADER PLANNED" or len(plan[4][0]) < 2:
            status = "no active plan"
        elif math.dist(plan[4][0][:2], (turn if fixed else north)[:2]) < .15:
            status = "edited goal instead" if fixed else "old goal instead"
        else:
            status = "other plan"
        if updates:
            if status=="other plan" and any(math.dist(plan[4][0][:2],xy[:2])<0.15 for xy in objectives):
                status = "old goal instead"
            clocks = [v for _,v in of(journal,"clock")]
            actor.update(clockMoves=sum(v[3] for v in clocks), clockPending=sum(v[3] and not v[4] for v in clocks),
                         clockHeld=sum(v[5] for v in clocks), clockDeferred=sum(v[6] for v in clocks),
                         clockLag=round(max(t-start-2-2*v[0] for t,v in of(journal,"clock")),3))
        if updates or (key["bench"] in ("bench_pressure","bench_basis","bench_march","bench_town")
                       and key["scenario"] in ("encounter","battle","column","streetsA","streetsB")):
            # Same-build workers sometimes reported MOVE without any initial
            # displacement. Check before the first edit, or at the first
            # ordinary sample at least four seconds into a live encounter.
            samples = of(journal, "sample")
            if updates:
                at, clock = of(journal, "clock")[0]
                observed = clock[2]
            else:
                at, state = next((s,f) for s,f in samples if s-start>=4)
                observed = state[0]
            origin = initial[i][5][:2]
            earlier = [f[0][5][:2] for s,f in samples if s <= at]
            check(earlier and at < one(team[0],"lull")[0], who, "missing opening samples")
            actor.update(openingAt=delta(at,start), openingCommand=observed[0],
                         openingMetres=round(math.dist(origin,observed[5][:2]),3),
                         atOrigin=int(observed[5][:2] == origin and all(x == origin for x in earlier)),
                         earlyReaction=int(any(t<=at for t,_ in of(journal,"react"))),
                         earlyClaim=int(any(t<=at for t,_ in of(journal,"claim"))))
        actor["endResult"] = status
        if interim:
            actor.update(under_order(journal, leader, edit, before[i], turn))
            now = interim[i]
            at20 = one(journal, "twenty")[0]
            check(19 < at20 - edit < 21, who, "first travel check")
            measured = gain(before[i][5], now[5], goals[i])
            carrier = now[1]
            planned = bool(0 <= carrier < len(team) and carrier == now[2] and interim[carrier][0] == "MOVE"
                           and interim[carrier][4][1] == "LEADER PLANNED"
                           and math.dist(interim[carrier][4][0][:2], goals[i][:2]) < .15)
            actor.update(gain20=measured, plan20=int(planned), traveled20=int(planned and measured > 10),
                         command20=now[0], parents20=now[1:3], free20=int(one(journal, "twenty")[1][1]))
        tickets = list(movements(journal, who, start, actor))
        if not old:
            screen_credit(journal, who, actor, tickets)
        tables["departures"].extend(tickets)
        tables["members"].append(actor)
        members.append(actor)
    u = members[0]
    p = members[1] if len(members) > 1 else None
    check(all(float(r[k]) == u[k] for k in ("safe", "starts", "admits", "searches", "shots", "decisions")), key)
    together = all(m[1:3] == [0, 0] for m in all_last)
    # In individual-order trials, a split can be required. Check the
    # actual carrier, destination and independent travel for each member.
    group = all(m["traveled"] for m in members) and (together or separate)
    check(together == bool(int(r["together"])) and bool(u["traveled"]) == bool(int(r["obeyed"])), key)
    if not old:
        check(group == bool(int(r["groupOK"])), key, "group")
    both = bool(p and u["safe"] and p["safe"])
    focus = second[0][0] if second else start
    result = dict(**base, n=len(team), personal=int(separate), leader=u["safe"], partner=p["safe"] if p else "na",
                  start=u["starts"], pStart=p["starts"] if p else "na", waited=u["wait"], veto=u["returnVeto"],
                  partnerVeto=p["orderVeto"] if p else "na", partnerLost=p["lost"] if p else "na",
                  early=u["launchedEarly"], pEarly=p["launchedEarly"] if p else "na",
                  joint=int(both), bothOrder=int(both and group), order=u["traveled"], groupOK=int(group),
                  allTraveled=int(all(m["traveled"] for m in members)),
                  leadIntact=u["nativeIntact"], intact=sum(m["nativeIntact"] for m in members),
                  together=int(together), least=min(m["progress"] for m in members),
                  gain=u["progress"], screen=u["screen"], flip=u["flip"], pFlip=p["flip"] if p else "na",
                  sharedAgain=u["sameXY"], clear=int(all(clear)), clean=int(all(m["free"] for m in members)),
                  shots=sum(m["shots"] for m in members), admits=u["admits"], searches=u["searches"],
                  displaced=u["displaced"], cut=u["cut"], attempts=u["decisions"], newDecision=u["reconsidered"],
                  newAt=u["replanAt"], approach=u["approach"], delay=u["cueLaunch"],
                  endStops=sum(m["endStop"] for m in members),
                  stopAfterSelf=sum(m["stopAfterSelf"] for m in members),
                  method=u["method"], decline=u["decline"], release=u["releases"], focusStart=u["nextStarted"],
                  latestHold=u["laterHold"], latestRoute=u["claimShared"])
    result.update(turnActors=sum(m["duty"] == "turn" for m in members),
                  pointActors=sum(m["duty"] != "turn" for m in members),
                  turnCompleted=sum(m["traveled"] for m in members if m["duty"] == "turn"),
                  pointCompleted=sum(m["traveled"] for m in members if m["duty"] != "turn"),
                  pointToTurn=sum(m["endResult"] == "edited goal instead" for m in members),
                  turnToOld=sum(m["endResult"] == "old goal instead" for m in members),
                  limitedGain=sum(m["endResult"] == "insufficient gain" for m in members))
    # An attached follower can miss the new objective because of its
    # carrier's plan, even if that follower never made a decision of its own.
    carriers = defaultdict(list)
    for m in members:
        if m["endResult"] == "old goal instead":
            carriers[m["form"]].append(m["member"])
    responsible = [members[j] for j in carriers]
    for m in members:
        m["carryingOld"] = carriers.get(m["member"], [])
    result.update(oldGroup=int(bool(carriers)), oldCarriers=len(carriers), oldLeader=int(0 in carriers),
                  oldReplay=sum(bool(m["replayed"]) for m in responsible),
                  oldFlip=sum(m["flip"] for m in responsible),
                  oldSingle=sum(m["claimCount"] == 1 for m in responsible),
                  oldUntouched=sum(m["claimCount"] == 0 for m in responsible))
    if not old:
        check(int(r["numStrict"]) == sum(a["strict"] for a in members) and
              int(r["numOK"]) == sum(a["traveled"] for a in members) and
              int(r["bothOK"]) == int(bool(p and u["strict"] and p["strict"] and group)), key, "member totals")
        if "atProbe" in u:
            result.update(atProbe=u["atProbe"], replacedAt=u["replacedAt"])
        if key["bench"] in ("bench_pending", "bench_anchor", "bench_refresh"):
            # Use ordering in one actor's journal within a frame. A MOVE
            # message has no subject, even when the assignment is known.
            def pos(kind):
                return [j for j, (_, _, label, _) in enumerate(seq) if label == kind]
            begin, = pos("pendingOrder")
            end, = pos("afterOrder")
            check(begin < end and seq[begin][1] == seq[end][1], key, "assignment frame")
            trigger, (lead, mate) = seq[begin][3]
            at_order = one(seq, "replace")[1][2]
            result.update(partnerAtInput=at_order[1][0], partnerAway=int(at_order[1][1:3] == [1, 1]),
                          partnerSelf=int("doFollow self" in p["releases"]),
                          partnerFollow=int("doFollow anchor" in p["releases"]))
            next_claim = next((j for j in pos("claim") if j > begin), len(seq))
            command = [j for j in pos("command") if begin < j and seq[j][3][0] == "MOVE"]
            if key["bench"] == "bench_refresh":
                expected = role not in ("refresh", "index")
                check(len(pos("pointGiven")) == int(expected) and keep == expected, key, "point input")
                cutoff = min(next_claim, next(j for j in pos("edit") if j > begin))
                if expected:
                    given, = pos("pointGiven")
                    tag, elapsed, _ = seq[given][3]
                    check(tag == role and seq[given][1] - seq[begin][1] == elapsed, key, "point frame")
                    result.update(pointFrames=elapsed, inputBeforeClaim=int(given < next_claim < len(seq)))
                result.update(movesInWindow=sum(j < cutoff for j in command),
                              clearsInWindow=sum(begin < j < cutoff and seq[j][3][0] == "NO CMD"
                                                 for j in pos("command")))
            result.update(inputOnLeader=int(trigger == 0 and u["atProbe"]),
                          leadPending=int(lead[0]), matePending=int(mate[0]),
                          leadHeld=int(lead[1]), mateHeld=int(mate[1]),
                          mateNamed=int(mate[2] == 0), mateSuspended=int(mate[3] == -2),
                          bothPending=int(lead[0] and mate[0]), claimAfter=int(next_claim < len(seq)),
                          sharedAfter=int(next_claim < len(seq) and seq[next_claim][3][3]),
                          immediateMove=int(any(j < end for j in command)),
                          moveBeforeClaim=int(any(j < next_claim for j in command) and next_claim < len(seq)),
                          mateOK=p["traveled"])
        if "hadSmoke" in u:
            result.update(hadSmoke=u["hadSmoke"], hasSmoke=u["hasSmoke"])
        result.update(screenArrival=u["screenArrival"], screenBeforeEnd=u["screenBeforeEnd"],
                      gapScreen=sum(m["gapScreen"] for m in members),
                      arrivalBothOK=int(bool(group and p and u["screenArrival"] and p["screenArrival"])),
                      ownedBothOK=int(bool(group and p and u["screenBeforeEnd"] and p["screenBeforeEnd"])))
        result.update(strict=u["strict"], pStrict=p["strict"] if p else "na", bothOK=int(r["bothOK"]),
                      membersOK=sum(a["traveled"] for a in members), membersStrict=sum(a["strict"] for a in members),
                      firstGoal=u["firstGoal"], leadLull=u["lullGain"], endPending=sum(a["pending"] for a in members),
                      reached=u["atGoal"], tGoal=u["cueToGoal"], still=u["still"],
                      waitBlind=u["blindStill"], changedBy=u.get("changedBy", "na"),
                      spotOccupied=u.get("occupied","na"), spotReserved=u.get("reserved","na"))
        result.update(togetherAtLull=int(all(m["attachedAtLull"] for m in members)),
                      togetherAtEdit=int(all(m["attachedAtEdit"] for m in members)),
                      notClearAtEdit=sum(not m["clearAtEdit"] for m in members),
                      longPairOrder=int(group and u["best"] >= 3 and p["best"] >= 3) if p else "na")
    if interim:
        followed = all(m["underOrder"] for m in members)
        near = (followed and together and u["finalRange"] <= 3
                and all(m["command"] == "" and m["progress"] > 10 and m["free"] for m in members))
        result.update(underOrder=sum(m["underOrder"] for m in members), allUnderOrder=int(followed),
                      nearAfterTravel=int(near), activeOrNear=int(near or group),
                      farthest=max(m["finalRange"] for m in members))
        result.update(group20=int(all(m["traveled20"] and m["parents20"] == [0, 0] for m in members)),
                      members20=sum(m["traveled20"] for m in members),
                      plans20=sum(m["plan20"] for m in members),
                      laterPlans=sum(m["planOK"] for m in members))
    if key["bench"] == "bench_policy" and key["scenario"] == "delayed":
        # A lost follower launch can prevent its probe from delivering
        # the planned pause or order. Preserve the assignment either way.
        paused = of(team[1],"paused")
        resumed = of(team[1],"resumed")
        interventions = of(seq,"intervene")
        required = role not in ("brief","long")
        check(len(paused)<=1 and len(resumed)<=len(paused) and len(interventions)<=len(paused),
              key, "follower probe")
        check(required or not interventions, key, "unexpected order")
        result.update(pauseSeen=int(bool(paused)), resumeSeen=int(bool(resumed)),
                      inputSeen=int(bool(interventions)), inputRequired=int(required),
                      pauseSeconds=delta(resumed[0][0],paused[0][0]) if resumed else "na")
    if p and of(team[1], "carrier"):
        _, (roster, shared, saved) = one(team[1], "carrier")
        result.update(hasLeaderClaim=int(shared), acting=int(roster[1][1:3] == [1,1]), mateOK=p["traveled"],
                      partnerCarried=p["claimShared"])
    if second:
        _, (roster, clear, linked, same) = second[0]
        result.update(secondAlone=int(roster[0][3] == 1), anchored=int(linked), sameGroup=int(same),
                      firstFree=int(one(seq, "firstBack")[1][1]), pBusy=int(not clear[1]),
                      firstReturn=int(any(t < focus and d[1:3] == ["released", "doFollow self"]
                                          for t, d in of(seq, "owner") if d[0] == "cover")))
        if key["bench"] in ("bench_returning", "bench_later", "bench_regroup", "bench_rejoined"):
            first, returned = one(seq, "atReturn")
            later, now = one(seq, "atChoice")
            input_at, (name, frame, observed, _) = one(seq, "afterReturn")
            check(name == role and first <= input_at <= later <= focus, key, "return timing")
            if role in ("instant", "next"):
                check(frame == int(role == "next"), key, "input frame", frame)
            # Marker ordering within the leader's own journal distinguishes an
            # immediate replacement even when two operations share a clock tick.
            source = [name for _, _, name, _ in seq]
            lo, mark, hi = map(source.index, ("atReturn", "afterReturn", "atChoice"))
            check(lo < mark < hi, key, "markers out of order")
            if observed:
                check(any(e == "owner" and d[:3] == ["cover","released","doFollow self"]
                          for t, _, e, d in seq[:lo] if t == first), key, "no shared hand-back")
            interval = [d[0] for _, _, e, d in seq[lo+1:hi] if e == "command"]
            overrides = [(t, tick) for t, tick, e, d in seq[mark+1:hi] if e == "command" and d[0] == "MOVE"]
            moves = [d for t, d in of(seq, "issue") if d[1] >= later]
            path = math.dist(moves[0][2][:2], moves[0][3][:2]) if moves else "na"
            if key["bench"] in ("bench_regroup", "bench_rejoined"):
                split, out = one(seq, "afterSplit")
                assigned, off = one(seq, "whenAssigned")
                reset, detached = one(seq, "beforeRejoin")
                joined, back = one(seq, "afterRejoin")
                check(first <= split <= assigned <= reset <= joined <= later, key, "order of changes")
                result.update(framesAfterRejoin=seq[hi][1] - seq[source.index("afterRejoin")][1],
                              split=int(not out[2]), absentAtOrder=int(not off[2]), apartBeforeJoin=int(not detached[2]),
                              presentAfterJoin=int(back[2]), namedWhileGone=int(off[5]), namedOnRejoin=int(back[5]),
                              assignmentLag=delta(assigned, first), membershipLag=delta(joined, first),
                              issueWhileAlone=int(off[7][0][3] == 1))
            first_safe = observed and u["strict"] and u["tStrict"] + 1 <= first
            result.update(firstProtected=int(bool(first_safe)), nextProtectedOrder=int(group and u["atGoal"]),
                          allThree=int(bool(first_safe and p["strict"] and u["atGoal"] and group)))
            result.update(inputFrame=frame, namedAtReturn=int(returned[5]), namedAtChoice=int(now[5]),
                          returnPending=int(returned[6] == -2), choicePending=int(now[6] == -2),
                          commandsBetween=" / ".join(interval), movesBetween=interval.count("MOVE"),
                          afterInputMoves=len(overrides), firstInputMove=delta(overrides[0][0], input_at) if overrides else "na",
                          firstMoveFrames=overrides[0][1] - seq[mark][1] if overrides else "na",
                          nextMetres=round(path, 3) if moves else "na", nextMethod=moves[0][0] if moves else "")
            result.update(actualReturn=int(observed), withPartner=int(returned[0] and returned[2]),
                          earlierAnchor=int(returned[3]), earlierShared=int(returned[4]),
                          samePartnerClaim=int(now[1] and now[2]), partnerEvidence=int(now[5]),
                          handbackAt=delta(first, start), beforeNext=delta(later, first), editLag=delta(input_at, first),
                          heldAcross=int(observed and returned[0] and returned[2] and now[1] and now[2] and
                                         now[7][0][3] == 1 and (returned[3] or returned[4])))
        if key["bench"] == "bench_cycle":
            prior = [d for t, d in of(seq, "claim") if t < one(seq, "firstBack")[0]]
            result["firstShared"] = int(bool(prior and prior[0][3] and prior[0][2] and
                                             math.dist(prior[0][2][:2], north[:2]) < .15))
            result["firstProtected"] = int(u["strict"] and u["tStrict"] + 1 < one(seq, "firstBack")[0])
            for name, prefix in (("beforeOrder", "before"), ("beforeChoice", "after")):
                stamp, (aligned, size, belongs, walk, hold, peer, state) = one(seq, name)
                check(size == state[0][3] and len(state) == 2 and stamp <= focus, key, name)
                result[prefix + "Apart"] = int(size == 1 and state[0][1:3] == [0, 0] and
                                              state[1][1:3] == [1, 1] and belongs)
                result[prefix + "Aligned"] = int(aligned)
                result[prefix + "Loan"] = int(peer)
                result[prefix + "Issued"] = int(walk or hold)
            result["returnAway"] = int(all(result[f] for f in (
                "firstShared", "firstReturn", "firstFree", "beforeAligned", "beforeApart", "afterApart",
                "beforeIssued", "afterIssued"
            )))
    if old or key["bench"] in ("bench_pressure","bench_basis"):
        offered = of(seq, "cue")
        result.update(alone=r["alone"], opened=r["opener"],
                      eligible=int(r["aligned"] == r["open"] == r["opener"] == "1" and
                                   any(t == float(r["focus"]) and d[8:12] == ["ready", True, True, 1]
                                       and d[16][1][1:3] == [1,1] for t, d in of(seq, "choice"))),
                      admittedFirst=int(bool(offered and offered[0][1][8])))
        if old:
            result.update(linked=u["linked"], priorApart=u["separated"], priorRejoin=u["rejoined"])
            check(int(r["clean"]) == result["clean"] and (not p or int(r["pSafe"]) == p["safe"]), key)
    if progress:
        check(interim and 11.9<=u["lullAt"]<13 and 25.9<=u["editAt"]<27 and u["endAfter"]>=87.9,
              key,"clock")
        result.update(gateChanged=int(bool(changes)),rejoinedByEnd=sum(
            a["traveled20"]==0 and a["traveled"] for a in members))
    if key["bench"] == "bench_promotion":
        check(len(team) == 3 and key["scenario"] in ("inherit","untouched"), key, "promotion")
        check([len(of(q,"cue")) for q in team] == [1,int(key["scenario"]=="inherit"),int(role=="react")],
              key, "cues")
        at, (name, state) = one(team[2],"third")
        later = one(team[1],"between")[0]
        assigned, (snapshot, shared, saved) = one(team[1],"carrier")
        mark, (direct, roster, status, joined, away) = one(team[1],"followers")
        check(name == role and at <= later <= assigned == mark and len(state) == len(snapshot) == 3, key, "timing")
        if role == "leaveBack":
            check(not one(team[1],"absence")[1][0], key, "departure")
        if role not in ("steady","react"):
            result["thirdStopped"] = int(one(team[2],"release")[1][0][0]=="STOP")
        result.update(namedFollower=int(1 in roster and status!=-2), otherNamed=int(2 in roster and status!=-2),
                      stillJoined=int(joined), lastOff=int(away), leaderAway=int(shared and bool(saved)),
                      actingAlone=int(snapshot[1][1:4]==[1,1,1]), mateShared=int(p["claimShared"] == 1),
                      thirdOK=members[2]["traveled"], thirdScreen=members[2]["strict"])
    if key["bench"] in ("bench_stride","bench_running","bench_motion"):
        check(len(team) == 2 and not any(of(s,"cue") for s in team), key, "supplied destinations")
        path = {"wholeLeg":"whole","openingLeg":"partial","nativeLeg":"ordinary"}[key["scenario"]]
        at, (intended, accepted, origin, proposed) = one(team[0], "supplied")
        check(at == start and intended == path and bool(u["admits"]) == accepted, key, "proposal")
        if accepted:
            dist = 8 if path == "whole" else 19
            expected = [origin[0]+dist,origin[1]] if key["bench"]=="bench_stride" else [origin[0],origin[1]+dist]
            check(math.dist(expected,proposed[:2]) < .15, key, "destination")
        stamp, (action, moved, issue, actors, active, anim, brake, watched, probe) = one(team[0], "inFlight")
        after, (post,) = one(team[0], "afterOrder")
        check(stamp == after and role == action and len(actors) == len(post) == 2, key, "order")
        seen = int(bool(issue))
        if seen:
            check(issue == one(team[0], "issue")[1] and stamp >= issue[1] and
                  abs(gain(issue[2], actors[0][5], issue[3]) - moved) < .15, key, "stride")
        settled = int(moved >= 1)
        ready = int(seen and active and anim >= 0 and issue[0] == "hop" and settled and not brake)
        if key["bench"] in ("bench_running","bench_motion"):
            t, (first,offset,planned,animating) = one(team[0],"strideState")
            _, (velocity,speed,_) = one(team[0],"pace")
            check(t==stamp and abs(math.hypot(*velocity)-speed)<.01,key,"method observation")
            ready = int(bool(ready and first and offset==0 and planned and planned==animating and speed>=1))
            clears = [(t,d) for t,d in of(team[0],"hopClear") if stamp<=t<stamp+.4]
            result.update(running=int(speed>=1), actualMatch=int(bool(planned and planned==animating)),
                          sawClear=int(bool(clears)), mateOK=p["traveled"])
            if key["bench"]=="bench_motion":
                t,(onset,actual) = one(team[0],"strideInterval")
                check(t==stamp and (moved>=2 and (path=="ordinary" or actual) or stamp-start>=2.19), key, "playback clock")
                distance = 0
                if onset:
                    when,initial,pos,requested,body = onset
                    check(seen and issue[1]<=when<=stamp and requested==body==planned
                          and abs(gain(issue[2],pos,issue[3])-initial)<.15, key, "onset")
                    distance = moved-initial
                    check((distance>.999 if actual else distance<1.001), key, "playback interval")
                check(not actual or (onset and stamp>onset[0] and ready), key, "playing")
                ready = int(ready and actual and moved>=2)
                result.update(strideGain=round(distance,4), strideSeen=int(bool(onset)))
        check(settled or stamp-start >= 2.19, key, "flight clock")
        changes = [(t,d) for t,d in of(team[0], "hopMove") if stamp <= t < stamp+.4]
        tags = sum(int(not before and tag) for _,(_,before,tag,_) in of(team[0],"hopMove"))
        check(tags <= 1, key, "repeat interruption")
        result.update(suppliedOK=int(accepted), filledLeg=seen, flew=ready, advanced=settled,
                      ongoing=int(active), watched=int(watched), passedProbe=int(bool(probe and not probe[1])),
                      formationBefore=actors[0][3], breakTime=delta(stamp,start), legGain=moved,
                      heardInFlight=int(bool(changes)), marked=tags, interrupted=int(bool(u["hopReplaced"])),
                      isolatedMove=int(any(current[0][3]==1 for _,(current,_,_,_) in changes)),
                      afterOrderAlone=int(post[0][3]==1), flightHold=int(bool(u["held"])))
    if key["bench"] == "bench_departing":
        simultaneous(team, start, result, tables["departing"])
    tables["groups"].append(result)


def summarize(groups, keys):
    bins = defaultdict(list)
    for group in groups:
        bins[tuple(group[k] for k in keys)].append(group)
    for k, rows in sorted(bins.items()):
        result = dict(zip(keys, k))
        result["assignments"] = len(rows)
        result["missions"] = len({(x["run"], x["worker"], x["side"]) for x in rows})
        for field in ("leader partner start pStart waited veto partnerVeto partnerLost early pEarly joint "
                      "bothOrder order groupOK allTraveled together flip pFlip sharedAgain clear clean shots admits "
                      "searches displaced cut attempts newDecision focusStart latestHold strict pStrict bothOK "
                      "reached secondAlone anchored sameGroup firstFree firstReturn pBusy eligible admittedFirst "
                      "hasLeaderClaim acting mateOK membersOK membersStrict endPending endStops stopAfterSelf").split():
            vals = [int(x[field]) for x in rows if x.get(field,"na") != "na"]
            if vals:
                result[field] = sum(vals)
        for field in "gain least screen delay newAt tGoal firstGoal still waitBlind leadLull".split():
            vals = [float(x[field]) for x in rows if x.get(field, "na") != "na"]
            if vals:
                result[field] = round(statistics.fmean(vals), 4)
                result[field + "N"] = len(vals)
        yield result


def collect(runs, pins, outputs=None):
    tables = defaultdict(list, outputs or {})
    for path in sorted(runs):
        for key, row, team in verified(path, pins):
            if team:
                episode(key, row, team, tables)
            else:
                tables["other"].append({**row, **key})
    pairs = defaultdict(list)
    for r in tables["groups"]:
        pairs[r["run"], r["scenario"], r["rep"], r["trial"]].append(r)
    for k, pair in pairs.items():
        check(len(pair) == 2 and pair[0]["role"] == pair[1]["role"] and pair[0]["point"] == pair[1]["point"],
              k, "matched assignment")
        for row in pair:
            row["matched"] = int(all(x["eligible"] == 1 for x in pair)) if "eligible" in row else "na"
    tables["by_mission"] = list(summarize(tables["groups"], ("run","worker","rep","scenario","point","pair","side","build")))
    tables["by_case"] = list(summarize(tables["groups"], ("bench","pair","side","build","scenario","role","point")))
    return tables


class Journal:
    """Write a fixed-schema high-volume table without retaining every logged event in memory."""

    def __init__(self, file):
        self.file = file
        self.count = 0
        self.writer = None

    def append(self, row):
        if self.writer is None:
            self.writer = csv.DictWriter(self.file, list(row))
            self.writer.writeheader()
        check(len(row) == len(self.writer.fieldnames), "missing journal fields", row.keys())
        self.writer.writerow(row)
        self.count += 1


def convert(runs, pins, directory):
    """Stage the tables together. A rejected run must not leave an apparently usable partial table."""
    directory.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory(dir=directory.parent) as tmp:
        stage = Path(tmp)
        with ExitStack() as files:
            outputs = {tag: Journal(files.enter_context((stage / f"{tag}.csv").open("x", newline="")))
                       for tag in ("choices","events")}
            tables = collect(runs, pins, outputs)
        for name, rows in tables.items():
            if name in outputs:
                count = rows.count
            else:
                count = len(rows)
                if count:
                    dump(stage / f"{name}.csv", rows)
            if count:
                print(name, count)
        directory.mkdir()
        for file in stage.iterdir():
            if file.stat().st_size:
                file.rename(directory / file.name)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("output", type=Path)
    parser.add_argument("runs", type=Path, nargs="+")
    a = parser.parse_args()
    check(len({p.name for p in a.runs}) == len(a.runs), "duplicate run")
    pins = json.loads((HERE / "pins.json").read_text())
    convert(a.runs, pins, a.output)


if __name__ == "__main__":
    main()
