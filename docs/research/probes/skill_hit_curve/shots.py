"""Why rounds fired under fire miss: the per-shot rows of fire_shots.py against the range's curves.

    python3 -I shots.py share FIRE_LOG...                      hits a round under fire as a share of the control
    python3 -I shots.py by FIRE_LOG...                         the same by posture change, pause, swing of the weapon and Arma's suppression
    python3 -I shots.py posture POSTURE_LOG...                 the scheduled arms: hits a round by time since the change
    python3 -I shots.py explain FIRE_LOG... -- RANGE_LOG... -- POSTURE_LOG...   the loss, shot by shot, and what each cause takes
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
            n = 0
            for i, s in enumerate(shots):
                n = 1 if s["gap"] > 1.9 else n + 1  # rounds since the last pause
                s["nth"] = n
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
GROUPS = [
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
    """{(barrier or open, arm): [(range, rounds, lane)]}, from 5 s on, when the first rounds of the mission are over."""
    out = defaultdict(list)
    for x in load(paths):
        parts = x["cell"].split("/")
        out[("open" if "open" in parts else "barrier", int(parts[2].split("x")[1]) % 4)].append((x["r"], [s for s in x["shots"] if s["t"] >= 5], x["id"]))
    return out


def posture(paths):
    arms = schedule(paths)
    for where in ("barrier", "open"):
        ctrl = arms[(where, 1)]
        print(where, "| control", {r: round(x, 3) for r, x in sorted(base(ctrl, "any").items())}, "|", len(ctrl), "lanes", sum(len(w) for _, w, _ in ctrl), "rounds")
        for arm in (2, 3, 0):
            field, edges = ("nth", (1, 2, 3, 4, 6, 1e9)) if arm == 3 else ("dStance", SINCE)
            for k, st in enumerate(("prone", "crouched", "standing")):
                rows = [(r, [s for s in w if s["stance"] == k], i) for r, w, i in arms[(where, arm)]]
                if sum(len(w) for _, w, _ in rows) < 20:
                    continue
                print(f"  {ARMS[arm]}, rounds fired {st}, by", "rounds since the pause" if arm == 3 else "seconds since the change")
                for lo, hi in list(zip(edges, edges[1:])) + [(edges[0], edges[-1])]:
                    cut = [(r, [s for s in w if lo <= s[field] < hi], i) for r, w, i in rows]
                    n = sum(len(w) for _, w, _ in cut)
                    if n:
                        f = lambda u, c: sum(s["any"] for _, w, _ in u for s in w) / max(sum(base(c, "any")[r] * len(w) for r, w, _ in u), 1e-9)
                        a, z = interval(f, cut, ctrl, 300)
                        wall = sum(s["result"] == 2 for _, w, _ in cut for s in w)
                        print(f"    {lo:g} to {hi:g}: {n} rounds, share {f(cut, ctrl):.2f} ({a:.2f}-{z:.2f}), {wall} into the barrier")


if __name__ == "__main__":
    {"share": share, "by": by, "posture": posture}[sys.argv[1]](sys.argv[2:])
