"""Synthetic observer records include rare and disabled-setting clauses."""
from collections import Counter
import json
from pathlib import Path
import tempfile
import unittest

import read
import activity
import arms


class Census(unittest.TestCase):
    def setUp(self):
        self.sample = list(read.records(Path(__file__).with_name("sample.txt").read_text().splitlines()))
        self.turns = {"2:5": False, "2:8": True}

    def test_every_row_once(self):
        counts, keys, extra = read.census(self.sample, self.turns)
        self.assertEqual(counts, Counter({name: 1 for name in read.ROWS}))
        self.assertEqual(len(keys), len(self.sample))
        self.assertEqual(len(self.sample) - 1, counts.total())
        self.assertEqual(extra["contact"], counts.total())
        self.assertEqual(extra["holds"], counts.total() - 3)

    def test_incoming_and_unknown_cover(self):
        row = self.sample[-1]
        row[4], row[6] = True, -1
        counts, _, extra = read.census([row], {})
        self.assertEqual(counts, {"Still, open": 1})
        self.assertEqual(extra["unplaced"], 1)
        self.assertEqual(extra["incoming only"], 1)

    def test_duplicate_and_missing_turn_rejected(self):
        with self.assertRaisesRegex(ValueError, "duplicate"):
            read.census(self.sample * 2, self.turns)
        with self.assertRaisesRegex(ValueError, "missing turn"):
            read.census(self.sample, {})

    def test_turn_state_beats_stale_refusal_and_motion(self):
        row = self.sample[0]
        row[7:12] = [1, "out", "not permitted", -1, "2:8"]
        for state in ("out", "look", "fire", "back", "fix"):
            row[8] = state
            self.assertEqual(read.classify(row, self.turns), "Turn with fire")
        row[11] = ""
        for state in ("seat", "away", "wait", "watch"):
            row[8] = state
            self.assertEqual(read.classify(row, self.turns), "Offered, not seated")

    def test_search_history(self):
        row = self.sample[4]
        row[9], row[12] = "no edge", "busy"
        self.assertEqual(read.classify(row, {}), "Failed / no edge")
        row[8] = "ended"
        self.assertEqual(read.classify(row, {}), "Barred / busy")
        row[8], row[9] = "ask", "no line past the edge"
        with self.assertRaisesRegex(ValueError, "unsplit"):
            read.classify(row, {})
        row[9] = "new reason"
        with self.assertRaisesRegex(ValueError, "unknown"):
            read.classify(row, {})

    def test_geometry_counts_events_once_at_each_radius(self):
        f = read.Fight({"town": "town", "slot": 3}, {}, [])
        known = dict(kind="hold", source="ready", held=False, point=[1, 2, 3])
        f.events = {1: known, 2: dict(known, point=[]), 3: dict(known, source="unknown"),
                    4: dict(known, kind="stay")}
        answers = {("town", 3, i): (2.2, 5, "wall") for i in f.events}
        counts = read.distances([f], answers, "hold")
        self.assertEqual(counts["total"], 3)
        self.assertEqual(counts["usable"], 1)
        self.assertEqual(counts["possible", 5], 1)
        self.assertEqual(counts["end", 2.2], 1)
        self.assertEqual(counts["line", 2.2], 0)
        self.assertEqual(counts["line", 5], 1)
        self.assertEqual(counts["line", 20], 1)

    def test_interrupted_event_requires_two_equal_copies_and_one_close(self):
        a = dict(kind="hold", source="ready", who=2, at=5.0, point=[4, 5, 6], start=[1, 2, 3],
                 n=2, held=False, spots=[[2, 3, 4]])
        b = dict(a, at=5.02, spots=[[2, 3, 4], [3, 4, 5], [3, 4, 5]])
        for bad in ([], [(2, 5), (2, 5.02)]):
            with self.assertRaisesRegex(ValueError, "lost destinations"):
                read.reconcile({1: a, 2: b}, [], bad)
        with self.assertRaisesRegex(ValueError, "lost destinations"):
            read.reconcile({1: a, 2: dict(b, spots=b["spots"][:-1] + [[0, 0, 0]])}, [], [(2, 5)])
        events = {1: a, 2: b}
        self.assertEqual(read.reconcile(events, [], [(2, 5)]), 1)
        self.assertEqual(list(events), [2])
        self.assertEqual(len(b["spots"]), 2)

    def test_replay_has_to_belong_to_this_event(self):
        f = read.Fight(dict(town="town", slot=1, mod="same"), {}, [])
        f.events[1] = dict(start=[0, 1, 2])
        header = json.dumps(dict(ok=True, slot=0, town="town", mod="same"))
        row = json.dumps(["edge", 1, 1, read.key(f.events[1]), 4, 6, "house"])
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "town.rpt"
            path.write_text(header + "\n[TC] " + row)
            self.assertEqual(read.geometry(Path(tmp), [f]), {("town", 1, 1): (4, 6, "house")})
            f.events[1]["start"][0] = 1
            with self.assertRaisesRegex(ValueError, "stale"):
                read.geometry(Path(tmp), [f])


