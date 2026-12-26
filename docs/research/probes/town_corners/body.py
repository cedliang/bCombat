"""Matched town fights with the two dev switches, and the places the soldier could have picked."""
import argparse
from collections import Counter
from dataclasses import dataclass
import hashlib
from math import dist
from pathlib import Path
from statistics import median, quantiles

import arms
import own
from read import require
from run import BODY_ARMS

STATES = ("seat", "hold", "out", "look", "fire", "back", "fix")
EXTRA = ("date", "own", "both")
CONTRASTS = (("all", "body"), ("body", "none"), ("all", "none"))
METRICS = ("move", "open", "screen", "hold", "corner",
           ("halt", "start"), ("halt", "arrived"), ("halt", "hold seconds"),
           "offers", "seats", "turns", "fired", "lanes", "looks", "met", "look fire",
           "alive", "dead", "gain", "stops",
           *(("new", k) for k in ("seconds", "offered seconds", "active", "lane", "turns", "fired", "looks", "met")))


@dataclass
class Search:
    arm: str
    mode: str
    result: str
    status: str
    places: int
    pick: int
    rows: list
    lag: int
    ms: float
    base: list
    source: str = ""
    hold: int = 0

    def hits(self, kind):
        offer = {i for i, row in enumerate(self.rows) if not row[2]}
        direct = {i for i in offer if self.rows[i][1]}
        raw = {i for i, row in enumerate(self.rows) if row[3] not in ("off", "none")}
        lane = {i for i in raw if self.rows[i][3] == ""}
        # Distinguish the bare recognisers from a sweep using the cheap
        # line filter, which may pass a viable direct edge over for a lane.
        return {"offer": offer, "directions": raw - offer, "fallback": lane - offer,
                "direct": direct, "raw": raw, "lane": lane, "either": direct | lane,
                "line": {i for i in lane if not self.rows[i][1] or self.rows[i][2] == "no line past the edge"}}[kind]

    def outcome(self, kind):
        hits = self.hits(kind)
        if not hits:
            return "none"
        return "chosen" if self.pick in hits else "other"

    def travel(self, kind):
        """Separation of places, then added travel from the same start (may be negative)."""
        if self.pick < 0 or self.outcome(kind) != "other":
            return None
        home = self.base[:2]
        chosen = self.rows[self.pick][0][:2]
        spots = [self.rows[i][0][:2] for i in self.hits(kind)]
        return min(dist(chosen, p) for p in spots), min(dist(home, p) for p in spots) - dist(home, chosen)


