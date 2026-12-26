"""Which bounding rectangles exclude each end of an attempted hop?"""
import argparse
from collections import Counter, defaultdict
import csv
from dataclasses import dataclass, asdict
from hashlib import sha256
import json
from math import ceil
from pathlib import Path
from statistics import mean

import routes
import walls
from own import interval
from places import describe, paired_rate

from body import quartiles
from read import require
from run import ORIGINS, STRIDE_ARMS

GEOMETRY = {"obstacle", "blocked", "off the route", "not clear past the spot"}


def family(name, model, enterable):
    key = model.lower()
    if key.startswith(("t_", "b_")):
        return "tree or bush"
    label = (name + " " + model).lower()
    for kind, fragments in [
        ("ruin", ("ruin", "land_d_")), ("fence", ("fence", "gate", "razorwire", "wire_")),
        ("wall", ("wall", "barricade", "city_", "city2_", "stone_8m", "stone_pillar")),
        ("rock", ("rock", "boulder")), ("unfinished", ("unfinished",)),
        ("shed", ("shed", "barn", "garage", "hangar")),
    ]:
        if any(s in label for s in fragments):
            return kind
    return "house" if enterable else "other"


@dataclass
class Observation:
    end: str
    name: str
    model: str
    enterable: bool
    size: list
    depth: float
    local: list
    fits: list
    down: int
    roof: bool
    elevation: float
    cross: list
    near: list

    @property
    def kind(self):
        return family(self.name, self.model, self.enterable)

    @property
    def verdict(self):
        # A positive witness always vetoes. A negative result needs
        # nearby returns in two representations of the same object.
        if any(sum(a) for a in self.cross) or self.down or not all(self.fits):
            return "tight"
        if abs(self.elevation) > .35 or self.roof:
            return "roof/floor"
        if self.kind in ("wall", "fence") or max(self.near[:2]) == 99:
            return "uncertain"
        return "free"


def logs(root, arm):
    seen, builds, digest = set(), set(), sha256()
    for path in sorted((root / arm).glob("*.rpt")):
        raw = path.read_bytes()
        digest.update(raw)
        lines = raw.decode(errors="replace").splitlines()
        meta = json.loads(lines[0])
        key = meta["town"], meta["slot"]
        require(meta["ok"] and meta["arm"] == arm and meta["fps"] == 60 and key not in seen, "invalid fight")
        seen.add(key)
        builds.add(meta["mod"])
        records = defaultdict(list)
        for line in lines:
            if '[WALL] ["run"' in line:
                records["trip"].append(json.loads(line.split("[WALL] ")[1]))
            if "[ENDS] " in line:
                tag, *values = json.loads(line.split("[ENDS] ")[1])
                records[tag].append(values)
        yield key, path, records
    require(seen == {(t, s) for t in ORIGINS for s in (1, 3, 4, 6)} and len(builds) == 1, "missing or mixed fights")
    print(arm, "addon", *builds, "logs", digest.hexdigest())