class Activity(unittest.TestCase):
    def setUp(self):
        self.f = read.Fight(dict(activity=True, town="Sofia", slot=1), {}, [])
        self.f.done = ["done", 0]
        self.f.times = {(s, q): s + 0.1 for s in range(150) for q in range(6)}
        self.row = ["activity", 0, 0, True, False, "MOVE", 2, 8, "PRONE", False, 0,
                    "", "ATTACK", True, False, False, False, "LEADER PLANNED", [], [5, "", "wall", "wall", [], []]]

    def add(self, sec, moving=False, contact=True):
        self.f.samples[sec, 0] = ["second", sec, 0, contact, False, moving, -2 if moving else 0,
                                  0, "", "", -1, "", ""]
        if contact:
            self.f.activity[sec, 0] = list(self.row)
            self.f.activity[sec, 0][1] = sec
            self.f.counts[read.UNHELD[0 if moving else 2]] += 1

    def test_stretches_and_weighted_endings(self):
        for s in range(42):
            self.add(s, moving=s == 10)
        self.f.impacts = [["impact", 0, 5, "hit", 4], ["impact", 0, 41.1, "hit", 41], ["impact", 0, 41.1, "death", 41]]
        self.f.events[1] = dict(kind="hold", who=0, at=15.1)
        self.f.hold_after[1] = 15
        c = activity.count([self.f])
        self.assertEqual(c.lengths, [10, 31])
        self.assertEqual(c.ends, {"moves on attack": 1, "dies": 1})
        self.assertEqual(c.weighted, {"moves on attack": 10, "dies": 31})
        self.assertEqual(activity.duration(c)[3:], [31 / 41, 31 / 41])
        self.assertEqual(c.moving["Next hold"], {"hold in 5 s": 1})
        self.assertEqual(c.open["Stance at 2 m"], {"wall": 41})
        self.assertEqual(c.open["Low ray at 4 m"], {"open": 41})

    def test_contact_resets_last_note_and_retains_early_exit(self):
        note = [1.5, "incoming fire", "move", "running", "move", "", "move", False, False]
        self.row[18] = note
        self.add(7, contact=False)
        self.add(8)
        self.add(9)
        self.add(10, contact=False)
        c = activity.count([self.f])
        self.assertEqual(c.open["Last decision"], {"none": 1, "early exit": 1})
        self.assertEqual(c.open["Search or exit"], {"none": 1, "running": 1})
        self.assertEqual(c.ends, {"contact lapses": 1})

    def test_outcomes_and_search_are_separate(self):
        note = [8, "incoming fire", "stay", "throttled", "stay", "retained", "stay", True, False]
        self.assertEqual(activity.decision(note, 10, None)[:2], ("stay", "throttled"))
        note[3] = "ready"
        self.assertEqual(activity.decision(note, 10, None)[:2], ("stay", "no spot"))
        note[-1] = True
        self.assertEqual(activity.decision(note, 10, None)[:2], ("stay", "spot offered"))
        self.assertEqual(activity.decision(note, 10, (2, "halt"))[:2], ("cover", "voluntary halt"))
        self.assertEqual(activity.decision(note, 1, (2, "halt"))[0], "none")

    def test_motion_overlap_and_censoring(self):
        self.row[15:17] = [True, True]
        self.add(149, moving=True)
        c = activity.count([self.f])
        self.assertEqual(c.moving["Movement"], {"cover hop": 1})
        self.assertEqual(c.moving["Next hold"], {"end censored": 1})
        self.assertEqual(c.checks["attack and cover"], 1)
        self.row[15] = False
        self.assertEqual(activity.movement(self.row), "attack")
        self.row[13] = False
        self.row[12] = "MOVE"
        self.assertEqual(activity.movement(self.row), "waypoint")
        self.row[14] = True
        self.assertEqual(activity.movement(self.row), "formation")

    def test_unknown_ground_and_last_tick(self):
        self.row[-1] = []
        self.add(149)
        c = activity.count([self.f])
        self.assertEqual(c.ends, {"fight ends": 1})
        self.assertEqual(c.open["Forward screen"], {"unknown": 1})
        self.assertEqual(c.open["Stance at 4 m"], {"unknown": 1})
        self.assertEqual([activity.distance_bin(x) for x in (2, 5, 10, 20, 99)],
                         ["≤2 m", "2–5 m", "5–10 m", "10–20 m", ">20 m"])

    def test_changed_forward_ray_stays_out_of_nearby_bins(self):
        for sec in range(150):
            self.add(sec)
        picked = list(activity.sample([self.f]))
        self.assertGreater(len(picked), 1)
        answers = {k: (4, 1, 3, 5) for k, _ in picked}
        answers[picked[0][0]] = (4, 1, 3, 10)
        c = activity.count([self.f], answers)
        self.assertEqual(c.nearby, {"disagreement": 1, "2–5 m": len(picked) - 1})
        self.assertEqual(c.checks["of these, no decision"], 145)

    def test_activity_replay_must_be_complete_and_match(self):
        self.f.meta["mod"] = "one"
        sec = next(s for s in range(150) if activity.selected("Sofia", 1, s, 0))
        self.add(sec)
        with tempfile.TemporaryDirectory() as tmp:
            header = json.dumps(dict(ok=True, mod="one", town="Sofia"))
            row = json.dumps(["near", 1, sec, 0, read.key(self.f.activity[sec, 0]), 2, 1, 3, 5])
            path = Path(tmp) / "replay.rpt"
            path.write_text(header)
            with self.assertRaisesRegex(ValueError, "incomplete"):
                activity.ground([self.f], Path(tmp))
            path.write_text(header + "\n[TC] " + row)
            self.assertEqual(len(activity.ground([self.f], Path(tmp))), 1)
            self.f.activity[sec, 0][8] = "CROUCH"
            with self.assertRaisesRegex(ValueError, "bad sample key"):
                activity.ground([self.f], Path(tmp))


