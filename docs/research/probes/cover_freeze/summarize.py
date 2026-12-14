"""Validate the dedicated-server evidence and print one outcome per lane or arm."""
import argparse
import json
from collections import Counter, defaultdict, namedtuple
import csv
from math import dist, hypot, sin, cos, radians
from pathlib import Path
from statistics import median
from types import SimpleNamespace
import sys

from launch import BASE, CANDIDATE, COMPARABLE, FIELD, FIRST, PANELS, formation
from records import read

Sample = namedtuple("Sample", """
    t x y d speed yaw stance cmd state plan error supp pressure knowledge behaviour mode
    target auto cap exposed owned hop shots anim move path lowered fsm autocombat fire suppression pose
""")


def check(condition, detail):
    if not condition:
        raise ValueError(detail)


def first(samples, predicate):
    return next((s.t for s in samples if predicate(s)), None)


SITES = json.loads("\n".join(line for line in Path(__file__).with_name("sites.sqf").read_text().splitlines()
                            if not line.startswith("//")))


TIMING = {"concreteTiming", "stoneTiming"}
MID_ROUTE = {"suddenStop", "contactStop"}
DEPTH = {"concreteDepth", "stoneDepth"}
SPREAD = {"concreteSpread", "stoneSpread"}
SHAPES = TIMING | DEPTH | SPREAD | {"concreteAngle", "stoneAngle"}
TURNS = SHAPES | {"turnCourse", "wallTurn", "duelTurn", "suddenGroupTurn"}
RANKING = TURNS | {"wallRank", "duelRank", "wallMargin", "duelMargin", "wallSpan", "duelSpan", "wallRay", "duelRay"}
OUTDOOR = RANKING | {"wallEnds", "duelEnds"}
EXTENSIONS = TIMING | {"snapTask", "suddenSnap", "duelSnap", "snapHold", "suddenHold", "snapRace",
              "suddenSnapOff", "suddenHoldOff"}


def extension_limit(panel, arm):
    if panel in TIMING:
        return (0,0,18)[arm%3]
    return ((0,18,18) if panel == "snapRace" else (0,12,18))[arm%3]


def check_team(row, west):
    check(row == [[True]*west, [False]*(west+1), [True]*(west+1)], "initial sight or hearing")


def autonomous(panel):
    return panel.startswith("fresh") or panel in {
        "duelSnap", "duelTrip", "duelTurn", "duelRay", "duelSpan", "duelMargin", "duelRank", "duelEnds", "duel", "duelDamage", "rescue", "routeLive",
        "attentionLive", "signalLive", "revealOn", "revealOff", "answerOn", "answerOff"
    }


