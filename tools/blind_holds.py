#!/usr/bin/env python3
"""Reads the looks at cover holds from action records of level 2: what a holder without a view could do, and what refused it.

  python3 tools/run_tests.py ab --base . --head . -k bench_teamfight --scenario broken_ground_24v24,village_24v24 \\
      --action-records both --action-trace ...
  python3 tools/blind_holds.py .hemttout/test/ab/<run_id> [more runs]   # or saved logs
  python3 tools/blind_holds.py <run> --side head                        # one side of a run whose sides differ

The lines are HOLD and HTRY of addons/main/lib/action.sqf, written by addons/main/lib/blind_hold.sqf at every look the mod
takes at a begun hold (docs/plans/blind_hold_return.md). A look is blind when the holder has had no enemy in view within
the last second. "The threat" is the one his hold is against, or the nearest his squad knows where it has lost that one.

A soldier is looked at about every three seconds, so looks are no independent events. Counts are given as looks and, where
it matters, as holds. Standard library only.
"""

from __future__ import annotations

import argparse
import sys
from collections import Counter, defaultdict
from pathlib import Path
from statistics import mean
from typing import Any, Callable, Iterable, Sequence

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import action_records  # noqa: E402

VIEW = 0.5
# Rules of a rise that ask when the soldier himself had contact or whom he takes for the nearest enemy. A squad's sight
# time would answer them.
KNOWLEDGE = {"no enemy near", "never had contact", "contact too old", "not his own sight", "sight too old", "error", "place refused"}
# Rules that pass by themselves within seconds.
PASSING = {"fired lately", "shot at lately", "task ended lately", "tried lately", "task running", "pressure", "moving", "leaning",
           "friend in the line", "grenade"}

# Rules about the one enemy the mod weighs today, and its own pause between two actions. A comparison that weighed the enemy
# his spot can show, at the end of a hold, would not ask them. Pressure, a round come in lately, orders and locks stay.
TODAYS_WAY = {"another target", "target ignored", "muzzle clear", "distance", "looked already", "fired lately", "task ended lately", "tried lately"}


class Hold:
    """The looks at one hold of one soldier, the last of them its end if the log holds one."""

    def __init__(self, scene: str, mission: str) -> None:
        self.scene, self.mission = scene, mission
        self.looks: list[dict[str, Any]] = []
        self.tries: list[dict[str, Any]] = []

    @property
    def ending(self) -> str:
        return self.looks[-1]["moment"]


def is_blind(look: dict[str, Any]) -> bool:
    return not 0 <= look["body"]["sinceView"] <= 1


def within(value: Any, limit: float) -> bool:
    return isinstance(value, (int, float)) and 0 <= value < limit


def offers(look: dict[str, Any], height: str = "place") -> set[str]:
    """What his spot would show of the enemy's place, whatever the rules say: "rise", "edge"."""
    found = set()
    poses, step = look["rise"][height], look["edge"][height]
    if isinstance(poses, list) and poses:
        found.add("rise")
    if isinstance(step, (int, float)) and step > 0:
        found.add("edge")
    return found


def holds_of(looks: Iterable[tuple[str, dict[str, Any]]], scene: str, mission: str) -> list[Hold]:
    """Splits one machine's lines into holds: a soldier's looks up to the one that names an ending."""
    done: list[Hold] = []
    open_: dict[str, Hold] = {}
    for kind, line in looks:
        if kind == "PEEK":
            continue
        soldier = line["soldier"]
        if kind == "HTRY":
            # The comparison belongs to the look just before it, also when that look ended the hold. It is made in the same
            # sweep, which can take some frames.
            hold = open_.get(soldier) or next((h for h in reversed(done) if h.looks[-1]["soldier"] == soldier), None)
            if hold is not None and 0 <= line["time"] - hold.looks[-1]["time"] < 1:
                hold.tries.append(line)
                line["look"] = hold.looks[-1]
                if line["actual"] not in ("", "resume") and hold.ending:
                    # An ending put off by what the comparison chose.
                    hold.looks[-1]["moment"], hold.looks[-1]["put off"] = "", hold.ending
                    if soldier not in open_:
                        done.remove(hold)
                        open_[soldier] = hold
            continue
        hold = open_.get(soldier)
        if hold is None:
            last = next((h for h in reversed(done) if h.looks[-1]["soldier"] == soldier), None)
            if last is not None and last.looks[-1]["time"] == line["time"]:
                continue  # asked twice in one moment: the ending was put off, then stood
            hold = open_[soldier] = Hold(scene, mission)
        elif hold.looks and hold.looks[-1]["time"] == line["time"]:
            hold.looks[-1] = line
        elif hold.looks and line["time"] - hold.looks[-1]["time"] > 15:
            done.append(hold)
            hold = open_[soldier] = Hold(scene, mission)
        if not hold.looks or hold.looks[-1] is not line:
            hold.looks.append(line)
        if line["moment"]:
            done.append(open_.pop(soldier))
    return done + list(open_.values())


