"""Classify started cover trips, trace the four ways of running, and compare matched pairs."""
import argparse
import csv
from collections import Counter, defaultdict
from dataclasses import dataclass
from hashlib import sha256
import json
from pathlib import Path
import re
from math import ceil
from statistics import mean, median

from body import quartiles
from own import interval
from places import paired_rate, describe
from read import require
from run import STRIDE_ARMS, ORIGINS, WALL_ARMS
import walls


@dataclass
class Trip:
    kind: str
    side: str
    via: str
    action: dict
    log: dict

    @property
    def started(self):
        return self.via != "no order" and isinstance(self.action["close"]["body"]["near05"], (int, float))

    @property
    def reason(self):
        end = self.action["close"]
        return "arrived" if end["result"] == "arrived" else end["reason"] or end["result"]

    @property
    def notes(self):
        return [l["note"] for l in self.action["legs"]]

    @property
    def first(self):
        if self.log["probe"]:
            return self.log["probe"][0][2] or "accepted"
        if self.kind == "room":
            return "indoor"
        if self.action["legs"][0]["method"] == "direct hop":
            return "route" if "route" in self.notes[0] else "launch" if "launch" in self.notes[0] else "direct"
        match = re.search(r"no hop \((.*)\)", self.notes[0])
        return match[1] if match else "unnamed"

    @property
    def finish(self):
        result, = self.log["finish"]
        return result

    @property
    def motion(self):
        return self.finish[6] or self.finish[5]

    @property
    def blocked(self):
        return bool(self.log["brake"]) or any("after hop (blocked)" in l for l in self.notes)

    @property
    def route_refused(self):
        # An empty request at expiry repeats the direct probe, which can
        # also report obstacle. Only the direct probe ever tries bends.
        return any(mode == "route" and why == "obstacle" and not sum(bends)
                   for _, mode, why, bends in self.log["probe"])

    @property
    def box_brake(self):
        return any(b[1] == "box" and b[2] for b in self.log["brake"])

    @property
    def routed(self):
        return any(l["method"] == "direct hop" and "route" in l["note"] for l in self.action["legs"])


def read(path, arm):
    lines = path.read_text(errors="replace").splitlines()
    meta = json.loads(lines[0])
    require(meta["ok"] and meta["arm"] == arm and meta["fps"] == 60, "failed fight")
    old = arm in WALL_ARMS
    trips, links = {}, defaultdict(lambda: defaultdict(list))
    stop = None
    for line in lines:
        if '[WALL] ["run"' in line:
            _, i, _, _, kind, blocked = json.loads(line.split("[WALL] ")[1])
            side = "unknown" if old and kind != "wall" else "blocked" if blocked else "clear"
            trips[i] = kind, side
        elif '[WALL] ["end",' in line:
            stop = json.loads(line.split("[WALL] ")[1])[1]
        elif "[WAY] " in line:
            tag, i, *detail = json.loads(line.split("[WAY] ")[1])
            links[i][tag].append(detail)
    stretch = walls.actions(lines, path, arm)
    if arm in ("before", "after"):
        require(links["panel"]["flags"] == [[True, True, arm == "after"]] * 2, "wrong route settings")
        if arm == "before":
            require(not any(l["bypass"] for l in links.values()), "repair running in control")
    require({i for i in links if links[i]["finish"]} <= trips.keys(), "unknown trip in trace")
    rows = []
    for i, (kind, side) in trips.items():
        a = stretch.actions[i]
        via = walls.method(a["legs"])
        row = Trip(kind, side, via, a, links[i])
        if arm not in ("before", "after", "box", "surface", *STRIDE_ARMS) and not row.started:
            continue
        if not old:
            # A last order can be closed by deletion after the observer
            # has stopped. Preserve its order in the hit denominator.
            if not row.log["finish"]:
                require(not row.started and row.reason == "open at end" and stop is not None
                        and abs(a["close"]["time"] - stop) <= .01, f"incomplete trace in {path}")
            else:
                require(len(row.finish) == 11 and len(row.finish[0]) == 9, "bad summary")
        rows.append(row)
    return meta, rows


def cohort(root, arm):
    digest, builds, group = sha256(), set(), {}
    for path in sorted((root / arm).glob("*.rpt")):
        meta, rows = read(path, arm)
        key = meta["town"], meta["slot"]
        require(key not in group, "duplicate slot")
        group[key] = rows
        digest.update(path.read_bytes())
        builds.add(meta["mod"])
    slots = (1, 3) if arm == "observe" else (1, 3, 4, 6)
    require(set(group) == {(t, s) for t in ORIGINS for s in slots} and len(builds) == 1, "mixed or missing fights")
    print(arm, "build", *builds, "logs", digest.hexdigest())
    return group