def verify_lane(world, panel, arm, site, name, start, goal, burst, barrier):
    index = 9 if autonomous(panel) and site == 1 else site
    position = SITES[index] if world == "Altis" else [1000 + site % 3 * 3050, 1000 + site // 3 * 3050, 0]
    check(start == position, "site location")
    # Check the primary comparisons independently of their SQF dispatch.
    if panel in EXTENSIONS:
        expected = "hit" if panel in {"snapTask","snapHold","snapRace"} else "natural"
        check(name == ("clearTurn" if panel in TIMING else expected) and burst == (0 if panel=="duelSnap" else 11)
              and barrier and dist(start,goal) == 14, "late snap assignment")
    if panel == "light":
        expected = ("hit", "careHit", "lightHit")[arm % 3]
        check(name == expected and burst == 8 and barrier == (3 <= arm < 6)
              and dist(start, goal) == (18 if arm >= 6 else 14), "fixed comparison")
    if panel in {"suddenGroupOn","suddenGroupOff"}:
        check(name == "natural" and burst == 11 and barrier and dist(start,goal) == 14, "contact by role")
    if panel in {"wallChoice","wallCourse","suddenGroupChoice"}:
        check(name == ("natural","farBend","nextBend")[arm%3] and burst == 11
              and barrier and dist(start,goal) == 14, "second finalist")
    if panel in {"wallTrip","duelTrip"}:
        check(name == ("natural","bendHit","farBend")[arm%3] and burst == (11 if panel == "wallTrip" else 0)
              and barrier and dist(start,goal) == 14, "extended corner")
    if panel in TURNS:
        expected = "clearTurn" if panel in TIMING | DEPTH else ("natural","endTurn","clearTurn")[arm%3]
        if panel in SPREAD:
            expected = ("natural","clearTurn","clearTurn")[arm%3]
        check(name == expected and burst == (0 if panel=="duelTurn" else 11)
              and barrier and dist(start,goal) == 14, "near corner control")
    if panel in {"wallRay","duelRay"}:
        check(name == ("natural","ray","step")[arm%3] and burst == (11 if panel == "wallRay" else 0)
              and barrier and dist(start,goal) == 14, "projected slot")
    if panel in {"wallSpan","duelSpan"}:
        check(name == ("natural","margin","span")[arm%3] and burst == (11 if panel == "wallSpan" else 0)
              and barrier and dist(start,goal) == 14, "wall end sampling")
    if panel in {"wallMargin","duelMargin"}:
        check(name == ("natural","rank","margin")[arm%3] and burst == (11 if panel == "wallMargin" else 0)
              and barrier and dist(start,goal) == 14, "stop distance comparison")
    if panel in {"wallRank","duelRank"}:
        check(name == ("natural","ends","rank")[arm%3] and burst == (11 if panel == "wallRank" else 0)
              and barrier and dist(start,goal) == 14, "access comparison")
    if panel in {"wallEnds","duelEnds"}:
        check(name == ("natural","prefer","ends")[arm%3] and burst == (11 if panel == "wallEnds" else 0)
              and barrier and dist(start,goal) == 14, "outdoor alternatives")
    if panel == "wallQuiet":
        names = ("empty","emptyAware","emptyCare")*2 + ("empty","emptyAware","emptyDirect")
        check(name == names[arm] and burst == 0 and barrier and dist(start, goal) == 14, "quiet travel")
    if panel in {"modes","wallModes"}:
        names = ("hit","lightShamHit","lightStealthHit","lightAwareHit","lightSafeHit",
                 "lightEventHit","lightHit","awareHit","coolHit")
        check(name == names[arm] and burst == 8 and barrier and dist(start, goal) == 14, "dispatch modes")
    if panel in {"edge", "walk"}:
        names = (("hit", "lightHit", "lightEventHit") if panel == "walk"
                 else ("lightHit", "lightFrameHit", "lightEventHit"))
        check(name == names[arm % 3] and burst == 8 and barrier == (3 <= arm < 6)
              and dist(start, goal) == (18 if arm >= 6 else 14), "restoration comparison")
    if panel in {"duel", "duelDamage", "rescue"}:
        if panel == "rescue":
            labels = ("natural", "again", "lateCare", "renew")*2 + ("lightPass",)
            check(name == labels[arm] and barrier and dist(start, goal) == 14, "recovery comparison")
        else:
            label = ("natural", "lightPass", "stretch")[arm % 3] if panel == "duel" else "natural"
            check(name == label and barrier == (3 <= arm < 6)
                  and dist(start, goal) == (7 if arm >= 6 else 14), "contact comparison")
    if panel in {"events", "resume"}:
        expected = ("naturalHit", "careHit", "lightHit", "stretchHit", "launchHit",
                    "natural", "carePass", "lightPass", "stretch")[arm]
        check(name == expected and burst == 8 and not barrier and dist(start, goal) == 14, "event comparison")
    if panel in {"attention", "attentionLive"}:
        live = panel == "attentionLive"
        length = (7 if live else 18) if arm >= 6 else 14
        check(name == ("knownHit", "observeOnlyHit", "skipRevealHit")[arm % 3] and burst == (0 if live else 8)
              and barrier == (3 <= arm < 6) and dist(start, goal) == length, "knowledge comparison")
    if panel in {"freshOn","freshOff","freshEarlyOn","freshEarlyOff"}:
        check(name == ("natural","lightPass","lightEventHit")[arm%3] and burst == 0
              and barrier and dist(start, goal) == 14, "screened encounter")
    if panel in {"freshEarlyOrigin","freshEarlyRadar","suddenOrigin"}:
        names = ("allHit","skipPassHit","skipSoundHit","skipQueueHit","passOnlyHit","soundOnlyHit",
                 "queueOnlyHit","focusHit","lightInfoHit")
        check(name == names[arm] and burst == (11 if panel == "suddenOrigin" else 0) and barrier and dist(start,goal) == 14, "writer assignment")
    if panel == "suddenMeter":
        names = ("allHit","focusHit","zeroHit","zeroFocusHit","onceHit","lowHit","targetHit","clearMeterHit","fullFocusHit")
        check(name == names[arm] and barrier and dist(start,goal) == 14 and burst == 11, "counter comparison")
    if panel == "suddenGate":
        names = ("allHit","tickHit","waitHit","secondHit","orderHit","pathHit","recognisedHit","sightHit","focusHit")
        check(name == names[arm] and barrier and dist(start,goal) == 14 and burst == 11, "trigger timing")
    if panel == "freshEarlyRisk":
        check(name == ("allHit","focusHit","secondHit")[arm%3] and barrier
              and dist(start,goal) == 14 and not burst, "damage comparison")
    if panel == "freshEarlySense":
        check(name == ("allHit","sightHit","secondHit")[arm%3] and burst == 0
              and barrier and dist(start, goal) == 14, "knowledge timing")
    if panel in {"signal", "signalLive", "freshSignal", "freshEarlySignal", "suddenSignal", "suddenFixed"}:
        label = ("allHit", "boostHit", "focusHit", "muteHit", "newInfoHit",
                 "travelHit", "waitHit", "fixedHit", "lightInfoHit")[arm]
        check(name == label and burst == (11 if panel in {"suddenSignal","suddenFixed"} else 8 if panel == "signal" else 0)
              and barrier and dist(start, goal) == 14, "helper comparison")
    if panel in {"answerOn", "answerOff"}:
        check(name == ("natural", "natural", "lightPass")[arm%3] and burst == 0
              and barrier == (arm%3 != 0) and dist(start, goal) == (14 if barrier else 7), "post-contact layout")
    if panel in {"revealOn", "revealOff"}:
        check(name == "natural" and burst == 0 and barrier == (3 <= arm < 6)
              and dist(start, goal) == (7 if arm >= 6 else 14), "setting comparison")
    if panel in {"routeFirst", "routeLive"}:
        live = panel == "routeLive"
        check(name == ("observeHit", "sameHit", "adjustHit")[arm % 3] and burst == (0 if live else 8)
              and barrier == (live or 3 <= arm < 6) and dist(start, goal) == (14 if live or arm < 6 else 18),
              "path comparison")
    if panel == "race":
        label = ("onPath", "before", "normal")[arm//3] + ("OnlyHit", "NowHit", "ListenHit")[arm % 3]
        check(name == label and burst == 8 and not barrier and dist(start, goal) == 14, "order comparison")
    if panel == "routeGuard":
        names = ("adjustHit", "stopHit", "replaceHit", "pathOffHit", "lockedHit",
                 "newModeHit", "speedHit", "damageHit", "quietHit")
        check(name == names[arm] and burst == (0 if arm == 8 else 8) and not barrier
              and dist(start, goal) == 14, "path permissions")
    if panel in FIRST:
        names = ("stock", "clone", "exit", "exclude", "excludeExit", "noActions", "noFormation", "aware", "inPath")
        check(name == names[arm] and burst == 9 and not barrier
              and dist(start, goal) == (5 if panel == "shortOrder" else 14), "first cue assignment")
    if panel == "pressure":
        expected = ("hit", "zeroHit", "onceHit", "lowHit", "targetHit", "bothHit", "hit", "zeroHit", "lowHit")[arm]
        check(name == expected and burst == 8 and not barrier and dist(start, goal) == (7 if arm >= 6 else 14),
              "pressure comparison")


def inspect(path):
    meta, rows = read(path)
    mode, panel, window, rotation, hc = meta["params"]
    candidate = meta["baseline"] == CANDIDATE
    check((candidate or meta["baseline"] == BASE) and meta["topic"] == "cover_freeze" and not hc, "wrong study")
    markers = [r[1:] for r in rows if r[0] == "comparison"]
    if candidate:
        check(mode == "detail" and panel in COMPARABLE and markers == [[True,True,True]]
              and ["world","VR",0] in rows, "candidate identification")
    else:
        check(not markers, "comparison on primary build")
    radar = "retired" if candidate else panel != "freshEarlyRadar"
    check(mode in PANELS and panel in PANELS[mode] and panel not in FIELD, "wrong panel, use --field for benchmarks")
    clocks = [r for r in rows if r[0] == "clock"]
    check(len(clocks) == 1, "missing clock")
    _, t0, elapsed, count, gap, direction = clocks[0]
    check(1 <= rotation <= 50, "rotation")
    check(window == (28 if panel.startswith("fresh") else 14)
          and window <= elapsed < window + 0.3 and gap <= 0.2 and count == window*10, "sampling clock")
    check(direction == (1 if rotation % 2 else -1), "travel direction")
    verify_frame_clock(rows, panel, count, gap, window)
    if mode == "detail":
        hops = panel not in {"pressure", "upright", "walk"} and panel not in formation.MATRICES
        check([r for r in rows if r[0] == "defaults"] == [["defaults", hops, True, -1]], "settings")
    history = [r for r in rows if r[0] == "history"]
    check(not history or history == [["history",64]], "unexpected event capacity")
    if panel in EXTENSIONS or panel.startswith("suddenGroup") or panel in {"answerOn","answerOff","finishContact","finishTask","suddenOn","suddenOff","suddenStop"}:
        check(history, "incomplete response capture")
    actors = []
    if panel in formation.MATRICES:
        digest, _, actors = json.loads(formation.manifest(panel, formation.config()))
        expected = Counter((a[0],a[1],18,38,True) for a in actors if a[1])
        check(Counter(tuple(r[1:]) for r in rows if r[0] == "preflight") == expected, "test state inventory")
        check([r for r in rows if r[0] == "controls"] == [["controls",digest,True]], "test config")
    worlds = [r for r in rows if r[0] == "world"]
    # The first pair of VR task panels predates the world row.
    if not worlds and mode == "detail" and panel in {"real", "route", "obstructed", "task"} and rotation <= 2:
        worlds = [["world", "VR", 0]]
    check(len(worlds) == 1 and worlds[0][1] in {"VR", "Altis"}, "world")
    _, world, issue = worlds[0]
    check(issue == (15 if panel in {"delay", "avoidLate", "pulseLate", "lateNotice"} else 0), "command timing")
    for kind in ("lane", "end"):
        check(sorted(r[1] for r in rows if r[0] == kind) == list(range(9)), kind)
    lanes = {r[1]: r for r in rows if r[0] == "lane"}
    ends = {r[1]: r for r in rows if r[0] == "end"}
    for arm in range(9):
        _, _, site, name, burst, start, goal, barrier, miss, ok, protected, blocked, cmd, stance, beh, sup, _ = lanes[arm]
        check(ok and protected and bool(blocked) == barrier and cmd == "" and stance == "STAND"
              and beh == "AWARE" and sup == 0, f"arm {arm} initial state")
        check(arm == (site + (rotation-1)*4) % 9 and 0 <= site < 9, "site rotation")
        verify_lane(world, panel, arm, site, name, start, goal, burst, barrier)
        if panel in EXTENSIONS:
            check([r[2:] for r in rows if r[:2]==["allowance",arm]] == [[extension_limit(panel,arm),8,12]],
                  "late snap limits")
        if panel in TIMING:
            check([r[2:] for r in rows if r[:2]==["timing",arm]] == [[arm%3==1,extension_limit(panel,arm)]],
                  "early or late allowance")
        check((goal[0] - start[0])*direction > 0 and goal[1] - start[1] == (-2 if panel == "induced" else 0),
              "goal placement")
        samples = [Sample(*r[2:]) for r in rows if r[:2] == ["sample", arm]]
        check(len(samples) == count and all(abs(s.t - i/10) < 0.21 for i, s in enumerate(samples)), "samples")
        check(all(0 < b.t - a.t <= 0.20001 for a, b in zip(samples, samples[1:])), "timestamps")
        events = defaultdict(list)
        if panel in EXTENSIONS:
            events["keepStream"] = [True]
        for r in rows:
            if r[:2] == ["event", arm]:
                events[r[2]].append(r[3])
        if actors:
            actor, = [r for r in rows if r[:2] == ["actor",arm]]
            check(actor[2:] == actors[arm] + [True], "inherited states")
            tasks = [r for r in rows if r[:2] == ["formation",arm]]
            check([r[2] for r in tasks] == list(range(140)), "formation task samples")
            check(not any(s.hop for s in samples), "unexpected hop")
            events["formation"] = [r[3] for r in tasks]
        _, _, n, onset, offset, shots, passes, impacts = ends[arm]
        fired = events["source"]
        check(n == len(fired) and shots == len(events["BCR_rounds"]) and passes == len(events["BCR_pass"])
              and impacts == len(events["BCR_impact"]), "event counts")
        if panel.startswith(("fresh","sudden")):
            check([r[2] for r in rows if r[:2] == ["advantage",arm]] ==
                  ([4] if panel.startswith("freshEarly") else []), "contact advantage")
            before, = [r for r in rows if r[:2] == ["screen",arm]]
            after, = [r for r in rows if r[:2] == ["unscreened",arm]]
            check(before[2:] == [False,"EAST",0,0,False] and after[3:] == [False,"EAST",True]
                  and abs(after[2]-0.2) < 0.15, "screened hostile start")
        if panel.startswith(("fresh","sudden")) or panel in {"answerOn","answerOff","noticeBend","lateNotice"}:
            observation = [r for r in rows if r[:2] == ["recognition",arm]]
            check([r[2] for r in observation] == list(range(0,count,2))
                  and all(abs(r[3] - samples[r[2]].t) <= 0.001 for r in observation), "contact timing")
            events["recognition"] = observation
        notice = [r for r in rows if r[:2] == ["notice",arm]]
        if panel in {"notice", "noticeBend", "lateNotice"}:
            check(name == ("none","one","two","known","after","tick","half","second","later")[arm]
                  and barrier == (panel == "noticeBend") and dist(start, goal) == 14, "notice arms")
            check(notice[0][2] == (0,1,2,4,0,0,0,0,0)[arm] and burst == 8, "initial reveal")
            later = [r for r in rows if r[:2] == ["later",arm]]
            check([r[2] for r in later] == ([] if arm < 4 else [issue + (0,1,5,10,20)[arm-4]]), "later reveal")
        if panel in {"attention", "attentionLive"}:
            check([r for r in rows if r[0] == "awareness"] == [["awareness",True,True]], "awareness setup")
            check(notice[0][2] == (4 if arm % 3 == 0 else 0), "reveal assignment")
        if panel in FIRST and (notice or panel == "farKnown"):
            check(notice[0][2] == (4 if panel == "farKnown" else 0), "first order reveal")
        if panel.startswith(("fresh","sudden")) or panel in {"signal", "signalLive", "revealOn", "revealOff", "answerOn", "answerOff"}:
            enabled = panel not in {"revealOff", "answerOff", "freshOff", "freshEarlyOff", "suddenOff", "suddenGroupOff",
                                    "suddenSnapOff", "suddenHoldOff"}
            check([r for r in rows if r[0] == "awareness"] == [["awareness",enabled,radar]], "initial setting")
            check([r[2:] for r in rows if r[:2] == ["status",arm]] ==
                  [[i,enabled,radar] for i in (10,40,79,130)], "inconsistent setting")
            check([r[2] for r in notice] == [4 if name == "fixedHit" else 0], "explicit knowledge")
        if autonomous(panel):
            contact, = [r for r in rows if r[:2] == ["contact",arm]]
            _, _, alive, other, dead_t, other_t, damage, other_damage = next(
                r for r in rows if r[:2] == ["outcome", arm])
            real = panel in {"duelDamage","freshEarlyRisk"}
            radius = (25,40,90)[arm//3] if panel in {"freshEarlySense","freshEarlyRisk"} else 40
            if panel in {"answerOn", "answerOff"}:
                radius = (40,90,160)[arm//3]
            check(burst == 0 and abs(contact[2]-radius) < 0.2 and contact[3:] == [real,real,False,True,True],
                  "live opposing AI")
            check(alive == (dead_t < 0) and other == (other_t < 0) and
                  (real or (alive and other and damage == 0 and other_damage == 0)), "life evidence")
            events["duel"] = [alive, other, dead_t, other_t, damage, other_damage]
        elif panel in EXTENSIONS | MID_ROUTE or panel in {"poke","pokeAware","contactBreak","taskBreak","finishContact",
                                               "finishTask","suddenOn","suddenOff"}:
            source, = [r for r in rows if r[:2] == ["stream",arm]]
            console = panel in {"poke","pokeAware"}
            expected = ("hit" if panel in {"taskBreak","finishTask","snapTask","snapHold","snapRace"} else "natural")
            if panel in TIMING:
                expected = "clearTurn"
            if console:
                expected = ("hit","meterHit","eastHit","unlimitHit","engageHit","repeatHit","westHit",
                            "shiftHit","cornerHit")[arm]
            check(abs(source[2]-15) < 0.25 and not source[3] and burst == 11 and barrier and miss == 0
                  and dist(start,goal) == 14 and name == expected,
                  "close contact setup")
            marks = [r for r in rows if r[:2] == ["mark",arm]]
            if panel in MID_ROUTE:
                events["stopArm"] = ("continue","break","stop")[arm%3]
            ended = bool(marks and events.get("stopArm") == "stop")
            check(len(marks) <= 1 and onset < 0.1 and (ended or offset >= 10.79), "pause experiment setup")
            events["mark"] = marks
            if console:
                pokes = [r for r in rows if r[:2] == ["poke",arm]]
                check(len(pokes) == len(marks) and
                      [r[0] for r in events["BCR_response"]] == events["BCR_rounds"], "console record")
                if pokes:
                    row = pokes[0]
                    at = samples[marks[0][2]]
                    point = {2:(at.x+8,at.y),5:(14*direction,0),6:(at.x-8,at.y),
                             7:(15.2*direction,0),8:(6.23*direction,-3.66)}.get(arm)
                    check(row[2] == marks[0][3] and row[9] == at.behaviour and row[10] == (panel == "poke")
                          and (not point and not row[4] or point and row[4] and
                          dist(row[4][:2], [a+b for a,b in zip(start,point)]) < .025), "console order")
                    check((arm != 1 or row[5] == 0) and (arm != 3 or row[6] == -1)
                          and (arm != 4 or row[7] and row[8]), "console features")
                events["poke"] = pokes
            if panel in {"finishContact", "finishTask"}:
                check([r[0] for r in events["BCR_response"]] == events["BCR_rounds"], "missing shot labels")
                events["shorten"] = [int(arm%4 >= 2)]
                changes = [r for r in events["BCR_checks"] if r[1] == "expired"]
                check(len(changes) <= int(bool(marks) and arm%4 >= 2) and all(
                    marks[0][3]-0.001 <= r[0]-t0 < r[2]-t0 for r in changes), "premature expiry")
            missing = 110-marks[0][2] if ended else 30 if marks and marks[0][5] else 0
            check(n == 110-missing, "stimulus count around pause")
            times = [s.t for i,s in enumerate(samples[:110])
                     if not missing or not marks[0][2] <= i < marks[0][2]+missing]
            check(all(abs(t-t0-expected) < 0.045 for t,expected in zip(fired,times)), "emission timing")
        else:
            check(n == burst*10 and (not n or (abs(onset) < 0.1 and burst-0.21 <= offset <= burst+0.1)), "delivery")
        # A captive source is a negative control for delivery to the subject.
        # Require its own emission count above, and count any received event as an outcome.
        if burst and miss <= 2 and not (panel == "isolate" and name == "neutral"):
            check(passes + impacts > 0, "missing near stimulus")
        check([p[0] for p in events["BCR_path"]] == [r[0] for r in events["BCR_route"]], "route lengths")
        check(len(events["bcombat_owner_log"]) < (64 if history else 10), "owner log may have rotated")
        if panel in OUTDOOR:
            check([r for r in rows if r[0] == "outdoor"] == [["outdoor",8,12]], "outdoor comparison")
        if panel in SHAPES or panel.startswith("suddenGroup") or panel in {"wallEnds","wallRank","wallMargin","wallSpan","wallRay","turnCourse","wallTurn","wallChoice","wallCourse","wallTrip","suddenOrigin","suddenSignal","suddenFixed","suddenGate","suddenMeter"}:
            source, = [r for r in rows if r[:2] == ["stream",arm]]
            check(abs(source[2]-15) < .25 and not source[3] and miss == 0, "close alternative")
        if panel in SHAPES | {"wallCourse","turnCourse"}:
            layout, = [r for r in rows if r[:2] == ["layout",arm]]
            solid, = [r for r in rows if r[:2] == ["solid",arm]]
            check(solid[2:4] == [True, [True, True, True]] and dist(solid[4][:2], layout[6][:2]) <= .01,
                  "test wall footprint")
            angled = panel in SHAPES
            if angled:
                shape, = [r for r in rows if r[:2] == ["shape",arm]]
                events["bearing"] = verify_shape(shape, panel, rotation, arm)
            layout_round = (rotation - 1) % 8 + 1 if panel in SPREAD else rotation
            events["layout"] = verify_layout(layout[2:], layout_round, arm, angled)
        if panel in {"close","walls"}:
            source, = [r for r in rows if r[:2] == ["stream",arm]]
            check(abs(source[2]-15) < 0.25 and not source[3] and burst == 11 and barrier and miss == 0
                  and name == ("natural","lightPass","lightEventHit")[arm%3] and dist(start,goal) == 14,
                  "continuous contact")
        if panel == "trace" and site == 0:
            trace = [json.loads(l.split("[cover trace] ", 1)[1])
                     for l in path.read_text().splitlines() if "[cover trace] " in l]
            start_row, *observations, end_row = trace
            feet = [r for r in observations if r[0] == "feet"]
            reported = [r for r in observations if r[0] == "path"]
            check(start_row[0] == "start" and end_row[0] == "end" and
                  start_row[3] == end_row[3] >= 0 and end_row[1]-start_row[1] >= 14.99
                  and end_row[4] == len(feet) >= 80 and all(r[2] == start_row[2] for r in trace),
                  "capture start, subject or end")
            check(reported and events["BCR_path"] and reported[0][1] == events["BCR_path"][0][0]
                  and reported[0][3:5] == events["BCR_path"][0][1:], "first live path")
            if rotation > 1 or len(feet[0]) > 21:
                check(all(len(r) in (27,29) for r in feet) and any(
                    r[22] == 2 and r[21] == goal and r[24] and r[25] and r[23] and dist(r[23][:2],goal[:2]) <= 1
                    for r in feet), "outdoor destination trace")
            if rotation >= 3 or len(feet[0]) == 29:
                check(all(len(r) == 29 and r[28] and len(r[27]) == 7 for r in feet)
                      and any(r[27][1] == 4 and r[27][5] == "EAST" for r in feet),
                      "contact trace")
            check(any(len(r) in (21,27,29) and r[6] > 8 and r[7] == "MOVE" and r[13] > 0 and r[15] >= 0
                      and r[20][1:3] == ["cover","moving"] for r in feet if r[20]), "live task readout")
        if panel in {"race","snapRace"}:
            alt = [r for r in rows if r[:2] == ["alternate", arm]]
            check([r[2] for r in alt] == list(range(140)), "order samples")
            events["alternate"] = alt
        if panel == "gaps":
            check(burst == [5,8,11,8,11,5,11,5,8][arm] and name == "hit" and barrier, "gap control")
        if panel in {"range", "bearing"}:
            contact, = [r for r in rows if r[:2] == ["contact", arm]]
            radius = [20, 60, 150][arm//3] if panel == "range" else 20
            bearing = [-40, 0, 40][arm//3] * direction if panel == "bearing" else 0
            check(contact[2:4] == [radius, bearing] and abs(dist(contact[4], start)-radius) < 0.1, "contact position")
        # A captive can be known. Distinguish the neutral control from a claim of zero knowledge.
        if panel == "hold" and name in {"repeatBlue", "freeBlue"}:
            previous = [r for r in rows if r[:2] == ["modeBefore", arm]]
            if rotation != 1 or previous:
                check([r[2] for r in previous] == list(range(80)), "prior combat mode")
                events["modeBefore"] = previous
        if name == "neutral":
            observations = [r for r in rows if r[:2] == ["neutral", arm]]
            check([r[2] for r in observations] == [0,20,50,79,85] and all(r[3] for r in observations),
                  "captive control")
        if name == "reset":
            check(all(s.supp == 0 for s in samples[:80]), "meter reset")
        if panel == "injury":
            change, = [r for r in rows if r[:2] == ["injury", arm]]
            check(change[2] == [0.1, 0.4, 0.55][arm//3] and abs(change[2]-change[3]) < 0.01
                  and change[4], "initial damage")
        if name in {"meter", "raised", "absentMeter"}:
            check(all(s.supp == 1 for s in samples[:80]), "engine suppression control")
        if panel.startswith("suddenGroup") or panel in {"roles", "rolesBend", "lightRoles"}:
            role, = [r for r in rows if r[:2] == ["role", arm]]
            check(role[2:] == [True, arm < 6, 1 if arm < 3 else 2], "group composition")
            peers = [r for r in rows if r[:2] == ["peer", arm]]
            check(len(peers) == (count if arm >= 3 else 0) and all(
                  r[4] == (arm < 6) and r[5] and not r[6] for r in peers), "group peer")
            events["peer"] = peers
            if panel.startswith("suddenGroup"):
                restored, = [r for r in rows if r[:2] == ["unmute",arm]]
                check_team(restored[2:], 1 if arm < 3 else 2)
            if panel.startswith("suddenGroup") and arm >= 3:
                pair, = [r for r in rows if r[:2] == ["pair",arm]]
                check(pair[2:5] == [0,0,False] and abs(pair[5]-8) < .3 and pair[6], "partner start")
                records = [r for r in rows if r[:2] == ["pairRead",arm]]
                check([r[2] for r in records] == list(range(0,count,2)) and all(
                    abs(r[3]-samples[r[2]].t) < .002 and abs(r[8]-8) < .5 and r[9:]==[True,True,False]
                    for r in records), "partner state")
                events["pairRead"] = records
        if panel in {"resume", "answerOn", "answerOff"}:
            change, = [r for r in rows if r[:2] == ["open", arm]]
            check(abs(change[2]-8) < 0.2 and samples[83].exposed, "screen still present")
            if panel in {"answerOn","answerOff"}:
                check([r[0] for r in events["BCR_response"]] == events["BCR_rounds"], "missing response labels")
                events["opened"] = [change[2]]
        if panel == "ready":
            change, = [r for r in rows if r[:2] == ["open", arm]]
            check(abs(change[2]-8) < 0.2 and samples[83].exposed and samples[83].target
                  and samples[83].auto, "screen removal or targeting")
        if panel == "induced" and name != "unchanged":
            short, = [r for r in rows if r[:2] == ["short", arm]]
            before, = [r for r in rows if r[:2] == ["before", arm]]
            events["before"] = [before]
            retried = [r for r in rows if r[:2] == ["retry", arm]]
            check(abs(short[2] - 1.5) < 0.2 and abs(before[2] - 3.2) < 0.2, "short order timing")
            if name == "leaveShort":
                check(not retried, "unexpected retry")
            else:
                check(len(retried) == 1 and (name == "east" or
                      retried[0][3] == (short[4] if name == "againShort" else goal)), "retry destination")
        if name in {"gone", "withdraw", "absent", "absentMeter"}:
            change, = [r for r in rows if r[:2] == ["withdraw", arm]]
            check(change[3:5] == [True, True] and abs(change[2] - (0 if name.startswith("absent") else burst or 2)) < 0.2
                  and samples[-1].knowledge == -1, "source removal")
        if panel == "stalled":
            (watch,) = [r[2] for r in rows if r[:2] == ["watch", arm]]
            control = samples[40]
            check(len(watch) == 16 and abs(watch[0] - t0 - control.t) < 0.005
                  and watch[1:4] == [control.cmd, control.state, control.plan]
                  and watch[4] == control.speed and watch[6:8] == [control.hop, control.stance]
                  and watch[9:15] == [control.behaviour, control.pressure, control.supp,
                                      control.target, control.auto, control.cap], "watch expression")
        if panel in {"stalled", "rescue"}:
            wait = [r for r in rows if r[:2] == ["waiting", arm]]
            acts = [r for r in rows if r[:2] == ["action", arm]]
            check(len(wait) <= 1 and len(acts) == (bool(wait) and name not in {"hit", "lightHit", "natural", "lightPass"}), "late change")
            if wait:
                w, = wait
                limit = 8.2 if panel == "rescue" else 6.7
                check(3.45 <= w[2] <= limit and w[3] >= 10 and w[4] > 8 and w[8] == "MOVE", "wait window")
                if panel == "rescue":
                    permission, = [r for r in rows if r[:2] == ["permission", arm]]
                    clearance, = [r for r in rows if r[:2] == ["clearance", arm]]
                    check((clearance[2] == "") == (clearance[3] > 0), "dry clearance check")
                    events["clearance"] = [clearance]
                    _, _, target, elapsed_cue, shots_since, yaw, initial, held = permission
                    check(w[3] >= 12 and w[7] == "STAND" and held and 0 <= elapsed_cue <= 2.01
                          and not shots_since and abs((yaw - initial + 180) % 360 - 180) <= 20.1
                          and dist(w[9][0][:2], target[:2]) <= 1.55, "retry permission")
                events["waiting"] = wait
        if panel == "guards":
            guard, = [r for r in rows if r[:2] == ["guard", arm]]
            check((guard[3] >= 0.5) == (name == "hurtHit") and (guard[4] == 1) == (name == "capHit")
                  and guard[5] == (name != "lockHit"), "pre-existing guard")
            if name in {"haltHit", "newHit", "lateHurtHit", "lateBlockHit"}:
                change, = [r for r in rows if r[:2] == ["interrupt", arm]]
                check(change[3] and abs(change[2]-2.6) < 0.2
                      and (change[4] >= 0.5) == (name == "lateHurtHit"), "mid-hop intervention")
        stats = measure(path, world, mode, panel, rotation, arm, name, burst, start, goal, barrier, gap, t0, issue,
                        samples, events, [r for r in rows if r[:2] == ["action", arm]])
        sweeping = (panel in EXTENSIONS or panel in OUTDOOR or panel.startswith("suddenGroup") or panel in {
            "poke","pokeAware","wallQuiet","walls","wallModes","wallChoice","wallCourse","wallTrip",
            "duelTrip","suddenSignal","suddenOrigin","suddenFixed","suddenGate","suddenMeter"})
        yield dict(revision=meta["baseline"], **stats, **swept(rows if sweeping else None, arm, direction))


def swept(rows, arm, direction):
    """Count exact object intersections separately from low-rate estimates."""
    empty = dict(wallFrames=None, wallTests=None, wallGap=None, maxStep=None, plane=None,
                 through=None, touched=None, pierced=None, hopCrossing=None, fullyAcross=None)
    if rows is None:
        return empty
    calibration, = [r for r in rows if r[:2] == ["calibration",arm]]
    check(calibration[2:] == [True, True, True, 0], "wall calibration")
    (_, _, frames, tests, step, furthest, last, gap), = [r for r in rows if r[:2] == ["steps",arm]]
    check(frames >= 140 and gap <= .20001 and tests <= frames and 13.8 <= last <= 14.2, "frame coverage")
    encounters = [r for r in rows if r[:2] == ["sweep",arm]]
    check(len(encounters) <= tests and all(len(r) == 20 and r[11] for r in encounters), "frame samples")
    def solid(r):
        return r[8] and not r[9] and r[10]
    cuts = [r for r in encounters if r[6] and solid(r)]
    crossings = [r for r in encounters if r[7]]
    check(all(direction*r[4][0] < 0 <= direction*r[5][0] and abs(dist(r[4],r[5])-r[16]) < .001
              for r in crossings), "signed crossing")
    through = [r for r in crossings if solid(r)]
    # Require a short-segment contact plus the long ray at that crossing, and further travel.
    piercing = any(abs(r[2]-c[2]) < .6 and abs(r[4][1]-c[4][1]) < 1
                   for r in cuts for c in through) and furthest > .75
    return dict(wallFrames=frames, wallTests=tests, wallGap=gap, maxStep=step, plane=int(bool(crossings)),
                through=int(bool(through)), touched=int(bool(cuts)), pierced=int(piercing),
                hopCrossing=int(any(r[14] for r in through)), fullyAcross=int(furthest > .75))


FRAME_PANELS = EXTENSIONS | TURNS | MID_ROUTE | {"duelTrip","wallChoice","suddenGroupChoice","wallCourse"}


def verify_frame_clock(rows, panel, count, gap, window):
    frame_logs = [r for r in rows if r[0] == "frameClock"]
    if panel in FRAME_PANELS:
        check(len(frame_logs) == 1, "missing or duplicate frame clock")
        clock, = frame_logs
        check(clock[1:3] == [count,gap] and window - .2 <= clock[3] < window, "frame clock")
    else:
        check(not frame_logs, "unexpected frame clock")


def verify_spacing(panel, arm, submitted, changes):
    active = panel in SPREAD and arm % 3 == 2
    check(changes == ([[.70,.90]] * len(submitted) if active else []), "alternative spacing")
    return ("ordinary","short","spread")[arm%3] if panel in SPREAD else ""


def verify_depth(panel, arm, submitted, offsets):
    if panel not in DEPTH:
        check(not offsets, "unexpected depth adjustment")
        return None
    shift = .5 * (arm % 3)
    expected = [round(d + shift, 2) for d in (.4,.12)]
    check(offsets == [expected] * len(submitted), "wall depth assignment")
    return shift


def verify_shape(row, panel, rotation, arm):
    model = "Land_Stone_8m_F" if panel in {"stoneAngle","stoneTiming","stoneDepth","stoneSpread"} else "Land_CncWall4_F"
    degrees = 15 if panel in SPREAD and rotation > 8 else 20
    angle = degrees * (arm//3 - 1)
    rad = radians(angle if rotation%2 else -angle)
    check(row[2] == model and dist(row[3][:2], (15*sin(rad),15*cos(rad))) < .25, "wall model or source angle")
    return angle


def verify_layout(layout, rotation, arm, angled=False):
    plane = 6 if angled else (4.5,5.5,8)[arm//3]
    offset = 0 if angled else (-1.2,0,1.2)[(rotation-1)//2%3]
    facing = 90 if rotation <= (4 if angled else 6) else 270
    check(layout[:3] == [plane,offset,facing] and abs(layout[3]-facing)<.1, "obstacle rotation")
    x,y = layout[4][:2]
    check(abs(x-(1 if rotation%2 else -1)*plane)<.4 and abs(y-offset)<.4, "obstacle location")
    return plane, offset, facing, abs(x), y


def crossing(samples, sign, plane=6, offset=0):
    """Approximate lateral offset of the body centre at the barrier plane."""
    for a, b in zip(samples, samples[1:]):
        if sign*a.x < plane <= sign*b.x:
            return abs(a.y - offset + (b.y - a.y)*(sign*plane - a.x)/(b.x - a.x))


def rest_interval(samples):
    """Continuous low speed while the order is still live, regardless of pose or firing."""
    longest, since = 0, None
    for item in samples:
        if item.cmd != "MOVE" or item.d <= 2.2 or item.speed >= 0.3:
            since = None
        elif since is None:
            since = item.t
        else:
            longest = max(longest, item.t - since)
    return round(longest, 3)


def upright_interval(samples):
    """Longest quiet, exposed, upright pause. Exclude runs, substantial turns and shots."""
    longest, since = 0, None
    for i, start in enumerate(samples):
        for s in samples[i:]:
            if (s.stance != "STAND" or s.hop or not s.exposed or s.shots != start.shots or
                    s.speed > 0.5 or hypot(s.x - start.x, s.y - start.y) > 0.4 or
                    abs((s.yaw - start.yaw + 180) % 360 - 180) > 20):
                break
            if s.t - start.t > longest:
                longest, since = s.t - start.t, start
    return round(longest, 3), since


def upright_pause(samples):
    return upright_interval(samples)[0]


def kept_screen(samples, near_choice, deaths=()):
    """Longest run of screened samples at the actual goal starting by 10 s, before either death."""
    cut = min((t for t in deaths if t >= 0), default=float("inf"))
    best, since = 0, None
    for sample in samples:
        if sample.t >= cut:
            break
        if not near_choice(sample):
            since = None
        elif since is not None:
            best = max(best, sample.t - since)
        elif sample.t <= 10:
            since = sample.t
    return round(best, 3)


def during_order(samples, issued, released, near_choice=None):
    """Start the deadline at actual travel. Keep an unfinished observation separate."""
    if issued is None:
        return {"observed10": 0, "move10": None, "moveStand": None, "moveShelter": None,
                "moveChosen10": None, "moveChosenTime": None}
    window = [s for s in samples if issued - 0.001 <= s.t <= issued + 10]
    observed = samples[-1].t - issued >= 9.85
    safe = first(window, lambda s: not s.exposed and s.d <= 2.2)
    chosen = first(window, near_choice) if near_choice else None
    # Stop the pause clock when the owner releases the original order. An arrival can outlive a release.
    active = [s._replace(exposed=s.exposed and s.owned) for s in window
              if s.t <= issued + 8 and (released is None or s.t < released)]
    return {"observed10": int(observed), "move10": int(safe is not None) if observed else None,
            "moveChosen10": int(chosen is not None) if near_choice and observed else None,
            "moveChosenTime": chosen-issued if chosen is not None else None,
            "moveStand": int(upright_pause(active) >= 2), "moveShelter": safe-issued if safe is not None else None}


def extension_result(panel, arm, start, samples, events, issued, t0, chosen):
    """Score the opportunity separately from the observer's detection of a visible halt."""
    rows = [r for r in events["BCR_checks"] if r[1] == "extension"]
    enabled = panel in EXTENSIONS
    limit = extension_limit(panel,arm) if enabled else None
    result = dict(extensionLimit=limit, extensionAt=None, extensionLeft=None, extensionStill=None,
                  extensionDeadline=None, extensionCueAge=None, extensionWhy="", extensionPath=None,
                  extensionReady=None, extensionStart=None, extensionAfterMark=None, extensionState="",
                  extensionCost=None, extensionFrames=None, extensionStep=None, extensionGain=None,
                  extensionLiveGain=None, extensionCues=None, extensionDuration=None)
    check(len(rows) <= int(enabled), "unexpected extra snap check")
    if panel == "snapRace":
        pending = [r for r in events["BCR_checks"] if r[1]=="pending"]
        order = [r for r in events["BCR_checks"] if r[1]=="replacement"]
        check(len(pending)==len(rows) and len(order)==int(arm < 6 and bool(rows)), "extra snap order control")
        if order:
            check(rows[0][0] <= order[0][0] <= pending[0][0] <= rows[0][-1] and
                  dist(order[0][2][:2], (start[0], start[1]-16)) < .05, "extra snap replacement point")
        if rows and arm%3==2 and rows[0][15]:
            check(pending[0][2]==["MOVE"], "extra snap with an ambiguous command history")
    if not rows:
        return result
    row, = rows
    check(len(row) == 19, "extra snap record")
    (at, _, allowance, goal, left, elapsed, still, speed, age, state, remaining, position, why, legs,
     length, valid, ms, frames, finished) = row
    # RPT rounds both endpoints to six significant digits. On these Altis sites a
    # coordinate can move by 0.05 m on either axis, or 0.142 m across the pair.
    tolerance = .15 if max(map(abs,position[:2] + goal[:2])) >= 10000 else .03
    check(allowance == limit and (why == "observe") == (limit == 0) and (not valid or not why)
          and 8 <= left <= 18.001 and elapsed >= 1.499 and speed <= .501
          and still >= (2.499 if panel in {"snapHold","suddenHold","suddenHoldOff"} else .999)
          and remaining > 0 and ms >= 0 and frames >= 0 and finished >= at
          and abs(dist(position[:2], goal[:2]) - left) <= tolerance
          and (legs == 0 and length == 0 if why else legs in (1,2) and left-.05 <= length <= limit+.05),
          "extra snap gate")
    # The native leg predates the gate by at least 1.5 s. Its successor may start in
    # the very frame of the check when the planner finishes without yielding.
    prior = [r for r in issued if r[0] < at]
    check(prior and prior[-1][4] == "doMove" and prior[-1][3] in ("hit","incoming fire")
          and (len(prior) > 1 or chosen == goal), "extra snap ownership")
    later = [r for r in issued if r[0] >= finished]
    ran = bool(valid and later and later[0][4] == "direct hop" and "snap" in later[0][5])
    mark = events["mark"]
    past = bool(mark and mark[0][3] <= at-t0+.001)
    after = [s for s in samples if 0 < s.t - (at-t0) <= 2.001]
    def offset(s, reference):
        return hypot(s.x+start[0]-reference[0],s.y+start[1]-reference[1])
    release = next((r[0] for r in events["bcombat_owner_log"]
                    if r[0] >= at and r[1:3] == ["cover","released"]), float("inf"))
    gain = [s for s in after if offset(s, goal) <= left-.8]
    cues = {r[0] for r in events["BCR_pass"]} | set(events["BCR_impact"])
    span = bool(samples and samples[-1].t - (at-t0) >= 1.95)
    result.update(extensionAt=at-t0, extensionLeft=left, extensionStill=still, extensionDeadline=remaining,
                  extensionCueAge=age, extensionWhy=why, extensionPath=legs, extensionReady=int(valid),
                  extensionStart=int(ran), extensionAfterMark=int(past), extensionState=state,
                  extensionCost=ms, extensionFrames=frames,
                  extensionStep=int(any(offset(s, position) >= .8 for s in after)) if span else None,
                  extensionGain=int(bool(gain)) if span else None,
                  extensionLiveGain=int(any(s.owned and s.t+t0 < release for s in gain)) if span else None,
                  extensionCues=sum(0 < t-at <= 2 for t in cues),
                  extensionDuration=finished-at)
    return result


def interruption(samples, events, t0, arm, start):
    # All measures are relative to the confirmed halt and the actual order.
    setting = events.get("stopArm","")
    result = dict(atMark=None, silence=None, stateAtMark="", dispAtMark=None, pressureAtMark=None,
                  stopArm=setting, live4=None, start4=None, moved4=None, gained4=None, gainedLive=None,
                  gainWait=None, startWait=None, cues4=None, pressure4=None, pressureGain=None, meterGain=None,
                  cuesBefore=None, cuesAfter=None, turnAfter=None, movedAfter=None, gainedAfter=None,
                  progressAfter=None, stepAfter=None, stepInHalf=None, startInHalf=None, pressureAfter=None,
                  shorten=None, expiredAfter=None, releasedAfter=None, turnedInHalf=None, targetAfter=None,
                  lowerAfter=None, shotAfter=None, firingAfter=None, firedInHalf=None,
                  behaviourAtMark="", pokePoint=None, pokeSafe=None)
    if not events["mark"]:
        return result
    mark, = events["mark"]
    _, _, tick, t, begin, silent, goal, count, state, offset, pressure = mark
    s = samples[tick]
    paused = setting != "continue" if setting else not events["poke"] and not events.get("keepStream") and arm%2 == 0
    check(silent == paused and tick <= 70 and abs(s.t-t) < 0.002
          and t-samples[begin].t >= 0.998 and count >= 3 and state == s.state, "conditional pause")
    initial = samples[begin]
    check(all(p.owned and not p.hop and p.cmd == "MOVE" and p.speed <= 0.501 and p.stance == "STAND"
              and p.exposed and p.shots == initial.shots and hypot(p.x-initial.x,p.y-initial.y) < 0.402
              and abs((p.yaw-initial.yaw+180)%360-180) <= 20.1 for p in samples[begin:tick+1]), "pre-cut motion")
    cues = set(events["BCR_impact"]) | {r[0] for r in events["BCR_pass"]}
    after = [p for p in samples[tick+1:] if p.t-t <= 2.001]
    def distance(p):
        return hypot(p.x+start[0]-goal[0],p.y+start[1]-goal[1])
    when = first(after, lambda p: hypot(p.x-s.x,p.y-s.y) >= 0.8)
    start_time = first(after, lambda p: hypot(p.x-s.x,p.y-s.y) >= 0.2 and p.speed > 0.5)
    gain = distance(s) - min(distance(p) for p in [s,*after])
    release = next((r[0]-t0-t for r in events["bcombat_owner_log"]
                    if r[1:3] == ["cover","released"] and r[0] >= t0+t-0.001), None)
    if setting:
        check(tick <= 60 and offset >= .799 and all(hypot(p.x,p.y) >= .799 for p in samples[begin:tick+1]),
              "halt before displacement or after deadline")
        check(setting in ("continue","break","stop") and abs(distance(s)-distance(initial)) <= .402,
              "mid-route condition")
        live = []
        for p in samples[tick+1:]:
            if not p.owned or (release is not None and p.t-t >= release-.001):
                break
            live.append(p)
        window = [p for p in live if p.t-t <= 4.001]
        motion = first(live, lambda p: hypot(p.x-s.x,p.y-s.y) >= .2 and p.speed > .5)
        closer = next((p for p in live if distance(s)-distance(p) >= .8), None)
        result.update(live4=int(bool(live) and live[-1].t-t >= 3.999),
                      start4=int(motion is not None and motion-t <= 4.001),
                      moved4=int(any(hypot(p.x-s.x,p.y-s.y) >= .8 for p in window)),
                      gained4=int(closer is not None and closer.t-t <= 4.001), gainedLive=int(closer is not None),
                      gainWait=closer.t-t if closer else None, startWait=motion-t if motion is not None else None,
                      cues4=sum(.2 <= c-t0-t <= 4 for c in cues),
                      pressure4=window[-1].pressure if window and window[-1].t-t >= 3.8 else None,
                      pressureGain=closer.pressure if closer else None, meterGain=closer.supp if closer else None)
    turn = first(after, lambda p: abs((p.yaw-s.yaw+180)%360-180) > 20)
    if events["poke"]:
        point = events["poke"][0][4]
        if point:
            near = [p for p in samples[tick+1:]
                    if hypot(p.x+start[0]-point[0],p.y+start[1]-point[1]) <= 2.2]
            result.update(pokePoint=int(bool(near)), pokeSafe=int(any(not p.exposed for p in near)))
    if events["shorten"] or events["poke"]:
        shot = next((a-t0-t for a, main, throw in events["BCR_response"]
                     if main and not throw and 0 < a-t0-t <= 2.001), None)
        result.update(shorten=next(iter(events["shorten"]), None), expiredAfter=next(
            (r[0]-t0-t for r in events["BCR_checks"] if r[1] == "expired"), None),
            shotAfter=shot, firingAfter=int(shot is not None), firedInHalf=int(shot is not None and shot <= 0.501))
    result.update(atMark=t, behaviourAtMark=s.behaviour, silence=int(silent), stateAtMark=state, dispAtMark=offset, pressureAtMark=pressure,
                  releasedAfter=release, targetAfter=int(any(p.target and p.auto for p in after)),
                  lowerAfter=int(any(p.stance in {"CROUCH","PRONE"} for p in after)),
                  turnedInHalf=int(turn is not None and turn-t <= 0.501),
                  cuesBefore=count, cuesAfter=sum(0.2 <= a-t0-t <= 2 for a in cues),
                  turnAfter=int(turn is not None),
                  movedAfter=int(when is not None), gainedAfter=int(gain >= 0.8), progressAfter=gain,
                  stepAfter=when-t if when is not None else None, stepInHalf=int(when is not None and when-t <= 0.501),
                  startInHalf=int(start_time is not None and start_time-t <= 0.501),
                  pressureAfter=after[-1].pressure)
    return result


def restart(samples, at, *, toward=True):
    """At a pre-specified time, sample exposed subjects at rest and score progress over the next 2 s."""
    i = 10*at
    here = samples[i-1]
    waiting = here.d > 2.2 and all(
        s.exposed and s.speed < 0.5 and hypot(s.x - here.x, s.y - here.y) <= 0.4
        for s in samples[i-10:i])
    if waiting:
        if not toward:
            return int(any(hypot(s.x-here.x, s.y-here.y) >= 0.8 for s in samples[i:i+20]))
        return int(any(here.d - s.d >= 0.8 for s in samples[i:i+20]))


def measure(path, world, mode, panel, rotation, arm, name, burst, start, goal, barrier, gap, t0, issue,
            samples, events, actions):
    length = round(dist(start, goal))
    origin = samples[issue]
    seq = samples[issue:]
    stepped = first(seq, lambda s: hypot(s.x - origin.x, s.y - origin.y) >= 0.8)
    gained = first(seq, lambda s: origin.d - s.d >= 0.8)
    reached = first(seq, lambda s: s.d <= 2.2)
    safe = first(seq, lambda s: s.d <= 2.2 and not s.exposed)
    end = samples[-1]
    pair = events["duel"]
    cut = min([10.0] + [t for t in pair[2:4] if t >= 0])
    paths = [r for r in events["BCR_path"] if r[0] - t0 >= origin.t - 0.001]
    routes = [r for r in events["BCR_route"] if r[0] - t0 >= origin.t - 0.001]
    owned = [r for r in events["bcombat_owner_log"] if r[1] == "cover"]
    issued = [r for r in owned if r[2] == "moving"]
    attempts = [r for r in owned if r[2] == "requested"]
    checks = events["BCR_checks"]
    begins = [r for r in checks if r[1] == "begin"]
    restores = [r for r in checks if r[1] == "restore"]
    no_lock = name.startswith("light") or name in {"lateCareHit", "renewHit", "lateCare", "renew"}
    helpers = [r for r in checks if r[1] == "helper"]
    check(all(r[2] == (name == "skipRevealHit") for r in helpers), "helper bypass")
    writes = [r for r in checks if r[1] == "write"]
    sources = {"incoming","hearing","danger"}
    for timestamp, _, amount, level, moving, enabled, age, *sight in writes:
        if panel in {"freshEarlyOrigin","freshEarlyRadar","suddenOrigin"}:
            _, source = sight
            keep = (sources, sources-{"incoming"}, sources-{"hearing"}, sources-{"danger"},
                    {"incoming"}, {"hearing"}, {"danger"}, set(), sources)[arm]
            check(source in sources and enabled == (amount < 0 or source in keep), "caller or reveal gate")
            continue
        decision = dict(boostHit=amount > 0, focusHit=amount < 0, muteHit=False, fixedHit=False,
                        zeroFocusHit=amount < 0, fullFocusHit=amount < 0,
                        travelHit=amount < 0 or not moving, waitHit=amount < 0 or age >= 0.5)
        if name in {"orderHit","pathHit"}:
            opened, = sight
            if opened >= 0:
                expected = issued if name == "orderHit" else paths
                check(expected and abs(opened-expected[0][0]) < 0.002 and opened <= timestamp, "order or path timing")
            decision[name] = amount < 0 or opened >= 0
        if name == "tickHit":
            decision[name] = amount < 0 or age >= 0.10
        if name == "recognisedHit":
            decision[name] = amount < 0 or level > 0
        if name == "sightHit":
            stamp, = sight
            delta = round(timestamp-stamp,3)
            if stamp > 0 and 0.499 <= delta <= 0.501:
                continue
            decision[name] = amount < 0 or not (stamp > 0 and 0 <= delta <= 0.5)
        if name in {"tickHit","waitHit","secondHit"}:
            threshold = {"tickHit":0.1,"waitHit":0.5,"secondHit":1.0}[name]
            if amount > 0 and abs(age-threshold) <= 0.00001:
                # RPT rounding at the exact threshold allows either comparison result.
                continue
        if name == "secondHit":
            decision[name] = amount < 0 or age >= 1
        if name == "newInfoHit":
            # RPT precision can obscure a tiny increase.
            if amount > 0 and abs(amount - level) < 0.0001:
                continue
            decision[name] = amount < 0 or level < amount
        check(enabled == decision.get(name, True), "unexpected reveal intervention")
    boosts = [r for r in writes if r[2] > 0 and r[5]]
    looks = [r for r in writes if r[2] < 0 and r[5]]
    reviews = [r for r in checks if r[1] == "review"]
    retries = [r for r in checks if r[1] == "retry"]
    review = reviews[0] if reviews else []
    pending = [r[2] for r in checks if r[1] == "pending"]
    replacements = [r for r in checks if r[1] == "replacement"]
    if panel == "race":
        check(len(replacements) == int(arm < 6) and len(pending) == 1, "replacement or group observer")
        if replacements:
            at = replacements[0]
            check(dist(at[2][:2], (start[0],start[1]-16)) < 0.4
                  and at[0] == review[4 if arm < 3 else 0], "replacement time and point")
        if arm % 3 == 2 and retries:
            check(pending == [["MOVE"]], "retry with ambiguous command history")
    if panel in {"routeFirst", "routeLive", "routeGuard", "race"}:
        no_lock = True
        check(len(reviews) <= 1 and len(retries) == int(bool(review) and review[13]), "one retry")
        check(not issued or issued[0][4] != "doMove" or reviews, "missing review")
        if review:
            allowed = name != "observeHit" and (panel != "race" or arm % 3 != 0)
            check(review[13] == (review[2] == "eligible" and allowed), "review decision")
            if review[4] >= 0:
                check(any(r[0] == review[4] for r in paths), "no matching path")
            if review[2] == "eligible":
                check(review[3] > 4 and review[5] <= 2.51 and 0 <= review[6] <= 2.01
                      and review[7] <= 0.501 and review[8] <= 0.801 and review[9] > 8
                      and review[10] <= 1.501 and review[12] < 0.5 and review[14] == "MOVE"
                      and review[15] in {"AWARE", "COMBAT"} and review[17], "retry criteria")
        check(len(begins) == int(bool(retries) and name != "sameHit"), "retry intervention")
        check(not retries or retries[0][2] == "doMove", "retry travel")
    check(len(begins) == len(restores) <= 1 and all(r[-1] == no_lock for r in begins)
          and all(r[-1] == (name != "lightChangeHit") for r in restores), "intervention cleanup")
    check(not begins or begins[0][2] == restores[0][2], "wrong feature restored")
    fixed = (stepped is None or stepped-origin.t >= 3) and all(
        s.stance == "STAND" and s.exposed and not s.hop and s.shots == origin.shots
        for s in seq if s.t < origin.t + 3)
    sample8 = samples[80]
    waiting = [s for s in samples[issue:80] if s.d > 2.2 and s.exposed and not s.hop and s.speed < 0.5]
    upright = [s for s in waiting if s.stance == "STAND"]
    pathlen = routes[0][1] if routes else None
    cross = None
    layout = events.get("layout", (None, None, None, 6 if barrier else 10, 0))
    if barrier or name == "lateBlockHit":
        cross = crossing(seq, 1 if goal[0] > start[0] else -1, *layout[3:])
    strict, pause = upright_interval(seq[:81-issue])
    rest = rest_interval(seq[:81-issue])
    released = [r for r in owned if r[2] == "released"]
    tested = [r for r in checks if r[1] in {"straight", "bend"}]
    if panel in {"wallTrip","duelTrip","wallChoice","wallCourse","suddenGroupChoice"}:
        check(all(len(r) == 5 and r[1] == "bend" and r[4] == {"bendHit":16, "farBend":18, "nextBend":18}.get(name)
                  and (r[3] == 0 if r[2] else r[3] in (1,2)) for r in tested), "extended corner check")
    if panel in TIMING:
        check(len(tested) <= int(arm%3==1) and all(
            len(t)==5 and t[1]=="bend" and t[4]==18 and (not t[3] if t[2] else t[3] in (1,2))
            for t in tested), "initial extended route")
    initial = [r for r in checks if r[1] == "initial"]
    chosen = initial[0][3] if initial else None
    runner = [r for r in checks if r[1] == "alternative"]
    check(not runner or (panel in {"wallChoice","wallCourse","suddenGroupChoice"} and name == "nextBend" and all(
        len(r)==12 and r[3] >= r[6] - .001 and r[6]+8 >= r[3] and
        r[8] == (0 if r[7] else 8) and (not r[8] or (r[9] in {1,2} and
        r[4] in {"obstacle","low obstacle","too far"})) and r[10] >= 0 and r[11] >= 0
        for r in runner)), "alternative credit")
    fixed_goals = [r for r in checks if r[1] == "fixed"]
    if panel in {"suddenFixed","suddenGate","suddenMeter"}:
        check(all(r[3] == goal and r[4] == 2 for r in fixed_goals) and
              (not chosen or (chosen == goal and fixed_goals)), "fixed dispatch")
    classified = [r for r in checks if r[1] == "protection"]
    submitted = [r[2] for r in checks if r[1] == "submitted"]
    offsets = [r[2] for r in checks if r[1] == "depth"]
    depth = verify_depth(panel, arm, submitted, offsets)
    spacing = verify_spacing(panel, arm, submitted, [r[2] for r in checks if r[1]=="spacing"])
    check(not submitted or (name in {"margin","span","ray","step","endTurn","clearTurn"} and all(
        count == (4 if name == "margin" else 8) for count in submitted)
        and len(classified) <= sum(submitted)), "proposed point counts")
    if panel in {"wallRay","duelRay"}:
        projection = [r for r in checks if r[1] == "projected"]
        check(len(projection) == len(submitted) and
              all(len(r[2]) == 4 and r[3] == (0.30 if name == "step" else 0.50) for r in projection),
              "projection count or stopping margin")
    check(not classified or (name in {"margin","span","ray","step","endTurn","clearTurn"} and all(
        r[3] in {"","hard"} and r[4] in {"low","full"} for r in classified)), "protection classification")
    slots = [r for r in checks if r[1] == "slot"]
    turns = [r for r in checks if r[1] == "endTest"]
    if panel in TURNS:
        check(len(turns)==len(slots) and all(
            len(r) == 11 and r[9] >= 0 and r[10] >= 0 and r[2]==slot[2] and r[3]==slot[5] and r[4] in (0,1,2)
            and (r[4] != 2 or r[6]) and (not r[6] or slot[6]) and 0<=r[7]<=2
            and (not r[5] or (not slot[6] and slot[4]==8 and r[3] in {"obstacle","low obstacle"}))
            and r[8] == (-8 if r[5] and name=="clearTurn" else 0)
            for r,slot in zip(turns,slots)), "corner or approach check")
    valid = [r for r in slots if r[5] == ""]
    chosen_slot = next((r for r in valid if chosen and dist(r[2],chosen) <= .1), None)
    check(not slots or (panel in OUTDOOR and name in {"prefer","ends","rank","margin","span","ray","step","endTurn","clearTurn"} and all(
        len(r) == 7 and r[4] in (0,8) and (name in {"ends","rank","margin","span","ray","step","endTurn","clearTurn"} or not r[6]) for r in slots)), "slot assignment")
    scored = [r for r in checks if r[1] == "scored"]
    check(not scored or (panel in RANKING and all(
        len(r) == 10 and (r[9] in (0,8) or (name=="clearTurn" and r[9]==-8)) and (name in {"rank","margin","span","ray","step","endTurn","clearTurn"} or not r[9]) for r in scored)), "access credit")
    report = next((r for r in scored if chosen and dist(r[3],chosen) <= .1), None)
    if report and report[9]>0:
        check(chosen_slot, "missing clearance")
    def near_point(s):
        return dist((s.x+start[0], s.y+start[1]), chosen[:2]) <= 2.2

    def near_choice(s):
        return near_point(s) and not s.exposed

    closest = first(seq, near_choice) if chosen else None
    screen_time = kept_screen(seq, near_choice, pair[2:4]) if chosen else None
    at_release = next((s for s in seq if s.t >= round(released[0][0]-t0, 3)), None) if released else None
    postures = [r[2] for r in checks if r[1] == "posture"]
    signals = [r for r in checks if r[1] == "signal"]
    early = {"lightFrameHit": "frame", **dict.fromkeys((
        "lightEventHit","lightShamHit","lightStealthHit","lightAwareHit","lightSafeHit"), "callback")}
    check(len(signals) <= 1 and all(r[2] == early.get(name) for r in signals), "early restoration")
    at_order = [r for r in checks if r[1] == "atOrder"]
    returned = [r for r in checks if r[1] == "return"]
    follow = [r for r in checks if r[1] == "follow"]
    cues = [r for r in checks if r[1] == "cue"]
    if panel in FIRST:
        check(len(cues) == 1 and cues[0][0] == events["BCR_pass"][0][0] and cues[0][-1], "first cue")
        check(not owned and all(not s.pressure and not s.owned and not s.hop for s in samples), "unexpected owner")
        check(len(at_order) == len(returned) == int(name == "inPath"), "cue behaviour")
        check(not returned or (0 <= returned[0][3] < 1.21 and returned[0][7] == at_order[0][2]), "cue return")
    if panel in {"boundary", "boundaryBend"}:
        check(len(at_order) == len(returned) == int(name != "base"), "timing intervention")
        check(not returned or (0 <= returned[0][3] < 1.21 and returned[0][7] == at_order[0][2]), "timing return")
        check([r[2] for r in follow] == [109,110,115,124,125,130,139] and follow[0][6]
              and all(not r[6] for r in follow[1:]), "next group instructions")
    wait = events["waiting"][0] if events["waiting"] else []
    if panel in {"pressure", "upright", "walk"}:
        check(not any(s.hop for s in seq), "unwanted hop")
    if panel == "suddenMeter" and name in {"fullFocusHit","clearMeterHit"}:
        check(all(s.supp == int(name == "fullFocusHit") for s in samples[:110]), "native suppression control")
    if panel in {"pressure","upright","suddenMeter"}:
        if name in {"zeroHit", "zeroFocusHit"}:
            check(not any(s.pressure for s in seq), "suppression still active")
        if name in {"targetHit", "bothHit"} and issued:
            check(any(r[1] == "keep targeting" for r in checks), "targeting control missed")
    ranges = {"freshEarlyRisk": (25,40,90), "freshEarlySense": (25,40,90), "answerOn": (40,90,160), "answerOff": (40,90,160)}
    observations = events["recognition"]
    movement = during_order(samples, issued[0][0]-t0 if issued else None,
                            next((r[0]-t0 for r in released if issued and r[0] >= issued[0][0]), None),
                            near_choice if chosen else None)
    ordinary = [t-t0 for t, main, throw in events["BCR_response"] if main and not throw]
    opened = events["opened"][0] if events["opened"] else None
    return dict(
        log=path.name, world=world, mode=mode, panel=panel, rotation=rotation, arm=arm, name=name,
        burst=burst, distance=length, barrier=int(barrier), maxGap=gap, source=len(events["source"]),
        obstacleAt=layout[0], lateral=layout[1], facing=layout[2], shapeBearing=events.get("bearing"),
        spacing=spacing, depthShift=depth, routeCheck=("ordinary","early","late")[arm%3] if panel in TIMING else "",
        **extension_result(panel, arm, start, samples, events, issued, t0, chosen),
        passes=len(events["BCR_pass"]), impacts=len(events["BCR_impact"]),
        maxSupp=max(s.supp for s in samples), maxPressure=max(s.pressure for s in samples),
        role=("solo","leader","member")[arm//3] if panel.startswith("suddenGroup") or
             panel in {"roles", "rolesBend", "lightRoles"} else "",
        partnerFirst=next((r[3] for r in events["pairRead"] if r[4]>0), None),
        partnerFull=next((r[3] for r in events["pairRead"] if r[4]>=4), None),
        opponentRange=ranges[panel][arm//3] if panel in ranges else (
            40 if panel.startswith("fresh") else 15 if panel.startswith("sudden") else 20 if observations else None),
        sightWithoutFlags=int(any(r[6] >= t0 and r[8] == "EAST" and not r[4] and not r[5] and r[10] == 0
                                  for r in observations)) if observations else None,
        contactSide=next((r[3] for r in observations if r[8] == "EAST"), None),
        recentSight=next((r[3] for r in observations if r[6] >= t0 and r[6] > 0), None),
        assigned=next((r[3] for r in observations if r[9]), None),
        **movement, **interruption(samples,events,t0,arm,start),
        firedBeforeMove=sum(t < issued[0][0] for t in events["BCR_rounds"]) if issued else None,
        seenBeforeMove=int(any(r[3] <= issued[0][0]-t0 and r[6] >= t0 for r in observations))
            if issued and observations else None,
        throws=sum(r[2] for r in events["BCR_response"]) if opened is not None else None,
        ordinary=ordinary[0] if ordinary else None,
        response=next((t-opened for t in ordinary if t-opened > 0.001), None) if opened is not None else None,
        firstKnown=first(samples, lambda s: s.knowledge > 0),
        firstFull=first(samples, lambda s: s.knowledge >= 3.999),
        beginMode=begins[0][4] if begins else "",
        atSignal=signals[0][4] if signals and len(signals[0]) > 4 else "",
        firstShot=events["BCR_rounds"][0]-t0 if events["BCR_rounds"] else None,
        firstPass=events["BCR_pass"][0][0]-t0 if events["BCR_pass"] else None,
        firstRequest=attempts[0][0]-t0 if attempts else None,
        yaw0=origin.yaw, knowledge0=origin.knowledge, maxKnowledge8=max(s.knowledge for s in samples[:80]),
        atOrder=at_order[0][3] if at_order else "", returnHow=returned[0][2] if returned else "",
        duration=returned[0][3] if returned else None, frames=returned[0][4] if returned else None,
        pathsHeld=returned[0][5] if returned else None,
        safeLater=follow[3][3] if follow else "", stealthLater=follow[-1][3] if follow else "",
        helpers=len(helpers), firstHelper=helpers[0][0]-t0 if helpers else None,
        helperRise=sum(r[4] > r[3] for r in helpers),
        writes=len(writes), boosts=len(boosts), looks=len(looks),
        avoided=sum(r[2] > 0 and not r[5] for r in writes),
        boostedBefore=sum(r[0] < issued[0][0] for r in boosts) if issued else None,
        boostSource=boosts[0][8] if boosts and len(boosts[0]) > 8 else "",
        viaPass=sum(w[-1] == "incoming" for w in boosts), viaSound=sum(w[-1] == "hearing" for w in boosts),
        viaQueue=sum(w[-1] == "danger" for w in boosts),
        firstBoostFrom=boosts[0][3] if boosts else None,
        firstBoostAmount=boosts[0][2] if boosts else None,
        boostBeforePath=int(boosts[0][0] < paths[0][0]) if boosts and paths else None,
        firstBoost=boosts[0][0]-t0 if boosts else None, inTravel=sum(r[4] for r in boosts),
        firstLook=looks[0][0]-t0 if looks else None,
        cueTime=cues[0][0]-t0 if cues else None, cueBehaviour=cues[0][2] if cues else "",
        cueCommand=cues[0][3] if cues else "", cueSpeed=cues[0][4] if cues else None,
        initialDistance=origin.d, waiting=wait[2] if wait else None,
        waitDistance=wait[4] if wait else None, waitState=wait[6] if wait else "",
        waitStance=wait[7] if wait else "", waitDisplacement=wait[5] if wait else None,
        coverHeld8=sum(s.owned for s in samples[:80])/10,
        lastPass=events["BCR_pass"][-1][0]-t0 if events["BCR_pass"] else None,
        last2passes5=sum(3 <= r[0]-t0 < 5 for r in events["BCR_pass"]),
        last2passes8=sum(6 <= r[0]-t0 < 8 for r in events["BCR_pass"]),
        pressure5=samples[49].pressure, pressure8=samples[79].pressure,
        gain5=samples[49].d-min(s.d for s in samples[50:70]),
        gain8=samples[79].d-min(s.d for s in samples[80:100]),
        restart2=restart(samples, 2), restart5=restart(samples, 5), restart8=restart(samples, 8),
        depart2=restart(samples, 2, toward=False), depart5=restart(samples, 5, toward=False),
        depart8=restart(samples, 8, toward=False),
        issue=origin.t, movedBeforeIssue=hypot(origin.x, origin.y), firstStep=stepped, firstGain=gained,
        startDelay=stepped-origin.t if stepped is not None else None,
        gainDelay=gained-origin.t if gained is not None else None,
        firstNear=reached, firstShielded=first(seq, lambda s: not s.exposed), firstShelter=safe,
        still3=int(stepped is None or stepped-origin.t >= 3), standing3=int(fixed),
        stopped8=len(waiting)/10, upright8=len(upright)/10, stand2=int(strict >= 2),
        midPause=int(strict >= 2 and stepped is not None and stepped < pause.t),
        pauseState=pause.state if strict >= 2 else "", pauseAt=pause.t if strict >= 2 else None,
        rest8=rest, rest2=int(rest >= 2), pause8=strict, cross=cross, centre=int(cross is not None and cross < 1.5),
        near8=int(reached is not None and reached <= 8), shelter8=int(safe is not None and safe <= 8),
        shelter10=int(safe is not None and safe <= 10), shelter14=int(safe is not None and safe <= 14),
        chosenDistance=dist(chosen[:2], start[:2]) if chosen else None,
        chosenOffset=dist(chosen[:2], goal[:2]) if chosen else None,
        chosen10=int(closest is not None and closest <= 10) if chosen else None,
        chosenRun=screen_time, chosenStay=int(screen_time >= 1) if chosen else None,
        chosenAtRelease=int(near_choice(at_release)) if chosen and at_release is not None else None,
        chosenNearEnd=int(near_point(end)) if chosen else None,
        selectedScore=report[4] if report else None, approachTerm=report[5] if report else None,
        routeTerm=report[7] if report else None, accessTerm=report[9] if report else None,
        proposedDistance=dist(fixed_goals[0][2][:2],start[:2]) if fixed_goals else None,
        extraSubmitted=sum(submitted) if submitted else None,
        extraClassified=len(classified) if submitted else None,
        extraHard=sum(r[3]=="hard" for r in classified) if submitted else None,
        extraFull=sum(r[3]=="hard" and r[4]=="full" for r in classified) if submitted else None,
        shortRefusal=sum(r[5] == "exposed short" for r in slots), checkedSlots=len(slots), legalSlots=len(valid), addedSlots=sum(r[6] for r in valid),
        cornerMs=sum(r[9] for r in turns if r[6]) if turns else None,
        cornerFrames=sum(r[10] for r in turns if r[6]) if turns else None,
        cornerTest=sum(r[6] for r in turns), blockedFinal=sum(r[5] for r in turns),
        deniedCredit=sum(r[8]<0 for r in turns),
        nearBend=int(any(chosen and not r[3] and r[4]==2 and dist(r[2],chosen)<.1 for r in turns)),
        clearChoice=int(chosen_slot is not None), addedChoice=int(bool(chosen_slot and chosen_slot[6])),
        coveredApproach=int(bool(chosen_slot and chosen_slot[4])),
        chosenTime=closest, chosenEnd=int(near_choice(end)) if chosen else None,
        at8=int(sample8.d <= 2.2 and not sample8.exposed), atEnd=int(end.d <= 2.2 and not end.exposed),
        screenedEnd=int(not end.exposed), screened8=int(not sample8.exposed),
        distance8=sample8.d, endError=end.d, maxError=max(s.d for s in seq),
        exposed8=sum(s.exposed for s in samples[:80])/10, shots8=sample8.shots, shots=end.shots,
        shotAfter8=first(samples[80:], lambda s: s.shots > sample8.shots),
        lowered8=sum(s.lowered for s in samples[:80])/10, earlyMode=seq[1].behaviour,
        lowAnim8=sum("slow" in s.anim for s in samples[:80])/10,
        after3=seq[30].state, pose3=seq[30].stance, command3=seq[30].cmd,
        after8=sample8.state, endCommand=end.cmd, endPlan=end.plan,
        shotDelay=next((s.t-8 for s in samples[80:] if s.shots > sample8.shots), None),
        targetEnd=int(end.target and end.auto), loweredAfter8=sum(s.lowered for s in samples[80:])/10,
        formationTasks="/".join(dict.fromkeys(events["formation"])),
        pauseTask=events["formation"][samples.index(pause)] if strict >= 2 and events["formation"] else "",
        lastHop=max((s.t for s in seq if s.hop), default=None), endHop=int(end.hop),
        endBehaviour=end.behaviour, endAuto=int(end.autocombat), endPath=int(end.path),
        behaviour3=seq[30].behaviour, minKnowledge=min(s.knowledge for s in seq[:21]),
        cmd1=seq[10].cmd, error1=seq[10].error, initialSupp=origin.supp,
        minimum8=min(s.supp for s in samples[:80]),
        moveEnd=int(end.move and end.path), capEnd=end.cap,
        maxWalkAway=max(s.d for s in samples[:81]) - length,
        delaySamples=sum(s.state == "DELAY" for s in seq), blueSamples=sum(s.mode == "BLUE" for s in seq),
        restoredOn=signals[0][2] if signals else "", signalFrames=signals[0][3] if signals else None,
        priorBlue=sum(r[3] == "BLUE" for r in events["modeBefore"]) if events["modeBefore"] else None,
        blue8=sum(s.mode == "BLUE" for s in samples[:80]),
        planChanges=sum(s.plan != "LEADER PLANNED" for s in samples[4:80]),
        targeting8=sum(s.target and s.auto for s in samples[:80]),
        delayBefore=int(any(s.state == "DELAY" for s in samples[15:32])),
        delayAfter=int(any(s.state == "DELAY" for s in samples[32:])),
        preRetry=events["before"][0][3] if events["before"] else "", dBeforeRetry=samples[31].d,
        peerCare=sum(r[3] == "CARELESS" for r in events["peer"])
                 + sum(r[1:3] == ["peer","CARELESS"] for r in checks),
        pending="/".join(pending[0]) if pending else "", replacement=len(replacements),
        alternatePlan=int(any(r[3] <= 2 for r in events["alternate"])),
        alternateNear=int(any(r[4] <= 2.2 for r in events["alternate"])),
        review=review[2] if review else "", retried=len(retries), reportError=review[3] if review else None,
        reviewAt=review[0]-t0 if review else None, reviewStance=review[16] if review else "",
        firstPath=paths[0][0]-t0 if paths else None, pathError=paths[0][2] if paths else None,
        firstLength=pathlen, action=actions[0][2] if actions else None,
        longestPath=max((r[1] for r in routes), default=None),
        release=released[0][0]-t0 if released else None, reason=released[0][5] if released else "",
        arrived=int(any(r[2] == "arrived" for r in owned)),
        requests=len(attempts), trigger=attempts[0][3] if attempts else "", via=issued[0][4] if issued else "",
        travel=issued[0][0]-t0 if issued else None, firstLeg=issued[0][5] if issued else "",
        timedOut=int(any(r[5] == "timed out" for r in owned)), tried=len(begins),
        restoredAfter=restores[0][0]-begins[0][0] if begins else None,
        before=begins[0][3] if begins else "", restoredByPath=int(bool(restores and restores[0][3])),
        onReturn=restores[0][4] if restores else "",
        snapped=int(any(r[4] == "direct hop" and "snap" in r[5] for r in issued)),
        launched=int(any(r[4] == "direct hop" and "launch" in r[5] for r in issued)),
        abandoned=next((r[5] for r in owned if r[2] == "abandoned"), ""),
        nMoves=len(issued), nativeMoves=sum(r[4] in {"doMove", "moveTo"} for r in issued),
        careSeconds=sum(s.behaviour == "CARELESS" for s in seq)/10,
        lastCareless=max((s.t for s in seq if s.behaviour == "CARELESS"), default=None),
        survived=int(pair[0]) if pair else None, otherSurvived=int(pair[1]) if pair else None,
        duelShelter=int(safe is not None and safe < cut) if pair else None,
        duelChosen=int(closest is not None and closest < cut) if pair else None,
        aliveAt10=int(pair[2] < 0 or pair[2] > 10) if pair else None,
        opposingAt10=int(pair[3] < 0 or pair[3] > 10) if pair else None,
        firstDeath=min((t for t in pair[2:4] if t >= 0),default=None) if pair else None,
        physicalHits=sum(r[1] == "physical" for r in checks),
        firstHit=next((r[0]-t0 for r in checks if r[1] == "physical"), None),
        casualty=pair[2] if pair and pair[2] >= 0 else None,
        runnerTests=len(runner), runnerCredit=sum(r[8]>0 for r in runner),
        runnerChosen=int(bool(runner and chosen and runner[0][8] and dist(chosen,runner[0][5]) < .1)),
        runnerReason=runner[0][7] if runner else "", runnerCost=runner[0][10] if runner else None,
        runnerFrames=runner[0][11] if runner else None,
        longerLegs=tested[0][3] if tested and len(tested[0]) >= 4 else None, longerTrials=len(tested),
        longer=int(any(r[2] == "" for r in tested)), refused=tested[0][2] if tested else "",
        feasibility=(events["clearance"][0][2] or "clear") if events["clearance"] else "",
        initial=initial[0][2] if initial else "", upCalls=postures.count("Up"), lowCalls=postures.count("Middle"),
        lowerTime=sum(s.stance == "CROUCH" for s in samples[:80])/10,
    )


def report(trials):
    groups = defaultdict(list)
    for row in trials:
        groups[(row["revision"][:7], row["world"], row["mode"], row["panel"], row["arm"], row["name"])].append(row)
    print("revision world mode panel arm name n | halt1 stand2 chosen10 chosenStay chosenEnd | "
          "still3 up3 near8 safe8 safe10 safe14 end | exposure8 path(m) | timeout tried longer centre impact")
    for key, group in sorted(groups.items()):
        def total(k):
            return sum(row[k] for row in group)

        def mid(k):
            vals = [row[k] for row in group if row[k] is not None]
            return round(median(vals), 2) if vals else "-"

        def ratio(k):
            known = [row[k] for row in group if row[k] is not None]
            return f"{sum(known)}/{len(known)}" if known else "-"

        halt = sum(row["atMark"] is not None for row in group)
        if key[3] not in (EXTENSIONS - {"duelSnap"}) | MID_ROUTE | {"contactBreak","taskBreak","finishContact","finishTask",
                                                           "suddenOn","suddenOff","poke","pokeAware"}:
            halt = "-"
        print(*key, len(group), "|", halt, total("stand2"), ratio("chosen10"), ratio("chosenStay"), ratio("chosenEnd"),
            "|", *(total(k) for k in (
            "still3", "standing3", "near8", "shelter8", "shelter10", "shelter14", "atEnd")),
            "|", mid("exposed8"), mid("firstLength"), "|", total("timedOut"), total("tried"),
            total("longer"), total("centre"), sum(bool(row["impacts"]) for row in group))


def field_pauses(trips, feet):
    """Keep each observed leg separate, including reissues by the same soldier."""
    indices = {(r[2], r[9]): r[4] for r in trips}
    check(len(indices) == len(trips), "duplicate travel id")
    samples = defaultdict(list)
    gap = 0
    for _, trial, unit, t, leg, pos, d, speed, yaw, stance, seen, shots, state, cmd in feet:
        key = unit, leg
        check(key in indices and shots >= 0, "movement sample with no order or shot log")
        segment = samples[key]
        if segment:
            check(segment[-1].t < t, "foot sampling order")
            gap = max(gap, t-segment[-1].t)
        segment.append(SimpleNamespace(t=t, x=pos[0], y=pos[1], stance=stance, shots=shots,
                                      speed=speed, yaw=yaw, exposed=seen and d > 2.2, hop=False))
    check(gap <= 0.4, "foot sampling gap")
    pauses = {key: upright_pause(rows) for key, rows in samples.items()}
    return dict(sampled=len(samples), maxGap=round(gap, 3),
                longest=max(pauses.values(), default=None),
                stand2=sum(t >= 2 for t in pauses.values()),
                reactive2=sum(t >= 2 and indices[key] in {"hit","incoming fire"} for key, t in pauses.items()))


def field_writes(rows, rotation, arm, paired):
    blocked = paired and arm == rotation % 2
    writes = [r for r in rows if r[0] == "boost"]
    check((not writes or paired) and all(r[1] == arm and r[5] > 0 and r[7] != blocked
          for r in writes), "field boost intervention")
    return dict(variant=("gaze" if blocked else "all") if paired else "observer",
                attempts=len(writes), startingZero=sum(r[6] == 0 for r in writes),
                outsideTravel=sum(r[6] == 0 and not r[8] for r in writes),
                zeroPairs=len({(r[2],r[4]) for r in writes if r[6] == 0}),
                listeners=len({r[2] for r in writes}),
                permitted=sum(r[7] for r in writes))


def field_extensions(plans, measured):
    if not measured:
        check(all(len(r) == 8 for r in plans), "unexpected long probe")
        return dict(cornerChecks=None, within18=None, straight18=None, bend18=None)
    for r in plans:
        check(len(r)==10, "missing long probe")
        eligible = r[4] in {"hit","incoming fire"} and r[6] == "too far"
        # Length in the RPT is rounded to a few significant figures.
        check((r[8]=="-" and r[9]==0 and (not eligible or r[5]>=17.999))
              or (r[8]!="-" and eligible and r[5]<=18.001 and
                  ((r[7]=="" and r[8]=="straight" and r[9]==1) or
                   (r[7]!="" and ((r[8]=="" and r[9] in (1,2)) or (r[8]!="" and r[9]==0))))),
              "long probe assignment")
    return dict(cornerChecks=1, within18=sum(r[8]!="-" for r in plans),
                straight18=sum(r[9]==1 for r in plans), bend18=sum(r[9]==2 for r in plans))


def field(path):
    meta, rows = read(path)
    mode, panel, window, rotation, hc = meta["params"]
    check(mode == "detail" and panel in FIELD and not hc and meta["baseline"] == BASE
          and meta["topic"] == "cover_freeze", "field baseline")
    scenario = FIELD[panel]
    check(window == (120 if panel.startswith("lull") else 90), "benchmark duration")
    check([r for r in rows if r[0] == "world"] == [["world", "VR", 0]], "field location")
    check([r for r in rows if r[0] == "field"] ==
          [["field", scenario, False, True]], "field settings")
    listen = [r for r in rows if r[0] == "listen"]
    check(listen == [["listen",True]] or (rotation == 1 and not listen), "first route observer")
    more = [r for r in rows if r[0] == "limits"]
    check(more == [["limits",16,18]] or (rotation == 1 and not more), "long probe setup")
    paired = panel.endswith("Write")
    check([r for r in rows if r[0] == "paired"] == (
          [["paired", rotation % 2, True, True]] if paired else []), "trial assignment")
    records = [r for r in rows if r[0] in {"owner", "native", "plan", "feet", "hit", "route", "boost"}]
    check([r for r in rows if r[0] == "done"] == [["done", scenario, len(records)]], "field records")
    check(all(r[1] in {0, 1} for r in records), "trial id")
    outputs = [line.split("[BCOMBAT_BENCH] ", 1)[1] for line in path.read_text().splitlines()
               if "[BCOMBAT_BENCH] " in line]
    check(len(outputs) == 2, "expected two damage trials")
    for trial in range(2):
        row, = [line for line in outputs if f"scenario={scenario} trial={trial} " in line]
        metrics = dict(pair.split("=", 1) for pair in row.strip(' "').split())
        check(all(key in metrics for key in ("wShots", "wAlive", "eAlive")), "missing benchmark outcomes")
        visits = [r for r in records if r[1] == trial]
        hits = [r for r in visits if r[0] == "hit"]
        feet = [r for r in visits if r[0] == "feet"]
        plans = [r for r in visits if r[0] == "plan"]
        trips = [r for r in visits if r[0] == "native"]
        owners = [r for r in visits if r[0] == "owner"]
        reactive = [r for r in trips if r[4] in {"hit", "incoming fire"}]
        routes = {(r[2],r[4]): r for r in visits if r[0] == "route"}
        check(len(routes) == sum(r[0] == "route" for r in visits)
              and routes.keys() <= {(r[2],r[9]) for r in trips}, "field path to leg")
        observed = [(t,routes[(t[2],t[9])]) for t in reactive if (t[2],t[9]) in routes]
        live = [(t,r) for t,r in observed if t[-1] == "doMove" and r[6] and r[7] == "MOVE"
                and 0 <= r[3] - t[3] <= 2.5 and r[5] >= 0]
        limits = [(t,r) for t,r in live if r[5] > 4 and r[8] < 0.8 and r[9] < 0.5 and r[10] > 8 and r[11] <= 2]
        yield dict(log=path.name, world="VR", mode=mode, panel=panel, rotation=rotation, arm=trial,
                   callbacks=len(hits), damaging=sum(r[4] > 0.01 for r in hits),
                   westHits=sum(r[6] == "WEST" for r in hits),
                   **field_writes(visits, rotation, trial, paired),
                   **field_pauses(trips, feet), cover=sum(r[5] == "requested" for r in owners),
                   hit=sum(r[5:7] == ["requested", "hit"] for r in owners),
                   passes=sum(r[5:7] == ["requested", "incoming fire"] for r in owners),
                   native=len(trips), reactive=len(reactive), listen=int(bool(listen)),
                   firstReports=len(observed), liveFirst=len(live), farFirst=sum(r[5] > 4 for _,r in live),
                   initialCandidates=len(limits),
                   reactiveHit=sum(r[4] == "hit" for r in reactive),
                   eligibleBrief=sum(r[-1] == "doMove" and r[6] in {"AWARE", "COMBAT"} and r[7]
                                     for r in reactive),
                   outsideSnap=sum(r[-1] == "doMove" and r[5] > 8 and r[6] in {"AWARE", "COMBAT"} and r[7]
                                   for r in reactive),
                   doMove=sum(r[-1] == "doMove" for r in reactive), plans=len(plans),
                   **field_extensions(plans, more),
                   considered=sum(r[7] != "-" for r in plans), eligible=sum(r[7] == "" for r in plans),
                   timeouts=sum(r[8] == "timed out" for r in owners),
                   **{key: metrics.get(key, "") for key in ("wShots", "wAlive", "eAlive", "wExposed", "wAdvance", "wIdle", "wFirstShot")})


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("logs", type=Path, nargs="+")
    parser.add_argument("--csv", action="store_true")
    parser.add_argument("--field", action="store_true", help="check the damage benchmarks and emit CSV")
    args = parser.parse_args()
    trials = []
    for path in args.logs:
        try:
            trials.extend(field(path) if args.field else inspect(path))
        except (ValueError, KeyError, IndexError) as exc:
            raise ValueError(f"{path}: {exc}") from exc
    keys = Counter((r.get("revision", BASE), r["world"], r["mode"], r["panel"], r["rotation"], r["arm"]) for r in trials)
    check(max(keys.values()) == 1, "repeated panels or logs")
    if args.csv or args.field:
        writer = csv.DictWriter(sys.stdout, fieldnames=list(trials[0]))
        writer.writeheader()
        writer.writerows(trials)
    else:
        report(trials)


if __name__ == "__main__":
    main()
