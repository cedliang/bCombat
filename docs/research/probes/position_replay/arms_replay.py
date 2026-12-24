"""Squads that run against squads that stay, from each soldier's first answered close round, and the price of fire.

    python3 -I arms_replay.py PANELS [--part arms|flip|weak|price|rule|fit|all]

Every bCombat arm notes the first close round a soldier answers. Up to then the arms are alike.
"""
import argparse
from bisect import bisect_right
from collections import defaultdict
from math import hypot
from pathlib import Path
import random
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import fights  # noqa: E402
from stats import mean, median, slope, solve  # noqa: E402

SPANS = (5, 10, 20, 30)
SCENES = ["K80", "tall", "advance", "six", "U80", "K200", "K300", "U200"]
RUN = ["B"]
NEITHER = ["B-run+stance", "B-cover+stance"]
ANSWER = ["B-answer", "B-answer+wide"]
# The design's weights, and those of states.py with time, ambushers alive, place in the squad and earlier hits held equal.
DESIGN = {"run": 2.3, "knee": 1.0, "prone": 1.8, "held": 1.0, "hidden": 0.23}
AGAIN = {"run": 1.7, "knee": 1.0, "prone": 1.1, "held": 1.05, "hidden": 0.09}


def bare(name, stance):
    """The states the design prices. Who walks or stands in the open counts as on his knee. "held" holds a place and sees."""
    if name == "held, sees":
        return "held"
    if name == "run":
        return "run"
    if name.endswith("blind"):
        return "hidden"
    return "prone" if stance == "P" else "knee"


