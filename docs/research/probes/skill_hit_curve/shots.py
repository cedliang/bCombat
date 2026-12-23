"""Why rounds fired under fire miss: the per-shot rows of fire_shots.py against the range's curves.

    python3 -I shots.py share FIRE_LOG...                      hits a round under fire as a share of the control
    python3 -I shots.py by FIRE_LOG...                         the same by posture change, pause, swing of the weapon and Arma's suppression
    python3 -I shots.py posture POSTURE_LOG...                 the scheduled arms: hits a round by rounds since the change
    python3 -I shots.py ledger FIRE_LOG... -- RANGE_LOG...     every lost hit put down to one cause or group of rounds
    python3 -I shots.py explain FIRE_LOG... -- RANGE_LOG... -- POSTURE_LOG...   the loss, shot by shot, and what each cause takes
    python3 -I shots.py rest FIRE_LOG... -- RANGE_LOG... -- POSTURE_LOG...      where the hits sit that these causes do not predict
The unit is the lane: intervals are 95 % bootstraps over lanes, those of the control, the range and the schedule included.
"""
from collections import defaultdict
import math
from pathlib import Path
import random
import re
import sys

sys.path.insert(0, str(Path(__file__).resolve().parent))
import read  # noqa: E402

F = ("t level sup supPeak aim stance unitPos anim dStance dEyes dMove eyes gap pass head chest muzzle hx hz result impact "
     "mode burst task cmd target height swing slew frames").split()
TEXT = {"anim", "mode", "task", "cmd", "target"}
FROM, TO = 20, 40


def load(paths):
    """[lane]: cell, range, control or under fire, and its rounds of the whole mission, each a dict."""
    out = []
    for p in paths:
        lanes = {}
        for line in open(p, errors="replace"):
            m = re.search(r"\[FES\] shot lane=(\S+) cell=(\S+) v=(\S+?)\"?$", line.rstrip())
            if m:
                v = m[3].split(",")
                assert len(v) == len(F), line
                s = {k: (x if k in TEXT else float(x)) for k, x in zip(F, v)}
                lanes.setdefault(m[1], [m[2], []])[1].append(s)
                continue
            m = re.search(r"\[FE\] lane lane=(\S+) cell=(\S+)", line)
            if m:
                lanes.setdefault(m[1], [m[2], []])
        for k, (cell, shots) in lanes.items():
            r, fire = cell.split("/")[:2]
            n = k = 0
            changed = None
            for s in shots:
                n = 1 if s["gap"] > 1.9 else n + 1  # rounds since the last pause
                at = s["t"] - s["dStance"]
                k = 1 if changed is None or abs(at - changed) > .06 else k + 1  # rounds since his stance last changed
                changed = at
                s["nth"], s["since"] = n, k if s["dStance"] < 90 else 999
                # As the fire-effect study counts: the first thing the round strikes is the enemy. The range also counts
                # a round whose event for the enemy came after another one.
                s["hit"], s["any"] = s["result"] == 1, s["result"] in (1, 4)
            out.append(dict(id=f"{p}:{k}", cell=cell, r=int(r), fire=fire, shots=shots))
    return out


def split(lanes):
    lanes = [x for x in lanes if x["r"] <= 200 and x["fire"] != "cover"]
    window = lambda x: [s for s in x["shots"] if FROM <= s["t"] < TO]
    return [(x["r"], window(x), x["id"]) for x in lanes if x["fire"] != "none"], [(x["r"], window(x), x["id"]) for x in lanes if x["fire"] == "none"]


def base(ctrl, how):
    n = defaultdict(lambda: [0, 0])
    for r, w, _ in ctrl:
        n[r][0] += sum(s[how] for s in w)
        n[r][1] += len(w)
    return {r: h / k for r, (h, k) in n.items()}


def resample(rng, rows):
    """Lanes drawn within their range."""
    by = defaultdict(list)
    for x in rows:
        by[x[0]].append(x)
    return [y for v in by.values() for y in rng.choices(v, k=len(v))]