class Arms(unittest.TestCase):
    def setUp(self):
        self.lines = Path(__file__).with_name("sample_arms.txt").read_text().splitlines()
        self.rows = list(read.records(self.lines))
        self.keys = {(2, 8), (3, 8), (5, 8)}
        self.r = arms.Result("D")

    def test_one_first_failure_per_mechanism(self):
        arms.snapshots(self.r, self.keys, self.rows[:3])
        self.assertEqual([c.total() for c in self.r.gates.values()], [3, 3, 3])
        self.assertEqual(self.r.n["both"], 1)
        with self.assertRaisesRegex(ValueError, "duplicate"):
            arms.snapshots(self.r, self.keys, self.rows[:3] * 2)
        with self.assertRaisesRegex(ValueError, "missing gate"):
            arms.snapshots(self.r, self.keys, self.rows[:2])
        with self.assertRaisesRegex(ValueError, "wrong Contact"):
            arms.snapshots(arms.Result("C"), self.keys, self.rows[:3])

    def test_charged_clocks_are_edges(self):
        clocks = self.rows[3:]
        self.assertEqual([(t, k) for _, _, t, k in arms.charges(clocks)],
                         [(3.5, "halt"), (4.5, "contact"), (5.5, "position")])
        times = [[s + 0.1 for s in range(8)] for _ in range(6)]
        arms.attempts(self.r, self.lines, clocks, times, self.keys)
        self.assertEqual(self.r.attempts["halt"], {"issued": 1})
        self.assertEqual(self.r.attempts["position"], {"no offer": 1})
        self.assertEqual(self.r.attempts["contact"], {})
        self.assertEqual(self.r.n["contact", "charged"], 1)
        self.assertEqual(self.r.n["comparisons"], 2)

    def test_actual_halt_outcome_from_comparison_and_search(self):
        clocks = self.rows[3:4]
        lose = self.lines[4].replace("winner=halt actual=halt", "winner=continue actual=")
        no_offer = lose.replace(',[""halt"",5]', "")
        failed = ' "3.5 [bcombat v1.30] Frame:2 L4: halt no move unit=B Alpha 1-2:1 threat=enemy reach=13 close=[false]'
        for lines, reason in [([lose], "lost to continue"), ([no_offer], "travel or destination"),
                              ([no_offer, failed], "no spot"), ([no_offer, failed.replace("false", "true")], "sheltered")]:
            r = arms.Result("D")
            arms.attempts(r, lines, clocks, [[], list(range(5))], self.keys)
            self.assertEqual(r.attempts["halt"], {reason: 1})

    def test_comparison_date_beats_rounded_open(self):
        f = read.Fight({}, {}, [])
        a = {"open": dict(trigger="halt", time=4.02, soldier="man", state={"distance": 5}),
             "close": dict(time=6.0, result="called off", reason="timed out", body={"near05": "na"}),
             "legs": [dict(method="doMove")]}
        arms.journeys(self.r, f, [a], {"man": 0}, {0: [(4.02, "5 m hard low hold")]},
                      [[3, 4.015, 5]], {(1, 0)}, {0: [(4.015, "halt")]})
        self.assertEqual(self.r.n["halt", "request"], 1)
        self.assertEqual(self.r.n["halt", "open request"], 0)

    def test_position_borrows_halt(self):
        req = {7: [(13.05, "9 m hard low position Up"), (19, "4 m hard low hold")]}
        for t, wanted in ((13.054, "position"), (19, "halt")):
            self.assertEqual(arms.mechanism(dict(trigger="halt", time=t), 7, req), wanted)
        self.assertEqual(arms.mechanism(dict(trigger="position"), 7, req), "held")
        with self.assertRaisesRegex(ValueError, "unmatched"):
            arms.mechanism(dict(trigger="halt", time=18), 7, req)

    def test_missing_owner_event_needs_a_matching_charge_and_decision(self):
        opened = dict(trigger="halt", time=149.49)
        req = {7: []}
        self.assertEqual(arms.mechanism(opened, 7, req, {7: [(149.494, "halt")]}), "halt")
        with self.assertRaisesRegex(ValueError, "unmatched"):
            arms.mechanism(opened, 7, req, {8: [(149.494, "halt")]})
        with self.assertRaisesRegex(ValueError, "conflicting"):
            arms.mechanism(opened, 7, {7: [(149.49, "7 m hard full hold")]}, {7: [(149.494, "position")]})

    def test_open_before_request_and_held_time_after_arrival(self):
        f = read.Fight({}, {}, [])
        f.events[5] = dict(kind="hold", who=0, at=9)
        f.samples = {(s, 0): ["second", s, 0, True, False, False, 0, 5, state]
                     for s, state in enumerate(("ask", "seat", "out"), 9)}
        a = {"open": dict(trigger="halt", time=5.4, soldier="man", state={"distance": 4}),
             "close": dict(time=9.01, result="arrived", reason="holding", body={"near05": 0.5}),
             "legs": [dict(method="doMove")]}
        arms.journeys(self.r, f, [a], {"man": 0}, {0: [(5.4, "4 m hard low hold")]},
                      [list(range(15))], {(5, 0)}, {})
        self.assertEqual(self.r.n["halt", "start"], 1)
        self.assertEqual(self.r.n["halt", "open landed"], 1)
        self.assertEqual(self.r.n["halt", "open hold seconds"], 3)
        self.assertEqual(self.r.n["halt", "open offered seconds"], 2)
        self.assertEqual(self.r.n["halt", "open turn seconds"], 1)
        r = arms.Result("all", halt_sources={(0, 5.397): "ordinary"})
        arms.journeys(r, f, [a], {"man": 0}, {0: [(5.4, "4 m hard low hold")]},
                      [list(range(15))], {(5, 0)}, {})
        self.assertEqual(r.halt_landings, {(0, 5.397): 5})

    def test_backstop_requires_an_independent_sample(self):
        f = read.Fight({}, {}, [])
        f.events[4] = dict(kind="hold", who=8, at=36.149)
        action = {"open": dict(id="trip", trigger="halt", soldier="man"),
                  "close": dict(result="called off", reason="no reason given", time=36.15)}
        for landings, samples, expected in [([], {}, set()),
                                            ([(8, 36.15)], {1: [0, 1, 8, True, False, False, 0, 4]}, set()),
                                            ([], {1: [0, 1, 8, True, False, False, 0, 4]}, {"trip"})]:
            f.samples = samples
            read.backstop_holds(f, [action], {"man": 8}, landings)
            self.assertEqual(f.observed_only, expected)

    def test_spread_pairs_same_direction(self):
        pairs = {}
        for town in arms.SITES:
            for slot, n in zip(arms.SLOTS, (1, 11, 2, 14)):
                r = arms.Result("A", town, slot)
                r.n["turns"] = n
                pairs[town, slot] = r
        self.assertEqual(arms.compare(pairs, "turns"), (2, 3))


