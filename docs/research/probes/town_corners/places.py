"""Delivery of selected cover places, actual movement, hits and search costs."""
import argparse
from collections import Counter, defaultdict
from dataclasses import dataclass, field
import hashlib
import json
from math import ceil, sqrt
from pathlib import Path
import re
from statistics import mean, stdev

import arms
import own
from read import action_records, require
from run import ORIGINS, PANEL, PLACE_ARMS

ACTIVE = {"seat", "hold", "out", "look", "fire", "back", "fix"}
REACTIONS = {"incoming fire", "hit", "reconsider"}


@dataclass
class Fight:
    arm: str
    figures: dict
    count: dict = field(default_factory=lambda: defaultdict(Counter))
    cost: dict = field(default_factory=lambda: defaultdict(list))
    checks: Counter = field(default_factory=Counter)


def series(stages, start, end):
    """Integrate active state changes in mission time, once per hold."""
    last, active, previous = start, 0, ""
    states = set()
    for at, state, kind in stages:
        require(last <= at <= end, "stage outside its hold")
        if previous in ACTIVE:
            active += at - last
        last, previous = at, state
        states.add(state)
        if state == "watch" and kind == "watch":
            states.add("lane")
    if previous in ACTIVE:
        active += end - last
    return active, states


def origins(how, moved, end_spot, intent):
    if how == "halt":
        return ["halt", "end"] if end_spot else ["halt"]
    if how in REACTIONS:
        if not moved:
            return ["under fire", "stay"]
        return ["under fire", "reactive", intent] if intent else ["under fire", "reactive"]
    return ["other"]


def categories(how, moved, tip, intent, corner):
    groups = origins(how, moved, tip, intent)
    if corner:
        groups.append("priced halt" if how == "halt" else "priced fire")
        if tip:
            groups.append("priced end")
    return groups


