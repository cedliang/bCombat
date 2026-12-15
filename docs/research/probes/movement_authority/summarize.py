"""Read complete missions. Emit per-lane CSV for audit or aggregate the tested rules."""
import argparse
from collections import Counter, defaultdict
import csv
import math
import json
from pathlib import Path
from statistics import median
import sys

from evidence import HC_CASES, read
from peers import paired, peer_summary, replicas, replica_summary
from attack import ATTACK, veiled, veil_summary, masked, hidden, travel, attack_summary


def require(ok, message):
    if not ok:
        raise ValueError(message)


def dist(a, b):
    return math.dist(a[:2], b[:2]) if min(len(a), len(b)) >= 2 else float("inf")


def match(state, goal):
    return state[0:2] == ["MOVE", "LEADER PLANNED"] and dist(state[2], goal) < 0.1


class Mission:
    def __init__(self, path):
        self.path = path
        self.meta, rows = read(path)
        self.rows = rows
        self.case = self.meta["params"][1]
        self.light, self.cycle = self.meta["params"][2:4]
        self.run = self.meta["run"]
        self.formation_task = self.meta.get("formation_task", True)
        self.arm = self.meta["arm"]
        self.owner_hc = self.meta["params"][4] and self.case in HC_CASES
        self.variant = self.arm + ("@hc" if self.owner_hc else "")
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


def transitions(before, after, role):
    # Shadow-only stale-request checks. A relationship changed. No attribution to a player or script.
    owned = before[:2] == ["MOVE", "LEADER PLANNED"] and before[8:10] == [role, role]
    attached = owned and after[0] in ("", "JOIN", "MOVE") and after[8] == after[9] and after[8] not in (-1, role)
    lost = (owned and len(before[10]) > 1 and after[0] == "MOVE" and len(after[10]) == 1 and
            after[8:10] == [role, role])
    return dict(attached=attached, lostMembers=lost)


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
                   **transitions(z["pre"][2], s, role),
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
                   **transitions(z["pre"][2], a, role), resume=a[0], mode=a[1], same=a[:3] == z["pre"][2][:3], beforeCheck=seen[2],
                   method=started[0][4] if started else "-", began=int(bool(started)), veto=reason[0] if reason else "",
                   peak=round(max(dx), 2), east=round(dx[-1], 2), final=final[0], owns=owns, task=task, stance=stance,
                   west=dx[-1] < -3 and max(dx) < 1, holds=final[0] == "STOP" and max(map(abs, dx)) < 1)


def lend(m):
    offers = m.unique("offer")
    require(len(m.inputs) == 40 and m.inputs.keys() == offers.keys(), "lend accounting")
    lanes = {}
    for k, (role, case, action, origin, goal, turn, size) in m.inputs.items():
        z = m.marks(k, "score", "issue", "edit", "turn", "end")
        t, f, start, wp, roster = z["score"]
        stop, _, before = z["edit"][:3]
        end = z["end"][2]
        when, spot = offers[k]
        require(t == when and z["issue"][1] == f and len(roster) == size and
                abs(dist(start[18], spot) - 10) < 0.02 and stop - t >= 11.95 and
                z["end"][0] - stop >= 15.95, "lend schedule")
        window = [x for x in m.samples[k] if x[0] == "frame" and t <= x[1] <= stop]
        require(window and max(b-a for a,b in zip([t]+[x[1] for x in window], [x[1] for x in window]+[stop])) < 0.5,
                "sparse travel")
        best = min(dist(x[3][18], spot) for x in window)
        x = (end[18][0] - before[18][0]) * (1 if turn[0] > origin[0] else -1)
        y = end[18][1] - before[18][1]
        result = "other"
        if match(end, turn) and x > 10:
            result = "route"
        elif match(end, goal) and y > 10:
            result = "point"
        elif role != 0 and end[8:10] == [0, 0] and x > 10:
            result = "attached"
        key = case, action
        require(key not in lanes, "duplicate arm")
        lanes[key] = dict(key=k, case=case, action=action, role=role, observed=result, cmd=start[0], plan=start[1],
                          **transitions(start, before, role),
                          immediate=dist(z["issue"][2][2], spot) < 0.1, completion=any(x[3][20] for x in window),
                          initialParent=start[8], parentAtEdit=before[8], finalParent=end[8], visit=best<=2.2,
                          closest=round(best, 2), beforeEdit=before[0], final=end[0], dx=round(x, 2), dy=round(y, 2))
    for (case, _), r in lanes.items():
        ref = lanes[case, "control"]["observed"]
        yield dict(**r, control=ref, equal=r["observed"] == ref != "other")


