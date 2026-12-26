"""Tests for the pre-fight turn replay."""
from contextlib import redirect_stdout
from io import StringIO
from pathlib import Path
import unittest
from unittest.mock import patch

import run
import turns


class TurnReplay(unittest.TestCase):
    def test_box_and_released_keep_their_settings(self):
        for arm, dev in (("released", "false"), ("box", "true")):
            mission = run.fight("Neochori", 3, arm).decode()
            self.assertIn(f"bcombat_dev_body = {dev};", mission)
            self.assertIn(f"bcombat_dev_cover = {dev};", mission)
            if arm == "box":
                self.assertIn("bcombat_hop_house_ends = false;", mission)

    def test_only_earlier_warnings(self):
        motion = [4, 1, 0, 3.9, 10, 50, 359, 25]
        clear = [True, 1, 0, ""]
        early = [False, 4, 1, "city2_4m_f.p3d"]
        event = dict(arm="released", key="one", order=["route", clear, clear, []],
                     watch=[3, early, []], stop=["arrived", [5]], saved=0,
                     hits=[], finish=[2, 1.2, "arrived"], veto=[early, motion])
        cases = [event, dict(event, stop=["arrived", [4]]),
                 dict(event, order=["route", early, early, []]),
                 dict(event, hits=[[1, 0, "", "wall", "GEOM"]], saved=1)]
        with patch.object(turns, "events", return_value=cases), redirect_stdout(StringIO()):
            totals, counts, _ = turns.summary(None, None, None)
        self.assertEqual(totals["released"]["arrivals_without_positions"], 3)
        self.assertEqual(totals["released"]["admission"], 1)
        self.assertEqual(counts["both", "arrived"], 1)
        self.assertEqual(counts["both", "contact"], 1)

    def test_require_each_position(self):
        def pose(x):
            return [5, 1, [11, 12, x, 0, 4], [0, 0, 0]]

        clear = [True, 5, 1, "", [pose(1)[2]]]
        rows = [
            ("ENDS", ["end", 1]),
            ("ENDS", ["admission", 1, "straight", clear, clear, []]),
            ("ENDS", ["watch", 1, 1, [], []]),
            ("ENDS", ["finish", 1, 1, 1, "arrived"]),
            ("STEP", ["path", 1, 0, pose(0), 1, False, True]),
            ("STEP", ["vertex", 1, 0, pose(1)[2]]),
            ("STEP", ["watch", 1, 1, clear, pose(1), True]),
            ("STEP", ["move", 1, 0, pose(1)]),
        ]
        with patch.object(turns, "tagged", return_value=rows), redirect_stdout(StringIO()):
            turns.verify_steps(Path("example.rpt"))
            rows.pop()
            with self.assertRaisesRegex(ValueError, "missing move"):
                turns.verify_steps(Path("example.rpt"))


class RequestedFacing(unittest.TestCase):
    def test_hit_on_arrival(self):
        from collections import defaultdict
        import walls
        records = defaultdict(list, {
            "settings": [["settings", True, True, True, True]] * 2,
            "begin": [["begin", 3, 3]], "end": [["end", 153, 1]],
            "clock": [["clock", 900, [30, 50, 10, 10]]],
            "hold": [["hold", 1, 5, 27.61, "a"]], "release": [["release", 1, 32]],
            "hit": [["hit", 5, 27.61, 1, "a"]] * 2,
            "run": [["run", "a", 5, "hit", "other", True]],
            "end run": [["end run", "a", True, 0]],
        })
        action = {"open": {"time": 21, "trigger": "hit", "soldier": "u", "state": {"distance": 6}},
                  "legs": [{"method": "doMove"}],
                  "close": {"time": 27.63, "body": {"near05": .22}, "left": .86,
                            "result": "arrived", "reason": "holding"}}
        fight = walls.Fight("velocity", {})
        walls.sample(fight, records, {"a": action}, {"u": 5})
        self.assertEqual(fight.count["all"]["hold hits"], 2)
        self.assertEqual(fight.count["all"]["way hits"], 0)
        records["hold"][0][-1] = ""
        with self.assertRaisesRegex(ValueError, "two activities"):
            walls.sample(walls.Fight("turn", {}), records, {"a": action}, {"u": 5})

    def test_widen_only_at_a_bend(self):
        from requested import risks
        p = [0, 0, [56, 78, 1, 0, 0], [0, 3.93, 0], 0, 0, [56, 78, 1, 5, 0]]
        self.assertEqual(risks(p, 1, True, [False, True]), (True, False))
        p[6] = [56, 78, 8, 0, 0]
        self.assertEqual(risks(p, 1, True, [False, True]), (True, True))
        self.assertEqual(risks(p, -1, False, [False, True]), (False, False))

    def test_paired_guards(self):
        for arm in run.STRIDE_ARMS:
            mission = run.fight("Sofia", 3, arm).decode()
            for switch in ("bcombat_dev_body", "bcombat_dev_cover", "bcombat_hop_house_ends"):
                self.assertIn(switch + " = true;", mission)
            self.assertIn("bcombat_hop_stride_check = " + str(arm == "turn").lower(), mission)

    def test_brake_and_settle_are_separate(self):
        from collections import defaultdict
        from ends import count_hops
        from places import Fight
        data = defaultdict(list, {
            "flags": [[True] * 5] * 2, "end": [[1]],
            "start": [[1, "a", "", True]], "brake": [[1, "blocked", True, 12.3]],
            "finish": [[1, 9, 6.2, "order"]],
            "cost": [[[200, 0, False, "turn"], 1], [[1000, 0, True, "stride"], 2]],
        })
        f = Fight("turn", {})
        count_hops(f, [], data)
        self.assertEqual(f.count["drove"]["braked blocked"], 1)
        self.assertEqual(f.count["drove"]["blocked"], 0)
        self.assertEqual(f.cost["turn"], [.2])
        self.assertEqual(f.cost["stride"], [1, 1])
        with self.assertRaisesRegex(ValueError, "wrong comparison"):
            count_hops(Fight("velocity", {}), [], data)

    def test_step_before_braking(self):
        from requested import lead
        self.assertEqual(lead([1], [4], [[1], [4]]), "step")
        self.assertEqual(lead([1], [4], [[1], [5]]), "same step")
        self.assertEqual(lead([4], [4], [[4]]), "same frame")
        self.assertEqual(lead([1], [], [[1]]), "open")
        self.assertEqual(lead(None, [4], [[1]]), "clear")

    def test_step_observer(self):
        from route_probe import stride_observer
        script = stride_observer(steps=True).decode()
        self.assertEqual(script.count('call ST_request; _unit setVectorDir'), 1)
        self.assertIn('bcombat_fnc_hop_steer = ST_original;', script)
        self.assertNotIn(b'call ST_request', stride_observer())
        self.assertIn("bcombat_hop_house_ends = true;", run.fight("Sofia", 1, "surface").decode())


if __name__ == "__main__":
    unittest.main()