def route_outcome(t):
    answers = t.log["answer"]
    if any(a[7] for a in answers):
        return "intersects"
    if any(a[3] for a in answers):
        return "way"
    for why in ("off terrain", "long way round", "gone", "no route", "distance", "superseded"):
        if any(a[2] == why for a in answers):
            return why
    return "not asked"


def causes(rows):
    failures = [t for t in rows if t.reason != "arrived"]
    out = [t for t in failures if t.reason == "timed out"]
    print("starts failures timeouts", len(rows), len(failures), len(out),
          "reasons", Counter(t.reason for t in failures))
    if rows[0].log["finish"]:
        print("on failures: asked, answered, route hop, blocked handover",
              sum(bool(t.log["answer"]) for t in failures), sum(any(a[3] for a in t.log["answer"]) for t in failures),
              sum(t.routed for t in failures), sum(t.blocked for t in failures))
        print("expiry: still, closing, screened, roof", sum(direction(t) == "still" for t in out),
              sum(direction(t) == "closing" for t in out), sum(t.finish[7] == 1 for t in out), sum(t.finish[8] for t in out))
    print("first", Counter(t.first for t in failures), "via", Counter(t.via for t in failures))
    print("timeouts", Counter(t.via for t in out), "route", sum(t.routed for t in out),
          "braked blocked", sum(t.blocked for t in out), "left", quartiles([t.action["close"]["left"] for t in out]))


def diagnostic(rows):
    for kind in ("wall", "room", "other"):
        for side in ("blocked", "clear", "unknown"):
            group = [t for t in rows if (t.kind, t.side) == (kind, side)]
            if group:
                print(kind, side)
                causes(group)
    causes(rows)
    if not rows[0].log["finish"]:
        return
    for group in ("all", "outdoor", "wall", "room", "other"):
        sel = [t for t in rows if group in ("all", t.kind) or group == "outdoor" and t.kind != "room"]
        failed = [t for t in sel if t.reason != "arrived"]
        out = [t for t in failed if t.reason == "timed out"]
        if not out:
            continue
        print(group, len(sel), len(failed), len(out))
        print("first", Counter(t.first for t in failed), "launch", Counter(t.log["launch"][0][0] or "ok"
                                                                             for t in failed if t.log["launch"]))
        bends = [p[3] for t in failed for p in t.log["probe"] if p[1] == "first" and sum(p[3])]
        print("bends", len(bends), [sum(col) for col in zip(*bends)], "no full checks", sum(not b[-1] for b in bends))
        asked = [t for t in failed if t.log["answer"]]
        answers = [a for t in asked for a in t.log["answer"]]
        ways = [a for a in answers if a[3] > 0]
        print("asked", len(asked), "ever usable", sum(any(a[3] > 0 for a in t.log["answer"]) for t in asked),
              "responses", Counter(a[2] or "way" for a in answers),
              "delay", quartiles([a[1] for a in ways]), "late", sum(a[1] > .4 for a in ways))
        if ways:
            print("straight / route medians", median(a[4] for a in ways), median(a[5] for a in ways),
                  "maximum delay", max(a[1] for a in ways))
        print("routes", len(ways), "ratio", quartiles([a[5]/a[4] for a in ways if a[4]]),
              "sharp", sum(a[6]>75 for a in ways), "through boxes", sum(a[7]>0 for a in ways))
        print("first intersection", Counter("start" if a[7] == 1 else "end" if a[7] == a[3] - 1 else "middle"
                                            for t in out for a in [next((r for r in t.log["answer"] if r[3]), None)]
                                            if a and a[7]))
        print("outcome failures", Counter(map(route_outcome, failed)), "timeouts", Counter(map(route_outcome, out)))
        print("timeout route refusal / box brake", Counter((t.route_refused, t.box_brake) for t in out))
        print("first answers", Counter(("intersects" if a[7] else "clear", t.reason=="arrived")
                                       for t in sel for a in [next((r for r in t.log["answer"] if r[3]), None)] if a))
        print("route probes", Counter(p[2] or "ok" for t in failed for p in t.log["probe"] if p[1] == "route"))
        print("brake", Counter(b[1] for t in failed for b in t.log["brake"]),
              "inside", sum(not b[-1] for t in failed for b in t.log["brake"]))
        print("deadline", sum(bool(t.finish[6]) for t in out), "direction", Counter(direction(t) for t in out),
              "speed", quartiles([t.motion[1] for t in out]), "gain", quartiles([t.motion[4] for t in out]),
              "walk", quartiles([t.finish[2] for t in out]), "left", quartiles([t.motion[3] for t in out]))
        print("at limit", Counter((direction(t), t.motion[5]) for t in out),
              "closing speed", quartiles([t.motion[1] for t in out if direction(t) == "closing"]))
        print("longest still span", quartiles([t.finish[1] for t in out]), "over ten", sum(t.finish[1] > 10 for t in out))
        print("still", quartiles([t.finish[0][3] for t in out]), "total seconds", [round(sum(c),2) for c in zip(*(t.finish[0] for t in out))],
              "native paths", sum(t.finish[4]>=2 for t in out))
        print("stopped", Counter((t.finish[7],t.finish[8]) for t in out if direction(t)=="still"),
              "shelter", Counter((t.finish[7],t.finish[8]) for t in failed))
        print("timeouts", Counter((t.routed, t.blocked) for t in out), "probes", Counter(t.first for t in out))
        print("alternate clear", Counter("within five" if t.log["goal"][0][0]<=5 else "behind" if t.log["goal"][0][0]<999 else "none"
                                         for t in failed if t.side == "blocked"))
        print("mirrors", [m for t in failed for m in t.log["mirror"]][:20])