def restore(m):
    native = m.arm == "native"
    offers, holds, feet = (m.unique(k) for k in ("offer", "hold", "feet"))
    arms = {"control", "point", "self", "anchor"} if native else {"control", "cover"}
    require(len(m.inputs) == (36 if native else 40) and m.inputs.keys() == offers.keys() == feet.keys(),
            "return accounting")
    lanes = {}
    for k, (role, case, action, origin, goal, turn, alt, size) in m.inputs.items():
        z = m.marks(k, "route", "score", "held", "beforeReturn", "afterReturn", "turn", "end", "direct")
        t, f, start, wp, roster = z["score"]
        pred = route_rules(role, t, start, wp, m.commands(k, stop=f))
        pos, claim, direct = feet[k]
        end, last = z["end"][2], z["direct"][2]
        before = z["beforeReturn"][2]
        when, spot, ok = offers[k]
        require(ok and t == when and len(roster) == size == len(pos) and
                abs(dist(start[18], spot) - 9) < 0.02 and dist(pos[role], end[18]) < 0.02 and
                z["end"][0] - t >= 24.9 and z["direct"][0] - z["end"][0] >= 6.95, "return controls")
        x = (end[18][0] - before[18][0]) * (1 if turn[0] > origin[0] else -1)
        y = end[18][1] - before[18][1]
        if match(end, goal) and y > 10:
            outcome = "point"
        elif match(end, turn) and x > 10:
            outcome = "route"
        elif match(end, alt) and x < -10:
            outcome = "replacement"
        elif end[0] == "STOP" and dist(end[18], before[18]) < 2:
            outcome = "stop"
        elif role != 0 and end[8:10] == [0, 0] and x > 10:
            outcome = "attached"
        else:
            outcome = "unknown"
        h = holds.get(k)
        owner = [e for e, in m.owners[k] if e[1] == "cover"]
        release = [e for e in owner if e[2] == "released"]
        touch = min(dist(s[3][18], spot) for s in m.samples[k] if s[0] == "frame" and s[1] < z["held"][0])
        key = case, action
        require(key not in lanes, "duplicate mechanism")
        lanes[key] = dict(key=k, case=case, action=action, role=role, size=size, **pred, observed=outcome,
                          **transitions(z["route"][2], start, role),
                          close=round(touch, 2), held=k in holds, routeFlag=h[2] if h else "-",
                          moving=any(e[2] == "moving" for e in owner), loggedHold=any(e[2] == "holding" for e in owner),
                          method=release[0][4] if release else "-", reason=release[0][5] if release else "-",
                          dx=round(x, 2), dy=round(y, 2), cmd=end[0], ownStop=before[0] == "STOP", claim=claim,
                          parent=start[8], atTurn=z["turn"][2][8], finalParent=end[8],
                          spread=round(max(dist(p, pos[0]) for p in pos), 2),
                          split=len(set(r[1] for r in z["end"][4])) > 1,
                          accepted=match(last, direct), directGain=round(end[18][1]-last[18][1], 2))
    for (case, _), r in lanes.items():
        require({a for k, a in lanes if k == case} == arms, "no matching control")
        ref = lanes[case, "control"]
        yield dict(**r, control=ref["observed"], equal=r["observed"] == ref["observed"] != "unknown",
                   spreadDelta=round(r["spread"] - ref["spread"], 2))


def objectives(m):
    results, issues = m.unique("result"), m.unique("issue")
    expected = {"steady", "edit", "settled", "replace", "advance", "hold", "append", "refresh", "private", "team"}
    require(len(m.inputs) == 20 and results.keys() == m.inputs.keys() and
            {(v[0], v[1]) for v in m.inputs.values()} == {(a, b) for a in expected for b in (True,False)},
            "objective controls")
    pairs = {}
    for k, (act, offer, goal, west, turn, ok) in m.inputs.items():
        seen, claim = results[k]
        z = m.marks(k, "pre", "insert", "edited", "later", "end")
        before, updated = z["pre"], z["edited"]
        require(match(before[2],goal) and match(z["insert"][2], goal) and
                z["insert"][1] == updated[1] and before[3][2] == "MOVE" and
                dist(before[3][3], goal) < 0.1 and z["end"][0]-z["later"][0] >= 16.9 and
                dist(z["end"][3][3],turn) < 0.1, "initial or subsequent objective")
        changed = act in {"edit","settled","replace","advance","team","private"}
        expected_kind = "HOLD" if act == "hold" else "MOVE"
        require(updated[3][2] == expected_kind and dist(updated[3][3],west if changed else goal) < 0.1,
                f"{k} objective edit")
        require((ok and seen and seen[0]) if offer else not ok and not seen, "scheduled window")
        logs = [x for x, in m.owners[k] if x[1] == "cover"]
        started = any(x[2] == "moving" for x in logs)
        require(started == ("travel" in z) == (k in issues) and (offer or not logs), "travel accounting")
        old = stored = shared = flag = False
        offset = "-"
        if started:
            t, frame, suspendable, prior, shared = issues[k]
            read = z["travel"]
            require(frame >= updated[1] and (m.arm != "guard" or not suspendable), "issue ordering")
            old = match(read[2],goal)
            stored = dist(prior,goal) < 0.1
            offset = frame - updated[1]
            # Suppress objective-dependent work when the active index, type, XY or radius changes.
            # Exclude future count. A true flag neither identifies the issuer nor proves dependence.
            def objective(w):
                return w[0], w[2], w[3][:2], w[4]
            flag = objective(before[3]) != objective(read[3])
        later, final = z["later"][2], z["end"][2]
        x, y = (a-b for a, b in zip(final[18][:2], later[18][:2]))
        visited = max(e[3][18][0]-before[2][18][0] for e in m.samples[k])
        outcome = ("route" if match(final,turn) and x < -10 else
                   "point" if match(final,goal) and y > 10 else "unknown")
        row = dict(key=k, action=act, offer=offer, editedOld=match(updated[2],goal),
                   started=started, offset=offset, oldAtIssue=old, prior=stored, shared=shared, flag=flag,
                   peak=round(visited,2), claim=claim, dx=round(x,2), dy=round(y,2),
                   release=" ".join(x[4] for x in logs if x[2]=="released"),
                   abandoned=" ".join(x[5] for x in logs if x[2]=="abandoned"), observed=outcome)
        pairs[act,offer] = row
    for (act, _), row in pairs.items():
        equivalent = pairs[act,False]["observed"]
        yield dict(**row, control=equivalent, equal=equivalent == row["observed"] != "unknown")


