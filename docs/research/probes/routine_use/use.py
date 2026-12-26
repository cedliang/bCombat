"""How often soldiers in cover fight from a corner and look on a squad mate's word, and what stops the others.

    python3 -I docs/research/probes/routine_use/use.py .hemttout/test/ab/<run> [...] [--side head]

Reads the server logs of teamfight or ambush runs made with `--action-records both --action-trace`. One row for each stage, a fight, by
scene. Standard library only.

A hold is one HOLD sequence of blind_holds.py: the looks the mod takes at a cover that a soldier has reached and holds. How far it got
with a corner is the mod's own word, one "corner hold" count for each hold, written when the routine lets go of it.
"""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
import re
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[4] / "tools"))
import action_records  # noqa: E402
import blind_holds  # noqa: E402

LINE = re.compile(r'"?\[(BTF_META|BTF_EVT|BTF_ROSTER)\] (\[.*\])')
STAGES = ("not looked", "no corner", "not seated", "no turn", "turns")
FLIGHT = 1.0  # seconds a round may still be on its way when the turn is over


def is_number(value):
    return isinstance(value, (int, float))


def observed(path):
    """The observer's words on one log: net id -> number of a soldier, and the shots and hits of each."""
    who, shots, hits, fights = {}, defaultdict(list), defaultdict(list), 0
    for line in path.read_text(errors="replace").splitlines():
        found = LINE.search(line)
        if not found:
            continue
        row = json.loads(found[2].replace('""', '"'))
        if found[1] == "BTF_META":
            fights += 1
        elif found[1] == "BTF_ROSTER":
            who.update({man[6]: man[0] for man in row if len(man) > 6})
        elif row[1] == "shot":
            shots[row[2]].append(row[0])
        elif row[1] == "hit":
            hits[row[2]].append((row[0], row[3]))
    return who, shots, hits, fights


def scene_of(label):
    return label[:-2] if label[-2:] in ("_w", "_e") else label


def corner_steps(stretch, holds):
    """What became of the corner in each hold that set out for one: "seat" asked for, "sat" down there, "turn" begun."""
    of_man, steps = defaultdict(list), defaultdict(set)
    for hold in sorted(holds, key=lambda hold: hold.looks[0]["time"]):
        of_man[hold.looks[0]["soldier"]].append(hold)
    for act in stretch.actions.values():
        trigger = act["open"]["trigger"]
        if trigger not in ("corner seat", "corner turn"):
            continue
        # The first look comes up to a sweep after the hold has begun.
        begun = [hold for hold in of_man[act["open"]["soldier"]] if hold.looks[0]["time"] - 4 <= act["open"]["time"]]
        if not begun:
            continue
        done = steps[id(begun[-1])]
        done.add(trigger.split()[1])
        if trigger == "corner seat" and act["close"]["result"] == "arrived":
            done.add("sat")
    return steps.values()


def read(paths, side):
    scenes = defaultdict(lambda: defaultdict(Counter))
    totals = defaultdict(Counter)
    for path in paths:
        for log in sorted(path.glob(f"{side}-s*.log")) if path.is_dir() else [path]:
            who, _shots, hits, _ = observed(log)
            for stretch in action_records.parse_log(log)["stretches"]:
                scene = scene_of(stretch.label)
                sums, why = totals[scene], scenes[scene]
                sums["fights"] += 1
                for (action, trigger, answer, winner), (count, *_rest) in stretch.wins.items():
                    if trigger == "corner hold":
                        sums["records"] += count
                        sums["stage " + answer] += count
                        why[answer][winner] += count
                    elif trigger == "corner turn" and answer == "not looked":
                        why["turn put off"][winner] += count
                    elif trigger == "corner seat" and answer in ("not looked", "lost"):
                        why["seat put off"][winner or "wait"] += count
                holds = blind_holds.holds_of(stretch.looks, scene, log.stem) if stretch.level > 1 else []
                sums["holds"] += len(holds)
                for steps in corner_steps(stretch, holds):
                    for step in steps:
                        sums["hold " + step] += 1
                for hold in holds:
                    looks = hold.looks
                    blind = [blind_holds.is_blind(look) for look in looks]
                    sums["blind holds"] += all(blind)
                    # A look speaks for the time until the next one. The last has none.
                    for now, then, dark in zip(looks, looks[1:], blind):
                        sums["seconds"] += then["time"] - now["time"]
                        sums["blind seconds"] += (then["time"] - now["time"]) * dark
                    for tried in hold.tries:
                        offered = {option[0] for option in tried["options"]}
                        ordinary = offered & {"Up", "Middle", "LeanL", "LeanR", "edge"}
                        sums["ordinary opening offered"] += bool(ordinary)
                        sums["ordinary opening, waited"] += bool(ordinary) and tried["winner"] == "stay"
                for act in stretch.actions.values() if isinstance(stretch.actions, dict) else stretch.actions:
                    if act["open"]["trigger"] != "corner turn":
                        continue
                    sums["turns"] += 1
                    result = act["close"]["result"]
                    sums["turns out"] += result == "up"
                    said = re.search(r"^(.*), (\d+) rounds$", str(act["close"]["reason"]))
                    rounds = int(said[2]) if said else 0
                    sums["turns fired"] += rounds > 0
                    sums["rounds"] += rounds
                    if not rounds:
                        why["turn without a round"][said[1] if said else str(act["close"]["reason"])] += 1
                    man = who.get(act["open"]["soldier"])
                    if man is not None:
                        sums["hits"] += sum(1 for at, _row in hits[man] if act["open"]["time"] < at <= act["close"]["time"] + FLIGHT)
                for kind, look in stretch.looks:
                    if kind != "PEEK":
                        continue
                    on = "report" if look["report"] else "own"
                    sums[f"looks {on}"] += 1
                    for step, name in (("reached", "up"), ("seen", "seen"), ("round", "round")):
                        sums[f"looks {on} {name}"] += is_number(look["steps"][step])
                    if on == "report" and not is_number(look["steps"]["seen"]):
                        why["look without a sighting"][look["why"]] += 1
                    if on == "report" and is_number(look["steps"]["seen"]) and not is_number(look["steps"]["round"]):
                        why["sighting without a round"][look["why"]] += 1
    return totals, scenes


