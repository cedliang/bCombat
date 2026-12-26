"""Read saved corner prices and the two small samples of refusal and house geometry."""
import argparse
from collections import Counter, defaultdict
from dataclasses import dataclass, field
from hashlib import sha256
import json
from pathlib import Path
import re
from statistics import mean, quantiles

from body import quartiles
from read import require
from run import ORIGINS, PANEL, PLACE_ARMS

YES = ("fight", "watch")


def record(line, tag):
    return json.loads(line.split(f"[{tag}] ", 1)[1])


def fixture(lines, arm):
    meta = json.loads(lines[0])
    require(meta["ok"] and meta["arm"] == arm and meta["fps"] == 60, "wrong build flags or failed fight")
    town, slot = meta["town"], meta["slot"]
    scenario = "altis_village_24v24_" + PANEL[slot - 1]
    layout, = [json.loads(s[s.index("] [") + 2:s.rindex("]") + 1].replace('""', '"'))
               for s in lines if "[BTF_META]" in s]
    require(layout[:6] == [scenario, "Altis", scenario[-1], "full", 150, list(ORIGINS[town])], "scene changed")
    return meta["mod"], (town, slot)


def margin(options, answer, winner):
    """One priced challenger. Compare with the leader before the credit, not the next action."""
    (value, terms), = [o for o in options if "corner" in o[1]]
    leader, rival = max((o for o in options if "corner" not in o[1]), key=lambda o: o[0])
    credit = terms["corner"]
    require(credit == {"fight": 5, "watch": 3}[answer], "wrong credit")
    gap = round(leader - value + credit, 2)
    require(-.01 <= gap <= 5.01 and (value >= leader if winner else value <= leader),
            "wrong challenger")
    return gap, round(rival["travel"] - terms["travel"], 2)


def history(lines, arm, counts, margins):
    # Each reactive comparison records the options between the solve and OPEN.
    # No OPT identifies a failed look. Do not impute a spot from a negative.
    roster = {}
    active = None
    for line in lines:
        if "[BTF_ROSTER]" in line:
            row = json.loads(line[line.index("] [") + 2:line.rindex("]") + 1].replace('""', '"'))
            roster.update((m[6], m[0]) for m in row)
        if '[PLACE] ["solve"' in line:
            require(active is None, "missing reactive decision")
            _, at, uid, kind, _, looks, end, credit = record(line, "PLACE")
            require(kind in ("halt", "evade", "fight") and len(looks) <= (2 if kind == "halt" else 1),
                    "unexpected look budget")
            row = counts[arm, kind]
            row["search"] += 1
            for _, answer in looks:
                require(answer in ("", *YES) and kind != "evade" and arm in ("all", "fire" if kind == "fight" else "halt"),
                        "unexpected answer")
                row[answer or "blank"] += 1
            if credit:
                require(credit in [x[1] for x in looks], "credit without look")
                row["won " + credit] += 1
            if end:
                require(kind == "halt" and arm in ("halt", "all"), "unexpected end")
                if not credit:
                    require(all(not x[1] for x in looks), "positive alternate on an uncredited end")
                row["end " + (credit or str(len(looks)))] += 1
            if kind == "fight" and looks and looks[0][1]:
                active = (at, uid, looks[0][1], credit, [])
        elif active and ('[BC_ACT] ["OPT"' in line or '[BC_ACT] ["OPEN"' in line):
            at, uid, answer, credit, options = active
            event = record(line, "BC_ACT")
            require(abs(event[2] - at) < .011 and roster[event[3]] == uid, "wrong comparison")
            if event[0] == "OPT":
                if event[5] == "cover":
                    options.append((event[6], dict(zip(*event[7]))))
            else:
                margins[arm, answer, bool(credit)].append(margin(options, answer, credit))
                active = None
    require(active is None, "unfinished comparison")


