"""Read only complete missions. Each output line represents a fresh mission or an actor within one."""
import argparse
from collections import Counter, defaultdict
from dataclasses import dataclass
import json
from math import dist
from pathlib import Path
import statistics
import sys

from launch import BASE, OPENINGS, WINDOW, validate

# Use the same log parser as the launching harness, even from another report branch.
sys.path.insert(0, str(Path.cwd() / "docs/research/probes"))
from records import read


def avg(xs):
    xs = [v for v in xs if v is not None]
    return round(statistics.mean(xs), 3) if xs else None


def total(xs):
    return round(sum(xs), 3)


@dataclass
class Event:
    tag: str
    t: float
    actor: int
    frame: int
    sweep: int
    v: list


def first(events, test=lambda e: True):
    return next((e for e in events if test(e)), None)


def dwell(samples, test, duration=3):
    """Time the condition was established, requiring consecutive observations."""
    start = None
    for e in samples:
        if not test(e):
            start = None
        elif start is None:
            start = e.t
        elif e.t - start >= duration:
            return e.t
    return None


def seconds(samples, test, lo, hi):
    return total(max(0, min(b.t, hi) - max(a.t, lo)) for a, b in zip(samples, samples[1:]) if test(a))


def screened(e):
    return all(e.v[4][:4])


def plan_matches(plan, goal):
    cmd, ready, mode, point = plan
    return cmd == "MOVE" and mode not in ("", "DoNotPlan", "DoNotPlanFormation") and bool(point) and dist(point, goal) <= 1.5


def owner(e, phase, trigger):
    return e.v[0][1:4] == ["cover", phase, trigger]


class Actor:
    def __init__(self, rows):
        self.events = rows
        self.by = defaultdict(list)
        for e in rows:
            self.by[e.tag].append(e)
        assert all(len(self.by[k]) == 1 for k in ["start", "owner", "end"])
        self.i = rows[0].actor
        self.start = self.by["start"][0].v
        self.label, self.base, self.goal = self.start[:3]
        self.goal = self.goal[:2]
        self.end = self.by["end"][0]
        self.log = self.by["owner"][0].v[0]
        self.samples = self.by["s"] + [self.end]
        assert self.start[6] and all(all(r.v[-2:]) for r in self.samples)
        self.transitions = self.by["transition"]
        self.shots = [e for e in self.by["shot"] if e.v[0]]

    def phases(self, phase, trigger="halt"):
        return [e for e in self.transitions if owner(e, phase, trigger)]


class Mission:
    def __init__(self, path):
        self.meta, rows = read(path)
        assert self.meta["baseline"] == self.meta["checkout"] == BASE
        self.run = self.meta["run"]
        self.case = self.meta["params"][1]
        self.scene, self.arm, self.mode = self.case.split("_")
        self.window = WINDOW[self.scene]
        if self.scene in OPENINGS:
            self.scene = "window"
        self.config, = [r[1] for r in rows if r[0] == "config"]
        assert rows[0][-1] == ["true","true","true","-1","[]"]
        assert self.config == [True,-1,False,True,self.arm in ("on","haltOnly"),True,1,3,6,
                               [40,25],-1 if self.scene=="lull" else 1250,True,True,[1.5,4]]
        actual = [r[1] for r in rows if r[0]=="observedSettings"]
        if actual:
            assert actual == [self.config[:5] + [self.arm not in ("neither","haltOnly")] + self.config[6:]]
        elif self.arm not in ("on","off"):
            raise ValueError("Missing arm settings")
        self.warm = [r for r in rows if r[0] == "warm"]
        clock, = [r for r in rows if r[0] == "clock"]
        _, self.t0, elapsed, count, nrows, foreign, polls, peak = clock
        assert self.window <= elapsed < self.window + 1 and foreign == 0
        lines = [Event(*r) for r in rows if len(r) == 6]
        assert len(lines) == nrows, "lost rows"
        self.actors = [Actor([r for r in lines if r.actor == i]) for i in range(count)]
        assert all(len(a.by["s"]) == polls and a.end.t >= self.window for a in self.actors)
        assert (polls > 0) == (self.mode != "plain")
        if self.mode == "trace":
            assert any(a.by["choice"] for a in self.actors), "no sweep observed"
        if self.scene=="window":
            late = {"low":(0,3),"lowRev":(1,2)}.get(self.case.split("_")[0],())
            for a in self.actors:
                cutoff = 10 if a.i in late else 6
                assert cutoff <= a.by["close"][0].t < cutoff+.3
                assert 12 <= a.by["departure"][0].t < 12.3
        timings = [r.v[20] for r in lines if r.tag in ("before", "choice", "offer")]
        gaps = [y.t-x.t for a in self.actors for x,y in zip(a.samples,a.samples[1:])]
        self.cost = dict(polls=polls, maxGap=round(max(gaps, default=0),3),
                         sampleMs=avg(r[1] for r in rows if r[0] == "sampleCost"), peakMs=peak,
                         frontMs=avg(timings), peakFront=max(timings, default=None))

    def endpoints(self):
        return dict(actors=len(self.actors), endScreen=sum(screened(a.end) for a in self.actors),
                    logHalt=sum(any(r[2:4] == ["moving","halt"] for r in a.log) for a in self.actors),
                    endNear=sum(dist(a.end.v[0],a.goal) < 1.5 for a in self.actors),
                    endStop=sum(a.end.v[2][0] == "STOP" for a in self.actors))