def grace(m):
    holds, repeats, results = (m.unique(k) for k in ("hold", "repeat", "result"))
    require(len(m.inputs) == 24 and m.inputs.keys() == holds.keys() == repeats.keys() == results.keys(),
            "incomplete arrival panel")
    for k, (act, lag, west, admitted) in m.inputs.items():
        z = m.marks(k, "pre", "before", "after", "expiry", "end")
        t, logged, issued, grace = holds[k]
        stamp, at, owned, after = repeats[k]
        retained, claim = results[k]
        require(admitted and stamp == issued and issued <= logged <= at and grace == 3 and
                at == z["before"][1] == z["after"][1] and owned and z["end"][0]-z["expiry"][0] >= 7.9 and
                0 <= lag <= 5, "unexpected grace interval")
        owner = [x for x, in m.owners[k] if x[1] == "cover"]
        require(any(x[2] == "holding" and x[4] == "doStop" for x in owner), "no real Stop")
        end = z["end"][2]
        # A clear reported synchronously can run while the claim still has its three-frame grace.
        # Exclude earlier events in this very frame, including the original bCombat Stop.
        ix = next(i for i, r in enumerate(m.rows) if r[:3] == ["sample", k, "before"])
        edges = [r[2:] for r in m.rows[ix+1:] if r[:3] == ["event", k, "CommandChanged"] and
                 at <= r[4] < at+6 and r[5] == "NO CMD" and r[6][1][0] == ""]
        yield dict(key=k, action=act, targetLag=lag, offset=at-issued, before=z["before"][2][0],
                   immediate=z["after"][2][0], heldAfter=after,
                   clear=edges[0][2]-issued if edges else "-", atExpiry=z["expiry"][2][0],
                   ownsAtExpiry=retained, claim=claim,
                   issued=" ".join(x[4] for x in owner if x[2] == "released"),
                   reason=" ".join(x[5] for x in owner if x[2] == "released"),
                   final=end[0], west=match(end,west), displacement=round(dist(end[18],z["before"][2][18]),2))


def compared(pairs):
    # Index by history and treatment within one mission. The subject can have the
    # expected goal while the remaining formation has a different parent.
    for (name, _), row in pairs.items():
        ref, shadow, veto = (pairs[name, mode] for mode in ("control", "shadow", "veto"))
        equal = row["observed"] == ref["observed"] != "unknown"
        joint = shadow["passed"] and veto["passed"] and shadow["flag"] == veto["flag"]
        yield dict(**row, control=ref["observed"], equal=equal,
                   withRoster=equal and row["roster"] == ref["roster"], joint=joint)


def print_joint(rows):
    # An earlier failure in one arm cannot be credited to the extra check.
    for mode in ("shadow", "veto"):
        matched = [r for r in rows if r["mode"] == mode and r["joint"]]
        print(mode, "both passed, same flag", len(matched),
              "flag/start/match/with roster", counts(matched, "flag", "started", "equal", "withRoster"))