def old_panel(root):
    counts, margins = defaultdict(Counter), defaultdict(list)
    mod, digest = set(), sha256()
    for arm in PLACE_ARMS:
        keys = set()
        for path in sorted((root / arm).glob("*.rpt")):
            raw = path.read_bytes()
            digest.update(raw)
            lines = raw.decode(errors="replace").splitlines()
            build, key = fixture(lines, arm)
            require(key not in keys, "duplicate old slot")
            keys.add(key)
            mod.add(build)
            flags = [True, True, arm in ("halt", "all"), arm in ("halt", "all"), arm in ("fire", "all")]
            settings = [record(line, "PLACE")[1:] for line in lines if '[PLACE] ["settings"' in line]
            require(settings == [flags + [8, 5, .6, 2, False, True, True]] * 2, "wrong saved settings")
            history(lines, arm, counts, margins)
        require(keys == {(t, s) for t in ORIGINS for s in (1, 3, 4, 6)}, "incomplete old panel")
    require(len(mod) == 1, "mixed old builds")
    print("saved", *mod, digest.hexdigest())
    for key, row in sorted(counts.items()):
        print(*key, dict(row))
    for arm in ("fire", "all", "pooled"):
        for answer in YES:
            for won in (True, False):
                data = [item for (a, k, w), items in margins.items()
                        if (a == arm or arm == "pooled") and k == answer and w == won for item in items]
                if data:
                    gap, extra = zip(*data)
                    print(arm, answer, "won" if won else "lost", len(data), "gap", quartiles(gap), min(gap), max(gap),
                          "travel", quartiles(extra), "longer", sum(x > 0 for x in extra))
    return mod.pop()


@dataclass
class Scan:
    ident: int
    kind: str
    lag: int
    eligible: int
    chosen: float
    end: bool
    status: str
    gate: str
    calls: int
    known: bool
    alive: bool
    veto: bool
    current: str
    buildings: int
    ms: float
    trigger: str
    looks: list = field(default_factory=list)
    houses: list = field(default_factory=list)
    six: list = field(default_factory=list)
    supplement: bool = False

    @property
    def discarded(self):
        return [p for h in self.houses for p in h[5]] if self.supplement else []

    @property
    def other(self):
        return bool(self.six and self.six[0][1] and 0 not in self.six[0][1])

    @property
    def examined(self):
        return self.current != "unknown" and not self.veto and self.trigger != "reconsider"

    @property
    def passes(self):
        return [spot for h in self.houses for spot in h[1]]

    def has(self, kinds=YES):
        return any(p[0] in kinds for p in self.passes)

    def extra(self):
        return min(p[1] for p in self.passes if p[0] in YES) - self.chosen


