"""Offline clock, ownership, refusal, memory and isolation checks."""
from collections import defaultdict
import json
from pathlib import Path
import tempfile
import unittest

import read
import run
import keep
import look


def rows():
    flags = [True, True, True, [300, 120], 10, 180, 30, -1, True, True]
    yield ["start", 1, "Altis", [2, 22], [[], [], [], "w", 70, True]]
    yield ["flags", 1, *flags]
    yield ["sight", 65, 0, 1, 65, 0]
    yield ["begin", 70, 1, 0, "halt", "here", 1, 190, 3, True]
    yield ["lull", 80, 210, 79]
    yield ["near", 81.24, 0, .9, 10]
    yield ["near", 81.28, 0, .7, 10]
    for sec in range(210):
        t = 80.06 + sec
        held = sec < 170
        yield ["second", sec, t, t - 65, False, False, 1, 1, 0]
        yield ["man", sec, 0, t, int(held), 3 if held else -1, held, 1 if held else -1,
               "", "COMBAT", "STOP" if held else "", "PRONE", "Down", 0, "held", True, False, True, False,
               1, t - 65, False, [1, 1] if sec == 45 else [0, 0], 0, 90, "", ""]
        yield ["tk", sec, 0, 1, True, True, True, t - 65, 1.4, sec < 135, t - 65, 2, t - 65, True, False, 3]
        if sec == 45:
            yield ["angle", sec, 1, [1, 60, 2, True, True, True, "Middle", True, 0, 2, False]]
        for i in range(1, 8):
            yield ["absent", sec, i]
    yield ["cap", 190.05, 1, 310.04, "halt", 1]
    yield ["owner", 190.04, 0, "renewed", "halt", "none", "still halted in combat"]
    yield ["end", 250, 1, "squad moving", "", -1]
    yield ["snapshot", 290, 0, 0, True, "PRONE", "", 0, "COMBAT", 225, ""]
    yield ["after", 290, True, 289]
    yield ["moving", 291, 0]
    yield ["gone", 294, 0]
    yield ["ten", 300, 0, 0, "MOVE", "", "", 0, 7, True, ""]
    yield ["flags", 380, *flags]
    yield ["done", 380, 1680, 1, 22740, 85, .25, 379]