def recheck(m):
    results, judges = m.unique("result"), m.unique("judge")
    cases = {"turn","advance","solo","isolated","acting","team","align","private",
             "sibling","append","refresh","steady","sameTeam","settled"}
    roles = {"control","shadow","veto"}
    require(m.arm == "guard" and len(m.inputs) == 3*len(cases) and m.inputs.keys() == results.keys() and
            {(v[0],v[1]) for v in m.inputs.values()} == {(name,r) for name in cases for r in roles} and
            judges.keys() == {k for k,v in m.inputs.items() if v[1] != "control"}, "recheck panel")
    pairs = {}
    for k, (name, arm, j, path, goal, west, turn, accepted) in m.inputs.items():
        seen, claim, task, hop, stance = results[k]
        z = m.marks(k, "pre", "insert", "edited", "later", "end")
        t, f, s, wp, _ = z["pre"]
        require(path == ("whole" if m.cycle % 4 in (2,3) else "ordinary") and
                match(s, goal) and s[8:10] == [j,j] and match(z["insert"][2],goal) and
                z["insert"][1] == z["edited"][1] and dist(wp[3],west if name == "align" else goal) < 0.1 and
                z["end"][0]-z["later"][0] >= 17.95 and dist(z["end"][3][3],turn) < 0.1,
                f"{k} precondition or turn")
        expected = goal if name in {"align","sibling","append","refresh","steady","sameTeam"} else west
        require(dist(z["edited"][3][3], expected)<0.1, "first edit")
        logs = [x for x, in m.owners[k] if x[1]=="cover"]
        starts = [x for x in logs if x[2]=="moving"]
        outcome = [x[5] for x in logs if x[2]=="abandoned"]
        passed = flag = flipped = False
        offset = "-"
        if arm == "control":
            require(not (logs or accepted or seen), "control intervention")
        else:
            require(accepted and seen and seen[0], "no scheduled gap")
            when, frame, suspend, passed, old, new, flag, enabled = judges[k]
            offset = frame-z["edited"][1]
            require(not suspend and offset >= 0 and enabled == (arm=="veto") and
                    old and dist(old[0],goal) < 0.1 and dist(wp[3],old[1][2]) < 0.1, "issue check")
            same = bool(new and old[0] == new[0])
            flipped = same and old[3] != new[3]
            require(flag == (same and old[1]!=new[1] and (old[2] or new[2])), "check inputs")
            if not passed or (flag and enabled):
                require(not starts and "new order before launch" in outcome, "veto result")
        later, final = z["later"][2], z["end"][2]
        dx, dy = (a-b for a,b in zip(final[18][:2],later[18][:2]))
        observed = ("route" if match(final,turn) and dx < -10 else
                    "point" if match(final,goal) and dy > 10 else "unknown")
        peak = max(x[3][18][0]-s[18][0] for x in m.samples[k])
        pairs[name,arm] = dict(key=k, action=name, mode=arm, path=path, role=j, offset=offset, passed=passed,
                               flag=flag, flipped=flipped, started=bool(starts),
                               probe=seen[1] if seen else "-", method=starts[0][4] if starts else "-", abandoned=" ".join(outcome),
                               arrived=any(x[2] in ("holding","arrived") for x in logs),
                               release=" ".join(x[4] for x in logs if x[2]=="released"),
                               claim=claim, task=task, hop=hop, stance=stance, peak=round(peak,2),
                               dx=round(dx,2), dy=round(dy,2), observed=observed, roster=z["end"][4])
    yield from compared(pairs)


def recheck_summary(rows):
    print_joint(rows)
    for path in sorted({r["path"] for r in rows}):
        for mode in ("shadow","veto"):
            sub = [r for r in rows if r["mode"]==mode and r["path"]==path]
            print(path, mode, "n, passed order check, flagged, started, arrived, matched, with roster, claims",
                  len(sub),*(sum(r[k] for r in sub) for k in ("passed","flag","started","arrived","equal","withRoster","claim")))
            print("misses",counts([r for r in sub if not r["equal"]],"action"),
                  "start methods",counts(sub,"method"))
            if mode=="shadow":
                print("additional flag, route test changed, matched on existing path",
                      counts([r for r in sub if r["passed"]],"flag","flipped","equal"))


