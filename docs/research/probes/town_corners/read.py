"""Recount a directory of town fights, with optional geometry replies from a fresh map."""
import argparse
from collections import Counter, defaultdict
from dataclasses import dataclass, field
import hashlib
import json
from pathlib import Path
import re
from statistics import mean
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[3] / "tools"))
import action_records  # noqa: E402

UNHELD = ("Moving", "Still, close cover", "Still, open")
GATES = (
    "busy", "away from cover", "initiative off", "cover off", "AI ineligible", "group remote",
    "player led", "behaviour", "command", "before hold", "expired", "waiting for cover", "STOP unowned",
    "squad stopped", "cannot reposition", "hold fire", "grenade", "COVER", "FIREWEAPON", "TARGET",
    "AUTOTARGET", "stance", "gate changed", "no threat placed", "pending", "ended",
)
REFUSALS = (
    "no edge", "no face", "off terrain", "soft cover", "no room to hide", "too far", "taken", "out of bounds",
    "no room to come out: water", "no room to come out: off terrain", "no room to come out: ledge",
    "no room to come out: solid", "no line, no end", "no line, screened",
)
OFFER = ("Offered, not seated", "Seated, waiting", "Turn without fire", "Turn with fire")
ROWS = (*UNHELD, *("Barred / " + x for x in GATES), *("Failed / " + x for x in REFUSALS), *OFFER)
RADII = (2.2, 5, 10, 20)


def require(condition, message):
    if not condition:
        raise ValueError(message)


def classify(sample, turns):
    """One mutually exclusive answer. Turns maps action ID to whether any round was fired."""
    _, sec, uid, sight, incoming, moving, screen, hold, state, why, edge, act, gate = sample
    if not (sight or incoming):
        return None
    if not hold:
        if moving:
            return UNHELD[0]
        require(screen in (-1, 0, 1), f"missing screen at {sec}, soldier {uid}")
        return UNHELD[1 if screen == 1 else 2]
    if state in ("out", "look", "fire", "back", "fix"):
        require(act in turns, f"missing turn {act} at {sec}, soldier {uid}")
        return OFFER[3 if turns[act] else 2]
    if state == "hold":
        return OFFER[1]
    if state in ("watch", "wait", "seat", "away"):
        return OFFER[0]
    require(state in ("ask", "ended"), f"unknown routine state {state}")
    if state == "ended":
        why = gate or "ended"
    if not why:
        why = gate or "pending"
    if why == "no line past the edge":
        require(edge in (0, 1), "unsplit line refusal")
        why = ("no line, no end", "no line, screened")[edge]
    if why in REFUSALS:
        return "Failed / " + why
    require(why in GATES, f"unknown reason {why}")
    return "Barred / " + why


def records(lines):
    for line in lines:
        if "[TC] " in line:
            yield json.loads(line.split("[TC] ", 1)[1])


def census(samples, turns):
    counts, seen, extra = Counter(), set(), Counter()
    for row in samples:
        key = tuple(row[1:3])
        require(key not in seen, f"duplicate soldier-second {key}")
        seen.add(key)
        name = classify(row, turns)
        if name is None:
            continue
        extra["contact"] += 1
        extra["incoming only"] += not row[3]
        extra["unplaced"] += row[6] == -1
        extra["holds"] += bool(row[7])
        counts[name] += 1
    require(counts.total() == extra["contact"], "lost contact seconds")
    require(extra["holds"] + sum(counts[k] for k in UNHELD) == extra["contact"], "hold partition")
    return counts, seen, extra


@dataclass
class Fight:
    meta: dict
    figures: dict
    gains: list
    counts: Counter = field(default_factory=Counter)
    extra: Counter = field(default_factory=Counter)
    events: dict = field(default_factory=dict)
    done: list = field(default_factory=list)
    samples: dict = field(default_factory=dict)
    times: dict = field(default_factory=dict)
    activity: dict = field(default_factory=dict)
    impacts: list = field(default_factory=list)
    hold_after: dict = field(default_factory=dict)
    voluntary: list = field(default_factory=list)
    observed_only: set = field(default_factory=set)