class Reader(unittest.TestCase):
    def read(self, events):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "input.rpt"
            meta = dict(ok=True, town="Kavala", slot=4, arm="on", variant="w")
            path.write_text(json.dumps(meta) + "\n" + "".join("[QS] " + json.dumps(r) + "\n" for r in events))
            return read.Fight(path)

    def test_clocks(self):
        fight = self.read(rows())
        self.assertEqual(fight.near, {1})
        self.assertEqual(fight.recent, 225)
        self.assertEqual(len(fight.samples), 210)
        self.assertEqual(list(fight.holds[1].due()), [(190, 190.05, "renewed")])
        self.assertEqual(next(fight.late())[1:4], (None, 1, 4))
        self.assertEqual(read.state(fight.samples[169, 0]), "hold")
        self.assertEqual(read.state(fight.samples[170, 0]), "idle")
        track, = fight.cohort()
        self.assertEqual(len(track), 210)
        self.assertEqual(next(t.sec for t in track if not t.ok), 135)

    def test_windows(self):
        f = self.read(rows())
        m = f.samples[45, 0]
        a = f.angles[45, 1]
        facts = read.opportunities(m, a)
        self.assertTrue(all(facts[k] for k in ("both", "centre", "rise", "lane", "newNamed", "within", "same")))
        for age, expected in ((29.99, False), (30, True), (179.99, True), (180, False), (-1, False)):
            self.assertEqual(read.opportunities(m._replace(age=age), a)["window"], expected)
        self.assertFalse(read.opportunities(m._replace(looking=True), a)["both"])
        self.assertFalse(read.opportunities(m, [a[0]._replace(visible=True)])["newNamed"])
        self.assertFalse(read.opportunities(m, [a[0]._replace(viaLane=1)])["named"])
        self.assertTrue(f.quiet_stop(m))
        self.assertFalse(f.quiet_stop(m._replace(quiet=9.99)))
        self.assertFalse(f.quiet_stop(m._replace(command="ATTACK")))
        self.assertFalse(f.quiet_stop(m._replace(spot=False)))

    def test_rejection_and_censoring(self):
        data = defaultdict(list)
        data["begin"] = [[1, 1, 0, "halt", "trip", 1, 121, 3, True], [8, 2, 1, "halt", "here", 2, 308, 3, False]]
        data["end"] = [[123, 1, "max hold reached", "no usable estimate", 122.98]]
        h = read.lives(data, 200)
        self.assertEqual(list(h[1].due()), [(121, 123, "no usable estimate")])
        self.assertEqual(list(h[2].due()), [])
        self.assertEqual(h[2].reason, "censored")

    def test_reject_incomplete_or_wrong(self):
        for k in ("flags", "second", "absent", "angle", "cap", "tk"):
            with self.subTest(k=k), self.assertRaises(ValueError):
                self.read([row for row in rows() if row[0] != k])
        with self.assertRaises(ValueError):
            self.read([*rows(), ["absent", 1, 1]])
        bad = list(rows())
        next(v for v in bad if v[0] == "snapshot")[3] = 1
        with self.assertRaises(ValueError):
            self.read(bad)

    def test_quiet_intersection(self):
        f = self.read(rows())
        f.holds[2] = read.Life(2, 2, 1, "halt", "here", 1, 122, 1, True, end=80)
        f.holds[3] = read.Life(290, 3, 1, "halt", "here", 1, 410, 2, True, end=380)
        self.assertEqual([h.hid for h in f.quiet_holds()], [1])
        f.data["sight"].append([240, 0, 1, 240, .1])
        self.assertFalse(list(f.cohort()))

    def test_personal_clock(self):
        data = list(rows())
        stamp = next(v for v in data if v[0] == "tk" and v[1] == 14)
        stamp[-4] = 1
        f = self.read(data)
        self.assertAlmostEqual(f.latest(94, 29), 29)
        self.assertAlmostEqual(f.latest(95, 30), 1.94)
        self.assertEqual(f.latest(95, .4), .4)
        self.assertEqual(len(list(f.follow())), 1)
        self.assertEqual(list(f.follow(strict=True)), [])

    def test_missing_undated_place(self):
        data = [v for v in rows() if v[0] != "sight" and not (v[0] == "tk" and v[1] >= 170)]
        for v in data:
            if v[0] == "tk":
                v[9], v[10] = True, -1
        f = self.read(data)
        track, = f.follow(dated=False)
        self.assertTrue(track[169].ok)
        self.assertIsNone(track[170])
        self.assertEqual(list(f.cohort()), [])

    def test_retained_after_refusal(self):
        data = defaultdict(list)
        data["begin"] = [[1, 1, 0, "halt", "trip", 1, 121, 3, True]]
        data["cap"] = [[122, 1, 242, "halt", 1]]
        data["owner"] = [[122, 0, "renewed", "halt", "none", "still halted in combat"]]
        data["review"] = [[120.86, 1, "eligible", "STOP", ""],
                          [241.86, 1, "moving", "ATTACK", "squad stopped"],
                          [260, 1, "no free hold", "ATTACK", "squad stopped"]]
        data["end"] = [[280, 1, "superseded", "no free hold", 279.98]]
        h = read.lives(data, 300)[1]
        self.assertEqual(h.deadline(121), 121)
        self.assertEqual(h.deadline(122), 242)
        self.assertEqual(list(h.due()), [(121, 122, "renewed"), (242, 280, "moving")])

    def test_return(self):
        f = self.read(rows())
        self.assertEqual(f.return_times(), (None, None, None, None))
        f.data["line"] = [[60, True, True], [291, False, True], [293, True, True]]
        f.data["shot"] = [[291, 8], [300, 4]]
        f.data["sight"] += [[296, 0, 1, 289, 0], [299, 0, 1, 298, 0]]
        f.data["hit"] = [[292, 0, "PRONE", True], [293, 1, "CROUCH", False], [323, 2, "STAND", True]]
        self.assertEqual(f.return_times(), (293, 291, 299, 300))
        self.assertEqual(f.hits(None), [])
        self.assertEqual(f.hits(293), [[293, 1, "CROUCH", False]])

    def test_private_functions(self):
        src = run.copies()
        self.assertIn("QS_corner_free", src)
        self.assertIn("QS_group_halt_state", src)
        self.assertNotIn("bcombat_fnc_opening_age", src)
        self.assertNotIn("setVariable", src)
        for name in ("angles.sqf", "observe.sqf"):
            code = (run.HERE / name).read_text()
            for word in ("setVariable", " reveal ", "doMove", "doStop", "bcombat_fnc_corner_offer", "bcombat_corner_frame"):
                self.assertNotIn(word, code)
        for town in run.town.ORIGINS:
            for slot in (1, 3, 4):
                a, b = [run.mission(town, slot, arm) for arm in (False, True)]
                self.assertEqual(a.replace(b"bcombat_halt_combat = false", b"bcombat_halt_combat = true"), b)
                a, b = [run.mission(town, slot, arm, True) for arm in (False, True)]
                self.assertIn(b"bcombat_halt_combat = true", a)
                self.assertIn(b"bcombat_halt_memory = true", a)
                self.assertEqual(a.replace(b"bcombat_halt_keep = false", b"bcombat_halt_keep = true"), b)

    def test_look_missions(self):
        for slot, quiet in ((1, 40), (4, run.QUIET_MARCH)):
            a, b = [run.mission("Sofia", slot, arm, False, quiet) for arm in (False, True)]
            self.assertIn(f"QS_quiet = {quiet};".encode(), a)
            self.assertIn(b"bcombat_halt_combat = true", a)
            for name in run.LOOKS:
                self.assertIn(f"{name} = false".encode(), a)
                a = a.replace(f"{name} = false".encode(), f"{name} = true".encode())
            self.assertEqual(a, b)

    def test_looks(self):
        f = self.read(rows())
        f.march = False
        f.data["rise"] = [[70, 0, "memory", 40, .5, "Middle", 1, 0, True, 3], [285, 0, "memory", 60, .8, "Up", 1, 1, True, 12],
                          [295, 2, "blind", 1, -1, "Middle", 2, 1, True, 0]]
        f.data["riseEnd"] = [[82, 0, False, 0], [297, 0, True, 1], [299, 2, False, 1]]
        f.data["lane"] = [[300, 3, "watch", 45, "lean", 3, 2, True, 20], [310, 4, "fight", -1, "step", 4, -1, False, -1]]
        f.data["laneEnd"] = [[305, 3, "watch", "nobody", 0], [312, 4, "fight", "burst", 3]]
        f.data["hit"] = [[286, 0, "STAND", True], [296, 2, "CROUCH", True], [298, 0, "STAND", True]]
        ls = look.looks(f)
        self.assertEqual([(x.uid, x.way, x.basis, x.found, x.hits, x.quiet) for x in ls],
                         [(0, "rise", "memory", True, 1, True), (2, "rise", "report", False, 1, False), (3, "lane", "memory", False, 0, False)])
        r = look.outcome(f)
        self.assertEqual([r[k] for k in ("memory", "found", "back", "backFound", "report", "follow")], [2, 1, 1, 0, 1, 1])
        self.assertEqual(r["held"], 170)
        self.assertEqual(look.interval([(1, 2), (2, 3), (7, 8)], sum, 50), "+3.00 [+3.00, +3.00]")

    def test_keep_comparison(self):
        f = self.read(rows())
        for t in (79, 80, 81, 290):
            f.data["owner"].append([t, 0, "pulsed", "halt", "setUnitCombatMode", "quiet halt"])
        self.assertEqual(keep.sample(f)["pulses"], 2)
        f.data["hit"] = [[300, 1, "CROUCH", True], [300, 1, "CROUCH", True]]
        f.data["death"] = [[300, 1], [310, 2], [312, 12]]
        f.data["fatal"] = [[300, 1, "PRONE", 0], [310, 2, "STAND", 0]]
        hits, deaths = keep.injuries(f, 290)
        self.assertEqual(len(hits), 2)
        self.assertEqual(deaths, [[300, 1, "CROUCH", True], [310, 2, "STAND", False]])
        self.assertEqual(keep.interval([(1, 2), (2, 3), (7, 8)], sum), "+3.00 [+3.00, +3.00]")


if __name__ == "__main__":
    unittest.main()
