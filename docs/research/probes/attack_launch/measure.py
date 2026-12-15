"""Measurements for the buffered observer. Distances are horizontal metres."""
from collections import defaultdict
from math import atan2, degrees, dist, hypot


def distance(a, b):
    return dist(a[:2], b[:2])


def bearing(a, b):
    return degrees(atan2(b[0] - a[0], b[1] - a[1])) % 360


def turn(b1, b2):
    return abs((b1 - b2 + 180) % 360 - 180)


def require(ok, label):
    if not ok:
        raise ValueError(f"Bad observation: {label}")


def dwell(samples, screened):
    start = None
    prev = -1
    for t, _, row in samples:
        if row[1] > 3 or (screened and row[13] != 0):
            start = None
        elif start is None or t - prev > 0.25:
            start = t
        elif t-start >= 0.5:
            return True
        prev = t
    return False


def measurements(mode, events, result):
    by = defaultdict(list)
    for phase, t, frame, detail in events:
        by[phase].append((t, frame, detail))
    (_, _, counts), = by["polls"]
    offers = by["offer"]
    admits = by["admission"]
    require(len(offers) == len(admits), "missing admission")
    require(all(a[2][1] == b[2][1] for a, b in zip(offers, admits)), "subject mismatch")
    require(sum(x[2][0] for x in admits) == result["requested"], "owner mismatch")
    row = dict(mode=mode, offers=len(offers), attackPolls=counts[1], farPolls=counts[3], fastPolls=counts[4])
    if not result["requested"]:
        require(not by["sample"] and not by["end"], "unrequested samples")
        return row
    t0, frame, offer = offers[-1]
    (scene, uid, slot, role, leader, parent, pos, velocity, heading, stance, cmd, plan, goal,
     sup, native, cap, target, auto, assignment, behaviour, local, group_local, old, last, n, anim) = offer
    require(local and group_local and admits[-1][2][0], "locality or admission")
    ask = result["request"]
    require(t0 <= ask + 0.001 <= admits[-1][0] + 0.002, "offer time")
    age = last[0] - old[0]
    moved = distance(old[1], pos)
    closure = distance(old[1], plan[0]) - distance(pos, plan[0])
    goal_dir = bearing(pos, goal)
    drift = turn(bearing(old[1], pos), goal_dir) if moved >= 0.1 else None
    d = distance(pos, goal)
    row.update(id=uid, slot=slot, role=role, leader=leader, parent=parent, command=cmd,
               stance=stance, speed=hypot(*velocity), facing=turn(heading, goal_dir),
               velocityAngle=turn(bearing([0,0], velocity), goal_dir) if hypot(*velocity[:2]) >= 0.1 else None,
               planMode=plan[1], leg=distance(pos, plan[0]),
               legAngle=turn(bearing(pos, plan[0]), goal_dir) if distance(pos, plan[0]) >= 0.1 else None,
               goal=d, suppression=sup, nativeSup=native, target=target, auto=auto, cap=cap,
               assigned=assignment, since=ask-scene, offerGap=ask-t0, age=age, priorMove=moved,
               priorGain=closure, planShift=distance(old[2], plan[0]), approach=drift)
    if mode in ("steady", "still", "shallow"):
        history = [e[2] for e in by["before"][-n:]]
        require(len(history) == n and history[0] == old and history[-1] == last, "truncated history")
        require(all(x[4] and distance(x[2], old[2]) <= 0.27 for x in history), "unstable leg")
        require(all(b[0]-a[0] <= 0.202 for a, b in zip(history, history[1:])), "observation gap")
        require(role == "B_Soldier_F" and not leader, "role")
        require(0.498 <= t0-old[0] <= 0.85, "history duration")
        if mode == "still":
            require(all(x[3] < 0.301 and distance(x[1], x[2]) < 8.03 and
                        distance(x[1], old[1]) <= 0.32 for x in history), "moving in still panel")
        else:
            require(all(x[3] >= 1 and distance(x[1], x[2]) >= 19.98 for x in history), "short or slow leg")
            step = distance(old[1], last[1])
            require(step >= 0.48 and distance(old[1], old[2])-distance(last[1], old[2]) >= 0.8*step-0.04,
                    "not closing")
        angle = 30 if mode == "shallow" else 90
        row["geometryOK"] = abs(d-16) < 0.05 and (mode == "still" or drift is not None and abs(drift-angle) < 3)
    samples = by["sample"]
    require(samples and samples[-1][0]-ask > 20.75 and all(s[2][14] and s[2][15] for s in samples),
            "missing follow-up, remote or dead")
    require(all(abs(distance(s[2][0], goal)-s[2][1]) < 0.03 for s in samples), "distance")
    observed = [s for s in samples if s[0] <= ask+21]
    active = [s for s in observed if s[0] <= (result["terminal"] or ask+21)]
    owned = [s for s in observed if s[2][10] and s[0] <= (result["releaseAt"] or ask+21)]
    def when(check, readings=observed):
        return next((round(t-ask, 3) for t, _, x in readings if check(x)), None)
    def matches(x):
        return distance(x[3][0], goal) <= 2.5
    match = when(matches, active)
    loss = when(lambda x: not matches(x) and x[3][0][:2] != [0,0],
                [s for s in active if match is not None and s[0] > ask+match+0.001])
    (_, _, end), = by["end"]
    require(end[-1] and end[-2], "invalid end")
    row.update(frames=len(observed), maxGap=max(b[0]-a[0] for a, b in zip(samples, samples[1:])),
               onset=when(lambda x: distance(pos, x[0]) >= 0.4),
               gain=when(lambda x: d-x[1] >= 0.4),
               displaced=when(lambda x: distance(pos, x[0]) >= 1),
               closed=when(lambda x: d-x[1] >= 1), firstMatch=match, changed=loss,
               minActive=min((x[1] for t, f, x in active), default=None),
               min21=min(x[1] for t, f, x in observed), visit=when(lambda x: x[1] <= 2.2),
               dwellOwned=dwell(owned, False), screenedOwned=dwell(owned, True),
               dwell=dwell(observed, False), screened=dwell(observed, True),
               heldEnd=end[2], movingEnd=end[3], speedEnd=end[4], targetEnd=end[5], autoEnd=end[6])
    closest, on_plan = d, None
    lost, lost_matching = False, False
    for _, _, sample in active:
        x = sample[1]
        closest = min(closest, x)
        lost |= x-closest >= 5
        if matches(sample):
            on_plan = x if on_plan is None else min(on_plan, x)
            lost_matching |= x-on_plan >= 5
        else:
            on_plan = None
    row.update(lost5=lost, lostMatching5=lost_matching)
    if mode == "trace":
        row.update(trace(by, ask, goal))
    return row


