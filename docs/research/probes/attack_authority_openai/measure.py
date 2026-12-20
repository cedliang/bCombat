"""Account for every assignment. Events use logging order, intervals use left-hand samples."""

import csv
from collections import defaultdict, namedtuple, Counter
from itertools import pairwise
from math import dist
from pathlib import Path
from statistics import mean
import sys
from check import verify

State = namedtuple(
    "State",
    """pos speed pose cmd plan task own stop moving level age anchor gap gap0 prior
    trigger form fl leader separation slot wp count wtype attack assigned pursuit force unitpos
    sidestep hop threat quiet deadline goal local alive behaviour animation overwatch waypoint
    mode group enabled flags peek stopped native via live paused brake""",
)
Row = namedtuple("Row", "kind t i data st views frame")
ATTACK = {"ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"}


def xy(a, b):
    return dist(a[:2], b[:2])


def events(raw):
    return [
        Row(*r[:4], State(*r[4]), *r[5:]) if len(r) == 7 else Row(*r, None, [], None) for r in raw[3:-1]
    ]


def eyes(r):
    live = [i for i in range(len(r.views)) if r.st.live[i]]
    seen = {i for i in live if r.views[i][2] and max(r.views[i][3:5]) > 0.5 and r.views[i][7] <= 2}
    masks = {i: (r.views[i][0] & 7).bit_count() for i in live}
    return masks, seen


def export(folder, name, table):
    if not table:
        return
    with (folder / (name + ".csv")).open("w", newline="") as stream:
        writer = csv.DictWriter(stream, list(dict.fromkeys(k for row in table for k in row)))
        writer.writeheader()
        for row in table:
            writer.writerow({k: round(v, 4) if isinstance(v, float) else v for k, v in row.items()})


def phase(r):
    return r.data[1] if r.kind == "owner" and r.data[0] == "cover" else ""


def episodes(track, label, cutoff, links):
    hold, leg = None, None
    trips, holds = [], []
    best = 0
    for r in track:
        s, t = r.st, r.t
        if t >= cutoff:
            break
        if s is None:
            continue
        p = phase(r)
        if r.kind == "claim" or not s.alive:
            hold = None
            if leg is not None:
                leg["reason"] = "new claim" if s.alive else "died"
            leg = None
        if r.kind == "claim":
            dest = r.data[1]
            best = xy(s.pos, dest)
            match = None
            leg = dict(
                **label,
                start=t,
                distance=best,
                via="",
                attacked=s.cmd in ATTACK,
                attackAt=-1,
                hopAttack=False,
                attackVia="",
                issueMarks=0,
                matchedLoss=0,
                continuousLoss=0,
                matchFrom=-1,
                matchTo=-1,
                closest=best,
                endError=best,
                reason="censored",
                arrived=False,
                holdAt=-1,
                endAt=t,
                visit=False,
            )
            trips.append(leg)
        if leg is not None:
            error = xy(s.pos, dest)
            best = min(best, error)
            leg.update(endError=error, closest=best, endAt=t, visit=best <= 2)
            if p == "moving" and not leg["via"]:
                leg["via"] = r.data[3]
            if r.kind == "issue" and r.data[1] in ["moveTo", "doMove"]:
                leg["issueMarks"] += 1
            if s.cmd in ATTACK:
                if leg["attackAt"] < 0:
                    leg.update(attackAt=t, attackVia="hop" if s.hop else s.via)
                leg["hopAttack"] |= s.hop
                if s.plan and xy(s.plan[0], dest) <= 0.2:
                    leg["matchedLoss"] = max(leg["matchedLoss"], error - best)
            if r.kind == "poll":
                if s.cmd in ATTACK and s.plan and xy(s.plan[0], dest) <= 0.2:
                    if match is None or error < match[0]:
                        match = error, t
                    if error - match[0] > leg["continuousLoss"]:
                        leg.update(continuousLoss=error - match[0], matchFrom=match[1], matchTo=t)
                else:
                    match = None
            if p in ["holding", "arrived", "abandoned", "released"]:
                leg.update(
                    reason=r.data[4],
                    arrived=p in ["holding", "arrived"],
                    holdAt=t if p == "holding" else -1,
                )
                leg = None
        if p == "holding":
            at = s.pos
            hold = dict(
                **label,
                start=t,
                startAttack=s.cmd in ATTACK,
                attackAt=-1,
                displacement=0,
                underAttack=0,
                target=-1,
                shots=0,
                hits=0,
                lateHits=0,
                protected=0,
                fire=False,
                peek=False,
                brake=False,
                end=t,
            )
            holds.append(hold)
        if hold is not None:
            if not s.stop or p == "released":
                hold = None
            else:
                offset = xy(s.pos, at)
                hold.update(displacement=max(hold["displacement"], offset), end=t)
                if s.cmd in ATTACK:
                    if hold["attackAt"] < 0:
                        hold.update(attackAt=t, target=s.attack)
                    hold["underAttack"] = max(hold["underAttack"], offset)
                    hold["fire"] |= s.task.endswith("_fire")
                    hold["peek"] |= bool(s.peek)
                    hold["brake"] |= s.brake
                    if r.kind == "shot" and r.data[1]:
                        hold["shots"] += 1
                        if r.data[0] in links:
                            hold["hits"] += 1
                            hold["lateHits"] += offset > 3
                            hold["protected"] += any(eyes(r)[0].get(j, 0) >= 2 for j in links[r.data[0]])
    return trips, holds


