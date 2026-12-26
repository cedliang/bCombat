#!/usr/bin/env python3
"""Unit tests for ground_map.py and the ground lines it reads. Run: python3 tools/test_ground_map.py"""
from __future__ import annotations

import argparse
import contextlib
import io
import json
import math
import os
import tempfile
import unittest
from pathlib import Path

import ground_map as gm
import run_conditions as conditions
import run_tests
import suite_history

LOG = """\
12:00:00 "[BCOMBAT_TEST] GROUND test_a 4:4"
12:00:01 [BCOMBAT_TEST] GROUND test_b 4:4 5:4
12:00:02 [BCOMBAT_TEST] GROUND test_attack_codex 12:4
12:00:03 [BCOMBAT_TEST] GROUND test_far 20:20
"""


def at(x, y, size=250):
    return (x, y, size)


class Reading(unittest.TestCase):
    def read(self, text):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "suite.rpt"
            path.write_text(text, encoding="utf-8")
            return gm.read_log(path)

    def test_old_format(self):
        ground, warnings = self.read(LOG)
        self.assertEqual(ground["test_b"], {at(1000, 1000), at(1250, 1000)})
        self.assertEqual(ground["test_a"], {at(1000, 1000)})
        self.assertEqual(warnings, [])

    def test_cell_size_from_the_log_and_lines_joined(self):
        ground, _ = self.read("x [BCOMBAT_TEST] GROUND test_a cell=25 40:40 41:40\n"
                              "x [BCOMBAT_TEST] GROUND test_a cell=25 42:40\n")
        self.assertEqual(ground["test_a"], {(1000, 1000, 25), (1025, 1000, 25), (1050, 1000, 25)})
        self.assertEqual(conditions.parse_ground_line("[BCOMBAT_TEST] GROUND test_a cell=25 40:40"),
                         ("test_a", ["40:40"]))

    def test_clipped_line_drops_its_last_cell(self):
        line = "[BCOMBAT_TEST] GROUND test_a " + "10:10 " * 160
        ground, warnings = self.read(line[:len("[BCOMBAT_TEST] GROUND test_a ") + 896] + " 30:3\n")
        self.assertNotIn(at(7500, 750), ground["test_a"])
        self.assertEqual(len(warnings), 1)

    def test_history_takes_the_newest_full_run_and_its_cell_size(self):
        rows = [{"run": "old", "time": 1, "test": "test_a", "ground": ["1:1"]},
                {"run": "new", "time": 2, "test": "test_a", "ground": ["40:40"], "ground_cell": 25},
                {"run": "one", "time": 3, "test": "test_a", "ground": ["9:9"], "filter": "a"}]
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "history.jsonl"
            path.write_text("".join(json.dumps(r) + "\n" for r in rows), encoding="utf-8")
            ground, run = gm.read_history(path)
        self.assertEqual((run, ground), ("new", {"test_a": {(1000, 1000, 25)}}))
        self.assertEqual(suite_history.coarse_cells(rows[1]), {(4, 4)})

    def test_history_reads_runs_from_any_host(self):
        here = os.uname().nodename
        rows = [{"run": "here", "time": 1, "host": here, "test": "test_a", "ground": ["1:1"]},
                {"run": "other", "time": 2, "host": f"{here}-other", "test": "test_a", "ground": ["4:4"]}]
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "history.jsonl"
            path.write_text("".join(json.dumps(r) + "\n" for r in rows), encoding="utf-8")
            self.assertEqual(gm.read_history(path), ({"test_a": {at(1000, 1000)}}, "other"))
            self.assertEqual(gm.read_history(path, run="here"), ({"test_a": {at(250, 250)}}, "here"))
            with contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(gm.main(["--history", str(path), "--check", "3000,6000"]), 0)
            with self.assertRaises(AttributeError):
                suite_history.load(path, argparse.Namespace(since=None, rev=None, run=None))

    def test_shared_ground_of_a_finer_grid_is_counted_in_250_m_cells(self):
        tests = [{"test": "test_a", "ground": ["4:4"]},
                 {"test": "test_b", "ground": ["40:40", "41:40"], "ground_cell": 25},
                 {"test": "test_c", "ground": ["200:200"], "ground_cell": 25}]
        conditions.mark_shared_ground(tests)
        self.assertEqual(tests[1]["ground_shared"], {"test_a": 1})
        self.assertNotIn("ground_shared", tests[2])