def wall(a):
    goal, samples = a.goal, a.samples
    initial = plan_matches(a.start[7], goal)
    reactive = first(a.phases("moving","incoming fire"))
    release = first(a.phases("released","incoming fire"), lambda e:e.v[0][4] == "doMove prior move")
    resume = first(samples, lambda e:release and e.t >= release.t and plan_matches(e.v[2],goal))
    request = first(a.phases("requested"))
    claim = first(a.phases("moving"))
    hold = first(a.phases("holding"))
    stop = request.t if request else a.end.t
    visited = first(samples, lambda e:resume and resume.t <= e.t < stop and dist(e.v[0],goal) < 1.5)
    done = first(samples, lambda e:visited and visited.t <= e.t < stop and e.v[2][:2] == ["",True]
                 and not e.v[3][2] and not e.v[3][0] and e.v[1] < .5 and screened(e))
    valid = bool(initial and reactive and done)
    out = dict(i=a.i, goal=a.label, initial=initial, reactive=bool(reactive), resume=bool(resume),
               visit=bool(visited), complete=valid, searched=len(a.by["searched"]),
               requested=bool(request), claimed=bool(claim), hold=bool(hold),
               final=round(dist(a.end.v[0],goal),3), endProtected=screened(a.end))
    if done:
        out.update(done=done.t, departed=max(dist(e.v[0],goal) for e in samples if e.t >= done.t) >= 3,
                   laterExposed=seconds(samples, lambda e:not screened(e), done.t, a.end.t))
    if not claim:
        return out
    prior = [e for e in samples if e.t <= claim.t]
    # Require a preceding observation spanning the full three seconds (including the earlier edge).
    past = [e.t for e in prior if e.t <= claim.t - 3]
    full = bool(past and all(screened(e) for e in prior if e.t >= past[-1]) and all(claim.v[4][:4]))
    eligible = valid and claim.v[1][:2] == ["",True] and full and a.end.t >= claim.t + 6
    following = [e for e in samples if claim.t <= e.t <= claim.t + 6]
    moved = max((dist(e.v[0],claim.v[2]) for e in following), default=0)
    out.update(at=claim.t, prior3=full, ready=claim.v[1][:2] == ["",True], eligible=eligible,
               method=claim.v[0][4], wall=claim.v[4][-1], moved=round(moved,3),
               travel=round(hold.t-claim.t,3) if hold else None,
               transitExposed=seconds(samples,lambda e:not screened(e),claim.t,hold.t if hold else a.end.t),
               protected6=seconds(samples,screened,claim.t,claim.t+6) if eligible else None,
               cost=bool(eligible and moved >= 3 and max(dist(e.v[0],goal) for e in following) >= 3
                         and not a.shots and a.start[3:5] == ["BLUE","BLUE"]))
    return out


def walls(actors):
    stats = [wall(a) for a in actors]
    counts = ("initial","reactive","resume","visit","complete","searched","requested","claimed","hold",
              "eligible","cost","departed","endProtected")
    out = {key:sum(r.get(key,0) for r in stats) for key in counts}
    out.update(meanError=avg(r["final"] for r in stats), exposed=total(r.get("laterExposed",0) for r in stats),
               travel=avg(r.get("travel") for r in stats), meanNet6=avg(r.get("moved") for r in stats),
               travelExposed=total(r.get("transitExposed",0) for r in stats))
    return out