def scans(lines, arm):
    parts = defaultdict(lambda: defaultdict(list))
    settings, done, supplement = [], [], False
    for line in lines:
        if "[EDGES] " not in line:
            continue
        tag, *fields = record(line, "EDGES")
        if tag == "supplement":
            supplement = True
        elif tag == "settings":
            settings.append(fields)
        elif tag == "done":
            done.append(fields)
        else:
            require(tag in ("scan", "six", "look", "house"), f"unrecognised {tag}")
            parts[fields[0]][tag].append(fields[1:])
    require(settings == [[True, True] + [arm == "all"] * 3] * 2, "wrong switches")
    (total, pending), = done
    require(set(parts) == set(range(1, total - pending + 1)), "missing or out-of-order records")
    rows = []
    for n, data in parts.items():
        fields, = data["scan"]
        row = Scan(n, *fields, looks=data["look"], houses=data["house"], six=data["six"],
                   supplement=supplement)
        require(row.kind in ("halt", "fight", "evade") and row.lag >= 0 and row.ms >= 0, "invalid scan")
        require(len(row.looks) == row.calls <= {"halt": 2, "fight": 1, "evade": 0}[row.kind], "wrong call count")
        require(len(row.houses) == row.buildings, "incomplete house list")
        require(row.current in ("", *YES, "unknown"), "unknown live result")
        require(not row.end or row.kind == "halt", "end in a reactive search")
        if arm == "base":
            require(not row.end and not row.looks and not row.six, "unexpected pricing")
            require((row.current != "unknown") == (row.known and row.alive), "missing geometry")
            for reasons, passes, under, inside, *detail in row.houses:
                require(bool(detail) == supplement, "wrong sample format")
                if supplement:
                    enclosed, unused = detail
                    require(enclosed <= under and len(unused) + len(passes) == reasons.count("pass"), "raw places lost")
                    require(all(p[0] in ("", *YES) for p in unused), "unknown discarded answer")
                require(inside <= under <= len(reasons) and inside <= reasons.count("clearance"), "roof accounting")
                require(len(passes) <= 2 and all(p[0] in ("", *YES) and p[1] >= 1.19 for p in passes), "bad house")
        else:
            require(not row.houses and row.current == "unknown", "houses in refusal sample")
            require(len(row.six) == int(row.kind != "halt" and row.chosen >= 0 and row.known and row.alive),
                    "incomplete earlier test")
            if row.six:
                (places, hits, look, win), = row.six
                require(0 < places <= row.eligible and 0 <= win < places and all(0 <= i < min(places, 6) for i in hits),
                        "invalid old comparison")
                require((look >= 0) == bool(row.calls) and look < places, "invalid rank")
            require(sum(l[1] for l in row.looks) <= 1, "two chosen tuples")
            for end, won, reason, gap, detail in row.looks:
                require(reason and (not won or row.end == end), "missing answer or wrong winner")
                if row.kind == "fight":
                    require(gap <= 5.001 and (not won or reason in YES), "invalid reactive price")
                require(bool(detail) == (end and reason == "no edge"), "missing edge evidence")
                if detail:
                    _, _, heights, grid, fine, *_ = detail
                    require(len(heights) == 3 and len(grid) == 17 and len(fine) == 33, "incomplete rays")
        require(row.eligible >= 0 and (row.chosen < 0 or row.eligible), "selection without candidate")
        rows.append(row)
    return rows, pending


def edge_group(detail):
    """Separate loss of a detected bracket at depth from no initial transition."""
    adjoining, refined, distances, grid, fine, *_ = detail
    if refined:
        reason = "at standoff"
    elif "B" not in grid:
        reason = "no complete screen"
    else:
        reason = "no open neighbour"
    mask = "".join("B" if 0 <= d <= 3 else "O" for d in distances)
    return adjoining, reason, mask, "BO" in fine or "OB" in fine


def report_edges(rows):
    for name, selected in (("halt", [s for s in rows if s.kind == "halt"]),
                           ("reactive", [s for s in rows if s.kind != "halt"])):
        print(name, len(selected), "solves", Counter(l[2] for s in selected for l in s.looks))
    ends = [r for r in rows if r.end]
    print("selected ends", len(ends), Counter((r.gate, r.status, r.calls, tuple(l[2] for l in r.looks if l[1]))
                                               for r in ends))
    print("all ends", Counter(l[2] for r in rows for l in r.looks if l[0]))
    for r in ends:
        if not any(l[1] for l in r.looks):
            print("unpriced end", r.status, r.gate, r.looks)
    missing = [(won, detail) for r in rows for _, won, _, _, detail in r.looks if detail]
    print("missing edge", Counter(edge_group(detail) for _, detail in missing))
    print("chosen missing edge", Counter(edge_group(detail) for won, detail in missing if won))
    for won, detail in missing:
        print("edge", "chosen" if won else "other", *detail)
    for mode in ("all", "fight", "evade"):
        eligible = [s for s in rows if s.six and (mode == "all" or s.kind == mode)
                    and s.trigger in ("incoming fire", "hit")]
        result = Counter()
        for s in eligible:
            (_, hits, rank, _), = s.six
            result["leader" if 0 in hits else "alternate" if hits else "neither"] += 1
            if 0 in hits or not hits:
                continue
            if rank < 0:
                result["no look", s.gate] += 1
            else:
                _, won, answer, _, _ = s.looks[0]
                result["look", rank in hits, answer, won] += 1
        print(mode, len(eligible), dict(result))
        hits = Counter()
        for r in eligible:
            if r.other and r.calls:
                _, old, rank, _ = r.six[0]
                _, won, answer, _, _ = r.looks[0]
                hits["look"] += 1
                hits["found earlier place"] += rank in old
                hits["credited earlier place"] += rank in old and answer in YES
                hits["won earlier place"] += rank in old and won
                hits["credited"] += answer in YES
                hits["won"] += won
        print("opportunities", dict(hits))
        print("matched challengers", [(s.looks[0][2], s.looks[0][3], s.lag) for s in eligible
                                      if s.other and s.calls and s.six[0][2] in s.six[0][1]])