def inspect(root, export):
    events, objects, detail = [], [], []
    for (town, slot), path, rows in logs(root, "inspect"):
        (n,), = rows["end"]
        require([r[0] for r in rows["refusal"]] == list(range(1, n+1)), "incomplete refusals")
        destinations = {r[1]: r[4] for r in rows["trip"]}
        occ = defaultdict(list)
        for seq, *obj in rows["object"]:
            require(1 <= seq <= n, "unlinked object")
            occ[seq].append(Observation(*obj))
        for seq, action, phase, why, width, count in rows["refusal"]:
            found = occ[seq]
            require(len(found) == count, "missing object")
            ends = sorted(set(o.end for o in found))
            events.append((why, phase, "+".join(ends) or "neither"))
            for o in found:
                objects.append((why, phase, o))
                detail.append(dict(town=town, slot=slot, seq=seq, action=action, phase=phase,
                                   destination=destinations[action], why=why, width=width, kind=o.kind, verdict=o.verdict, **asdict(o)))
    houses = [o for o in detail if o["kind"] == "house" and o["why"] in GEOMETRY]
    first = {}
    for o in houses:
        first.setdefault((o["town"], o["slot"], o["action"], o["end"]), o)
    print("first house", Counter((o["end"], o["verdict"]) for o in first.values()))
    print("house by destination", Counter((o["destination"], o["verdict"]) for o in houses))
    if export:
        with export.open("w", newline="") as out:
            writer = csv.DictWriter(out, fieldnames=list(detail[0]))
            writer.writeheader()
            writer.writerows(detail)
    print("events", len(events), Counter(why for why, _, _ in events))
    for label, reasons in (("all", None), ("geometric", GEOMETRY)):
        chosen = [(p, e) for w, p, e in events if not reasons or w in reasons]
        print(label, len(chosen), Counter(e for p, e in chosen), Counter(chosen))
        sample = [o for w, _, o in objects if not reasons or w in reasons]
        for kind in sorted({o.kind for o in sample}):
            group = [o for o in sample if o.kind == kind]
            print(kind, len(group), Counter(o.end for o in group), Counter(o.verdict for o in group),
                  "size", [quartiles([o.size[j] for o in group]) for j in range(3)],
                  "depth", quartiles([o.depth for o in group]), "fits", Counter(tuple(o.fits) for o in group),
                  "LOD sees", [sum(o.near[j] < 99 for o in group) for j in range(3)])
        print("free", Counter(o.end for o in sample if o.verdict == "free"))
        print("tight", Counter((o.kind, o.end) for o in sample if o.verdict == "tight"))
        print("free houses", Counter(o.name for o in sample if o.verdict == "free" and o.kind == "house"))
        print("houses", Counter((o.end, o.verdict) for o in sample if o.kind == "house"))
        print("short returns by kind", Counter((o.kind, tuple(bool(sum(a)) for a in o.cross)) for o in sample))
        print("names", Counter(o.name or o.model for o in sample).most_common(25))


def count_hops(f, trips, data):
    (n,), = data["end"]
    paired_stride = f.arm in STRIDE_ARMS
    expected = [True, True, True, f.arm == "surface"]
    if paired_stride:
        expected = [True, True, True, True, f.arm == "turn"]
    require(data["flags"] == [expected] * 2, "wrong comparison")
    require([s[0] for s in data["start"]] == list(range(1, n+1)), "missing start")
    finish = {i: (samples, distance, result) for i, samples, distance, result in data["finish"]}
    require(len(finish) == len(data["finish"]) == n and set(finish) == set(range(1, n+1)), "missing brake")
    total = f.count["drove"]
    used, admitted = set(), set()
    for i, action, old, route in data["start"]:
        samples, distance, result = finish[i]
        total["hops"] += 1
        total["samples"] += samples
        total["metres"] += distance
        total["unmatched"] += old == "unmatched"
        total["blocked"] += result == "blocked"
        total["hop arrived"] += result == "arrived"
        total["open"] += result == ""
        used.add(action)
        if old not in ("", "unmatched"):
            total["added"] += 1
            total["added arrived"] += result == "arrived"
            total["added blocked"] += result == "blocked"
            total["added planned"] += route
            f.checks["replay", old, route, result] += 1
            admitted.add(action)
    if paired_stride:
        brakes = {i: (why, turn) for i, why, turn, _ in data["brake"]}
        require(len(brakes) == len(data["brake"]) and brakes.keys() <= finish.keys(), "bad brake log")
        require(all(i in brakes or not result for i, (_, _, result) in finish.items()), "brake not seen")
        total["turn brakes"] = sum(turn for _, turn in brakes.values())
        total["braked blocked"] = sum(why == "blocked" for why, _ in brakes.values())
        require(f.arm == "turn" or not total["turn brakes"], "turn guard on in control")
    for fields, count in data["cost"]:
        us, frames, clear, *tag = fields
        require((f.arm == "surface" or paired_stride) and us >= 0 and count > 0, "bad cost")
        if frames:
            total["suspended"] += count
        elif tag:
            require(tag == ["stride"] or (paired_stride and tag == [f.arm]), "unknown check")
            f.cost[tag[0]].extend([us/1000]*count)
            total[tag[0] + " vetoes"] += count * (not clear)
        else:
            f.cost["check"].extend([us/1000]*count)
            if clear:
                f.cost["accepted"].extend([us/1000]*count)
    by_hop = defaultdict(set)
    for i, _, _, model, layer, *_ in data["hit"]:
        require(i in finish, "contact outside hop")
        by_hop[i, model].add(layer)
    for (_, model), layers in by_hop.items():
        f.checks["contact", model, tuple(sorted(layers))] += 1
    total["contacts"] = len({row[0] for row in data["hit"]})
    total["solid or plane"] = len({i for (i, model), v in by_hop.items() if v & {"GEOM", "plane"}})
    total["outside action"] = len(used - {t.action["open"]["id"] for t in trips})
    still = set()
    for t in trips:
        i = t.action["open"]["id"]
        groups = ["trips", t.side, "rooms" if t.kind == "room" else "outside"]
        if t.kind == "wall":
            groups.append("walls")
        for g in groups:
            c = f.count[g]
            c["driven trips"] += i in used
            if i in admitted:
                c["new trips"] += 1
                c["new starts"] += t.started
                c["new arrivals"] += t.started and t.reason == "arrived"
            if t.started and t.reason == "timed out" and t.finish[6]:
                c["limits"] += 1
                c["stationary"] += routes.direction(t) == "still"
                if g == "outside" and routes.direction(t) == "still":
                    still.add(t.action["open"]["soldier"])
    f.count["outside"]["stationary men"] = len(still)


