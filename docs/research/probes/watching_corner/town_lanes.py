"""Count the lanes a remembered sighting gives soldiers in the Altis fights of ../town_corners.

    town_lanes.py fight --slots 1 3 4 6 --out DIR     the town probe's fights with this observer added, memory on
    town_lanes.py read DIR                            the tables
"""
import argparse
from collections import Counter, defaultdict
import importlib.util
import json
from pathlib import Path
import sys

HERE = Path(__file__).resolve().parent
TOWN = HERE.parent / "town_corners"
# The memory is in this build and nothing reads it, so with the switch on its soldiers fight as in v1.30.
REF = "4e73870c"
BINS = ("under 30 s", "30 to 60 s", "60 to 180 s")
CLASSES = ("line, screened", "line, no end", "none placed", "close cover")
FIGHT, SCREEN, OPEN = range(3)


def load(name):
    spec = importlib.util.spec_from_file_location(f"town_{name}", TOWN / f"{name}.py")
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    return module


def fight():
    town = load("run")
    observer, mission = town.observer, town.fight
    town.REF = town.subprocess.check_output(["git", "rev-parse", REF], text=True, cwd=HERE).strip()
    town.observer = lambda *a: observer(*a) + b"\n" + (HERE / "town_lanes.sqf").read_bytes()
    town.fight = lambda place, slot: b"bcombat_dev_body = true;\n" + mission(place, slot)
    return town.main()


def share(n, whole):
    return f"{n} ({100 * n / whole:.1f}%)" if whole else "0"


def quantiles(values, points=(10, 25, 50, 75, 90)):
    values = sorted(values)
    return " / ".join(f"{values[min(len(values) - 1, int(len(values) * p / 100))]:.0f}" for p in points)


def angle(a, b):
    return abs((a - b + 180) % 360 - 180)


def stretches(rows, names):
    """How long each man has a lane at a time, whatever its bearing."""
    seconds = defaultdict(list)
    for r in rows:
        if r[3] in names and any(a[0] == OPEN for b in r[7] for a in b):
            seconds[r[0], r[2]].append(r[1])
    runs = []
    for mine in seconds.values():
        mine.sort()
        first = last = mine[0]
        for sec in mine[1:]:
            if sec - last > 3:
                runs.append(last - first + 1)
                first = sec
            last = sec
        runs.append(last - first + 1)
    return runs


