"""What became of the runs to cover that were aimed at a corner (docs/plans/corner_routine.md#why-the-aimed-run-lost).

    python3 -I aimed.py data <run folder> <replay data file>      the recorded places, for test_probe_aimed.sqf
    python3 -I aimed.py read <run folder> <server log of the replay>

Read are the runs of the coin of the first build (arms.sqf at 54662181) that arrived and held. The logs name the man who fired every
hit and hold every soldier's place once a second to 0.1 m, his distance to the end of his run in the frame of the hold, and the last
man who had fired at him when the run was asked for, in nine runs of ten in the same frame: that is the enemy the cover was chosen
against. The lines are the engine's, from the replay.
"""
import collections
import glob
import json
import math
import random
import re
import statistics
import sys

LINE = re.compile(r"\[(CRA|BTF_META|BTF_EVT|BTF_ROSTER|BTF_OBJ|BTF_TICK|BTF_LEAD|BTF_ACTEFF|BC_ACT)\] (\[.*\])")


def parse(text):
    for candidate in (text, text.replace('""', '"')):
        try:
            return json.loads(candidate)
        except ValueError:
            pass
    return None


class Fight:
    def __init__(self, path):
        self.path, self.scene, self.objects, self.side, self.offset = path, "", [], {}, 0
        self.ticks, self.targets = collections.defaultdict(dict), collections.defaultdict(dict)
        self.events, self.tosses, self.seen = [], [], {}
        acts, opened, nets = collections.defaultdict(list), {}, {}
        for line in open(path, errors="replace"):
            match = LINE.search(line)
            row = parse(match[2]) if match else None
            if row is None:
                continue
            kind = match[1]
            if kind == "BTF_META":
                self.scene = row[0]
            elif kind == "BTF_OBJ":
                self.objects += [o[:4] for o in row]
            elif kind == "BTF_ROSTER":
                for x in row:
                    nets[x[6]], self.side[x[0]] = x[0], x[3]
            elif kind == "BTF_TICK":
                for x in row[2]:
                    if len(x) > 12:
                        self.ticks[x[0]][row[0]] = x
            elif kind == "BTF_LEAD":
                for x in row[5]:
                    self.targets[x[0]][row[0]] = x[4]
            elif kind == "BTF_EVT":
                self.events.append(row)
            elif kind == "BTF_ACTEFF":
                self.seen[row[0]] = row
            elif kind == "CRA":
                self.tosses.append((row[0], float(row[1]), row[2], row[3]))
            elif row[0] == "OPEN":
                opened[row[1]] = {"id": row[1], "t": row[2], "action": row[4], "trigger": row[5], "far": row[9][4], "close": None, "legs": []}
                acts[row[3]].append(opened[row[1]])
            elif row[0] == "LEG" and row[1] in opened:
                opened[row[1]]["legs"].append(row[4])
            elif row[0] == "CLOSE" and row[1] in opened:
                opened[row[1]]["close"] = row[2:]
        self.acts = {nets.get(net): rows for net, rows in acts.items()}
        lag = collections.Counter(round((o["t"] - t) * 10) for kind, t, u, _ in self.tosses if kind == "aim" for o in self.runs(u))
        self.offset = lag.most_common(1)[0][0] / 10 if lag else 0
        self.dead = {e[2]: e[0] for e in self.events if e[1] == "kill"}
        self.near, self.hits = collections.defaultdict(list), collections.defaultdict(list)
        for e in self.events:
            if e[1] == "sup":
                self.near[e[2]].append((e[0], e[3][0]))
            elif e[1] == "hit":
                self.hits[e[3][0]].append((e[0], e[2]))

    def runs(self, soldier):
        return [o for o in self.acts.get(soldier, []) if not o["action"].startswith("corner")]

    def alive(self, soldier, t):
        return self.dead.get(soldier, 1e9) > t

    def at(self, soldier, t):
        """Place and stance at second t. A frame bears a whole second and shows a place up to half a second older."""
        ticks = self.ticks[soldier]
        before = max((k for k in ticks if k <= t + 0.25), default=None)
        after = min((k for k in ticks if k > t + 0.25), default=None)
        if before is None or after is None or ticks[after][11] == 0:
            k = before if before is not None else after
            return None if k is None else [ticks[k][1], ticks[k][2], ticks[k][5]]
        a, b = ticks[before], ticks[after]
        w = (t + 0.25 - before) / (after - before)
        return [round(a[1] + (b[1] - a[1]) * w, 2), round(a[2] + (b[2] - a[2]) * w, 2), (a if w < 0.5 else b)[5]]

    def tick(self, soldier, t):
        """The first frame whose place is certainly from after t, no more than 2.5 s later: [second, place]."""
        for k in range(math.ceil(t + 0.5), math.ceil(t + 0.5) + 3):
            x = self.ticks[soldier].get(k)
            if x:
                return (k, [x[1], x[2], x[5]]) if x[11] == 1 else (k, None)
        return None, None

    def believed(self, soldier, enemy, t):
        """Where he takes the enemy to be, to a metre, if one of the frames about t shows that very enemy."""
        for k in sorted((k for k in self.ticks[soldier] if abs(k - 0.25 - t) <= 2.5), key=lambda k: abs(k - 0.25 - t)):
            x = self.ticks[soldier][k]
            if len(x) > 15 and x[15] and x[14] == 0 and self.targets[soldier].get(k) == enemy:
                return x[15]
        return None