def sample(f, data, actions, roster):
    _, start, t0 = data["start"][0]
    _, stop, total = data["end"][0]
    require(len(data["start"]) == len(data["end"]) == 1 and abs(stop - t0 - 150) < 1, "bad window")
    settings = ["settings", True, True, f.arm in ("halt", "all"), f.arm in ("halt", "all"),
                f.arm in ("fire", "all"), 8, 5, .6, 2, False, True, True]
    require(data["settings"] == [settings] * 2, "unexpected settings")
    trips = {i: (uid, how, tip, corner, intent) for _, i, uid, how, tip, corner, intent in data["trip"]}
    ways = {i: (ordered, m) for _, i, ordered, m in data["way"]}
    links = {i: (uid, h) for _, i, uid, h in data["action"]}
    require(trips.keys() == ways.keys() and len(trips) == len(data["trip"]) == len(data["way"]), "incomplete trips")
    require(trips.keys() | links.keys() == actions.keys() and len(links) == len(data["action"]), "action links")
    hits, enroute = Counter(), Counter()
    holds = {h: (uid, at, ident, trigger) for _, h, uid, at, ident, trigger in data["hold"]}
    release = {h: at for _, h, at in data["release"]}
    require(len(data["hold"]) == total == len(data["release"]) == len(holds) == len(release)
            and set(holds) == set(release) == set(range(1, total + 1)), "incomplete holds")
    for _, uid, _, h, trip, alive in data["hit"]:
        f.checks["hits"] += 1
        f.checks["lethal"] += not alive
        if h:
            require(holds[h][0] == uid and not trip, "hit on the wrong hold")
            hits[h] += 1
        if trip:
            require(trips[trip][0] == uid and ways[trip][0], "hit on the wrong trip")
            enroute[trip] += 1
    phases = defaultdict(list)
    late_seats = set()
    for _, h, at, state, kind in data["stage"]:
        if not h:
            # The step can synchronously release the hold before tick_wait
            # finishes setting "seat". It cannot earn a seat or any time.
            cancelled = [i for i, (_, key) in links.items()
                         if state == "seat" and release[key] == at and phases[key]
                         and phases[key][-1][:2] == (at, "over") and actions[i]["open"]["trigger"] == "corner seat"
                         and actions[i]["close"]["reason"] == "hold over"
                         and actions[i]["close"]["result"] == "called off"
                         and abs(actions[i]["close"]["time"] - at) < .01]
            require(len(cancelled) == 1 and cancelled[0] not in late_seats, "missing hold for active routine")
            late_seats.add(cancelled[0])
            f.checks["late seat"] += 1
            continue
        require(h in holds, "unknown hold")
        phases[h].append((at, state, kind))
    by_hold = defaultdict(Counter)
    landed = {row[2] for row in holds.values() if row[2]}
    require(len(landed) == sum(bool(row[2]) for row in holds.values()), "two landings on one action")
    for i, action in actions.items():
        op, cl = action["open"], action["close"]
        uid = roster[op["soldier"]]
        methods = {leg["method"] for leg in action["legs"]}
        if i in links:
            who, h = links[i]
            require(who == uid == holds[h][0], "corner on wrong hold")
            if op["trigger"] == "corner turn":
                by_hold[h]["turns"] += 1
                by_hold[h]["fired"] += "first round" in methods
            else:
                require(op["trigger"] == "corner seat", "unexpected routine")
                by_hold[h]["seats"] += cl["result"] == "arrived"
            continue
        who, how, tip, corner, intent = trips[i]
        require(who == uid and (how == op["trigger"] or (how, op["trigger"]) == ("position", "halt")), "wrong movement")
        ordered, metres = ways[i]
        require(ordered == bool(methods - action_records.NOT_ADMITTING), "leg disagrees")
        require(not tip or how == "halt" and settings[4], "end outside Halt")
        if cl["reason"] == "holding":
            require(i in landed, "missing landing")
        if corner:
            require(corner in ("fight", "watch") and (how == "halt" and settings[3]
                    or how in REACTIONS and intent == "fight" and settings[5]), "bonus outside its arm")
        for group in categories(how, True, tip, intent, corner):
            c = f.count[group]
            c["requests"] += 1
            c["ordered"] += ordered
            c["started"] += ordered and isinstance(cl["body"]["near05"], (float, int))
            c["metres"] += metres
            c["way hits"] += enroute[i]
            c["arrived"] += cl["result"] == "arrived"
            c["priced"] += bool(corner)
            c["legacy hits"] += cl.get("hits", 0)
    for h, (uid, began, i, trigger) in holds.items():
        how, tip, intent = trigger, False, ""
        if i:
            who, how, tip, _, intent = trips[i]
            require(who == uid and abs(actions[i]["close"]["time"] - began) < .11, "wrong journey into hold")
        else:
            f.checks["no trip", trigger] += 1
        end = release[h]
        require(start <= began <= end <= stop, "bad hold clock")
        active, states = series(phases[h], began, end)
        b = by_hold[h]
        looks = sum(state == "look" for _, state, _ in phases[h])
        require(looks <= b["turns"] and b["fired"] <= b["turns"], "more outcomes than turns")
        for group in categories(how, bool(i), tip, intent, i and trips[i][3]):
            c = f.count[group]
            c["holds"] += 1
            c["seconds"] += end - began
            c["hits"] += hits[h]
            c["active"] += active
            c["offered"] += "watch" in states
            c["lane"] += "lane" in states
            c["seated"] += b["seats"] > 0
            c["turned"] += b["turns"] > 0
            c["looked"] += looks > 0
            c["looks"] += looks
            c.update(b)
    winners = defaultdict(list)
    for _, at, uid, mode, ms, looks, tip, corner in data["solve"]:
        if tip or corner:
            winners[uid, mode, tip, corner].append(at)
        require(mode in ("halt", "fight", "evade"), "unexpected solve")
        allowed = 2 if mode == "halt" and settings[3] else int(mode == "fight" and settings[5])
        require(len(looks) <= allowed, "look budget")
        require(not tip or mode == "halt" and settings[4], "end spot leaked")
        f.cost[mode].append(ms)
        if mode != "halt":
            f.cost["reactive"].append(ms)
        f.checks[mode, "end choices"] += tip
        f.checks[mode, "bonus"] += bool(corner)
        if tip:
            f.checks["end looks", len(looks)] += 1
            if corner:
                f.checks["end", corner] += 1
        for duration, result in looks:
            require(result in ("", "fight", "watch") and duration >= 0, "unknown recognition result")
            f.cost[mode + " look"].append(duration)
            f.cost["any look"].append(duration)
            f.checks[mode, result] += 1
    # An issued end or priced spot must belong to a solver pick for
    # this soldier. OPEN rounds the mission date to hundredths.
    for i, (uid, how, tip, corner, intent) in trips.items():
        if tip or corner:
            times = winners[uid, "halt" if how == "halt" else intent, tip, corner]
            matches = [t for t in times if abs(t - actions[i]["open"]["time"]) < .01]
            require(len(matches) == 1, "unmatched selected place")
            times.remove(matches[0])


