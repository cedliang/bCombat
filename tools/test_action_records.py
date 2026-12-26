#!/usr/bin/env python3
"""Offline tests of tools/action_records.py: a hand-written log with known counts, one broken log for each refusal,
a log without records, and an A/B run directory.

    python3 tools/test_action_records.py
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

import action_records as ar  # noqa: E402
from test_teamfight_tools import make_synthetic_ab_run  # noqa: E402

# As lib/action.sqf writes them after each DEF.
HEADER = [
    ["ACT", 2, "cover run", "move", ["incoming fire", "hit", "request", "reconsider"], "arrived", 3],
    ["ACT", 2, "halt cover", "move", ["halt"], "arrived", 3],
    ["FLD", 2, "WIN", ["machine", "from", "to", "squad", "entries"],
     ["action", "trigger", "answer", "winner", "count", "marginSum", "marginBuckets"]],
    ["FLD", 2, "OPEN", ["id", "time", "soldier", "action", "trigger", "score", "runner", "runnerScore", "state"],
     ["stance", "speed", "bearingMotion", "bearingFacing", "distance", "animation", "damage", "legDamage"]],
    ["FLD", 2, "LEG", ["id", "time", "number", "method", "left", "note"]],
    ["FLD", 2, "CLOSE", ["id", "time", "result", "reason", "body", "left", "replacedBy", "hits"],
     ["any05", "near05", "near2", "slowBefore", "slowAfter"]],
    ["FLD", 2, "EFF", ["id", "after", "protectedLanding", "protectedAfter", "lastRound"]],
    ["FLD", 2, "END", ["machine", "time", "opened", "closed"]],
]


def run(ident, at, result, reason, *, legs=(("direct hop", 0.04),), half=0.6, two=1.3, took=4.0, hits=0, speed=0.0,
        trigger="incoming fire", action="cover run", eff=(1, 1, "na"), score=62.4):
    """The lines of one action. `legs` are (method, seconds after the request)."""
    lines = [["OPEN", ident, at, "2:300", action, trigger, score, "stay", 48.1,
              ["CROUCH", speed, "na", -85, 8.1, "amovpknlmstpsraswrfldnon", 0.1, 0]]]
    for number, (method, after) in enumerate(legs, 1):
        lines.append(["LEG", ident, at + after, number, method, 8.1, ""])
    lines.append(["CLOSE", ident, at + took, result, reason, [half, half, two, 0.3, 0.1], 0.8, "", hits])
    if result == "arrived" and eff is not None:
        lines.append(["EFF", ident, 3.0, *eff])
    return lines


def stretch(label, body, *, machine=2, version=1, end=True, opened=None, closed=None):
    lines = [["DEF", version, machine, 1, label, 40.0, [5, 20, 50], 10], *([line[0], machine, *line[2:]] for line in HEADER), *body]
    if end:
        count = sum(1 for line in body if line[0] == "OPEN")
        lines.append(["END", machine, 200.0, count if opened is None else opened, count if closed is None else closed])
    return [f'12:00:00 [BC_ACT] {json.dumps(line, separators=(",", ":"))}' for line in lines]


# One fight: 3 offers of which 2 won, 9 gates closed, and a halt cover nobody compared.
FIGHT = [
    ["WIN", 2, 40, 50, "2:12", [["cover run", "incoming fire", "won", "", 2, 31.5, [0, 1, 1, 0]],
                                ["cover run", "incoming fire", "lost", "stay", 1, 22.0, [0, 0, 1, 0]],
                                ["cover run", "incoming fire", "not looked", "throttled", 9, 0, [0, 0, 0, 0]]]],
    *run("2:1", 41.2, "arrived", "holding", legs=(("direct hop", 0.04), ("doMove", 1.7)), half=0.6, two=1.3, took=3.0, hits=1),
    *run("2:2", 44.0, "called off", "timed out", legs=(("doMove", 0.1),), half=2.0, two="na", took=10.0, speed=3.0),
    *run("2:3", 50.0, "refused", "place reserved", legs=(), half="na", two="na", took=0.0),
    *run("2:4", 60.0, "arrived", "nothing to return to", trigger="halt", action="halt cover", score="na", eff=("na", "na", "na"), took=5.0),
]


class ReaderTests(unittest.TestCase):
    def figures(self, lines, label="fight", split="none"):
        return ar.mission_figures(ar.parse_lines(lines), label, split)

    def test_known_counts(self):
        figures = self.figures(stretch("fight", FIGHT))
        cover = figures[("cover run", "incoming fire", "")]
        expected = {"not looked": 9, "offered": 3, "chosen": 3, "admitted": 2, "started": 2, "two": 1, "arrived": 1, "held": 1,
                    "effective own": 1, "hits": 1, "runs hit": 1, "hits to hold": 1}
        self.assertEqual({k: cover[k] for k in expected}, expected)
        self.assertEqual(cover["results"], {"arrived": 1, "called off": 1, "refused": 1})
        self.assertEqual(cover["reasons"]["called off"], {"timed out": 1})
        self.assertEqual(cover["detail"]["lost to"], {"stay": 1})
        self.assertEqual(cover["margins"], [0, 0, 1, 0])
        # Request to the first order, to 0.5 m and 2 m nearer, and to the hold.
        self.assertAlmostEqual(cover["t order"], 0.07)
        self.assertAlmostEqual(cover["t half"], 1.3)
        self.assertAlmostEqual(cover["t two"], 1.3)
        self.assertAlmostEqual(cover["t hold"], 3.0)
        self.assertEqual(cover["half in 1"], 0.5)
        halt = figures[("halt cover", "halt", "")]
        self.assertEqual((halt["chosen"], halt["arrived"], halt["held"], halt["judged"], halt["compared"]), (1, 1, 0, 0, False))

    def test_table_says_what_was_not_recorded(self):
        with tempfile.TemporaryDirectory() as tmp:
            log = Path(tmp) / "suite.rpt"
            log.write_text("\n".join(stretch("fight", FIGHT)) + "\n", encoding="utf-8")
            empty = Path(tmp) / "old.rpt"
            empty.write_text('12:00:00 "[BCOMBAT_TEST] SUITE_START"\n', encoding="utf-8")
            text = ar.report([log, empty])
        self.assertIn("cover run · incoming fire", text)
        self.assertRegex(text, r"request to 2 m nearer, median s\s+1\.30 \(50 % got there\)")
        self.assertRegex(text, r"request to the hold, median s\s+3\.00 \(50 % got there\)")
        self.assertRegex(text, r"hits between request and hold, a held run\s+1\.000")
        self.assertIn("suite.rpt, ended (a mission): arrived 1.0, called off 1.0, refused 1.0", text)
        self.assertIn("suite.rpt, refused: place reserved 1.0", text)
        # A halt cover has no comparison: its offers are not recorded, and never 0.
        halt = text[text.index("halt cover · halt"):]
        self.assertNotIn("offered", halt.split("```")[0])
        self.assertIn("old.rpt: not recorded in 1 of 1 mission(s) (no records in the log)", text)

    def test_split_by_motion_at_the_request(self):
        figures = self.figures(stretch("fight", FIGHT), split="moving")
        self.assertEqual(figures[("cover run", "incoming fire", "moving at the request")]["chosen"], 1)
        standing = figures[("cover run", "incoming fire", "standing at the request")]
        self.assertEqual(standing["chosen"], 2)
        # Offers belong to the squad's decision, not to a run: a split table has none.
        self.assertEqual({f["compared"] for f in figures.values()}, {False})

    def test_two_machines_in_one_log(self):
        # The lines of a server and a Headless Client alternate in the captured stream, headers included.
        client = [line.replace('"2:', '"4:') for line in stretch("fight", run("2:9", 70.0, "arrived", "holding"), machine=4)]
        mixed = [line for pair in zip(stretch("fight", FIGHT), client + [""] * 50) for line in pair if line]
        cover = self.figures(mixed)[("cover run", "incoming fire", "")]
        self.assertEqual((cover["chosen"], cover["arrived"]), (4, 2))

    def test_opened_while_the_flush_ran(self):
        # From a real log: opened 0.08 s before the END and closed 0.08 s after it, when the soldier was deleted.
        opened, order, close = run("2:9", 199.92, "called off", "soldier deleted", legs=(("doMove", 0.03),),
                                   half="na", two="na", took=0.16)
        [ending] = [line for line in stretch("fight", [close])[-2:-1]]
        body = FIGHT + [opened, order]
        lines = stretch("fight", body, closed=4) + [ending]
        for after in ([], stretch("next", FIGHT)):  # the ending may also come after the next stretch has begun
            with self.subTest(next_stretch=bool(after)):
                log = (lines[:-1] + after[:20] + [ending] + after[20:]) if after else lines
                cover = self.figures(log)[("cover run", "incoming fire", "")]
                self.assertEqual((cover["chosen"], cover["admitted"], cover["started"]), (4, 3, 2))
                self.assertEqual(cover["results"]["open at end"], 1)
        # Chosen after the END, before the level went to 0: no stretch counts it.
        cover = self.figures(stretch("fight", FIGHT) + stretch("fight", run("2:9", 200.04, "refused", "", legs=()))[-3:-1])
        self.assertEqual(cover[("cover run", "incoming fire", "")]["chosen"], 3)

    def test_an_unfinished_action_is_still_refused(self):
        opened = run("2:9", 199.92, "called off", "", legs=())[0]
        early = run("2:9", 190.0, "called off", "", legs=())[0]
        for name, lines in {
            "the machine says that it closed it": stretch("fight", FIGHT + [opened]),
            "opened long before the end": stretch("fight", FIGHT + [early], closed=4),
        }.items():
            with self.subTest(name), self.assertRaisesRegex(ar.RecordError, "opened and closed differ"):
                ar.parse_lines(lines)

    def test_refusals(self):
        twice = stretch("fight", FIGHT + [["CLOSE", "2:1", 99.0, "arrived", "holding", [0.6, 0.6, 1.3, 0.3, 0.1], 0.8, "", 0]])
        still_open = stretch("fight", FIGHT[:-2])
        cases = {
            "closed twice": twice,
            "opened and closed differ": still_open,
            "the log holds 4": stretch("fight", FIGHT, opened=5, closed=5),
            "no END line": stretch("fight", FIGHT, end=False),
            "record format 9": stretch("fight", FIGHT, version=9),
            "never opened": stretch("fight", [["LEG", "2:77", 41.0, 1, "doMove", 8.0, ""]]),
            "cut or not JSON": stretch("fight", FIGHT)[:12] + ['12:00:00 [BC_ACT] ["OPEN","2:8",41.2,"2:3'],
            "before its fields were named": stretch("fight", FIGHT)[:1] + stretch("fight", FIGHT)[9:],
            "outside any stretch": stretch("fight", FIGHT)[9:],
        }
        for message, lines in cases.items():
            with self.subTest(message), self.assertRaises(ar.RecordError) as caught:
                ar.parse_lines(lines)
            self.assertIn(message, str(caught.exception))

    def test_kinds_of_a_build_under_development(self):
        # As real logs hold them: a build that wrote more than this reader knows, under the same format version.
        named = ["FLD", 2, "TRIP", ["machine", "time", "soldier", "kind"], ["gain", "metres"]]
        extra = [["TRIP", 2, 41.0, "2:300", "search", [2.9, 22.7]], ["TRIP", 2, 42.0, "2:301", "search", [1.0, 9.0]],
                 ["LOOK", "2:1", 42.0, 0.5]]
        names = [named, ["FLD", 2, "LOOK", ["id", "time", "seen"]]]
        plain, lines = stretch("fight", FIGHT), stretch("fight", names + FIGHT + extra)
        self.assertEqual(self.figures(lines), self.figures(plain))
        with tempfile.TemporaryDirectory() as tmp:
            log = Path(tmp) / "fight.rpt"
            log.write_text("\n".join(lines), encoding="utf-8")
            self.assertIn("lines of kinds this reader does not know, left out: 1 LOOK, 2 TRIP", ar.report([log]))
            log.write_text("\n".join(plain), encoding="utf-8")
            self.assertNotIn("left out", ar.report([log]))

    def test_every_kind_the_mod_writes_is_known(self):
        source = (TOOLS_DIR.parent / "addons/main/lib/action.sqf").read_text(encoding="utf-8")
        table = source[source.index("bcombat_action_fields = ["):source.index("];", source.index("bcombat_action_fields = ["))]
        kinds = dict(re.findall(r'^\t\["([A-Z]+)", \["(id|machine|version)"', table, re.M))
        self.assertLessEqual({"DEF", "HOLD", "HTRY", "OPEN"}, set(kinds))
        self.assertEqual({kind for kind, first in kinds.items() if first != "id"}, ar.MACHINE_LINES - {"FLD"})
        self.assertEqual({kind for kind, first in kinds.items() if first == "id"}, ar.ACTION_LINES)

    def test_looks_at_a_holder_are_read_and_count_for_nothing(self):
        names = [["FLD", 2, "HOLD", ["machine", "time", "soldier", "moment", "body"], ["stance", "level"]],
                 ["FLD", 2, "HTRY", ["machine", "time", "soldier", "winner"]]]
        looks = [["HOLD", 2, 41.0, "2:300", "", ["Middle", 12]], ["HTRY", 2, 41.0, "2:300", "corner"]]
        plain, lines = stretch("fight", FIGHT), stretch("fight", names + FIGHT + looks)
        self.assertEqual(self.figures(lines), self.figures(plain))
        read = ar.parse_lines(lines)["stretches"][0]
        self.assertFalse(read.unread)
        self.assertEqual([(kind, look["soldier"]) for kind, look in read.looks], [("HOLD", "2:300"), ("HTRY", "2:300")])
        self.assertEqual((read.looks[0][1]["body"]["level"], read.looks[1][1]["winner"]), (12, "corner"))

    def test_refusals_name_the_log_and_the_line(self):
        nameless = [line.replace('"id",', '') if '"FLD",2,"LEG"' in line else line for line in stretch("fight", FIGHT)]
        for message, lines in {
            "a line of the kind TRIP, which this reader does not know and the log does not name":
                stretch("fight", FIGHT + [["TRIP", 2, 41.0, "2:300"]]),
            "a LEG line without the field 'id'": nameless,
        }.items():
            with self.subTest(message), self.assertRaises(ar.RecordError) as caught:
                ar.parse_lines(lines, "old.log")
            self.assertRegex(str(caught.exception), r"^old\.log:\d+: ")
            self.assertIn(message, str(caught.exception))

    def test_ab_run(self):
        with tempfile.TemporaryDirectory() as tmp:
            run_dir = make_synthetic_ab_run(Path(tmp), "run_records", scenarios=("broken_ground_24v24_w",), repeats=3)
            for index in (1, 2, 3):
                for build, took in (("base", 4.0), ("head", 3.0 + index / 10)):
                    body = [*run("2:1", 41.0, "arrived", "holding", took=took, two=1.5 if build == "base" else 1.0),
                            *run("2:2", 50.0, "arrived", "holding", took=took, two=1.5 if build == "base" else 1.0)]
                    log = run_dir / f"{build}-s{index}.log"
                    lines = log.read_text(encoding="utf-8").splitlines()
                    # The third head mission ran a scene with the records off.
                    if (build, index) == ("head", 3):
                        lines[1] = lines[1].replace(']"', ',3,0]"')
                    else:
                        lines[1] = lines[1].replace(']"', ',4,1]"')
                        lines += stretch("broken_ground_24v24_w", body)
                        lines.append('12:00:10 "[BTF_ACTEFF] [""2:1"",3,12.5,[2,0],[2,1]]"')
                        lines.append('12:00:10 "[BTF_ACTEFF] [""2:2"",4,13.5,[4,1],[1,1]]"')
                    log.write_text("\n".join(lines) + "\n", encoding="utf-8")
            text = ar.report([run_dir])
            self.assertRegex(text, r"missions recorded\s+3 of 3\s+2 of 3")
            self.assertIn("head: not recorded in 1 of 3 mission(s) (records off in this scene, or a build without them); "
                          "old counts a mission, from the decision log: covReq 24.0, covArr 6.0, covHold 14.0, covAband 2.0", text)
            # Two pairs have both sides: 3.1 - 4.0 and 3.2 - 4.0.
            self.assertRegex(text, r"request to the hold, median s\s+4\.00 \(100 % got there\)\s+3\.15 \(100 % got there\)\s+-0\.85 \[-0\.90, -0\.80\] over 2")
            self.assertRegex(text, r"request to 2 m nearer, median s\s+1\.50 \(100 % got there\)\s+1\.00 \(100 % got there\)\s+-0\.50")
            # One of the two arrivals was hidden from every enemy who knew of him at the landing, the other from 3 of 4.
            self.assertRegex(text, r"at landing, hidden from, of enemies who know\s+88 %\s+88 %")
            self.assertRegex(text, r"effective, observed, of those seen\s+1\.0 of 2\.0\s+1\.0 of 2\.0")
            self.assertRegex(text, r"effective, his own view, of those judged\s+2\.0 of 2\.0")

            # What an observer before version 4 saw of an arrival is left out: it counted the soldier's own side.
            for log in run_dir.glob("*-s[12].log"):
                log.write_text(log.read_text(encoding="utf-8").replace(',4,1]"', ',3,1]"'), encoding="utf-8")
            text = ar.report([run_dir])
            self.assertNotRegex(text, r"effective, observed, of those seen\s+1\.0 of 2\.0")
            self.assertRegex(text, r"effective, his own view, of those judged\s+2\.0 of 2\.0")
            for log in run_dir.glob("*-s[12].log"):
                log.write_text(log.read_text(encoding="utf-8").replace(',3,1]"', ',4,1]"'), encoding="utf-8")

            # A build that writes another format cannot stand beside this one.
            log = run_dir / "head-s1.log"
            log.write_text(log.read_text(encoding="utf-8").replace('["DEF",1,', '["DEF",2,'), encoding="utf-8")
            with self.assertRaises(ar.RecordError) as caught:
                ar.report([run_dir])
            self.assertIn("different record formats", str(caught.exception))
            self.assertEqual(ar.main([str(run_dir)]), 2)

    def test_records_switched_on_around_a_benchmark_on_one_side(self):
        with tempfile.TemporaryDirectory() as tmp:
            on, off = (make_synthetic_ab_run(Path(tmp), name, scenarios=("broken_ground_24v24_w",), repeats=1, head_setting=own)
                       for name, own in (("run_on", {"bcombat_dev_body": "true"}), ("run_off", None)))
            log = on / "head-s1.log"
            # The harness raised them for the whole benchmark, so the stretch carries its name and not the scene's.
            log.write_text(log.read_text(encoding="utf-8") + "\n".join(stretch("bench_teamfight", run("2:1", 41.0, "arrived", "holding"))) + "\n",
                           encoding="utf-8")
            text = ar.report([on])
            self.assertIn("run_on · each side's own setup · base: nothing of its own · head: bcombat_dev_body=true", text)
            self.assertRegex(text, r"missions recorded\s+not recorded\s+1 of 1")
            with self.assertRaisesRegex(ar.RecordError, "different setups"):
                ar.report([on, off])


if __name__ == "__main__":
    unittest.main()