def look(m):
    out = []
    for s in m["squads"]:
        if s["arm"] not in RUN + NEITHER + ANSWER:
            continue
        men = []
        for u in s["men"]:
            first = next((t for t, f in u["notes"] if f[0] == "answer" and t >= -0.5), None)
            row = dict(i=u["i"], first=first, died=u["died"], hits=len(u["hits"]))
            if first is not None and u["rows"]:
                k = max(0, bisect_right(u["times"], first) - 1)
                q = u["rows"][k]
                x, y = fights.position(u["rows"], u["times"], first)
                near = None
                for b in s["barriers"]:
                    ahead, side = fights.PLACE[s["kind"]]
                    p = fights.off_barrier(b, ahead, max(-side, min(side, fights.in_barrier(b, x, y)[1])))
                    d = hypot(p[0] - x, p[1] - y)
                    if d >= 1.2 and (near is None or d < near[0]):
                        near = d, p
                row.update(stance=q["stance"], speed=q["speed"])
                if near:
                    turn = fights.turn(q["dir"], near[1][0] - x, near[1][1] - y)
                    lo, hi = sorted(fights.price(w, q["stance"], turn, near[0]) for w in ("hop", "doMove"))
                    row.update(dist=near[0], turn=turn, low=lo, high=hi, still=q["speed"] < fights.STILL)
                    if q["speed"] < fights.STILL:
                        row["low"] = row["high"] = fights.price("hop", q["stance"], turn, near[0])
                segs = list(fights.segments(s, u, first, first + SPANS[-1]))
                hits, shots = fights.pour(u["hits"], segs), fights.pour(u["shots"], segs)
                for span in SPANS:
                    secs, cost = defaultdict(float), defaultdict(int)
                    rounds = 0
                    for (a, b, r, running, held, _), h, n in zip(segs, hits, shots):
                        if a < first + span - 1e-6:
                            part = min(b, first + span) - a
                            state = bare(fights.state(r, running, held), r["stance"])
                            secs[state] += part
                            cost[state] += h
                            rounds += n
                            secs["aimed"] += part * (state in ("knee", "prone", "held") and r["speed"] < fights.STILL and r["feat"][0] == "1" and r["sees"] > 0 and r["know"] >= 3.9)
                    row[span] = dict(secs=dict(secs), hits=dict(cost), rounds=rounds, life=sum(secs[k] for k in DESIGN), whole=first + span <= s["end"],
                                     dead=u["died"] is not None and u["died"] <= first + span)
                began = [r for r in u["runs"] if first - 0.1 <= r["t"] < 20]
                row.update(runs=len(began), off=sum(r["end"] == "called off" for r in began), dead_run=sum(r["end"] == "dead" for r in began),
                           run_s=sum(min(r["ended"], 20) - r["t"] for r in began),
                           again_s=sum(min(r["ended"], 20) - r["t"] for r in began[1:]), again_h=sum(r["t"] < t <= r["ended"] + 0.011 and t < 20 for r in began[1:] for t in u["hits"]),
                           off_s=sum(min(r["ended"], 20) - r["t"] for r in began if r["end"] == "called off"),
                           off_h=sum(r["t"] < t <= r["ended"] + 0.011 for r in began if r["end"] == "called off" for t in u["hits"]),
                           after_off=sum(r["ended"] < t <= r["ended"] + 5 for r in began if r["end"] == "called off" for t in u["hits"]))
            men.append(row)
        early = [t for t in s["foe_shots"] if 0 <= t < 20]
        foe_life = sum(min(20, t) for t in s["foe_deaths"]) + 20 * (s["foes"] - len(s["foe_deaths"]))
        out.append(dict(arm=s["arm"], lane=s["lane"], men=men, foes=s["foes"], kills=sum(t <= s["end"] for t in s["foe_deaths"]),
                        dead=mean(u["died"] is not None for u in s["men"]), dead20=mean(u["died"] is not None and u["died"] < 20 for u in s["men"]),
                        hits20=sum(fights.pour(u["hits"], [(0, 20)])[0] for u in s["men"]) / 6, shots20=sum(sum(0 <= t < 20 for t in u["shots"]) for u in s["men"]) / 6,
                        foe_rounds=len(early), foe_rate=len(early) / foe_life, foe_sup=mean([v for t, v in s["foe_sup"] if 0 <= t < 20]),
                        foe_sup5=mean([v for t, v in s["foe_sup"] if 0 <= t < 5]), foe_rate5=sum(t < 5 for t in early) / 5 / s["foes"],
                        foe_hits=sum(0 <= t < 20 for t in s["foe_hits"])))
    return dict(group=m["group"], panel=m["panel"], mission=m["mission"], fps=m["fps"], squads=out)


def pair(ms, key, one, other):
    """Mean difference inside missions, squads of the arms in `one` less those in `other`, its error, missions, and the mean of `other`."""
    diffs, base = [], []
    for m in ms:
        a, b = ([key(s) for s in m["squads"] if s["arm"] in arms] for arms in (one, other))
        a, b = ([x for x in xs if x is not None and x == x] for xs in (a, b))
        if a and b:
            diffs.append(mean(a) - mean(b))
            base += b
    if len(diffs) < 2:
        return None
    mu = mean(diffs)
    return mu, (sum((d - mu) ** 2 for d in diffs) / (len(diffs) - 1) / len(diffs)) ** 0.5, len(diffs), mean(base)


def cell(p, digits=2):
    return "-" if p is None else f"{p[0]:+.{digits}f} ±{p[1]:.{digits}f}"


def of_men(what):
    """A squad's mean over the soldiers who answered a close round."""
    def f(s):
        got = [what(u) for u in s["men"] if u["first"] is not None and 5 in u]
        got = [g for g in got if g is not None]
        return mean(got) if got else None
    return f


def after(span, what):
    return of_men(lambda u: what(u[span]) if u[span]["whole"] else None)


