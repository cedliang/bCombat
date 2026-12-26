"""Validate the clock and event ledger, then export auditable observations."""
import argparse
from collections import Counter, defaultdict, namedtuple
from bisect import bisect_right
from dataclasses import dataclass, field
import csv
import json
from pathlib import Path


def require(test, msg):
    if not test:
        raise ValueError(msg)


Man = namedtuple("Man", "sec uid at hold epoch spot foe task behaviour command pose unitpos speed basis "
                 "screen prone eye view known age looking memory level quiet retained corner")
Estimate = namedtuple("Estimate", "sec uid foe alive known place age error ok since drift personalAge personal ignored miss")
Angle = namedtuple("Angle", "foe age miss alive within same rise centre viaRise viaLane visible")
Snapshot = namedtuple("Snapshot", "at uid hold leader pose command speed behaviour age retained")
SITES = ("Sofia", "Neochori", "Kavala")
ARMS = ("off", "on")


@dataclass
class Life:
    begin: float
    hid: int
    uid: int
    trigger: str
    origin: str
    foe: int
    first_cap: float
    epoch: int
    leader: bool
    end: float = None
    reason: str = ""
    refusal: str = ""
    check: float = -1
    changes: list = field(default_factory=list)
    renewals: list = field(default_factory=list)
    reviews: list = field(default_factory=list)

    def at_cap(self, cap):
        """First observed clause at the deadline, before any later hand-back."""
        return next((why for at, why, *_ in self.reviews if at >= cap - .16),
                    self.refusal or "unread")

    def deadline(self, t):
        cap = self.first_cap
        for at, new, *_ in self.changes:
            if at > t:
                break
            cap = new
        return cap

    def due(self):
        """One deadline per interval. Adoption can replace a cap before it falls due."""
        cap = self.first_cap
        for at, new, _, _ in self.changes:
            if at >= cap:
                yield cap, at, "renewed" if any(abs(r - at) < .2 for r in self.renewals) else "changed"
            cap = new
        if self.end >= cap:
            yield cap, self.end, self.at_cap(cap)

    @property
    def kind(self):
        if self.epoch >= 0:
            return "halt"
        return self.trigger

    def spans(self, m):
        return self.uid == m.uid and self.begin <= m.at <= self.end


def unique(rows, key):
    values = {}
    for x in rows:
        k = key(x)
        require(k not in values, f"duplicate {k}")
        values[k] = x
    return values


def lives(events, stop):
    result = unique((Life(*v) for v in events["begin"]), lambda h: h.hid)
    for at, hid, *change in events["cap"]:
        result[hid].changes.append([at, *change])
    for at, hid, *review in events["review"]:
        result[hid].reviews.append([at, *review])
    for at, hid, why, clause, checked in events["end"]:
        h = result[hid]
        require(h.end is None and at >= h.begin, f"bad end {hid}")
        h.end, h.reason, h.refusal, h.check = at, why, clause, checked
    for h in result.values():
        if h.end is None:
            h.end, h.reason = stop, "censored"
    for at, uid, phase, *_ in events["owner"]:
        if phase != "renewed":
            continue
        matches = [h for h in result.values() if h.uid == uid and h.begin <= at <= h.end and
                   any(abs(c[0] - at) < .2 for c in h.changes)]
        require(len(matches) == 1, f"unmatched renewal {uid} at {at}")
        matches[0].renewals.append(at)
    return result


def state(m):
    if m.hold:
        return "hold"
    if m.task:
        return "task"
    if m.speed >= .5:
        return "moving"
    return "idle"


def opportunities(m, angles):
    window = 30 <= m.age < 180 and not m.looking
    return dict(window=window, stored=m.memory[0] > 0, known=m.memory[1] > 0,
                both=window and m.memory[1] > 0, spot=m.spot, looking=m.looking,
                centre=any(a.centre for a in angles), rise=any(a.rise for a in angles),
                lane=any(a.viaLane >= 0 for a in angles),
                angle=any(max(a.viaLane, a.viaRise) >= 0 for a in angles),
                named=any(max(a.viaLane, a.viaRise) == 2 for a in angles),
                man=any(max(a.viaLane, a.viaRise) > 0 for a in angles),
                newNamed=any(max(a.viaLane, a.viaRise) == 2 and not a.visible for a in angles),
                possible=any(a.visible for a in angles),
                within=any(a.alive and a.within for a in angles), same=any(a.same for a in angles))


