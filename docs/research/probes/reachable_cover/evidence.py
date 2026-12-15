"""Strict RPT reader for the released gameplay and research-only overlays."""
from collections import Counter, defaultdict
from hashlib import sha256
import json
from math import dist, cos, sin, radians
from pathlib import Path
import re
import sys

from design import STREET, BURST, COST, REFERENCE, GAME, HARNESS, HERE, assignments, sign

sys.path.insert(0, str(HERE.parent))
from records import parse_rpt_log, verify_engine, expected_engine


def require(ok, message):
    if not ok:
        raise ValueError(message)


def one(rows, name):
    found = [r for r in rows if r[0] == name]
    require(len(found) == 1, f"expected one {name}, got {len(found)}")
    return found[0]


def read(path):
    path = Path(path)
    text = path.read_text()
    lines = text.splitlines()
    meta = json.loads(lines[0])
    v = parse_rpt_log(lines)
    counts = v.reported_total, v.reported_passed, v.reported_failed, v.reported_skipped
    require(not meta["timeout"] and v.suite_started and v.is_success() and v.passed == ["test_probe"]
            and counts == (1, 1, 0, 0), f"mission verdict {counts} {v.failed} {v.script_errors[:2]}")
    verify_engine(text)
    header, = (s.split("[BCR CONFIG] ", 1)[1] for s in lines if "[BCR CONFIG] " in s)
    product, fsm, cba, mod = header.split(" | ")
    major, minor, build = expected_engine().split(".")
    expected = ["Arma 3", "Arma3", int(major + minor), int(build), "Stable", True, "Linux", "x64"]
    require(json.loads(product)[:8] == expected and (fsm, cba, mod.strip()) ==
            (r"x\bcombat\addons\main\fsm\danger.fsm", "[3,20,0,261124]", "1.26"), header)
    require(meta["topic"] == "reachable_cover" and meta["harness"] == HARNESS and
            meta["build"]["revision"] == GAME and meta["expected_engine"] == expected_engine(), "build pins")
    for key in [meta["build"]["mod_sha256"], meta["build"]["pbo_sha256"], meta["fixture"], meta["overlays"],
                meta["mission_source"], meta["mission"], meta["cfg"]]:
        require(re.fullmatch("[0-9a-f]{64}", key), "invalid digest")
    params = meta["params"]
    world, hops, trace, design, direction = meta["design"]
    require(params[0] == "detail" and not params[4] and meta["world"] == world and direction == sign(params[3]),
            "wrong arm, world or mirror")
    rows = [json.loads(line.split("[BCR] ", 1)[1]) for line in lines if "[BCR] " in line]
    setup = one(rows, "setup")
    require(rows[0] == setup and setup[1:7] == [*params[:4], 2, False] and
            setup[8:] == [True, True, True, ["true", "true", "true", "-1", "[]"]], f"setup {setup}")
    require(rows[1] == one(rows, "roster") and rows[2] == one(rows, "settings")
            and rows[2][1:16] == [world, True, 1, [40,25], True, True, False, True, True, True, -1, 12, 8, 4, 4],
            "stock roster or settings")
    require(rows[-1] == one(rows, "end") == ["end", params[1], len(rows)-4, hops, trace], "missing records")
    data = rows[3:-1]
    if params[1] in STREET:
        from read_street import validate
        validate(meta,data)
        return meta,data
    if params[1] in BURST:
        from read_burst import validate
        validate(meta,data)
        return meta,data
    if params[1] in REFERENCE:
        from read_reference import validate
        validate(meta,data)
        return meta,data
    if params[1] in COST:
        from profile_cost import validate
        validate(meta, data)
        return meta, data
    require(sum(r[0] == "finish" for r in data) == len(design), "unfinished mission")
    if params[1] == "models":
        require(world == "VR" and sum(r[0] in ("model","absent") for r in data) == 17, "model inventory")
    elif params[1] == "survey":
        require(world == "Altis" and [r[1] for r in data if r[0] == "area"] == list(range(4)), "survey")
    else:
        validate_course(meta, data)
    return meta, data


