"""Looks down a lane in the Altis fights of ../town_corners, one build against another, Dev: Body on in both.

    town_looks.py fight --build REF --slots 1 3 4 6 --out DIR
    town_looks.py read BASE_DIR WATCH_DIR
"""
import argparse
from collections import Counter, defaultdict
import json
from math import sqrt
from pathlib import Path
from statistics import mean, stdev
import sys

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))
from town_lanes import load, share  # noqa: E402

AFTER = 5
CORNER = ("wait", "seat", "hold", "out", "look", "fire", "back", "fix")
OUT = ("out", "look", "fire", "back", "fix")
FIGURES = ("aAlive", "dAlive", "aFwdM", "aSustStp", "covHold", "fpsMean")
T11 = 2.201


def fight():
    parser = argparse.ArgumentParser(add_help=False)
    parser.add_argument("--build", required=True)
    args, rest = parser.parse_known_args(sys.argv[2:])
    town = load("run")
    observer, mission = town.observer, town.fight
    town.REF = town.subprocess.check_output(["git", "rev-parse", args.build], text=True, cwd=HERE).strip()
    town.observer = lambda *a: observer(*a) + b"\n" + (HERE / "town_looks.sqf").read_bytes()
    town.fight = lambda place, slot, arm=None: b"bcombat_dev_body = true;\n" + mission(place, slot, arm)
    sys.argv = [sys.argv[0], "fight", *rest]
    return town.main()


def read_fight(path):
    lines = path.read_text(errors="replace").splitlines()
    meta = json.loads(lines[0])
    if not meta["ok"]:
        raise ValueError(f"{path}: failed")
    data = defaultdict(list)
    figures = {}
    for line in lines:
        for tag in ("[WK] ", "[TC] "):
            if tag in line:
                record = json.loads(line.split(tag, 1)[1])
                data[tag[1:3], record[0]].append(record[1:])
        if "[BCOMBAT_BENCH]" in line:
            figures = {k: v for k, _, v in (w.partition("=") for w in line.replace('"', " ").split()) if v}
    (_, start), = data["WK", "done"]
    f = dict(name=path.stem, meta=meta, figures=figures, start=float(start), data=data)
    # Contact seconds and what the routine did in them.
    f["seconds"] = Counter()
    f["at"] = {}
    for sec, who, sight, incoming, moving, screen, hold, state, *_ in data["TC", "second"]:
        contact = sight or incoming
        f["at"][who, sec] = (bool(hold), state)
        f["seconds"]["contact"] += contact
        if contact and hold:
            f["seconds"]["held"] += 1
            if state in CORNER:
                f["seconds"][state] += 1
    # The turns: from the word to come out until he is home again, or the routine lets go.
    ends = {r[0]: r for r in data["WK", "end"]}
    by = defaultdict(list)
    for r in data["WK", "state"]:
        by[r[0]].append(r)
    f["turns"], f["records"] = [], []
    for ident, rows in by.items():
        end = ends.get(ident)
        stop = float(end[2]) if end else f["start"] + 150
        states = [r[4] for r in rows]
        f["records"].append(dict(who=rows[0][1], offered="watch" in states, seated="hold" in states, waited="wait" in states,
                                 lane=any(r[4] == "watch" and r[5] == "watch" for r in rows), end=end))
        turn = None
        for i, (_, who, at, was, now, kind, why, method, rounds) in enumerate(rows):
            at = float(at)
            if now == "out":
                turn = dict(who=who, start=at, method=method, lane=kind == "watch", looked=False, met=False, rounds=0, why="", end=stop)
                f["turns"].append(turn)
            elif turn:
                turn["rounds"] = max(turn["rounds"], rounds) if was in OUT else turn["rounds"]
                if now == "look":
                    turn["looked"] = True
                    turn["out"] = at
                if was == "look" and now == "fire":
                    turn["met"] = True
                    turn["seen"] = at
                if now in ("back", "fix"):
                    turn["why"] = why
                if now not in OUT:
                    turn["end"] = at
                    turn = None
        if turn and end:
            turn["why"] = turn["why"] or end[3]
    f["hurt"] = [(k, int(who), float(at)) for k in ("hit", "killed") for who, at in data["WK", k]]
    return f


