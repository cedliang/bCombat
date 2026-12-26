"""A missing surface return alone must never count as clearance."""
import unittest
from collections import defaultdict
from pathlib import Path
from unittest.mock import patch

from ends import Observation, count_hops, family
from places import Fight
import run
import walls


class EndProbe(unittest.TestCase):
    def test_arm(self):
        for arm in run.END_ARMS:
            mission = run.fight("Sofia", 3, arm).decode()
            for switch in ("bcombat_dev_body", "bcombat_dev_cover", "bcombat_route_bypass"):
                self.assertIn(switch + " = true;", mission)
            self.assertIn("bcombat_hop_house_ends = " + str(arm == "surface").lower(), mission)

    def test_delivery_and_brake(self):
        f = Fight("surface", {})
        data = defaultdict(list, {
            "flags": [[True]*4]*2, "end": [[2]],
            "start": [[1, "a", "obstacle", True], [2, "a", "", False]],
            "finish": [[1, 3, 2, "blocked"], [2, 7, 4, "arrived"]],
            "cost": [[[500, 0, True], 2], [[10000, 1, False], 1]],
            "hit": [[1, 5, "", "pole", "GEOM"], [1, 5, "", "pole", "VIEW"]],
        })
        count_hops(f, [], data)
        c = f.count["drove"]
        self.assertEqual((c["samples"], c["added"], c["added arrived"], c["contacts"]), (10, 1, 0, 1))
        self.assertEqual(f.cost["check"], [.5, .5])
        self.assertEqual(c["solid or plane"], 1)
        data["finish"].pop()
        with self.assertRaisesRegex(ValueError, "missing brake"):
            count_hops(f, [], data)

    def test_hold_review_after_observation(self):
        lines = ['[BC_ACT] ["END",2,153,1,1]', '[BC_ACT] ["HTRY",2,153.02]',
                 '[BC_ACT] ["HOLD",2,153.02]', '[BC_ACT] ["HOLD",2,156]']
        with patch.object(walls.action_records, "parse_lines", return_value={"stretches": [1]}) as parse:
            walls.actions(lines, Path("test.rpt"), "surface")
            self.assertEqual(parse.call_args.args[0], [lines[0], lines[-1]])
            walls.actions(lines, Path("test.rpt"), "before")
            self.assertEqual(parse.call_args.args[0], lines)

    def test_end_snapshot_after_a_real_arrival(self):
        hold = '[WALL] ["hold",12,3,151.98,"2:1"]'
        arrival = '[BC_ACT] ["CLOSE","2:1",151.98,"arrived","holding",[0,2],1.1,"",0]'
        stale = '[BC_ACT] ["CLOSE","2:1",152,"open at end","",[0,2],1.1,"",0]'
        end = '[BC_ACT] ["END",2,152,1,2]'
        with patch.object(walls.action_records, "parse_lines", return_value={"stretches": [1]}) as parse:
            walls.actions([hold, arrival, stale, end], Path("test.rpt"), "surface")
            self.assertEqual(parse.call_args.args[0], [hold, arrival, '[BC_ACT] ["END", 2, 152, 1, 1]'])
            walls.actions([arrival, stale, end], Path("test.rpt"), "surface")
            self.assertEqual(parse.call_args.args[0], [arrival, stale, end])
            with self.assertRaisesRegex(ValueError, "unexplained"):
                walls.actions([hold, arrival, stale, '[BC_ACT] ["END",2,152,1,1]'], Path("test.rpt"), "surface")

    def test_negative_control(self):
        o = Observation("start", "house", "", True, [5, 7, 4], 1, [], [True, True], 0, False, 0,
                        [[0, 0]]*3, [1, 99, 1])
        self.assertEqual(o.verdict, "uncertain")
        o.near[1] = 1
        self.assertEqual(o.verdict, "free")
        o.name = "Land_CncWall4_F"
        self.assertEqual(o.verdict, "uncertain")
        o.cross[2] = [1, 0]
        self.assertEqual(o.verdict, "tight")
        self.assertEqual(family("", "net_fence.p3d", False), "fence")


if __name__ == "__main__":
    unittest.main()
