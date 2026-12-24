"""Compares the two arms of trips.sqf: what became of a soldier who was offered a trip to a closer cover, and of his squad.

    python3 -I docs/research/probes/cover_to_cover/trips.py .hemttout/test/ab/<run> [...] [--window 30] [--funnel | --body]

Reads the server logs of teamfight runs. A toss counts from its own second for WINDOW seconds or to the end of the fight. A hit is
one bullet of a soldier of the other side. "Squad" is everybody of his squad but himself. Intervals are 95%, by drawing whole
fights, since soldiers of one fight share it. --funnel tells the searches, their price and the runs instead (action records).
--body tells what became of those who went, by how the trip ended: hits while he ran and after, and where he stood then.
"""
import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
from random import Random
import re
from statistics import mean, median

LINE = re.compile(r'"?\[(CTC|CTE|BTF_META|BTF_EVT|BTF_TICK|BC_ACT)\] (\[.*\])')


def fights(folder, side):
    for path in sorted(Path(folder).glob(f"{side}-s*.log")):
        fight = None
        for line in path.read_text(errors="replace").splitlines():
            found = LINE.search(line)
            if not found or "diag_log" in line:
                continue
            tag = found[1]
            try:
                row = json.loads(found[2] if tag == "BC_ACT" else found[2].replace('""', '"'))
            except ValueError:
                continue
            if tag == "BTF_META":
                if fight:
                    yield fight
                fight = {"scene": re.sub("_[we]$", "", row[0]), "seconds": row[4], "tosses": [], "steps": [], "ends": [], "marks": [], "events": [], "acts": [], "ticks": defaultdict(dict),
                         "squad": {}, "name": f"{path}:{row[0]}"}
            elif not fight:
                continue
            elif tag == "CTC":
                if row[1] >= 0 and float(row[0]) >= 0:
                    fight["tosses"].append((float(row[0]), *row[1:6]))
                    fight["steps"].append(row[6] if len(row) > 6 else None)
                    fight["marks"].append(len(fight["acts"]))
            elif tag == "CTE":
                fight["ends"].append((float(row[0]), *row[1:]))
            elif tag == "BC_ACT":
                fight["acts"].append(row)
            elif tag == "BTF_TICK":
                for man in row[2]:
                    if len(man) >= 17:
                        fight["ticks"][row[0]][man[0]] = man
                        fight["squad"][man[0]] = row[1]
            elif row[1] in ("hit", "kill", "shot"):
                fight["events"].append(row)
        if fight:
            yield fight


def away(a, b):
    return ((a[1] - b[1]) ** 2 + (a[2] - b[2]) ** 2) ** 0.5