def interval(f, under, ctrl, n=1000):
    rng, b = random.Random(7), []
    for _ in range(n):
        b.append(f(resample(rng, under), resample(rng, ctrl)))
    b.sort()
    return b[int(.025 * n)], b[int(.975 * n)]


def share(paths):
    under, ctrl = split(load(paths))
    for how in ("hit", "any"):
        def f(u, c):
            b = base(c, how)
            return sum(s[how] for _, w, _ in u for s in w) / sum(b[r] * len(w) for r, w, _ in u)
        lo, hi = interval(f, under, ctrl)
        print({"hit": "first strike is the enemy", "any": "enemy struck at all"}[how], f"| {len(under)} lanes under fire, {sum(len(w) for _, w, _ in under)} rounds;"
              f" {len(ctrl)} control lanes, {sum(len(w) for _, w, _ in ctrl)} rounds | control {({r: round(x, 3) for r, x in sorted(base(ctrl, how).items())})} | share {f(under, ctrl):.2f} ({lo:.2f}-{hi:.2f})")


SINCE = (0, 1, 2, 4, 8, 1e9)
ROUNDS = (1, 2, 3, 4, 7, 1e9)
GROUPS = [
    ("rounds since his stance changed", "since", ROUNDS),
    ("seconds since his stance changed", "dStance", SINCE),
    ("rounds since a pause of 1.9 s", "nth", (1, 2, 3, 4, 6, 1e9)),
    ("weapon's swing in the last 0.25 s, mrad", "slew", (0, 5, 10, 20, 50, 1e9)),
    ("Arma's suppression at the shot", "sup", (0, .001, .05, .15, .3, 2)),
    ("bCombat's level", "level", (-2, 1, 15, 30, 101)),
]


def by(paths):
    under, ctrl = split(load(paths))
    for name, rows in (("under fire", under), ("control", ctrl)):
        for title, field, edges in GROUPS:
            print(f"{name}, {title}")
            for lo, hi in zip(edges, edges[1:]):
                cut = [(r, [s for s in w if lo <= s[field] < hi], i) for r, w, i in rows]
                n = sum(len(w) for _, w, _ in cut)
                if not n:
                    continue
                def f(u, c):
                    b = base(c, "any")
                    return sum(s["any"] for _, w, _ in u for s in w) / max(sum(b[r] * len(w) for r, w, _ in u), 1e-9)
                a, z = interval(f, cut, ctrl, 400)
                print(f"  {lo:g} to {hi:g}: {n} rounds, share {f(cut, ctrl):.2f} ({a:.2f}-{z:.2f})")


ARMS = {1: "crouched throughout", 2: "crouched and prone by turns", 3: "holds fire by turns", 0: "crouched and standing by turns"}


def schedule(paths):
    """{(barrier or open, arm, under passes)}: [(range, rounds, lane)]}, from 5 s on, when the mission's first rounds are over.
    Passes come from 20 to 40 s. What a lane under passes fires outside that window is left out."""
    out = defaultdict(list)
    for x in load(paths):
        parts = x["cell"].split("/")
        fire = parts[1] != "none"
        arm = (round(float(parts[1]) * 1000) % 10 if fire else int(parts[2].split("x")[1])) % 4
        out[("open" if "open" in parts else "barrier", arm, fire)].append(
            (x["r"], [s for s in x["shots"] if (FROM <= s["t"] < TO if fire else s["t"] >= 5)], x["id"]))
    return out


