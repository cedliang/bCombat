"""Tables of the firing range. The unit is the shooter: intervals are 95 % bootstraps over shooters, not over rounds.

    python3 -I read.py aim LOG...        rounds, hits, hits a round, first hit, spread of the rounds
    python3 -I read.py spot LOG...       time to know of the target
    python3 -I read.py reach LOG...      how many of the soldiers knew the man, by distance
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
                # What the whole mission changes goes to the end of the cell's name.
                d["cell"] += "/bCombat loaded" * (meta["arm"] == "bcombat") + f"/{meta['difficulty']}" * (meta["difficulty"] != "Regular")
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
    if int(d["checks"]) == 0 or not d["tgt"]:
        return "shooter or target missing"  # early missions ran into the engine's limit of 288 groups a side
    want, tol = float(d["set"]), 0.0021 if d["cell"].split("/")[7] == "hc" else 0.0002
    if float(d["lo"]) < want - tol or float(d["hi"]) > want + tol or int(d["checks"]) < 500:
        return "skill moved"
    if d["tgt"] != "STAND":
        return "target not standing"
    if float(d["ka0"]) > 0:
        return "knew the target before the start"
    if int(d["shots"]) != len(d["v"]):
        return "shot rows missing"
    if d["cell"].startswith("aim") and "armaSuppression" not in d["cell"] and float(d["supMax"]) > 0.01:
        return "suppressed by a neighbour's round"
    if any(abs(s[1]) > 100 for s in d["v"]):
        return "fired at something else"
    return None


def cells(paths):
    good, out = defaultdict(list), defaultdict(lambda: defaultdict(int))
    for p in paths:
        for d in load(p)[1].values():
            why = bad(d)
            key = d["cell"]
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


def reach(paths):
    scenes = defaultdict(lambda: defaultdict(dict))
    for k, g in cells(paths)[0].items():
        x = k.split("/")
        if x[0] == "spot" and g:
            scenes["/".join(x[4:])][float(x[2])][int(x[3])] = f"{sum(float(d['tUnit']) >= 0 for d in g)}/{len(g)}"
    for scene, t in sorted(scenes.items()):
        print(scene, "| spotDistance | soldiers who knew him within the window, by distance in m")
        for v, row in sorted(t.items()):
            print(f"  {v} |", "  ".join(f"{m}: {n}" for m, n in sorted(row.items())))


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


def curves(paths, cover, sub="aimingAccuracy", tail=()):
    """{range: {value: [(rounds, hits) a shooter]}} of the server's crouched shooters, no mods, at Regular or at the difficulty in tail."""
    c = defaultdict(dict)
    for k, g in cells(paths)[0].items():
        x = k.split("/")
        if x[0] == "aim" and x[1] == sub and x[4:] == [cover, "MIDDLE", "west", "srv", *tail]:
            c[int(x[3])][float(x[2])] = [(len(d["v"]), hits(d)) for d in g]
    return c


def at(points, a):
    """Hits a round at aim a, straight between the measured values."""
    xs = sorted(points)
    a = min(max(a, xs[0]), xs[-1])
    for x, y in zip(xs, xs[1:]):
        if a <= y:
            return points[x] + (points[y] - points[x]) * (a - x) / (y - x)


def draw(curve, rng=None, falling=False):
    """Hits a round at each measured value, made to never fall as it rises, or to never rise (pooled neighbours, weighted by rounds)."""
    blocks = []
    for a, rows in sorted(curve.items(), reverse=falling):
        r = rng.choices(rows, k=len(rows)) if rng else rows
        blocks.append([[a], sum(h for _, h in r), sum(n for n, _ in r)])
        while len(blocks) > 1 and blocks[-2][1] / blocks[-2][2] > blocks[-1][1] / blocks[-1][2]:
            x = blocks.pop()
            blocks[-1] = [blocks[-1][0] + x[0], blocks[-1][1] + x[1], blocks[-1][2] + x[2]]
    return {a: h / n for xs, h, n in blocks for a in xs}


