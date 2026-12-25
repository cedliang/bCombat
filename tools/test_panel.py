#!/usr/bin/env python3
"""Offline tests of the standard panel (tools/panel.py). No game needed: python3 tools/test_panel.py"""

from __future__ import annotations

import contextlib
import io
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parent))

import panel  # noqa: E402
import run_tests  # noqa: E402
from test_teamfight_tools import make_synthetic_ab_run  # noqa: E402

DOWN = panel.Rule("fights60", "broken_ground_24v24", "aSustStp", "down", 0.05)


class PanelTest(unittest.TestCase):
    def setUp(self) -> None:
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.root = Path(folder.name)
        paths = patch.multiple(panel, RUNS=self.root / "ab", PANELS=self.root / "panels")
        paths.start()
        self.addCleanup(paths.stop)
        (self.root / "ab").mkdir()

    def test_members_name_real_scenes_and_match_them_exactly(self) -> None:
        for member, (bench, scenes, _fps, measures) in panel.MEMBERS.items():
            declared = run_tests.load_bench_scenarios([bench])
            command = panel.ab_command(member, 5, 1, [])
            picked = run_tests.filter_scenarios(declared, command[command.index("--scenario") + 1])
            self.assertEqual({s.name for s in picked}, set(scenes), member)
            for measure in measures:
                panel.parse_rule(f"{member}/{panel.scene_names(member)[0]}:{measure}:up:1", [member])
        with self.assertRaisesRegex(RuntimeError, "No scenario is named"):
            run_tests.filter_scenarios(run_tests.load_bench_scenarios(["bench_first_contact"]), "=cover_80_leth")

    def test_a_panel_runs_the_standard_members_unless_told(self) -> None:
        asked = []
        with patch.object(panel, "run_block", side_effect=lambda _folder, _number, state: asked.append(state["members"]) or {}), \
                contextlib.redirect_stdout(io.StringIO()):
            self.assertEqual(panel.main(["run", "--base", ".", "--pairs", "1"]), 0)
            self.assertEqual(panel.main(["run", "--base", ".", "--pairs", "1", "--only", "close"]), 0)
        self.assertEqual(asked, [["fights60", "fights30", "ambush", "travel"], ["close"]])

    def test_rule_is_checked_before_anything_runs(self) -> None:
        self.assertEqual(panel.parse_rule("fights60/broken_ground_24v24:aSustStp:down:0.05", ["fights60"]), DOWN)
        for bad, why in (("aSustStp:down:0.05", "needs MEMBER"), ("fights60/broken_ground_24v24:aSustStp:down:0", "above 0"),
                         ("ambush/cover_80_lethal:kills60:up:1", "the panel runs"), ("fights60/village:aSustStp:down:1", "fights60 has"),
                         ("fights60/village_24v24:aSustStop:down:1", "no benchmark writes")):
            with self.assertRaisesRegex(ValueError, why):
                panel.parse_rule(bad, ["fights60"])

    def test_student_t(self) -> None:
        for p, df, value in ((0.975, 4, 2.7764), (0.975, 19, 2.0930), (0.99375, 9, 3.1109), (0.975, 2, 4.3027)):
            self.assertAlmostEqual(panel.t_quantile(p, df), value, places=3)
        low, high = panel.interval([1, 2, 3, 4, 5])
        self.assertAlmostEqual(low, 3 - 1.9632, places=3)
        self.assertAlmostEqual(high, 3 + 1.9632, places=3)

    def test_met_refuted_open(self) -> None:
        def answer(deltas, looks=1, rule=DOWN):
            return panel.judge(rule, deltas, looks)[0]
        self.assertEqual(answer([-0.08, -0.07, -0.09, -0.08, -0.06]), "met")
        self.assertEqual(answer([0.08, 0.07, 0.09, 0.08, 0.06]), "refuted")  # the wrong way
        self.assertEqual(answer([-0.01, -0.02, -0.01, -0.02, -0.01]), "refuted")  # real and too small to want
        self.assertEqual(answer([-0.2, 0.1, -0.1, 0.05, -0.15]), "open")
        self.assertEqual(answer([-0.3, -0.3]), "open")
        self.assertEqual(answer([0.0] * 5), "open")
        self.assertEqual(answer([0.08, 0.07, 0.09, 0.08, 0.06], rule=panel.Rule("a", "b", "c", "up", 0.05)), "met")
        # The same five pairs decide with one look planned and not with four.
        close = [-0.02, -0.12, -0.05, -0.11, -0.04]
        self.assertEqual((answer(close), answer(close, 4)), ("met", "open"))

    def state(self, runs: list[str], **kwargs) -> dict:
        return {"id": "p", "started_utc": "then", "members": ["fights60"], "plan": [2, 2], "options": [], "seed": 1,
                "rule": panel.asdict(DOWN), "blocks": [{"fights60": name} for name in runs], **kwargs}

    def test_blocks_are_counted_together(self) -> None:
        for i in (1, 2):
            make_synthetic_ab_run(self.root / "ab", f"ab1-00000000000{i}", same_build=False, head_setting={"bcombat_dev_body": "true"})
        answer, lines = panel.verdict_lines(self.state(["ab1-000000000001", "ab1-000000000002"]))
        text = "\n".join(lines)
        self.assertEqual(answer, "met")
        self.assertIn("After block 2: met.", text)
        self.assertRegex(text, r"\| broken_ground_24v24 \| aSustStp \| 0.3 \| 0.24 \| -0.06 \| .* \| 8 \|")
        self.assertIn("+bcombat_dev_body=true", text)
        self.assertIn("Cost: 0.7 server hours", text)

    def test_blocks_of_different_sides_do_not_pool(self) -> None:
        make_synthetic_ab_run(self.root / "ab", "ab1-000000000001", same_build=False, forced={})
        make_synthetic_ab_run(self.root / "ab", "ab1-000000000002", same_build=False, head_setting={"bcombat_dev_body": "true"})
        with self.assertRaisesRegex(ValueError, "did not run the same two sides"):
            panel.verdict_lines(self.state(["ab1-000000000001", "ab1-000000000002"]))

    def test_a_failed_mission_costs_its_pair_and_is_named(self) -> None:
        make_synthetic_ab_run(self.root / "ab", "ab1-000000000001", same_build=False, fail_last_head=True)
        values, notes, _ = panel.collect(["ab1-000000000001"])
        self.assertEqual(len(values["broken_ground_24v24", "aSustStp"]), 3)
        self.assertIn("ab1-000000000001: head-s4: did not finish (timed_out=True)", notes)
        self.assertIn("left out 1 of 4 mission pairs", notes[-1])

    def drive(self, *options: str, same_build: bool = False) -> tuple[int, list[list[str]], str]:
        """`panel.py run` with every `ab` replaced by a synthetic run."""
        commands: list[list[str]] = []

        class Ab:
            returncode = 0

            def __init__(ab, command, stdout, **_):  # noqa: N805
                commands.append(command)
                name = f"ab1-{len(commands):012}"
                make_synthetic_ab_run(self.root / "ab", name, same_build=same_build, repeats=int(command[command.index("--repeat") + 1]))
                stdout.write(f"[run_tests] A/B run {name} (world=VR)\n")

            def wait(ab):  # noqa: N805
                return 0

            def poll(ab):  # noqa: N805
                return 0

        out = io.StringIO()
        with patch.object(subprocess, "Popen", Ab), contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
            code = panel.main(["run", "--only", "fights60", *options])
        return code, commands, out.getvalue()

    def test_stops_when_decided_and_runs_out_when_not(self) -> None:
        rule = ("--decide", "fights60/broken_ground_24v24:aSustStp:down:0.05")
        code, commands, text = self.drive("--pairs", "12", *rule, "--head-setting", "bcombat_dev_body=true")
        self.assertEqual((code, len(commands)), (0, 1), text)
        self.assertIn("After block 1 of 3: met", text)
        self.assertIn("--head-setting", commands[0])
        code, commands, text = self.drive("--pairs", "12", *rule, same_build=True)
        self.assertEqual([c[c.index("--repeat") + 1] for c in commands], ["5", "5", "2"], text)
        self.assertEqual(len({c[c.index("--order-seed") + 1] for c in commands}), 3)
        self.assertIn("After block 3 of 3: open", text)
        # The rule is on disk with the time it was set.
        states = [json.loads(p.read_text()) for p in (self.root / "panels").glob("*/panel.json")]
        self.assertTrue(all(s["rule"]["effect"] == 0.05 for s in states))
        code, commands, text = self.drive("--pairs", "12")
        self.assertEqual([c[c.index("--repeat") + 1] for c in commands], ["12"])
        self.assertIn("nothing is judged", text)

    def test_bad_requests_start_nothing(self) -> None:
        for options in (("--pairs", "0"), ("--pairs", "5", "--decide", "fights60/x:y:up:1"),
                        ("--pairs", "5", "--head-setting", "nonsense"),
                        ("--pairs", "5", "--force-setting", "bcombat_a=1", "--head-setting", "bcombat_a=2")):
            code, commands, text = self.drive(*options)
            self.assertEqual((code, commands), (2, []), text)


if __name__ == "__main__":
    unittest.main()
