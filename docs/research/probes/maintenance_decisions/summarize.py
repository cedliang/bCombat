"""Read only complete missions. Each output line represents a fresh mission or an actor within one."""
import argparse
from collections import Counter, defaultdict
from dataclasses import dataclass
import json
from math import dist
from pathlib import Path
import statistics
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from records import read
from launch import BASE, WINDOW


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
        self.config, = [r[1] for r in rows if r[0] == "config"]
        assert self.config[:9] == [True,-1,False,True,self.arm == "on",True,1,3,6]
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
                moved=round(moved.t-t,3) if moved else None, end=round(gain(a.end),2),
                leader=round(dist(a.end.v[7],departure.v[7]),2),
                slot=round(dist(a.end.v[8],departure.v[8]),2) if a.end.v[8] and departure.v[8] else None,
                away=bool(away), back=returned, walk=walk, stopped=a.end.v[2][0] == "STOP",
                formed=a.end.v[9],
                orders=any(plan_matches(e.v[2],a.goal) for e in after))


def groups(actors):
    rows = [group(a) for a in actors]
    stats = [r for r in rows if r["role"] == "member"]
    counts = ("startOpen","claim","hold","held","screen","away","back","walk","stopped","formed")
    out = {key:sum(r[key] for r in stats) for key in counts}
    for key in ("travelOpen","protectedAt","chest","both","release","moved","end","leader","slot"):
        out[key] = avg(r[key] for r in stats)
    out.update(leadersMoving=sum(r["role"]=="leader" and r["orders"] and r["end"]>=3 for r in rows),
               releases=sum(r["reason"]=="squad moving" for r in stats), members=len(stats),
               gain3=sum(r["moved"] is not None for r in stats), gain10=sum(r["end"]>=10 for r in stats),
               after3=sum(r["moved"] is not None and r["moved"]>=3 for r in stats),
               delayed=sum(r["release"] is not None and r["moved"] is not None
                           and r["moved"]-r["release"] >= 3 for r in stats))
    return out
