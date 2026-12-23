"""Tables of the firing range. The unit is the shooter: intervals are 95 % bootstraps over shooters, not over rounds.

    python3 -I read.py aim LOG...        rounds, hits, hits a round, first hit, spread of the rounds
    python3 -I read.py spot LOG...       time to know of the target
    python3 -I read.py checks LOG...     did the skill hold, frame rate, suppression, the difficulty's table
    python3 -I read.py penalty LOG...    hits a round at bCombat's suppression levels, from the aim cells
    python3 -I read.py fire FIRE_EFFECT_LOG LOG...   the same penalty on the lanes of the fire-effect study
Several logs are pooled by cell. Lanes that fail a check are counted and left out.
"""
from collections import defaultdict
import json
import math
import random
import re
import statistics as st
import sys

KV = re.compile(r"(\w+)=(\S*)")
SEC = 30


def load(path):
    with open(path, errors="replace") as f:
        meta = json.loads(f.readline())
        lanes, extra = {}, []
        for line in f:
            m = re.search(r"\[SHC\] (\w+)[ =](.*)$", line.rstrip().rstrip('"'))
            if not m:
                continue
            kind, body = m.groups()
            if kind == "lane":
                d = dict(KV.findall(body))
                d["cell"], d["log"], d["v"], d["hc"] = meta["cells"][d["id"]], path, [], meta["hc"]
                d["difficulty"] = meta["difficulty"]
                lanes[d["id"]] = d
            elif kind == "shots":
                d = dict(KV.findall(body))
                for s in d["v"].split(","):
                    t, hx, hz, r, stance, mode = s.split(":")
                    lanes[d["id"]]["v"].append((float(t), float(hx), float(hz), int(r), int(stance), mode))
            else:
                extra.append((kind, body))
    return meta, lanes, extra


def bad(d):
    """Why a lane does not count, or None."""
    want, tol = float(d["set"]), 0.0021 if d["cell"].split("/")[7] == "hc" else 0.0002
    if float(d["lo"]) < want - tol or float(d["hi"]) > want + tol or int(d["checks"]) < 500:
        return "skill moved"
    if d["tgt"] != "STAND":
        return "target not standing"
    if float(d["ka0"]) > 0:
        return "knew the target before the start"
    if int(d["shots"]) != len(d["v"]):
        return "shot rows missing"
    if d["cell"].startswith("aim") and float(d["supMax"]) > 0.01:
        return "suppressed by a neighbour's round"
    if any(abs(s[1]) > 100 for s in d["v"]):
        return "fired at something else"
    return None


def cells(paths):
    good, out = defaultdict(list), defaultdict(lambda: defaultdict(int))
    for p in paths:
        for d in load(p)[1].values():
            why = bad(d)
            key = d["cell"] + ("" if d["difficulty"] == "Regular" else "/" + d["difficulty"])
            if why:
                out[key][why] += 1
            else:
                good[key].append(d)
    return good, out


def order(key):
    k = key.split("/")
    return (k[0], k[1], k[4:], int(k[3]), float(k[2]))


def hits(d):
    return sum(s[3] in (1, 4) for s in d["v"])


def boot(rows, f, n=1000):
    rng = random.Random(7)
    b = []
    for _ in range(n):
        try:
            b.append(f(rng.choices(rows, k=len(rows))))
        except (ZeroDivisionError, st.StatisticsError):
            pass
    b.sort()
    return (b[int(.025 * len(b))], b[int(.975 * len(b))]) if b else (math.nan, math.nan)


def per_round(rows):
    return sum(map(hits, rows)) / sum(len(d["v"]) for d in rows)


def spread(rows, axis=1):
    """Standard deviation of the rounds' error in mrad, over all rounds of the cell."""
    return st.pstdev(s[axis] for d in rows for s in d["v"])