def show(totals, scenes):
    names = sorted(name for name in totals if totals[name]["records"] or totals[name]["holds"])  # not the end of a log, which has no scene
    print("| A fight | " + " | ".join(f"{name}, {totals[name]['fights']}" for name in names) + " |")
    print("| --- |" + " ---: |" * len(names))

    def row(words, value):
        print(f"| {words} | " + " | ".join(value(totals[name]) for name in names) + " |")

    def each(key, of=None):
        def text(sums):
            part = sums[key] / max(sums["fights"], 1)
            return f"{part:.1f}" + (f" ({100 * sums[key] / sums[of]:.0f}%)" if of and sums[of] else "")
        return text

    def reached(first):
        """Holds that got at least so far."""
        def text(sums):
            got = sum(sums["stage " + stage] for stage in STAGES[STAGES.index(first):])
            before = sum(sums["stage " + stage] for stage in STAGES[max(STAGES.index(first) - 1, 0):])
            return f"{got / max(sums['fights'], 1):.1f}" + (f" ({100 * got / before:.0f}%)" if before else "")
        return text

    row("Cover holds the mod looked at", each("holds"))
    row("Holds the routine was asked about", each("records"))
    row("… looked for a corner", reached("no corner"))
    row("… a corner offered", reached("not seated"))
    row("… set out for it", reached("no turn"))
    row("… finished a turn", reached("turns"))
    row("Holds that set out for a corner, those still open at the end too", each("hold seat"))
    row("… sat down there", each("hold sat", "hold seat"))
    row("… began a turn", each("hold turn", "hold sat"))
    row("Turns", each("turns"))
    row("Turns that came out", each("turns out", "turns"))
    row("Turns that fired", each("turns fired", "turns"))
    row("Rounds from turns", each("rounds"))
    row("Hits from turns", each("hits"))
    row("Looks on a report", each("looks report"))
    row("… he came up", each("looks report up", "looks report"))
    row("… he saw the enemy himself", each("looks report seen", "looks report"))
    row("… a round", each("looks report round", "looks report"))
    row("Looks on his own sighting", each("looks own"))
    row("… a round", each("looks own round", "looks own"))
    row("Holds blind at every look", each("blind holds", "holds"))
    row("Seconds of holds", each("seconds"))
    row("… blind", each("blind seconds", "seconds"))
    row("Comparisons with an ordinary opening", each("ordinary opening offered"))
    row("… in which waiting won", each("ordinary opening, waited", "ordinary opening offered"))
    for title, stage in (("Not looked for a corner", "not looked"), ("Looked, none found", "no corner"), ("Offered, never seated", "not seated"),
                         ("Set out, no turn finished", "no turn"), ("Turns: what ended the routine", "turns"), ("A seat put off (times said)", "seat put off"),
                         ("A turn put off (times said)", "turn put off"), ("Turns without a round", "turn without a round"),
                         ("Looks on a report without a sighting", "look without a sighting"), ("Sighting without a round", "sighting without a round")):
        print(f"\n**{title}**\n")
        for name in names:
            tally = scenes[name][stage]
            total = sum(tally.values())
            print(f"- {name}, {total}: " + ", ".join(f"{word or 'none'} {100 * count / total:.0f}%" for word, count in tally.most_common(8)))


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("runs", nargs="+", type=Path)
    parser.add_argument("--side", default="head", choices=("base", "head"))
    options = parser.parse_args()
    show(*read(options.runs, options.side))


if __name__ == "__main__":
    main()