def part_arms(by):
    print("Are the arms alike up to the first answered close round? Seconds after contact, and share of soldiers who have one")
    for g in SCENES:
        line = f"  {g:8s}"
        for name, arms in (("shipped", RUN), ("neither", NEITHER), ("prototype", ANSWER)):
            men = [u for m in by[g] for s in m["squads"] if s["arm"] in arms for u in s["men"]]
            got = [u for u in men if u["first"] is not None]
            line += f"  {name}: {len(got)}/{len(men)}, {median([u['first'] for u in got]):.2f} s, moving {mean(u['speed'] >= .5 for u in got if 'speed' in u):.2f}, run {median([u['low'] for u in got if 'low' in u]):.2f}-{median([u['high'] for u in got if 'high' in u]):.2f} s"
        print(line)
    for name, arms in (("neither run nor stance orders", NEITHER), ("the prototype", ANSWER)):
        print(f"\n{name}, less shipped. Deaths a soldier after so many seconds from his first answered close round, and to the end of the log")
        for g in SCENES:
            ms = by[g]
            cells = [f"{h:2d} s {cell(pair(ms, after(h, lambda d: float(d['dead'])), arms, RUN))}" for h in SPANS]
            kills, dead = pair(ms, lambda s: s["kills"], arms, RUN), pair(ms, lambda s: s["dead"], arms, RUN)
            rates = [cell(pair([m for m in ms if m["fps"] == fps], lambda s: s["dead"], arms, RUN)) for fps in (30, 60)]
            print(f"  {g:8s} n={dead[2]:3d}  " + "  ".join(cells) + f"  end {cell(dead)} on {dead[3]:.2f}  kills {cell(kills)} on {kills[3]:.2f}  deaths at 30 fps {rates[0]}, at 60 {rates[1]}")