def unwrapped(m):
    results, redirects = m.unique("result"), m.unique("redirect")
    require(len(m.inputs)==30 and m.inputs.keys()==results.keys()==redirects.keys(), "edit panel")
    require(Counter(v[0] for v in m.inputs.values()) ==
            {x:5 for x in ("control","steady","now","next","async","late")}, "scheduled cases")
    offers = [json.loads(line.split("[MA OFFER] ",1)[1]) for line in Path(m.path).read_text().splitlines()
              if "[MA OFFER] " in line]
    submits = {r[3]:r for r in offers}
    require(len(submits)==len(offers)==25, "request records")
    for k,(action,point,west,turn,ok,actor) in m.inputs.items():
        z=m.marks(k,"pre","later","end")
        before, later, end = (z[x][2] for x in ("pre","later","end"))
        require(match(before,point) and len(before[10])>=2 and before[8:10]==[0,0] and
                z["end"][0]-z["later"][0]>=17.9 and dist(z["end"][3][3],turn)<0.1, "leader or second edit")
        t,f,issued,claimed,last,objective=redirects[k]
        start,frame = z["pre"][:2]
        require(dist(objective,point if action=="steady" else west)<0.1 and
                dist(z["later"][3][3],objective)<0.1 and f>=frame, "first edit")
        if action in ("control", "steady", "next"):
            require(f-frame == 1, "expected next frame")
        elif action == "now":
            require(f == frame, "expected submission frame")
        elif action == "late":
            require(0.99 <= t-start < 1.25, "expected about one second")
        logs=[x for x, in m.owners[k] if x[1]=="cover"]
        if action=="control":
            require(not ok and actor not in submits and not logs, "control changed")
        else:
            peer,when,n,_,spot,busy,admitted=submits[actor]
            require(ok and admitted and not busy and peer==2 and frame==n and
                    abs(dist(before[18],spot)-19)<0.04 and any(x[2]=="requested" for x in logs),
                    "missing request")
        starts=[x for x in logs if x[2]=="moving"]
        dx,dy=(a-b for a,b in zip(end[18][:2],later[18][:2]))
        observed=("route" if match(end,turn) and dx < -10 else
                  "point" if match(end,point) and dy > 10 else "unknown")
        yield dict(key=k, action=action, offset=f-frame, priorIssued=bool(issued), claimed=claimed,
                   last=last[2] if last else "-", started=bool(starts), method=starts[0][4] if starts else "-",
                   delay=round(1000*(starts[0][0]-t)) if starts else "-",
                   abandoned=" ".join(x[5] for x in logs if x[2]=="abandoned"),
                   release=" ".join(x[4] for x in logs if x[2]=="released"), claim=results[k][0],
                   dx=round(dx,2), dy=round(dy,2), observed=observed)


def dispatch(m):
    # Include the whole admission side effect while changing one objective property at a time.
    results, judges = m.unique("result"), m.unique("judge")
    cases = {"turn", "settled", "steady", "radius", "index", "reuse", "type", "gone"}
    roles = {"control", "shadow", "veto"}
    require(m.arm == "guard" and len(m.inputs) == 3*len(cases) and m.inputs.keys() == results.keys() and
            {(v[0], v[1]) for v in m.inputs.values()} == {(name, r) for name in cases for r in roles} and
            judges.keys() == {k for k, v in m.inputs.items() if v[1] != "control"}, "dispatch panel")
    labels = [0, 1, 9, 10.3, 11.3]
    readings = {(i, label): row for i, label, *row in m.by["cost"]}
    require(len(readings) == len(m.by["cost"]) == len(labels)*len(m.inputs), "duplicate or missing search")
    for k, (name, arm, goal, west, turn, spot, search, decision) in m.inputs.items():
        seen, claim, task, hop, stance = results[k]
        offer = arm != "control"
        z = m.marks(k, "pre", "insert", "edited", "later", "second", "end")
        time, _, state, wp, _ = z["pre"]
        edit = z["edited"][3]
        require(search == "ready" and (decision == "move" if offer else decision == "") and
                match(state, goal) and len(state[10]) >= 2 and match(z["insert"][2], goal) and
                abs(dist(state[18], spot)-19)<0.04 and z["insert"][1] == z["edited"][1] and
                dist(wp[3],goal)<0.1 and z["end"][0]-z["later"][0]>17.9 and
                dist(z["end"][3][3],turn)<0.1, "dispatch setup")
        logs = [x for x, in m.owners[k] if x[1] == "cover"]
        started = any(x[2] == "moving" for x in logs)
        abandoned = " ".join(x[5] for x in logs if x[2] == "abandoned")
        passed = flag = False
        offset = "-"
        same = False
        if offer:
            require(seen and seen[0] and any(x[2]=="requested" for x in logs), "no scheduled launch")
            when, frame, suspend, passed, old, new, flag, enabled = judges[k]
            offset = frame-z["edited"][1]
            require(not suspend and offset>=0 and enabled == (arm=="veto") and old and old[2], "judge")
            same = bool(new and old[0] == new[0])
            require(flag == (same and old[1]!=new[1] and (old[2] or new[2])), "judge mismatch")
            if not passed or (flag and enabled):
                require(not started and "new order before launch" in abandoned, "unexpected launch")
        else:
            require(not (seen or logs), "control intervention")
        expect = list(wp[:5])
        if name in {"turn", "settled"}:
            expect[3] = west
        elif name == "radius":
            expect[4] = 22
        elif name == "type":
            expect[2] = "SAD"
        elif name == "index":
            expect[0] += 1
        elif name == "reuse":
            expect[1] -= 1
        elif name == "gone":
            expect = [1, 1, "", [], 0]
        require(edit[:5] == expect, f"{name}: unintended objective edit {edit}")
        row = dict(key=k, action=name, mode=arm, passed=passed, flag=flag,
                   alignedChanged=bool(offer and same and old[2]!=new[2]),
                   offset=offset, started=started, abandoned=abandoned,
                   release=" ".join(x[4] for x in logs if x[2] == "released"),
                   claim=claim, task=task, hop=hop, stance=stance)
        for label in labels:
            t, stamp, reserved, held, busy, jumping, pose, states = readings[k,label]
            require(-0.01<=t-time-label<0.25 and len(states)==(2 if label else 0), "search timing")
            clean = not (reserved or held or busy or jumping or pose)
            row[f"clean{label}"] = clean
            row[f"reserved{label}"] = reserved
            row[f"stamp{label}"] = round(stamp-time,3) if stamp!=-100 else "-"
            if label:
                row[f"search{label}"] = "/".join(s[0] for s in states)
                row[f"canMove{label}"] = all(s[1] for s in states)
        later, final = z["later"][2], z["end"][2]
        dx, dy = (a-b for a,b in zip(final[18][:2], later[18][:2]))
        outcome = ("route" if match(final,turn) and dx < -10 else
                   "point" if match(final,goal) and dy > 10 else "unknown")
        yield dict(**row, observed=outcome, roster=z["end"][4], dx=round(dx,2), dy=round(dy,2))