def searches(r, data, actions, roster):
    require(len(data["panel"]) == 1, "missing observer summary")
    _, frames, work, peak, pending = data["panel"][0]
    require(frames > 0 and pending == len(data["pending"]), "missing observer costs")
    r.figures.update(frames=frames, work=work, max_work=peak)
    r.n["pending"] = pending
    r.n["gap"] = len(data["gap"])
    remaining = dict(r.search_results)
    reactive = [(roster[a["open"]["soldier"]], a["open"]["time"], a["open"]["trigger"])
                for a in actions if a["open"]["trigger"] in ("incoming fire", "hit", "reconsider")
                and a["open"]["score"] != "na"]

    def reaction(uid, at):
        matches = [x for x in reactive if x[0] == uid and abs(x[1] - at) < .01]
        require(matches, "no scored reactive move at this time")
        reactive.remove(matches[0])
        return matches[0][2]

    def pair(uid, at):
        matched = [k for k in remaining if k[0] == uid and abs(k[1] - at) < .003]
        require(len(matched) == 1, f"missing or repeated charge for {uid} at {at} in {r.town} {r.slot}")
        return remaining.pop(matched[0])

    for _, uid, at in data["gap"]:
        pair(uid, at)
    for _, head in data["pending"]:
        if head[0] == "fire":
            result = reaction(head[1], head[2])
        else:
            result = pair(head[1], head[2])
        r.n["pending", result] += 1
    for _, head, rows, lag, ms, *positions in data["search"]:
        mode, uid, at, status, finalists, eligible, places, pick, age = head
        require(mode in ("fire", "halt", "replay") and 0 <= eligible <= finalists, "invalid search")
        require(0 <= places <= eligible + (status == "missing"), "more places than eligible")
        require((mode == "replay") == (status in ("offered", "rejected")), "wrong search mode")
        require((pick < 0) == (status == "rejected"), "pick inconsistent with search")
        result = reaction(uid, at) if mode == "fire" else pair(uid, at)
        if result == "after end":
            continue
        source, hold = "", 0
        if mode == "halt":
            require(result == "issued", "choice without Halt issue")
            charge, = [k for k in r.halt_sources if k[0] == uid and abs(k[1] - at) < .003]
            source, hold = r.halt_sources[charge], r.halt_landings.get(charge, 0)
        if mode == "replay":
            require(result != "issued", "issued Halt lost the live situation")
            r.n["reconstructed"] += 1
            r.figures["max_delay"] = max(age, r.figures.get("max_delay", 0))
            offer = result == "admission" or result.startswith("lost to ")
            if result == "unmatched" or offer != (status == "offered"):
                r.n["disagree"] += 1
                continue
        r.n[mode, status] += 1
        if mode == "fire":
            r.n["under fire", result] += 1
        if not rows:
            require(not places or mode == "fire", "placed Halt search without tests")
            r.n[mode, "no point" if places else "no eligible"] += 1
            continue
        require(len(rows) == min(6, places) and -1 <= pick < len(rows) and len(positions) == 2, "incomplete shortlist")
        require(len(positions[1]) == 3 and all(len(row) == 4 and len(row[0]) == 3 for row in rows), "missing point")
        require(r.arm != "none" or all(x[3] == "off" for x in rows), "lanes with Body off")
        rows = [(list(map(float, pos)), hope, why, lane) for pos, hope, why, lane in rows]
        r.scans.append(Search(r.arm, mode, result, status, places, pick, rows, lag, ms, list(map(float, positions[0])), source, hold))
    require(not reactive, f"unobserved moves {reactive}")
    require(not remaining, f"unobserved charges {remaining}")


def corners(r, f, data, actions, roster, destinations):
    # One hold can outlive many looks, and a look can become a firing turn.
    active_holds, turned = set(), set()
    held = {(s, u): row for (s, u), row in f.samples.items() if row[7]}
    require(len(data["kind"]) == len(held), "missing hold detail")
    r.n["barred stopped"] = f.counts["Barred / squad stopped"]
    source = {i: src for i, (_, _, src) in destinations.items() if src in EXTRA}
    for _, sec, uid, hid, kind, stopped in data["kind"]:
        row = held.pop((sec, uid))
        require(row[7] == hid, "hold id changed")
        if not (row[3] or row[4]):
            continue
        active = row[8] in STATES
        if active:
            active_holds.add(hid)
        r.n["active"] += active
        r.n["retained"] += stopped
        r.n["retained active"] += stopped and active
        if hid in source:
            for group in ("new", source[hid]):
                r.n[group, "seconds"] += 1
                r.n[group, "active"] += active
                r.n[group, "lane"] += active and kind == "watch"
                r.n[group, "retained"] += stopped
                r.n[group, "retained active"] += stopped and active
    r.figures["corner"] = 100 * r.n["active"] / r.n["seconds"]
    for key in ("request", "start", "arrived", "offered seconds"):
        r.n["new", key] = sum(r.n[src, key] for src in EXTRA)
    require(r.n["new", "seconds"] == r.gates["new holds"].total(), "extra holds disagree")
    links = {ident: (hid, uid, kind) for _, ident, hid, uid, kind in data["cornerAction"]}
    legs = {(ident, method): kind for _, ident, method, kind in data["edgeLeg"]}
    require(len(links) == len(data["cornerAction"]) and len(legs) == len(data["edgeLeg"]), "duplicate corner link")
    for a in actions:
        op = a["open"]
        if op["trigger"] not in ("corner seat", "corner turn"):
            continue
        ident = op["id"]
        hid, uid, start = links.pop(ident)
        require(uid == roster[op["soldier"]] == f.events[hid]["who"], "wrong corner action")
        methods = {leg["method"] for leg in a["legs"]}
        if op["trigger"] == "corner seat":
            if a["close"]["result"] == "arrived":
                r.n["lane seats"] += start == "watch"
                r.n["new", "seats"] += hid in source
            continue
        turned.add(hid)
        fired = "first round" in methods
        # The 'out' leg precedes the transition to look or fire. 'sees'
        # may mean the man fired before the watch recognised a target.
        looked = "out" in methods and legs.pop((ident, "out")) == "watch"
        saw = "sees" in methods and legs.pop((ident, "sees")) == "fight"
        require(not ("sees" in methods and not looked), "conversion without look")
        met = looked and ("sees" in methods or fired)
        r.n["looks"] += looked
        r.n["met"] += met
        r.n["saw"] += saw
        r.n["look fire"] += looked and fired
        if hid in source:
            for group in ("new", source[hid]):
                r.n[group, "turns"] += 1
                r.n[group, "fired"] += fired
                r.n[group, "looks"] += looked
                r.n[group, "met"] += met
    require(not links and not legs, "unmatched corner action")
    return active_holds, turned


