"""Trip classifications, observation and paired route accounting."""
from collections import defaultdict
import unittest

from places import Fight
from route_probe import instrument
from routes import Trip, direction, failure_rows, measure
from run import HERE, ROUTE_ARMS, fight


def trip(reason, started=True, used=False):
    log = defaultdict(list)
    log["finish"] = [[[7, 7, 4, 1, 0, 0, 0, 0, 0], 1, 12, 1, 3, [11, 0, 0, 4, 0, "STOP", False],
                      [10, 2, 1, 4, 1, "MOVE", False], 1, False, False, 10]]
    log["short"] = [[1, [False, True]], [1, [False, False]]]
    log["bypass"] = [[0.2, 0], [1, 4]]
    if used:
        log["used"] = [[4]]
    a = {"open": {"id": "action", "time": 3},
         "close": {"time": 10, "body": {"near05": 2 if started else "na"},
                   "result": reason, "reason": ""}, "legs": [{"method": "direct hop", "note": "route", "time": 4}]}
    return Trip("wall", "blocked", "driven", a, log)


class RoutePanel(unittest.TestCase):
    def test_injection(self):
        for arm in ROUTE_ARMS:
            start = fight("Sofia", 1, arm).decode()
            for switch in ("bcombat_dev_body", "bcombat_dev_cover"):
                self.assertIn(switch + (" = false;" if arm == "observe" else " = true;"), start)
            if arm != "observe":
                self.assertIn("bcombat_route_bypass = " + str(arm == "after").lower() + ";", start)
            out = instrument((HERE / "walls.sqf").read_bytes(), arm == "observe")
            self.assertEqual(b"WR_corner = {" in out, arm == "observe")
            self.assertIn(b"call WR_install", out)
            self.assertIn(b"call WR_restore", out)

    def test_expiry_and_empty_plan(self):
        t = trip("timed out")
        t.log["probe"] = [[1, "route", "obstacle", [0, 0, 6, 6, 24, 0]]]
        t.log["answer"] = [[1, .2, "long way round", 0, 8, 0, 0, 0]]
        self.assertFalse(t.route_refused)
        self.assertEqual(direction(t), "closing")
        row, = failure_rows("observe", {("Sofia", 1): [t, trip("arrived")]})
        self.assertEqual((row["route"], row["sample"], row["ways"]), ("long way round", "limit", 0))
        t.log["probe"].append([2, "route", "obstacle", [0]*6])
        self.assertTrue(t.route_refused)
        t.finish[6] = []
        self.assertEqual(direction(t), "still")

    def test_clock_rounding(self):
        f = Fight("after", {})
        f.count["all"].update(ordered=1, starts=1, arrived=1)
        t = trip("arrived")
        t.action["close"]["body"]["near05"] = 7.01
        measure(f, [t])
        self.assertEqual(f.count["trips"]["arrival seconds"], 0)
        t.action["close"]["body"]["near05"] = 8
        with self.assertRaisesRegex(ValueError, "before progress"):
            measure(f, [t])

    def test_attempts_are_not_starts(self):
        f = Fight("after", {})
        f.count["all"].update(ordered=3, starts=2, arrived=1)
        measure(f, [trip("arrived", used=True), trip("timed out"), trip("called off", started=False)])
        c = f.count["blocked"]
        self.assertEqual((c["checked"], c["repairs"], c["took"]), (6, 3, 1))
        self.assertEqual((c["starts"], c["arrived"], c["arrival seconds"]), (2, 1, 5))
        self.assertEqual((c["sampled"], c["exposed"]), (2, 8))
        self.assertEqual((c["from order"], c["goal inside"], c["ends free"]), (6, 3, 3))
        self.assertEqual(f.count["ran"]["arrived"], 1)
        self.assertEqual(f.checks["bends", 2, "arrived"], 1)
        t = trip("arrived", used=True)
        del t.log["bypass"]
        with self.assertRaisesRegex(ValueError, "without a recorded detour"):
            measure(f, [t])


if __name__ == "__main__":
    unittest.main()
