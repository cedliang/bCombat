"""Small offline counterexamples for the movement measurements and log checks."""
from collections import defaultdict
from hashlib import sha256
import json
import re
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

import launch
import read_trace as trace
import summarize as s


def point(i, **changes):
    base = dict.fromkeys(s.Sample._fields, 0)
    base.update(t=i/10, d=14, yaw=359, stance="STAND", cmd="MOVE", state="BUSY",
                exposed=True, behaviour="COMBAT", anim="standing", mode="YELLOW")
    base.update(changes)
    return s.Sample(**base)


def measure(samples, events=None, goal=(14, 0, 0)):
    return s.measure(Path("example.rpt"), "VR", "native", "stimulus", 1, 0, "empty", 0,
                     (0, 0, 0), goal, False, 0.04, 4, 0, samples,
                     defaultdict(list, events or {}), [])


class Capture(unittest.TestCase):
    def setUp(self):
        owner = [2, "cover", "moving", "hit", "doMove", "14 m"]
        self.rows = [
            ["feet", 2+i/10, "actor", [100, 0, 0], 358 if i%2 else 2, 0, 11, "MOVE",
             "BUSY", "LEADER PLANNED", "STAND", "COMBAT", False, i+10, 1, .03, 20,
             False, False, True, owner, [111, 0, 0], 2, [111, 0, 0], True, True, "Up",
             ["other", 0 if i < 5 else 4, False, False, -1, "EAST", False], True]
            for i in range(21)
        ]

    def test_timeline_and_owner(self):
        self.rows[-1][3:7] = [[101, 0, 0], 1, 2, 10]
        rows = [["start", 1, "actor", 0], ["path", 3, "actor", 2, 8, "MOVE"],
                *self.rows, ["end", 5, "actor", 0, len(self.rows)]]
        lines = ["unrelated"] + ["11:00 [cover trace] "+json.dumps(row) for row in rows]
        span, = trace.captures(lines)
        result = "\n".join(trace.summary(*span))
        for phrase in ("full at 2.50", "8.0 m from current goal", "1.90 s", "outdoor", "Gained 0.8"):
            self.assertIn(phrase, result)
        self.rows[-1][20] = [4, "cover", "released", "hit", "", ""]
        self.assertNotIn("Gained", "\n".join(trace.summary(rows[0], [], self.rows, rows[-1])))
        for missing in (lines[:-1], lines[:2]+lines[3:-2]+lines[-1:], lines+lines[-1:]):
            with self.assertRaises(ValueError):
                list(trace.captures(missing))

    def test_sample_breaks(self):
        self.assertEqual(trace.longest_stop(self.rows), (0, 20))
        for field, value in ((7, "STOP"), (10, "PRONE"), (12, True), (5, 1), (6, 2),
                             (3, [102, 0, 0]), (4, 30), (20, []), (21, [120, 0, 0])):
            item = self.rows[10][field]
            self.rows[10][field] = value
            self.assertNotEqual(trace.longest_stop(self.rows), (0, 20))
            self.rows[10][field] = item
        self.assertNotEqual(trace.longest_stop(self.rows[:9]+self.rows[12:]), (0, 17))

    def test_attack_pause_separate_from_move_and_reissue(self):
        for row in self.rows[10:]:
            row[7] = "ATTACK"
        self.assertIsNone(trace.longest_stop(self.rows, attack=True))
        for row in self.rows[10:]:
            row[20] = [3, "cover", "moving", "incoming fire", "moveTo", "10 m"]
        self.assertEqual(trace.longest_stop(self.rows), (0, 9))
        self.assertEqual(trace.longest_stop(self.rows, attack=True), (10, 20))
        self.rows[19][20] = [3.9, "cover", "moving", "incoming fire", "moveTo", "given again"]
        self.assertEqual(trace.longest_stop(self.rows, attack=True), (10, 18))
        result = "\n".join(trace.summary(["start", 1, "actor"], [], self.rows, ["end", 5, "actor"]))
        for phrase in ("MOVE / doMove", "ATTACK / moveTo", "given again", "PATH True"):
            self.assertIn(phrase, result)

    def test_gain_stops_at_gap_and_command_change(self):
        self.rows[-1][3:7] = [[101, 0, 0], 1, 2, 10]
        for field, value in ((1, 4.5), (7, "STOP"), (12, True)):
            sample = self.rows[-1]
            saved, sample[field] = sample[field], value
            self.assertNotIn("Gained", "\n".join(trace.stop_summary(self.rows, (0, 19))))
            sample[field] = saved