def travel(group):
    """Only a legal live cover winner supplies the comparison distance."""
    comparisons = [r for r in group if r.chosen >= 0]
    print("had a destination", len(comparisons))
    for answers in (YES, ("fight",), ("watch",)):
        matched = [r for r in comparisons if r.has(answers)]
        extra = [min(p[1] for p in r.passes if p[0] in answers) - r.chosen for r in matched]
        clear = sum(any(p[0] in answers and not any(p[2:5]) for p in r.passes) for r in matched)
        print(answers, len(matched), "extra", quartiles(extra), "at most 0, 3, 5 m", *(sum(x <= d for x in extra)
              for d in (0, 3, 5)), "clear chord", clear)


def report_houses(rows):
    print("house searches by trigger", Counter((r.kind, r.trigger) for r in rows))
    for name, group in (("halt", [r for r in rows if r.kind == "halt"]),
                        ("fire", [r for r in rows if r.kind != "halt"])):
        print(name, len(group), "veto", sum(r.veto for r in group), "no point", sum(not r.known for r in group),
              "dead", sum(not r.alive for r in group))
        placed = [r for r in group if r.current != "unknown"]
        valid = [r for r in placed if r.examined]
        for label, selected in (("including vetoes and rechecks", placed),
                                ("including vetoes missing", [r for r in placed if not r.current]), ("search", valid),
                                ("no current", [r for r in valid if not r.current]),
                                ("no delay", [r for r in valid if r.lag == 0]),
                                ("no delay missing", [r for r in valid if r.lag == 0 and not r.current]),
                                ("fight intent", [r for r in valid if r.kind == "fight"]),
                                ("fight intent missing", [r for r in valid if r.kind == "fight" and not r.current]),
                                ("no finalist", [r for r in valid if not r.eligible]),
                                ("no current with finalist", [r for r in valid if not r.current and r.eligible]),
                                ("move", [r for r in valid if r.chosen >= 0])):
            if not selected:
                continue
            trips = [r.extra() for r in selected if r.has() and r.chosen >= 0]
            counts = [sum(f(r) for r in selected) for f in
                      (lambda r: bool(r.houses), lambda r: bool(r.passes), lambda r: r.has(("fight",)),
                       lambda r: r.has(("watch",)), Scan.has)]
            print(label, len(selected), "near / pass / fight / watch / either",
                  *(f"{n} ({n*100/len(selected):.2f}%)" for n in counts), "extra", len(trips), quartiles(trips),
                  "distance", quartiles([min(p[1] for p in r.passes if p[0]) for r in selected if r.has()]))
        travel([s for s in valid if not s.current])
        if name == "fire":
            travel([s for s in valid if s.kind == "fight" and not s.current])
        for subset in (valid, [s for s in valid if not s.current]):
            print("unobstructed positive", sum(any(p[0] and not any(p[2:5]) for p in s.passes) for s in subset))
        extra = [s for s in valid if s.supplement]
        for subset in (extra, [s for s in extra if not s.current]):
            print("before cheap selection", len(subset), "pass", sum(bool(s.passes or s.discarded) for s in subset),
                  "returned yes", sum(s.has() for s in subset), "all yes",
                  sum(any(p[0] for p in s.passes + s.discarded) for s in subset),
                  "direct", sum(any(p[0] == "fight" for p in s.passes + s.discarded) for s in subset),
                  "watch", sum(any(p[0] == "watch" for p in s.passes + s.discarded) for s in subset),
                  "discarded", Counter(p[0] for s in subset for p in s.discarded),
                  "enclosed", sum(h[4] for s in subset for h in s.houses))
        buildings = [h for s in valid for h in s.houses]
        print("houses", len(buildings), "no samples", sum(not h[0] for h in buildings),
              "roof", sum(h[2] for h in buildings), "roof & unclear", sum(h[3] for h in buildings))
        print("samples", Counter(p for h in buildings for p in h[0]))
        passed = [p for s in valid for p in s.passes]
        for label, spots in (("places", passed), ("positive", [p for p in passed if p[0]])):
            print(label, len(spots), Counter(p[0] for p in spots),
                  "roof / step / blocked / tip", *(sum(p[i] for p in spots) for i in range(2, 6)))


