"""One mission of the arms probe as soldiers, runs to cover and seconds of state. Imported by the other readers here.

It reads the [FCA] records that ../first_contact/arms/arms.sqf writes, through read_arms.read. All times in what it
returns count from the ambushers' first round. It writes nothing.
"""
from bisect import bisect_right
from concurrent.futures import ProcessPoolExecutor
from math import atan2, cos, degrees, hypot, radians, sin
from multiprocessing import get_context
from pathlib import Path
import random
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "first_contact" / "arms"))
import read_arms  # noqa: E402

GROUPS = {
    "K80": "P1a P1b P1c P1d P2a P2b P2c P2d P4a P4b P5a P5b P7a P7b", "K200": "P3a P3b P6a P6b", "K300": "V2a V2b",
    "U80": "U1a U1b U1c U1d", "U200": "V1a V1b", "open": "X1a X1b", "tall": "X2a X2b", "advance": "X3a X3b", "six": "X4a X4b"}
FACING = radians(35)          # from the squad to the ambushers, arms.sqf's _bearing
FINE = 20                     # the probe samples every 0.3 s for this long after contact, then once a second
STILL = 0.5                   # m/s
RECENT = 0.35                 # s, the oldest sample that may stand for the moment of a request
# Where a man stops behind a barrier, seen from its middle, as calibrated on the men who arrived (runs.py --part places):
# (metres toward the enemy, how far to a side of the middle the place may lie: he takes the nearest point of it).
PLACE = {"cover": (-1.1, 0.9), "tall": (-1.1, 0.0)}
# Seconds to be 0.5 m and 2 m nearer from rest, ahead, beside and behind (../body_floor/results.tsv, part D, server, 60 cap:
# the hop of 5 m by bCombat's soldier, doMove by Arma's), and metres a second after that. The design's own table.
START = {
    ("hop", "S"): ((0.94, 1.34), (0.99, 1.40), (1.00, 1.60)), ("hop", "C"): ((0.58, 1.07), (0.61, 1.05), (0.64, 1.24)),
    ("hop", "P"): ((1.46, 1.86), (1.46, 1.86), (1.45, 1.85)), ("doMove", "S"): ((0.55, 0.94), (1.06, 1.70), (2.19, 3.15)),
    ("doMove", "C"): ((0.60, 1.07), (1.58, 2.00), (2.26, 3.12)), ("doMove", "P"): ((1.53, 2.35), (2.17, 2.51), (2.43, 3.36))}
PACE = {"hop": 2.9, "doMove": 3.9}


def missions(root, groups):
    """(group, panel, file) for every log of the groups named."""
    return [(g, p, f) for g in groups for p in GROUPS[g].split() for f in sorted((Path(root) / p).glob("*.rpt"))]


def barrier(x, y):
    """The middle of the barrier that arms.sqf puts in front of a soldier who stands at x, y when the fight starts."""
    x, y = x + 6 * sin(FACING), y + 6 * cos(FACING)
    return x + 1.5 * sin(FACING + radians(90)), y + 1.5 * cos(FACING + radians(90))


def off_barrier(b, ahead, right):
    return (b[0] + ahead * sin(FACING) + right * cos(FACING), b[1] + ahead * cos(FACING) - right * sin(FACING))


def in_barrier(b, x, y):
    dx, dy = x - b[0], y - b[1]
    return dx * sin(FACING) + dy * cos(FACING), dx * cos(FACING) - dy * sin(FACING)


def turn(heading, dx, dy):
    """Degrees from a heading to a direction, 0 ahead to 180 behind."""
    return abs((degrees(atan2(dx, dy)) - heading + 180) % 360 - 180)


def position(rows, times, t):
    """Where he was at t, between two samples; past the last one, where he was last seen."""
    k = bisect_right(times, t) - 1
    if k < 0:
        return rows[0]["px"], rows[0]["py"]
    a = rows[k]
    if k + 1 == len(rows):
        return a["px"], a["py"]
    b = rows[k + 1]
    f = (t - a["t"]) / max(1e-6, b["t"] - a["t"])
    return a["px"] + f * (b["px"] - a["px"]), a["py"] + f * (b["py"] - a["py"])