def posture(paths):
    arms = schedule(paths)
    for where in ("barrier", "open"):
        ctrl = arms[(where, 1, False)]
        print(where, "| crouched, no passes:", {r: round(x, 3) for r, x in sorted(base(ctrl, "any").items())}, "|", len(ctrl), "lanes", sum(len(w) for _, w, _ in ctrl), "rounds")
        for fire in (False, True):
            for arm in (1, 2, 3, 0):
                field, edges = ("nth", ROUNDS) if arm == 3 else ("since", ROUNDS)
                for k, st in enumerate(("prone", "crouched", "standing")):
                    rows = [(r, [s for s in w if s["stance"] == k], i) for r, w, i in arms[(where, arm, fire)]]
                    if sum(len(w) for _, w, _ in rows) < 40:
                        continue
                    line = []
                    for lo, hi in [(edges[0], edges[-1])] + (list(zip(edges, edges[1:])) if arm != 1 else []):
                        cut = [(r, [s for s in w if lo <= s[field] < hi], i) for r, w, i in rows]
                        n = sum(len(w) for _, w, _ in cut)
                        if n:
                            def f(u, c):
                                b = base(c, "any")
                                return sum(s["any"] for _, w, _ in u for s in w) / max(sum(b[r] * len(w) for r, w, _ in u), 1e-9)
                            a, z = interval(f, cut, ctrl, 300)
                            line.append(f"{'all' if hi == edges[-1] and lo == edges[0] else f'{lo:g}+' if hi > 1e8 else f'{lo:g}' if hi == lo + 1 else f'{lo:g}-{hi - 1:g}'}: {f(cut, ctrl):.2f} ({a:.2f}-{z:.2f}) n{n}")
                    print(f"  {'passes' if fire else 'quiet '} | {ARMS[arm]}, fired {st} | " + " | ".join(line))


def bin_of(x, edges):
    return next(i for i, (lo, hi) in enumerate(zip(edges, edges[1:])) if lo <= x < hi)


def rate(tables, r, a):
    """Hits a round on the range at value a, between the two nearest distances."""
    lo = max((x for x in tables if x <= r), default=min(tables))
    hi = min((x for x in tables if x >= r), default=max(tables))
    p, q = read.at(tables[lo], a), read.at(tables[hi], a)
    return p if lo == hi else p + (q - p) * (r - lo) / (hi - lo)


def factor(rows, ctrl, key, ts=None):
    """{key of a round: its hits as a share of the crouched control at the same range}, from the scheduled arms.
    With ts, the range's curve of Arma's suppression, what the suppression at each shot costs is taken out first."""
    b, n = base(ctrl, "any"), defaultdict(lambda: [0, 0])
    for r, w, _ in rows:
        for s in w:
            n[key(s)][0] += s["any"]
            n[key(s)][1] += b[r] * (rate(ts, r, s["sup"]) / rate(ts, r, 0) if ts else 1)
    return {k: h / e for k, (h, e) in n.items()}


def since(s):
    """A posture and the rounds since it was taken; the seventh and later count as settled."""
    return int(s["stance"]), bin_of(s["since"], ROUNDS)


