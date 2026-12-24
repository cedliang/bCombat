"""Reads the lanes of run.py.  python3 -I read.py DIR... [--by name|fps] [--lanes NAME] [--trace MISSION:LANE]

A cover move runs from the order to the end of bCombat's cover task. Of the moves that did not arrive:
  never started   he never came 2 m nearer to the spot
  taken back      he came nearer, and the plan had left the spot when he turned away or the task ended, more than 5 m out
  pulled away     he came within 5 m, and the plan had left the spot when he turned away or the task ended
  stood           at the end he had stood for 3 s or more with the plan on the spot
  other           none of these
"""
import argparse
import collections
import json
import math
from pathlib import Path
import re
import statistics as st

ATTACK = {"ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"}


def num(x):
    return float(x)


def lanes(path):
    lines = path.read_text(errors="replace").splitlines()
    meta = json.loads(lines[0])
    parts = collections.defaultdict(dict)
    for line in lines[1:]:
        m = re.search(r"\[CUA\] (LANE|LOG|EVENTS|SAMPLES) (\d+) #(\d+)#(.*)$", line)
        if m:
            parts[(int(m[2]), m[1])][int(m[3])] = m[4]
        m = re.search(r"\[CUA\] PERF fps=([\d.]+) simPerWall=([\d.]+)", line)
        if m:
            meta["rate"], meta["sim"] = float(m[1]), float(m[2])
    text = {k: "".join(v[i] for i in sorted(v)) for k, v in parts.items()}
    for lane in sorted({k[0] for k in text}):
        get = lambda kind: json.loads(text[(lane, kind)])
        name, found, started, over, head = get("LANE")
        if found:
            yield Move(meta, lane, name, started, float(over), dict(head), get("LOG"), get("EVENTS"), text[(lane, "SAMPLES")])


class Move:
    def __init__(self, meta, lane, name, started, over, head, log, events, samples):
        self.meta, self.lane, self.name, self.started = meta, lane, name, started
        self.t0, self.head, self.log = num(head["t0"]), head, log
        self.spot, self.enemy = [list(map(num, head[k])) for k in ("spot", "enemy")]
        self.age = self.t0 - num(head["attackAt"])
        self.events = [(num(t), k, v) for t, k, v in events]
        self.samples = [(num(a), num(x), num(y), num(v), s, int(n)) for a, x, y, v, s, n in (p.split("/") for p in samples.split())]
        self.end = over if over > 0 else self.samples[-1][0]
        run = [s for s in self.samples if self.t0 <= s[0] <= self.end]
        self.run = run
        self.dist = [math.hypot(s[1] - self.spot[0], s[2] - self.spot[1]) for s in run]
        self.start = self.dist[0]
        near = min(self.dist)
        self.near, self.left = near, self.dist[-1]
        at = self.dist.index(near)
        self.near_at = run[at][0] - self.t0
        self.took = self.end - self.t0
        first = [s[0] for s in run if math.hypot(s[1] - run[0][1], s[2] - run[0][2]) >= 1]
        self.first = first[0] - self.t0 if first else None
        toward = [s[0] for s, d in zip(run, self.dist) if d <= self.start - 1]
        self.toward = toward[0] - self.t0 if toward else None
        self.still = sum(b[0] - a[0] for a, b in zip(run, run[1:]) if a[3] < 0.5)
        self.shots = run[-1][5] - run[0][5]
        # Rounds in the 35 s from the order, and when he first fired again after the move.
        whole = [s for s in self.samples if self.t0 <= s[0] <= self.t0 + 35]
        self.rounds = whole[-1][5] - whole[0][5]
        base = run[-1][5]
        self.fires = next((s[0] - self.end for s in self.samples if s[0] > self.end and s[5] > base), None)
        self.on = [(t, self.off(v) <= 2.5) for t, k, v in self.events if k == "plan"]
        # A new ATTACK: the plan is empty ("DoNotPlan") for a frame while the command still reads ATTACK.
        self.again = [t - self.t0 for t, k, v in self.events if k == "plan" and v[2] == "DoNotPlan" and t > num(head["attackAt"]) + 0.1]
        # The plan leaves the spot, after having been on it.
        self.leaves, was = [], False
        for t, on in self.on:
            if t >= self.t0 and t <= self.end and was and not on:
                self.leaves.append(t - self.t0)
            was = on and t >= self.t0 - 0.01
        self.ended = [e for e in log if e[2] in ("holding", "arrived", "abandoned")]
        self.arrived = any(e[2] in ("holding", "arrived") for e in log)
        self.why = "; ".join(e[4] for e in log if e[2] == "abandoned")
        self.via = [e[3] for e in log if e[2] == "moving"]
        self.kind = "arrived" if self.arrived else self.classify(at)

    def off(self, v):
        return math.hypot(num(v[0]) - self.spot[0], num(v[1]) - self.spot[1])

    def planned(self, t):
        on = False
        for when, value in self.on:
            if when <= t:
                on = value
        return on

    def classify(self, at):
        last = self.run[-1][0]
        back = next((s[0] for s, d in zip(self.run[at:], self.dist[at:]) if d > self.near + 1), last)
        tail = [s for s in self.run if s[0] >= last - 3]
        if self.near > self.start - 2:
            return "never started"
        if all(s[3] < 0.5 for s in tail) and self.planned(last):
            return "stood"
        if not self.planned(back):
            return "pulled away" if self.near <= 5 else "taken back"
        return "other"


