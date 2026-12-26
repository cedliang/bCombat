"""Compare ordinary cover and exterior walls within each town and slot."""
import argparse
from collections import Counter, defaultdict
from hashlib import sha256
import json
from math import ceil
from pathlib import Path
import re
from statistics import mean, median

import arms
import own
from places import Fight, paired_rate, describe
from read import action_records, require
from run import STRIDE_ARMS, ORIGINS, PANEL, WALL_ARMS

MODES = ("all", "fire", "halt", "other")
METHODS = ("driven", "native", "driven to native", "native to driven")
FIRE = ("incoming fire", "hit", "reconsider")


def method(legs):
    """Separate a change of controller from a reissued order."""
    kinds = []
    for leg in legs:
        m = leg["method"]
        if m in ("taken over", "none"):
            continue
        require(m in ("direct hop", "moveTo", "doMove"), f"unknown movement {m}")
        kind = "driven" if m == "direct hop" else "native"
        if kind not in kinds:
            kinds.append(kind)
    return " to ".join(kinds) or "no order"


def sample(f, data, actions, roster):
    route_pair = f.arm in ("before", "after", "box", "surface", *STRIDE_ARMS)
    dev = route_pair or f.arm.startswith("dev-")
    enabled = route_pair or f.arm.endswith("-on")
    require(data["settings"] == [["settings", dev, dev, enabled, True]] * 2, "wrong switches")
    (_, start, t0), = data["begin"]
    (_, stop, count), = data["end"]
    (_, ticks, clock), = data["clock"]
    require(ticks == 900 and abs(stop - t0 - 150) < 1 and sum(clock) > 0, "incomplete clock")
    total = f.count["all"]
    total.update(dict(zip(("moving", "open", "close", "holding"), clock, strict=True)))
    total["seconds"] = sum(clock)
    for _, trigger, ms, winner in data["solve"]:
        require(trigger in ("fire", "halt") and ms >= 0 and winner in ("none", "veto", "room", "other", "wall"),
                "unexpected search")
        require(enabled or winner != "wall", "wall offered while disabled")
        f.cost[trigger].append(ms)
        c = f.count[trigger]
        c["requests"] += 1
        c["search"] += winner != "veto"
        c["empty"] += winner == "none"
        c["top wall"] += winner == "wall"
        if winner != "veto":
            f.cost[trigger, "search"].append(ms)

    runs = {i: (uid, how, kind, blocked) for _, i, uid, how, kind, blocked in data["run"]}
    ends = {i: (ordered, slow) for _, i, ordered, slow in data["end run"]}
    roof = {i: under for _, i, under in data["arrival"]}
    routes = {i: details for _, i, *details in data["route"]}
    require(set(routes) == {i for i, run in runs.items() if dev and run[2] == "wall"}, "missing dev wall route")
    moves = {i: a for i, a in actions.items() if a["open"]["trigger"] not in ("corner turn", "corner seat")}
    require(len(runs) == len(data["run"]) == len(data["end run"]) and runs.keys() == ends.keys() == moves.keys(),
            "missing movement")
    holds = {h: (uid, at, trip) for _, h, uid, at, trip in data["hold"]}
    released = {h: at for _, h, at in data["release"]}
    require(len(data["hold"]) == len(data["release"]) == count and
            holds.keys() == released.keys() == set(range(1, count+1)), "missing hold")
    hits, way = Counter(), Counter()
    for _, uid, at, h, i in data["hit"]:
        if h and i:
            # The live hold can already exist while its arrival is
            # still closing the action. Count that hit once, in hold.
            require(f.arm in STRIDE_ARMS and holds[h][2] == i and runs[i][0] == uid
                    and ends[i][0] and moves[i]["close"]["time"] + .01 >= at,
                    "hit on two activities")
            f.checks["hit at handover"] += 1
            i = ""
        if h:
            require(holds[h][0] == uid and holds[h][1] <= at <= released[h], "hit on wrong hold")
            hits[h] += 1
        if i:
            require(runs[i][0] == uid and ends[i][0], "hit outside travel")
            way[i] += 1
    landed = set()
    for h, (uid, at, trip) in holds.items():
        require(start <= at <= released[h] <= stop, "hold outside window")
        groups = ["all", "in place"]
        if trip:
            require(runs[trip][0] == uid and trip not in landed and
                    abs(moves[trip]["close"]["time"] - at) < .11, "wrong arrival")
            landed.add(trip)
            groups = ["all", runs[trip][2]]
        for group in groups:
            c = f.count[group]
            c["holds"] += 1
            c["hold seconds"] += released[h] - at
            c["hold hits"] += hits[h]

    stalls = set()
    by_cause = set()
    for i, action in moves.items():
        op, cl = action["open"], action["close"]
        uid, how, kind, blocked = runs[i]
        require(roster[op["soldier"]] == uid and (how == op["trigger"] or
                (how, op["trigger"]) == ("position", "halt")), "wrong action")
        require(kind in ("wall", "room", "other") and (enabled or kind != "wall"), f"wrong place {i} {how} {kind}")
        ordered, longest = ends[i]
        via = method(action["legs"])
        require(ordered == (via != "no order"), "order mismatch")
        started = ordered and isinstance(cl["body"]["near05"], (float, int))
        arrived = cl["result"] == "arrived"
        require((cl["reason"] == "holding") == (i in landed), "hold mismatch")
        require((i in roof) == (kind == "wall" and arrived), "missing roof observation")
        failed = started and not arrived
        reason = cl["reason"] or cl["result"]
        stalled = failed and longest > 10
        if stalled:
            stalls.add(uid)
            by_cause.add((uid, reason))
            f.checks["stalled", kind, reason] += 1
        trigger = "fire" if how in FIRE else "halt" if how == "halt" else "other"
        for group in ("all", trigger, ("place", kind), (trigger, kind), ("all", via), (kind, via),
                      (kind, "obstructed" if blocked else "straight")):
            c = f.count[group]
            c["choices"] += 1
            c["walls"] += kind == "wall"
            c["metres"] += op["state"]["distance"]
            c["ordered"] += ordered
            c["starts"] += started
            c["arrived"] += started and arrived
            c["adjusted"] += started and arrived and not roof.get(i, False)
            c["arrivals"] += arrived
            c["holds begun"] += i in landed
            c["way hits"] += way[i]
            c["stalls"] += stalled
            c["roof"] += roof.get(i, False)
            if failed:
                c["failure", reason] += 1
                if isinstance(cl["left"], (float, int)) and cl["left"] < 2.2:
                    c["near failure", reason] += 1
            if started and arrived:
                f.cost[group, "arrival"].append(cl["time"] - op["time"])
        if kind == "wall":
            if dev:
                covered, passed, same, height, barrier, distance, building = routes[i]
                if ordered:
                    for label, flag in (("roof at goal", covered), ("passed under", passed),
                                        ("same house at close", same), ("raised at close", height > .35),
                                        ("blocked at close", barrier)):
                        if flag:
                            f.checks["route", label, "arrived" if arrived else "failed"] += 1
                    if passed:
                        f.checks["passed", via, "arrival" if arrived else "failure"] += 1
                    if arrived and roof[i]:
                        f.checks["roof arrival", via, same, height > .35, barrier] += 1
                        f.checks["roof by class", building] += 1
                    if arrived and same:
                        f.cost["stopped under"].append(distance)
            if arrived:
                f.checks["wall protected", action.get("eff", {}).get("protectedLanding", "na")] += 1
            if failed and isinstance(cl["left"], (float, int)):
                f.cost["wall left", reason].append(cl["left"])
            f.checks["wall result", via, cl["result"], reason] += 1
    total["stalled soldiers"] = len(stalls)
    for _, reason in by_cause:
        f.checks["stalled soldiers", reason] += 1