def cases(folder):
    for path in sorted(glob.glob(f"{folder}/*-s*.log")):
        fight = Fight(path)
        for kind, t, soldier, arm in fight.tosses:
            if kind != "aim":
                continue
            run = [o for o in fight.runs(soldier) if abs(o["t"] - fight.offset - t) < 0.35]
            if not run or not run[-1]["close"] or run[-1]["close"][1] != "arrived":
                continue
            run = run[-1]
            hold = run["close"][0] - fight.offset
            end = min([hold + 30, 150, fight.dead.get(soldier, 1e9)] + [o["t"] - fight.offset for o in fight.runs(soldier) if o["t"] - fight.offset > hold + 0.1])
            shots = sorted(x for x in fight.near[soldier] + fight.hits[soldier] if t - 3 <= x[0] <= t + 0.1)
            enemy = shots[-1][1] if shots else -1
            yield fight, {
                "arm": arm, "t": t, "soldier": soldier, "hold": hold, "end": end, "enemy": enemy, "age": t - shots[-1][0] if shots else 99,
                "left": float(run["close"][4]), "far": float(run["far"]), "way": run["legs"][-1] if run["legs"] else "", "seen": fight.seen.get(run["id"]),
                "hits": [(h, s) for h, s in fight.hits[soldier] if hold < h <= end + 0.05],
                "killed": hold < fight.dead.get(soldier, 1e9) <= end + 0.05,
            }


def data(folder, out):
    scenes, rows = {}, []
    for number, (fight, c) in enumerate(cases(folder)):
        scenes[fight.scene] = fight.objects
        u, e = c["soldier"], c["enemy"]
        foes = [v for v in fight.side if fight.side[v] != fight.side[u]]
        k1, p1 = fight.tick(u, c["hold"])
        k3, p3 = fight.tick(u, c["hold"] + 3)
        # Seconds of the frame: its places are from up to half a second before.
        others = lambda k: [[v] + fight.ticks[v][k][1:3] + [fight.ticks[v][k][5]] for v in foes if k in fight.ticks[v] and fight.ticks[v][k][11] == 1]
        known = e >= 0
        rows.append([
            number, fight.scene, p1 or [], p3 or [],
            fight.at(e, c["t"]) if known else [], (fight.believed(u, e, c["t"]) or []) if known else [],
            fight.at(e, k1 - 0.25) if known and k1 is not None else [], fight.at(e, k3 - 0.25) if known and k3 is not None else [],
            fight.at(u, c["t"])[:2], c["far"], c["left"],
            others(k1) if p1 else [], others(k3) if p3 else [],
            [[fight.at(u, h), fight.at(s, h), fight.at(e, h) if known and fight.alive(e, h) else []] for h, s in c["hits"]],
        ])
    text = json.dumps([[[name, objects] for name, objects in scenes.items()], rows], separators=(",", ":"))
    open(out, "w").write(text)
    print(len(rows), "runs,", len(scenes), "scenes,", len(text), "characters")


