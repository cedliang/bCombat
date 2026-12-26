"""Compare matching town fights and separate eligibility snapshots from actual searches."""
import argparse
from bisect import bisect_right
from collections import Counter, defaultdict
from dataclasses import dataclass, field
import json
from pathlib import Path
import re
from statistics import mean, median

import activity
import read
from read import require

KINDS = ("halt", "contact", "position")
SLOTS = (1, 3, 4, 6)
SITES = ("Sofia", "Neochori", "Kavala")
SHARES = ("move", "open", "screen", "hold", "offered", "seated", "turn", "firing")


@dataclass
class Result:
    arm: str
    town: str = ""
    slot: int = 0
    build: tuple = ()
    n: Counter = field(default_factory=Counter)
    figures: dict = field(default_factory=dict)
    halt_sources: dict = field(default_factory=dict)
    halt_landings: dict = field(default_factory=dict)
    search_results: dict = field(default_factory=dict)
    scans: list = field(default_factory=list)
    personal_holds: list = field(default_factory=list)
    gates: dict = field(default_factory=lambda: defaultdict(Counter))
    attempts: dict = field(default_factory=lambda: defaultdict(Counter))
    losses: dict = field(default_factory=lambda: defaultdict(Counter))

    def value(self, key):
        if key in SHARES:
            return 100 * self.n[key] / self.n["seconds"]
        return self.figures.get(key, self.n[key])


def bench(lines, t0):
    units, requests = {}, defaultdict(list)
    for line in lines:
        unit = "[BTF_UNIT_SUM]" in line
        if not unit and not ("[BTF_EVT]" in line and "requested" in line and "halt" in line):
            continue
        row = json.loads(line[line.index("] [") + 2:line.rindex("]") + 1].replace('""', '"'))
        if unit:
            require(row[0] not in units, "duplicate soldier")
            units[row[0]] = (row[2], row[3])
        elif row[1] == "own" and row[3][:3] == ["cover", "requested", "halt"]:
            requests[row[2]].append((row[0] + t0, row[3][3]))
    require(set(units) == set(range(48)) and sum(x[0] for x in units.values()) == 24, "incomplete unit summary")
    return requests, sum(a * b for a, b in units.values()), 48 - sum(b for _, b in units.values())


def mechanism(opened, uid, requests, issued=None):
    # Free positioning borrows Halt's trip and release. The benchmark owner event
    # includes the destination intent even when the action trigger does not.
    kind = opened["trigger"]
    if kind == "position":
        return "held"
    if kind == "halt":
        hits = [why for when, why in requests[uid] if abs(when - opened["time"]) < .03]
        traces = [k for t, k in (issued or {}).get(uid, []) if abs(t - opened["time"]) < .01]
        if not hits and len(traces) == 1 and traces[0] in ("position", "halt"):
            return traces[0]
        require(len(hits) == 1, f"unmatched Halt at {opened['time']} for {uid}")
        kind = "position" if "position" in hits[0].split() else "halt"
        require(not traces or traces == [kind], "conflicting positioning evidence")
    return kind