def audit(r, f, data, actions, roster, destinations):
    require(data["bodySettings"], "missing switches")
    active, turned = corners(r, f, data, actions, roster, destinations)
    searches(r, data, actions, roster)
    r.n["in place"] = f.extra["here"]
    r.n["reopened"], r.n["unplaced"] = f.done[5], f.done[4]
    if r.arm != "none":
        for s in r.scans:
            if s.mode != "halt":
                continue
            key = s.outcome("either")
            r.n["delivery", key, "request"] += 1
            r.n["delivery", key, "hold"] += bool(s.hold)
            r.n["delivery", key, "active"] += s.hold in active
            r.n["delivery", key, "turn"] += s.hold in turned


def quartiles(values):
    if not values:
        return "—"
    if len(values) == 1:
        return f"{values[0]:.2f}"
    return "%.2f / %.2f / %.2f" % tuple(quantiles(values, n=4, method="inclusive"))


def report_scans(label, records):
    n = len(records)
    if not n:
        return
    print(label, n, "eligible searches,", sum(s.places for s in records), "places,",
          sum(s.places == 1 for s in records), "singletons,",
          sum(len(s.rows) for s in records), "tested,", sum(s.places > 6 for s in records), "capped")
    print("refusals", Counter(row[2] or ("offered" if row[1] else "hope") for s in records for row in s.rows).most_common())
    for kind in ("offer", "directions", "fallback", "direct", "raw", "lane", "line", "either"):
        scans = [s for s in records if kind in ("direct", "offer") or s.arm != "none"]
        if not scans:
            continue
        outcomes = Counter(s.outcome(kind) for s in scans)
        require(sum(outcomes[k] for k in ("chosen", "other", "none")) == len(scans), "search partition")
        places = sum(len(s.hits(kind)) for s in scans)
        print(kind, len(scans), "tested", sum(len(s.rows) for s in scans), "hits", places,
              *(f"{k} {outcomes[k]} ({100 * outcomes[k] / len(scans):.2f}%)" for k in ("chosen", "other", "none")))
        trips = [v for s in scans if (v := s.travel(kind)) is not None]
        if trips:
            print("   separation", quartiles([v[0] for v in trips]), "extra travel", quartiles([v[1] for v in trips]))


