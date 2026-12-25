"""Reads the observer of leaderless_sight.sqf: what the men of a hold can see and shoot at, and what the silent ones lack.

    python3 -I docs/research/probes/moving_start/fights/leaderless_sight.py DIR [DIR ...]
    python3 -I docs/research/probes/moving_start/fights/leaderless_sight.py --rules DIR     # with leaderless_duck.sqf

Groups: "held" is a hold that began while nobody led, with the part (a speed cap holds him). "loose" is the same note without
the part, where Arma does not take the STOP. "ordinary" is a hold begun under a new leader, both arms together. The states
and their order are in docs/plans/leaderless_cover.md, "Can the silent men see". Intervals are 95% and draw whole squads.
"""
from collections import Counter, defaultdict
import json
from pathlib import Path
from random import Random
from statistics import mean, median
import sys

FIELDS = ("n t stance anim unitPos bstance speed moved cap claim unled moving cmd plan assigned attack task fireEnemy fire lof burst ai level "
          "suppressed damage ammo round magazine mode mood shots passes aim eye peek").split()
FOE = "id group own knows seen endangered error dz dist eye shoulder rifle eyeBelieved shoulderBelieved kneeling upright off mate".split()
STATES = ["none known", "no line", "not over it", "not seen", "no target", "ready"]
CLEAR = 0.5  # bcombat_visibility_threshold
FRESH = 1.0  # s


def load(folders):
    holds = {}
    for folder in folders:
        for path in sorted(Path(folder).glob("*.rpt")):
            lines = path.read_text(errors="replace").splitlines()
            meta, names = json.loads(lines[0]), {}
            assert meta["ok"], path
            for line in lines:
                if "[MS] ANIM " in line:
                    names.update(p.split("=") for p in line.split("[MS] ANIM ")[1].split())
                if "[LS] " not in line:
                    continue
                kind, rest = line.split("[LS] ")[1].split(" ", 1)
                v = rest.strip().split("|")
                key = (meta["mission"], int(v[0]))
                if kind == "H":
                    group = ("held" if v[3] == "1" else "loose") if v[4] == "1" else "ordinary"
                    holds[key] = dict(squad=(meta["fps"], meta["mission"], int(v[1])), who=int(v[2]), arm=int(v[3]), group=group, samples=[], end=99, why="", names=names)
                elif kind == "X":
                    holds[key]["end"], holds[key]["why"] = float(v[1]), v[2]
                else:
                    s = dict(zip(FIELDS, v))
                    s["foes"] = [dict(zip(FOE, map(float, f.split(",")))) for f in v[len(FIELDS):]]
                    for k in ("t", "speed", "moved", "cap", "level", "suppressed", "round", "magazine", "damage", "eye"):
                        s[k] = float(s[k])
                    for k in ("assigned", "attack", "fireEnemy", "shots", "passes", "ammo"):
                        s[k] = int(s[k])
                    holds[key]["samples"].append(s)
    for h in holds.values():
        some = h["samples"]
        for a, b in zip(some, some[1:]):
            a["fired"], a["dt"] = b["shots"] - a["shots"], b["t"] - a["t"]
        if some:
            some.pop()  # its rounds are not known
        for s in some:
            s["state"], s["foe"] = state(s)
            s["pose"] = h["names"][s["anim"]]
    return list(holds.values())


def state(s):
    known = [f for f in s["foes"] if f["group"] or f["own"]]
    if not known:
        return "none known", None
    eye = [f for f in known if f["eye"] > CLEAR]
    if not eye:
        return "no line", None
    both = [f for f in eye if f["shoulder"] > CLEAR]
    if not both:
        return "not over it", eye[0]
    seen = [f for f in both if f["seen"] <= FRESH]
    if not seen:
        return "not seen", min(both, key=lambda f: f["seen"])
    aimed = [f for f in seen if f["id"] in (s["assigned"], s["attack"])]
    return ("ready", aimed[0]) if aimed else ("no target", seen[0])


def span(h, lo, hi):
    some = [s for s in h["samples"] if lo <= s["t"] < hi]
    return some if some and sum(s["dt"] for s in some) >= 0.5 * (hi - lo) else None


def most(some):
    n = Counter()
    for s in some:
        n[s["state"]] += s["dt"]
    return n.most_common(1)[0][0]