def aim(paths):
    good, out = cells(paths)
    print("cell | shooters counted/left out | rounds in 30 s | hits | hits a round (95 %) | first hit s, median | never hit | spread mrad across, up | mean up | rounds that struck cover")
    for k in sorted((k for k in set(good) | set(out) if k.startswith("aim")), key=order):
        g, o = good[k], dict(out[k])
        if not g or not sum(len(d["v"]) for d in g):
            print(k, "|", len(g), o, "| no rounds")
            continue
        lo, hi = boot(g, per_round)
        first = [float(d["firstHit"]) if float(d["firstHit"]) >= 0 else math.inf for d in g]
        shots = [s for d in g for s in d["v"]]
        print(f"{k} | {len(g)}/{sum(o.values())} {o or ''} | {st.mean(len(d['v']) for d in g):.1f} | {st.mean(map(hits, g)):.1f} | {per_round(g):.3f} ({lo:.3f}-{hi:.3f})"
              f" | {st.median(first):.1f} | {sum(x == math.inf for x in first)} | {spread(g):.1f}, {spread(g, 2):.1f} | {st.mean(s[2] for s in shots):+.1f} | {sum(s[3] == 2 for s in shots) / len(shots):.2f}")


def spot(paths):
    good, out = cells(paths)
    print("cell | soldiers counted/left out | known to him, median s (quartiles) | never within the window | seen by himself, median s | never saw him")
    for k in sorted((k for k in set(good) | set(out) if k.startswith("spot")), key=order):
        g = good[k]
        if not g:
            print(k, "| 0", dict(out[k]))
            continue
        when = lambda f: sorted(float(d[f]) if float(d[f]) >= 0 else math.inf for d in g)
        t, s = when("tUnit"), when("tSeen")
        q = [t[int(len(t) * f)] for f in (.25, .75)]
        never, unseen = (sum(x == math.inf for x in v) for v in (t, s))
        print(f"{k} | {len(g)}/{sum(out[k].values())} {dict(out[k]) or ''} | {st.median(t):.1f} ({q[0]:.1f}-{q[1]:.1f}) | {never} ({never / len(t):.0%}) | {st.median(s):.1f} | {unseen}")


def checks(paths):
    for p in paths:
        meta, lanes, extra = load(p)
        print("##", p.rsplit("/", 1)[-1], {k: meta[k] for k in ("arm", "hc", "build", "difficulty", "server_fps", "seed", "overlays")})
        for kind, body in extra:
            if kind != "wave":
                print("  ", kind, body)
        by = defaultdict(list)
        for d in lanes.values():
            by[(d["cell"].split("/")[7], d["cell"].split("/")[1], d["set"])].append(d)
        for k, g in sorted(by.items()):
            print("  held", k, "lanes", len(g), "min %.4f max %.4f" % (min(float(d["lo"]) for d in g), max(float(d["hi"]) for d in g)),
                  "frames read, fewest", min(int(d["checks"]) for d in g), "final", sorted({d["final"] for d in g}),
                  "supMax %.3f" % max(float(d["supMax"]) for d in g), "moved %.1f m" % max(float(d["disp"]) for d in g))
        st_ = defaultdict(int)
        for d in lanes.values():
            for s in d["v"]:
                st_[(d["cell"].split("/")[5], ("PRONE", "CROUCH", "STAND")[s[4]], )] += 1
        print("  rounds by posture", dict(st_), "left out", {w: sum(bad(d) == w for d in lanes.values()) for w in {bad(d) for d in lanes.values()} if w})


def penalty_aim(level, native=0.0, normal=0.5):
    """bcombat_fnc_suppression_apply_skills in addons/main/lib/suppression.sqf at 67a037c."""
    k = ((100 - max(0, min(100, level))) / 100) ** 1.33
    return max(normal * (1 - (1 - k) * (1 - 0.5 * native)), min(0.1, normal))


def penalty_spot(level, normal=0.5):
    return max(normal * ((100 - max(0, min(100, level))) / 100) ** 1.33, min(0.1, normal))


def curves(paths, cover):
    """{range: {aim value: [(rounds, hits) a shooter]}} of the server's crouched shooters at Regular."""
    c = defaultdict(dict)
    for k, g in cells(paths)[0].items():
        x = k.split("/")
        if x[0] == "aim" and x[1] == "aimingAccuracy" and x[4:] == [cover, "MIDDLE", "west", "srv"]:
            c[int(x[3])][float(x[2])] = [(len(d["v"]), hits(d)) for d in g]
    return c


def at(points, a):
    """Hits a round at aim a, straight between the measured values."""
    xs = sorted(points)
    a = min(max(a, xs[0]), xs[-1])
    for x, y in zip(xs, xs[1:]):
        if a <= y:
            return points[x] + (points[y] - points[x]) * (a - x) / (y - x)