def previous(times, uid, at):
    # Use the last tick strictly before a search. Clocks are rounded in the RPT.
    return bisect_right(times[uid // 8], at - .001) - 1, uid


def journeys(r, f, actions, roster, requests, times, keys, issued):
    destinations = {}
    for a in actions:
        o, c = a["open"], a["close"]
        if o["trigger"] not in KINDS:
            continue
        uid = roster[o["soldier"]]
        kind = mechanism(o, uid, requests, issued)
        if o["trigger"] == "halt" and not any(abs(t - o["time"]) < .03 for t, _ in requests[uid]):
            r.n["trace only"] += 1
        r.n[kind, "request"] += 1
        # Prefer the comparison timestamp. An action OPEN rounds to hundredths,
        # which can shift a same-frame request over the sample boundary.
        dates = [t for t, k in issued.get(uid, []) if k == kind and abs(t - o["time"]) < .01]
        require(len(dates) <= 1, "ambiguous issue")
        from_open = previous(times, uid, dates[0] if dates else o["time"]) in keys
        r.n[kind, "open request"] += from_open
        admitted = any(x["method"] not in read.action_records.NOT_ADMITTING for x in a["legs"])
        r.n[kind, "admitted"] += admitted
        started = admitted and isinstance(c["body"]["near05"], (float, int))
        r.n[kind, "start"] += started
        r.n[kind, "arrived"] += c["result"] == "arrived"
        source = None
        if kind == "halt" and r.halt_sources:
            hits = [key for key in r.halt_sources if key[0] == uid and abs(key[1] - o["time"]) < .01]
            require(len(hits) == 1, "ambiguous Halt source")
            charge, = hits
            source = r.halt_sources[charge]
            r.n[source, "request"] += 1
            r.n[source, "start"] += started
            r.n[source, "arrived"] += c["result"] == "arrived"
        if kind == "halt" and o["state"]["distance"] > 10:
            r.n["long"] += 1
            r.n["long arrivals"] += c["result"] == "arrived"
            r.n["long timeout"] += c["reason"] == "timed out"
        if c["reason"] == "holding" or o.get("id") in f.observed_only:
            matched = [i for i, e in f.events.items() if e["kind"] == "hold" and uid == e["who"]
                       and abs(c["time"] - e["at"]) < .10]
            require(len(matched) == 1 and matched[0] not in destinations, "ambiguous landing")
            destinations[matched[0]] = (kind, from_open, source)
            if source:
                r.halt_landings[charge] = matched[0]
            if source in ("own", "both"):
                r.personal_holds.append((uid, c["time"] - f.done[-1], o["time"] - f.done[-1]))
            r.n[kind, "landed"] += 1
            r.n[kind, "open landed"] += from_open
        else:
            r.losses[kind][c["reason"]] += 1
    for row in f.samples.values():
        if row[7] in destinations and (row[3] or row[4]):
            kind, from_open, source = destinations[row[7]]
            turn = row[8] in ("out", "look", "fire", "back", "fix")
            offered = turn or row[8] in ("watch", "wait", "seat", "away", "hold")
            if source:
                r.n[source, "hold seconds"] += 1
                r.n[source, "offered seconds"] += offered
                r.n[source, "turn seconds"] += turn
                if source != "ordinary":
                    reason = "offered" if offered else read.classify(row, {})
                    r.gates["new holds"][reason] += 1
            for prefix in (("", "open ") if from_open else ("",)):
                r.n[kind, prefix + "hold seconds"] += 1
                r.n[kind, prefix + "turn seconds"] += turn
                r.n[kind, prefix + "offered seconds"] += offered
    return destinations


def snapshots(r, keys, rows):
    seen = set()
    for _, sec, uid, h, c, p, halted, attack in rows:
        key = sec, uid
        require(key in keys and key not in seen, "duplicate or extra gate")
        seen.add(key)
        require((c == "off") == (r.arm == "C"), "wrong Contact gate")
        for kind, reason in zip(KINDS, (h, c, p)):
            require(bool(reason), "empty gate")
            r.gates[kind][reason] += 1
        r.n["not halted"] += not halted
        r.n["attack"] += attack
        r.n["both"] += not halted and attack
    require(seen == keys, "missing gate")


def halt_snapshots(r, keys, rows):
    seen = set()
    for _, sec, uid, reason, report, own, settled in rows:
        key = sec, uid
        require(reason and key in keys and key not in seen, "bad Halt sample")
        seen.add(key)
        require(not report or r.arm in ("date", "both"), "unexpected squad date")
        require(not own or (not settled and r.arm in ("own", "both")), "unexpected personal halt")
        r.gates["halt"][reason] += 1
        r.n["dated"] += report
        r.n["own"] += own
        r.n["own candidate"] += own and reason == "candidate"
        r.n["dated candidate"] += report and reason == "candidate"
    require(seen == keys, "missing Halt gate")


def charges(rows):
    """Count each new deadline once, even when a different mechanism changed."""
    prior = {}
    for _, at, uid, name, bold, deadlines in rows:
        old = prior.get(uid, [-1] * 3)
        for kind, delay, before, end in zip(KINDS, (12, 5, 4 - bold), old, deadlines):
            if end < 0 or end == before:
                continue
            when = end - delay
            require(when <= at + .003 and (kind != "position" or 0 <= bold <= 1), "bad deadline")
            yield uid, name, when, kind
        prior[uid] = deadlines


def observe(path, arm, panel_audit=None):
    r = Result(arm)

    def audit(f, lines, data, actions, roster):
        r.town, r.slot = f.meta["town"], f.meta["slot"]
        require((f.meta.get("arm") or "A") == arm and f.meta["activity"], "wrong arm or instrumentation")
        keys = {key for key, row in f.samples.items() if activity.open_row(row)}
        times = [[f.times[s, q] for s in range(150)] for q in range(6)]
        requests, alive, dead = bench(lines, f.done[-1])
        r.figures.update(alive=alive, dead=dead, gain=float(f.figures["aFwdM"]),
                         stops=100 * float(f.figures["aSustStp"]), fps=float(f.figures["fpsMean"]),
                         rate=float(f.figures["simWall"]), cost=f.done[6], peak=f.done[7])
        r.n.update(seconds=f.extra["contact"], move=f.counts[read.UNHELD[0]], open=len(keys),
                   screen=f.counts[read.UNHELD[1]], hold=f.extra["holds"], turns=f.extra["turns"],
                   fired=f.extra["fired"], **dict(zip(("offered", "seated", "quiet", "firing"),
                                                       (f.counts[x] for x in read.OFFER))))
        r.n["turn"] = r.n["quiet"] + r.n["firing"]
        require(r.n["seconds"] == sum(r.n[k] for k in SHARES[:4]), "bad denominator")
        issued = {}
        for key in keys:
            d = f.activity[key]
            r.n["task"] += bool(d[11])
            r.n["native attack"] += d[13]
            r.n["formation"] += d[14]
            r.n["waypoint"] += bool(d[5])
            r.n["free order"] += not (d[11] or d[12] or d[5])
            r.n["halt order"] += not d[11] and (d[12] != "MOVE" or d[14])
        if data["haltSettings"] or data["bodySettings"]:
            setting = ["settings", True, False, True, [8, 6], 10, 3, [40, 25], -1, True, [0, 4, 30]]
            if data["bodySettings"]:
                flags = ["bodySettings", arm != "none", arm == "all", True, True, 5]
                r.n["lanes"] = f.extra["lanes"]
            else:
                flags = ["haltSettings", arm != "off", arm != "own", arm != "date", 5, False]
                halt_snapshots(r, keys, data["haltGate"])
            require(data["settings"] == [setting] * 2 and data[flags[0]] == [flags] * 2, f"wrong switches in {path}")
            r.n["offers"] = f.extra["offers"]
            r.n["seats"] = sum(a["open"]["trigger"] == "corner seat" and a["close"]["result"] == "arrived"
                               for a in actions)
            issued = attempts(r, lines, data["clocks"], times, keys)
        elif arm != "A":
            wide = arm in ("C", "D")
            setting = ["settings", True, arm != "C", True, [20, 20] if wide else [8, 6],
                       20 if wide else 10, 3, [40, 25], -1, True, [0, 4, 30]]
            require(data["settings"] == [setting, setting], f"wrong settings in {path}")
            snapshots(r, keys, data["gate"])
            for _, sec, uid, halt, _, _, stopped, attack in data["gate"]:
                if halt != "undated" or not stopped:
                    continue
                r.n["undated halted"] += 1
                d = f.activity[sec, uid]
                s = f.samples[sec, uid]
                if (s[3] and not s[4] and s[6] == 0 and not d[9] and d[10] <= 25
                        and (d[12] != "MOVE" or d[14]) and (d[4] or not d[12] or d[14] or attack)):
                    r.n["undated quiet"] += 1
                    r.n["undated quiet attack"] += attack
            require(r.n["attack"] == r.n["native attack"], "inconsistent attack flags")
            issued = attempts(r, lines, data["clocks"], times, keys)
        else:
            r.gates["contact"]["off"] = len(keys)
        destinations = journeys(r, f, actions, roster, requests, times, keys, issued)
        if panel_audit:
            panel_audit(r, f, data, actions, roster, destinations)
        if data["haltSettings"] or data["bodySettings"]:
            require(len(r.halt_sources) == r.n["halt", "request"], "unmatched Halt request")
            for flag in ("date", "own"):
                observed = r.n[flag, "request"] + r.n["both", "request"]
                require(observed == r.n[flag + " issued"] and (not observed or arm in (flag, "both", "all")),
                        f"inconsistent {flag} dispatch")
        if arm != "A":
            for kind in KINDS:
                count = r.n[kind, "request"] + (r.n["held", "request"] if kind == "position" else 0)
                require(count == r.n[kind, "issued trace"], f"{path}: {kind} decisions and requests disagree")

    f = read.read(path, audit)
    r.build = f.meta["mod"], f.meta["origin"], f.meta["variant"]
    return r


DECISION = re.compile(r'"([\d.]+) \[bcombat .*? L30: position unit=(.*?) source=.*? offers=(.*?) winner=(\S+) actual=([^"]*)')
PERSONAL = re.compile(r'"([\d.]+) \[bcombat .*? L4: halt personal unit=(.*?) epoch=')
NO_MOVE = re.compile(r'"([\d.]+) \[bcombat .*? L4: halt no move unit=(.*?) threat=.*? close=\[(true|false)')


def attempts(r, lines, clocks, times, keys):
    choices, failed = defaultdict(list), {}
    dated, personal = set(), set()
    panel = r.arm in ("none", "body", "all")
    end = None
    for line in lines:
        # The scene can still produce decisions while writing its summaries.
        # Stop at the action stretch, before the final observer clock read.
        if panel and '[BC_ACT] ["END",' in line:
            end = json.loads(line.split("[BC_ACT] ", 1)[1])[2]
            break
        if " L30: position unit=" in line:
            match = DECISION.search(line)
            if match:
                at, name, offered, winner, actual = match.groups()
                options = offered.replace('""', '"')
                choices[name].append((float(at), options, winner, actual))
                r.n["contact offers"] += '["contact",' in options
                if " source=squad " in line:
                    dated.add((name, float(at)))
                    r.n["date tries"] += 1
                    r.n["date issued"] += actual == "halt"
                if actual in KINDS:
                    r.n[actual, "issued trace"] += 1
        if " L4: halt personal unit=" in line:
            stamp, unit = PERSONAL.search(line).groups()
            personal.add((unit, float(stamp)))
            r.n["own issued"] += 1
        if " L4: halt no move unit=" in line:
            match = NO_MOVE.search(line)
            if match:
                at, name, protected = match.groups()
                failed[name, float(at)] = "sheltered" if protected == "true" else "no spot"
    require(choices, "no decision traces")
    # This is a common comparison, not necessarily an entry into any
    # particular search. A name must identify just one roster member.
    owners = defaultdict(set)
    for _, _, uid, name, _, _ in clocks:
        owners[name].add(uid)
    by_uid = defaultdict(list)
    for name, decisions in choices.items():
        if len(owners[name]) != 1:
            r.n["unmatched comparison"] += len(decisions)
            continue
        uid, = owners[name]
        by_uid[uid].extend((name, *decision) for decision in decisions)
        if r.arm in ("off", "date", "own", "both", "none", "body", "all"):
            for when, _, _, actual in decisions:
                if actual == "halt":
                    mask = int((name, when) in dated) + 2 * int((name, when) in personal)
                    r.halt_sources[uid, when] = ("ordinary", "date", "own", "both")[mask]
        r.n["comparisons"] += sum(previous(times, uid, row[0]) in keys for row in decisions)
    issued = defaultdict(list)
    for uid, _, at, kind in charges(clocks):
        if end is not None and at > end + .006:
            if kind == "halt":
                r.search_results[uid, at] = "after end"
                r.n["after end"] += 1
            continue
        r.n[kind, "charged"] += 1
        # A soldier who died before his next tick can have an object
        # description in the final clock read instead of his group label.
        choices_here = [row for row in by_uid[uid] if abs(row[1] - at) <= .003]
        if len(choices_here) != 1:
            result = "unmatched"
        else:
            name, t, offered, winner, actual = choices_here[0]
            if actual == kind:
                result = "issued"
                issued[uid].append((t, kind))
            elif winner == kind:
                result = "admission"
            elif f'["{kind}",' in offered:
                result = "lost to " + winner
            elif kind == "halt":
                result = failed.get((name, t), "travel or destination")
            else:
                result = "no offer"
        if previous(times, uid, at) in keys:
            r.attempts[kind][result] += 1
        if kind == "halt" and panel:
            r.search_results[uid, at] = result
    return issued


def paired(baseline, root):
    cohorts = {}
    for arm in "ABCD":
        directory = baseline if arm == "A" else root / arm
        fights = {}
        for path in sorted(directory.glob("*.rpt")):
            r = observe(path, arm)
            key = r.town, r.slot
            require(key not in fights, f"duplicate {key}")
            if arm != "A":
                require(key in cohorts["A"] and r.build == cohorts["A"][key].build, f"unpaired {path}")
            fights[key] = r
        require(set(fights) == {(town, slot) for town in SITES for slot in SLOTS}, f"incomplete arm {arm}")
        require(len({x.build[0] for x in fights.values()}) == 1, "mixed builds")
        cohorts[arm] = fights
    return cohorts


def compare(pairs, key):
    gaps = [abs(pairs[t, a].value(key) - pairs[t, b].value(key)) for t in SITES for a, b in ((1, 4), (3, 6))]
    return median(gaps), max(gaps)


def combined(fights):
    return sum((r.n for r in fights), Counter())


def summary(label, fights):
    n = combined(fights)
    print(label, len(fights), "fights", n["seconds"], "seconds", n["open"], "open", n["trace only"], "trace only")
    print(" ".join(f"{key} {100*n[key]/n['seconds']:.3f}" for key in SHARES))
    for key in ("turns", "fired", "alive", "dead", "gain", "stops", "fps", "rate", "cost", "peak"):
        values = [f.value(key) for f in fights]
        print(f"{key} {mean(values):.2f} [{min(values):g},{max(values):g}]", end="  ")
    print()
    for kind in (*KINDS, "held"):
        print(kind, " ".join(f"{key} {n[kind,key]}" for key in (
            "request", "admitted", "start", "arrived", "landed", "hold seconds", "offered seconds", "turn seconds")))
        if label != "A" and kind != "held":
            print("  charged", n[kind, "charged"])
        if kind != "held":
            print("  after open", " ".join(f"{key} {n[kind,'open ' + key]}" for key in
                                            ("request", "landed", "hold seconds", "offered seconds", "turn seconds")))
        losses = sum((r.losses[kind] for r in fights), Counter())
        print("  ended", losses.most_common())
    print("Halt beyond 10 m", n["long"], "arrived", n["long arrivals"], "timed out", n["long timeout"])
    print("saved", " ".join(f"{key} {100*n[key]/n['open']:.2f}%" for key in
                             ("task", "native attack", "formation", "waypoint", "free order", "halt order")))
    if label != "A":
        print("shared comparison", n["comparisons"], f"{60*n['comparisons']/n['open']:.2f}/min",
              "unmatched", n["unmatched comparison"])
        print("Contact comparisons with an offer in any state", n["contact offers"])
        print("undated at halt", n["undated halted"], "quiet subset", n["undated quiet"],
              "on attack", n["undated quiet attack"])
        print("independent", " ".join(f"{key} {100*n[key]/n['open']:.2f}%" for key in ("not halted", "attack", "both")))
    for kind in KINDS:
        funnel(kind, fights)


def funnel(kind, fights):
    seconds = sum(f.n["open"] for f in fights)
    for field_name in ("gates", "attempts"):
        counts = sum((getattr(r, field_name)[kind] for r in fights), Counter())
        if counts:
            rate = f"{60*counts.total()/seconds:.3f}/min" if field_name == "attempts" else ""
            print(kind, field_name, counts.total(), rate,
                  ", ".join(f"{k} {v} ({100*v/counts.total():.2f}%)" for k, v in counts.most_common()))


def change(pairs, base, key):
    delta = [r.value(key) - base[pair].value(key) for pair, r in pairs.items()]
    return (f"mean {mean(delta):+.2f} [{min(delta):+.2f},{max(delta):+.2f}] "
            f"higher {sum(d > 0 for d in delta)} lower {sum(d < 0 for d in delta)}")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("baseline", type=Path)
    parser.add_argument("arms", type=Path)
    args = parser.parse_args()
    groups = paired(args.baseline, args.arms)
    for arm, pairs in groups.items():
        summary(arm, list(pairs.values()))
        for town in SITES:
            fights = [f for f in pairs.values() if f.town == town]
            n = combined(fights)
            print(town, " ".join(f"{k} {100*n[k]/n['seconds']:.2f}%" for k in ("open", "hold", "turn")),
                  "turns", n["turns"], "fired", n["fired"])
        for key in (*SHARES, "turns", "alive", "dead", "gain", "stops"):
            typical, largest = compare(pairs, key)
            print(f"{arm} {key} same-side gaps median {typical:.2f} max {largest:.2f}", end="")
            if arm != "A":
                print(" vs A", change(pairs, groups["A"], key), end="")
            print()
    print("Pooled when enabled")
    for kind in KINDS:
        labels = "BD" if kind == "contact" else "BCD"
        funnel(kind, [r for label in labels for r in groups[label].values()])
    for wider, normal in (("C", "A"), ("D", "B")):
        for key in ("open", "hold", "turn", "turns", ("halt", "start"), ("halt", "arrived"),
                    ("halt", "open landed"), ("halt", "open hold seconds")):
            print(wider, "vs", normal, key, change(groups[wider], groups[normal], key))


if __name__ == "__main__":
    main()
