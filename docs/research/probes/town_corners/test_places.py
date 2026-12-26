"""The measurement uses whole trips and hold identities, including changes between ticks."""
from collections import defaultdict
from math import sqrt
from statistics import stdev
import unittest

import places
import run


class Places(unittest.TestCase):
    def test_panel_only_changes_the_parts(self):
        for arm in run.PLACE_ARMS:
            scene = run.fight("Sofia", 1, arm, places=True)
            self.assertIn(b"bcombat_dev_body = true;", scene)
            self.assertIn(b"bcombat_dev_cover = true;", scene)
            for flag in (b"bcombat_cover_end_spots", b"bcombat_cover_corner_worth"):
                self.assertEqual(flag+b" = true;" in scene, arm in ("halt", "all"))
            self.assertEqual(b"bcombat_cover_corner_fire = true;" in scene, arm in ("fire", "all"))
            self.assertNotIn(b"TC_bodyPanel", scene)

    def test_older_observers_cannot_charge_the_corner_frame(self):
        old = run.passive_searches()
        self.assertIn(b"call TC_cover_eval_outdoor", old)
        self.assertNotIn(b"call bcombat_fnc_cover_eval_outdoor", old)
        for arm in ("all", "both"):
            scene = run.fight("Sofia", 1, arm)
            self.assertIn(b"bcombat_cover_corner_worth = false;", scene)
            self.assertIn(b"bcombat_cover_corner_fire = false;", scene)
            self.assertIn(b"bcombat_cover_end_spots = false;", scene)

    def test_durations(self):
        stages = [(1, "watch", "watch"), (2, "wait", "watch"), (3, "seat", "watch"),
                  (4, "hold", "watch"), (6, "look", "watch"), (7, "fire", "fight"),
                  (8, "away", ""), (9, "seat", "fight")]
        duration, states = places.series(stages, 0, 11)
        self.assertIn("lane", states)
        self.assertEqual(duration, 7)
        with self.assertRaises(ValueError):
            places.series(stages, 0, 8)

    def test_end_spot_and_hits(self):
        f = places.Fight("halt", {})
        d = defaultdict(list, {
            "start": [["start", 1, 1]], "end": [["end", 151, 2]],
            "settings": [["settings", True, True, True, True, False, 8, 5, .6, 2, False, True, True]]*2,
            "trip": [["trip", "move", 3, "halt", True, "watch", "hold"]],
            "way": [["way", "move", True, 4.1]],
            "hold": [["hold", 1, 3, 5, "move", "halt"], ["hold", 2, 3, 10, "", "incoming fire"]],
            "stage": [["stage", 1, 6, "watch", "watch"], ["stage", 1, 7, "seat", "watch"],
                      ["stage", 1, 7.5, "hold", "watch"], ["stage", 1, 8, "look", "watch"]],
            "action": [["action", "seat", 3, 1], ["action", "turn", 3, 1]],
            "release": [["release", 1, 9], ["release", 2, 13]],
            "hit": [["hit", 3, 4, 0, "move", True], ["hit", 3, 7, 1, "", True], ["hit", 3, 11, 2, "", False]],
            "solve": [["solve", 1, 3, "halt", 4.5, [[.4, ""], [2, "watch"]], True, "watch"]]
        })
        def action(trigger, reason, method):
            return dict(open=dict(soldier="u", trigger=trigger, time=1), legs=[dict(method=method)],
                        close=dict(time=5, result="arrived", reason=reason, body={"near05": 1}))
        actions = {"move": action("halt", "holding", "moveTo"), "seat": action("corner seat", "", "step"),
                   "turn": action("corner turn", "", "first round")}
        places.sample(f, d, actions, {"u": 3})
        for k in ("end", "halt"):
            c = f.count[k]
            self.assertEqual([c[x] for x in ("holds", "offered", "seated", "turned", "looks", "fired", "hits", "way hits")], [1]*8)
            self.assertEqual((c["seconds"], c["active"], c["metres"]), (4, 2, 4.1))
        self.assertEqual(f.count["under fire"]["hits"], 1)
        self.assertEqual(f.count["stay"]["hits"], 1)
        self.assertEqual(f.count["reactive"]["holds"], 0)
        self.assertEqual(f.cost["halt look"], [.4, 2])
        d["stage"] += [["stage", 1, 9, "over", ""], ["stage", 0, 9, "seat", "fight"]]
        with self.assertRaisesRegex(ValueError, "missing hold"):
            places.sample(places.Fight("halt", {}), d, actions, {"u": 3})
        actions["seat"]["close"].update(time=9, result="called off", reason="hold over")
        interrupted = places.Fight("halt", {})
        places.sample(interrupted, d, actions, {"u": 3})
        self.assertEqual(interrupted.checks["late seat"], 1)
        self.assertEqual(interrupted.count["halt"]["seated"], 0)
        d["solve"][0][5].append([.3, ""])
        with self.assertRaisesRegex(ValueError, "budget"):
            places.sample(places.Fight("halt", {}), d, actions, {"u": 3})

    def test_interval_preserves_pairs_and_zero_exposure(self):
        def fight(hits, seconds=100):
            f = places.Fight("", {})
            f.count["halt"].update(hits=hits, seconds=seconds)
            return f
        a = {k: fight(k+1) for k in range(12)}
        b = {k: fight(k) for k in reversed(range(12))}
        mid, low, high = places.paired_rate(a, b, "halt", "hits", "seconds")
        self.assertEqual((mid, low, high), (1, 1, 1))
        mid, low, high = places.paired_rate(a, b, "halt", "hits", "seconds", factor=1.5)
        self.assertAlmostEqual(mid, -1.75)
        self.assertAlmostEqual(high - mid, 2.201 * stdev(range(12)) / 2 / sqrt(12))
        a[0] = fight(0, 0)
        self.assertEqual(places.paired_rate(a, b, "halt", "hits", "seconds")[0], 1.5)


if __name__ == "__main__":
    unittest.main()