class Distances(unittest.TestCase):
    def test_range(self):
        self.assertEqual(gm.between({at(0, 0)}, {at(0, 0)})[:2], (0, math.hypot(250, 250)))
        self.assertEqual(gm.between({at(0, 0)}, {at(250, 0)})[:2], (0, math.hypot(500, 250)))
        self.assertEqual(gm.between({at(0, 0)}, {at(1000, 0)})[:2], (750, math.hypot(1250, 250)))
        self.assertEqual(gm.between({(0, 0, 25)}, {at(100, 0)})[:2], (75, math.hypot(350, 250)))
        self.assertIsNone(gm.between({at(0, 0)}, {at(5000, 0)}, beyond=750))

    def test_both_rules(self):
        ground = {"test_a": {(1000, 1000, 25)}, "test_b": {(1100, 1000, 25)},
                  "test_attack_codex": {(1600, 1000, 25)}, "test_far": {(5000, 5000, 25)}}
        wide = {"test_attack_codex": "needs ATTACK"}
        near = gm.breaches(ground, wide, 250, False)
        self.assertEqual([(a, b) for a, b, *_ in near], [("test_a", "test_b")])
        self.assertLess(near[0][3], 250)
        self.assertEqual({(a, b) for a, b, *_ in gm.breaches(ground, wide, 750, True)},
                         {("test_a", "test_attack_codex"), ("test_attack_codex", "test_b")})
        found = gm.nearest(ground, "test_a")
        self.assertEqual((found[0], found[1]), ("test_b", 75))

    def test_coarse_cells_only_may_break(self):
        rows = gm.breaches({"test_a": {at(0, 0)}, "test_b": {at(0, 0)}}, {}, 250, False)
        self.assertGreater(rows[0][3], 250)


class Free(unittest.TestCase):
    def test_empty_map(self):
        grid = gm.margins({}, {}, 50)
        found = gm.pick(gm.candidates(grid, 50), 4, 350)
        self.assertEqual(len(found), 4)
        for i, (margin, x, y) in enumerate(found):
            self.assertEqual(margin, gm.CAP)
            self.assertTrue(gm.MAP_MIN + 50 <= x <= gm.MAP_MAX - 50 and gm.MAP_MIN + 50 <= y <= gm.MAP_MAX - 50)
            for _, a, b in found[:i]:
                self.assertGreaterEqual(math.hypot(x - a, y - b), 350)

    def test_nearly_full_map(self):
        # Tests everywhere but one hole in the north-east, and one of them needs 750 m.
        ground = {f"test_{x}_{y}": {at(x * 250, y * 250)} for x in range(1, 32) for y in range(1, 32)
                  if not (x >= 29 and y >= 29)}
        need = {name: 250 for name in ground}
        chosen = gm.pick(gm.candidates(gm.margins(ground, need, 50), 50), 3, 350)
        self.assertTrue(1 <= len(chosen) < 3, chosen)
        for margin, x, y in chosen:
            self.assertGreaterEqual(min(gm.least((x, y, 0), c) for cells in ground.values() for c in cells), 300)
        wide = {name: "" for name in ground}
        none = "\n".join(gm.free_report(ground, wide, 3, 50, 250, 750, False))
        self.assertIn("0 of 3 places found", none)
        self.assertIn("short", none)


class Check(unittest.TestCase):
    ground = {"test_a": {at(1000, 1000)}, "test_attack_codex": {at(4000, 1000)}}
    wide = {"test_attack_codex": ""}

    def test_rules(self):
        self.assertEqual(gm.check(self.ground, self.wide, [(2000, 3000)], 50, False), [])
        self.assertEqual(gm.check(self.ground, self.wide, [(1550, 1100)], 50, False), [])
        self.assertIn("cannot be ruled out", gm.check(self.ground, self.wide, [(1500, 1100)], 50, False)[0])
        self.assertIn("needs 750", gm.check(self.ground, self.wide, [(3400, 1100)], 50, False)[0])
        self.assertIn("needs 750", gm.check(self.ground, self.wide, [(1900, 1100)], 50, True)[0])
        self.assertIn("outside", gm.check(self.ground, self.wide, [(320, 5000)], 50, False)[0])

    def test_exit_status(self):
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "suite.rpt"
            path.write_text(LOG, encoding="utf-8")
            with contextlib.redirect_stdout(io.StringIO()):
                self.assertEqual(gm.main(["--log", str(path), "--check", "3000,6000"]), 0)
                self.assertEqual(gm.main(["--log", str(path), "--check", "1100,1100"]), 1)
                self.assertEqual(gm.main(["--log", str(path), "--check", "1100,1900", "--test", "test_a"]), 0)
                self.assertEqual(gm.main(["--log", str(path)]), 0)
            path.write_text("", encoding="utf-8")
            with contextlib.redirect_stderr(io.StringIO()):
                self.assertEqual(gm.main(["--log", str(path), "--check", "3000,6000"]), 2)


class Harness(unittest.TestCase):
    def test_listed_tests_are_registered(self):
        self.assertEqual(sorted(set(gm.load_wide()) - set(gm.registered())), [])

    def test_manifest(self):
        self.assertEqual(run_tests.render_test_manifest(["test_a"]), b'["test_a"]\n')
        self.assertEqual(run_tests.render_test_manifest(["test_a"], ground_cell=25),
                         b'BCT_groundCellAsked = 25;\n["test_a"]\n')


if __name__ == "__main__":
    unittest.main()