def load(paths: Sequence[Path], side: str = "both") -> list[Hold]:
    holds: list[Hold] = []
    for path in paths:
        logs = sorted(path.glob("*-s*.log")) if path.is_dir() else [path]
        for log in logs:
            if path.is_dir() and side != "both" and not log.name.startswith(side):
                continue
            for stretch in action_records.parse_log(log)["stretches"]:
                if stretch.level > 1:
                    # The two orientations of a fight are one scene.
                    scene = stretch.label[:-2] if stretch.label[-2:] in ("_w", "_e") else stretch.label
                    holds += holds_of(stretch.looks, scene, f"{path.name}/{log.stem}/{stretch.start}")
    return holds


def share(part: int, whole: int) -> str:
    return f"{part} ({100 * part / whole:.0f}%)" if whole else "0"


def ranked(counter: Counter, whole: int, limit: int = 12) -> list[str]:
    return [f"  - {name}: {share(count, whole)}" for name, count in counter.most_common(limit)]


def describe(looks: list[dict[str, Any]], title: str) -> list[str]:
    """One group of blind looks: what the squad knows, what the spot shows, what refuses."""
    total = len(looks)
    lines = ["", f"### {title}: {total}", ""]
    if not total:
        return lines
    enemy = [look["enemy"] for look in looks]
    lines += [
        "- Sight time under 10 s: " + ", ".join([
            f"his own {share(sum(within(e['ownSeen'], 10) for e in enemy), total)}",
            f"his squad's {share(sum(within(e['squadSeen'], 10) for e in enemy), total)}",
            f"a view in his squad {share(sum(within(e['squadView'], 10) for e in enemy), total)}"]),
        "- Under 30 s: " + ", ".join([
            f"his own {share(sum(within(e['ownSeen'], 30) for e in enemy), total)}",
            f"his squad's {share(sum(within(e['squadSeen'], 30) for e in enemy), total)}",
            f"a view in his squad {share(sum(within(e['squadView'], 30) for e in enemy), total)}"]),
        *([f"- Sight time of any enemy in his squad under 10 s: {share(sum(within(look['others']['freshest'], 10) for look in looks), total)}"]
          if "freshest" in looks[0]["others"] else []),
        "- Of the up to eight enemies his squad had contact with last, at least one: " + ", ".join(
            f"{words} {share(sum(look['others'][name] > 0 for look in looks), total)}"
            for name, words in (("inView", "in his view"), ("byRise", "to be seen by a rise"), ("byEdge", "from the edge")))
        + f". Any of the three: {share(sum(look['others']['inView'] + look['others']['byRise'] + look['others']['byEdge'] > 0 for look in looks), total)}",
    ]
    placed = [look for look in looks if look["enemy"]["accepted"] == 1]
    in_view = [look for look in placed if look["view"]["place"] > VIEW]
    low_view = [look for look in placed if look["view"]["kneeling"] > VIEW]
    lines += [f"- The threat's place accepted: {share(len(placed), total)}. In his view already: {share(len(in_view), total)}, "
              f"a kneeling man there {share(len(low_view), total)}"]
    for height, words in (("place", "the place at 1.5 m"), ("kneeling", "a kneeling man there")):
        rest = [look for look in placed if look["view"][height] <= VIEW]
        found = Counter("+".join(sorted(offers(look, height))) or "neither" for look in rest)
        lines.append(f"- Out of view, his spot would show {words} by: " + ", ".join(
            f"{name} {share(found[name], total)}" for name in ("rise", "edge", "edge+rise", "neither")))
    for option, key in (("rise", "byRise"), ("step to the edge", "byEdge")):
        able = [look for look in looks if look["others"][key] > 0]
        if not able:
            continue
        refused = [look["rise"]["refused"] + (look["edge"]["refused"] if key == "byEdge" else []) for look in able]
        first = Counter(names[0] if names else "none of them" for names in refused)
        every = Counter(name for names in refused for name in names)
        left = [[name for name in names if name not in KNOWLEDGE] for names in refused]
        lines += ["", f"A {option} would show him one of those enemies' places in {len(able)} looks. The first rule that refuses it, in the mod's order:",
                  *ranked(first, len(able)),
                  "", "- Every rule that refuses it: " + ", ".join(f"{n} {share(c, len(able))}" for n, c in every.most_common(16)),
                  f"- Refused by what he himself knows and by nothing else: {share(sum(bool(names) and not rest for names, rest in zip(refused, left)), len(able))}",
                  f"- Refused by rules that pass in seconds, or by those and what he knows: {share(sum(bool(rest) and all(n in PASSING for n in rest) for rest in left), len(able))}",
                  f"- Refused by a rule that stands: {share(sum(any(n not in PASSING for n in rest) for rest in left), len(able))}"]
    return lines