def trace(by, ask, goal):
    out = {}
    # The task drops a failed opening launch's reason. A later snap is a
    # different attempt and must not supply a missing opening result.
    opening = [r for r in by["hopReturn"] if r[2][12][0] == " launch"]
    require(len(opening) <= 1, "repeated opening attempt")
    if by["opening"]:
        t0 = by["opening"][0][0]
        out["openingNative"] = any(at >= t0 for at, _, _ in by["issue"] + by["doMove"])
    if opening:
        require(by["opening"], "missing opening proposal")
        t, _, entry = opening[0]
        out["openingReturn"] = entry[12][1] or "running"
        out["openingStride"] = any(t0 <= at <= t for at, _, _ in by["stride"])
        out["openingCap"] = entry[4]
    for k in ("claim","overrides","clearWatch","probe","opening","stride","hopReturn","watch","issue",
              "noted","speed","deadline","moveLog","clock","progress","decision","reissue"):
        if by[k]:
            t, f, x = by[k][0]
            out[k+"At"] = round(t-ask, 3)
            out[k+"Frame"] = f
            if k != "decision":
                require(x[9], "remote marker")
                if k in ("probe","opening","hopReturn"):
                    out[k+"Result"] = str(x[12])
                if k in ("overrides", "clearWatch", "watch", "issue"):
                    out[k+"Assigned"] = x[11]
                    out[k+"Command"] = x[2]
                if k in ("claim","issue","moveLog","stride","progress"):
                    out[k+"Cap"] = x[4]
                    out[k+"Target"] = x[5]
                    out[k+"Auto"] = x[6]
                    out[k+"Scheduled"] = x[0]
    if by["issue"]:
        t, _, x = by["issue"][0]
        out.update(issueError=distance(x[3][0], goal), oldAtIssue=distance(x[1], x[12][0]),
                   claimHeld=x[10], handoff=not x[7] and not x[8])
        early = [s for s in by["sample"] if t < s[0] <= t+1]
        out.update(displaced1=any(distance(x[1], s[2][0]) >= 1 for s in early),
                   closed1=any(distance(x[1], goal)-s[2][1] >= 1 for s in early))
        if by["clock"]:
            leg = by["clock"][0][2][12][0]
            out.update(clockDelay=leg[0]-t, startError=leg[2]-distance(x[1], goal))
        if by["progress"]:
            progress, _, deadline = by["progress"][0][2][12]
            out.update(progressDelay=progress-t, budget=deadline-t)
        # A zero/near-zero step has no usable direction. Measure the net
        # displacement from the issue marker, never infer heading from the plan.
        for k in ("moveLog", "clock", "progress", "decision"):
            if by[k]:
                _, _, point = by[k][0]
                pos = point[5] if k == "decision" else point[1]
                plan = point[3] if k == "decision" else point[3][0]
                step = distance(x[1], pos)
                out[k+"Step"] = step
                out[k+"Closure"] = distance(x[1], goal) - distance(pos, goal)
                out[k+"PlanError"] = distance(plan, goal) if plan[:2] != [0,0] else None
                out[k+"Turn"] = turn(bearing(x[1], pos), bearing(x[1], goal)) if step >= 0.1 else None
    out["reissues"] = len(by["reissue"])
    out["decisions"] = len(by["decision"])
    if by["decision"]:
        _, _, first = by["decision"][0]
        leg = first[6]
        out.update(firstSeen=leg[3], firstObs=first[0]-leg[0], limit=first[13]-leg[0],
                   matchedBy2=any(x[0]-leg[0] < 2 and x[6][3] for t, f, x in by["decision"]),
                   lost=any(x[7] for t, f, x in by["decision"]))
        # A new native issue can begin another leg. A reassertion resets the grace.
        best, rise, key = None, 0, None
        for _, _, step in by["decision"]:
            _, d, _, plan, active, _, state = step[:7]
            step_key = state[0], state[1]
            if step_key != key:
                best = None
            key = step_key
            if active and plan[:2] != [0, 0] and distance(plan, goal) <= 2.5:
                best = d if best is None else min(best, d)
                rise = max(rise, d-best)
            else:
                best = None
        out["matchedRise"] = rise
    return out