def draw(by_squad, figure, draws=2000):
    """figure(list of holds) over drawn squads, frame caps apart."""
    rng, strata = Random(1), defaultdict(list)
    for k in by_squad:
        strata[k[0]].append(k)
    out = []
    for _ in range(draws):
        out.append(figure([h for ks in strata.values() for k in rng.choices(ks, k=len(ks)) for h in by_squad[k]]))
    return out


def ci(values):
    d = sorted(v for v in values if v is not None)
    return f"[{d[len(d) // 40]:+.2f}, {d[-(len(d) // 40) - 1]:+.2f}]"


def why_ready(some):
    """A silent man with a line, a sight and a target: what else."""
    n = Counter()
    for s in some:
        if s["state"] != "ready":
            continue
        if s["lof"] == "1" or s["ai"][0] == "0":
            k = "line-of-fire safety"
        elif s["foe"]["mate"]:
            k = "comrade in the line"
        elif s["magazine"] > 0 or s["ammo"] == 0:
            k = "reloading"
        elif s["foe"]["off"] > 10:
            k = "aim off by more than 10 degrees"
        elif "_" in s["pose"] and s["pose"].split("_")[0][4:8] != s["pose"].split("_")[-1][4:8]:
            k = "changing posture"
        elif s["speed"] > 0.5:
            k = "moving"
        else:
            k = "nothing found"
        n[k] += s["dt"]
    return n


def lying(holds):
    """What lays him down. Looked at after the states were counted."""
    print("\n## Lying down, by the command he has")
    up = lambda s: s["stance"] != "PRONE"
    print("\n| Hold, command | Men, 2 to 5 s | Rounds a second | Prone | No line | Lies down, times a second he is up and still, 10 s |\n| --- | ---: | ---: | ---: | ---: | ---: |")
    for g in ("held", "loose", "ordinary"):
        for command in ("MOVE", "STOP"):
            those = [(h, s) for h in holds if h["group"] == g for s in h["samples"] if 2 <= s["t"] < 5 and s["cmd"] == command]
            pairs = [(a, b) for h in holds if h["group"] == g for a, b in zip(h["samples"], h["samples"][1:]) if up(a) and a["cmd"] == command and a["speed"] < 0.5]
            time, still = sum(s["dt"] for _, s in those), sum(a["dt"] for a, _ in pairs)
            downs = sum(not up(b) for _, b in pairs)
            print(f"| {g}, {command} | {len({id(h) for h, _ in those})} | {sum(s['fired'] for _, s in those) / time:.2f} | {mean(not up(s) for _, s in those):.0%} "
                  f"| {mean(s['state'] == 'no line' for _, s in those):.0%} | {downs / still:.2f} ({downs} in {still:.0f} s) |")
    by = defaultdict(list)
    for h in holds:
        if h["group"] == "held":
            by[h["squad"]].append(h)

    def gap(hs):
        f = []
        for command in ("STOP", "MOVE"):
            some = [s for h in hs for s in h["samples"] if 2 <= s["t"] < 5 and s["cmd"] == command]
            f.append(sum(s["fired"] for s in some) / sum(s["dt"] for s in some) if some else None)
        return f[0] - f[1] if None not in f else None
    print(f"\nheld, STOP less MOVE, rounds a second: {gap([h for hs in by.values() for h in hs]):+.2f} {ci(draw(by, gap))}")
    after = []
    for h in holds:
        some = h["samples"]
        i = next((i for i, s in enumerate(some) if s["cmd"] == "STOP"), 0)
        if h["group"] == "held" and i and all(s["cmd"] == "MOVE" for s in some[:i]) and up(some[i]):
            after.append(next((s["t"] - some[i]["t"] for s in some[i:] if not up(s)), 99))
    print(f"held, up when his command turns from MOVE to STOP: {len(after)}, prone within 1 s {sum(a <= 1 for a in after)}, within 3 s {sum(a <= 3 for a in after)}")
    for g in ("held", "loose", "ordinary"):
        some = [h for h in holds if h["group"] == g and h["samples"]]
        n = [sum(up(a) and not up(b) for a, b in zip(h["samples"], h["samples"][1:])) for h in some]
        hidden = [s for h in some for s in h["samples"] if 2 <= s["t"] < 5 and s["state"] == "no line"]
        why = Counter("no fire task" if s["task"] != "fire" else "a fire task, and he is to rise" if s["peek"] else "a fire task, suppression over 60" if s["level"] > 60 else "a fire task, not told to rise" for s in hidden)
        print(f"  {g}: lay down never {sum(x == 0 for x in n)}, once {sum(x == 1 for x in n)}, more often {sum(x > 1 for x in n)} | dead within 10 s {sum(h['why'] == 'dead' for h in some)} of {len(some)} | with no line:", {k: f"{v / len(hidden):.0%}" for k, v in why.most_common()})
    both = defaultdict(list)
    for h in holds:
        if h["group"] in ("held", "loose") and h["samples"]:
            both[h["squad"]].append(h)

    def dead(hs):
        f = [[h["why"] == "dead" for h in hs if h["group"] == g] for g in ("held", "loose")]
        return mean(f[0]) - mean(f[1]) if all(f) else None
    print(f"dead within 10 s, held less loose: {dead([h for hs in both.values() for h in hs]):+.2f} {ci(draw(both, dead))}")