def part_flip(by):
    print("Does running lose more where the run is priced longer? Soldiers sorted by the price at their first answered close round.")
    print("Deaths and hits in ten seconds, neither run nor stance orders less shipped, inside the mission")
    for groups in (["K80"], ["tall"], ["U80"], ["K200", "K300"], ["U200"]):
        ms = [m for g in groups for m in by[g]]
        prices = sorted((u["low"] + u["high"]) / 2 for m in ms for s in m["squads"] if s["arm"] in RUN + NEITHER for u in s["men"] if "low" in u)
        cuts = [0, prices[len(prices) // 3], prices[2 * len(prices) // 3], 99]
        for lo, hi, word in zip(cuts, cuts[1:], ("quick", "middle", "slow")):
            inside = lambda u: "low" in u and lo <= (u["low"] + u["high"]) / 2 < hi
            f = lambda what: lambda s: (lambda got: mean(got) if got else None)([what(u) for u in s["men"] if inside(u)])
            d, h = pair(ms, f(lambda u: float(u[10]["dead"])), NEITHER, RUN), pair(ms, f(lambda u: sum(u[10]["hits"].values())), NEITHER, RUN)
            print(f"  {'+'.join(groups):10s}{word:7s} {lo:.2f}-{hi if hi < 99 else prices[-1]:.2f} s  deaths {cell(d)} on {d[3]:.2f}   hits {cell(h)} on {h[3]:.2f}   missions {d[2]}")
        both = lambda what: lambda s: (lambda q, w: mean(w) - mean(q) if q and w else None)(
            [what(u) for u in s["men"] if "low" in u and (u["low"] + u["high"]) / 2 < cuts[1]], [what(u) for u in s["men"] if "low" in u and (u["low"] + u["high"]) / 2 >= cuts[2]])
        x = pair(ms, both(lambda u: float(u[10]["dead"])), NEITHER, RUN)
        y = pair(ms, both(lambda u: sum(u[10]["hits"].values())), NEITHER, RUN)
        print(f"  {'':10s}slow less quick: deaths {cell(x)}   hits {cell(y)}   (the sum says below zero)")


    print("The same as a slope: hits and deaths that running costs more (staying less) for each predicted second more. The sum says +0.27 hits.")
    for groups in (["K80"], ["U80"], ["tall", "advance"], ["K80", "U80", "tall", "advance"], ["K200", "K300"], ["U200"]):
        for word, keep in (("all", lambda u: True), ("still", lambda u: u["still"]), ("moving", lambda u: not u["still"]), ("in 3 s", lambda u: u["first"] < 3)):
            line = ""
            for what in (lambda u: sum(u[10]["hits"].values()), lambda u: float(u[10]["dead"])):
                per = []
                for m in (m for g in groups for m in by[g]):
                    rows = []
                    for s in m["squads"]:
                        if s["arm"] in RUN + NEITHER:
                            ran = float(s["arm"] in RUN)
                            for u in s["men"]:
                                if "low" in u and keep(u):
                                    t = (u["low"] + u["high"]) / 2 - 2.2
                                    place = [float(u["i"] == n) for n in range(1, 6)]
                                    rows.append(([ran * t, ran, t] + place + [ran * p for p in place] + [float(s["lane"] % 3 == c) for c in (1, 2)], what(u)))
                    if len({r[0][1] for r in rows}) == 2:
                        per.append((m["panel"], rows))
                got = slope(per)
                line += f"   {got[0]:+.3f} ±{got[1]:.3f}"
            print(f"  {'+'.join(groups):24s}{word:7s} n={sum(len(p[1]) for p in per):5d} hits, deaths{line}")


def part_weak(by):
    for g, stay, word in (("U80", NEITHER, "neither"), ("U80", ANSWER, "prototype"), ("U200", NEITHER, "neither"), ("U200", ANSWER, "prototype"), ("K80", NEITHER, "neither")):
        ms = by[g]
        print(f"\n{g}: {word} less shipped, first 20 s, per soldier (± over {pair(ms, lambda s: s['dead20'], stay, RUN)[2]} missions), and shipped's own figure")
        rows = [("deaths", lambda s: s["dead20"]), ("hits", lambda s: s["hits20"]), ("rounds he fires", lambda s: s["shots20"]),
                ("requests to run", of_men(lambda u: u["runs"])), ("called off", of_men(lambda u: u["off"])), ("died on one", of_men(lambda u: u["dead_run"])),
                ("seconds on runs", of_men(lambda u: u["run_s"])), ("seconds on runs after the first", of_men(lambda u: u["again_s"])), ("hits on runs after the first", of_men(lambda u: u["again_h"])),
                ("seconds on runs called off", of_men(lambda u: u["off_s"])), ("hits on runs called off", of_men(lambda u: u["off_h"])), ("hits in 5 s after being called off", of_men(lambda u: u["after_off"])),
                ("ambushers' rounds, squad", lambda s: s["foe_rounds"]), ("rounds a living ambusher a second", lambda s: s["foe_rate"]), ("the same, first 5 s", lambda s: s["foe_rate5"]),
                ("ambushers' suppression", lambda s: s["foe_sup"]), ("the same, first 5 s", lambda s: s["foe_sup5"]),
                ("hits on us a hundred rounds", lambda s: 600 * s["hits20"] / s["foe_rounds"] if s["foe_rounds"] else None), ("hits on them, squad", lambda s: s["foe_hits"])]
        for name, key in rows:
            p = pair(ms, key, stay, RUN)
            print(f"  {name:36s}{cell(p, 3):>18s}   on {p[3]:.3f}")
        # Hits in the 20 s from the first answered close round, taken apart: other seconds at a common rate, other rates at common seconds.
        names = list(DESIGN)

        def apart(sample):
            tot = {}
            for side, arms in ((0, RUN), (1, stay)):
                men = [u[20 if g[0] == "K" else 10] for m in sample for s in m["squads"] if s["arm"] in arms for u in s["men"] if 5 in u]
                tot[side] = [(sum(d["secs"].get(k, 0) for d in men) / len(men), sum(d["hits"].get(k, 0) for d in men) / len(men)) for k in names]
            time, rate = [], []
            for (s0, h0), (s1, h1) in zip(tot[0], tot[1]):
                r0, r1 = h0 / max(s0, 1e-9), h1 / max(s1, 1e-9)
                r0, r1 = r0 if s0 else r1, r1 if s1 else r0     # a state that one arm never enters differs in seconds only
                time.append((s1 - s0) * (r0 + r1) / 2)
                rate.append((r1 - r0) * (s0 + s1) / 2)
            sums = [sum((b[0] - a[0]) * w[k] for a, b, k in zip(tot[0], tot[1], names)) for w in (DESIGN, AGAIN)]
            return [sum(time) + sum(rate), sum(time), sum(rate), *time, *rate, *sums] + [x for side in (0, 1) for s, h in tot[side] for x in (s, h / max(s, 1e-9))]
        ms = [m for m in ms if any(s["arm"] in stay for s in m["squads"])]
        v, e = fights.resample(ms, apart, n=300)
        put = lambda k: f"{v[k]:+.3f} ±{e[k]:.3f}"
        print(f"  Taken apart, {20 if g[0] == 'K' else 10} s from the first answered close round: hits {put(0)} = other seconds {put(1)} + other rates {put(2)}")
        for k, name in enumerate(names):
            print(f"    {name:7s} seconds {v[15 + 2 * k]:.2f} -> {v[25 + 2 * k]:.2f}, hits a second {v[16 + 2 * k]:.3f} -> {v[26 + 2 * k]:.3f}: by seconds {put(3 + k)}, by rate {put(8 + k)}")
        print(f"    seconds of exposure by the design's weights {put(13)}, by the weights estimated again {put(14)}")


def choice(u, price, span, foes, w=DESIGN):
    """What the sum tells him at his first close round: True to run. None if there is no place to run to."""
    if "low" not in u:
        return None
    gain = price * 6 / foes * (span - 2)
    says = [w["run"] * t + w["hidden"] * max(0, span - t) < w["knee"] * span - gain for t in (u["low"], u["high"])]
    return says[0] or says[1]    # where the two guesses disagree, today's decision stands, and today he runs


def best(ms, stay):
    """Which arm did better in this scene, by the rule set beforehand: 'run', 'stay' or 'either'."""
    d = pair(ms, lambda s: s["dead"], stay, RUN)
    if abs(d[0]) > 2 * d[1]:
        return "stay" if d[0] < 0 else "run"
    k = pair(ms, lambda s: s["kills"], stay, RUN)
    if abs(k[0]) > 2 * k[1]:
        return "stay" if k[0] > 0 else "run"
    return "either"


PRICES = [k / 20 for k in range(61)]


def part_price(by):
    half = {name: {g: [m for m in by[g] if m["mission"] % 2 == r] for g in SCENES} for name, r in (("even", 0), ("odd", 1))}
    half["all"] = by
    for word, stay in (("neither", NEITHER), ("prototype", ANSWER)):
        print(f"\nThe better arm ({word} against shipped):")
        for name in ("even", "odd", "all"):
            print(f"  {name:5s}" + "  ".join(f"{g}: {best(half[name][g], stay)}" for g in SCENES))
    for title, w in (("the design's weights", DESIGN), ("the weights estimated again", AGAIN)):
        print(f"\nShare of soldiers whom the sum sends running, {title}. Price at even odds, true odds")
        for span in SPANS:
            for price in (0, 0.15, 0.3, 0.45, 0.6, 1.0):
                got = []
                for g in SCENES:
                    says = [choice(u, price, span, s["foes"], w) for m in by[g] for s in m["squads"] if s["arm"] in RUN + NEITHER for u in s["men"]]
                    says = [x for x in says if x is not None]
                    got.append(f"{g} {mean(says):.2f}")
                print(f"  {span:2d} s, price {price:.2f}: " + "  ".join(got))
        for reading, worthless in (("he cannot tell who can be killed", False), ("a shot at a man who cannot be killed has price 0", True)):
            for scenes, name in ((SCENES, "all scenes"), ([g for g in SCENES if "200" not in g and "300" not in g], "80 m only")):
                fits = {}
                for part in ("even", "odd", "all"):
                    good, most = [], (0, None)
                    for span in SPANS:
                        for price in PRICES:
                            ok = []
                            for g in scenes:
                                want = best(half[part][g], NEITHER)
                                says = [choice(u, 0 if worthless and g[0] == "U" else price, span, s["foes"], w) for m in half[part][g] for s in m["squads"] if s["arm"] in RUN + NEITHER for u in s["men"]]
                                says = [x for x in says if x is not None]
                                ok.append(want == "either" or (mean(says) > 0.5) == (want == "run"))
                            if all(ok):
                                good.append((span, price))
                            if sum(ok) > most[0]:
                                most = sum(ok), (span, price, [g for g, x in zip(scenes, ok) if not x])
                    fits[part] = good, most
                spans = lambda good: "; ".join(f"{h} s: {min(p for s, p in good if s == h):.2f}-{max(p for s, p in good if s == h):.2f}" for h in SPANS if any(s == h for s, _ in good)) or "none"
                print(f"  {reading}, {name}: even {spans(fits['even'][0])} | odd {spans(fits['odd'][0])} | all {spans(fits['all'][0])}"
                      + ("" if fits["all"][0] else f" | closest {fits['all'][1][0]} of {len(scenes)}, misses {fits['all'][1][1]}"))


def part_rule(by):
    """Follow the sum soldier by soldier: his arm was drawn by lot, so those whose arm did what it says stand for all."""
    def dead(ms, says):
        men = [(s["arm"] in RUN, u) for m in ms for s in m["squads"] if s["arm"] in RUN + NEITHER for u in s["men"] if "low" in u]
        both = []
        for run in (True, False):
            got = [u["died"] is not None for ran, u in men if ran == run and says(u) == run]
            told = sum(says(u) == run for _, u in men) / len(men)
            both.append(told * mean(got) if told and got else 0)
        return sum(both)

    def over(sample, rule):
        return mean(dead([m for m in sample if m["group"] == g], lambda u: rule(g, u)) for g in SCENES)
    even, odd = ([m for g in SCENES for m in by[g] if m["mission"] % 2 == r] for r in (0, 1))
    foes = {g: 6 if g == "six" else 3 for g in SCENES}
    sums = {(span, price): (lambda g, u, a=span, p=price: choice(u, p, a, foes[g])) for span in SPANS for price in [k / 10 for k in range(0, 31)]}
    won = min(sums, key=lambda k: over(even, sums[k]))
    print(f"Deaths a soldier to the end of the log, mean of the eight scenes. Chosen on the even missions: interval {won[0]} s, price {won[1]:.1f}")
    rules = [("always stay", lambda g, u: False), ("always run", lambda g, u: True), ("stay to 100 m, run beyond", lambda g, u: "00" in g), ("the sum so chosen", sums[won]),
             ("the design's example, 10 s and 0.3", sums[10, 0.3]), ("the shorter half runs", lambda g, u: u["low"] + u["high"] < 4.4)]
    for name, rule in rules:
        e, o = over(even, rule), fights.resample(odd, lambda ms, r=rule: over(ms, r) - over(ms, rules[0][1]), n=100)
        print(f"  {name:36s} even {e:.3f}   odd {over(odd, rule):.3f}, less always stay {o[0]:+.3f} ±{o[1]:.3f}")
    for span in SPANS:
        line = [f"{p:.1f}: {over(odd, sums[span, p]):.3f}" for p in (0, .1, .2, .3, .4, .5, .6, 1.0, 3.0)]
        print(f"  odd missions, {span:2d} s by price  " + "  ".join(line))


def part_fit(by):
    """The price from what the arms really did: deaths = rate x (exposed seconds - price / odds x aimed seconds), over the scenes."""
    def points(sample, span, w):
        out = {}
        for g in SCENES:
            if g[0] == "U" and span > 10:
                continue
            side = {}
            for name, arms in (("run", RUN), ("stay", NEITHER), ("answer", ANSWER)):
                ms = [m for m in sample if m["group"] == g and all(any(s["arm"] in a for s in m["squads"]) for a in (RUN, NEITHER))]
                men = [u[span] for m in ms for s in m["squads"] if s["arm"] in arms for u in s["men"] if 5 in u]
                if not men:
                    continue
                life = sum(d["life"] for d in men)
                side[name] = (span * sum(w[k] * d["secs"].get(k, 0) for d in men for k in w) / life, span * sum(d["secs"].get("aimed", 0) for d in men) / life,
                              mean(s["dead"] for m in ms for s in m["squads"] if s["arm"] in arms))
            out[g] = tuple(b - a for a, b in zip(side["run"], side["stay"]))
        return out

    odds = lambda g: 1.0 if g == "six" else 0.5
    def fit(pts):
        a = [[sum(e * e for e, _, _ in pts), -sum(e * f for e, f, _ in pts)], [-sum(e * f for e, f, _ in pts), sum(f * f for _, f, _ in pts)]]
        return solve(a, [sum(e * d for e, _, d in pts), -sum(f * d for _, f, d in pts)])
    for title, w in (("the design's weights", DESIGN), ("the weights estimated again", AGAIN)):
        print(f"\nStaying less running, by {title}: seconds of exposure and aimed seconds he had while alive, scaled to the interval; deaths to the end")
        for span in (10, 20):
            pts = points([m for g in SCENES for m in by[g]], span, w)
            print(f"  {span} s  " + "  ".join(f"{g} {e:+.1f}/{f:+.1f}/{d:+.2f}" for g, (e, f, d) in pts.items()))
        for worthless in (False, True):
            for span in SPANS:
                def go(sample):
                    even, odd = ({g: (e, 0 if worthless and g[0] == "U" else f / odds(g), d) for g, (e, f, d) in points([m for m in sample if m["mission"] % 2 == r], span, w).items()} for r in (0, 1))
                    rate, priced = fit(list(even.values()))
                    miss = sum((d - rate * e + priced * f) ** 2 for e, f, d in odd.values()) / len(odd)
                    flat = sum(d ** 2 for _, _, d in odd.values()) / len(odd)
                    right = sum((rate * e - priced * f < 0) == (d < 0) for e, f, d in odd.values())
                    return [rate, priced / rate if abs(rate) > 1e-9 else float("nan"), miss ** 0.5, flat ** 0.5, right, len(odd)]
                sample = [m for g in SCENES for m in by[g]]
                v = go(sample)
                rng = random.Random(1)
                panels = defaultdict(list)
                for m in sample:
                    panels[m["panel"], m["mission"] % 2].append(m)
                draws = [go([m for ms in panels.values() for m in rng.choices(ms, k=len(ms))]) for _ in range(60)]
                q = lambda k: "[{:+.2f}, {:+.2f}]".format(*(sorted(d[k] for d in draws)[j] for j in (1, 58)))
                print(f"  {span:2d} s{', worthless shots priced 0' if worthless else '':28s} deaths a second of exposure {v[0]:+.3f} {q(0)}, price at even odds {v[1]:+.2f} {q(1)}; "
                      f"on the odd missions misses by {v[2]:.3f} (saying no difference: {v[3]:.3f}), right sign {v[4]} of {v[5]}")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("panels", type=Path)
    parser.add_argument("--part", default="all")
    args = parser.parse_args()
    ms, slow = fights.every(look, args.panels, SCENES)
    by = {g: [m for m in ms if m["group"] == g] for g in SCENES}
    print(len(ms), "missions,", len(slow), "left out for their frame rate")
    for name, part in (("arms", part_arms), ("flip", part_flip), ("weak", part_weak), ("price", part_price), ("rule", part_rule), ("fit", part_fit)):
        if args.part in (name, "all"):
            print()
            part(by)


if __name__ == "__main__":
    main()