def read(directory):
    town = load("read")
    paths = sorted(directory.glob("*.rpt"))
    contact, rows, ends, held_ages, holds = 0, [], [], Counter(), Counter()
    census = Counter()
    for path in paths:
        f = town.read(path)
        census += f.counts
        contact += f.counts.total()
        data = defaultdict(list)
        for line in path.read_text(errors="replace").splitlines():
            if "[WL] " in line:
                record = json.loads(line.split("[WL] ", 1)[1])
                data[record[0]].append(record[1:])
            elif "[TC] " in line and '["second"' in line:
                record = json.loads(line.split("[TC] ", 1)[1])
                data["second"].append(record[1:])
        done, = data["done"]
        town.require(done[-1], f"{path}: nothing remembered")
        print(path.stem, "places searched", done[0], "ms in all", done[1], "peak", done[2], "fps", f.figures["fpsMean"])
        rows += [(path.stem, *r) for r in data["lane"]]
        # A hold: its length, how it ended, and the age of the last sightings at its last sample.
        present = {(r[0], r[1]): r[6] for r in data["second"]}
        last = {}
        for sec, who, ident, own, squad, seen, at, touched in data["held"]:
            last[ident] = (sec, who, float(own), float(squad), float(seen), float(at))
            if touched:
                age = float(squad)
                held_ages[0 if age < 30 else 1 if age < 60 else 2 if age < 180 else 3] += 1
        # Holds with a refusal for the line: does one have a lane, and how long does he go on holding from there?
        ident_at = {(r[0], r[1]): r[2] for r in data["held"]}
        lane_from, refused = {}, set()
        for r in data["lane"]:
            if r[2].startswith("line"):
                ident = ident_at[r[0], r[1]]
                refused.add(ident)
                if any(a[0] == OPEN for b in r[6] for a in b):
                    lane_from.setdefault(ident, r[0])
        holds["all"] += len(last)
        holds["refused for the line"] += len(refused)
        holds["with a lane"] += len(lane_from)
        holds["and held 6 s more"] += sum(last[i][0] - sec >= 6 for i, sec in lane_from.items())
        for ident, event in f.events.items():
            if event["kind"] != "hold":
                continue
            if ident not in last:
                ends.append((0.5, None, None, None, "under a sample"))
                continue
            sec, who, own, squad, seen, at = last[ident]
            how = "fight over" if sec >= 148 else "fell" if (sec + 1, who) not in present else "gave it up"
            ends.append((at + 0.5 - float(event["at"]), own, squad, seen, how))

    print(f"\nFights {len(paths)}, contact soldier-seconds {contact}")
    print("Held", sum(v for k, v in census.items() if k not in town.UNHELD), "close cover", census["Still, close cover"],
          "no line", census["Failed / no line, no end"] + census["Failed / no line, screened"],
          "none placed", census["Barred / no threat placed"])
    print("\n| Row | Seconds | Remembers somebody | Open lane, latest sighting under 30 s | 30 to 60 s | 60 to 180 s | Any | Of contact |")
    print("| --- |" + " ---: |" * 7)
    for name in (("line, screened", "line, no end"), *((c,) for c in CLASSES)):
        mine = [r for r in rows if r[3] in name]
        found, knows = Counter(), 0
        extra, screens = Counter(), []
        for r in mine:
            knows += bool(r[6])
            answers = r[7]
            hits = [i for i in range(3) if any(a[0] == OPEN for a in answers[i])]
            if hits:
                found[hits[0]] += 1
            extra["fight"] += any(a[0] == FIGHT for a in answers[0])
            near = any(a[0] == SCREEN and (len(a) < 10 or a[9] <= 8) for a in answers[0])
            screens += [a[8:10] for a in answers[0] if a[0] == SCREEN and len(a) > 9]
            extra["near screen"] += near
            extra["near screen only"] += near and not hits
            extra["two latest"] += any(a[0] == OPEN and a[2] < 2 for b in answers for a in b)
            extra["within 15"] += any(a[0] == OPEN and abs(a[5]) <= 15 for b in answers for a in b)
            extra["fight or screen or lane"] += bool(hits) or near or any(a[0] == FIGHT for a in answers[0])
        whole = len(mine)
        total = found.total()
        print(f"| {' + '.join(name)} | {whole} | {share(knows, whole)} | " + " | ".join(share(found[i], whole) for i in range(3))
              + f" | {share(total, whole)} | {100 * total / contact:.2f}% |")
        if screens:
            print("   screens: metres off", quantiles([s[0] for s in screens]), "and on to the place", quantiles([s[1] for s in screens]), len(screens))
        print("   beside:", {k: share(v, whole) for k, v in extra.items()}, "men",
              len({(r[0], r[2]) for r in mine if any(a[0] == OPEN for b in r[7] for a in b)}))
    print("\nBy town, any open lane:")
    for place in sorted({r[0].split("-")[0] for r in rows}):
        for name in CLASSES:
            mine = [r for r in rows if r[0].startswith(place) and r[3] == name]
            print(place, name, share(sum(any(a[0] == OPEN for b in r[7] for a in b) for r in mine), len(mine)))
    print("By fight, any open lane in close cover and no line:")
    for stem in sorted({r[0] for r in rows}):
        for names in (("close cover",), ("line, screened", "line, no end")):
            mine = [r for r in rows if r[0] == stem and r[3] in names]
            print(stem, names[0], share(sum(any(a[0] == OPEN for b in r[7] for a in b) for r in mine), len(mine)))

    print("\nStretches in which a man keeps his lane, seconds missed up to 2:")
    for names in (("line, screened", "line, no end"), ("none placed",), ("close cover",), CLASSES):
        runs = stretches(rows, names)
        if runs:
            print(names[0] if len(names) < 4 else "all", len(runs), "10/25/50/75/90%", quantiles(runs), "| 6 s or more",
                  share(sum(n >= 6 for n in runs), len(runs)))

    # Two men of one squad, within 10 m, the same side and less than 20 degrees apart.
    groups = defaultdict(list)
    for r in rows:
        lane = next((a for b in r[7] for a in b if a[0] == OPEN), None)
        if lane:
            groups[r[0], r[1], r[2] // 8].append((float(r[4]), float(r[5]), lane, r[3]))
    seconds = same = 0
    spots = []
    for men in groups.values():
        for i, a in enumerate(men):
            seconds += 1
            twin = [b for j, b in enumerate(men) if j != i and (a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2 <= 100
                    and a[2][4] == b[2][4] and angle(a[2][3], b[2][3]) < 20]
            same += bool(twin)
            spots.append(any((float(a[2][6]) - float(b[2][6])) ** 2 + (float(a[2][7]) - float(b[2][7])) ** 2 <= 9 for b in twin))
    print("\nSoldier-seconds with a lane", seconds, "and a squadmate with the same", share(same, seconds),
          "at one edge within 3 m", share(sum(spots), seconds))

    print("\nHolds sampled:", dict(holds))
    print("Holds", len(ends), Counter(e[4] for e in ends))
    gave = [e for e in ends if e[4] == "gave it up"]
    print("Length, 10/25/50/75/90%: all", quantiles([e[0] for e in ends]), " given up", quantiles([e[0] for e in gave]))
    for label, i in (("own sighting", 1), ("squad's memory", 2), ("squad's sight in contact", 3)):
        ages = [e[i] for e in gave]
        known = [a for a in ages if a < 900]
        print(f"Age of the last {label} when he gives it up: none {len(ages) - len(known)}, 10/25/50/75/90%",
              quantiles(known), "| under 30", share(sum(a < 30 for a in known), len(ages)),
              "| 30-60", share(sum(30 <= a < 60 for a in known), len(ages)),
              "| 60-180", share(sum(60 <= a < 180 for a in known), len(ages)))
    print("Held contact seconds by the age of the squad's last remembered sighting: under 30, 30-60, 60-180, none",
          [share(held_ages[i], sum(held_ages.values())) for i in range(4)])


def main():
    if sys.argv[1:2] == ["fight"]:
        return fight()
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("mode", choices=["fight", "read"])
    parser.add_argument("directory", type=Path)
    args = parser.parse_args()
    return read(args.directory)


if __name__ == "__main__":
    sys.exit(main())