def actions(lines, path, arm):
    if arm in ("box", "surface", *STRIDE_ARMS):
        # The paired mission closes before deleting the soldiers.
        # A hold review can still print in that frame after END.
        stop = None
        bounded = []
        held, duplicate = {}, {}
        for line in lines:
            if '[WALL] ["hold",' in line:
                held[json.loads(line.split("[WALL] ")[1])[-1]] = None
            if "[BC_ACT] " in line:
                row = json.loads(line.split("[BC_ACT] ", 1)[1])
                # action_flush walks a snapshot. A real arrival during
                # the loop can be closed again as open at end. Require
                # the independent hold, identical body and exact surplus.
                if row[0] == "CLOSE" and row[1] in held:
                    first = held[row[1]]
                    if row[3:5] == ["arrived", "holding"]:
                        held[row[1]] = row
                    elif (first and row[3:5] == ["open at end", ""] and row[5:] == first[5:]
                          and 0 <= row[2] - first[2] <= action_records.FLUSH_SPAN and row[1] not in duplicate):
                        duplicate[row[1]] = row[2]
                        continue
                if row[0] == "END":
                    stop = row[2]
                    if duplicate:
                        require(row[4] == row[3] + len(duplicate) and
                                all(0 <= stop - t <= action_records.FLUSH_SPAN for t in duplicate.values()),
                                "unexplained close count")
                        row[4] -= len(duplicate)
                        line = line.split("[BC_ACT] ")[0] + "[BC_ACT] " + json.dumps(row)
                elif stop is not None and row[0] in ("HTRY", "HOLD") and 0 <= row[2] - stop <= action_records.FLUSH_SPAN:
                    continue
            bounded.append(line)
        lines = bounded
    stretch, = action_records.parse_lines(lines, path.name)["stretches"]
    return stretch


