"""Read one verified assignment. Preserve event order, including ties within a frame."""
from collections import defaultdict, namedtuple
from dataclasses import dataclass
from hashlib import sha256
import json
from math import dist

from launch import validate

State = namedtuple("State", """pos speed pose cmd plan task own stop moving level age anchor gap gap0 prior
    trigger form fl leader separation slot wp count wtype attack assigned pursuit force unitpos
    sidestep hop threat quiet deadline goal local alive behaviour animation overwatch waypoint""")
View = namedtuple("View", "mask other fix eye aim personal seen error")
N = 12
CUT = 62


def check(ok, why):
    if not ok:
        raise ValueError(why)


def distance(a, b):
    return dist(a[:2], b[:2])


def sight(v):
    return v.fix and v.error <= 2 and max(v.eye, v.aim) > .5


def screen(v):
    return v.mask & 7 == 7


@dataclass
class Event:
    index: int
    kind: str
    t: float
    i: int
    data: list
    state: State | None
    views: tuple
    frame: int | None

    @property
    def screens(self):
        return {j for j, v in enumerate(self.views) if screen(v)}

    @property
    def sees(self):
        return {j for j, v in enumerate(self.views) if sight(v)}

    @property
    def useful(self):
        return self.screens & self.sees

    @property
    def phase(self):
        if self.kind == "owner" and self.data[0] == "cover":
            return self.data[1]
        return ""


def parse(index, row):
    kind, t, i, data, *extra = row
    if extra:
        st, views, frame = extra
        return Event(index, kind, t, i, data, State(*st), tuple(View(*v) for v in views), frame)
    return Event(index, kind, t, i, data, None, (), None)


class Mission:
    def __init__(self, path):
        self.path = path
        name, digest, err = next(x for x in json.loads((path.parent/"index.json").read_text()) if x[0] == path.name)
        check(not err and sha256(path.read_bytes()).hexdigest() == digest, name)
        meta, rows = validate(path)
        self.run, self.fixture = meta["run"], meta["fixture"]
        self.case, self.rep = meta["params"][1], meta["params"][3]
        self.control = meta.get("no_cover", False)
        check(rows[0] == ["settings","VR",not self.control,1,[40,25],True,True,False,True,True,True,-1,True,3,.5,15,30], "settings")
        check(len(meta["params"])==6,"development calibration only. Read the raw record via launch.validate")
        self.events = [parse(k, r) for k, r in enumerate(rows[1:])]
        self.opening = meta["params"][5]
        self.reversals = sum(a.t > b.t for a,b in zip(self.events, self.events[1:]))
        check(not self.reversals, "time reversal")
        self.tracks = [[] for _ in range(N)]
        self.shots = {}
        self.hits = defaultdict(list)
        self.near = defaultdict(list)
        for e in self.events:
            if 0 <= e.i < N and e.kind not in ("wall", "enemy"):
                self.tracks[e.i].append(e)
            if e.kind in ("shot", "enemy"):
                check(e.data[0] not in self.shots, "duplicate projectile serial")
                self.shots[e.data[0]] = e
            elif e.kind == "impact" and e.data[0] > 0:
                s = self.shots[e.data[0]]
                if e.data[1] == s.i + (N if s.kind == "enemy" else 0):
                    self.hits[e.data[0]].append(e)
            elif e.kind == "near" and e.data[3] > 0:
                s = self.shots[e.data[3]]
                if s.kind == "enemy" and s.i in e.data[1:3]:
                    self.near[e.data[3]].append(e)
        self.polls = [[e for e in tr if e.kind == "poll"] for tr in self.tracks]
        self.ticks = [e for e in self.events if e.kind == "tick"]
        for field, t in (("start", 0), ("private", CUT), ("turn", 72), ("gone", 78), ("close", 105)):
            e, = (x for x in self.events if x.kind == field)
            check(0 <= e.t - t < .5, field)
            setattr(self, field, e)
        check(self.close.data[0] == len(self.shots), "projectile count")
        check(self.start.data[-1]==self.case and self.close.data[1]==self.private.i, "assignment")
        check(sum(e.kind=="wall" for e in self.events)==10, "wall field")
        check(all(any(e.kind==side and e.t<CUT and e.data[1] for e in self.events)
                  for side in ("shot","enemy")), "no exchange")
        if self.control:
            check(not any(e.kind=="claim" for e in self.events), "control took a claim")
        for team, tick in zip(zip(*self.polls, strict=True), self.ticks, strict=True):
            check(all(p.t == tick.t and p.state.alive and p.state.local and
                      len(p.views) == (3 if p.index < self.gone.index else 0) for p in team), "partial sample")
            check(all(r[4] and r[5] for r in tick.data[0]), "invalid opponent")
        check(self.ticks[0].t == 0 and self.ticks[-1].t == self.close.t, "window")
        self.maxgap = max(b.t-a.t for a,b in zip(self.ticks, self.ticks[1:]))
        check(self.maxgap <= .4, "sample gap")

    def impacts(self, shot):
        """Enemies actually struck by a primary round from this actor."""
        return {e.i-N for e in self.hits.get(shot.data[0], ()) if e.i >= N} if shot.data[1] else set()

    def pressure(self, i, start, end):
        """Distinct primary enemy rounds with matching Suppressed or HitPart, by event time."""
        result = {}
        for e in self.tracks[i]:
            if e.kind not in ("impact", "near") or not start <= e.t < end:
                continue
            serial = e.data[0] if e.kind == "impact" else e.data[3]
            s = self.shots.get(serial)
            if s and s.kind == "enemy" and s.data[1] and (
                    e in self.near.get(serial, ()) or e in self.hits.get(serial, ())):
                result.setdefault(serial,e)
        return list(result.values())