def report(group):
    n = arms.combined(group)
    print("contact", n["seconds"], "pooled", *(f"{k} {n[k]} ({100*n[k]/n['seconds']:.3f}%)"
                                             for k in ("move", "open", "screen", "hold", "active")))
    print("Halt", *(f"{k} {n['halt', k]}" for k in ("charged", "request", "start", "arrived", "landed", "hold seconds")))
    print("actions", *(f"{k} {n[k]}" for k in ("offers", "lanes", "seats", "lane seats", "turns", "fired",
                                                "looks", "met", "saw", "look fire", "retained", "retained active", "barred stopped", "in place")))
    for source in (*EXTRA, "new"):
        if n[source, "request"] or n[source, "seconds"]:
            print(source, *(f"{k} {n[source, k]}" for k in ("request", "start", "arrived", "seconds", "offered seconds",
                                                           "active", "lane", "retained", "retained active", "turns", "fired", "looks", "met")))
    print("new holds", sum((r.gates["new holds"] for r in group), Counter()).most_common())
    print("charges", Counter(v for r in group for v in r.search_results.values()))
    print("under fire", {k: n["under fire", k] for k in ("hit", "incoming fire", "reconsider")})
    print("shortlists", [(k, v) for k, v in n.items() if isinstance(k, tuple) and k[1] in
                         ("missing", "other", "agreed", "offered", "rejected", "no point", "no eligible")])
    print("reconstructions", n["reconstructed"], "disagree", n["disagree"], "gaps", n["gap"],
          "pending", n["pending"], [(k[1], v) for k, v in n.items() if isinstance(k, tuple) and k[0] == "pending"])
    records = [s for r in group for s in r.scans]
    issued = [s for s in records if s.mode == "halt"]
    print("failed line audit", n["reopened"], "reopened", n["unplaced"], "unplaced")
    for key in ("chosen", "other", "none"):
        print("delivery", key, *(f"{k} {n['delivery', key, k]}" for k in ("request", "hold", "active", "turn")))
    report_scans("issued", issued)
    report_scans("new", [s for s in issued if s.source in EXTRA])
    report_scans("fire", [s for s in records if s.result in ("hit", "incoming fire")])
    report_scans("offered", [s for s in records if s.mode != "fire" and s.pick >= 0])
    report_scans("no pick", [s for s in records if s.mode == "replay" and s.pick < 0])
    report_scans("with replay", [s for s in records if s.mode != "fire"])
    print("replay by decision", Counter(s.result for s in records if s.mode == "replay"))
    print("scan lags", Counter(s.lag for s in records).most_common())
    print("max lag", max(s.lag for s in records), "max delay", max(r.value("max_delay") for r in group))
    print("cost ms, per frame and peak", sum(r.value("work") for r in group) / sum(r.value("frames") for r in group),
          max(r.value("max_work") for r in group), "per scan median and peak",
          median(s.ms for s in records), max(s.ms for s in records))
    print("census per frame", sum(r.value("cost") for r in group) / sum(r.value("frames") for r in group),
          "scans over frame budget", sum(s.ms > 1000 / 60 for s in records), "of", len(records))
    print("new active in", sum(r.n["new", "active"] > 0 for r in group), "fights,",
          "new turns in", sum(r.n["new", "turns"] > 0 for r in group), "fights")
    for k in ("fps", "rate", "peak"):
        print(k, min(r.value(k) for r in group), max(r.value(k) for r in group))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    root = parser.parse_args().root
    groups = own.panel(root, BODY_ARMS, audit)
    digest = hashlib.sha256()
    for arm in BODY_ARMS:
        for path in sorted((root / arm).glob("*.rpt")):
            digest.update(path.read_bytes())
    print("Logs", digest.hexdigest())
    print("PBO", next(iter(groups["none"].values())).build[0])
    for arm, pairs in groups.items():
        print(arm)
        report(list(pairs.values()))
        for town in arms.SITES:
            subtotal = arms.combined([r for r in pairs.values() if r.town == town])
            print(town, "Halt s", subtotal["halt", "hold seconds"],
                  *(f"new {k} {subtotal['new', k]}" for k in ("seconds", "active", "turns", "fired", "looks")))
        for k in ("dead", "gain", "stops", ("halt", "hold seconds"), "turns"):
            print(k, "same town and direction, max gap",
                  max(abs(pairs[t, a].value(k) - pairs[t, b].value(k)) for t in arms.SITES for a, b in [(1, 4), (3, 6)]))
    print("per fight", *BODY_ARMS, *[f"{a}-{b}" for a, b in CONTRASTS], sep=" | ")
    for k in METRICS:
        cells = [own.render([r.value(k) for r in pairs.values()]) for pairs in groups.values()]
        for a, b in CONTRASTS:
            delta = own.changes(groups[a], groups[b], k)
            cells.append(own.render(delta) + (" " + own.harm(k, delta) if k in own.LIMITS else ""))
        print(k, *cells, sep=" | ")
    print("all fights")
    report([r for pairs in groups.values() for r in pairs.values()])


if __name__ == "__main__":
    main()