class OwnHalt(unittest.TestCase):
    def test_switches_and_alignment(self):
        row = ["haltGate", 4, 8, "candidate", True, True, False]
        r = arms.Result("both")
        arms.halt_snapshots(r, {(4, 8)}, [row])
        self.assertEqual(r.gates["halt"], {"candidate": 1})
        self.assertEqual(r.n["dated candidate"], 1)
        self.assertEqual(r.n["own candidate"], 1)
        for arm in ("date", "own", "off"):
            with self.assertRaises(ValueError):
                arms.halt_snapshots(arms.Result(arm), {(4, 8)}, [row])
        with self.assertRaises(ValueError):
            arms.halt_snapshots(r, {(4, 8)}, [row, row])
        with self.assertRaises(ValueError):
            arms.halt_snapshots(r, {(4, 8)}, [])

    def test_paired_interval_uses_matching_fights(self):
        import own
        a = {i: arms.Result("off", figures={"gain": i}) for i in range(12)}
        b = {i: arms.Result("both", figures={"gain": i - 10}) for i in reversed(range(12))}
        self.assertEqual(own.interval(own.changes(b, a, "gain")), (-10, -10, -10))
        self.assertAlmostEqual(own.interval([-1, 1] * 6)[2], 2.201 / 11 ** 0.5)
        with self.assertRaises(ValueError):
            own.interval([0] * 11)

    def test_harm_requires_the_whole_interval(self):
        import own
        self.assertEqual(own.harm("gain", [-11] * 12), "established")
        self.assertEqual(own.harm("gain", [-10] * 12), "unresolved")
        self.assertEqual(own.harm("stops", [4, 8] * 6), "unresolved")
        self.assertEqual(own.harm("dead", [1] * 12), "excluded")

    def test_end_clock_can_lose_the_group_label(self):
        lines = Path(__file__).with_name("sample_arms.txt").read_text().splitlines()
        clocks = [["clocks", 1, 8, "B Alpha 1-2:1", 0.5, [-1, -1, -1]],
                  ["clocks", 150, 8, "body", 0.5, [15.5, -1, -1]]]
        r = arms.Result("off")
        arms.attempts(r, lines, clocks, [[], list(range(5))], {(3, 8)})
        self.assertEqual(r.attempts["halt"], {"issued": 1})

    def test_date_and_personal_overlap_counts_one_trip(self):
        lines = Path(__file__).with_name("sample_arms.txt").read_text().splitlines()
        comparison = lines[4].replace("source=personal", "source=squad")
        notice = ' "3.5 [bcombat v1.30] Frame:2 L4: halt personal unit=B Alpha 1-2:1 epoch=1"'
        r = arms.Result("both")
        arms.attempts(r, [notice, comparison], list(read.records(lines))[3:4], [[], list(range(5))], {(3, 8)})
        self.assertEqual(r.halt_sources, {(8, 3.5): "both"})
        self.assertEqual(r.n["date issued"], 1)
        self.assertEqual(r.n["own issued"], 1)

    def test_release_before_another_request_and_movement_after(self):
        import own
        r = arms.Result("own")
        r.personal_holds = [(1, 1.0, 0), (2, 2.0, 0)]
        lines = []
        for uid, phase, t in ((1, "released", 3), (2, "requested", 4), (2, "released", 8)):
            row = [t, "own", uid, ["cover", phase, "halt", "leader moved off"]]
            lines.append("[BTF_EVT] " + json.dumps(row))
        for t in (2, 9, 14):
            lines.append("[BTF_LEAD] " + json.dumps([t, t, 0, 0, 1, []]))
            lines.append("[BTF_TICK] " + json.dumps([t, 0, [[1, t, 0] + [0] * 8 + [1]]]))
        own.handbacks(r, lines)
        self.assertEqual(r.losses["return"], {"leader moved off": 1, "next request or other policy": 1})
        self.assertEqual(r.n["follow moved"], 1)
        self.assertEqual(r.n["follow observed"], 1)

    def test_one_override_per_feature(self):
        import run
        for arm in run.HALT_ARMS:
            mission = run.fight("Kavala", 3, arm)
            self.assertIn(b"TC_haltPanel = true", mission)
            self.assertEqual(b"bcombat_halt_own = true" in mission, arm != "date")
            self.assertEqual(b"bcombat_halt_squad_date = true" in mission, arm != "own")
            self.assertEqual(b"bcombat_dev_cover = true" in mission, arm != "off")
            self.assertNotIn(b"bcombat_halt_radius =", mission)


