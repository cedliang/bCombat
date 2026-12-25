"""Read the [FO] lines of run.py.

    python3 -I read.py RUN_DIR [RUN_DIR ...]

The unit is the mission. Counts are means a fight. Differences between two kinds of fire task are taken inside a mission.
"""
from collections import Counter, defaultdict
import json
from pathlib import Path
import re
import statistics as st
import sys

LINE = re.compile(r"\[FO\] (\[.*\])\s*\"?\s*$")
NAMES = ("scene begun soldier leads own order cls opening priority suppression mgun wouldAt wouldKind wouldClass takenAt taken "
         "lasted shotsTask shots10 shots20 leftAt movedAt moved20 alive20 damage20").split()
TEXT = {"scene", "soldier", "order", "cls", "wouldKind", "wouldClass", "taken"}
STALE = "waypoint past"


def load(dirs):
    missions = []
    for run in dirs:
        for log in sorted(Path(run).glob("*-s*.log")):
            tasks, spells = [], []
            for raw in log.open(errors="replace"):
                m = LINE.search(raw)
                if not m:
                    continue
                kind, values = json.loads(m[1])
                if kind == "TASK":
                    tasks.append({k: v if k in TEXT or isinstance(v, bool) else float(v) for k, v in zip(NAMES, values)})
                elif kind == "SPELL":
                    spells.append(dict(zip("scene soldier leads cls begun ended why".split(), values)))
            if tasks:
                missions.append({"scene": tasks[0]["scene"], "tasks": tasks, "spells": spells, "log": f"{Path(run).name}/{log.name}"})
    return missions


def per(missions, test):
    counts = [sum(1 for t in m["tasks"] if test(t)) for m in missions]
    return st.mean(counts), min(counts), max(counts), sum(counts)


def main():
    missions = load(sys.argv[1:])
    print(f"{len(missions)} fights\n")
    own = lambda t: t["own"]
    kind = lambda t: f"{t['order']} {t['cls']}".strip()
    rows = [("fire tasks", lambda t: True), ("begun under bCombat's own cover stop", own),
            ("  an order on record", lambda t: own(t) and t["order"]),
            ("  a waypoint no longer current", lambda t: own(t) and kind(t) == STALE),
            ("    a pause refused for it", lambda t: own(t) and t["wouldClass"] == STALE),
            ("  a pause refused for any order", lambda t: own(t) and t["wouldKind"])]
    for name, test in rows:
        mean, low, high, total = per(missions, test)
        print(f"{name:<44}{mean:7.1f} a fight ({low} to {high}), {total} in all")
    print("\nby scene: own-stop tasks, waypoint past, pause refused")
    for scene in sorted({m["scene"] for m in missions}):
        some = [m for m in missions if m["scene"] == scene]
        print(f"  {scene:<32}{len(some):3} fights " + " ".join(f"{per(some, t)[0]:7.1f}" for t in (rows[1][1], rows[3][1], rows[4][1])))
    print("\norders on record under the own stop:", dict(Counter(kind(t) or "none" for m in missions for t in m["tasks"] if own(t)).most_common()))
    print("pause refused under the own stop, by order:", dict(Counter(t["wouldClass"] for m in missions for t in m["tasks"] if own(t) and t["wouldKind"]).most_common()))
    print("kinds of pause refused:", dict(Counter(t["wouldKind"] for m in missions for t in m["tasks"] if own(t) and t["wouldClass"] == STALE)))
    hit = [t for m in missions for t in m["tasks"] if own(t) and t["wouldClass"] == STALE]
    print("soldiers concerned a fight:", round(st.mean(len({t["soldier"] for t in m["tasks"] if own(t) and t["wouldClass"] == STALE}) for m in missions), 1),
          "· leaders", sum(t["leads"] for t in hit), "of", len(hit))

    for name, test in (("a waypoint past", lambda s: s["cls"] == STALE), ("any order", lambda s: True)):
        spells = [s for m in missions for s in m["spells"] if test(s)]
        if not spells:
            continue
        length = sorted(float(s["ended"]) - float(s["begun"]) for s in spells)
        print(f"\nspells without a pause for {name}: {len(spells)}, {len(spells) / len(missions):.1f} a fight, median {st.median(length):.1f} s, "
              f"middle half {length[len(length) // 4]:.1f} to {length[3 * len(length) // 4]:.1f}, longest {length[-1]:.0f} s; "
              f"{sum(length) / len(missions):.0f} s a fight; ended by {dict(Counter(s['why'] for s in spells).most_common())}")

    # He sees an enemy and would pause: refused for a waypoint behind him, against taken.
    groups = {"any order": lambda t: own(t) and t["wouldKind"] != "", "past": lambda t: own(t) and t["wouldClass"] == STALE,
              "taken": lambda t: own(t) and t["takenAt"] >= 0 and not t["wouldKind"]}
    print("\nunder the own stop, pooled over missions: a pause refused for any order, for a waypoint past, and taken. Then any order − taken inside missions")
    measures = {
        "task lasted, s": lambda t: t["lasted"], "rounds in the task": lambda t: t["shotsTask"],
        "rounds in 10 s": lambda t: t["shots10"] if t["shots10"] >= 0 else None, "rounds in 20 s": lambda t: t["shots20"] if t["alive20"] else None,
        "left the stop within 10 s": lambda t: 0 <= t["leftAt"] <= 10, "left the stop within 20 s": lambda t: t["leftAt"] >= 0,
        "2 m away within 20 s": lambda t: t["movedAt"] >= 0, "alive after 20 s": lambda t: t["alive20"],
        "suppression at the start": lambda t: t["suppression"], "machine gunner": lambda t: t["mgun"],
        "a reaction, not initiative": lambda t: t["priority"] > 1,
    }
    print(" " * 28 + "".join(f"{g:>10}" for g in groups))
    for name, value in measures.items():
        cells = [[float(value(t)) for m in missions for t in m["tasks"] if test(t) and value(t) is not None] for test in groups.values()]
        diffs = []
        for m in missions:
            pair = [[float(value(t)) for t in m["tasks"] if test(t) and value(t) is not None] for test in (groups["any order"], groups["taken"])]
            if all(pair):
                diffs.append(st.mean(pair[0]) - st.mean(pair[1]))
        tail = f"{st.mean(diffs):+.2f} ±{st.stdev(diffs) / len(diffs) ** 0.5:.2f} ({len(diffs)} missions)" if len(diffs) > 1 else ""
        print(f"{name:<28}" + "".join(f"{st.mean(c):10.2f}" if c else f"{'–':>10}" for c in cells) + "   " + tail)
    print("numbers:", {g: sum(1 for m in missions for t in m["tasks"] if test(t)) for g, test in groups.items()},
          "pause taken as:", dict(Counter(t["taken"] for m in missions for t in m["tasks"] if groups["taken"](t))))


if __name__ == "__main__":
    main()