def phase(who):
    return (who // 8 + 0.5) / 6


def risk(fights):
    """Hits and deaths of those who looked: in their looks and AFTER seconds, and in the rest of their time in holds."""
    look, rest = Counter(), Counter()
    for f in fights:
        spans = defaultdict(list)
        for t in f["turns"]:
            if t["lane"]:
                spans[t["who"]].append((t["start"], t["end"] + AFTER))
        for who, mine in spans.items():
            mine.sort()
            merged = []
            for a, b in mine:
                if merged and a <= merged[-1][1]:
                    merged[-1][1] = max(b, merged[-1][1])
                else:
                    merged.append([a, b])
            dead = min((at for k, w, at in f["hurt"] if k == "killed" and w == who), default=1e9)
            look["seconds"] += sum(max(0, min(b, dead, f["start"] + 150) - a) for a, b in merged)
            inside = lambda at: any(a <= at <= b for a, b in merged)  # noqa: E731
            held = [f["start"] + sec + phase(who) for (w, sec), (hold, _) in f["at"].items() if w == who and hold]
            rest["seconds"] += sum(not inside(at) for at in held)
            for kind, w, at in f["hurt"]:
                if w != who:
                    continue
                if inside(at):
                    look[kind] += 1
                elif any(abs(at - h) <= 0.6 for h in held):
                    rest[kind] += 1
    return look, rest


def summary(fights, name):
    seconds = sum((f["seconds"] for f in fights), Counter())
    turns = [t for f in fights for t in f["turns"]]
    records = [r for f in fights for r in f["records"]]
    contact = seconds["contact"]
    print(f"\n## {name}: {len(fights)} fights, contact {contact}, in holds {share(seconds['held'], contact)}")
    corner = sum(seconds[s] for s in CORNER)
    print("Corner states", share(corner, contact), {s: seconds[s] for s in CORNER}, "of contact, out", share(sum(seconds[s] for s in OUT), contact))
    per = [100 * sum(f["seconds"][s] for s in CORNER) / f["seconds"]["contact"] for f in fights]
    print(f"  by fight {min(per):.2f} to {max(per):.2f}%, mean {mean(per):.2f}")
    print("Records", len(records), "offered", sum(r["offered"] for r in records), "chose to go", sum(r["waited"] for r in records),
          "seated", sum(r["seated"] for r in records), "| lanes offered", sum(r["lane"] for r in records),
          "seated", sum(r["lane"] and r["seated"] for r in records))
    fighting = [t for t in turns if not t["lane"]]
    print("Fighting turns", len(fighting), "fired", sum(t["rounds"] > 0 for t in fighting))
    looks = [t for t in turns if t["lane"]]
    out = [t for t in looks if t["looked"]]
    met = [t for t in out if t["met"]]
    print("Turns to a lane", len(looks), "that got out", len(out), "a fight", [sum(t["lane"] and t["looked"] for t in f["turns"]) for f in fights],
          "by lean", sum(t["method"] == "lean" for t in out))
    print("  showed or fired", share(len(met), len(out)), "a round after it", sum(t["rounds"] > 0 for t in met), "nothing", sum(t["rounds"] == 0 for t in met))
    print("  why back, met", Counter(t["why"] for t in met), "not", Counter(t["why"] for t in looks if not t["met"]))
    print("  after a met look, further fighting turns in the same hold:",
          sum(any(u["who"] == t["who"] and not u["lane"] and 0 < u["start"] - t["end"] < 40 for u in f["turns"]) for f in fights for t in f["turns"] if t["met"]))
    lost = Counter()
    last = Counter()
    for r in records:
        if r["offered"] and not r["seated"] and r["end"]:
            last[r["end"][3]] += 1
            for why, n in r["end"][-1]:
                lost[why] += n
    print("  offered, never seated: ended by", dict(last.most_common(8)))
    print("    kept from it, times asked", dict(lost.most_common(12)))
    print("  whom he met, [nobody named, metres, degrees off the lane, seconds since the squad saw him]:",
          [r[3:] for f in fights for r in f["data"]["WK", "met"]])
    look, rest = risk(fights)
    if look["seconds"]:
        for label, c in (("in looks and 5 s after", look), ("same men, other time in holds", rest)):
            print(f"  {label}: {c['seconds']:.0f} s, hits {c['hit']}, deaths {c['killed']}, hits a minute {60 * c['hit'] / c['seconds']:.2f}")
        print(f"  hits expected in looks at the other rate: {rest['hit'] * look['seconds'] / max(1, rest['seconds']):.1f}")


def read(base_dir, watch_dir):
    arms = [[read_fight(p) for p in sorted(Path(d).glob("*.rpt"))] for d in (base_dir, watch_dir)]
    for fights, name in zip(arms, ("master", "with the look")):
        summary(fights, name)
    index = [{f["name"]: f for f in fights} for fights in arms]
    names = sorted(set(index[0]) & set(index[1]))
    print(f"\n| Figure | master | with the look | Difference, {len(names)} pairs, 95% | Smallest, largest |")
    print("| --- | ---: | ---: | ---: | ---: |")
    rows = {k: lambda f, k=k: float(f["figures"][k]) for k in FIGURES}
    rows["hits a fight"] = lambda f: sum(h[0] == "hit" for h in f["hurt"])
    rows["corner states, % of contact"] = lambda f: 100 * sum(f["seconds"][s] for s in CORNER) / f["seconds"]["contact"]
    rows["fighting turns fired"] = lambda f: sum(t["rounds"] > 0 and not t["lane"] for t in f["turns"])
    rows["turns fired, looks included"] = lambda f: sum(t["rounds"] > 0 for t in f["turns"])
    for label, get in rows.items():
        x, y = ([get(i[n]) for n in names] for i in index)
        d = [b - a for a, b in zip(x, y)]
        half = T11 * stdev(d) / sqrt(len(d)) if len(d) == 12 else float("nan")
        print(f"| {label} | {mean(x):.3f} | {mean(y):.3f} | {mean(d):+.3f} ± {half:.3f} | {min(d):+.2f}, {max(d):+.2f} |")


if __name__ == "__main__":
    if sys.argv[1:2] == ["fight"]:
        sys.exit(fight())
    if len(sys.argv) != 4 or sys.argv[1] != "read":
        sys.exit(__doc__)
    read(*sys.argv[2:])