def laid(folders):
    """leaderless_duck.sqf: which rule laid him down."""
    rules = Counter()
    for folder in folders:
        for path in Path(folder).glob("*.rpt"):
            group = {}
            for line in path.read_text(errors="replace").splitlines():
                if "[LS] H " in line:
                    v = line.split("[LS] H ")[1].strip().split("|")
                    group[v[0]] = ("held" if v[3] == "1" else "loose") if v[4] == "1" else "ordinary"
                elif "[LD] D " in line:
                    n, _, wanted, _, command, choice, posture, counts, under, *_ = line.split("[LD] D ")[1].split("|")
                    duck = choice == "stay" and posture == "Down" and counts == "1"
                    if duck:
                        rules[group[n], "decided to duck behind his cover, command " + command, "laid down or left there" if wanted == "Down" or wanted == "" and line.split("|")[3] == "PRONE" else "not laid down"] += 1
                    elif wanted == "Down":
                        rules[group[n], "no such decision, command " + command, "laid down"] += 1
    for k, v in sorted(rules.items()):
        print("  ", *k, v, sep=" | ")


def main():
    if sys.argv[1] == "--rules":
        return laid(sys.argv[2:])
    holds = load(sys.argv[1:])
    groups = ["held", "loose", "ordinary"]
    print("holds watched:", Counter(h["group"] for h in holds), "| ends:", Counter((h["group"], h["why"]) for h in holds))
    for lo, hi in ((2, 5), (0, 10)):
        some = {g: [h for h in holds if h["group"] == g and span(h, lo, hi)] for g in groups}
        silent = {g: [h for h in some[g] if not sum(s["fired"] for s in span(h, lo, hi))] for g in groups}
        print(f"\n## Seconds {lo} to {hi}\n\nmen: " + ", ".join(f"{g} {len(some[g])}, silent {len(silent[g])} ({len(silent[g]) / len(some[g]):.0%})" for g in groups))
        for title, sets in (("All men: share of the time in a state, rounds a second in it", some), ("The silent men: share of the time", silent)):
            print(f"\n{title}\n\n| | " + " | ".join(groups) + " |\n| --- | " + " | ".join(["---:"] * 3) + " |")
            total = {g: sum(s["dt"] for h in sets[g] for s in span(h, lo, hi)) for g in groups}
            for st in STATES + ["all"]:
                cells = []
                for g in groups:
                    those = [s for h in sets[g] for s in span(h, lo, hi) if st in (s["state"], "all")]
                    time = sum(s["dt"] for s in those)
                    cells.append(f"{time / total[g]:.0%}" + (f", {sum(s['fired'] for s in those) / time:.2f}" if time and sets is some else ""))
                print(f"| {st} | " + " | ".join(cells) + " |")
        print("\nThe silent men, each where he spends most of the span")
        for g in groups:
            n = Counter(most(span(h, lo, hi)) for h in silent[g])
            print(f"  {g}: " + ", ".join(f"{k} {v} ({v / len(silent[g]):.0%})" for k, v in n.most_common()))
            if len(n) > 1:
                (first, _), (second, _) = n.most_common(2)
                by = defaultdict(list)
                for h in silent[g]:
                    by[h["squad"]].append(h)

                def gap(hs, first=first, second=second):
                    c = Counter(most(span(h, lo, hi)) for h in hs)
                    return (c[first] - c[second]) / len(hs) if hs else None
                print(f"      {first} less {second}: {gap(silent[g]):+.2f} {ci(draw(by, gap))}")
        for g in groups:
            n = Counter()
            for h in silent[g]:
                n += why_ready(span(h, lo, hi))
            t = sum(n.values())
            print(f"  silent and ready, {g}, {t:.0f} man-seconds: " + ", ".join(f"{k} {v / t:.0%}" for k, v in n.most_common()) if t else f"  silent and ready, {g}: none")

        # The gap in rounds a second between held and the others, by where they are and by the rate there.
        for other in ("loose", "ordinary"):
            by = defaultdict(list)
            for g in ("held", other):
                for h in some[g]:
                    by[h["squad"]].append(h)

            def split(hs, other=other):
                f = {}
                for g in ("held", other):
                    those = [s for h in hs if h["group"] == g for s in span(h, lo, hi)]
                    if not those:
                        return None
                    time = {st: sum(s["dt"] for s in those if s["state"] == st) for st in STATES}
                    shots = {st: sum(s["fired"] for s in those if s["state"] == st) for st in STATES}
                    f[g] = ({st: time[st] / sum(time.values()) for st in STATES}, {st: shots[st] / time[st] if time[st] else 0 for st in STATES})
                (p, a), (q, b) = f[other], f["held"]
                where = {st: (q[st] - p[st]) * (a[st] + b[st]) / 2 for st in STATES}
                rate = {st: (q[st] + p[st]) / 2 * (b[st] - a[st]) for st in STATES}
                return sum(where.values()) + sum(rate.values()), sum(where.values()), sum(rate.values()), rate["ready"]
            got, drawn = split(some["held"] + some[other]), [d for d in draw(by, split) if d]
            print(f"\nrounds a second, held less {other}: " + "; ".join(f"{name} {got[i]:+.2f} {ci(d[i] for d in drawn)}" for i, name in enumerate(("all", "where they are", "the rate there", "of that: when ready"))))

        print("\nPosture, share of the time; and rounds a second in it")
        for g in groups:
            those = [s for h in some[g] for s in span(h, lo, hi)]
            t = sum(s["dt"] for s in those)
            print(f"  {g}: " + ", ".join(f"{k} {sum(s['dt'] for s in those if s['stance'] == k) / t:.0%} {sum(s['fired'] for s in those if s['stance'] == k) / max(1e-9, sum(s['dt'] for s in those if s['stance'] == k)):.2f}" for k in ("STAND", "CROUCH", "PRONE")),
                  "| no line, by posture:", dict(Counter(s["stance"] for s in those if s["state"] == "no line")))
            hidden = [s for s in those if s["state"] == "no line"]
            if hidden:
                free = lambda k: mean(any(f[k] > CLEAR for f in s["foes"] if f["group"] or f["own"]) for s in hidden)
                print(f"      of the samples with no line: a line if he knelt {free('kneeling'):.0%}, if he stood {free('upright'):.0%}; suppression level {median(s['level'] for s in hidden):.0f}, else {median(s['level'] for s in those if s['state'] != 'no line'):.0f}")
        print("\nOther marks, share of the time: a fire task has him, line-of-fire safety blocks, FIREWEAPON off, moved more than 1 m, claim stands, stale sight (no line, but his own sight fresh)")
        for g in groups:
            those = [s for h in some[g] for s in span(h, lo, hi)]
            t = sum(s["dt"] for s in those)
            share = lambda test: sum(s["dt"] for s in those if test(s)) / t
            print(f"  {g}: {share(lambda s: s['task'] == 'fire'):.0%}, {share(lambda s: s['lof'] == '1'):.0%}, {share(lambda s: s['ai'][0] == '0'):.0%}, {share(lambda s: s['moved'] > 1):.0%}, {share(lambda s: s['claim'] == 'held'):.0%}, "
                  f"{share(lambda s: s['state'] == 'no line' and any(f['own'] and f['seen'] <= FRESH for f in s['foes'])):.0%}")
    lying(holds)
    error = [f["error"] for h in holds for s in h["samples"] for f in s["foes"] if f["error"] >= 0]
    print("\nbelieved place from the true one, metres: median", median(error), "most", max(error), "| the line to it differs in", f"{mean((f['eye'] > CLEAR) != (f['eyeBelieved'] > CLEAR) for h in holds for s in h['samples'] for f in s['foes'] if f['error'] >= 0):.1%}")


if __name__ == "__main__":
    main()