def group(a):
    departure, = a.by["departure"]
    t = departure.t
    after = [departure] + [e for e in a.samples if e.t > t]
    def gain(e):
        return dist(e.v[0], departure.v[0])
    moved = first(after, lambda e:gain(e) >= 3)
    south = first(after, lambda e:departure.v[0][1]-e.v[0][1] >= 3)
    across = first(after, lambda e:e.v[0][1] <= -9)
    def delta(e):
        return round(e.t-t,3) if e else None
    hold = first(a.phases("holding"), lambda e:e.t < t)
    release = first(a.phases("released"), lambda e:e.t >= t)
    claim = first(a.phases("moving"), lambda e:e.t < t)
    points = [e for e in a.samples if e.t < t]
    protected_at = dwell(points, screened)
    # Formation position can equal a held soldier's own location. Require an excursion and a real plan.
    away = None
    near = None
    returned = walk = False
    for e in after:
        slot, formed, leader = e.v[8:11]
        if leader != departure.v[10]:
            break
        if not slot:
            near = None
            continue
        gap = dist(slot,e.v[0])
        if gap > 3 and away is None:
            away = e
        if gap > 3 or not formed or away is None:
            near = None
        elif near is None:
            near = e.t
        elif e.t - near >= 3:
            returned = True
            walk = dist(away.v[0],e.v[0]) >= 3
            break
    return dict(i=a.i, role=a.label, startOpen=not a.samples[0].v[4][0],
                claim=bool(claim), hold=bool(hold), held=departure.v[3][2],
                travelOpen=seconds(a.samples,lambda e:not e.v[4][0],claim.t,hold.t if hold else t) if claim else None,
                protectedAt=protected_at, chest=seconds(a.samples,lambda e:e.v[4][0],10,24),
                both=seconds(a.samples,screened,10,24), screen=screened(departure),
                release=round(release.t-t,3) if release else None, reason=release.v[0][-1] if release else "",
                moved=delta(moved), firstNorth=bool(moved and moved.v[0][1]>departure.v[0][1]),
                startSouth=-departure.v[0][1], endSouth=-a.end.v[0][1], south=delta(south), line=delta(across),
                finalLine=a.end.v[0][1]<=-9, separation=dist(a.end.v[0],a.end.v[7]),
                end=round(gain(a.end),2),
                leader=round(dist(a.end.v[7],departure.v[7]),2),
                slot=round(dist(a.end.v[8],departure.v[8]),2) if a.end.v[8] and departure.v[8] else None,
                away=bool(away), back=returned, walk=walk, stopped=a.end.v[2][0] == "STOP",
                formed=a.end.v[9],
                orders=any(plan_matches(e.v[2],a.goal) for e in after))


def groups(actors):
    rows = [group(a) for a in actors]
    stats = [r for r in rows if r["role"] == "member"]
    counts = ("startOpen","claim","hold","held","screen","away","back","walk","stopped","formed","firstNorth","finalLine")
    out = {key:sum(r[key] for r in stats) for key in counts}
    for key in ("travelOpen","protectedAt","chest","both","release","moved","end","leader","slot",
                "south","startSouth","endSouth","line","separation"):
        out[key] = avg(r[key] for r in stats)
    out.update(leadersMoving=sum(r["role"]=="leader" and r["orders"] and r["end"]>=3 for r in rows),
               releases=sum(r["reason"]=="squad moving" for r in stats), members=len(stats),
               gain3=sum(r["moved"] is not None for r in stats), gain10=sum(r["end"]>=10 for r in stats),
               after3=sum(r["moved"] is not None and r["moved"]>=3 for r in stats),
               delayed=sum(r["release"] is not None and r["moved"] is not None
                           and r["moved"]-r["release"] >= 3 for r in stats))
    return out


def context(choice):
    command = choice.v[0][0]
    if command == "STOP":
        return "owned" if choice.v[1][2] else "external"
    if command == "ATTACK":
        return "attackOwned" if choice.v[1][2] else "attack"
    if command == "" and not choice.v[1][2] and choice.v[3] < .5 and not choice.v[1][0]:
        return "free"
    return "other"


def after_idle(a, choice):
    """Describe the next three seconds without treating them as another decision."""
    here = choice.v[2]
    end = choice.t + 3
    if end > a.end.t:
        return "cut"
    if any(choice.t <= e.t < end and e.v[2] < .5 and dist(here, e.v[5]) <= 1.5 for e in a.shots):
        return "shot"
    during = [e for e in a.samples if choice.t <= e.t <= end]
    if any(dist(here, e.v[0]) >= 3 for e in during):
        return "travel"
    if any(choice.t <= e.t < end for tag in ("shot", "issued", "transition", "task") for e in a.by[tag]):
        return "other"
    lo = first(reversed(a.samples), lambda e: e.t <= choice.t)
    hi = first(a.samples, lambda e: e.t >= end)
    if lo and hi and all(screened(e) and e.v[1] < .5 and dist(here, e.v[0]) <= 1.5
                         for e in [lo, *during, hi]):
        return "screened"
    return "other"


