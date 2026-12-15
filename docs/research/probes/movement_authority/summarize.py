"""Read complete missions. Emit per-lane CSV for audit or aggregate the tested rules."""
import argparse
from collections import Counter, defaultdict
import csv
import math
from pathlib import Path
from statistics import median
import sys

from evidence import read


def require(ok, message):
    if not ok:
        raise ValueError(message)


def dist(a, b):
    return math.dist(a[:2], b[:2]) if min(len(a), len(b)) >= 2 else float("inf")


def match(state, goal):
    return state[0:2] == ["MOVE", "LEADER PLANNED"] and dist(state[2], goal) < 0.1


class Mission:
    def __init__(self, path):
        self.meta, rows = read(path)
        self.case = self.meta["params"][1]
        self.light, self.cycle = self.meta["params"][2:4]
        self.run = self.meta["run"]
        self.arm = self.meta["arm"]
        self.by = defaultdict(list)
        self.samples = defaultdict(list)
        self.events = defaultdict(list)
        self.paths = defaultdict(list)
        self.owners = defaultdict(list)
        for kind, *row in rows:
            self.by[kind].append(row)
        for name, target in (("sample", self.samples), ("event", self.events), ("path", self.paths),
                             ("owner", self.owners)):
            for key, *row in self.by[name]:
                target[key].append(row)
        self.inputs = self.unique("input")

    def unique(self, name):
        values = {k: row for k, *row in self.by[name]}
        require(len(values) == len(self.by[name]), f"duplicate {name}")
        return values

    def marks(self, k, *required):
        marks = {}
        for phase, t, frame, state, wp, roster in self.samples[k]:
            require(len(state) == 27 and all(state[22:24]) and state[26], f"{k}: state or ownership")
            if phase != "frame":
                require(phase not in marks, f"{k}: duplicate {phase}")
                marks[phase] = (t, frame, state, wp, roster)
        require(set(required) <= marks.keys(), f"{k}: missing {set(required) - marks.keys()}")
        return marks

    def commands(self, k, start=-1, stop=math.inf):
        return [e for e in self.events[k] if e[0] == "CommandChanged" and start <= e[2] < stop]


def counts(rows, *keys):
    return dict(sorted(Counter("/".join(str(row[k]) for k in keys) for row in rows).items()))


def orders(m):
    repeated = m.unique("repeat")
    require(len(m.inputs) == 46 and m.inputs.keys() == repeated.keys(), "order lanes")
    for k, (role, prior, act, point, other) in m.inputs.items():
        z = m.marks(k, "pre", "post", "end")
        start, f, s = z["pre"][:3]
        p = z["post"][2]
        require(f == z["post"][1] and s[0] == {"free": "", "move": "MOVE", "stop": "STOP"}[prior],
                f"{k}: prior mismatch")
        require(prior != "move" or match(s, point), "prior point")
        frames = [x for x in m.samples[k] if x[0] == "frame"]
        require([x[2] - f for x in frames] == list(range(1, len(frames)+1)) and frames[-1][1] - start >= 3.4,
                f"{k}: frame gap")
        c = m.commands(k)
        expected = other if act in ("change", "radioChange") else point
        signals = [(a[2] - f, a[1] - start) for a in frames if match(a[3], expected)]
        flag = [p[3], *(d[2] for d in repeated[k])]
        yield dict(key=k, role=role, prior=prior, action=act, immediate=p[0], mode=p[1], flag=str(flag),
                   immediateSame=p[:3] == s[:3], planned=signals[0][0] if signals else -1,
                   planMs=round(1000 * signals[0][1]) if signals else -1, events=len(c),
                   sequence=" ".join(f"{e[3]}@{e[2]-f}" for e in c),
                   ownBlank=int(any(e[3] == "NO CMD" and not e[4][role][0] for e in c)),
                   pathCount=len(m.paths[k]), final=z["end"][2][0], stopped=p[5],
                   settledSame=z["end"][2][:3] == s[:3], unitTask=s[12],
                   lock=not all(p[17][:2]) or p[16] == 0 or p[5])


def route_rules(role, time, state, wp, events):
    # No names, sites, intervention markers, desired goals or future samples in the predictors.
    aligned = wp[2] == "MOVE" and match(state, wp[3])
    shared = aligned and state[8:10] == [role, role] and len(state[10]) >= 2
    moves = [e for e in events if e[3] == "MOVE"]
    repeat = len(moves) > 1
    recent = repeat and time - moves[-1][1] <= 3
    cleared = repeat and any(e[3] == "NO CMD" and not e[4][role][0] and moves[-2][2] < e[2] <= moves[-1][2]
                             for e in events)
    # 'review' means abstain. A second MOVE with no visible clearing may concern a sibling.
    return dict(aligned=aligned, shared=shared, recent=recent, repeat=repeat, cleared=cleared,
                review=repeat and not cleared)