def read(path, arm):
    lines = path.read_text(errors="replace").splitlines()
    meta = json.loads(lines[0])
    require(meta["ok"] and meta["fps"] == 60 and meta["arm"] == arm, f"failed fight {path}")
    records, roster = defaultdict(list), {}
    for line in lines:
        if "[WALL] " in line:
            row = json.loads(line.split("[WALL] ", 1)[1])
            records[row[0]].append(row)
        elif "[BTF_META]" in line or "[BTF_ROSTER]" in line:
            row = json.loads(line[line.index("] [")+2:line.rindex("]")+1].replace('""', '"'))
            if "[BTF_META]" in line:
                layout = row
            else:
                roster.update((u[6], u[0]) for u in row)
    scenario = "altis_village_24v24_" + PANEL[meta["slot"] - 1]
    bench, = [dict(re.findall(r'(\w+)=([^\s"]+)', s)) for s in lines if "[BCOMBAT_BENCH]" in s]
    require(bench["scenario"] == scenario and len(roster) == 48 and layout[:6] ==
            [scenario, "Altis", scenario[-1], "full", 150, list(ORIGINS[meta["town"]])], "wrong scene")
    stretch = actions(lines, path, arm)
    require(stretch.level == 2 and stretch.label == scenario, "action window missing")
    _, alive, dead = arms.bench(lines, records["begin"][0][2])
    f = Fight(arm, dict(alive=alive, dead=dead, gain=float(bench["aFwdM"]), stops=100*float(bench["aSustStp"]),
                        fps=float(bench["fpsMean"]), rate=float(bench["simWall"])))
    sample(f, records, stretch.actions, roster)
    return (meta["town"], meta["slot"]), meta["mod"], f


def pooled(cohort, group):
    total = Counter()
    for f in cohort.values():
        total.update(f.count[group])
    return total