def validate_decisions(rows, arm, trace, hops):
    choices = [r for r in rows if r[0] == "choose"]
    require([c[2] for c in choices] == list(range(1, len(choices)+1)), "choice index")
    for c in choices:
        i = c[2]
        opts = [r for r in rows if r[0] == "option" and r[2] == i]
        require(c[4] == c[5] and c[6] >= 0 and all(0 <= n <= 4 for n in c[16]), "clock or budgets")
        require(opts and max(o[4] for o in opts) == c[18] and
                any(o[3:5] == c[17:19] for o in opts), "winner")
        applied = one([r for r in rows if r[0] == "apply" and r[2] == i], "apply")
        if applied[4] == "move":
            require(c[17] in ("cover", "smoke") and c[24] and not c[23], "move permission")
        for o in opts:
            if o[3] not in ("stay", "continue", "cover"):
                continue
            require(abs(sum(o[11])-o[4]) < 0.002, f"score terms {o}")
            require(o[9] == "sampled" or o[11][9] == 0, "unmeasured refund")
        objects = [r for r in rows if r[0] == "object" and r[2] == i]
        points = [r for r in rows if r[0] == "point" and r[2] == i]
        require(trace or not objects and not points, "unexpected detail")
        require(len(objects) <= 16 and len(points) == sum(o[9] for o in objects), "missing candidates")
        if arm in ("G","K","N","M","P","J"):
            require(sum(o[10] for o in objects) <= 1, "more than one expansion")
        for obj in objects:
            group = [r for r in points if r[3] == obj[3]]
            n, count, eligible = obj[8:]
            require([p[4] for p in group] == list(range(-n, count-n)), "enumeration")
            cheap = arm in ("G","K","N","M","P","J")
            expected_extra = 3 if cheap else 8 if arm in ("C","D","E","F","H","S") else 0
            require(count-n == (expected_extra if eligible else 0), "submitted additions")
            turns = 0
            for p in group:
                if len(p) == 7:
                    require(p[6] in ("water","slope","outside","travel","reserved","occupied","space","exposed","class"),
                            "rejection reason")
                    continue
                _, _, _, _, idx, _, status, height, _, bonus, delta, why, bend, blocked, legs, short, *times = p
                if cheap or arm == "I":
                    require(why in ("footprint","box only","unmeasured","estimate","estimate exposed") and
                            not bend and not legs and ((why == "estimate") == (idx >= 0 and status == "scored")),
                            "invalid predicted slot")
                    increment = max(0,(4 if arm=="P" else 8)-bonus)
                    if short:
                        margin = .30 if arm=="M" else .50
                        require(abs(dist(short[:2],[0,0])-margin)<.03, "estimate depth")
                    require((arm!="N" or not blocked and why!="footprint") and
                            delta == (-8 if blocked else increment if why == "estimate" else 0) and
                            (not blocked or idx < 0 and bonus == 8 and why in ("footprint","box only")),
                            "proxy credit")
                    continue
                planned = eligible and height == "full" and (arm in ("C","D","E","F","H","S") or (arm == "B" and bonus > 0))
                require((why != "unmeasured") == planned, "plan assignment")
                require(bend == (planned and idx >= 4 and turns < 2), "corner allowance")
                turns += bend
                require(not blocked or (arm in ("B","D","E","F","H","S") and idx < 0 and bonus == 8 and
                        why in ("obstacle","low obstacle")), "invalid correction")
                require(not planned or hops or why == "disabled", "disabled planner")
                require(legs in (0,1,2) and (legs != 2 or bend) and (bool(legs) == (why in ("","exposed short"))),
                        "route evidence")
                if short:
                    require(abs(dist(short[:2], [0,0])-0.5) < 0.03, "unexpected stopping margin")
                passed = why == "" and arm in ("C","D","E","F","H","S")
                credit = {"E": 0, "H": 8-bonus}.get(arm, 8)
                require(arm != "F" or why != "exposed short", "margin unexpectedly active")
                require(delta == (-8 if blocked else credit if passed else 0), "wrong credit")
                require(status == ("scored" if idx < 0 or passed else "route rejected"), "retention")
                require(all(ms >= 0 for ms in times[:3]), "negative duration")
            # For the original flat wall panels there is one positive finalist per contributing object.
            scored = [p for p in group if len(p)>7 and p[6] == "scored" and p[8]+p[10] > 0]
            if cheap and eligible:
                report = one([r for r in rows if r[0]=="reduce" and r[2:4]==[i,obj[3]]], "reduce")
                require(report[6] in (0,1,2) and (arm == "K" or report[6] == 0), "extra work")
                if arm == "J":
                    require(report[5] in ("","no estimate","old better","end blocked") and
                            (report[4]<0 or report[5] in ("","end blocked")), "end check classification")
                if report[5]:
                    # The release backup was saved before discount or the positive-score floor.
                    scored = [p.copy() for p in group if len(p)>7 and p[4]<0 and p[6]=="scored" and p[8]>0]
                    require(abs(max([p[8] for p in scored]+[0])-report[8]) < .002, "restored backup")
                    for p in scored:
                        p[10] = 0
                else:
                    require(report[4] >= 0 and (arm != "K" or report[6] > 0), "no winner confirmation")
            if scored:
                top = max(p[8]+p[10] for p in scored)
                require(any(o[3] == "cover" and o[8] == p[4] and abs(top-p[8]-p[10]) < .002 and
                            abs(sum(o[11][:8])-top) < .003 and
                            dist(o[5][:2], [x+y for x,y in zip(p[5][:2],c[20][:2])]) < .03
                            for p in scored for o in opts), f"shortlist mismatch {top} {scored}")
    for r in rows:
        if r[0] == "probe":
            require((not r[5]) == bool(r[6]) and r[7] <= 12.001 and r[10] >= r[9], "dispatch plan")