def rows(folders, window, side):
    for folder in folders:
        for fight in fights(folder, side):
            for at, uid, arm, gain, nearer, seen in fight["tosses"]:
                squad = fight["squad"].get(uid)
                mates = {u for u, s in fight["squad"].items() if s == squad and u != uid}
                foes = {u for u, s in fight["squad"].items() if (s < 3) != (squad < 3)}
                after = [e for e in fight["events"] if at < e[0] <= at + window]
                ticks = [fight["ticks"][t] for t in sorted(fight["ticks"]) if at <= t <= at + window and uid in fight["ticks"][t]]
                alive = [t[uid] for t in ticks if t[uid][11]]
                row = {"scene": fight["scene"], "arm": arm, "fight": fight["name"], "gain": gain, "seen": seen if seen > 0.05 else 0, "nearer": nearer,
                    "own hits taken": sum(e[1] == "hit" and e[3][0] == uid for e in after),
                    "own hits taken, 10 s": sum(e[1] == "hit" and e[3][0] == uid and e[0] <= at + 10 for e in after),
                    "own death": sum(e[1] == "kill" and e[2] == uid for e in after),
                    "own rounds": sum(e[1] == "shot" and e[2] == uid for e in after),
                    "own hits dealt": sum(e[1] == "hit" and e[2] == uid for e in after),
                    "own kills": sum(e[1] == "kill" and e[3][0] == uid for e in after),
                    "squad rounds": sum(e[1] == "shot" and e[2] in mates for e in after),
                    "squad hits dealt": sum(e[1] == "hit" and e[2] in mates for e in after),
                    "squad hits taken": sum(e[1] == "hit" and e[3][0] in mates for e in after),
                    "squad deaths": sum(e[1] == "kill" and e[2] in mates for e in after),
                    "squad kills": sum(e[1] == "kill" and e[3][0] in mates for e in after),
                }
                row["squad and own hits dealt"] = row["squad hits dealt"] + row["own hits dealt"]
                row["squad and own deaths"] = row["squad deaths"] + row["own death"]
                row["squad and own kills"] = row["squad kills"] + row["own kills"]
                if alive and ticks:
                    row["share screened, no view"] = mean(m[12] >= 2 and not m[13] for m in alive)
                    row["share with a view"] = mean(bool(m[13]) for m in alive)
                    first, last = ticks[0], ticks[-1]
                    then = [first[u] for u in foes if u in first and first[u][11]]
                    if then and last[uid][11]:
                        # Toward where the enemies stood at the toss, so that their own movement does not count.
                        row["metres nearer"] = min(away(first[uid], f) for f in then) - min(away(last[uid], f) for f in then)
                        row["metres from squad"] = median([away(last[uid], last[u]) for u in mates if u in last and last[u][11]] or [0])
                yield row


MEASURES = ("metres nearer", "share screened, no view", "share with a view", "own rounds", "own hits dealt", "own kills", "squad rounds", "squad hits dealt",
            "squad kills", "squad and own hits dealt", "squad and own kills", "squad and own deaths", "own hits taken", "own hits taken, 10 s", "own death", "squad hits taken", "squad deaths", "metres from squad")


def interval(sample, name, rng, draws=1000):
    by = defaultdict(lambda: [[0, 0], [0, 0]])
    for r in sample:
        if name in r:
            by[r["fight"]][r["arm"]][0] += r[name]
            by[r["fight"]][r["arm"]][1] += 1
    cells = list(by.values())

    def difference(chosen):
        means = []
        for arm in (0, 1):
            n = sum(c[arm][1] for c in chosen)
            means.append(sum(c[arm][0] for c in chosen) / n if n else 0)
        return means[1] - means[0], means
    centre, means = difference(cells)
    drawn = sorted(difference([rng.choice(cells) for _ in cells])[0] for _ in range(draws))
    return means, centre, drawn[int(draws * 0.025)], drawn[int(draws * 0.975)]