def twins(m):
    require(len(m.inputs) == 33 and m.inputs.keys() == m.unique("feet").keys() == m.unique("rosterState").keys(),
            "twin lanes")
    for k, (role, origin, goal, turn, n) in m.inputs.items():
        z = m.marks(k, "before", "open", "planned", "role", "pre", "post", "second", "later", "score",
                    "edit", "turn", "end")
        t, f, s, wp, roster = z["score"]
        require(len(roster) == n and z["end"][0] - t >= 15.9, "turn window")
        # A pre-edit event can be synchronous in the edit frame. Exclude that whole frame.
        events = m.commands(k, stop=f)
        pred = route_rules(role, t, s, wp, events)
        end = z["end"][2]
        dx = (end[18][0] - s[18][0]) * (1 if turn[0] > origin[0] else -1)
        dy = end[18][1] - s[18][1]
        turned = (match(end, turn) or match(z["turn"][2], turn)) and dx > 10
        kept = match(end, goal) and dy > 10
        outcome = "unknown" if turned == kept else ("route" if turned else "point")
        scores = k not in {"members", "switch", "complete", "erase", "groupMove"}
        ev = m.commands(k, z["pre"][1], f)
        yield dict(key=k, role=role, size=n, score=scores, observed=outcome, **pred, cmd=s[0], mode=s[1],
                   nMembers=len(s[10]), issueMode=z["post"][2][1], preWP=wp[0], endWP=z["end"][3][0],
                   endCount=z["end"][3][1], atEdit=match(z["edit"][2], goal), dx=round(dx, 2), dy=round(dy, 2),
                   transitions=" ".join(e[3] for e in ev), extra=" ".join(e[0] for e in m.events[k]
                   if e[0] != "CommandChanged"), paths=len(m.paths[k]),
                   lastOccupied=round(t-events[-1][1], 3) if events else -1)


def boundary(m):
    results = m.unique("result")
    require(len(m.inputs) == 34 and m.inputs.keys() == results.keys(), "boundary lanes")
    for k, (role, distance, action, pos, goal, west, accepted) in m.inputs.items():
        z = m.marks(k, "pre", "insert", "immediate", "resume", "end")
        seen, owns, task, stance = results[k]
        require(accepted and seen and seen[0] and z["end"][0] - z["pre"][0] >= 8.9, "scheduled probe")
        a = z["resume"][2]
        owner = [x for x, in m.owners[k] if x[1] == "cover"]
        started = [x for x in owner if x[2] == "moving"]
        reason = [x[5] for x in owner if x[2] == "abandoned"]
        dx = [v[3][18][0]-pos[0] for v in m.samples[k]]
        final = z["end"][2]
        yield dict(key=k, role=role, distance=distance, action=action, probe=seen[1], immediate=z["immediate"][2][0],
                   resume=a[0], mode=a[1], same=a[:3] == z["pre"][2][:3], beforeCheck=seen[2],
                   method=started[0][4] if started else "-", began=int(bool(started)), veto=reason[0] if reason else "",
                   peak=round(max(dx), 2), east=round(dx[-1], 2), final=final[0], owns=owns, task=task, stance=stance,
                   west=dx[-1] < -3 and max(dx) < 1, holds=final[0] == "STOP" and max(map(abs, dx)) < 1)


ANALYZE = {"orders": orders, "twins": twins, "boundary": boundary}


def describe(case, rows):
    if case == "orders":
        print("radio prior still visible by role", counts([r for r in rows if r["action"].startswith("radio")],
                                                            "role", "immediateSame"))
        for name in ("move", "change", "radioMove", "radioChange", "stop", "radioStop", "sibling", "none"):
            sub = [r for r in rows if r["action"] == name and r["prior"] == ("stop" if "stop" in name.lower() else "move")]
            print(name, counts(sub, "role", "sequence", "ownBlank", "settledSame", "planned"))
        print("repeat reads", counts(rows, "flag"))
    elif case == "twins":
        scored = [r for r in rows if r["score"]]
        for key in ("aligned", "shared", "recent", "review"):
            print(key, counts(scored, "observed", key))
        print("shared conflicts", counts([r for r in scored if r["observed"] != "unknown"
                                          and r["shared"] != (r["observed"] == "route")], "key"))
    elif case == "boundary":
        for key in sorted(set(r["action"] for r in rows)):
            sub = [r for r in rows if r["action"] == key]
            print(key, counts(sub, "method", "same"), "west", sum(r["west"] for r in sub),
                  "stop", sum(r["holds"] for r in sub), "peak", max(r["peak"] for r in sub))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs", type=Path, nargs="+")
    parser.add_argument("--csv", action="store_true", help="one scene only, one row per lane")
    args = parser.parse_args()
    seen = set()
    groups = defaultdict(list)
    writer = None
    for path in args.logs:
        m = Mission(path)
        require(m.run not in seen, f"duplicate {m.run}")
        seen.add(m.run)
        for row in ANALYZE[m.case](m):
            data = dict(run=m.run, arm=m.arm, cycle=m.cycle, light=m.light, **row)
            if args.csv:
                if writer is None:
                    writer = csv.DictWriter(sys.stdout, list(data))
                    writer.writeheader()
                writer.writerow(data)
            else:
                groups[m.case, m.arm, m.light].append(data)
    for (case, arm, light), rows in sorted(groups.items()):
        print(case, arm, "light" if light else "full", f"{len(set(r['run'] for r in rows))} missions, {len(rows)} lanes")
        describe(case, rows)


if __name__ == "__main__":
    main()