class BodyPanel(unittest.TestCase):
    def test_three_arms_and_private_queries(self):
        import run
        for name, body_on, cover_on in [("none", False, False), ("body", True, False), ("all", True, True)]:
            scene = run.fight("Sofia", 1, name)
            self.assertEqual(b"bcombat_dev_body = true" in scene, body_on)
            self.assertEqual(b"bcombat_dev_cover = true" in scene, cover_on)
            self.assertIn(b"bcombat_halt_own = true", scene)
            self.assertIn(b"bcombat_halt_squad_date = true", scene)
        observed = run.observer(True, "all")
        self.assertEqual(observed, run.observer(True, "none"))
        for unsafe in (b"setVariable", b"random ", b"call bcombat_fnc_cover_blacklist_purge",
                       b"call bcombat_fnc_corner_offer", b"call bcombat_fnc_cover_collect"):
            self.assertNotIn(unsafe, observed)
        self.assertEqual(observed.count(b"call TC_cover_blacklist_purge"), 2)

    def test_hold_in_place_is_a_stay_confirmed_by_its_owner(self):
        f = read.Fight({}, {}, [], done=[2.5])
        f.events = {1: dict(kind="stay", who=2, at=8.5, source="ready"), 2: dict(kind="hold", who=2, at=8.52)}
        line = '[BTF_EVT] [6,"own",2,["cover","holding","hit","quiet"]]'
        self.assertEqual(read.in_place_holds(f, [line], []), {2: 1})
        self.assertFalse(read.in_place_holds(f, [line], [(2, 8.52)]))
        self.assertFalse(read.in_place_holds(f, [], []))
        f.events[1]["at"] = 7
        self.assertFalse(read.in_place_holds(f, [line], []))

    def test_unflushed_last_stay_needs_explicit_admission(self):
        f = read.Fight({}, {}, [], done=[2.5])
        f.events = {1: dict(kind="stay", who=2, at=152.1, source="ready"), 2: dict(kind="hold", who=2, at=152.12)}
        line = ' L30: cover decision unit=man [152.1,""stay"",""holding here""]'
        clock = ["clocks", 8, 2, "man"]
        self.assertEqual(read.in_place_holds(f, [line], [], [clock]), {2: 1})
        self.assertFalse(read.in_place_holds(f, [line], [], [clock, ["clocks", 8, 1, "man"]]))
        self.assertFalse(read.in_place_holds(f, [line.replace("holding here", "stay without hold")], [], [clock]))

    def test_look_and_round_count_once_on_the_originating_hold(self):
        import body
        f = read.Fight({}, {}, [])
        f.events = {5: {"who": 2}}
        f.samples = {(s, 2): ["second", s, 2, True, False, False, -2, 5, state, "", -1, "", ""]
                     for s, state in enumerate(("watch", "wait", *body.STATES))}
        records = {"kind": [["kind", s, 2, 5, "watch", True] for s, _ in f.samples],
                   "cornerAction": [["cornerAction", "2:7", 5, 2, "watch"]],
                   "edgeLeg": [["edgeLeg", "2:7", "out", "watch"], ["edgeLeg", "2:7", "sees", "fight"]]}
        a = {"open": dict(id="2:7", trigger="corner turn", soldier="man"),
             "legs": [dict(method=m) for m in ("out", "sees", "first round")]}
        r = arms.Result("all")
        r.n["seconds"] = r.gates["new holds"]["offered"] = len(f.samples)
        body.corners(r, f, records, [a], {"man": 2}, {5: ("halt", False, "both")})
        self.assertEqual(r.n["active"], 7)
        self.assertEqual(r.n["new", "lane"], 7)
        self.assertEqual(r.n["new", "seconds"], 9)
        self.assertEqual(r.n["new", "turns"], 1)
        self.assertEqual((r.n["looks"], r.n["saw"], r.n["met"], r.n["look fire"]), (1, 1, 1, 1))

    def test_shortlist_filters_and_travel(self):
        import body
        rows = [[[5, 0, 0], False, "no edge", ""], [[0, 4, 0], True, "", "off"],
                [[7, 0, 0], True, "", "off"], [[4, 0, 0], False, "", "not covered"]]
        s = body.Search("all", "halt", "issued", "agreed", 4, 0, rows, 1, 2, [0, 0, 0])
        self.assertEqual(s.hits("direct"), {1, 2})
        self.assertEqual(s.hits("raw"), {0, 3})
        self.assertEqual(s.hits("directions"), {0})
        self.assertEqual(s.hits("offer"), {1, 2, 3})
        self.assertEqual(s.outcome("direct"), "other")
        self.assertEqual(s.outcome("lane"), "chosen")
        self.assertEqual(s.outcome("either"), "chosen")
        self.assertEqual(s.travel("direct"), (2, -1))
        s.pick = -1
        self.assertIsNone(s.travel("direct"))
        self.assertEqual(s.outcome("lane"), "other")
        s.rows = rows[3:]
        self.assertEqual(s.outcome("direct"), "none")
        self.assertEqual(s.outcome("lane"), "none")

    def test_late_charge_while_the_benchmark_writes_its_summary(self):
        lines = Path(__file__).with_name("sample_arms.txt").read_text().splitlines()
        log = [lines[4], '[BC_ACT] ["END",2,4,1,1]', lines[4].replace("3.5", "4.1")]
        clocks = list(read.records(lines))[3:4] + [["clocks", 4.2, 9, "extra", .5, [16.1, -1, -1]]]
        r = arms.Result("all")
        arms.attempts(r, log, clocks, [[], list(range(5))], set())
        self.assertEqual(r.search_results, {(8, 3.5): "issued", (9, 16.1 - 12): "after end"})
        self.assertEqual(r.n["halt", "issued trace"], 1)
        self.assertEqual(r.n["halt", "charged"], 1)

    def test_charged_search_needs_one_answer_even_when_empty(self):
        import body
        r = arms.Result("body", search_results={(1, 4): "no spot"})
        search = ["search", ["replay", 1, 4, "rejected", 0, 0, 0, -1, .017], [], 0, 0]
        data = {"panel": [["panel", 9000, 100, 2, 0]], "pending": [], "gap": [], "search": [search]}
        body.searches(r, data, [], {})
        self.assertEqual(r.n["replay", "no eligible"], 1)
        self.assertEqual(r.scans, [])
        other = arms.Result("body", search_results={(1, 4): "lost to advance"})
        body.searches(other, data, [], {})
        self.assertEqual(other.n["disagree"], 1)
        self.assertEqual(other.scans, [])
        for invalid in ([], [search, search]):
            data["search"] = invalid
            with self.assertRaises(ValueError):
                body.searches(r, data, [], {})


if __name__ == "__main__":
    unittest.main()