def reconcile(events, samples, landings):
    """Early probe: a scheduled CLOSE yielded inside a write, then EachFrame saw it too.

    Only accept two complete copies of a single landing, with the first ID unused
    in the time series. The last chunk of the interrupted copy can carry the new ID.
    """
    used = {row[7] for row in samples}
    repeats = 0
    for i in sorted(events):
        a, b = events[i], events.get(i + 1)
        if not b or i in used or a["kind"] != "hold" or not 0 <= b["at"] - a["at"] <= 0.05:
            continue
        if any(a[k] != b[k] for k in ("kind", "who", "start", "point", "source", "n", "held")):
            continue
        n = a["n"]
        if len(a["spots"]) > n or len(b["spots"]) < n or a["spots"] + b["spots"][n:] != b["spots"][:n]:
            continue
        if sum(who == a["who"] and abs(at - a["at"]) <= 0.06 for who, at in landings) != 1:
            continue
        b["spots"] = b["spots"][:n]
        del events[i]
        repeats += 1
    require(all(e["n"] == len(e["spots"]) for e in events.values()), "lost destinations")
    return repeats


def backstop_holds(fight, actions, roster, landings):
    """A fallback CLOSE can coexist with an observed hold. Preserve the recorded outcome."""
    holds = [(i, e["who"], e["at"]) for i, e in fight.events.items() if e["kind"] == "hold"]
    sampled = {(s[7], s[2]) for s in fight.samples.values() if s[7]}
    for action in actions:
        opened, closed = action["open"], action["close"]
        if (opened["trigger"], closed["result"], closed["reason"]) != ("halt", "called off", "no reason given"):
            continue
        uid, t = roster[opened["soldier"]], closed["time"]
        matches = [i for i, who, at in holds if who == uid and abs(t - at) < .01 and (i, uid) in sampled]
        if len(matches) == 1 and not any(uid == who and abs(t - at) < .1 for who, at in landings):
            fight.observed_only.add(opened["id"])


def in_place_holds(fight, lines, landings, clocks=()):
    """Body can start a hold without opening a move. Require the stay and independent admission."""
    issued = []
    owners = defaultdict(set)
    for _, _, uid, name, *_ in clocks:
        owners[name].add(uid)
    for line in lines:
        # After the final owner drain require the explicit decision, including
        # the same unambiguous soldier name and timestamp as the stay.
        if " L30: cover decision unit=" in line and '""holding here""' in line:
            match = re.search(r' L30: cover decision unit=(.*?) \[([\d.]+),""stay""', line)
            if match and len(owners[match[1]]) == 1 and float(match[2]) >= fight.done[-1] + 149:
                uid, = owners[match[1]]
                issued.append((uid, float(match[2])))
        if "[BTF_EVT]" in line and "holding" in line:
            row = json.loads(line[line.index("] [") + 2:line.rindex("]") + 1].replace('""', '"'))
            if row[1] == "own" and row[3][:2] == ["cover", "holding"]:
                issued.append((row[2], row[0] + fight.done[-1]))
    matches = Counter()
    stays = [e for e in fight.events.values() if e["kind"] == "stay" and e["source"] in ("ready", "dominated")]
    for e in fight.events.values():
        uid, at = e["who"], e["at"]
        if e["kind"] != "hold" or any(u == uid and abs(t - at) < .1 for u, t in landings):
            continue
        recent = [s for s in stays if s["who"] == uid and 0 <= at - s["at"] <= .101
                  and any(u == uid and abs(t - s["at"]) < .01 for u, t in issued)]
        if len(recent) == 1:
            matches[uid] += 1
            stays.remove(recent[0])
    return matches