def report(cohort):
    for key in ("alive", "dead", "gain", "stops", "fps", "rate"):
        values = [f.figures[key] for f in cohort.values()]
        print(key, describe(own.interval(values)), "range", min(values), max(values))
    for g in (*MODES, "wall", "room", ("place", "wall"), ("place", "room"), ("fire", "wall"), ("halt", "wall"),
              ("wall", "straight"), ("wall", "obstructed"),
              *((k, m) for k in ("all", "wall") for m in (*METHODS, "no order"))):
        c = pooled(cohort, g)
        if not c:
            continue
        arrival = [v for f in cohort.values() for v in f.cost[g, "arrival"]]
        print(g, {k: round(v, 2) for k, v in c.items() if isinstance(k, str)},
              "median s to arrival", round(median(arrival), 2) if arrival else "—")
        if g == "all" or isinstance(g, tuple) and g[0] in ("wall", "place") and g[1] != "room":
            print("failures", {k: v for k, v in c.items() if isinstance(k, tuple)})
    for name in ("fire", "halt"):
        times = sorted(t for f in cohort.values() for t in f.cost[name])
        print(name, "calls", len(times), "mean / p95", round(mean(times), 3), times[ceil(.95*len(times))-1])
        searches = sorted(t for f in cohort.values() for t in f.cost[name, "search"])
        print(name, "without veto", len(searches), round(mean(searches), 3), searches[ceil(.95*len(searches))-1])
    print("checks", sum((f.checks for f in cohort.values()), Counter()).most_common())
    left = [v for f in cohort.values() for v in f.cost["wall left", "timed out"]]
    stopped = [v for f in cohort.values() for v in f.cost["stopped under"]]
    if stopped:
        print("stopped under same roof, metres left", sorted(stopped))
    if left:
        print("started wall timeouts", len(left), "median left", median(left), "within 2.2 m", sum(x < 2.2 for x in left))
    for town in ORIGINS:
        sub = {k: f for k, f in cohort.items() if k[0] == town}
        wall = pooled(sub, ("place", "wall"))
        trips = pooled(sub, "all")
        halt = pooled(sub, "halt")
        print(town, "wall choices / started / arrived", wall["choices"], wall["starts"], wall["arrived"],
              "all arrived %.2f%%" % (100*trips["arrived"]/trips["starts"]),
              "halt empty / searched / top wall", halt["empty"], halt["search"], halt["top wall"])


def compare(on, off):
    for key in ("stalls", "stalled soldiers"):
        delta = [f.count["all"][key] - off[k].count["all"][key] for k, f in on.items()]
        print(key, "per fight", describe(own.interval(delta)))
    for key in ("alive", "dead", "gain", "stops", "fps"):
        delta = [f.figures[key] - off[k].figures[key] for k, f in on.items()]
        print(key, describe(own.interval(delta)), own.harm(key, delta) if key in own.LIMITS else "")
    for name in ("fire", "halt"):
        delta = [mean(f.cost[name]) - mean(off[k].cost[name]) for k, f in on.items()]
        print(name, "mean search ms", describe(own.interval(delta)))
        delta = [mean(f.cost[name, "search"]) - mean(off[k].cost[name, "search"]) for k, f in on.items()]
        print(name, "mean without veto", describe(own.interval(delta)))
    rates = [("all", k, "seconds", 100) for k in ("open", "moving", "close", "holding")]
    for g in ("fire", "halt"):
        rates.extend([(g, "walls", "choices", 100), (g, "metres", "choices", 1), (g, "empty", "search", 100)])
    for g in ("all", "fire", "halt"):
        rates.extend([(g, "arrived", "starts", 100), (g, "way hits", "ordered", 100)])
    rates.extend([("all", "hold hits", "hold seconds", 100), ("all", "adjusted", "starts", 100)])
    for g, num, den, scale in rates:
        base, change = (pooled(side, g) for side in (off, on))
        print(g, num, "off %.3f on %.3f" % (scale*base[num]/base[den], scale*change[num]/change[den]),
              "change", describe(paired_rate(on, off, g, num, den, scale)))
    for num, den, factor in (("way hits", "ordered", 1.25), ("hold hits", "hold seconds", 1.5)):
        print("harm", num, "on minus", factor, "off", describe(paired_rate(on, off, "all", num, den, 100, factor)))


def panel(root, prefix):
    digest, builds, groups = sha256(), set(), []
    for arm in WALL_ARMS:
        if not arm.startswith(prefix):
            continue
        cohort = {}
        for path in sorted((root / arm).glob("*.rpt")):
            digest.update(path.read_bytes())
            key, mod, fight = read(path, arm)
            require(key not in cohort, "duplicate slot")
            builds.add(mod)
            cohort[key] = fight
        require(set(cohort) == {(t, i) for t in ORIGINS for i in (1, 3, 4, 6)}, f"missing {arm} slot")
        print(arm)
        report(cohort)
        groups.append(cohort)
    require(len(builds) == 1, "mixed addons")
    print(prefix, "addon", *builds, "logs", digest.hexdigest())
    compare(groups[1], groups[0])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    parser.add_argument("--dev", action="store_true")
    args = parser.parse_args()
    panel(args.root, "dev" if args.dev else "regular")