def sweeps(a):
    # There is one opportunity per soldier per real tick. Reject changes between inputs and dispatch.
    multi = defaultdict(dict)
    for event in a.events:
        if event.tag in ("enter","before","choice","halt","searched","epoch","offer","attempt","opening","peek","initiative"):
            assert event.tag not in multi[event.sweep]
            multi[event.sweep][event.tag] = event
    last_empty = last_no_move = None
    for tick, block in multi.items():
        pre, c, offer, h, action, attempt, opening, peek = (
            block.get(k) for k in ("before","choice","offer","halt","initiative","attempt","opening","peek"))
        row = dict(i=a.i, sweep=tick, partial=not all([pre,c,h,action]))
        if row["partial"]:
            yield row
            continue
        pred = c.v[16]
        unknown = pred[0].startswith("unknown")
        launched = h.v[0] == "move"
        searched = "searched" in block
        known = pred[0] == "attempt"
        segment = [e for e in a.events if e.sweep == tick]
        requests = [e for e in segment[segment.index(c):segment.index(action)] if e.tag == "task" and e.v[1] == 0]
        issued = [e for e in segment[segment.index(pre):segment.index(c)] if e.tag == "issued"]
        earlier = segment[segment.index(pre):segment.index(c)]
        row.update(pre=pre.v[16][0], changed=pre.v[16][:7]!=pred[:7],
                   intervening=any(e.tag in ("task","transition","issued","shot") for e in earlier),
                   coveredTask=c.v[1][:4]==["bcombat_fnc_task_move_to_cover",0,True,"halt"],
                   rawPlan=c.v[0][0], task=c.v[1][0], trigger=c.v[1][3], t=c.t, context=context(c), held=c.v[1][2], busy=bool(c.v[1][0]),
                   idle=c.v[19], cause=pred[0], unknown=unknown, released=pre.v[5], earlier=bool(issued),
                   moveGuard=c.v[9], epoch="epoch" in block, settled=block.get("epoch") and block["epoch"].v[0],
                   searched=searched, halt=launched, requested=bool(offer) or launched, attempt=bool(attempt),
                   ini=action.v[0], requests=len(requests), accepted=sum(r.v[5] for r in requests))
        if row["idle"] and not row["busy"] and row["context"] in ("free", "owned", "attack", "attackOwned"):
            row["afterIdle"] = after_idle(a, c)
        if last_no_move:
            # An otherwise interesting next sweep can still be inside a timer. No destination is imputed.
            row["retry"] = (c.v[13] == last_no_move.v[0] and c.t - last_no_move.t < 11.9
                            and c.v[9] and not c.v[1][2] and not c.v[1][0] and c.v[3]<.5)
        if last_empty and pred[0] == "clock" and c.v[14] and c.v[14][0] == last_empty.v[0][0]:
            now = last_empty.v[0][0] + c.t - last_empty.t
            row["backoff"] = now - c.v[15] > last_empty.v[2] + .01 and now-c.v[14][0] > last_empty.v[2]+.01
        if attempt:
            last_empty = attempt if not action.v[0] else None
        if searched:
            last_no_move = None if launched else block["searched"]
            row["noSpot"] = not bool(block["searched"].v[4])
            row["filtered"] = not row["noSpot"] and not offer and not launched
        if launched and not offer:
            row["unclear"] = True
        if offer:
            snapshots = (pre,c,offer)
            def option(e):
                p = e.v[16]
                return p[:7] if p[0]=="attempt" else p
            stable = all(option(e) == option(c) and e.v[0][:2] == c.v[0][:2] and e.v[1] == c.v[1]
                         and e.v[4:7] == c.v[4:7] and dist(e.v[2],c.v[2]) < .3 for e in snapshots)
            changed = any(pre.frame <= e.frame <= offer.frame for e in a.by["shot"] + a.by["issued"])
            changed |= any(e.tag in ("transition","task") for e in segment[segment.index(pre):segment.index(offer)])
            issued_task = first(requests,lambda e:e.v[0]=="bcombat_fnc_task_move_to_cover")
            changed |= (not issued_task or issued_task.frame != offer.frame or
                        issued_task.v[4] != offer.v[1] or issued_task.v[2] != offer.v[6])
            row.update(stable=stable, changedBeforeRequest=changed, beforeSubmit=offer.frame-c.frame,
                       desired=pred[6] if known else None, stance=pred[2] if known else None,
                       directOpening=pred[3] if known else None, acceptedMove=bool(issued_task and issued_task.v[5]))
            clean = stable and not changed and not unknown and not pre.v[5] and not issued
            row.update(unclear=not clean, frameSpan=offer.frame-pre.frame, sameFrame=offer.frame==pre.frame,
                       conflict=clean and known and bool(pred[2] or pred[4]),
                       direct=clean and known and pred[3], shift=clean and known and pred[6]=="shift",
                       burst=clean and known and pred[4], closing=launched and not attempt)
            row["affected"] = row["conflict"] and row["closing"]
        # Retain every raw comparison, even across a frame with an intervening reaction.
        if not launched and not unknown:
            span = segment[segment.index(c)+1:segment.index(action)]
            interrupted = any(e.tag in ("shot","transition","issued") or
                              (e.tag=="task" and e.v[1]>0 and e.v[5]) for e in span)
            match = known == bool(attempt)
            if known and attempt:
                match = bool(opening and pred[1] == attempt.v[1] and pred[6] == action.v[0]
                             and pred[4] == opening.v[1] and pred[2] == (
                                 opening.v[2][opening.v[0]] if opening.v[0] >= 0 else ""))
                if peek and pred[5] and peek.v[0]:
                    row["peekError"] = round(dist(pred[5][0],peek.v[0][0]),3)
                if peek:
                    match = match and pred[5] == peek.v[0]
            row.update(checked=True, matched=match, positive=known, checkFrames=action.frame-c.frame,
                       interrupted=interrupted, atomic=action.frame==c.frame and not interrupted)
        if launched or attempt:
            row.update(horizon=c.t+6 <= a.end.t,
                       shotHere=any(c.t <= e.t < c.t+6 and e.v[2]<.5 and dist(c.v[2],e.v[5])<=1.5 for e in a.shots),
                       moved3=any(c.t <= e.t < c.t+6 and dist(c.v[2],e.v[0])>=3 for e in a.samples))
        yield row