def mission(m, seq, tables):
    _, color, duty, risk, arm = m["params"][1].split("_")
    label = dict(run=m["run"], color=color, duty=duty, risk=risk, arm=arm, rep=m["params"][3])
    n = 12
    cutoff = 80
    tracks = [[] for _ in range(n)]
    shots = {}
    links = defaultdict(set)
    for r in seq:
        if r.st is not None:
            tracks[r.i].append(r)
        if r.kind in ("shot", "enemy") and r.data[1]:
            shots[r.data[0]] = r
        if r.kind == "impact":
            sid, who = r.data
            shot = shots.get(sid)
            if shot and shot.t < cutoff and 0 <= r.t - shot.t <= 3:
                if shot.kind == "shot" and who == shot.i and r.i >= n:
                    links[sid].add(r.i - n)
                if shot.kind == "enemy" and who == n + shot.i and 0 <= r.i < n:
                    links[sid].add(r.i)
    stats = Counter()
    priv = next((r for r in seq if r.kind == "private"), None)
    tick = [r for r in seq if r.kind == "tick"]
    after = next(r for r in tick if r.t >= cutoff)
    stats["enemyDeaths"] = sum(not v[4] for v in after.data[0])
    stats["cost"] = mean(r.data[1] for r in tick)
    stats["passes"] = sum(r.kind == "pass" and r.t < cutoff and r.data[1] >= 0 for r in seq)
    stats["incoming"] = sum(shots[sid].kind == "enemy" for sid in links)
    for i, track in enumerate(tracks):
        ident = dict(**label, i=i)
        trips, holds = episodes(track, ident, cutoff, links)
        tables["trips"] += trips
        tables["holds"] += holds
        stats.update(
            dict(
                claims=len(trips),
                arrivals=sum(x["arrived"] for x in trips),
                attacked=sum(x["attackAt"] >= 0 for x in trips),
                lost=sum(not x["arrived"] and x["reason"] != "censored" for x in trips),
                censored=sum(x["reason"] == "censored" for x in trips),
                holds=len(holds),
                overlaps=sum(x["attackAt"] >= 0 for x in holds),
                displaced=sum(x["underAttack"] > 3 for x in holds),
                allDrift=sum(x["displacement"] > 3 for x in holds),
            )
        )
        polls = [r for r in track if r.kind == "poll"]
        assert polls[0].t < 0.1 and polls[-1].t >= 130 and all(r.st.local for r in polls if r.st.alive)
        last = next(r for r in polls if r.t >= cutoff)
        final = polls[-1]
        stats["deaths"] += not last.st.alive
        stats["north"] += last.st.pos[1] - polls[0].st.pos[1]
        for a, b in pairwise(polls):
            s = a.st
            if a.t >= cutoff or not s.alive:
                continue
            dt = min(b.t, cutoff) - a.t
            masks, seen = eyes(a)
            stats["seconds"] += dt
            stats["attack"] += dt * (s.cmd in ATTACK)
            stats["lock"] += dt * (not s.flags[0])
            stats["same"] += dt * (s.cmd in ATTACK and s.attack == s.assigned and s.assigned >= 0)
            stats["split"] += dt * (
                s.cmd in ATTACK and s.attack != s.assigned and min(s.attack, s.assigned) >= 0
            )
            stats["occupied"] += dt * (s.cmd in ATTACK and s.stop)
            stats["assigned"] += dt * (s.assigned >= 0)
            stats["focus"] += dt * (s.attack >= 0)
            stats["observing"] += dt * bool(seen)
            stats["braking"] += dt * s.brake
            stats["spread"] += dt * s.separation
            stats["separate"] += dt * (s.separation > 30)
            stats["suppressed"] += dt * (s.native > 0.1)
            if masks:
                stats["opposed"] += dt
                stats["open"] += dt * (min(masks.values()) == 0)
                stats["still"] += dt * (min(masks.values()) == 0 and s.speed < 0.5)
                stats["safe"] += dt * (min(masks.values()) == 3)
                stats["joint"] += dt * any(masks[j] >= 2 for j in seen)
                stats["fullJoint"] += dt * any(masks[j] == 3 for j in seen)
        issue = defaultdict(lambda: -100)
        under = False
        hit = False
        fired = False
        for r in track:
            s = r.st
            if r.t >= cutoff:
                break
            if r.kind == "change" and s.alive:
                if s.cmd in ATTACK and not under:
                    stats["starts"] += 1
                    tables["starts"].append(
                        dict(
                            **ident,
                            t=r.t,
                            leader=s.leader == i,
                            mode=s.mode,
                            group=s.group,
                            own=s.own,
                            stop=s.stop,
                            moving=s.moving,
                            via=s.via,
                            hop=s.hop,
                            task=s.task,
                            peek=s.peek,
                            assigned=s.assigned,
                            target=s.attack,
                            flags=s.flags,
                            parent=s.fl,
                            form=s.form,
                            frame=r.frame,
                            **{
                                cmd: (r.t - issue[cmd] if cmd in issue else -1)
                                for cmd in (
                                    "doTarget",
                                    "doFire",
                                    "doWatch",
                                    "reveal",
                                    "moveTo",
                                    "suppressFor",
                                    "doMove",
                                )
                            },
                        )
                    )
                under = s.cmd in ATTACK
            if r.kind == "issue":
                issue[r.data[1]] = r.t
                stats[r.data[1]] += 1
                if r.data[0] == "initiative" and r.data[1] == "doTarget":
                    stats["handbacks"] += 1
            if r.kind == "choice":
                stats["choices"] += 1
                stats["coverWins"] += r.data[9] == "cover"
            if r.kind == "admit":
                stats["admit"] += bool(r.data[0])
            if phase(r) == "requested":
                stats["requested"] += 1
            if r.kind == "shot" and r.data[1]:
                fired = True
                stats["shots"] += 1
                if r.data[0] in links:
                    hit = True
                    masks, seen = eyes(r)
                    stats["hits"] += 1
                    stats["attackHits"] += s.cmd in ATTACK
                    stats["protectedHits"] += any(masks.get(j, 0) >= 2 for j in links[r.data[0]])
        stats["contributors"] += hit
        stats["shooters"] += fired
        stats["attackers"] += any(r.t < cutoff and r.st.cmd in ATTACK for r in track)
        stats["lateAttackers"] += any(r.t >= 80 and r.st.cmd in ATTACK for r in track)
        stats["endStop"] += final.st.alive and final.st.cmd == "STOP"
        stats["endBrake"] += final.st.brake
        stats["endStopped"] += final.st.alive and final.st.stopped
        for role, goal, a in [
            ("private", [4320, 3895], priv),
            ("leader", [3620, 4005], next(r for r in polls if r.t >= 90)),
        ]:
            if (role == "private" and (not a or a.i != i)) or (role == "leader" and a.st.leader != i):
                continue
            if final.st.alive and (role == "private" or final.st.leader == i):
                stats[role] += 1
                stats[role + "Plan"] += bool(final.st.plan and xy(final.st.plan[0], goal) < 2)
                stats[role + "Gain"] += xy(a.st.pos, goal) - xy(final.st.pos, goal) > 10
    stats["spread"] /= stats["seconds"]
    tables["missions"].append(dict(**label, **stats))


def main(out, dirs):
    tables = defaultdict(list)
    out.mkdir(exist_ok=True, parents=True)
    for d in dirs:
        for path in sorted(Path(d).glob("*.rpt")):
            m, s = verify(path)
            mission(m, events(s), tables)
    keys = sorted(set().union(*(r.keys() for r in tables["missions"])))
    groups = defaultdict(list)
    for r in tables["missions"]:
        groups[r["color"], r["duty"], r["arm"]].append(r)
        for k in keys:
            r.setdefault(k, 0)
    for (color, duty, arm), rs in sorted(groups.items()):
        tables["means"].append(
            dict(
                color=color,
                duty=duty,
                arm=arm,
                n=len(rs),
                **{
                    k: mean(r[k] for r in rs)
                    for k in keys
                    if k not in ("run", "color", "arm", "rep", "duty", "risk")
                },
            )
        )
    for name, table in tables.items():
        export(out, name, table)


if __name__ == "__main__":
    main(Path(sys.argv[1]), sys.argv[2:])