def dispatch_summary(rows):
    for action in sorted({r["action"] for r in rows}):
        sub = [r for r in rows if r["action"] == action]
        print(action, "mode/passed/flag/alignment changed/started/outcome",
              counts(sub, "mode", "passed", "flag", "alignedChanged", "started", "observed"))
    for label, sub in (("untouched", [r for r in rows if r["mode"] == "control"]),
                       ("declined", [r for r in rows if r["mode"] != "control" and not r["started"]])):
        print(label, "charge/reserved/clean by +1, request and hit at +1/+9/+10.3/+11.3",
              counts(sub, "stamp0", "reserved0", "clean1", "search1", "search9", "search10.3", "search11.3"))


def alignment(m):
    results, judges, edits = (m.unique(k) for k in ("result", "judge", "edit"))
    cases = {"early", "turn", "type", "gone", "index", "radius", "private", "align", "team",
             "sameTeam", "late", "steady"}
    roles = {"control", "shadow", "veto"}
    require(m.arm == "guard" and len(m.inputs) == 3*len(cases) and
            m.inputs.keys() == results.keys() == edits.keys() and
            {(v[0], v[1]) for v in m.inputs.values()} == {(name, r) for name in cases for r in roles} and
            judges.keys() <= {k for k, v in m.inputs.items() if v[1] != "control"}, "alignment panel")
    pairs = {}
    for k, (name, arm, goal, east, turn, spot, search, decision, basis) in m.inputs.items():
        claim, task, hop, stance = results[k]
        offer = arm != "control"
        z = m.marks(k, "pre", "later", "end")
        time, f, state, wp, _ = z["pre"]
        when, frame, held, last, edit = edits[k]
        offset = frame - f
        require(search=="ready" and (decision=="move" if offer else decision=="") and match(state,goal) and
                state[8:10]==[0,0] and dist(wp[3],east if name=="align" else goal)<0.1 and
                abs(dist(state[18],spot)-19)<0.04 and z["end"][0]-z["later"][0]>17.9 and
                dist(z["end"][3][3],turn)<0.1 and basis and dist(basis[0], goal)<0.1,
                f"{k}: submission or second turn")
        if name == "late":
            require(0.99 <= when-time < 1.25, "late turn")
        else:
            require(offset == (0 if name == "early" else 1), f"{k}: edit timing")
        reference = edit if name == "early" else wp
        require(basis[1] == [reference[0], reference[2], reference[3][:2], reference[4]] and
                basis[2] == (dist(reference[3],goal)<0.1), "admission alignment")
        expect = list(wp[:5])
        if name in {"turn","early","late","private","team"}:
            expect[3] = east
        elif name == "align":
            expect[3] = goal
        elif name == "radius":
            expect[4] = 17
        elif name == "type":
            expect[2] = "SAD"
        elif name == "index":
            expect[0] += 1
        elif name == "gone":
            expect = [1, 1, "", [], 0]
        require(edit[:5] == expect, f"{name}: unintended edit {edit}")
        logs = [x for x, in m.owners[k] if x[1]=="cover"]
        started = any(x[2]=="moving" for x in logs)
        abandoned = " ".join(x[5] for x in logs if x[2]=="abandoned")
        passed = flag = False
        check = "-"
        if k in judges:
            t, at, suspend, passed, old, new, flag, enabled = judges[k]
            check = at-frame
            require(not suspend and at>=f and enabled==(arm=="veto") and old==basis, "judge")
            require(flag == bool(new and old[0] == new[0] and old[2] != new[2]), "alignment verdict")
        if offer:
            require(any(x[2]=="requested" for x in logs), "unlogged dispatch")
            if not passed or (flag and arm=="veto"):
                require(not started and "new order before launch" in abandoned, "unexpected launch")
        else:
            require(not logs, "control intervention")
        later, final = z["later"][2], z["end"][2]
        dx, dy = (a-b for a,b in zip(final[18][:2], later[18][:2]))
        outcome = ("route" if match(final,turn) and dx > 10 else
                   "point" if match(final,goal) and dy > 10 else "unknown")
        pairs[name,arm] = dict(key=k, action=name, mode=arm, aligned=basis[2], offset=offset,
                               held=held, last=last[2] if last else "-", check=check,
                               passed=passed, flag=flag, started=started, abandoned=abandoned,
                               release=" ".join(x[4] for x in logs if x[2]=="released"),
                               claim=claim, task=task, hop=hop, stance=stance,
                               dx=round(dx,2), dy=round(dy,2), observed=outcome, roster=z["end"][4])
    yield from compared(pairs)