class Outcomes(unittest.TestCase):
    def test_mid_leg_pause_and_yaw_wrap(self):
        samples = [point(i, x=0 if i < 8 else 2, d=14 if i < 8 else 12, speed=3,
                         yaw=1 if i % 2 else 359) for i in range(140)]
        for i in range(30, 80):
            samples[i] = samples[i]._replace(speed=0)
        row = measure(samples)
        self.assertEqual((row["still3"], row["firstStep"], row["pause8"]), (0, 0.8, 4.9))
        self.assertEqual((row["midPause"], row["pauseState"], row["pauseAt"]), (1, "BUSY", 3))
        for change in (dict(hop=True), dict(speed=2), dict(stance="CROUCH"),
                       dict(exposed=False), dict(shots=1), dict(yaw=80)):
            changed = samples.copy()
            changed[55] = changed[55]._replace(**change)
            self.assertLess(measure(changed)["pause8"], 2.6)

    def test_displacement_and_arrival_are_distinct(self):
        samples = [point(i, x=-1, d=15) if i else point(i) for i in range(140)]
        samples[61] = point(61, x=13, d=1)
        samples[65] = point(65, x=11, d=3, exposed=False)
        samples[110] = point(110, x=13, d=1, exposed=False)
        row = measure(samples, {"BCR_checks": [[4, "initial", "too far", [12, 0, 0]]]})
        self.assertEqual((row["firstStep"], row["firstGain"], row["near8"]), (0.1, 6.1, 1))
        self.assertEqual((row["shelter10"], row["chosen10"], row["shelter14"], row["atEnd"]), (0, 1, 1, 0))

    def test_waiting_for_contact_does_not_count_as_a_stall(self):
        feet = [point(i, owned=i>=80, speed=2 if i>=80 else 0, d=1 if i>=141 else 14,
                      exposed=i<141) for i in range(280)]
        self.assertEqual(s.upright_pause(feet[:81]), 7.9)
        view = s.during_order(feet, 8, 14)
        self.assertEqual((view["move10"], view["moveStand"]), (1,0))
        self.assertAlmostEqual(view["moveShelter"], 6.1)
        self.assertIsNone(s.during_order(feet[:140], 8, None)["move10"])
        self.assertIsNone(s.during_order(feet, None, None)["moveStand"])
        hold = [point(i, owned=True) for i in range(280)]
        self.assertEqual(s.during_order(hold, 8, 10)["moveStand"], 0)
        self.assertEqual(s.during_order(hold, 8, 10.1)["moveStand"], 1)

    def test_turning_and_shooting_can_mean_a_rest_without_a_quiet_pause(self):
        samples = [point(i, yaw=(30*i) % 360, shots=i // 3, stance="CROUCH") for i in range(140)]
        self.assertEqual(s.rest_interval(samples[:81]), 8)
        self.assertEqual(s.upright_pause(samples[:81]), 0)
        samples[10] = point(10, cmd="STOP")
        samples[30] = point(30, speed=0.3)
        samples[40] = point(40, d=1)
        self.assertEqual(s.rest_interval(samples[:50]), 1.8)

    def test_break_needs_actual_rest_and_directional_progress(self):
        feet = [point(i, x=-1 if i>42 else 0, owned=True) for i in range(140)]
        mark = ["mark",0,40,4,24,True,[14,0,0],5,"BUSY",0,67]
        events = defaultdict(list, mark=[mark], BCR_impact=[8.1], BCR_pass=[[8.4,1],[8.6,2]])
        view = s.interruption(feet, events, 4, 0, (0,0,0))
        self.assertEqual((view["movedAfter"], view["gainedAfter"], view["stepInHalf"], view["cuesAfter"]),
                         (1,0,1,2))
        feet[29] = point(29, owned=True, stance="CROUCH")
        with self.assertRaisesRegex(ValueError,"pre-cut motion"):
            s.interruption(feet, events, 4, 0, (0,0,0))

    def test_long_silence_requires_a_halt_after_a_step(self):
        feet = [point(i, x=1 if i<75 else 2, owned=True, speed=2 if i==75 else 0) for i in range(140)]
        for arm, label in enumerate(("continue","break","stop")):
            pause = ["mark",arm,40,4,24,arm!=0,[14,0,0],5,"BUSY",1,67]
            events = defaultdict(list, mark=[pause], stopArm=label)
            view = s.interruption(feet, events, 4, arm, (0,0,0))
            self.assertEqual((view["stopArm"],view["gainedAfter"],view["gained4"],view["gainWait"]),
                             (label,0,1,3.5))
        feet[30] = point(30, x=.7, owned=True)
        with self.assertRaisesRegex(ValueError,"before displacement"):
            s.interruption(feet, events, 4, arm, (0,0,0))

    def test_follow_original_move_only_until_release(self):
        feet = [point(i, x=1 if i<85 else 2, owned=True) for i in range(140)]
        events = defaultdict(list, mark=[["mark",2,40,4,24,True,[14,0,0],5,"BUSY",1,67]], stopArm="stop")
        view = s.interruption(feet, events, 4, 2, (0,0,0))
        self.assertEqual((view["gained4"],view["gainedLive"],view["gainWait"]),(0,1,4.5))
        events["bcombat_owner_log"] = [[12.2,"cover","released","incoming fire","doFollow self","move ended"]]
        view = s.interruption(feet, events, 4, 2, (0,0,0))
        self.assertEqual((view["gained4"],view["gainedLive"],view["gainWait"]),(0,0,None))

    def test_new_order_can_break_a_pause_without_helping_the_original(self):
        feet = [point(i, x=-8 if i>42 else 0, owned=i<=40) for i in range(140)]
        events = defaultdict(list, mark=[["mark",6,40,4,24,False,[14,0,0],6,"BUSY",0,65]],
                             poke=[["poke",6,4,[14,0,0],[-8,0,0]]])
        result = s.interruption(feet,events,4,6,(0,0,0))
        self.assertEqual((result["movedAfter"],result["gainedAfter"],result["pokePoint"],
                          result["pokeSafe"],result["silence"]),(1,0,1,0,0))

    def test_release_does_not_count_as_motion(self):
        feet = [point(i, owned=i <= 40, yaw=359 if i <= 42 else 25, target=i>40, auto=i>40)
                for i in range(140)]
        events = defaultdict(list, mark=[["mark",2,40,4,24,True,[14,0,0],5,"BUSY",0,67]],
                             shorten=[1], BCR_checks=[[8.09,"expired",14.1]],
                             bcombat_owner_log=[[8.1,"cover","released","hit","doFollow self","move ended"]],
                             BCR_response=[[8.25,False,True],[8.8,True,False]])
        result = s.interruption(feet,events,4,2,[0,0,0])
        self.assertAlmostEqual(result["releasedAfter"],0.1)
        self.assertEqual((result["startInHalf"],result["turnedInHalf"],result["firedInHalf"],
                          result["firingAfter"],result["targetAfter"]), (0,1,0,1,1))
        self.assertAlmostEqual(result["shotAfter"],0.8)
        timed = launch.launch_variant(deadline=True)
        self.assertNotIn("BCR_launch",timed)
        self.assertEqual(timed.count("_travelUntil = time;"),1)

    def test_restart_denominator(self):
        samples = [point(i) for i in range(140)]
        self.assertEqual(s.restart(samples, 5), 0)
        samples[69] = point(69, x=-1, d=15)
        self.assertEqual(s.restart(samples, 5, toward=False), 1)
        self.assertEqual(s.restart(samples, 5), 0)
        samples[69] = point(69, x=1, d=13)
        self.assertEqual(s.restart(samples, 5), 1)
        for change in (dict(exposed=False), dict(speed=2), dict(x=0.6)):
            samples[43] = point(43, **change)
            self.assertIsNone(s.restart(samples, 5))

    def test_barrier_in_both_directions(self):
        for sign in (-1, 1):
            p = point(0, x=5*sign, y=0)
            q = point(1, x=7*sign, y=-2)
            self.assertEqual(s.crossing([p, q], sign), 1)
            self.assertIsNone(s.crossing([q, p], sign))
            self.assertIsNone(s.crossing([p, p], sign))

    def test_bad_delivery_is_rejected(self):
        meta = dict(params=["native", "stimulus", 14, 1, False], baseline=launch.BASE, topic="cover_freeze")
        rows = [["clock", 4, 14, 140, 0.1, 1], ["world", "VR", 0]]
        for arm in range(9):
            x, y = 1000 + arm % 3 * 3050, 1000 + arm // 3 * 3050
            rows += [["lane", arm, arm, "empty", 0, [x, y, 0], [x+14, y, 0], False,
                      1.5, True, True, 0, "", "STAND", "AWARE", 0, 0],
                     ["end", arm, 0, -5, -5, 0, 0, 0]]
            rows.extend(["sample", arm, *point(i)] for i in range(140))
        with patch.object(s, "read", return_value=(meta, rows)):
            self.assertEqual(len(list(s.inspect(Path("example.rpt")))), 9)
            rows.append(["event", 8, "source", 5])
            with self.assertRaisesRegex(ValueError, "event counts"):
                list(s.inspect(Path("example.rpt")))

    def test_rotated_geometry_and_event_dispatch(self):
        s.verify_lane("VR", "events", 4, 3, "launchHit", [1000,4050,0], [986,4050,0], 8, False)
        with self.assertRaisesRegex(ValueError, "site location"):
            s.verify_lane("VR", "light", 3, 8, "hit", [1000,4050,0], [986,4050,0], 8, True)
        with self.assertRaisesRegex(ValueError, "event comparison"):
            s.verify_lane("VR", "events", 4, 3, "natural", [1000,4050,0], [986,4050,0], 8, False)

    def test_altis_sight_line_for_longer_contact(self):
        s.verify_lane("Altis", "duel", 0, 1, "natural", [8502,13998,0], [8516,13998,0], 0, False)
        s.verify_lane("Altis", "light", 0, 1, "hit", [8480,14007,0], [8494,14007,0], 8, False)
        with self.assertRaisesRegex(ValueError, "site location"):
            s.verify_lane("Altis", "duel", 0, 1, "natural", [8480,14007,0], [8494,14007,0], 0, False)

    def test_group_contact_has_no_pause_scheduled(self):
        for panel in ("suddenGroupOn", "suddenGroupOff"):
            self.assertIn(panel,launch.COMPARABLE)
            s.verify_lane("VR",panel,7,0,"natural",[1000,1000,0],[1014,1000,0],11,True)
            with self.assertRaisesRegex(ValueError, "contact by role"):
                s.verify_lane("VR",panel,7,0,"hit",[1000,1000,0],[1014,1000,0],11,True)

    def test_review_rejects_early_retry_on_good_path_or_motion(self):
        samples = [point(i) for i in range(140)]
        review = [5, "review", "eligible", 13, 4.97, 0.95, 0.3, 0, 0.1, 14, 0,
                  20, 0, True, "MOVE", "COMBAT", "STAND", True]
        events = defaultdict(list, BCR_path=[[4.97, 3, 13]], BCR_route=[[4.97, 3, 13]],
                             BCR_checks=[review, [5, "retry", "doMove"]])

        def run():
            return s.measure(Path("example.rpt"), "VR", "detail", "routeFirst", 1, 1, "sameHit", 8,
                             (0, 0, 0), (14, 0, 0), False, 0.04, 4, 0, samples, events, [])

        self.assertEqual((run()["retried"], run()["tried"]), (1, 0))
        for index, value in [(3, 1.4), (5, 3), (6, 3), (7, 1), (8, 1), (9, 7), (10, 5),
                             (12, 0.6), (14, "STOP"), (15, "STEALTH"), (17, False)]:
            bad = review.copy()
            bad[index] = value
            events["BCR_checks"][0] = bad
            with self.assertRaisesRegex(ValueError, "retry criteria"):
                run()

    def test_battle_legs_and_missing_samples(self):
        def leg(k):
            return ["native", 0, "a", 4, "hit", 14, "COMBAT", True, 0, k, "WEST", "doMove"]

        def feet(k, a, b):
            return [["feet", 0, "a", i/5, k, [0,0,0], 14, 0, 0, "STAND", True, 0, "BUSY", "MOVE"]
                    for i in range(a, b)]

        sample = feet(1, 20, 36)
        self.assertEqual(s.field_pauses([leg(1)], sample)["reactive2"], 1)
        separate = s.field_pauses([leg(1), leg(2)], feet(1, 20, 28) + feet(2, 28, 36))
        self.assertEqual((separate["stand2"], separate["sampled"]), (0, 2))
        with self.assertRaisesRegex(ValueError, "foot sampling gap"):
            s.field_pauses([leg(1)], sample[:5] + sample[10:])

    def test_origin_keeps_gaze_separate(self):
        feet = [point(i) for i in range(280)]
        def readout(source, amount, enabled):
            data = defaultdict(list, BCR_checks=[[4.5,"write",amount,4,True,enabled,0.5,-1,source]])
            return s.measure(Path("example.rpt"),"VR","detail","freshEarlyOrigin",1,1,"skipPassHit",0,
                             (0,0,0),(14,0,0),True,0.04,4,0,feet,data,[])
        self.assertEqual(readout("incoming",4,False)["avoided"],1)
        self.assertEqual(readout("incoming",-1,True)["looks"],1)
        self.assertEqual(readout("hearing",4,True)["boostSource"],"hearing")
        for source in ("incoming","other"):
            with self.assertRaisesRegex(ValueError,"caller or reveal gate"):
                readout(source,4,True)

    def test_field_treatment_swaps_trials(self):
        sample = [["boost",1,"5:2",4,"5:6",4,0,False,False]]
        result = s.field_writes(sample,1,1,True)
        self.assertEqual(result["variant"],"gaze")
        self.assertEqual(result["zeroPairs"],1)
        self.assertEqual(result["permitted"],0)
        for rotation in (2,4):
            with self.assertRaisesRegex(ValueError,"field boost intervention"):
                s.field_writes(sample,rotation,1,True)
        sample[0][7] = True
        self.assertEqual(s.field_writes(sample,2,1,True)["permitted"],1)
        with self.assertRaisesRegex(ValueError,"field boost intervention"):
            s.field_writes(sample,1,1,False)

    def test_gate_uses_dispatch_or_first_path(self):
        feet = [point(i) for i in range(140)]
        def check(name, allowed, stamp):
            data = defaultdict(list, BCR_checks=[[4.8,"write",4,0,True,allowed,0.7,stamp]],
                bcombat_owner_log=[[4.1,"cover","moving","incoming fire","doMove","14 m"]],
                BCR_path=[[4.7,6,0]])
            return s.measure(Path("example.rpt"),"VR","detail","suddenGate",1,4,name,11,
                             (0,0,0),(14,0,0),True,0.04,4,0,feet,data,[])
        self.assertEqual(check("orderHit",True,4.1)["boosts"],1)
        self.assertEqual(check("pathHit",True,4.7)["boosts"],1)
        self.assertEqual(check("recognisedHit",False,-1)["boosts"],0)
        with self.assertRaisesRegex(ValueError,"order or path timing"):
            check("pathHit",True,4.1)
        with self.assertRaisesRegex(ValueError,"unexpected reveal intervention"):
            check("recognisedHit",True,-1)

    def test_access_credit_has_a_distinct_arm(self):
        source = launch.destination_variant()
        self.assertEqual(source.count("private _rank = _score;"), 1)
        self.assertEqual(source.count("call BCR_originalHop;"), 1)
        self.assertIn("if (_rank > _bestScore)", source)
        self.assertIn('if (_trial in ["rank","margin","span","ray","step","endTurn","clearTurn"]) then {', source)
        self.assertEqual(source.count("_score = _rank;"), 1)
        self.assertIn('if (_why == "" && { _trial in ["margin","span","ray","step","endTurn","clearTurn"] })', source)
        self.assertIn('[0.50,0.30] select (_trial == "step")', source)
        self.assertIn('vectorMultiply _margin', source)
        self.assertIn('_why = "exposed short"', source)
        self.assertIn('_meta set ["BCR_access",_credit]', source)
        self.assertIn("_bestCandidate = [_candAGL, _obj, 2, _meta, _score];", source)
        self.assertNotIn("_meta, _rank]", source)

    def test_same_goal_with_and_without_each_suppression_counter(self):
        for index, name in ((2, "zeroHit"), (3, "zeroFocusHit"), (7, "clearMeterHit"), (8, "fullFocusHit")):
            s.verify_lane("VR", "suddenMeter", index, 0, name, [1000,1000,0], [1014,1000,0], 11, True)
        with self.assertRaisesRegex(ValueError, "counter comparison"):
            s.verify_lane("VR", "suddenMeter", 7, 0, "fullFocusHit", [1000,1000,0], [1014,1000,0], 11, True)

    def test_extending_corner_length_keeps_the_standard_destination(self):
        self.assertTrue(s.autonomous("duelTrip"))
        self.assertFalse(s.autonomous("wallTrip"))
        for arm, name in enumerate(("natural", "bendHit", "farBend")):
            s.verify_lane("VR", "duelTrip", arm, 0, name, [1000,1000,0], [1014,1000,0], 0, True)
            s.verify_lane("VR", "wallTrip", arm, 0, name, [1000,1000,0], [1014,1000,0], 11, True)
        with self.assertRaisesRegex(ValueError, "extended corner"):
            s.verify_lane("VR", "wallTrip", 2, 0, "bendHit", [1000,1000,0], [1014,1000,0], 11, True)

    def test_all_group_members_must_start_screened_and_hear_contact(self):
        s.check_team([[True], [False,False], [True,True]], 1)
        s.check_team([[True,True], [False]*3, [True]*3], 2)
        for broken in ([[True,False], [False]*3, [True]*3],
                       [[True,True], [False]*3, [False,True,True]]):
            with self.assertRaisesRegex(ValueError, "initial sight or hearing"):
                s.check_team(broken, 2)

    def test_longer_dry_run_distinguishes_corners_and_missing_data(self):
        plan = ["plan",0,"unit",1.0,"incoming fire",15,"too far","obstacle"]
        self.assertIsNone(s.field_extensions([plan], False)["bend18"])
        self.assertEqual(s.field_extensions([plan+["",2]], True)["bend18"], 1)
        self.assertEqual(s.field_extensions([plan[:-1]+["","straight",1]], True)["straight18"], 1)
        with self.assertRaisesRegex(ValueError, "long probe assignment"):
            s.field_extensions([plan+["obstacle",2]], True)

    def test_catalogue_matches_the_launcher(self):
        source = Path(__file__).with_name("cases.sqf").read_text()
        cases = re.findall(r'^    case "(\w+)"', source, re.MULTILINE)
        special = set(launch.FIELD) | {"handoff", "settle", "site", "room"}
        self.assertCountEqual(cases, set.union(*launch.PANELS.values()) - special)

    def test_turn_comparisons_share_the_right_mission_arms(self):
        # A new case in a fall-through list must not steal the preceding label.
        source = Path(__file__).with_name("cases.sqf").read_text()
        groups = re.findall(r'((?:    case "\w+";\n)*    case "\w+"): \{', source)
        by_case = {k: set(re.findall(r'"(\w+)"', g)) for g in groups for k in re.findall(r'"(\w+)"', g)}
        same = s.TIMING | s.DEPTH
        for group in (same, s.SPREAD, s.TURNS - same - s.SPREAD):
            for panel in group:
                self.assertEqual(by_case[panel], group)

    def test_shift_one_point_and_change_the_unseen_angle(self):
        for arm, name in enumerate(["natural", "clearTurn", "clearTurn"]):
            s.verify_lane("VR", "stoneSpread", arm, 0, name, [1000,1000,0], [1014,1000,0],11,True)
        self.assertEqual(s.verify_spacing("concreteSpread",5,[8],[[.7,.9]]),"spread")
        self.assertEqual(s.verify_spacing("concreteSpread",4,[8],[]),"short")
        with self.assertRaisesRegex(ValueError,"alternative spacing"):
            s.verify_spacing("concreteSpread",4,[8],[[.7,.9]])
        with self.assertRaisesRegex(ValueError,"alternative spacing"):
            s.verify_spacing("concreteSpread",5,[8,8],[[.7,.9]])
        shape = ["shape",2,"Land_Stone_8m_F",[-3.88,14.49,0]]
        self.assertEqual(s.verify_shape(shape,"stoneSpread",9,2),-15)
        with self.assertRaisesRegex(ValueError,"source angle"):
            s.verify_shape(shape,"stoneSpread",1,2)

    def test_wall_depth_retains_the_scoring_and_limits(self):
        self.assertEqual(launch.SHAPES, s.SHAPES)
        for panel in ("stoneDepth", "concreteDepth"):
            self.assertIn(panel, s.FRAME_PANELS)
            self.assertNotIn(panel, launch.EXTENSIONS)
            for arm in range(9):
                s.verify_lane("VR", panel, arm, 0, "clearTurn", [1000,1000,0], [1014,1000,0],11,True)
                shift = .5 * (arm % 3)
                offsets = [round(.40+shift,2), round(.12+shift,2)]
                self.assertEqual(s.verify_depth(panel,arm,[8,8],[offsets,offsets]),shift)
                with self.assertRaisesRegex(ValueError, "depth assignment"):
                    s.verify_depth(panel,arm,[8],[])
                with self.assertRaisesRegex(ValueError, "unexpected depth"):
                    s.verify_depth("stoneAngle",arm,[8],[offsets])

    def test_combined_check_uses_one_timing_and_the_same_scoring(self):
        for panel in ("stoneTiming","concreteTiming"):
            self.assertIn(panel, s.FRAME_PANELS)
            self.assertIn(panel, launch.EXTENSIONS)
            self.assertEqual([s.extension_limit(panel,i) for i in range(9)],[0,0,18]*3)
            for arm in range(9):
                s.verify_lane("VR",panel,arm,0,"clearTurn",[1000,1000,0],[1014,1000,0],11,True)
            with self.assertRaisesRegex(ValueError, "late snap assignment"):
                s.verify_lane("VR",panel,1,0,"endTurn",[1000,1000,0],[1014,1000,0],11,True)

    def test_source_angle_keeps_the_start_and_screen_fixed(self):
        for name, model in (("concreteAngle","Land_CncWall4_F"),("stoneAngle","Land_Stone_8m_F")):
            self.assertIn(name, s.FRAME_PANELS)
            self.assertIn(name, launch.PANELS["detail"])
            row = ["shape", 2, model, [-5.13,14.10,0]]
            self.assertEqual(s.verify_shape(row,name,1,2),-20)
            self.assertEqual(s.verify_shape(row,name,2,8),20)
            with self.assertRaisesRegex(ValueError, "wall model or source angle"):
                s.verify_shape(row,name,2,2)
            s.verify_lane("VR",name,2,0,"clearTurn",[1000,1000,0],[1014,1000,0],11,True)
        self.assertEqual(s.verify_layout([6,0,270,270,[-6,0,0]], 6, 4, True), (6,0,270,6,0))
        with self.assertRaisesRegex(ValueError, "obstacle rotation"):
            s.verify_layout([6,0,90,90,[-6,0,0]], 6, 4, True)

    def test_course_keeps_travel_direction_and_wall_pose_separate(self):
        self.assertEqual(s.verify_layout([5.5,0,270,270,[-5.6,.2,0]], 10, 4), (5.5,0,270,5.6,.2))
        samples = [point(0)._replace(x=-4,y=2),point(1)._replace(x=-6,y=3)]
        self.assertAlmostEqual(s.crossing(samples, -1, 5.5, 1.2), 1.55)
        with self.assertRaisesRegex(ValueError, "obstacle location"):
            s.verify_layout([4.5,-1.2,90,90,[4.5,-1.2,0]], 2, 0)

    def test_finalist_requires_its_own_credit_arm(self):
        self.assertIn("suddenGroupChoice", launch.COMPARABLE)
        s.verify_lane("VR", "suddenGroupChoice", 8, 0, "nextBend", [1000,1000,0], [1014,1000,0], 11, True)
        s.verify_lane("VR", "wallChoice", 2, 0, "nextBend", [1000,1000,0], [1014,1000,0], 11, True)
        with self.assertRaisesRegex(ValueError, "second finalist"):
            s.verify_lane("VR", "wallChoice", 2, 0, "farBend", [1000,1000,0], [1014,1000,0], 11, True)

    def test_projected_slots_have_separate_stopping_margins(self):
        s.verify_lane("VR", "duelRay", 1, 0, "ray", [1000,1000,0], [1014,1000,0], 0, True)
        s.verify_lane("VR", "wallRay", 2, 0, "step", [1000,1000,0], [1014,1000,0], 11, True)
        with self.assertRaisesRegex(ValueError, "projected slot"):
            s.verify_lane("VR", "wallRay", 2, 0, "ray", [1000,1000,0], [1014,1000,0], 11, True)

    def test_sampling_the_wall_end_keeps_its_own_arm(self):
        s.verify_lane("VR", "duelSpan", 2, 0, "span", [1000,1000,0], [1014,1000,0], 0, True)
        with self.assertRaisesRegex(ValueError, "wall end sampling"):
            s.verify_lane("VR", "wallSpan", 2, 0, "margin", [1000,1000,0], [1014,1000,0], 11, True)
        source = launch.destination_variant()
        self.assertEqual(source.count('pushBack [time,"protection"'), 2)
        self.assertIn('[_unit,_candAGL,"",12,_corner] call BCR_originalHop', source)
        self.assertIn('_turns < 2', source)
        self.assertIn('_rank = _rank - _approachBonus', source)

    def test_late_or_missing_frame_observer_invalidates_whole_mission(self):
        self.assertLessEqual(s.EXTENSIONS, s.FRAME_PANELS)
        for panel in s.FRAME_PANELS:
            s.verify_frame_clock([["frameClock",140,.04,13.97]],panel,140,.04,14)
            with self.assertRaisesRegex(ValueError, "missing or duplicate"):
                s.verify_frame_clock([],panel,140,.04,14)
            with self.assertRaisesRegex(ValueError, "frame clock"):
                s.verify_frame_clock([["frameClock",140,.04,13.5]],panel,140,.04,14)
        with self.assertRaisesRegex(ValueError, "unexpected frame clock"):
            s.verify_frame_clock([["frameClock",140,.04,13.97]],"suddenOn",140,.04,14)

    def test_close_turn_within_standard_range(self):
        for panel in ("wallTurn","turnCourse","duelTurn","suddenGroupTurn"):
            s.verify_lane("VR", panel, 8, 0, "clearTurn", [1000,1000,0], [1014,1000,0],
                          0 if panel=="duelTurn" else 11, True)
        with self.assertRaisesRegex(ValueError, "near corner control"):
            s.verify_lane("VR", "wallTurn", 1, 0, "clearTurn", [1000,1000,0], [1014,1000,0],11,True)

    def test_reveal_copy_keeps_all_five_commands(self):
        changed = launch.reveal_variant()
        self.assertTrue(changed.startswith("bcombat_fnc_reveal = {"))
        self.assertEqual(changed.count("call BCR_accept"), 5)
        self.assertEqual(changed.count("_unit reveal ["), 2)
        self.assertEqual(changed.count("_unit glanceAt "), 2)
        self.assertEqual(changed.count("_unit doWatch "), 1)

    def test_late_snap_is_inside_the_existing_owner(self):
        variant = launch.launch_variant(extend=True)
        self.assertEqual(launch.EXTENSIONS, s.EXTENSIONS)
        self.assertEqual(variant.count("BCR_tried"), 2)
        self.assertLess(variant.index("private _done = !([_unit] call bcombat_fnc_is_ai_unit)"),
                        variant.index("BCR_tried"))
        self.assertLess(variant.index("BCR_tried"), variant.index("_snapTries = _snapTries + 1"))
        self.assertNotIn("BCR_mark", variant)
        self.assertIn("_unit distance2D _pos > bcombat_hop_snap_dist",variant)
        self.assertTrue(s.autonomous("duelSnap"))
        for panel in ("suddenHoldOff","suddenSnapOff"):
            self.assertIn(panel, launch.EXTENSIONS)
            self.assertFalse(s.autonomous(panel))
            s.verify_lane("VR", panel, 0, 0, "natural", [1000,1000,0], [1014,1000,0], 11, True)

    def test_one_extension_is_not_necessarily_a_start(self):
        for limit, arm in [(0,0),(12,1),(18,2)]:
            why = "observe" if not limit else "obstacle"
            row = [6,"extension",limit,[14,0,0],10,1.9,1,0,.1,"BUSY",8,[4,0,0],why,0,0,False,0,0,6]
            ev = defaultdict(list,BCR_checks=[row])
            issued = [[4.1,"cover","moving","hit","doMove","14 m"]]
            samples = [point(i, x=4 if i<=20 else 6, owned=True) for i in range(50)]
            def read():
                return s.extension_result("snapTask",arm,[0,0,0],samples,ev,issued,4,[14,0,0])
            result = read()
            self.assertEqual((result["extensionLimit"],result["extensionStart"],result["extensionLiveGain"]),
                             (limit,0,1))
            if limit:
                row[12:16] = ["",2,11,True]
                self.assertEqual(read()["extensionStart"],0)
                issued.append([6.03,"cover","moving","hit","direct hop","11 m snap, corner"])
                self.assertEqual(read()["extensionStart"],1)
                issued[-1][0] = 6  # a successful plan and start within a single frame
                self.assertEqual(read()["extensionStart"],1)
                issued[-1][0] = 5.97
                with self.assertRaisesRegex(ValueError, "extra snap ownership"):
                    read()
                issued[-1][0] = 6
                row[14] = 19
                with self.assertRaisesRegex(ValueError,"extra snap gate"):
                    read()
            ev["BCR_checks"].append(row)
            with self.assertRaisesRegex(ValueError,"unexpected extra"):
                read()

    def test_rounded_altis_coordinates(self):
        goal = [14313,18622,0]
        row = [6,"extension",0,goal,13.96,1.7,1.7,0,.2,"PLANNING",8,[14299,18622.1,0],"observe",0,0,False,0,0,6]
        ev = defaultdict(list,BCR_checks=[row])
        issued = [[4.3,"cover","moving","hit","doMove","14 m"]]
        def read():
            return s.extension_result("snapTask",0,[14299,18622,0],[],ev,issued,4,goal)
        self.assertAlmostEqual(read()["extensionLeft"],13.96)
        row[4] = 13.8
        with self.assertRaisesRegex(ValueError, "extra snap gate"):
            read()

    def test_delayed_handoff_and_mission_replacement(self):
        self.assertEqual([s.extension_limit("snapRace",i) for i in range(3)],[0,18,18])
        row = [7,"extension",18,[14,0,0],10,2.9,1,0,.1,"BUSY",7,[4,0,0],"",2,12,True,0,0,7]
        ev = defaultdict(list,BCR_checks=[row])
        issued = [[4.1,"cover","moving","hit","doMove","14 m"]]
        def read(panel):
            return s.extension_result(panel,2,[0,0,0],[],ev,issued,4,[14,0,0])
        with self.assertRaisesRegex(ValueError, "extra snap gate"):
            read("snapHold")
        row[6] = 2.5
        self.assertEqual(read("snapHold")["extensionReady"],1)
        with self.assertRaisesRegex(ValueError, "extra snap order"):
            read("snapRace")
        ev["BCR_checks"].extend([[7,"pending",["MOVE","NO CMD"]],[7,"replacement",[0,-16,0]]])
        with self.assertRaisesRegex(ValueError, "ambiguous"):
            read("snapRace")
        row[15] = False
        self.assertEqual(read("snapRace")["extensionReady"],0)

    def test_extra_launch_is_lane_scoped(self):
        changed = launch.launch_variant()
        self.assertEqual(changed.count("BCR_launch"), 1)
        self.assertIn('_trigger == "hit" && { _unit getVariable ["BCR_launch", false] }', changed)
        self.assertEqual(changed.count('_trigger == "incoming fire"'), 1)

    def test_comparison_types_leave_the_control_alone(self):
        cfg = launch.formation.config()
        self.assertNotIn(b"class B_Soldier_F {", cfg)
        for panel in ("machine", "machineBend", "machineCue"):
            digest, entries, actors = json.loads(launch.formation.manifest(panel, cfg))
            self.assertEqual(digest, sha256(cfg).hexdigest())
            self.assertEqual((len(entries), len(actors)), (7, 9))
            self.assertEqual(actors[0][:3], ["B_Soldier_F", "Formation", False])
            self.assertEqual(actors[0][-1], actors[1][-1])
            if panel == "machineCue":
                self.assertEqual(actors[2][1:], ["", False, []])
                self.assertEqual(actors[4][1:], ["", True, []])
            else:
                self.assertEqual(actors[2][-1][2:5], ["Clean_up"] * 3)
                self.assertEqual(actors[7][-1][-2:], ["nothing", "nothing"])

    def test_return_fire_excludes_smoke_and_earlier_events(self):
        samples = [point(i) for i in range(140)]
        events = {"BCR_response": [[8.1, True, False], [12.1, False, True]], "opened": [8]}
        result = measure(samples, events)
        self.assertIsNone(result["response"])
        self.assertEqual(result["throws"], 1)
        events["BCR_response"].append([12.7, True, False])
        self.assertAlmostEqual(measure(samples, events)["response"], 0.7)

    def test_arrival_at_a_different_goal_uses_the_movement_clock(self):
        feet = [point(i, owned=80 <= i < 156, exposed=i < 150, d=7) for i in range(280)]
        row = s.during_order(feet, 8.5, 15.6, lambda p: not p.exposed and p.d == 7)
        self.assertEqual((row["move10"],row["moveChosen10"],row["moveChosenTime"]), (0,1,6.5))
        self.assertIsNone(s.during_order(feet,19,None,lambda p: True)["moveChosen10"])

    def test_shelter_must_last_for_a_full_second(self):
        feet = [point(i, exposed=not (90 <= i < 98 or 100 <= i <= 110 or 115 <= i))
                for i in range(140)]
        safe = lambda sample: not sample.exposed
        self.assertEqual(s.kept_screen(feet, safe), 1)
        self.assertEqual(s.kept_screen(feet, safe, (11, -1)), .9)
        feet[100] = feet[100]._replace(exposed=True)
        self.assertEqual(s.kept_screen(feet, safe), .7)
        row = measure(feet, {"BCR_checks": [[4, "initial", "too far", [14, 0, 0]]]})
        self.assertEqual((row["chosenStay"], row["chosenNearEnd"], row["chosenAtRelease"]), (0, 0, None))

    def test_contact_must_precede_either_casualty(self):
        samples = [point(i, x=13, d=1, exposed=i < 45) for i in range(140)]
        self.assertEqual(measure(samples)["shelter10"], 1)
        for death, other, result in [(4, -1, 0), (-1, 4, 0), (-1, 4.5, 0), (5, -1, 1), (-1, -1, 1)]:
            pair = [death < 0, other < 0, death, other, 0, 0]
            self.assertEqual(measure(samples, {"duel": pair})["duelShelter"], result)

    def test_wall_requires_geometry_and_entry_on_the_same_track(self):
        base = [["calibration",0,True,True,True,0],["steps",0,500,45,.08,1.2,13.98,.04]]
        def event(t, x, enter, cross, solid=True):
            return ["sweep",0,t,130,[x,0,0],[x+.08,0,0],enter,cross,solid,0,True,True,
                    "MOVE","STAND",False,"running",.08,True,True,"COMBAT"]
        start = event(4,-.32,True,False)
        middle = event(4.1,-.02,False,True)
        self.assertEqual(s.swept(base+[start,middle],0,1)["pierced"], 1)
        for records in ([middle], [start], [start,event(5,-.02,False,True)], [start,event(4.1,-.02,False,True,False)]):
            self.assertEqual(s.swept(base+records,0,1)["pierced"], 0)
        with self.assertRaisesRegex(ValueError, "signed crossing"):
            s.swept(base+[start,middle],0,-1)
        base[1][5] = .4
        self.assertEqual(s.swept(base+[start,middle],0,1)["pierced"], 0)

    def test_wall_segment_height_is_an_asl_difference(self):
        base = [["calibration",0,True,True,True,0],["steps",0,500,45,.1,1.2,13.98,.04]]
        slope = ["sweep",0,4.1,130,[-.04,3,.11],[.04,3,.17],False,True,False,0,True,True,
                 "MOVE","STAND",False,"running",.1,True,True,"COMBAT"]
        self.assertEqual(s.swept(base+[slope],0,1)["plane"], 1)
        # Applying a second slope to the same endpoints changes the step length.
        slope[16] = (.08**2 + .12**2)**.5
        with self.assertRaisesRegex(ValueError, "signed crossing"):
            s.swept(base+[slope],0,1)

    def test_candidate_requires_distinct_runtime_and_observation(self):
        meta = dict(params=["detail","freshOn",28,1,False], baseline=launch.CANDIDATE, topic="cover_freeze")
        with patch.object(s, "read", return_value=(meta, [["world","VR",0]])):
            with self.assertRaisesRegex(ValueError, "candidate identification"):
                list(s.inspect(Path("sample.rpt")))
        meta["baseline"] = launch.BASE
        with patch.object(s, "read", return_value=(meta, [["comparison",True,True,True]])):
            with self.assertRaisesRegex(ValueError, "comparison on primary build"):
                list(s.inspect(Path("sample.rpt")))

    def test_duplicated_missions_cannot_increase_denominator(self):
        lane = dict(world="Altis", mode="detail", panel="light", arm=1, rotation=8)
        with patch.object(sys, "argv", ["summarize.py", "a.rpt", "b.rpt"]), \
             patch.object(s, "inspect", return_value=[lane]):
            with self.assertRaisesRegex(ValueError, "repeated panels"):
                s.main()


if __name__ == "__main__":
    unittest.main()