def read(path, arm):
    lines = path.read_text(errors="replace").splitlines()
    meta = json.loads(lines[0])
    require(meta["ok"] and meta["arm"] == arm and meta["fps"] == 60, f"failed fight {path}")
    data, roster = defaultdict(list), {}
    for line in lines:
        if "[PLACE] " in line:
            row = json.loads(line.split("[PLACE] ", 1)[1])
            data[row[0]].append(row)
        if "[BTF_META]" in line or "[BTF_ROSTER]" in line:
            row = json.loads(line[line.index("] [") + 2:line.rindex("]") + 1].replace('""', '"'))
            if "[BTF_META]" in line:
                layout = row
            else:
                roster.update((m[6], m[0]) for m in row)
    bench, = [dict(re.findall(r'(\w+)=([^\s"]+)', line)) for line in lines if "[BCOMBAT_BENCH]" in line]
    scenario = "altis_village_24v24_" + PANEL[meta["slot"] - 1]
    require(len(roster) == 48 and layout[:6] == [scenario, "Altis", scenario[-1], "full", 150, list(ORIGINS[meta["town"]])]
            and bench["scenario"] == scenario, "fixture mismatch")
    stretch, = action_records.parse_lines(lines, path.name)["stretches"]
    require(stretch.level == 2 and stretch.label == scenario, "missing action trace")
    _, alive, dead = arms.bench(lines, data["start"][0][2])
    f = Fight(arm, dict(alive=alive, dead=dead, gain=float(bench["aFwdM"]), stops=100*float(bench["aSustStp"]),
                        fps=float(bench["fpsMean"]), rate=float(bench["simWall"])))
    sample(f, data, stretch.actions, roster)
    return (meta["town"], meta["slot"]), meta["mod"], f


def panel(root):
    digest = hashlib.sha256()
    expected = {(t, s) for t in arms.SITES for s in arms.SLOTS}
    groups, builds = {}, set()
    for arm in PLACE_ARMS:
        pairs = {}
        for path in sorted((root / arm).glob("*.rpt")):
            digest.update(path.read_bytes())
            key, mod, f = read(path, arm)
            require(key in expected and key not in pairs, f"unexpected slot {key}")
            pairs[key] = f
            builds.add(mod)
        require(pairs.keys() == expected, f"incomplete {arm}")
        groups[arm] = pairs
    require(len(builds) == 1, "mixed addon builds")
    print("addon", builds.pop(), "logs", digest.hexdigest())
    return groups


