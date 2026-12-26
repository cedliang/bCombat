"""A run can arrive without a hold. A soldier who never starts cannot stall en route."""
from collections import defaultdict
import unittest

import run
import walls


class WallPanel(unittest.TestCase):
    def test_arms(self):
        for arm in run.WALL_ARMS:
            text = run.fight("Sofia", 1, arm).decode()
            self.assertEqual("bcombat_cover_house_walls = true;" in text, arm.endswith("-on"))
            for flag in ("bcombat_dev_cover", "bcombat_dev_body"):
                self.assertEqual(flag + " = true;" in text, arm.startswith("dev-"))
            self.assertNotIn("bcombat_cover_corner_", text)

    def test_method(self):
        def method(*legs):
            return walls.method([{"method": leg} for leg in legs])
        self.assertEqual(method("direct hop", "moveTo", "moveTo"), "driven to native")
        self.assertEqual(method("doMove", "none", "direct hop"), "native to driven")
        self.assertEqual(method("taken over"), "no order")

    def test_runs(self):
        f = walls.Fight("regular-on", {})
        data = defaultdict(list, {
            "settings": [["settings", False, False, True, True]] * 2,
            "begin": [["begin", 3, 3]], "end": [["end", 153, 1]],
            "clock": [["clock", 900, [30, 50, 10, 10]]],
            "hold": [["hold", 1, 5, 100, ""]], "release": [["release", 1, 120]],
            "arrival": [["arrival", "a", False]],
            "hit": [["hit", 5, 108, 1, ""], ["hit", 5, 12, 0, "b"]],
            "solve": [["solve", "halt", 2, "veto"], ["solve", "halt", 3, "none"]],
        })
        moves = {}
        for ident, landed, started, longest in [("a", True, True, 0), ("b", False, True, 11),
                                                ("c", False, False, 14), ("d", False, True, 10)]:
            data["run"].append(["run", ident, 5, "hit", "wall", False])
            data["end run"].append(["end run", ident, True, longest])
            moves[ident] = {"open": {"time": 5, "trigger": "hit", "soldier": "u", "state": {"distance": 8}},
                            "legs": [{"method": "doMove"}],
                            "close": {"time": 15, "body": {"near05": 1 if started else "na"}, "left": 1,
                                      "result": "arrived" if landed else "called off",
                                      "reason": "nothing to return to" if landed else "timed out"}}
        walls.sample(f, data, moves, {"u": 5})
        self.assertEqual([f.count["all"][k] for k in ("choices", "starts", "arrived", "stalls")], [4, 3, 1, 1])
        self.assertEqual([f.count["all"][k] for k in ("hold seconds", "way hits", "hold hits")], [20, 1, 1])
        self.assertEqual(f.count["halt"]["search"], 1)
        self.assertEqual(f.count["halt"]["empty"], 1)
        self.assertEqual(f.count["wall"]["holds"], 0)


if __name__ == "__main__":
    unittest.main()
