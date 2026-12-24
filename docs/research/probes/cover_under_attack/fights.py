"""Reads the records of observe.sqf from the worker logs of a benchmark run.

    python3 -I fights.py [LABEL=]RUN_DIR|LOG ... [--split trigger|distance|scene] [--list] [--ends]

"under ATTACK" means that the soldier's command was Arma's attack order when bCombat asked for the move. "By moveTo" means
that at least one leg went out as a moveTo, which bCombat gives only under an ATTACK. "Late" is no first metre within 3 s.
"""
import argparse
import collections
import json
from pathlib import Path
import re
import statistics as st

ATTACK = ("ATTACK", "ATTACKFIRE", "ATTACK AND FIRE")
HEAD = ["who", "side", "leads", "leader", "at", "trigger", "dist", "cmd", "age", "enemy", "mode", "behaviour", "level", "speed", "end", "why", "took", "events"]


def moves(path, label):
    parts, scene, scenes = collections.defaultdict(dict), "", {}
    for line in path.read_text(errors="replace").splitlines():
        m = re.search(r"\[CUO\] (M|S) (\d+) #(\d+)#(.*)$", line)
        if m:
            parts[(int(m[2]), m[1])][int(m[3])] = m[4]
            scenes.setdefault(int(m[2]), scene)
    for (number, kind), v in sorted(parts.items()):
        if kind != "M":
            continue
        row = json.loads("".join(v[i] for i in sorted(v)))
        r = dict(zip(HEAD, row), log=path.name, label=label, id=number)
        for k in ("at", "dist", "age", "enemy", "level", "speed", "took"):
            r[k] = float(r[k])
        s = parts.get((number, "S"), {})
        r["samples"] = [tuple(p.split("/")) for p in "".join(s[i] for i in sorted(s)).split()]
        yield Move(r)


class Move:
    def __init__(self, r):
        self.__dict__.update(r)
        s = [(float(a), float(b), float(c), float(d), int(e), f) for a, b, c, d, e, f in self.samples]
        self.run = s
        self.attack = self.cmd in ATTACK
        self.legs = [e[2] for e in self.events if e[1] == "moving"]
        self.by_moveto = "moveTo" in self.legs
        self.hop = "direct hop" in self.legs
        self.pulsed = any(e[1] == "attack interrupted" for e in self.events)
        self.arrived = self.end in ("holding", "arrived")
        self.first = next((x[0] for x in s if x[2] >= 1), None)
        self.still = sum(b[0] - a[0] for a, b in zip(s, s[1:]) if a[3] < 0.5 and a[1] > 2)
        self.near = min((x[1] for x in s), default=self.dist)
        self.left = s[-1][1] if s else self.dist
        on, self.leaves = False, []
        for t, kind, value, *_ in self.events:
            if kind == "plan":
                if on and value != "on":
                    self.leaves.append(float(t))
                on = value == "on"

    @property
    def outcome(self):
        if self.arrived:
            return "arrived"
        if self.end == "abandoned":
            return self.why or "abandoned"
        return self.end


def q(values):
    v = sorted(x for x in values if x is not None)
    if not v:
        return "-"
    p = lambda f: v[min(len(v) - 1, int(f * len(v)))]
    return f"{st.median(v):.1f} [{p(.1):.1f}, {p(.9):.1f}]"


def row(name, ms):
    if not ms:
        return
    done = [m for m in ms if m.end not in ("superseded", "still open")]
    late = sum(m.first is None or m.first > 3 for m in done)
    print(f"{name} | {len(done)} | {sum(m.arrived for m in done)} ({100 * sum(m.arrived for m in done) / max(1, len(done)):.0f}%) | {late} | "
          f"{q(m.first for m in done)} | {q(m.took for m in done)} | {q(m.still for m in done)} | {sum(bool(m.leaves) for m in done)} | {sum(m.pulsed for m in done)}")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("runs", nargs="+")
    parser.add_argument("--split", choices=["trigger", "distance", "log"])
    parser.add_argument("--list", action="store_true")
    parser.add_argument("--ends", action="store_true", help="how the moves ended, by whether the squad leader was alive when they were asked for")
    args = parser.parse_args()
    ms, missions = [], 0
    for item in args.runs:
        label, _, path = item.rpartition("=")
        path = Path(path)
        for log in ([path] if path.is_file() else sorted(path.glob("*.log"))):
            got = list(moves(log, label or path.name))
            missions += bool(got)
            ms += got
    if args.ends:
        ends = collections.Counter((m.outcome, m.leader) for m in ms)
        print(f"{missions} missions, {len(ms)} cover moves\nend | leader alive | leader dead")
        for end in sorted({e for e, _ in ends}, key=lambda e: -ends[e, True] - ends[e, False]):
            print(f"{end} | {ends[end, True]} | {ends[end, False]}")
        return
    if args.list:
        for m in ms:
            if m.by_moveto or m.attack:
                print(m.log, m.id, m.trigger, f"{m.dist:.0f}m", m.cmd, f"age {m.age}", f"enemy {m.enemy:.0f}", m.legs, m.outcome, f"took {m.took:.1f} first {m.first} still {m.still:.1f} near {m.near} left {m.left}", "leaves", m.leaves, "PULSE" if m.pulsed else "")
        return
    print(f"{missions} missions, {len(ms)} cover moves, {sum(m.attack for m in ms)} asked for under an ATTACK, {sum(m.by_moveto for m in ms)} with a moveTo leg")
    print("moves | n | arrived | late or never | first metre s | seconds | standing s | plan left the spot | ATTACK interrupted")
    groups = [("no ATTACK at the request", [m for m in ms if not m.attack]), ("under ATTACK, hop only", [m for m in ms if m.attack and m.hop and not m.by_moveto and "doMove" not in m.legs]),
              ("under ATTACK, interrupted, doMove", [m for m in ms if m.attack and not m.by_moveto and "doMove" in m.legs]),
              ("under ATTACK, by moveTo", [m for m in ms if m.attack and m.by_moveto]), ("ATTACK came during it, by moveTo", [m for m in ms if not m.attack and m.by_moveto]),
              ("under ATTACK, all", [m for m in ms if m.attack])]
    for name, g in groups:
        row(name, g)
        if args.split:
            key = {"trigger": lambda m: m.trigger, "distance": lambda m: "to 6 m" if m.dist <= 6 else "6-12 m" if m.dist <= 12 else "12-20 m" if m.dist <= 20 else "over 20 m", "log": lambda m: m.log}[args.split]
            for k in sorted({key(m) for m in g}):
                row("  " + str(k), [m for m in g if key(m) == k])
        bad = collections.Counter(m.outcome for m in g if not m.arrived)
        if bad:
            print("  not arrived:", ", ".join(f"{k} {n}" for k, n in bad.most_common()))


if __name__ == "__main__":
    main()