def explain(args):
    i, j = (k for k, a in enumerate(args) if a == "--")
    under, ctrl = split(load(args[:i]))
    aims, sups = read.curves(args[i + 1:j], "open"), read.curves(args[i + 1:j], "open", "armaSuppression")
    arms = schedule(args[j + 1:])
    behind, moving, passes = arms[("barrier", 1, False)], arms[("barrier", 2, False)], arms[("barrier", 2, True)]
    names = ("bCombat's lowered aim", "Arma's suppression at the shot", "change of posture")

    def run(u, c, ta, ts, g):
        b = base(c, "any")
        E = H = 0
        w8 = defaultdict(float)
        for r, w, _ in u:
            for s in w:
                e = b[r]
                a = rate(ta, r, s["aim"]) / rate(ta, r, .5)
                n, peak = (rate(ts, r, s[k]) / rate(ts, r, 0) for k in ("sup", "supPeak"))
                p = g.get(since(s), 1) if s["since"] < 7 or s["stance"] != 1 else 1
                E, H = E + e, H + s["any"]
                for m in range(8):
                    w8[m] += e * (a if m & 1 else 1) * (n if m & 2 else 1) * (p if m & 4 else 1)
                w8["peak"] += e * a * peak
        ln = {m: math.log(x / E) for m, x in w8.items()}
        # Each cause's part of the predicted loss, averaged over every order in which the three can be added.
        part = []
        for k in range(3):
            o = [m for m in range(3) if m != k]
            v = [(0, 1 / 3), (1 << o[0], 1 / 6), (1 << o[1], 1 / 6), ((1 << o[0]) | (1 << o[1]), 1 / 3)]
            part.append(sum(f * (ln[m | (1 << k)] - ln[m]) for m, f in v))
        h = math.log(H / E)
        return [H / E, w8[1] / E, w8[2] / E, w8[4] / E, w8[3] / E, w8["peak"] / E, w8[7] / E] + [x / h for x in part] + [1 - sum(part) / h]

    labels = ("measured", *names, "aim and Arma's suppression", "the same with Arma's highest suppression in the last second", "all three")
    labels += tuple(f"part of the loss: {n}" for n in names) + ("part of the loss: unnamed",)
    print(f"{len(under)} lanes under fire, {sum(len(w) for _, w, _ in under)} rounds; control {len(ctrl)} lanes, {sum(len(w) for _, w, _ in ctrl)} rounds")
    for title, rows, hot in (("posture as the schedule has it without passes", moving, False), ("posture as the schedule has it under passes, Arma's suppression taken out", passes, True)):
        if not rows:
            continue
        rng = random.Random(7)
        def one(g):
            pick = (lambda x: resample(g, x)) if g else (lambda x: x)
            ts = {r: read.draw(c, g, True) for r, c in sups.items()}
            return run(pick(under), pick(ctrl), {r: read.draw(c, g) for r, c in aims.items()}, ts, factor(pick(rows), pick(behind), since, ts if hot else None))
        m, reps = one(None), []
        for _ in range(500):
            try:
                reps.append(one(rng))
            except (KeyError, ZeroDivisionError, ValueError):
                pass  # a draw without a control lane at some range, or without a hit
        print(f"{title}: {len(rows)} lanes, {sum(len(w) for _, w, _ in rows)} rounds; {len(reps)} draws")
        for i, l in enumerate(labels):
            q = sorted(x[i] for x in reps)
            print(f"  {l}: {m[i]:.2f} ({q[int(.025 * len(q))]:.2f}-{q[int(.975 * len(q)) - 1]:.2f})")


def ledger(args):
    """Every hit lost against the control, put down once: to aim and Arma's suppression as the range has them at each shot,
    and what these leave to rounds into the barrier, then to the rounds since the last change of posture, then to the rest."""
    i = args.index("--")
    under, ctrl = split(load(args[:i]))
    aims, sups = read.curves(args[i + 1:], "open"), read.curves(args[i + 1:], "open", "armaSuppression")

    names = ["bCombat's lowered aim", "Arma's suppression", "into his barrier", "first round after a change of posture", "second and third", "fourth to sixth", "seventh and later"]

    def run(u, c, ta, ts):
        b, lost, n, e_, h_, p_ = base(c, "any"), [0.] * 7, [0] * 7, [0.] * 7, [0] * 7, [0.] * 7
        for r, w, _ in u:
            for s in w:
                e = b[r]
                a, m = rate(ta, r, s["aim"]) / rate(ta, r, .5), rate(ts, r, s["sup"]) / rate(ts, r, 0)
                p = e * a * m
                share = math.log(a) / math.log(a * m) if a * m < 1 else 0
                lost[0] += (e - p) * share
                lost[1] += (e - p) * (1 - share)
                k = 2 if s["result"] == 2 else 3 + bin_of(s["since"], (1, 2, 4, 7, 1e9))
                lost[k] += p - s["any"]
                n[k], e_[k], h_[k], p_[k] = n[k] + 1, e_[k] + e, h_[k] + s["any"], p_[k] + p
        t = sum(lost)
        return [x / t for x in lost], n, [h / e if e else math.nan for h, e in zip(h_, e_)], [p / e if e else math.nan for p, e in zip(p_, e_)], t / sum(e_)

    m = run(under, ctrl, {r: read.draw(c) for r, c in aims.items()}, {r: read.draw(c, None, True) for r, c in sups.items()})
    rng, reps = random.Random(7), []
    for _ in range(500):
        reps.append(run(resample(rng, under), resample(rng, ctrl), {r: read.draw(c, rng) for r, c in aims.items()}, {r: read.draw(c, rng, True) for r, c in sups.items()}))
    q = lambda f: "%.2f to %.2f" % (lambda v: (v[int(.025 * len(v))], v[int(.975 * len(v)) - 1]))(sorted(map(f, reps)))
    print(f"{len(under)} lanes, {sum(m[1])} rounds; lost {m[4]:.2f} ({q(lambda x: x[4])}) of the control's hits a round")
    print("cause or group | rounds | hits a round, share of the control | the same as aim and Arma's suppression predict | part of all lost hits (95 %)")
    for k, name in enumerate(names):
        print(f"  {name} | " + (f"{m[1][k]} | {m[2][k]:.2f} ({q(lambda x: x[2][k])}) | {m[3][k]:.2f}" if k > 1 else "all | |") + f" | {m[0][k]:.2f} ({q(lambda x: x[0][k])})")
    print(f"  the three groups after a change together | {sum(m[1][3:6])} | | | {sum(m[0][3:6]):.2f} ({q(lambda x: sum(x[0][3:6]))})")