def halt_outcomes(a):
    """One row per admitted request. A switch from moveTo to a hop is part of the same claim."""
    requests = a.phases("requested")
    for n, requested in enumerate(requests):
        end = requests[n+1].t if n+1 < len(requests) else a.end.t
        transitions = [e for e in a.transitions if requested.t<=e.t<end and e.v[0][3]=="halt"]
        moves = [e for e in transitions if owner(e,"moving","halt")]
        outcome = first(transitions,lambda e:e.v[0][2] in ("holding","abandoned","released"))
        stop = outcome.t if outcome else end
        transit = [e for e in a.samples if requested.t<=e.t<=stop]
        choices = [e for e in a.by["choice"] if requested.t<e.t<stop and
                   e.v[1][0:4]==["bcombat_fnc_task_move_to_cover",0,True,"halt"]]
        duration = stop-requested.t
        delta = max([dist(e.v[0],requested.v[2]) for e in transit] +
                    [dist(outcome.v[2],requested.v[2]) if outcome else 0])
        yield dict(i=a.i, t=requested.t, sweep=requested.sweep, starts=len(moves), duration=round(duration,3),
                   method=moves[0].v[0][4] if moves else "", far=round(delta,3),
                   outcome=outcome.v[0][2] if outcome else "cut", reason=outcome.v[0][-1] if outcome else "",
                   still=sum(e.v[3]<.5 for e in choices), later=len(choices), idle=sum(e.v[19] for e in choices),
                   blocked=sum(e.v[16][0]=="guard" for e in choices),
                   prior=seconds(a.samples,screened,requested.t-3,requested.t) if requested.t>=3 else None,
                   open=seconds(a.samples,lambda e:not e.v[4][0],requested.t,stop),
                   shield=seconds(a.samples,screened,requested.t,requested.t+6) if requested.t+6<=a.end.t else None,
                   shot=sum(requested.t<=e.t<stop for e in a.shots),
                   after=sum(requested.t<=e.t<requested.t+6 for e in a.shots) if requested.t+6<=a.end.t else None)


def active(m):
    rows = [r for a in m.actors for r in sweeps(a)]
    good = [r for r in rows if not r["partial"]]
    def count(tag, subset=good):
        return sum(bool(r.get(tag)) for r in subset)
    claims = [r for a in m.actors for r in halt_outcomes(a)]
    out = dict(offersByActor=len({r["i"] for r in good if r.get("requested")}),
               affectedByActor=len({r["i"] for r in good if r.get("affected")}),
               outcomes=dict(Counter(r["outcome"] for r in claims)),
               laterBusy=sum(r["later"] for r in claims), laterIdle=sum(r["idle"] for r in claims),
               laterStill=sum(r["still"] for r in claims), laterGuard=sum(r["blocked"] for r in claims),
               attemptsByContext=dict(Counter(r["context"] for r in good if r["attempt"])),
               total=len(rows), partial=len(rows)-len(good), complete=len(good),
               contexts=dict(Counter(r["context"] for r in good)),
               causes=dict(Counter(r["cause"] for r in good)),
               initiations=dict(Counter(r["ini"] or "blank" for r in good if r["attempt"])),
               rivalsByActor=len({r["i"] for r in good if r.get("conflict")}))
    out.update({tag:count(tag) for tag in ("held","busy","idle","unknown","earlier","intervening","changed","released","moveGuard","retry","backoff","epoch",
                "settled","searched","noSpot","filtered","requested","halt","attempt","checked","positive",
                "matched","unclear","sameFrame","conflict","direct","burst","shift","affected")})
    out.update(checkedPositive=count("matched",[r for r in good if r.get("positive")]),
               interrupted=count("interrupted"), atomic=count("atomic"),
               atomicMatched=count("matched",[r for r in good if r.get("atomic")]),
               atomicPositive=count("positive",[r for r in good if r.get("atomic")]),
               requests=sum(r["requests"] for r in good), accepted=sum(r["accepted"] for r in good),
               continued=count("attempt",[r for r in good if r["searched"] and not r["halt"]]),
               haltIdle=count("idle",[r for r in good if r["halt"]]),
               offeredCauses=dict(Counter(r["cause"] for r in good if r["requested"])),
               issues=dict(Counter(e.v[0] for a in m.actors for e in a.by["issued"])),
               transitions=dict(Counter(e.v[0][2] for a in m.actors for e in a.transitions if e.v[0][3]=="halt")))
    if m.scene == "lull":
        out["afterIdle"] = {
            label: dict(Counter(r["afterIdle"] for r in good if "afterIdle" in r and r["context"] == label))
            for label in ("free", "owned", "attack", "attackOwned")
        }
    samples = [e for a in m.actors for e in a.by["s"]]
    shots = [e for a in m.actors for e in a.shots]
    idle = [e for e in samples if e.v[6]]
    out.update(samples=len(samples), exposed=sum(not e.v[4][0] for e in samples),
               idleSamples=len(idle), screenedIdle=sum(screened(e) for e in idle),
               coveredIdle=sum(e.v[4][0] for e in idle), idleOwned=sum(e.v[3][2] and e.v[2][0]=="STOP" for e in idle),
               primary=len(shots), stationary=sum(e.v[2]<.5 for e in shots),
               stopShots=sum(e.v[1]=="STOP" and e.v[4] and e.v[2]<.5 for e in shots),
               passiveShots=sum(e.v[1]=="STOP" and e.v[4] and e.v[2]<.5 and not e.v[3] for e in shots),
               attackShots=sum(e.v[1]=="ATTACK" and e.v[2]<.5 for e in shots))
    return out