def validate_course(meta, data):
    _, panel, window, r, _ = meta["params"]
    world, hops, trace, design, direction = meta["design"]
    order = sorted(enumerate(design), key=lambda x: (x[0] + (r-1)*4) % 9)
    arms = [row[1] for site, row in order[:4]]
    require(design == assignments(panel, r, arms), "layout assignment")
    _, zero, count, last, gap, elapsed, mirror = one(data, "clock")
    require(window == 14 and count == 140 and gap <= .2 and 13.8 <= last < 14 and 14 <= elapsed < 14.3 and
            mirror == direction, "sampling clock")
    ticks = [row for row in data if row[0] == "tick"]
    require([t[1] for t in ticks] == list(range(count)) and all(abs(t[2] - t[1]/10) < .21 for t in ticks) and
            all(0 < b[2] - a[2] <= .20001 and b[3] > a[3] for a,b in zip(ticks,ticks[1:])), "sample gap")
    by_lane = defaultdict(list)
    for event in data:
        if event[0] not in ("tick","clock"):
            by_lane[event[1]].append(event)
    if panel == "obstruction":
        for site, spec in enumerate(design):
            if spec[-1] in ("lane","taken"):
                parked = by_lane.pop(100+site,[])
                require(all((e[0] in ("option","skip")) or (e[0]=="choose" and e[8]=="locked" and
                            not e[24]) or (e[0]=="apply" and e[4] not in ("move","smoke")) for e in parked),
                        "occupant admitted")
    require(set(by_lane) == set(range(9)), "unexpected actors")
    for site, rows in by_lane.items():
        lane = one(rows, "lane")
        require(lane[2] == design[site] and lane[8:11] == [[True]*3,True,True] and
                lane[12:15] == ["STAND","AWARE",""], f"initial state {lane}")
        pair, arm, model, along, offset, facing, angle, *extra = lane[2]
        if panel == "obstruction":
            kind, = extra
            people = {"lane": 3.9,"taken": 6.9}
            objects = one(rows,"block")[2]
            _, _, nearest, contacts, final = one(rows,"clearance")
            require([e[2] for e in rows if e[0]=="nonperson"] == list(range(count)), "nonperson ray coverage")
            if kind in people:
                require(len(objects)==1 and nearest<100 and objects[0][0]=="B_Soldier_F"
                        and dist(objects[0][1][:2], [people[kind]*direction,-3.4]) < .25 and
                        dist(final[0][:2],objects[0][1][:2]) < .3, "person placement")
            else:
                expected = [[3*direction,-3.8]] if kind=="return" else [[6*direction,i] for i in (-5.24,5.24)]
                require(nearest==100 and len(objects)==len(expected) and
                        all(x[0]=="Land_CncWall4_F" and dist(x[1][:2],loc)<.04 for x,loc in zip(objects,expected)), "wings")
        sites = [[14299,18622],[8480,14007],[11715,15000],[13234,22526],[17160,12600],
                 [18900,16280],[20938,13719],[23400,17700],[27037,21217]]
        start = sites[site] if world == "Altis" else [1000+3050*(site%3),1000+3050*(site//3)]
        require(lane[3] == [*start,0], "site")
        theta = radians(angle * direction)
        require(lane[4] == model and dist(lane[5][:2],[direction*along,offset]) < .04 and
                abs(lane[6]-facing) < .05 and dist(lane[7][:2],[15*sin(theta),15*cos(theta)]) < .25, "geometry")
        require(one(rows,"calibration")[2:] == [True,True,True,0], "invalid transverse ray")
        steps = one(rows, "steps")
        require(steps[2] >= count and steps[7] <= .2 and steps[6] >= 13.8, "invalid sweep")
        known = one(rows, "known")
        require(abs(known[2]-zero) < .001 and known[3:] == [4,False,hops], f"recognition {known}")
        obs = [s for s in rows if s[0] == "sample"]
        require([s[2] for s in obs] == [t[2] for t in ticks], "observation grid")
        end = one(rows, "finish")
        n = Counter(s[0] for s in rows)
        require(end[2:6] == [True]*4 and end[6:10] == [n["source"], n["cue"], n["response"], n["choose"]],
                f"cutoff {end}")
        treatment = arm.split("_")[0]
        validate_decisions(rows, "A" if not hops and treatment in ("G","K","N","M","P","J") else treatment, trace, hops)
    return by_lane