def funnel(folders, side):
    count, waits, ends, scenes = Counter(), Counter(), Counter(), Counter()
    ms, longest, ways, seconds, promised = [], [], [], [], []
    for folder in folders:
        for fight in fights(folder, side):
            scenes[fight["scene"]] += 1
            opened, offer = {}, {}
            for act in fight["acts"]:
                if act[0] == "TRIP":
                    ms.append(act[4][0])
                    longest.append(act[4][1])
                    if len(act) > 8:
                        ways.append(act[7])
                    if act[-1]:
                        offer[act[3]] = act[-1]
                elif act[0] == "WIN":
                    for name, trigger, answer, winner, n, *_ in act[5]:
                        if trigger == "closer cover":
                            count[answer] += n
                            if answer == "not looked":
                                waits[winner] += n
                elif act[0] == "OPEN" and act[5] == "closer cover":
                    opened[act[1]] = (act[2], act[3])
                    ends["requested"] += 1
                elif act[0] == "CLOSE" and act[1] in opened:
                    ends[f"{act[3]}: {act[4]}"] += 1
                    if act[3] == "arrived":
                        ends["arrived"] += 1
                        seconds.append(act[2] - opened[act[1]][0])
                        promised.append(offer.get(opened[act[1]][1], [0, 0, 0])[2])
    n = sum(scenes.values())
    print(f"{n} fights {dict(scenes)}")
    print("searches a fight:", {k: round(v / n, 1) for k, v in count.most_common()})
    print("not looked:", {k: round(v / max(count['not looked'], 1), 2) for k, v in waits.most_common()})
    print(f"trips a fight {ends['requested'] / n:.1f}, arrived {ends['arrived'] / max(ends['requested'], 1):.0%}")
    print("  " + ", ".join(f"{k} {v}" for k, v in ends.most_common() if ":" in k))
    if seconds:
        print(f"  seconds to arrive median {median(seconds):.1f}, promised {median(promised):.1f}")
    if ways:
        print(f"enemies the way is asked against: median {median(w[0] for w in ways)}, most {max(w[0] for w in ways)}; "
            f"places barred by it {sum(w[1] for w in ways) / len(ways):.1f} a search, in {mean(w[1] > 0 for w in ways):.0%} of them")
    if ms:
        for what, sample in ("a search", ms), ("its longest frame", longest):
            sample.sort()
            print(f"{what}: {len(sample)}, mean {mean(sample):.1f} ms, 99th percentile {sample[int(len(sample) * 0.99)]:.1f}, longest {sample[-1]:.1f}")