class Fight:
    def __init__(self, path):
        lines = path.read_text().splitlines()
        self.meta = json.loads(lines[0])
        self.town = self.meta["town"]
        self.slot = self.meta["slot"]
        self.arm = self.meta["arm"]
        self.look = self.meta.get("look", False)
        self.name = f"{self.town}-{self.slot}-{self.arm}"
        if self.look:
            self.name = f"{self.town}-{self.slot}-{self.meta['quiet']}-{self.meta['repeat']}-{self.arm}"
        self.march = self.slot == 4
        data = self.data = defaultdict(list)
        for line in lines[1:]:
            if "[QS] " in line:
                tag, *row = json.loads(line.split("[QS] ", 1)[1])
                data[tag].append(row)
        require(self.meta["ok"], self.name + " failed mission")
        (self.start, world, self.version, config), = data["start"]
        (self.lull, self.n, wall), = data["lull"]
        (self.after, march, elapsed), = data["after"]
        (self.stop, samples, count, frames, cost, peak, seconds), = data["done"]
        self.rate = (self.after - self.lull) / (elapsed - wall)
        self.fps = frames / seconds
        self.cpu, self.peak = cost / frames, peak
        require(world.lower() == "altis" and self.meta["variant"] == config[3] and march == self.march == config[-1],
                "wrong scenario")
        keep = self.meta.get("keep", False)
        require([r[1:] for r in data["flags"]] ==
                [[True, True, keep or self.look or self.arm == "on", [300, 120], 10, 180, 30, -1, True, True]] * 2, "switch mismatch")
        if keep:
            require([r[1:] for r in data["keep"]] == [[self.arm == "on", True]] * 2, "keep mismatch")
        if self.look:
            require([r[1:] for r in data["look"]] == [[self.arm == "on"] * 3] * 2, "look mismatch")
        require(self.n == self.meta.get("quiet", 210 if march else 300) and samples == 8 * self.n and
                self.n - .01 <= self.after - self.lull < self.n + .5, "short scene")
        require(not data["lostLog"], "owner log lost entries")
        self.holds = lives(data, self.stop)
        require(len(self.holds) == count, "missing hold")
        self.samples = unique((Man(*r) for r in data["man"]), lambda m: (m.sec, m.uid))
        self.seconds = unique(data["second"], lambda r: r[0])
        self.tk = unique((Estimate(*r) for r in data["tk"]), lambda r: (r.sec, r.uid, r.foe))
        self.snapshot = unique((Snapshot(*r) for r in data["snapshot"]), lambda m: m.uid)
        self.angles = defaultdict(list)
        for sec, hid, angle in data["angle"]:
            self.angles[sec, hid].append(Angle(*angle))
        expected = {(s, i) for s in range(self.n) for i in range(8)}
        require(len(self.samples) + len(data["absent"]) == len(expected) and
                set(self.samples) | {tuple(v) for v in data["absent"]} == expected, "missing or duplicate soldier")
        require(set(self.seconds) == set(range(self.n)), "missing seconds")
        for m in self.snapshot.values():
            require(m.at == self.after and (not m.hold or self.holds[m.hold].spans(m)),
                    self.name + " wrong snapshot")
        for (s, i), m in self.samples.items():
            require(-.01 <= m.at - self.lull - s < 1.15, "late sample")
            require(m.memory[0] >= m.memory[1] >= 0, "bad memory count")
            if m.hold:
                h = self.holds[m.hold]
                require(h.spans(m), "wrong hold")
                if m.foe >= 0:
                    require((s, i, m.foe) in self.tk, "missing held estimate")
                if m.spot:
                    batch = self.angles[s, m.hold]
                    require(len(batch) == len({a.foe for a in batch}) == m.memory[1], "bad geometry")
                    require(all(30 <= a.age <= 180 and a.viaRise in range(-1, 3)
                                and a.viaLane in range(-1, 3) for a in batch), "wrong angle")
        self.near = {int(t - self.lull) for t, *_ in data["near"] if self.lull <= t < self.lull + self.n}
        self.youngest = max((at for t, _, _, at, *_ in data["sight"] if t < self.after), default=-1)
        self.recent = self.after - self.youngest if self.youngest >= 0 else None
        self.looking = sum(row[3] for row in self.seconds.values())
        self.possible = sum(row[4] for row in self.seconds.values())
        # Personal dates may change without a corroborated line. Never apply
        # a date before the observation at which it was first available.
        self.personal = []
        self.refreshed = set()
        for k in self.tk.values():
            if k.alive and k.personal and not k.ignored and k.personalAge >= 0:
                at = self.samples[k.sec, k.uid].at
                stamp = at - k.personalAge
                if stamp > 0:
                    self.personal.append((at, stamp))
                if stamp >= self.lull:
                    self.refreshed.add(k.foe)
        self.personal.sort()
        for i in range(1, len(self.personal)):
            at, stamp = self.personal[i]
            self.personal[i] = at, max(stamp, self.personal[i - 1][1])

    def latest(self, at, age):
        i = bisect_right(self.personal, (at, float("inf")))
        if not i:
            return age
        new = at - self.personal[i - 1][1]
        return min(new, age) if age >= 0 else new

    def return_times(self):
        first = lambda k, keep: min((r[0] for r in self.data[k] if r[0] >= self.after and keep(r)), default=None)
        line = first("line", lambda r: r[1])
        tall = first("line", lambda r: r[2])
        see = first("sight", lambda r: r[3] >= self.after)
        shot = first("shot", lambda r: r[1] < 8)
        return line, tall, see, shot

    def hits(self, origin):
        if origin is None:
            return []
        return [r for r in self.data["hit"] if origin <= r[0] < origin + 30]

    def quiet_holds(self):
        return [h for h in self.holds.values() if h.begin < self.after and h.end > self.lull]

    def quiet_stop(self, m):
        """Observable subset of the hold and stance guards, never an admission."""
        return (m.spot and m.command == "STOP" and m.speed < .5 and not m.task
                and m.at < self.holds[m.hold].deadline(m.at) and m.level == 0 and m.quiet >= 10)

    def late(self):
        ten = unique(self.data["ten"], lambda x: x[1])
        for m in self.snapshot.values():
            h = self.holds[m.hold] if m.hold else None
            release = h.end - self.after if h and h.reason != "censored" else None
            def start(k, uid):
                return next((r[0] - self.after for r in self.data[k] if r[1] == uid), None)
            yield m, release, start("moving", m.uid), start("gone", m.uid), ten.get(m.uid)

    def follow(self, dated=True, strict=False):
        """Initially accepted and alive throughout. Absent readings count as loss."""
        refreshed = {r[2] for r in self.data["sight"] if self.lull <= r[0] < self.after}
        if strict:
            refreshed.update(self.refreshed)
        dead = {i - 8 for t, i in self.data["death"] if t < self.after and i >= 8}
        for (sec, uid, foe), k in self.tk.items():
            if sec or not k.alive or (k.since >= 0) != dated or not k.ok or foe in refreshed:
                continue
            if uid not in self.snapshot or foe in dead:
                continue
            rows = [self.tk.get((s, uid, foe)) for s in range(self.n)]
            if all(x is None or x.alive for x in rows):
                yield rows

    def cohort(self):
        # The observer always logs a reading once there has been a sight.
        for rows in self.follow():
            require(None not in rows, "missing dated estimate")
            yield rows