def paired_rate(a, b, group, numerator, denominator, scale=100, factor=1):
    """Paired jackknife for pooled rates. A fight may have no exposure."""
    require(len(a) == 12 and a.keys() == b.keys(), "unmatched rates")

    def rate(g, drop):
        n = sum(f.count[group][numerator] for k, f in g.items() if k != drop)
        d = sum(f.count[group][denominator] for k, f in g.items() if k != drop)
        require(d > 0, "no time at risk")
        return scale*n/d

    def difference(drop):
        return rate(a, drop) - factor*rate(b, drop)

    delta = difference(None)
    half = 2.201 * 11 / sqrt(12) * stdev(difference(k) for k in a)
    return delta, delta - half, delta + half


def describe(interval):
    return "%.3f [%.3f, %.3f]" % interval


def summary(fights):
    for group in ("halt", "end", "under fire", "reactive", "fight", "evade", "stay", "other", "priced halt", "priced end", "priced fire"):
        c = sum((f.count[group] for f in fights), Counter())
        print(group, *(f"{k} {c[k]:.3f}" for k in ("requests", "priced", "ordered", "started", "arrived", "holds",
               "offered", "lane", "seated", "turned", "looked", "seconds", "active", "turns", "looks", "fired",
               "hits", "metres", "way hits", "legacy hits")))
        if c["holds"]:
            print("   shares", *(f"{100*c[k]/c['holds']:.2f}" for k in ("offered","seated","turned","looked")),
                  "hits per 100s", 100*c["hits"]/c["seconds"] if c["seconds"] else "-")
        if c["ordered"]:
            print("   m/trip", c["metres"]/c["ordered"], "hits/100", 100*c["way hits"]/c["ordered"])
    for key in ("halt", "reactive", "fight", "evade", "halt look", "fight look", "any look"):
        costs = sorted(x for f in fights for x in f.cost[key])
        if costs:
            print("cost", key, len(costs), mean(costs), costs[ceil(.95*len(costs))-1], max(costs))
    print("checks", sum((f.checks for f in fights), Counter()))
    for key in ("alive", "dead", "gain", "stops", "fps", "rate"):
        vals = [f.figures[key] for f in fights]
        print(key, describe(own.interval(vals)), "range", min(vals), max(vals))


def changes(a, b):
    for k in ("alive", "dead", "gain", "stops"):
        delta = [f.figures[k] - b[key].figures[k] for key, f in a.items()]
        print(k, describe(own.interval(delta)), own.harm(k, delta) if k in own.LIMITS else "")
    for g in ("halt", "under fire", "reactive", "fight"):
        print(g)
        for key in ("active", "turns", "fired", "looks", "metres", "way hits"):
            print(key, describe(own.interval([f.count[g][key] - b[k].count[g][key] for k, f in a.items()])))
        for key in ("offered", "seated", "turned", "looked"):
            print(key, describe(paired_rate(a, b, g, key, "holds")))
        for factor in (1, 1.5):
            print("hold hits against", factor, describe(paired_rate(a, b, g, "hits", "seconds", factor=factor)))
        print("metres/trip", describe(paired_rate(a, b, g, "metres", "ordered", 1)))
        print("hits/100 trips", describe(paired_rate(a, b, g, "way hits", "ordered")))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    arms_by_slot = panel(parser.parse_args().root)
    for name, cohort in arms_by_slot.items():
        print("ARM", name)
        summary(list(cohort.values()))
        for k in ("gain", "dead", "stops"):
            print(k, "largest gap at one site and orientation",
                  max(abs(cohort[t, u].figures[k] - cohort[t, v].figures[k])
                      for t in arms.SITES for u, v in [(1, 4), (3, 6)]))
        if name != "base":
            print("CHANGE", name, "against base")
            changes(cohort, arms_by_slot["base"])
    for key in ("halt look", "fight look", "any look"):
        times = sorted(t for g in arms_by_slot.values() for f in g.values() for t in f.cost[key])
        if times:
            print("pooled", key, len(times), mean(times), times[ceil(.95 * len(times)) - 1], max(times))