def delayed(a):
    """First qualifying pause per member. One restart cannot credit several waits."""
    start, = a.by["departure"]
    samples = [e for e in a.samples if e.t > start.t]
    def free(e):
        return (not e.v[3][0] and not any(e.v[3][j] for j in (2,5,6)) and
                e.v[2][0] in ("","MOVE") and e.v[9] and e.v[10] == start.v[10] == e.v[11])
    episodes = []
    since = None
    for j,e in enumerate(samples):
        if free(e) and e.v[1] < .3:
            if since is None:
                since = e
            continue
        if since and samples[j-1].t - since.t >= 3:
            status = "window"
            until = a.end.t
            for obs in samples[j:]:
                if not free(obs):
                    status, until = "break", obs.t
                    break
                if since.v[0][1] - obs.v[0][1] >= 3:
                    status, until = "resumed", obs.t
                    break
            if any(since.t<=r.t<=until for r in a.by["issued"]+a.transitions+a.by["task"]):
                status = "break"
            return [[since.t, samples[j-1].t, status, until]]
        since = None
    if since and a.end.t - since.t >= 3:
        episodes.append([since.t,a.end.t,"window",a.end.t])
    return episodes


def opening(a):
    close, = a.by["close"]
    begin, = a.by["open"]
    order, = a.by["departure"]
    available = [e for e in a.samples if e.t < close.t]
    after = [e for e in a.samples if e.t >= order.t]
    shots = [e for e in a.shots if e.t < close.t]
    here = [e for e in shots if e.v[2]<.5 and dist(e.v[5],a.start[8])<=1.5]
    clear = [e for e in shots if e.v[8]>.5 and a.start[10][0] in e.v[6:8]]
    contact = [e for e in here if e in clear]
    shadow = [r for r in sweeps(a) if not r["partial"] and r["t"] < close.t]
    claim = first(a.phases("moving"),lambda e:e.t<close.t)
    held = first(a.phases("holding"),lambda e:e.t<order.t)
    feedback = first(a.phases("released"),lambda e:e.t>=order.t)
    plan = first(after,lambda e:plan_matches(e.v[2],a.goal))
    progress = first(after, lambda e: dist(e.v[0],a.goal)<=dist(order.v[0],a.goal)-3)
    home = first(after,lambda e:dist(e.v[0],a.goal)<1.5)
    def latency(e):
        return round(e.t-order.t,3) if e else None
    own = [e for e in a.samples if close.t+.3<=e.t<order.t]
    # The shutter is absent until closure. Only local geometry earns screening credit.
    shield = seconds(a.samples,screened,0,close.t)
    chest = seconds(a.samples,lambda e:e.v[4][2],0,close.t)
    screen = first(available,screened)
    visits = []
    for q in shadow:
        c = first(a.by["choice"],lambda e:e.sweep==q["sweep"])
        t = c.t
        action = c.v[16]
        # Stop local-cover credit at closure. Also count protection of any origin for a full 6 s.
        visits.append(dict(t=t, sweep=q["sweep"], cause=q["cause"], actual=q["ini"],
                           admitted=q["halt"], unclear=q.get("unclear"), context=q["context"],
                           stance=action[2] if action[0]=="attempt" else "",
                           direct=action[3] if action[0]=="attempt" else None,
                           burst=action[4] if action[0]=="attempt" else None,
                           ready=c.v[0][1], speed=c.v[3], activity=c.v[15],
                           atStart=dist(c.v[2],a.start[8]) <= 1.5, dated=c.v[7][0] and 0<=c.v[7][1]<30,
                           sameFrame=q.get("sameFrame"), simultaneous=q.get("conflict"),
                           affected=q.get("affected"), priorShots=sum(e.t<t for e in shots),
                           clearAfter=sum(e.t>=t for e in clear),
                           hereAfter=sum(e.t>=t for e in contact),
                           openTime=round(close.t-t,3),
                           protectedUntilClose=seconds(a.samples,screened,t,close.t),
                           chestUntilClose=seconds(a.samples,lambda e:e.v[4][2],t,close.t),
                           anyScreen6=seconds(a.samples,lambda e:all(e.v[4][:2]),t,t+6),
                           anyChest6=seconds(a.samples,lambda e:e.v[4][0],t,t+6)))
    return dict(i=a.i,label=a.label,start=a.start[7][0],open=not begin.v[0][0],close=round(close.t,3),
                shutter=bool(own) and all(e.v[4][0] for e in own),
                checks=visits, first=shadow[0] if shadow else None, conflicts=sum(r.get("conflict",0) for r in shadow),
                direct=sum(r.get("direct",0) for r in shadow), affected=sum(r.get("affected",0) for r in shadow),
                claim=claim.t if claim else None, hold=held.t if held else None,
                screen=screen.t if screen else None, protected=shield, chest=chest,
                moveOpen=seconds(a.samples,lambda e:not e.v[4][0],claim.t,min(close.t,held.t if held else close.t))
                         if claim else None,
                dated=begin.v[1][1]>=0, reach=round(max(dist(e.v[0],a.start[8]) for e in available),3),
                stance=begin.v[5] if len(begin.v)>5 else "",
                shots=len(shots),here=len(here),visible=len(contact),clear=len(clear),
                clear6=sum(e.t<6 for e in clear),
                firstClear=clear[0].t if clear else None,
                fireTasks=sum(e.v[1]==0 and e.v[0]=="bcombat_fnc_task_fire" and e.v[5] for e in a.by["task"] if e.t<close.t),
                firstShot=shots[0].t if shots else None, firstHere=here[0].t if here else None,
                beforeOrder=order.v[2][0], claimed=order.v[3][2], release=latency(feedback),
                reason=feedback.v[0][-1] if feedback else "", plan=latency(plan),
                gain=latency(progress), visit=latency(home), end=round(dist(a.end.v[0],a.goal),2),
                endCmd=a.end.v[2][0], owned=a.end.v[3][2])


