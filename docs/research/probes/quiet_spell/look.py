"""Looks on memory in fights where the enemy comes back early, paired by town, side, quiet time and repeat."""
import argparse
from collections import defaultdict, namedtuple
from pathlib import Path
import random
from statistics import mean, median

from read import Fight, require, unique
from tables import table

Look = namedtuple("Look", "uid way basis age begin end found hits quiet foe alive miss")
CENSOR = 100
FOLLOWS = 30


def looks(f):
    """Every look from the start of the quiet spell on. A look on memory rests on a sighting of 30 s and more."""
    result = []
    ends = {k: sorted(f.data[k]) for k in ("riseEnd", "laneEnd")}
    for way, key in (("rise", "riseEnd"), ("lane", "laneEnd")):
        for at, uid, kind, age, *rest in f.data[way]:
            if at < f.lull:
                continue
            foe, alive, miss = rest[-3:]
            end = next((r for r in ends[key] if r[1] == uid and r[0] >= at), None)
            stop = end[0] if end else f.stop
            if way == "rise":
                basis = {"memory": "memory", "blind": "report"}.get(kind, "own")
                found = bool(end and end[2])
            else:
                if kind != "watch":
                    continue
                basis = "memory" if age >= 30 else "report"
                found = bool(end and (end[2] == "fight" or end[4] > 0))
            hits = sum(r[1] == uid and at <= r[0] <= stop for r in f.data["hit"])
            result.append(Look(uid, way, basis, age, at, stop, found, hits, at < f.after, foe, alive, miss))
    return sorted(result, key=lambda x: x.begin)


def holder_seconds(f):
    return sum(max(0, min(h.end, f.stop) - max(h.begin, f.lull)) for h in f.holds.values())


def outcome(f):
    ls = looks(f)
    line, _, see, shot = f.return_times()
    memory = [x for x in ls if x.basis == "memory"]
    seen = [x for x in memory if x.found]
    after = [x for x in ls if x.basis == "report" and any(m.begin < x.begin <= m.end + FOLLOWS and x.uid != m.uid for m in seen)]
    r = dict(memory=len(memory), found=len(seen), back=sum(not x.quiet for x in memory), backFound=sum(x.found and not x.quiet for x in memory),
             report=sum(x.basis == "report" for x in ls), follow=len(after), all=len(ls), held=holder_seconds(f), looks=ls,
             contact=bool(f.data["sight"]) and f.data["sight"][0][0] < f.lull)
    if f.march:
        ends = [v[1] for v in f.late() if v[0].hold]
        r["outlast"] = [90 if e is None else e for e in ends]
    else:
        cut = lambda t: CENSOR if t is None else min(CENSOR, t - f.after)
        r.update(see=cut(see), shot=cut(shot), line=cut(line), lag=None if line is None or see is None else see - line,
                 hits=len(f.hits(f.after)), hits100=sum(f.after <= h[0] < f.stop for h in f.data["hit"]),
                 dead=sum(f.after <= t < f.stop and i < 8 for t, i in f.data["death"]),
                 foes=sum(f.after <= t < f.stop and i >= 8 for t, i in f.data["death"]))
    return r


def interval(pairs, value, draws=10000):
    """Mean change over matched pairs, resampling whole pairs. value takes a list of outcomes."""
    def change(rows):
        off, on = zip(*rows)
        a, b = value(off), value(on)
        return None if a is None or b is None else b - a
    rng = random.Random(1)
    got = sorted(d for d in (change(rng.choices(pairs, k=len(pairs))) for _ in range(draws)) if d is not None)
    point = change(pairs)
    if point is None or not got:
        return "–"
    return f"{point:+.2f} [{got[int(.025 * len(got))]:+.2f}, {got[int(.975 * len(got))]:+.2f}]"


def ratio(top, bottom, scale=1):
    def value(rows):
        n = sum(r[bottom] for r in rows)
        return scale * sum(r[top] for r in rows) / n if n else None
    return value


def show(v):
    return "–" if v is None else f"{v:.2f}"