def load(job):
    """A mission: its frame rate and its squads, or None if it fell under the study's frame floor."""
    group, panel, path = job
    squads = read_arms.read(path)
    meta = squads[0]["meta"]
    if not meta.get("ok", True) or min(s["perf"][0] for s in squads) < (55 if meta["fps"] == 60 else 27):
        return dict(group=group, panel=panel, mission=squads[0]["mission"], fps=meta["fps"], slow=True, squads=[])
    kind = "open" if meta["scene"].startswith("open") else "tall" if meta["scene"].startswith("tall") else "cover"
    out = []
    for s in squads:
        foes = list(read_arms.foes_of(s))
        start = min((min(v) for (k, i), v in s["ev"].items() if k == "shot" and i >= 10 and v), default=None)
        if start is None:
            continue
        ev = lambda what, i: sorted(t - start for t in s["ev"].get((what, i), []))
        men = []
        for i in range(6):
            rows = [r for r in s["rows"] if r["idx"] == i]
            for r in rows:
                r["t"] -= start
            died = min(ev("death", i), default=None)
            # One round can raise the hit event several times at once. A hit is a moment, as in the study's table of rates.
            alive = lambda ts: ts if died is None else [t for t in ts if t <= died + 0.011]
            men.append(dict(i=i, rows=rows, times=[r["t"] for r in rows], died=died, shots=alive(ev("shot", i)), hits=sorted(set(alive(ev("taken", i)))),
                            parts=alive(ev("taken", i)), passes=alive(ev("pass", i)), notes=[(t - start, text.split("|")) for t, text in s["notes"].get(i, [])]))
        squad = dict(arm=s["arm"], lane=s["lane"], men=men, kind=kind, foes=len(foes), end=meta["window"] - start,
                     foe_deaths=sorted(min(ev("death", i)) for i in foes if ev("death", i)), foe_shots=sorted(t for i in foes for t in ev("shot", i)),
                     foe_hits=sorted(t for i in foes for t in ev("taken", i)), foe_sup=[(t - start, v) for t, v in s["asup"]],
                     barriers=[] if kind == "open" else [barrier(m["rows"][0]["px"], m["rows"][0]["py"]) for m in men if m["rows"]])
        for m in men:
            m["runs"] = runs(squad, m)
        out.append(squad)
    return dict(group=group, panel=panel, mission=squads[0]["mission"], fps=meta["fps"], slow=False, window=meta["window"], squads=out)


def foes_alive(squad, t):
    return squad["foes"] - bisect_right(squad["foe_deaths"], t)


def runs(squad, m):
    """Every request to run to cover, joined with what the log holds about it."""
    out = []
    cover = [(t, f) for t, f in m["notes"] if f[0] == "cover"]
    for k, (t, f) in enumerate(cover):
        if f[1] != "requested":
            continue
        words = f[3].split()
        r = dict(t=t, i=m["i"], logged=int(words[0]), height=words[3] if len(words) > 3 else "", intent=words[4] if len(words) > 4 else "",
                 first=None, why="", orders=0, end="window", ended=squad["end"], foes=foes_alive(squad, t))
        for t2, g in cover[k + 1:]:
            if g[1] == "moving":
                r["orders"] += 1
                if r["first"] is None:
                    r["first"], r["issued"] = ("hop" if g[2] == "direct hop" else g[2]), t2
                    r["why"] = g[3].partition("no hop (")[2].rstrip(")") if "no hop" in g[3] else ""
            elif g[1] in ("holding", "arrived"):
                r["end"], r["ended"] = "arrived", t2
                break
            elif g[1] in ("abandoned", "released", "departed"):
                dead = g[3] == "dead" or (m["died"] is not None and t2 >= m["died"])
                r["end"], r["ended"], r["why_end"] = ("dead" if dead else "called off"), t2, g[3]
                break
            elif g[1] == "requested":
                r["end"], r["ended"], r["why_end"] = "called off", t2, "new request"
                break
        if m["died"] is not None and m["died"] <= r["ended"]:
            r["end"], r["ended"] = "dead", m["died"]
        k0 = bisect_right(m["times"], t) - 1
        last = m["rows"][k0] if k0 >= 0 else None
        if last is not None and t - last["t"] <= RECENT:
            r.update(stance=last["stance"], speed=last["speed"], dir=last["dir"], seen=last["seen"], sees=last["sees"], know=last["know"], level=last["level"])
        if m["rows"]:
            r["at"] = x, y = position(m["rows"], m["times"], t)
            place(squad, r)
            if "to" in r:
                # Metres gained toward the place, from the samples of the run.
                r["gain"] = [(q["t"] - t, r["dist"] - hypot(r["to"][0] - q["px"], r["to"][1] - q["py"]))
                             for q in m["rows"] if t < q["t"] <= max(r["ended"], t + 2)]
        out.append(r)
    return out


def place(squad, r):
    """The place he was sent to: behind the barrier whose distance fits the logged one best. Only facts of the moment."""
    x, y = r["at"]
    fits = []
    for n, b in enumerate(squad["barriers"]):
        ahead, side = PLACE[squad["kind"]]
        px, py = off_barrier(b, ahead, max(-side, min(side, in_barrier(b, x, y)[1])))
        d = hypot(px - x, py - y)
        fits.append((abs(d - r["logged"]), d, n, (px, py)))
    fits.sort()
    if not fits or fits[0][0] > 1.0:
        return
    r["to"], r["dist"], r["barrier"] = fits[0][3], fits[0][1], fits[0][2]
    r["alone"] = len(fits) < 2 or fits[1][0] > 1.0
    if "dir" in r:
        r["bearing"] = turn(r["dir"], r["to"][0] - x, r["to"][1] - y)