def q(values, digits=1):
    values = sorted(v for v in values if v is not None)
    if not values:
        return "-"
    pick = lambda p: values[min(len(values) - 1, int(p * len(values)))]
    return f"{st.median(values):.{digits}f} [{pick(.1):.{digits}f}, {pick(.9):.{digits}f}]"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("dirs", nargs="+", type=Path)
    parser.add_argument("--by", default="name", help="name, fps, or both joined by a comma")
    parser.add_argument("--lanes")
    parser.add_argument("--trace")
    parser.add_argument("--list", action="store_true")
    args = parser.parse_args()
    moves, bad = [], 0
    for d in args.dirs:
        for f in sorted(d.glob("m*.rpt")):
            if not json.loads(f.open().readline())["ok"]:
                bad += 1
                continue
            moves += lanes(f)
    if args.lanes:
        moves = [m for m in moves if m.name in args.lanes.split(",")]
    if args.trace:
        mission, lane = map(int, args.trace.split(":"))
        m = next(m for m in moves if (m.meta["mission"], m.lane) == (mission, lane))
        print(m.name, m.kind, m.head)
        rows = [(t, f"{k} {v if k != 'plan' else (v[2], 'off the spot by %.1f' % m.off(v))}") for t, k, v in m.events]
        rows += [(num(e[0]), "LOG " + " / ".join(map(str, e[1:]))) for e in m.log]
        rows += [(s[0], f"        {math.hypot(s[1] - m.spot[0], s[2] - m.spot[1]):.1f} m out, {s[3]} m/s {s[4]} shots {s[5]}") for s in m.samples[::5]]
        for t, text in sorted(rows, key=lambda r: r[0]):
            print(f"{t - m.t0:7.2f} {text}")
        return
    if bad:
        print(f"{bad} failed missions left out")
    if args.list:
        for m in moves:
            print(m.meta["mission"], m.lane, m.name, m.meta["fps"], m.kind, m.why, f"age {m.age:.1f} took {m.took:.1f} first {m.first} near {m.near:.1f} at {m.near_at:.1f} left {m.left:.1f} still {m.still:.1f}",
                  "leaves", [round(x, 1) for x in m.leaves], "new ATTACK", [round(x, 1) for x in m.again], m.via)
        return
    groups = collections.OrderedDict()
    for m in moves:
        groups.setdefault(tuple({"name": m.name, "fps": m.meta["fps"]}[k] for k in args.by.split(",")), []).append(m)
    kinds = ["arrived", "never started", "taken back", "pulled away", "stood", "other"]
    print("lane | n | " + " | ".join(kinds) + " | first metre s | seconds, all | standing s | rounds in 35 s | fires again s | first leave s")
    for key, ms in groups.items():
        c = collections.Counter(m.kind for m in ms)
        print(" ".join(map(str, key)), "|", len(ms), "|", " | ".join(str(c[k]) for k in kinds), "|", q(m.first for m in ms), "|", q(m.took for m in ms), "|",
              q(m.still for m in ms), "|", q(m.rounds for m in ms), "|", q(m.fires for m in ms), "|", q(m.leaves[0] for m in ms if m.leaves), f"({sum(bool(m.leaves) for m in ms)})")


if __name__ == "__main__":
    main()
