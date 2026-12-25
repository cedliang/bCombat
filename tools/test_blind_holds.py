#!/usr/bin/env python3
"""Offline tests of tools/blind_holds.py: a log written by hand with known holds.

    python3 tools/test_blind_holds.py
"""

from __future__ import annotations

import json
import re
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

import blind_holds as bh  # noqa: E402
import voluntary_looks as vl  # noqa: E402

SOURCE = (TOOLS_DIR.parent / "addons/main/lib/action.sqf").read_text(encoding="utf-8")


def fields(kind: str) -> list:
    """The field names as the mod writes them, so that the reader and the mod cannot drift apart."""
    start = SOURCE.index(f'["{kind}", ["machine"')
    depth = 0
    for at in range(start, len(SOURCE)):
        depth += {"[": 1, "]": -1}.get(SOURCE[at], 0)
        if depth == 0:
            return json.loads(re.sub(r"\s+", " ", SOURCE[start:at + 1]))
    raise AssertionError(kind)


def look(at, soldier, moment="", *, view=-1, own=-1, squad=3.0, seen=3.0, refused=("no enemy near",), rise=True, edge=0, sight=0, waypointless=1):
    poses = [["Up", 3, 1]] if rise else []
    return ["HOLD", 2, at, soldier, moment, ["incoming fire", 0, waypointless, 0, 1, 20, 0], ["Middle", 0, 60, 60, "STOP", "", view],
            ["", -1, -1, "2:9", own, squad, squad - 1, seen, 0.03, 1, 70], [squad, 1, int(sight > 0), int(rise and not sight), int(edge > 0)], [sight, 0], [list(refused), poses, poses], [["no halt"], edge, 0]]


def tried(at, soldier, winner, actual, release=""):
    return ["HTRY", 2, at, soldier, "2:9", release, 3, "personal", [["continue", 0], ["Up", 7]], winner, actual]


def log(lines, level=2, label="fight_w"):
    body = [["DEF", 1, 2, level, label, 0, [5, 20, 50], 10],
            *(["FLD", 2, *fields(kind)] for kind in ("HOLD", "HTRY", "PEEK")),
            ["FLD", 2, "END", ["machine", "time", "opened", "closed"]], *lines, ["END", 2, 150, 0, 0]]
    return [f"12:00:00 [BC_ACT] {json.dumps(line, separators=(',', ':'))}\n" for line in body]


class BlindHoldTests(unittest.TestCase):
    def read(self, lines, **options):
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "x.rpt"
            path.write_text("".join(log(lines, **options)), encoding="utf-8")
            return bh.load([path])

    def test_looks_become_holds(self):
        holds = self.read([
            look(3, "2:1"), look(6, "2:1"), look(6, "2:2", view=0.2), look(9, "2:1", "threat lost"), look(9, "2:1", "threat lost"),
            look(12, "2:1"), look(40, "2:1"), look(43, "2:2", "squad moving")])
        self.assertEqual([(h.looks[0]["soldier"], len(h.looks), h.ending) for h in holds],
                         [("2:1", 3, "threat lost"), ("2:1", 1, ""), ("2:2", 1, ""), ("2:2", 1, "squad moving"), ("2:1", 1, "")])
        self.assertEqual({h.scene for h in holds}, {"fight"})

    def test_an_ending_put_off_by_a_choice_keeps_the_hold(self):
        holds = self.read([look(3, "2:1", "threat lost"), tried(3, "2:1", "Up", "fire", "threat lost"), look(6, "2:1", "threat lost")])
        self.assertEqual([(len(h.looks), h.ending, len(h.tries)) for h in holds], [(2, "threat lost", 1)])
        self.assertEqual(holds[0].looks[0]["put off"], "threat lost")
        stood = self.read([look(3, "2:1", "threat lost"), tried(3, "2:1", "resume", "resume", "threat lost"), look(6, "2:1")])
        self.assertEqual([(len(h.looks), h.ending) for h in stood], [(1, "threat lost"), (1, "")])

    def test_the_counts(self):
        text = bh.report(self.read([
            look(3, "2:1", view=0.5),
            look(6, "2:1", refused=("no enemy near", "not his own sight")),
            look(9, "2:1", "threat lost", refused=("no enemy near", "shot at lately"), waypointless=0),
            look(9, "2:2", refused=("ordered",), seen=-1), look(12, "2:2", rise=False, edge=1.5), look(15, "2:2", sight=1)]))
        self.assertIn("## fight: 1 missions, 2 holds, 6 looks", text)
        self.assertIn("Blind looks: 5 (83%). Holds blind at every look: 1 (50%)", text)
        self.assertIn("On a route (a waypoint not reached): 1 (20%)", text)
        self.assertIn("by: rise 3 (60%), edge 1 (20%), edge+rise 0 (0%), neither 0 (0%)", text)
        rise = text[text.index("A rise would show him one of those enemies' places in 3 looks"):]
        self.assertIn("  - no enemy near: 2 (67%)\n  - ordered: 1 (33%)", rise)
        self.assertIn("Refused by what he himself knows and by nothing else: 1 (33%)", rise)
        self.assertIn("Refused by rules that pass in seconds, or by those and what he knows: 1 (33%)", rise)
        self.assertIn("Refused by a rule that stands: 1 (33%)", rise)
        self.assertIn("shown an enemy's place: 2 (100%), 2.0 a mission. With no rule but his own knowledge against it: 1 (50%), 1.0 a mission", text)
        self.assertIn('Blind looks that end the hold as "threat lost": 1', text)
        self.assertIn("in 6 (100%) of looks", text)

    def test_voluntary_looks(self):
        def peek(report, distance, order, first, rounds):
            return ["PEEK", 2, 30, "2:5", "blind", report, "Up", distance, 9, [0.5, 1.5, 2, "na", order, first], rounds, "na", "time", [1, 1, 0.5, 0, 0, 0]]
        lines = [look(20, "2:5"), peek(3, 70, 2.5, 4.5, 6), peek(3, 70, "na", "na", 0), peek(-1, 30, 2, "na", 0)]
        self.assertEqual(1, len(self.read(lines)))
        with tempfile.TemporaryDirectory() as folder:
            path = Path(folder) / "x.rpt"
            path.write_text("".join(log(lines, level=1)), encoding="utf-8")
            looks, logs = vl.load([path])
        self.assertEqual(({"all": 1}, 3), (dict(logs), len(looks["all"])))
        rows = dict(vl.rows([entry for entry in looks["all"] if entry["report"] >= 0], 1))
        self.assertEqual(["2, 2.0 a mission", "1 (50%)", "1 (50%)", "3.00", "1.0 (1)", "3.0 (1)"],
                         [rows[name] for name in ("looks", "target order", "up and no target order", "rounds a look", "up to target order, s", "up to first round, s")])
        self.assertIn("## On a report, enemy beyond 50 m", vl.report(looks, logs))

    def test_level_one_has_no_looks(self):
        self.assertEqual(self.read([], level=1), [])
        self.assertIn("no looks at holds", bh.report([]))


if __name__ == "__main__":
    unittest.main()