def panel(root, arm):
    keys, builds, digest = {}, set(), sha256()
    fps, ratio = [], []
    for path in sorted((root / arm).glob("*.rpt")):
        raw = path.read_bytes()
        digest.update(raw)
        lines = raw.decode(errors="replace").splitlines()
        mod, key = fixture(lines, arm)
        require(key not in keys, "duplicate slot")
        builds.add(mod)
        bench, = [dict(re.findall(r'(\w+)=([^\s"]+)', line)) for line in lines if "[BCOMBAT_BENCH]" in line]
        fps.append(float(bench["fpsMean"]))
        ratio.append(float(bench["simWall"]))
        rows, pending = scans(lines, arm)
        actions = [record(line, "BC_ACT") for line in lines if '[BC_ACT] ["OPEN"' in line]
        scored = Counter(a[5] for a in actions if a[5] in ("hit", "incoming fire") and a[6] != "na")
        picks = Counter(r.trigger for r in rows if r.trigger in ("hit", "incoming fire") and r.chosen >= 0)
        require(not pending, "observer queue incomplete at the end of the fight")
        require(scored == picks, "move count disagrees with ordinary action records")
        print(key, len(rows), "pending", pending, "by intent", Counter(r.kind for r in rows))
        if arm == "base":
            for halt in (True, False):
                missing = [r for r in rows if (r.kind == "halt") == halt and r.examined and not r.current]
                print("halt" if halt else "fire", "additional", sum(r.has() for r in missing), "/", len(missing))
        keys[key] = rows
    slots = (1, 3) if arm == "all" else (1, 3, 4, 6)
    require(set(keys) == {(t, s) for t in ORIGINS for s in slots}, f"incomplete {arm}")
    require(len(builds) == 1, "missing or mixed builds")
    print(arm, *builds, digest.hexdigest(), "fps", min(fps), max(fps), "clock", min(ratio), max(ratio))
    all_rows = [row for rows in keys.values() for row in rows]
    costs = [row.ms for row in all_rows]
    print("with a destination", Counter((r.kind, r.known) for r in all_rows if r.chosen >= 0))
    print("lags", Counter(row.lag for row in all_rows), "over 100 ms", sum(v > 100 for v in costs),
          "ms mean / p95 / max", mean(costs),
          quantiles(costs, n=20, method="inclusive")[-1], max(costs))
    if arm == "base":
        for town in ORIGINS:
            for halt in (True, False):
                selected = [r for (site, _), rows in keys.items() if site == town for r in rows
                            if (r.kind == "halt") == halt and r.examined and not r.current]
                print(town, "halt" if halt else "fire", "additional", sum(r.has() for r in selected), "/", len(selected))
    (report_edges if arm == "all" else report_houses)(all_rows)
    return builds.pop()


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("saved", type=Path)
    parser.add_argument("samples", type=Path)
    args = parser.parse_args()
    require(len({old_panel(args.saved), panel(args.samples, "all"), panel(args.samples, "base")}) == 1,
            "addon changed between measurements")