def low_trial(a):
    """Split by actual readiness before the second sweep. Preserve the entire cohort."""
    close, = a.by["close"]
    order, = a.by["departure"]
    claims = [r for r in a.log if r[2:4]==["moving","halt"]]
    result = dict(i=a.i, duration=round(close.t), events=close.v[2], position=a.by["open"][0].v[4],
                  logHalt=bool(claims), stop=order.v[2][0]=="STOP" and order.v[3][2],
                  endNear=dist(a.end.v[0],a.goal)<1.5)
    if not a.by["choice"]:
        return result
    r = opening(a)
    q = first(r["checks"],lambda e:3<=e["t"]<5)
    free = bool(q and q["context"]=="free" and q["ready"] and q["atStart"] and q["dated"] and not q["priorShots"])
    result.update(free=free, decision=q, firstShot=r["firstShot"], firstClear=r["firstClear"],
                  used=r["clear"]>0, usedHere=r["visible"]>0, used6=r["clear6"]>0,
                  timeToClear=round(r["firstClear"]-q["t"],3) if free and r["firstClear"] is not None else None,
                  move=r["claim"], hold=r["hold"], reach=r["reach"], beforeOrder=r["beforeOrder"],
                  gain=r["gain"], visit=r["visit"], release=r["release"], releaseReason=r["reason"])
    return result


def attack_order(a):
    """The active command can cover a second command. Require a matching plan to credit a Move."""
    start, = a.by["departure"]
    cut, = a.by["cut"]
    order, = a.by["order"]
    assert 16<=cut.t<16.3
    if not a.by["s"]:
        return dict(i=a.i, requested=order.v[0], cmd=start.v[2][0], held=start.v[3][2],
                    beforeCut=cut.v[2][0], endCmd=a.end.v[2][0], endHeld=a.end.v[3][2],
                    closeToGoal=dist(a.end.v[0],a.goal)<1.5)
    commands = [e for e in a.by["command"] if e.t>=start.t]
    after = [e for e in a.samples if e.t>=start.t]
    plan = first(after,lambda e:plan_matches(e.v[2],a.goal))
    gain = first(after,lambda e:plan and e.t>=plan.t and dist(start.v[0],a.goal)-dist(e.v[0],a.goal)>=3)
    visit = first(after,lambda e:plan and e.t>=plan.t and dist(e.v[0],a.goal)<1.5)
    nearest = min(dist(e.v[0], a.goal) for e in [start, *after])
    releases = [e for e in a.phases("released") if e.t>=start.t]
    unmasked = first(after,lambda e:e.t>=cut.t and e.v[2][0] not in ("ATTACK","ATTACKFIRE","ATTACK AND FIRE"))
    return dict(i=a.i, requested=order.v[0], cmd=start.v[2][0], held=start.v[3][2], trigger=start.v[3][3],
                immediate=order.v[1][0], beforeCut=cut.v[2][0], heldAtCut=cut.v[3][2],
                during=[e.v[0] for e in commands if e.t<cut.t], later=[e.v[0] for e in commands if e.t>=cut.t],
                cut=cut.t, after=unmasked.v[2][0] if unmasked else None,
                afterAt=unmasked.t if unmasked else None, orderSpeed=start.v[1],
                orderTask=start.v[3][0], orderPos=start.v[0],
                bestGain=round(dist(start.v[0], a.goal) - nearest, 3), reached=nearest < 1.5,
                movedAt=plan.t if plan else None, gain=gain.t if gain else None, visit=visit.t if visit else None,
                advance=round(dist(start.v[0],cut.v[0]),3), end=round(dist(a.end.v[0],a.goal),3),
                endCmd=a.end.v[2][0], endHeld=a.end.v[3][2], closeToGoal=dist(a.end.v[0],a.goal)<1.5,
                releases=[[e.t,e.v[0][4],e.v[0][-1]] for e in releases])