def draw(curve, rng=None):
    out = {}
    for a, rows in curve.items():
        r = rng.choices(rows, k=len(rows)) if rng else rows
        out[a] = sum(h for _, h in r) / sum(n for n, _ in r)
    return out


def penalty(paths):
    rng = random.Random(7)
    for cover in ("open", "wall"):
        for r, curve in sorted(curves(paths, cover).items()):
            for native in (0, 1):
                print(f"{cover} {r} m, Arma's suppression {native}:", end="")
                for level in (17, 25, 50, 75, 100):
                    a = penalty_aim(level, native)
                    p = draw(curve)
                    b = sorted(at(q, a) / at(q, 0.5) for q in (draw(curve, rng) for _ in range(1000)))
                    print(f"  level {level} aim {a:.2f}: {at(p, a):.3f}, share of normal {at(p, a) / at(p, 0.5):.2f} ({b[25]:.2f}-{b[974]:.2f})", end="")
                print()


def fire(paths):
    """What the aim penalty alone predicts on the lanes of the fire-effect study (case F1, bCombat, 20 to 40 s), against what they lost."""
    log, paths = paths[0], paths[1:]
    lanes = defaultdict(lambda: defaultdict(dict))
    for line in open(log, errors="replace"):
        m = re.search(r"\[FE\] bin (.*)$", line)
        if m:
            d = dict(KV.findall(m[1]))
            lanes[d["cell"]][d["lane"]][int(d["bin"])] = {k: float(d[k]) for k in ("shots", "hits", "level", "sup", "ownCover")}
    curve = curves(paths, "open")
    ranges = sorted(curve)

    def rate(tables, r, a):
        """Between the two nearest measured ranges."""
        lo = max((x for x in ranges if x <= r), default=ranges[0])
        hi = min((x for x in ranges if x >= r), default=ranges[-1])
        p, q = at(tables[lo], a), at(tables[hi], a)
        return p if lo == hi else p + (q - p) * (r - lo) / (hi - lo)

    under = [(int(c.split("/")[0]), list(l.values())) for c, l in lanes.items() if c.split("/")[1] not in ("none", "cover") and int(c.split("/")[0]) <= 200]
    ctrl = {int(c.split("/")[0]): list(l.values()) for c, l in lanes.items() if c.split("/")[1] == "none"}

    def run(tables, under, ctrl, own):
        S = H = E = N = P = 0
        for r, ls in under:
            c = ctrl[r]
            cs = sum(b["shots"] for l in c for i, b in l.items() if 4 <= i < 8)
            ch = sum(b["hits"] for l in c for i, b in l.items() if 4 <= i < 8)
            for l in ls:
                for i in range(4, 8):
                    b = l[i]
                    n = b["shots"] - (b["ownCover"] if own else 0)
                    S += n
                    H += b["hits"]
                    E += n * ch / cs                       # hits these rounds would have made at the control's rate
                    P += n * ch / cs * rate(tables, r, penalty_aim(b["level"], b["sup"])) / rate(tables, r, 0.5)
        return H / E, P / E
    rng = random.Random(7)
    for own in (False, True):
        m, p = run({r: draw(curve[r]) for r in ranges}, under, ctrl, own)
        B = []
        for _ in range(1000):
            B.append(run({r: draw(curve[r], rng) for r in ranges}, [(r, rng.choices(l, k=len(l))) for r, l in under],
                         {r: rng.choices(l, k=len(l)) for r, l in ctrl.items()}, own))
        q = lambda i: (sorted(b[i] for b in B)[25], sorted(b[i] for b in B)[974])
        print(("without rounds into his own barrier" if own else "all rounds") + f": hits a round, share of the control, measured {m:.2f} ({q(0)[0]:.2f}-{q(0)[1]:.2f}),"
              f" expected from bCombat's lowered aim alone {p:.2f} ({q(1)[0]:.2f}-{q(1)[1]:.2f}), share of the loss (log) {math.log(p) / math.log(m):.2f}")


if __name__ == "__main__":
    {"aim": aim, "spot": spot, "checks": checks, "penalty": penalty, "fire": fire}[sys.argv[1]](sys.argv[2:])