def body(folders, window, side):
    """Each trip with its own records: the OPEN written in the same call as the toss."""
    trips = []
    for folder in folders:
        for fight in fights(folder, side):
            closes = {a[1]: a for a in fight["acts"] if a[0] == "CLOSE"}
            legs = defaultdict(list)
            for act in fight["acts"]:
                if act[0] == "LEG":
                    legs[act[1]].append(act)
            for (at, uid, arm, gain, nearer, seen), mark in zip(fight["tosses"], fight["marks"]):
                opened = next((a for a in reversed(fight["acts"][:mark]) if a[0] == "OPEN" and a[5] == "closer cover"), None) if arm else None
                if not opened or opened[1] not in closes:
                    continue
                close = closes[opened[1]]
                took = close[2] - opened[2]
                hits = [e[0] - at for e in fight["events"] if e[1] == "hit" and e[3][0] == uid and at < e[0] <= at + window]
                ticks = [(t, fight["ticks"][t]) for t in sorted(fight["ticks"]) if at <= t <= at + window and uid in fight["ticks"][t]]
                then = [m[uid] for t, m in ticks if t > at + took and m[uid][11]]
                on_way = [m[uid] for t, m in ticks if t <= at + took and m[uid][11]]
                end = next((e for e in fight["ends"] if e[1] == uid and abs(e[0] - at - took) < 1), None)
                how = {"arrived": "arrived", "dead": "dead"}.get(close[3], "called off")
                trips.append({"how": how, "took": took, "left": close[6] if isinstance(close[6], (int, float)) else 0, "gone": opened[9][4], "seen": seen if seen > 0.05 else 0,
                    "first": f"{legs[opened[1]][0][4]}{' round a corner' if 'corner' in legs[opened[1]][0][6] else ''}" if legs[opened[1]] else "none", "legs": len(legs[opened[1]]),
                    "run": sum(h <= took for h in hits), "after": sum(h > took for h in hits), "hidden": [m[12] >= 2 for m in then],
                    "view": [bool(m[13]) for m in then], "rounds": sum(e[1] == "shot" and e[2] == uid and at + took < e[0] <= at + window for e in fight["events"]),
                    "still": sum(m[5] < 0.5 for m in then), "seconds": len(then), "seen on the way": [bool(m[13]) for m in on_way],
                    "end": end, "gained view": any(m[13] for m in then)})

    def tell(name, sample):
        if len(sample) < 5:
            return
        n = len(sample)
        flat = lambda key: [v for t in sample for v in t[key]]
        print(f"  {name:32} {n:4} trips, {median(t['took'] for t in sample):5.1f} s, {median(t['left'] for t in sample):5.1f} m left; hits a trip: "
            f"running {mean(t['run'] for t in sample):.2f}, after {mean(t['after'] for t in sample):.2f}; "
            f"then hidden {mean(flat('hidden') or [0]):.0%}, a view {mean(flat('view') or [0]):.0%}, rounds {mean(t['rounds'] for t in sample):.1f}")
    print(f"{len(trips)} trips, {sum(t['run'] for t in trips)} hits in {sum(t['took'] for t in trips):.0f} s of running, "
        f"{sum(t['after'] for t in trips)} in the rest of the {window:.0f} s")
    tell("all", trips)
    for key in ("how", "first"):
        for value, _ in Counter(t[key] for t in trips).most_common():
            tell(f"{key}: {value}", [t for t in trips if t[key] == value])
    tell("no metre in view expected", [t for t in trips if t["seen"] == 0])
    tell("up to 5 m in view expected", [t for t in trips if 0 < t["seen"] <= 5])
    tell("more in view expected", [t for t in trips if t["seen"] > 5])
    looks = [v for t in trips for v in t["seen on the way"]]
    if looks:
        print(f"  on the way a line of sight between him and an enemy in {mean(looks):.0%} of {len(looks)} ticks")
    ends = [t["end"] for t in trips if t["how"] == "arrived" and t["end"]]
    if ends:
        near = [e for e in ends if e[3] > 0]
        print(f"  arrivals asked for a step of up to 3 m that shows an enemy: {len(ends)}, found {len(near) / len(ends):.0%}"
            f" (within 1 m {sum(e[3] == 1 for e in near)}, 2 m {sum(e[3] == 2 for e in near)}, 3 m {sum(e[3] == 3 for e in near)}),"
            f" no other known enemy has him open there {sum(e[4] == 0 for e in near) / len(ends):.0%}")
    steps = [s for f in folders for g in fights(f, side) for s in g["steps"] if s]
    if steps:
        print(f"  the same where he stood at the toss: {mean(s[0] > 0 for s in steps):.0%} of {len(steps)}, no other open {mean(s[0] > 0 and s[1] == 0 for s in steps):.0%}")
    tell("one leg", [t for t in trips if t["legs"] == 1])
    tell("more legs", [t for t in trips if t["legs"] > 1])


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("runs", nargs="+")
    parser.add_argument("--window", type=float, default=30)
    parser.add_argument("--side", default="*")
    parser.add_argument("--funnel", action="store_true")
    parser.add_argument("--body", action="store_true")
    options = parser.parse_args()
    if options.body:
        return body(options.runs, options.window, options.side)
    if options.funnel:
        return funnel(options.runs, options.side)
    data = list(rows(options.runs, options.window, options.side))
    parts = [("all", data)] + [(s, [r for r in data if r["scene"] == s]) for s in sorted({r["scene"] for r in data})]
    # Known at the toss, so the coin splits these fairly as well. Not named beforehand: hints, no results.
    parts += [("way out of view", [r for r in data if r["seen"] == 0]), ("way partly in view", [r for r in data if r["seen"] > 0]),
        ("worth 8 points or more", [r for r in data if r["gain"] >= 8]), ("worth less", [r for r in data if r["gain"] < 8])]
    for name, sample in parts:
        n = Counter(r["arm"] for r in sample)
        if min(n[0], n[1]) < 5:
            continue
        print(f"\n{name}: {n[0]} stayed, {n[1]} went, {len({r['fight'] for r in sample})} fights")
        rng = Random(1)
        for measure in MEASURES:
            means, centre, low, high = interval(sample, measure, rng)
            print(f"  {measure:24} {means[0]:7.3f} -> {means[1]:7.3f}  {centre:+.3f} [{low:+.3f}, {high:+.3f}]{' *' if low * high > 0 else ''}")


main()