def report(holds: Sequence[Hold]) -> str:
    out = ["# Holds without a view", ""]
    scenes: dict[str, list[Hold]] = defaultdict(list)
    for hold in holds:
        scenes[hold.scene].append(hold)
    if not holds:
        return "no looks at holds in these logs: they need `ab --action-records both --action-trace`\n"
    for scene, mine in sorted(scenes.items()):
        missions = {hold.mission for hold in mine}
        looks = [look for hold in mine for look in hold.looks]
        blind = [look for look in looks if is_blind(look)]
        fully = [hold for hold in mine if all(is_blind(look) for look in hold.looks)]
        out += [f"## {scene}: {len(missions)} missions, {len(mine)} holds, {len(looks)} looks", "",
                f"- Blind looks: {share(len(blind), len(looks))}. Holds blind at every look: {share(len(fully), len(mine))}. "
                f"A mission has {mean(sum(h.mission == m for h in mine) for m in missions):.0f} holds",
                f"- On a route (a waypoint not reached): {share(sum(look['policy']['waypointless'] == 0 for look in blind), len(blind))} of blind looks. "
                f"Halt holds: {share(sum(look['policy']['halt'] == 1 for look in blind), len(blind))}"]
        for title, chosen in (("Endings", mine), ("Endings of holds blind at every look", fully)):
            out += [f"- {title}:", *ranked(Counter(hold.ending or "(still held, or put away between looks)" for hold in chosen), len(chosen), 9)]
        def with_rise(waived: set[str] | None) -> str:
            kept = [hold for hold in mine if any(
                is_blind(look) and look["others"]["byRise"] > 0 and (waived is None or not set(look["rise"]["refused"]) - waived) for look in hold.looks)]
            return f"{share(len(kept), len(mine))}, {len(kept) / len(missions):.1f} a mission"
        out += [f"- Holds in which a rise at a blind look would have shown an enemy's place: {with_rise(None)}. "
                f"With no rule but his own knowledge against it: {with_rise(KNOWLEDGE)}. "
                f"With today's choice of enemy and the pause between actions set aside as well: {with_rise(KNOWLEDGE | TODAYS_WAY)}"]
        out += describe(blind, "All blind looks")
        lost = [look for look in blind if look["moment"] == "threat lost"]
        out += describe(lost, "Blind looks that end the hold as \"threat lost\"")
        out += describe([look for look in blind if look["moment"] == "max hold reached"], "Blind looks that end it at its longest time")
        out += describe([look for look in blind if look["policy"]["waypointless"] == 1], "Blind looks in squads without a waypoint")

        tries = [line for hold in mine for line in hold.tries]
        asked = [line for line in tries if is_blind(line["look"])]
        out += ["", f"### Comparisons made at blind looks: {len(asked)}, {share(len(asked), len(blind))} of them", "",
                "- Winner and what came of it:", *ranked(Counter(f"{line['winner']} → {line['actual'] or 'nothing'}" for line in asked), len(asked), 10)]
        gaps = [look["enemy"]["squadSeen"] - look["enemy"]["listAge"] for look in looks if look["enemy"]["squadSeen"] >= 0]
        if gaps:
            close = sum(0.9 <= gap <= 1.1 for gap in gaps)
            out += [f"- The engine's own list age is the squad's youngest sight time less 1 s (within 0.1 s) in {share(close, len(gaps))} of looks", ""]
    return "\n".join(out) + "\n"


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("paths", nargs="+", type=Path)
    parser.add_argument("--side", choices=["both", "base", "head"], default="both", help="Which side of a run to count.")
    args = parser.parse_args(argv)
    try:
        print(report(load(args.paths, args.side)), end="")
    except (ValueError, OSError) as error:
        print(f"blind_holds: REFUSED: {error}", file=sys.stderr)
        return 2
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