def summary(m):
    result = dict(run=m.run,case=m.case,fixture=m.meta["fixture"][:8],cost=m.cost,**m.endpoints())
    if m.scene=="lull" and m.meta["fixture"].startswith("6821ca1"):
        # Only this calibration predates the benchmark counter and pre-request read.
        result.update(calibration=True, events=sum(len(a.by["shot"]) for a in m.actors))
    elif m.scene in ("lull","window"):
        result["events"] = sum(a.by["owner"][0].v[4] for a in m.actors)
        if m.mode != "plain":
            assert all(len(a.by["shot"])==a.by["owner"][0].v[4] for a in m.actors)
    if m.scene=="window":
        state = [a.by["open"][0].v for a in m.actors]
        if all(len(row)>3 for row in state):
            assert all(row[3] for row in state), "COVER still locked"
        if all(len(row)>8 for row in state):
            assert all(row[8]==0 for row in state), "shot in warm-up"
        if m.case.startswith("stack"):
            result["orders"] = [attack_order(a) for a in m.actors]
            assert sum(r["requested"] for r in result["orders"])==2
        if all(a.label=="low" for a in m.actors):
            result["low"] = [low_trial(a) for a in m.actors]
        result.update(warm=sum(r[2] and r[3]>=0 and r[4] for r in m.warm),
                      initialDated=sum(row[1][1]>=0 for row in state),
                      early=[a.by["close"][0].v[2] for a in m.actors],
                      endPlans=[a.end.v[2][0] for a in m.actors])
    if m.scene in ("group","route"):
        members = [a for a in m.actors if a.label=="member"]
        result.update(atMove=sum(screened(a.by["departure"][0]) for a in members),
                      gainSouth=sum(a.by["departure"][0].v[0][1]-a.end.v[0][1]>=3 for a in members))
    if m.scene=="route":
        wps = [e for a in m.actors for e in a.by["waypoint"]]
        assert len(wps) == 4 and all(e.v[1]=="MOVE" for e in wps)
        for wp in wps:
            leader = m.actors[wp.actor]
            assert leader.label == "leader"
            target = [x-y for x,y in zip(wp.v[0][:2], leader.base[:2])]
            assert dist(target,leader.goal) < .1
        result["waypoints"] = len(wps)
    if m.mode != "trace":
        return result
    if m.scene=="wall":
        result["orders"] = {label:walls([a for a in m.actors if a.label==label]) for label in ["6.35","8"]}
    elif m.scene in ("group","route"):
        result.update(groups(m.actors))
        result.update(changes=sum(a.end.v[10]!=a.end.v[11] for a in members),
                      pauses=dict(Counter(ep[2] for a in members for ep in delayed(a))),
                      resumedActors=sum(any(ep[2]=="resumed" for ep in delayed(a)) for a in members),
                      issues=dict(Counter(e.v[0] for a in m.actors for e in a.by["issued"])))
    else:
        result.update(active(m))
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs",type=Path,nargs="+")
    option = parser.add_mutually_exclusive_group()
    option.add_argument("--actors",action="store_true")
    option.add_argument("--sweeps",action="store_true")
    option.add_argument("--claims",action="store_true")
    option.add_argument("--trace",type=int,metavar="ACTOR")
    args = parser.parse_args()
    validate()
    if not __debug__:
        sys.exit("Run with assertions enabled")
    for path in args.logs:
        m = Mission(path)
        if args.trace is not None:
            for e in m.actors[args.trace].events:
                if e.tag != "s":
                    print(m.run,round(e.t,3),e.actor,e.sweep,e.tag,json.dumps(e.v))
        elif args.sweeps or args.actors or args.claims:
            if m.mode != "trace":
                raise ValueError("Use trace logs for decisions and actor details")
            for a in m.actors:
                if args.claims:
                    rows = halt_outcomes(a)
                elif args.sweeps or m.scene=="lull":
                    rows = sweeps(a)
                elif m.scene=="wall":
                    rows = [wall(a)]
                elif m.case.startswith("stack"):
                    rows = [attack_order(a)]
                elif m.scene=="window":
                    rows = [opening(a)]
                else:
                    rows = [dict(group(a),pauses=delayed(a))]
                for row in rows:
                    print(json.dumps(dict(run=m.run,**row)))
        else:
            print(json.dumps(summary(m)))


if __name__ == "__main__":
    main()
