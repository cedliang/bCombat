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


if __name__ == "__main__":
    unittest.main()