def price(method, stance, bearing, dist):
    """Seconds the design gives a run of this length from rest."""
    cells = START[method if method == "hop" else "doMove", stance]
    f = min(bearing, 179.9) / 90
    a, b = cells[int(f)], cells[int(f) + 1]
    half, two = (x + (f - int(f)) * (y - x) for x, y in zip(a, b))
    if dist >= 2:
        return two + (dist - 2) / PACE["hop" if method == "hop" else "doMove"]
    return half + max(0, dist - 0.5) / 1.5 * (two - half)


EDGES = (0, 1, 2, 3, 5, 7, 10, 15, 20, 30, 45, 60)


def segments(squad, m, lo=0.0, hi=1e9):
    """His life from lo to hi in pieces: (from, to, sample, on a run, in a hold, ambushers alive).

    Cut at every sample, at the start and end of runs and holds, at each ambusher's death and at the edges of time.
    A sample stands until the next one; after the last one he is taken to stay as he was until he dies or the log ends.
    """
    if not m["rows"]:
        return
    hi = min(hi, squad["end"], m["died"] if m["died"] is not None else squad["end"])
    lo = max(lo, m["rows"][0]["t"])
    spans, held = [(r["t"], r["ended"]) for r in m["runs"]], []
    for t, f in m["notes"]:
        if f[0] != "cover":
            continue
        if f[1] in ("holding", "retained"):
            if not held or held[-1][1] is not None:
                held.append([t, None])
        elif f[1] in ("released", "departed", "requested") and held and held[-1][1] is None:
            held[-1][1] = t
    held = [(a, 1e9 if b is None else b) for a, b in held]
    cuts = sorted({t for t in [lo, hi, *m["times"], *(x for ab in spans + held for x in ab), *squad["foe_deaths"], *EDGES] if lo <= t <= hi})
    k = bisect_right(m["times"], lo) - 1
    for a, b in zip(cuts, cuts[1:]):
        while k + 1 < len(m["times"]) and m["times"][k + 1] <= a + 1e-9:
            k += 1
        mid = (a + b) / 2
        yield a, b, m["rows"][max(k, 0)], any(x <= mid < y for x, y in spans), any(x <= mid < y for x, y in held), foes_alive(squad, mid)


def state(row, running, held):
    """The states of the study's table, cut finer. "sees" means that he sees and knows an ambusher."""
    if running:
        return "run"
    sees = row["sees"] > 0 and row["know"] >= 3.9
    if held:
        return "held, sees" if sees else "held, blind"
    if row["speed"] >= STILL:
        return "walking"
    return {"S": "stands", "C": "kneels", "P": "lies"}[row["stance"]] + (", sees" if sees else ", blind") if row["stance"] in "SCP" else "other"


def pour(times, segs):
    """How many of these moments fall into each piece; a moment on an edge belongs to the piece that ends there."""
    out = [0] * len(segs)
    if segs:
        ends = [s[1] for s in segs]
        for t in times:
            k = bisect_right(ends, t - 1e-9)
            if t > segs[0][0] - 1e-9:
                out[min(k, len(segs) - 1)] += k < len(segs) or t <= ends[-1] + 0.011
    return out


def every(fn, root, groups, jobs=12):
    """fn(mission) for every mission that keeps its frame rate, and the names of those that do not."""
    work = missions(root, groups)
    with ProcessPoolExecutor(jobs, mp_context=get_context("fork")) as pool:
        got = list(pool.map(_Call(fn), work, chunksize=4))
    slow = [f"{j[1]}/{g[1]}" for j, g in zip(work, got) if g[0] is None]
    return [g[0] for g in got if g[0] is not None], slow


class _Call:
    def __init__(self, fn):
        self.fn = fn

    def __call__(self, job):
        m = load(job)
        return (None, m["mission"]) if m["slow"] else (self.fn(m), m["mission"])


def resample(items, fn, n=400, seed=1, by=lambda m: m["panel"]):
    """fn over the items, and its standard error from drawing missions again inside their panel. fn may return a list."""
    rng = random.Random(seed)
    panels = {}
    for m in items:
        panels.setdefault(by(m), []).append(m)
    value = fn(items)
    many = isinstance(value, (list, tuple))
    draws = []
    for _ in range(n):
        got = fn([m for ms in panels.values() for m in rng.choices(ms, k=len(ms))])
        draws.append(got if many else [got])
    out = []
    for col in zip(*draws):
        xs = [x for x in col if x is not None and x == x]
        mu = sum(xs) / max(1, len(xs))
        out.append((sum((x - mu) ** 2 for x in xs) / max(1, len(xs) - 1)) ** 0.5 if len(xs) > n / 2 else float("nan"))
    return (value, out) if many else (value, out[0])