def direction(t):
    _, speed, towards, _, gain, *_ = t.motion
    if speed < .5:
        return "still"
    if towards > 0 and gain >= .5:
        return "closing"
    return "away" if towards < 0 else "other"


def failure_rows(arm, fights):
    """Each failed start once. Blank cells are unavailable, never inferred clear."""
    for (town, slot), trips in fights.items():
        for t in trips:
            if t.reason == "arrived":
                continue
            detail = {}
            if t.log["finish"]:
                points = [a for a in t.log["answer"] if a[3]]
                _, speed, towards, left, gain, command, hopping = t.motion
                detail = dict(answers=len(t.log["answer"]), ways=len(points), route=route_outcome(t),
                              delay=points[0][1] if points else "", straight=points[0][4] if points else "",
                              planned=points[0][5] if points else "", refused=t.route_refused, braked=t.box_brake,
                              walked=t.finish[2], left=left, speed=speed, towards=towards, gain=gain,
                              sample="limit" if t.finish[6] else "close", command=command, hopping=hopping,
                              still=t.finish[0][3], longest=t.finish[1], attack=t.finish[0][4], pending=t.finish[0][5],
                              planning=t.finish[0][7], screen=t.finish[7], roof=t.finish[8],
                              mirrored=json.dumps(t.log["mirror"]))
            yield dict(arm=arm, town=town, slot=slot, action=t.action["open"]["id"], kind=t.kind, side=t.side,
                       via=t.via, first=t.first, ran=t.routed, blocked=t.blocked, reason=t.reason, **detail)


def measure(f, trips):
    """One trip may ask again, get several checks and take more than one route."""
    for t in trips:
        checks, used = t.log["bypass"], t.log["used"]
        f.cost["bypass"].extend(ms for ms, _ in checks)
        found = any(n for ms, n in checks)
        require(not used or found, "hop without a recorded detour")
        crossed = [ends for leg, ends in t.log["short"] if leg]
        groups = ["trips", t.side, "rooms" if t.kind == "room" else "outside"]
        if t.kind == "wall":
            groups += ["walls", "wall " + t.side]
        if t.side == "blocked" and t.kind != "room":
            groups.append("outside blocked")
        if used:
            groups.append("ran")
            f.checks["used", t.kind, t.side, t.reason, t.started] += 1
            f.checks["last leg", t.action["legs"][-1]["method"], t.reason] += 1
            f.checks["bends", used[0][0] - 2, t.reason] += 1
        for g in groups:
            c = f.count[g]
            c["replies"] += len(t.log["short"])
            c["cross"] += len(crossed)
            for source, goal in crossed:
                c["both inside" if source and goal else "source inside" if source
                  else "goal inside" if goal else "ends free"] += 1
            c["checked"] += len(checks)
            c["repairs"] += sum(bool(n) for ms, n in checks)
            c["trips checked"] += bool(checks)
            c["found"] += found
            c["took"] += bool(used)
            c["hops"] += len(used)
            c["ordered"] += t.via != "no order"
            if not t.started:
                continue
            c["starts"] += 1
            if t.reason == "timed out":
                c["timeouts"] += 1
                if t.log["short"] and t.log["short"][0][0]:
                    c["timeout first crossed"] += 1
                    c["timeout end inside"] += any(t.log["short"][0][1])
            c["brakes"] += t.blocked
            c["ran a route"] += t.routed
            if t.reason == "arrived":
                elapsed = t.action["close"]["time"] - t.action["open"]["time"]
                # All three clocks round independently to centiseconds.
                seconds = round(elapsed - t.action["close"]["body"]["near05"], 2)
                require(seconds >= -.01, "arrival before progress")
                seconds = max(0, seconds)
                c["arrived"] += 1
                c["arrival seconds"] += seconds
                first = next(l["time"] for l in t.action["legs"] if l["method"] not in ("taken over", "none"))
                c["from order"] += t.action["close"]["time"] - first
                f.cost[g, "seconds"].append(seconds)
            ordered, known, exposed = t.finish[0][:3]
            require(0 <= exposed <= known <= ordered, "incorrect exposure")
            c["ordered seconds"] += ordered
            if known:
                c["sampled"] += 1
                c["known seconds"] += known
                c["exposed"] += exposed
    for key in ("starts", "arrived", "ordered"):
        require(f.count["trips"][key] == f.count["all"][key], "different wall and route counts")