def alignment_summary(rows):
    print_joint(rows)
    for mode in ("shadow", "veto"):
        sub = [r for r in rows if r["mode"]==mode]
        print(mode, "n, final check, passed, flag, started, matched, with roster", len(sub),
              sum(r["check"]!="-" for r in sub), *(sum(r[k] for r in sub)
              for k in ("passed","flag","started","equal","withRoster")))
        print("conditional on pass, flag and roster agreement", counts([r for r in sub if r["passed"]],
                                                                     "flag","withRoster"))
        print("misses",counts([r for r in sub if not r["withRoster"]],"action"))
        print("timing, frames between edit and final check",counts(sub,"action","check"))


def costs(m):
    keys = {"empty", "command", "dirty", "plan", "snapshot", "relationship", "roster", "wide"}
    seen = set()
    for name, trial, n, count, seconds, frame, fps in m.by["cost"]:
        expect = 1024 if name == "wide" else (4096 if name in {"relationship", "snapshot", "roster"} else 8192)
        require(count == expect and n in (4, 6) and seconds >= 0 and (name, trial) not in seen, "invalid timing")
        seen.add((name, trial))
        yield dict(key=name, trial=trial, size=n, frame=frame, fps=fps, micros=round(seconds*1e6/count, 3))
    require(seen == {(k, i) for k in keys for i in range(8)}, "missing timing")


def inventory(m):
    total, = m.by["entries"]
    events = m.unique("handler")
    args = {"LeaderChanged":"OBJECT", "CommandChanged":"STRING", "FormationChanged":"STRING",
            "WaypointComplete":"SCALAR"}
    require(total == [3084] and len(m.by["api"]) == 523, "unexpected 2.22 command inventory")
    require(events.keys() == args.keys() and all(x[0] >= 0 for x in events.values()), "inventory handlers")
    require({e[0] for e in m.by["event"]} == args.keys() and
            all(types == ["GROUP", args[label]] for label, _, types in m.by["event"]), "missing event or signature")
    require(m.by["path"] and all(types == ["OBJECT","ARRAY"] for _, types, _ in m.by["path"]), "path sample")
    yield dict(total=total[0], filtered=len(m.by["api"]), events=str(m.by["event"]), paths=str(m.by["path"]))


def calibration(m):
    sites = m.unique("site")
    require(len(sites) == 9 == len(m.unique("seed")), "calibration sites")
    for k, (_, enemy, _, distance, _) in sites.items():
        window = [(t, team) for i, t, team in m.by["cal"] if i == k]
        require(len(window) >= 60 and window[-1][0] >= 23 and enemy, "calibration window")
        for j in range(1, 4):
            samples = [team[j] for _, team in window]
            confirmed = [s for s in samples if s[0] in ATTACK and any(s[6:8])]
            yield dict(key=k, index=j, distance=distance, screen=k >= 3, stop=k >= 6, n=len(samples),
                       attack=len(confirmed), modes=" ".join(sorted({s[1] for s in confirmed})),
                       targetWithout=sum(s[0] not in ATTACK and any(s[6:8]) for s in samples),
                       moving=sum(s[1] == "LEADER PLANNED" and 30 < s[2] < 1200 and s[3] > 1 for s in confirmed),
                       travel=round(max(s[4] for s in samples) - samples[0][4], 2))


ANALYZE = {
    "inventory": inventory, "cost": costs, "orders": orders, "twins": twins,
    "restore": restore, "lend": lend, "boundary": boundary, "objectives": objectives,
    "alignment": alignment, "dispatch": dispatch, "unwrapped": unwrapped, "forward": recheck, "recheck": recheck, "grace": grace,
    "calibrate": calibration, "masked": masked, "veiled": veiled, "prior": hidden,
    "unwind": hidden, "hidden": hidden, "still": travel, "march": travel,
    "remote": replicas, "peers": paired,
}