def rest(args):
    """Where the hits sit that aim, Arma's suppression and the scheduled change of posture do not predict."""
    i, j = (k for k, a in enumerate(args) if a == "--")
    under, ctrl = split(load(args[:i]))
    aims, sups = read.curves(args[i + 1:j], "open"), read.curves(args[i + 1:j], "open", "armaSuppression")
    arms = schedule(args[j + 1:])
    behind, passes = arms[("barrier", 1, False)], arms[("barrier", 2, True)]
    groups = ["into his barrier", "first round after a change, crouched", "later rounds, weapon settled", "later rounds, weapon swinging more than 10 mrad", "prone or standing"]

    def run(g):
        pick = (lambda x: resample(g, x)) if g else (lambda x: x)
        ta, ts = {r: read.draw(c, g) for r, c in aims.items()}, {r: read.draw(c, g, True) for r, c in sups.items()}
        f, b = factor(pick(passes), pick(behind), since, ts), base(pick(ctrl), "any")
        n = [[0, 0., 0, 0.] for _ in groups]  # rounds, the control's hits, his hits, the hits predicted
        for r, w, _ in pick(under):
            for s in w:
                k = 0 if s["result"] == 2 else 4 if s["stance"] != 1 else 1 if s["since"] == 1 else 2 + (s["slew"] > 10)
                p = f.get(since(s), 1) if s["since"] < 7 or s["stance"] != 1 else 1
                a = rate(ta, r, s["aim"]) / rate(ta, r, .5) * rate(ts, r, s["sup"]) / rate(ts, r, 0)
                n[k] = [n[k][0] + 1, n[k][1] + b[r], n[k][2] + s["any"], n[k][3] + b[r] * a * p]
        lost = sum(x[1] - x[2] for x in n)
        return [(x[0], x[2] / x[1], x[3] / x[1], (x[3] - x[2]) / lost) for x in n] + [(sum(x[0] for x in n), 0, 0, sum(x[3] - x[2] for x in n) / lost)]

    m, rng, reps = run(None), random.Random(7), []
    for _ in range(500):
        try:
            reps.append(run(rng))
        except (KeyError, ZeroDivisionError):
            pass
    q = lambda k, c: "%.2f to %.2f" % (lambda v: (v[int(.025 * len(v))], v[int(.975 * len(v)) - 1]))(sorted(x[k][c] for x in reps))
    print("group | rounds | measured, share of the control | predicted | part of all lost hits left over (95 %)")
    for k, name in enumerate(groups):
        print(f"  {name} | {m[k][0]} | {m[k][1]:.2f} ({q(k, 1)}) | {m[k][2]:.2f} ({q(k, 2)}) | {m[k][3]:.2f} ({q(k, 3)})")
    print(f"  all | {m[-1][0]} | | | {m[-1][3]:.2f} ({q(-1, 3)})")


if __name__ == "__main__":
    {"share": share, "by": by, "posture": posture, "explain": explain, "ledger": ledger, "rest": rest}[sys.argv[1]](sys.argv[2:])