def panel(root):
    builds = set()
    pair = []
    for arm in ("before", "after"):
        fights = {}
        for k, trips in cohort(root, arm).items():
            key, build, f = walls.read(root / arm / f"{k[0]}-{k[1]}.rpt", arm)
            require(key == k, "wrong fight")
            builds.add(build)
            measure(f, trips)
            fights[k] = f
        pair.append(fights)
        for g in ("trips", "blocked", "clear", "walls", "wall blocked", "wall clear",
                  "outside", "outside blocked", "rooms", "ran"):
            c = walls.pooled(fights, g)
            print(g, {k: round(v, 2) for k, v in c.items()}, "time quartiles",
                  quartiles([s for f in fights.values() for s in f.cost[g, "seconds"]]))
        times = sorted(ms for f in fights.values() for ms in f.cost["bypass"])
        if times:
            counts = sum((f.checks for f in fights.values()), Counter())
            print("detours", {k: v for k, v in counts.items() if k[0] in ("used", "last leg", "bends")})
            print("ms mean / p95 / max", mean(times), times[ceil(.95*len(times))-1], max(times))
        for town in ORIGINS:
            sub = {k: f for k, f in fights.items() if k[0] == town}
            print(town, [(k, walls.pooled(sub, k)["arrived"], walls.pooled(sub, k)["starts"])
                         for k in ("trips", "blocked", "walls", "ran")])
    require(len(builds) == 1, "different builds")
    contrast(pair)


def contrast(pair):
    off, on = pair
    for g in ("trips", "blocked", "clear", "walls", "wall blocked", "outside blocked", "rooms"):
        a, b = [walls.pooled(cohort_, g) for cohort_ in pair]
        for n, d, scale in (("arrived", "starts", 100), ("arrival seconds", "arrived", 1),
                            ("from order", "arrived", 1), ("exposed", "sampled", 1)):
            print(g, n, f"{scale*a[n]/a[d]:.3f} -> {scale*b[n]/b[d]:.3f}",
                  describe(paired_rate(on, off, g, n, d, scale)))
    for key in ("stalled soldiers", "gain", "dead", "stops", "fps", "alive"):
        before, after = [[(f.count["all"] if key == "stalled soldiers" else f.figures)[key]
                          for k, f in sorted(arm.items())] for arm in pair]
        print(key, f"{mean(before):.3f} -> {mean(after):.3f}",
              describe(interval([b-a for a, b in zip(before, after)])))
    print("hits / orders", [(walls.pooled(c, "all")["way hits"], walls.pooled(c, "all")["ordered"]) for c in pair])
    for factor in (1, 1.2):
        print("hits per 100 vs", factor, describe(paired_rate(on, off, "all", "way hits", "ordered", 100, factor)))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("arms", nargs="+", choices=["observe", "compare", *WALL_ARMS])
    parser.add_argument("--failures", type=Path, help="one row per failed start in the diagnosis")
    args = parser.parse_args()
    failures = []
    for arm in args.arms:
        if arm == "compare":
            panel(args.root)
        else:
            fights = cohort(args.root, arm)
            diagnostic([t for rows in fights.values() for t in rows])
            failures.extend(failure_rows(arm, fights))
    if args.failures and failures:
        with args.failures.open("w", newline="") as out:
            writer = csv.DictWriter(out, fieldnames=list(max(failures, key=len)))
            writer.writeheader()
            writer.writerows(failures)