def load(root):
    fights = [Fight(p) for p in sorted(root.glob("*/*.rpt"))]
    require(fights and all(f.look for f in fights), "not a panel of looks")
    require(len({(f.meta["mod"], f.meta["revision"]) for f in fights}) == 1, "mixed builds")
    index = unique(fights, lambda f: (f.town, f.slot, f.meta["quiet"], f.meta["repeat"], f.arm))
    keys = sorted({k[:4] for k in index})
    require(all((*k, a) in index for k in keys for a in ("off", "on")), "unpaired fight")
    return [(k, index[(*k, "off")], index[(*k, "on")]) for k in keys]


def report(pairs):
    done = [(k, outcome(a), outcome(b)) for k, a, b in pairs]
    rows = [[*k, arm, r["contact"], r["memory"], r["found"], r["back"], r["backFound"], r["report"], r["follow"], show(60 * r["all"] / r["held"] if r["held"] else None),
             show(r.get("line")), show(r.get("see")), r.get("hits100", "–"), r.get("dead", "–"), r.get("foes", "–")]
            for k, *both in done for arm, r in zip(("off", "on"), both)]
    table("Town;Slot;Quiet;Repeat;Looks;Contact;Memory;Showed a man;After return;Showed;Report;Followed;Looks per holder-minute;Line s;Seen s;Hits;Dead;Foes dead", rows)

    back = [(a, b) for k, a, b in done if k[1] != 4]
    march = [(a, b) for k, a, b in done if k[1] == 4]
    every = [(a, b) for _, a, b in done]
    rows = []
    for name, group, value in [
        ("Looks on memory a fight", back, lambda g: mean(r["memory"] for r in g)),
        ("Looks on memory after the return, a fight", back, lambda g: mean(r["back"] for r in g)),
        ("Of them showed a man", back, ratio("backFound", "back")),
        ("Looks on a report after one that showed a man, a fight", back, lambda g: mean(r["follow"] for r in g)),
        ("Looks on a report a fight", back, lambda g: mean(r["report"] for r in g)),
        ("Return to first sighting, mean s", back, lambda g: mean(r["see"] for r in g)),
        ("Return to first sighting, median s", back, lambda g: median(r["see"] for r in g)),
        ("Return to first shot, mean s", back, lambda g: mean(r["shot"] for r in g)),
        ("Seen within 30 s, share", back, lambda g: mean(r["see"] <= 30 for r in g)),
        ("Holder-seconds a fight", back, lambda g: mean(r["held"] for r in g)),
        ("Looks a holder-minute", every, ratio("all", "held", 60)),
        ("Hits after the return", back, lambda g: mean(r["hits100"] for r in g)),
        ("Defenders dead after the return", back, lambda g: mean(r["dead"] for r in g)),
        ("Attackers dead after the return", back, lambda g: mean(r["foes"] for r in g)),
        ("Both sides dead after the return", back, lambda g: mean(r["dead"] + r["foes"] for r in g)),
        ("Order to the last release, mean s", march, lambda g: mean([max(r["outlast"], default=0) for r in g])),
        ("Order to release, mean s", march, lambda g: (lambda v: mean(v) if v else None)([t for r in g for t in r["outlast"]])),
    ]:
        if group:
            off, on = zip(*group)
            rows.append([name, len(group), show(value(off)), show(value(on)), interval(group, value)])
    table("Outcome;Pairs;Off;On;Change [95%]", rows)

    rows = []
    for arm, i in (("off", 1), ("on", 2)):
        groups = defaultdict(list)
        for d in done:
            for x in d[i]["looks"]:
                groups[x.basis, x.way, "quiet" if x.quiet else "return"].append(x)
        for (basis, way, when), xs in sorted(groups.items()):
            rows.append([arm, basis, way, when, len(xs), sum(x.found for x in xs), show(sum(x.found for x in xs) / len(xs)), show(median(x.age for x in xs)),
                         show(mean(x.end - x.begin for x in xs)), sum(x.hits for x in xs), show(sum(x.hits for x in xs) / len(xs)),
                         sum(not x.alive for x in xs), show(median([x.miss for x in xs if x.alive] or [-1]))])
    table("Looks;On;Way;When;Number;Showed a man;Share;Age s, median;Lasted s;Hits;Hits a look;Named a dead man;The living from the place, m", rows)
    return done


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", type=Path)
    report(load(parser.parse_args().root))