def describe(case, rows):
    if case in ("hidden", "unwind", "prior", "march", "still"):
        return attack_summary(case, rows)
    if case == "alignment":
        return alignment_summary(rows)
    if case == "dispatch":
        return dispatch_summary(rows)
    if case == "unwrapped":
        for name in sorted({r["action"] for r in rows}):
            sub = [r for r in rows if r["action"] == name]
            print(name, "issued, claimed before edit / started / final",
                  counts(sub,"priorIssued","claimed","started","observed"))
        return
    if case in {"recheck", "forward"}:
        return recheck_summary(rows)
    if case == "objectives":
        for action in sorted({r["action"] for r in rows}):
            sub = [r for r in rows if r["offer"] and r["action"] == action]
            print(action, "start/issue frame from edit/old plan/shared/control/actual",
                  counts(sub, "started", "offset", "oldAtIssue", "shared", "control", "observed"))
        return
    if case == "grace":
        for action in sorted({r["action"] for r in rows}):
            sub = [r for r in rows if r["action"] == action]
            print(action, "order/clear at offset, held after, release, final",
                  counts(sub, "offset", "clear", "heldAfter", "issued", "final"))
        return
    if case == "veiled":
        return veil_summary(rows)
    if case == "cost":
        for key in sorted({r["key"] for r in rows}):
            print(key, "median us per call, including loop",
                  {n: median(r["micros"] for r in rows if r["key"] == key and r["size"] == n)
                   for n in sorted({r["size"] for r in rows})})
    elif case == "remote":
        return replica_summary(rows)
    elif case == "peers":
        return peer_summary(rows)
    if case == "lend":
        print("method, visited, matched", counts(rows, "action", "visit", "equal"))
        print("both", counts([r for r in rows if r["visit"] and r["equal"]], "case", "action"))
    elif case == "masked":
        print("valid, ATTACK, cover, assigned, targeting, labels", counts(rows, "valid", "stable", "cover",
              "assigned", "targeting", "commands"))
        print("action, offer, method, west plan", counts([r for r in rows if r["valid"] and r["stable"]],
                                                        "action", "cover", "launch", "west"))
    elif case == "restore":
        intervention = [r for r in rows if r["action"] != "control"]
        for act in sorted(set(r["action"] for r in intervention)):
            selected = [r for r in intervention if r["action"] == act]
            print(act, counts(selected, "control", "observed"), "disagreed",
                  counts([r for r in selected if not r["equal"]], "case"))
            aligned = [r for r in selected if r["aligned"] and r["control"] in {"point", "route", "attached"}]
            print("aligned", len(aligned), "history", counts(aligned, "control", "review"))
        print("subsequent orders", counts(rows, "accepted"), "minimum gain", min(r["directGain"] for r in rows),
              "remaining claims", sum(r["claim"] for r in rows))
    elif case == "inventory":
        for r in rows:
            print(r["total"], r["filtered"], r["events"], r["paths"])
    elif case == "calibrate":
        for k in sorted(set(r["key"] for r in rows)):
            sub = [r for r in rows if r["key"] == k]
            print(k, sub[0]["distance"], "ATTACK, also moving, target outside ATTACK (samples)",
                  *(sum(r[f] for r in sub) for f in ("attack", "moving", "targetWithout")))
    elif case == "orders":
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
            print(key, counts(sub, "method", "same"), "began", sum(r["began"] for r in sub), "west", sum(r["west"] for r in sub),
                  "stop", sum(r["holds"] for r in sub), "peak", max(r["peak"] for r in sub))


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs", type=Path, nargs="+")
    parser.add_argument("--csv", action="store_true", help="one scene only, one row per lane")
    args = parser.parse_args()
    seen = set()
    groups = defaultdict(list)
    missions = Counter()
    writer = None
    scene = None
    observers = set()
    for path in args.logs:
        m = Mission(path)
        require(m.run not in seen, f"duplicate {m.run}")
        seen.add(m.run)
        observers.add(m.formation_task)
        require(len(observers)==1, "summarize original and quieter captures separately")
        require(not args.csv or scene in (None, m.case), "CSV needs a single scene")
        scene = m.case
        if not args.csv and m.case in ("march", "still", "hidden", "prior", "unwind", "masked", "veiled"):
            print(m.run, m.case, m.variant, m.cycle, "no stimulus", sorted(m.unique("miss")))
        missions[m.case, m.variant, m.light] += 1
        for row in ANALYZE[m.case](m):
            data = dict(run=m.run, arm=m.arm, cycle=m.cycle, light=m.light, ownerHC=m.owner_hc,
                        formationTaskRead=m.formation_task, **row)
            if args.csv:
                if writer is None:
                    writer = csv.DictWriter(sys.stdout, list(data))
                    writer.writeheader()
                writer.writerow(data)
            else:
                groups[m.case, m.variant, m.light].append(data)
    if not args.csv:
        print("formationTask option", "on" if True in observers else "off")
        for (case, arm, light), n in sorted(missions.items()):
            rows = groups[case, arm, light]
            print(case, arm, "light" if light else "full", f"{n} missions, {len(rows)} rows")
            if rows:
                describe(case, rows)


if __name__ == "__main__":
    main()