def compare(root, stride=False):
    builds, pair = set(), []
    for arm in (STRIDE_ARMS if stride else ("box", "surface")):
        fights = {}
        for key, path, data in logs(root, arm):
            k, build, f = walls.read(path, arm)
            require(k == key, "wrong fight")
            builds.add(build)
            _, rows = routes.read(path, arm)
            routes.measure(f, rows)
            count_hops(f, rows, data)
            fights[key] = f
            for hit in data["hit"]:
                print("inspect contact", arm, key, hit)
        pair.append(fights)
        if stride:
            print("hit at handover", sum(f.checks["hit at handover"] for f in fights.values()))
        for group in ("trips", "blocked", "outside", "rooms", "walls", "wall blocked", "drove"):
            c = walls.pooled(fights, group)
            print(group, {k: round(v, 2) for k, v in c.items() if v})
        for label in ("check", "accepted", "stride", *STRIDE_ARMS):
            times = sorted(t for f in fights.values() for t in f.cost[label])
            if times:
                print(label, len(times), "ms mean / p95 / max", mean(times), times[ceil(.95*len(times))-1], max(times))
        for name in ("replay", "contact"):
            print(name, sum((Counter({k: v for k, v in f.checks.items() if k[0] == name})
                             for f in fights.values()), Counter()))
        for town in ORIGINS:
            sub = {k: f for k, f in fights.items() if k[0] == town}
            print(town, [(k, walls.pooled(sub, k)["arrived"], walls.pooled(sub, k)["starts"])
                         for k in ("trips", "blocked", "walls", "rooms")])
    require(len(builds) == 1, "different builds")
    routes.contrast(pair)
    off, on = pair
    if stride:
        print("outdoor arrivals", describe(paired_rate(on, off, "outside", "arrived", "starts")))
        print("running checks ms per fight", describe(interval([
            sum(on[k].cost["turn"]) - sum(off[k].cost["velocity"]) for k in on])))
        for key in ("hop arrived", "braked blocked"):
            print(key, "per 100 hops", describe(paired_rate(on, off, "drove", key, "hops")))
        for key in ("blocked", "braked blocked", "hop arrived"):
            print(key, "per fight", describe(interval([on[k].count["drove"][key] - off[k].count["drove"][key]
                                                       for k in on])))
        for arm in pair:
            print("by fight", [(key, f.count["trips"]["starts"], f.count["trips"]["arrived"],
                                f.count["walls"]["starts"], f.count["walls"]["arrived"]) for key, f in arm.items()])
    for group, n, d in [("trips", "driven trips", "ordered"), ("outside", "stationary", "limits")]:
        print(n, describe(paired_rate(on, off, group, n, d)))
    for group, n in [("drove", "hops"), ("outside", "stationary"), ("outside", "stationary men")]:
        print(n, "per fight", describe(interval([f.count[group][n] - off[k].count[group][n]
                                                 for k, f in on.items()])))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("--objects", type=Path)
    parser.add_argument("--compare", action="store_true")
    parser.add_argument("--stride", action="store_true")
    args = parser.parse_args()
    if args.compare or args.stride:
        compare(args.root, args.stride)
    else:
        inspect(args.root, args.objects)