def penalty(paths):
    rng = random.Random(7)
    print("scene | Arma's suppression in the formula | level: aim, hits a round, share of the normal hits a round (95 %)")
    for cover, tail in (("open", ()), ("wall", ()), ("open", ("Veteran",))):
        for r, curve in sorted(curves(paths, cover, tail=tail).items()):
            for native in (0, 1):
                row = []
                for level in (0, 25, 50, 75, 100):
                    a, p = penalty_aim(level, native), draw(curve)
                    b = sorted(at(q, a) / at(q, 0.5) for q in (draw(curve, rng) for _ in range(1000)))
                    row.append(f"{level}: {a:.2f}, {at(p, a):.3f}, {at(p, a) / at(p, 0.5):.2f} ({b[25]:.2f}-{b[974]:.2f})")
                print(" ".join((cover, f"{r} m", *tail)), "|", native, "|", " | ".join(row))


def fire(paths):
    """The lanes of the fire-effect study (case F1, 20 to 40 s): hits a round they lost, against what bCombat's lowered aim,
    Arma's own suppression and the two multiplied predict from the range. The study logged both as means over 5 s."""
    log, paths = paths[0], paths[1:]
    lanes = defaultdict(lambda: defaultdict(dict))
    for line in open(log, errors="replace"):
        m = re.search(r"\[FE\] bin (.*)$", line)
        if m:
            d = dict(KV.findall(m[1]))
            lanes[d["cell"]][d["lane"]][int(d["bin"])] = {k: float(d[k]) for k in ("shots", "hits", "level", "sup", "ownCover")}
    aims, sups = curves(paths, "open"), curves(paths, "open", "armaSuppression")

    def rate(tables, r, a):
        """Between the two nearest measured ranges."""
        lo = max((x for x in tables if x <= r), default=min(tables))
        hi = min((x for x in tables if x >= r), default=max(tables))
        p, q = at(tables[lo], a), at(tables[hi], a)
        return p if lo == hi else p + (q - p) * (r - lo) / (hi - lo)

    under = [(int(c.split("/")[0]), list(l.values())) for c, l in lanes.items() if c.split("/")[1] not in ("none", "cover") and int(c.split("/")[0]) <= 200]
    ctrl = {int(c.split("/")[0]): list(l.values()) for c, l in lanes.items() if c.split("/")[1] == "none"}

    def run(ta, ts, under, ctrl, own, lo=-9, hi=999):
        H = E = A = N = B = 0
        for r, ls in under:
            c = [b for l in ctrl[r] for i, b in l.items() if 4 <= i < 8]
            base = sum(b["hits"] for b in c) / sum(b["shots"] for b in c)
            for b in (l[i] for l in ls for i in range(4, 8) if lo <= l[i]["level"] < hi):
                e = (b["shots"] - (b["ownCover"] if own else 0)) * base   # hits these rounds would have made at the control's rate
                a = rate(ta, r, penalty_aim(b["level"], b["sup"])) / rate(ta, r, 0.5)
                n = rate(ts, r, b["sup"]) / rate(ts, r, 0)
                H, E, A, N, B = H + b["hits"], E + e, A + e * a, N + e * n, B + e * a * n
        return [x / E for x in (H, A, N, B)]
    rng = random.Random(7)
    for own in (False, True):
        tabs = lambda g: ({r: draw(c, g) for r, c in aims.items()}, {r: draw(c, g, True) for r, c in sups.items()})
        m = run(*tabs(None), under, ctrl, own)
        reps = [run(*tabs(rng), [(r, rng.choices(l, k=len(l))) for r, l in under], {r: rng.choices(l, k=len(l)) for r, l in ctrl.items()}, own) for _ in range(1000)]
        print("without rounds into his own barrier" if own else "all rounds", "| hits a round, share of the control")
        for i, name in enumerate(("measured", "bCombat's lowered aim alone", "Arma's suppression alone", "both")):
            q = sorted(x[i] for x in reps)
            print(f"  {name}: {m[i]:.2f} ({q[25]:.2f}-{q[974]:.2f})" + (f", share of the loss (log) {math.log(m[i]) / math.log(m[0]):.2f}" if i else ""))
        for lo, hi in ((0, 15), (15, 30), (30, 101)) if any(b["level"] > 0 for _, ls in under for l in ls for b in l.values()) else ():
            m = run(*tabs(None), under, ctrl, own, lo, hi)
            print(f"  level {lo} to {hi - 1}: {sum(l[i]['shots'] for _, ls in under for l in ls for i in range(4, 8) if lo <= l[i]['level'] < hi):.0f} rounds, measured {m[0]:.2f}, both {m[3]:.2f}")


if __name__ == "__main__":
    {"aim": aim, "spot": spot, "reach": reach, "checks": checks, "penalty": penalty, "fire": fire}[sys.argv[1]](sys.argv[2:])