def read(path, audit=None):
    lines = path.read_text(errors="replace").splitlines()
    meta = json.loads(lines[0])
    require(meta["ok"] and meta["slot"] and meta["fps"] == 60, f"{path}: failed or wrong mission")
    bench, gains, roster, scene = [], {}, {}, []
    for line in lines:
        if "[BCOMBAT_BENCH]" in line:
            bench.append(dict(re.findall(r"(\w+)=([^\s\"]+)", line)))
        if any(tag in line for tag in ("[BTF_SQUAD_SUM]", "[BTF_ROSTER]", "[BTF_META]")):
            data = json.loads(line[line.index("] [") + 2:line.rindex("]") + 1].replace('""', '"'))
            if "[BTF_SQUAD_SUM]" in line:
                gains[data[0]] = data[9]
            elif "[BTF_META]" in line:
                scene.append(data)
            else:
                roster.update((m[6], m[0]) for m in data)
    require(len(bench) == 1 and len(gains) == 6 and len(roster) == 48, f"{path}: incomplete fight")
    require(bench[0]["scenario"] == "altis_village_24v24_" + meta["variant"][0], f"{path}: wrong orientation")
    layout, = scene
    require(layout[:5] == [bench[0]["scenario"], "Altis", meta["variant"][0], "full", 150], "wrong fixture")
    meta["origin"] = tuple(layout[5])
    result = Fight(meta, bench[0], [gains[i] for i in range(3)])
    parsed = action_records.parse_lines(lines, path.name)
    stretch, = parsed["stretches"]
    require(stretch.label == bench[0]["scenario"], "wrong action stretch")
    if meta["variant"].endswith("-"):
        require(stretch.level == 1 and not list(records(lines)), "instrumented control")
        return result
    require(stretch.level == 2, "missing action trace")
    turns = {}
    for ident, action in stretch.actions.items():
        if action["open"]["trigger"] == "corner turn":
            turns[ident] = any(leg["method"] == "first round" for leg in action["legs"])
            rounds = re.search(r", (\d+) rounds$", action["close"]["reason"])
            if rounds:
                require(turns[ident] == (int(rounds[1]) > 0), f"inconsistent fire for {ident}")
    data = defaultdict(list)
    previous = {}
    for record in records(lines):
        data[record[0]].append(record)
        # Use stream order, even for a death immediately after a sample in the
        # same frame. Mission timestamps cannot distinguish those two records.
        if record[0] == "second":
            previous[record[2]] = record[1]
        elif record[0] == "impact":
            result.impacts.append((*record, previous.get(record[1], -1)))
        elif record[0] == "event" and record[2] == "hold":
            result.hold_after[record[1]] = previous.get(record[3], -1)
    result.done, = data["done"]
    require(result.done[1] == 900 and result.done[3] == 0, "lost slots or decision events")
    batches = {(row[1], row[2]) for row in data["batch"]}
    require(len(data["batch"]) == 900 and batches == {(s, q) for s in range(150) for q in range(6)}, "bad batch grid")
    expected = set()
    for _, sec, sq, at, members in data["batch"]:
        require(sec <= at < sec + 1.1 and all(uid // 8 == sq for uid in members), "bad batch")
        expected.update((sec, uid) for uid in members)
    result.counts, observed, result.extra = census(data["second"], turns)
    require(expected == observed, "missing or extra observations")
    result.samples = {(r[1], r[2]): r for r in data["second"]}
    result.times = {(s, q): at + result.done[-1] for _, s, q, at, _ in data["batch"]}
    if meta.get("activity"):
        result.activity = {(r[1], r[2]): r for r in data["activity"]}
        wanted = {k for k, row in result.samples.items() if classify(row, turns) in (UNHELD[0], UNHELD[2])}
        require(len(data["activity"]) == len(wanted) and wanted == result.activity.keys(), "missing or duplicate activity")
        for k, detail in result.activity.items():
            require(len(detail) == 20 and len(detail[18]) in (0, 9), "bad activity record")
            require(len(detail[19]) == (6 if result.samples[k][6] == 0 else 0), "screen and activity disagree")
            require(detail[13] == (detail[12] in ("ATTACK", "ATTACKFIRE", "ATTACK AND FIRE")), "unknown attack order")
        require(all(r[3] in ("hit", "death") for r in result.impacts), "bad impact")
        result.voluntary = [(roster[a["open"]["soldier"]], a["open"]["time"], a["open"]["trigger"])
                            for a in stretch.actions.values() if a["open"]["trigger"] in ("halt", "contact", "position")]
    result.extra.update({"alive": len(expected), "turns": len(turns), "fired": sum(turns.values())})
    result.extra["up"] = sum(stretch.actions[k]["close"]["result"] == "up" for k in turns)
    for _, event, kind, who, at, start, point, source, n, held in data["event"]:
        require(event not in result.events and kind in ("hold", "stay"), "duplicate or unknown event")
        result.events[event] = dict(kind=kind, who=who, at=at, start=start, point=point, source=source, n=n, held=held, spots=[])
    for _, event, spots in data["spots"]:
        result.events[event]["spots"].extend(spots)
    require(len(result.events) == result.done[2], "missing event")
    landings = [(roster[a["open"]["soldier"]], a["close"]["time"]) for a in stretch.actions.values()
                if a["close"]["reason"] == "holding"]
    result.extra["duplicates"] = reconcile(result.events, data["second"], landings)
    for row in data["second"]:
        if row[7]:
            e = result.events[row[7]]
            require(e["kind"] == "hold" and e["who"] == row[2], "wrong hold")
        if row[11]:
            require(roster[stretch.actions[row[11]]["open"]["soldier"]] == row[2], "wrong turn")
    result.extra["wins stay"] = sum(v[0] for (_, trigger, _, winner), v in stretch.wins.items()
                                    if winner == "stay" and trigger in ("incoming fire", "hit", "request", "reconsider"))
    require(result.extra["wins stay"] == sum(e["kind"] == "stay" and e["source"] in ("ready", "dominated")
                                             for e in result.events.values()), "stay counts disagree")
    result.extra["holding actions"] = len(landings)
    result.extra["starts"] = sum(e["kind"] == "hold" for e in result.events.values())
    if meta.get("arm") and result.extra["starts"] > len(landings):
        backstop_holds(result, stretch.actions.values(), roster, landings)
        result.extra["backstop holds"] = len(result.observed_only)
    extra_holds = Counter(roster[stretch.actions[i]["open"]["soldier"]] for i in result.observed_only)
    if data["bodySettings"] and data["bodySettings"][0][1]:
        here = in_place_holds(result, lines, landings, data["clocks"])
        result.extra["here"] = here.total()
        extra_holds.update(here)
    by_soldier = Counter(e["who"] for e in result.events.values() if e["kind"] == "hold")
    require(Counter(who for who, _ in landings) + extra_holds == by_soldier,
            f"{path}: holding actions and observed starts disagree per soldier")
    for (_, trigger, answer, winner), (n, *_) in stretch.wins.items():
        if (data["haltSettings"] or data["bodySettings"]) and answer == "won":
            if trigger == "corner offer":
                result.extra["offers"] += n
            if trigger == "corner lane":
                result.extra["lanes"] += n
        if trigger == "corner hold" and answer != "not looked":
            result.extra["closed holds asked"] += n
            result.extra["closed holds offered"] += n * (answer != "no corner")
        if trigger == "corner offer" and answer == "nothing eligible" and winner == "no line past the edge":
            result.extra["failed line tests"] += n
    if audit:
        audit(result, lines, data, stretch.actions.values(), roster)
    return result


def panel(directory):
    fights = [read(p) for p in sorted(directory.glob("*.rpt"))]
    require(fights and len({f.meta["mod"] for f in fights}) == 1, "missing or mixed builds")
    slots = {(f.meta["town"], f.meta["slot"]) for f in fights}
    require(len(slots) == len(fights), "duplicate slot")
    require(len({(f.meta["town"], f.meta["origin"]) for f in fights}) == len({t for t, _ in slots}),
            "multiple origins for a town")
    return fights


def key(event):
    return hashlib.sha256(json.dumps(event, sort_keys=True).encode()).hexdigest()[:16]


def geometry(directory, fights):
    events = {(f.meta["town"], f.meta["slot"], i): e for f in fights for i, e in f.events.items()}
    answers = {}
    for path in sorted(directory.glob("*.rpt")):
        lines = path.read_text(errors="replace").splitlines()
        meta = json.loads(lines[0])
        require(meta["ok"] and meta["slot"] == 0 and meta["mod"] == fights[0].meta["mod"], "bad replay")
        for tag, slot, i, fingerprint, near, line, kind in records(lines):
            ident = (meta["town"], slot, i)
            require(tag == "edge" and ident in events and ident not in answers, f"unexpected reply {ident}")
            require(key(events[ident]) == fingerprint, f"stale reply {ident}")
            require(0 <= near <= line and (line <= 20 or line == 99) and (near <= 20 or near == 99)
                    and (kind in ("house", "wall") if line <= 20 else kind == ""), "bad distances")
            answers[ident] = (near, line, kind)
    require(answers.keys() == events.keys(), "incomplete geometry")
    return answers


def distances(fights, answers, kind):
    result = Counter()
    men = set()
    for f in fights:
        for i, event in f.events.items():
            if kind == "stay outside hold":
                if event["kind"] != "stay" or event["held"]:
                    continue
            elif event["kind"] != kind:
                continue
            result["total"] += 1
            result["already held"] += event["held"]
            near, line, material = answers[f.meta["town"], f.meta["slot"], i]
            if not event["point"]:
                result["no point"] += 1
                continue
            if event["source"] == "unknown":
                result["no list"] += 1
                for r in RADII:
                    result["possible", r] += line <= r
                continue
            result["usable"] += 1
            result[event["source"]] += 1
            if material:
                result[material] += 1
            if line <= RADII[0]:
                men.add((f.meta["town"], f.meta["slot"], event["who"]))
            for r in RADII:
                result["end", r] += near <= r
                result["line", r] += line <= r
                result["searched", r] += line <= r and event["source"] == "ready"
    result["soldiers with line within reach"] = len(men)
    return result


def second_table(groups, answers):
    print("\n| Town | Event | Usable / all | No point | No list | 2.2 m | 5 m | 10 m | 20 m |")
    print("| --- | --- |" + " ---: |" * 7)
    for name, fs in groups.items():
        for kind in ("hold", "stay", "stay outside hold"):
            c = distances(fs, answers, kind)
            cells = [f"{c['end', r]} / {c['line', r]}" for r in RADII]
            print(f"| {name} | {kind} | {c['usable']} / {c['total']} | {c['no point']} | {c['no list']} | "
                  + " | ".join(cells) + " |")
    for kind in ("hold", "stay", "stay outside hold"):
        print(kind, distances(groups["All"], answers, kind))


def table(groups):
    sums = [sum((f.counts for f in fs), Counter()) for fs in groups.values()]
    print("| Contact soldier-seconds | " + " | ".join(groups) + " | Pooled % |")
    print("| --- |" + " ---: |" * (len(sums) + 1))
    for name in ROWS:
        if sums[-1][name]:
            print("| " + name + " | " + " | ".join(str(s[name]) for s in sums)
                  + f" | {100 * sums[-1][name] / sums[-1].total():.2f} |")
    print("| Total | " + " | ".join(str(s.total()) for s in sums) + " | 100 |")


def variation(groups):
    """Pool by elapsed time for the main figure but display the range over fights."""
    print("\n| Town | Fights | Contact | No hold % | Close cover % | Turn % | Turns / fired |")
    print("| --- |" + " ---: |" * 6)
    for name, fs in groups.items():
        def span(values, digits=1):
            return f"{min(values):.{digits}f}–{max(values):.{digits}f}"

        def shares(rows):
            return span([100 * sum(f.counts[r] for r in rows) / f.counts.total() for f in fs])

        totals = sum((f.extra for f in fs), Counter())
        print(f"| {name} | {len(fs)} | {span([f.counts.total() for f in fs], 0)} | {shares(UNHELD)} | "
              f"{shares(UNHELD[1:2])} | {shares(OFFER[-2:])} | {totals['turns']} / {totals['fired']} |")


def matched(fights, metrics):
    # Use neighbouring slots at the same site with the same attacking side.
    index = {(f.meta["town"], f.meta["slot"]): f for f in fights}
    pairs = []
    for ctrl in fights:
        if ctrl.done:
            continue
        slot = ctrl.meta["slot"]
        obs = index.get((ctrl.meta["town"], {2: 3, 5: 4}[slot]))
        if obs is None:
            continue
        require(obs.done and obs.meta["variant"] == ctrl.meta["variant"][0], "mispaired control")
        pairs.append((ctrl, obs))
    if not pairs:
        return
    print("\n| Metric | Control | Observed | Observed minus control range |")
    print("| --- | ---: | ---: | ---: |")
    for metric in metrics:
        x, y = zip(*[(float(a.figures[metric]), float(b.figures[metric])) for a, b in pairs])
        diffs = [b - a for a, b in zip(x, y)]
        print(f"| {metric} | {mean(x):.3f} | {mean(y):.3f} | {min(diffs):+.2f} to {max(diffs):+.2f} |")
    print(len(pairs), "matched pairs")


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("--replay", type=Path)
    parser.add_argument("--activity", action="store_true")
    parser.add_argument("--nearby", type=Path, help="include the sampled nearby ground replay in --activity")
    args = parser.parse_args()
    fights = panel(args.directory)
    observed = [f for f in fights if f.done]
    require(observed and all(f.counts.total() for f in observed), "no observations or fight without contact")
    groups = {t: [f for f in observed if f.meta["town"] == t] for t in sorted({f.meta["town"] for f in observed})}
    groups["All"] = observed
    if args.activity:
        import activity
        activity.report(groups, args.nearby)
        return
    table(groups)
    variation(groups)
    if args.replay:
        second_table(groups, geometry(args.replay, observed))
    metrics = ("fpsMean", "simWall", "aSustStp", "aFwdM", "aAlive", "dAlive", "covHold")
    matched(fights, metrics)
    print("\nTown slot side", *metrics, "gains, seconds by stage, events")
    for f in fights:
        stages = [sum(f.counts[r] for r in names) for names in
                  (UNHELD, [r for r in ROWS if r.startswith("Barred")], [r for r in ROWS if r.startswith("Failed")], OFFER)]
        print(f.meta["town"], f.meta["slot"], f.meta["variant"], *(f.figures[k] for k in metrics), f.gains, stages,
              dict(Counter(e["kind"] for e in f.events.values())))
    for town, fs in groups.items():
        print(town, sum((f.extra for f in fs), Counter()))
    print("Rechecks without a point, individual edges reopening", sum(f.done[4] for f in observed),
          sum(f.done[5] for f in observed))


if __name__ == "__main__":
    main()