def quartiles(values):
    values = sorted(values)
    return "[%s]" % ", ".join("%.2f" % values[int(len(values) * k)] for k in (0.1, 0.25, 0.5, 0.75, 0.9)) if values else "-"


def stands(line):
    """How a kneeling man there stands to an enemy, from the engine's lines: open by the middle or another height, by a shoulder, hidden."""
    if not line:
        return None
    return "open" if line[0] & 7 else "shoulder" if line[0] & 24 else "hidden"


def interval(measure, runs, draws=2000):
    """95% of a difference between the arms, whole fights drawn."""
    fights = collections.defaultdict(list)
    for c in runs:
        fights[c["fight"]].append(c)
    names, dice, found = list(fights), random.Random(1), []
    for _ in range(draws):
        found.append(measure([c for name in dice.choices(names, k=len(names)) for c in fights[name]]))
    found.sort()
    return found[int(0.025 * draws)], found[int(0.975 * draws)]


WHOSE = ["open, by the chosen", "open, by another", "hidden, by the chosen", "hidden, by another", "not known"]


def read(folder, log):
    answers = collections.defaultdict(dict)
    for line in open(log, errors="replace"):
        match = re.search(r"\[AIM\] (\[.*\])", line)
        if match:
            row = json.loads(match[1])
            answers[row[1]][row[0]] = row[2:]
    runs = []
    for number, (fight, c) in enumerate(cases(folder)):
        a, u = answers[number], c["soldier"]
        c["fight"] = fight.path
        (c["asked"], c["now"], c["believed"]), (c["asked3"], c["now3"]) = a["lines"]
        c["place"] = fight.tick(u, c["hold"])[1]
        c["viewers"], c["viewers3"] = a["viewers"]
        c["spot"] = min(((math.dist(xy, c["place"][:2]), n) for (xy, _, why), n in zip(a["spots"][0], a["spots"][2]) if why == ""), default=None)
        seats = [o["t"] - fight.offset for o in fight.acts.get(u, []) if o["action"] == "corner seat" and c["hold"] - 0.2 <= o["t"] - fight.offset <= c["end"]]
        c["waits"] = min(seats + [c["end"]])
        squad = [v for v in fight.side if v // 8 == u // 8]
        since, asked = c["t"] - 15, c["t"] + 0.1
        c["shots"] = []
        for (h, s), (sees, other) in zip(c["hits"], a["hits"][0]):
            known = lambda v: any(x[1] == s and since <= x[0] <= asked for x in fight.near[v] + fight.hits[v]) \
                or any(target == s for k, target in fight.targets[v].items() if since <= k <= asked)
            how = stands(c["now"])
            whose = "not known" if how is None else ("open" if how == "open" else "hidden") + (", by the chosen" if s == c["enemy"] else ", by another")
            c["shots"].append({"after": h - c["hold"], "whose": whose, "line": s in c["viewers"], "his": known(u), "squad": any(known(v) for v in squad), "sees": sees})
        runs.append(c)
    arms = [[c for c in runs if c["arm"] == arm] for arm in (0, 1)]
    every = [x for c in runs for x in c["shots"]]
    print("%d runs, %d with the enemy known, %d in the same tenth of a second" % (len(runs), sum(c["enemy"] >= 0 for c in runs), sum(c["enemy"] >= 0 and c["age"] <= 0.1 for c in runs)))
    print("hits in 30 s after the hold: %d, the shooter has a line in the replay to %d" % (len(every), sum(x["sees"] > 0 for x in every)))

    for label, mine in (("cover as chosen", arms[0]), ("aimed at the corner", arms[1])):
        for way, group in (("all", mine), ("direct run", [c for c in mine if c["way"] == "direct hop"]), ("walk", [c for c in mine if c["way"] != "direct hop"])):
            print("\n%s, %s: %d" % (label, way, len(group)))
            spots = [c["spot"][0] for c in group if c["spot"]]
            print("  metres from the nearest spot %s of %d, over 0.6 m: %d" % (quartiles(spots), len(spots), sum(x > 0.6 for x in spots)))
            for key, name in (("asked", "at the hold, the enemy where he was at the request"), ("now", "at the hold, where he is"), ("believed", "at the hold, where believed"),
                              ("asked3", "3 s later, where he was at the request"), ("now3", "3 s later, where he is")):
                lines = [c[key] for c in group if c[key]]
                count = collections.Counter(stands(x) for x in lines)
                if lines:
                    print("  %-52s %4d: open %.1f%%, a shoulder %.1f%%, hidden %.1f%%; past the edge %.1f%%, metres inside %s" % (
                        name, len(lines), *(100 * count[k] / len(lines) for k in ("open", "shoulder", "hidden")), 100 * sum(x[1] < 0 for x in lines) / len(lines), quartiles([x[1] for x in lines])))
            here = [c for c in group if c["place"]]
            both = [c for c in here if c["spot"]]
            print("  living enemies with a line to his middle: %.2f at the hold, none for %.0f%%, %.2f three seconds later; of %d with a corner beside them %.2f where they stand, %.2f at the corner" % (
                statistics.mean(len(c["viewers"]) for c in here), 100 * statistics.mean(not c["viewers"] for c in here), statistics.mean(len(c["viewers3"]) for c in here),
                len(both), statistics.mean(len(c["viewers"]) for c in both), statistics.mean(c["spot"][1] for c in both)))

    def table(title, count, share, group=runs):
        print("\n" + title)
        for key in WHOSE + ["all"]:
            wanted = lambda x: key in ("all", x["whose"])
            each = [[c for c in group if c["arm"] == arm] for arm in (0, 1)]
            gain = lambda sample: share([c for c in sample if c["arm"] == 1], wanted) - share([c for c in sample if c["arm"] == 0], wanted)
            print("  %-22s hits %3d %3d   %.3f -> %.3f   %+.3f [%+.3f, %+.3f]" % (
                key, *(count(e, wanted) for e in each), *(share(e, wanted) for e in each), gain(group), *interval(gain, group)))

    def early(sample, wanted):
        return sum(wanted(x) and x["after"] <= 8 for c in sample for x in c["shots"])

    def waiting(sample, wanted):
        return sum(wanted(x) and c["hold"] + x["after"] <= c["waits"] + 0.05 for c in sample for x in c["shots"])

    per_run = lambda sample, wanted: early(sample, wanted) / max(1, len(sample))
    table("Hits a run in the 8 s after the hold; how he stood to the chosen enemy at the hold, by whom he was hit", early, per_run)
    table("Hits in 100 s until he is seated, as in the plan", waiting, lambda sample, wanted: 100 * waiting(sample, wanted) / max(1, sum(c["waits"] - c["hold"] for c in sample)))
    table("Hits a run in 8 s, direct runs only", early, per_run, [c for c in runs if c["way"] == "direct hop"])
    table("Hits a run in 8 s, walks only", early, per_run, [c for c in runs if c["way"] != "direct hop"])
    near = [c for c in runs if c["arm"] == 0 or c["spot"] and c["spot"][0] <= 0.3]
    table("Hits a run in 8 s, of the aimed only those within 0.3 m of a spot (%d)" % sum(c["arm"] for c in near), early, per_run, near)

    print("\nHits in 8 s by another than the chosen, on men hidden from the chosen")
    for label, mine in (("cover as chosen", arms[0]), ("aimed at the corner", arms[1])):
        shots = [x for c in mine for x in c["shots"] if x["after"] <= 8 and x["whose"] == "hidden, by another"]
        print("  %-20s %d: a line to his middle at the hold %d; the shooter was a target of his or had fired at him in the 15 s before the request %d, of his squad %d; both, squad %d" % (
            label, len(shots), sum(x["line"] for x in shots), sum(x["his"] for x in shots), sum(x["squad"] for x in shots), sum(x["squad"] and x["line"] for x in shots)))


if __name__ == "__main__":
    if sys.argv[1] == "data":
        data(*sys.argv[2:4])
    else:
        read(*sys.argv[2:4])