def panel(root, partial=False):
    fights = [Fight(p) for p in sorted(root.glob("*/*.rpt"))]
    require(len({(f.meta["mod"], f.meta["revision"], f.meta.get("keep", False)) for f in fights}) == 1,
            "missing or mixed builds")
    index = unique(fights, lambda f: (f.town, f.slot, f.arm))
    if not partial:
        require(set(index) == {(t, s, a) for t in SITES for s in (1, 3, 4) for a in ARMS}, "incomplete panel")
        for t in SITES:
            for s in (1, 3, 4):
                a, b = (index[t, s, k] for k in ARMS)
                require(a.meta["variant"] == b.meta["variant"], "unpaired orientation")
    return sorted(fights, key=lambda f: (f.march, SITES.index(f.town), f.slot, f.arm))


def export(fights, root):
    root.mkdir(exist_ok=True, parents=True)
    for key, columns, get in [
        ("men", Man._fields, lambda f: f.samples.values()),
        ("estimates", Estimate._fields, lambda f: f.tk.values()),
        ("angles", ("sec", "hold", *Angle._fields),
         lambda f: ((sec, hid, *a) for (sec, hid), angles in f.angles.items() for a in angles)),
        ("holds", tuple(Life.__dataclass_fields__), lambda f: (vars(h).values() for h in f.holds.values())),
    ]:
        with (root / (key + ".csv")).open("w", newline="") as stream:
            writer = csv.writer(stream)
            writer.writerow(("fight", *columns))
            for f in fights:
                for row in get(f):
                    writer.writerow((f.name, *row))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("--partial", action="store_true")
    parser.add_argument("--csv", type=Path)
    args = parser.parse_args()
    fights = panel(args.root, args.partial)
    if args.csv:
        export(fights, args.csv)
    for f in fights:
        print(f.name, f.n, len(f.samples), len(f.holds), len(f.near), f.recent, f.looking, f.possible,
              Counter(state(m) for m in f.samples.values()), "cohort", len(list(f.cohort())))
