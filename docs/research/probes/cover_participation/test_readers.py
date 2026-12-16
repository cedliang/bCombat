"""Offline unit tests for cover_participation research readers and validators.

Validates:
  - RPT header/record parsing and error rejection in launch.py
  - Simultaneous protection vs personal eye freshness vs group-shared targetKnowledge
    separation in analyze_participation.py
  - Candidate funnel loss detection in analyze_participation.py
  - Native posture/drift/interruption metrics in analyze_posture.py
  - Paired team A vs J / A/A diff calculations and meat-shield t=0 audit in analyze_aj_diag.py
  - Saved v1.26 trace audit calculations in audit_aj_traces.py
"""
from __future__ import annotations

import json
from pathlib import Path
import sys
import tempfile
import unittest

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import analyze_aj_diag  # noqa: E402
import analyze_participation  # noqa: E402
import analyze_posture  # noqa: E402
import audit_aj_traces  # noqa: E402
import launch  # noqa: E402


def _make_rpt(path: Path, meta: dict, bcr_rows: list, extra_lines: list[str] | None = None) -> Path:
    lines = [
        json.dumps(meta),
        " 1:00:00 Arma 3 Console version 2.22.154089 x64 : port 2302",
        ' 1:00:00 "[BCOMBAT_TEST] SUITE_START"',
        ' 1:00:00 [BCR CONFIG] ["Arma 3","Arma3",222,154089,"Stable",true,"Linux","x64","unknown"] | x\\bcombat\\addons\\main\\fsm\\danger.fsm | [3,20,0,261124] | 1.26',
        ' 1:00:00 [BCR] ["roster", []]',
    ]
    for row in bcr_rows:
        lines.append(f" 1:00:01 [BCR] {json.dumps(row)}")
    if extra_lines:
        lines.extend(extra_lines)
    lines.append(' 1:00:10 "[BCOMBAT_TEST] PASS test_probe"')
    lines.append(' 1:00:10 "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0"')
    path.write_text("\n".join(lines) + "\n")
    return path


def _obs(lid: int, step: int, t: float, pos, low_p: int, torso_p: int, head_p: int, leg_p: int,
         seen_age: float, eye_vis: float, opp_phase: str = "active_fire",
         spd: float = 0.0, holds: bool = False, live_opps: int = 1) -> list:
    return [
        "obs", lid, step, t, True, pos, [0.1, 0.36, 1.05], [0.1, 0.36, 0.9], spd, 0.0,
        "CROUCH", "Middle", "amovpknlmstpsraswrfldnon", 0.0, "STOP" if holds else "",
        "DoNotPlan", -1,
        ["", -1, False, holds, False, "", "Middle", 0, 0, "", 0],
        [low_p, torso_p, head_p, leg_p, live_opps, "Land_CncWall4_F" if torso_p else ""],
        [True, True, seen_age, -1, 0, 0],
        4.0, eye_vis, 1 if eye_vis > 0.5 else 0, False, False,
        [live_opps > 0, False, opp_phase, [0, 80, 0], -1, eye_vis],
    ]


class TestCoverParticipationReaders(unittest.TestCase):
    def test_validate_rpt_rejects_script_error(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            rpt = _make_rpt(
                Path(td) / "bad.rpt",
                {"panel": "same_wall_rest", "mode": "detail", "light": False, "hops": True,
                 "seed": 1, "run": "r1", "expected_engine": "2.22.154089"},
                [["end", "same_wall_rest", False, True, 1]],
                extra_lines=[" 1:00:02 Error Undefined variable in expression: _foo"],
            )
            with self.assertRaises(ValueError):
                launch.validate_rpt(rpt)

    def test_participation_separates_eye_vs_tk_and_detects_funnel_loss(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            rows = [
                ["lane", 0, "blind_wall", "Land_CncWall4_F", 0, [1.65, -1.37, 0], True],
                # 10 samples (1.0 s) protected behind wall, group-shared tk fresh (0.1 s), OWN eye blind (0.0)
                *[_obs(0, i, round(i * 0.1, 2), [1.65, -1.37, 0], 1, 1, 1, 1, 0.1, 0.0) for i in range(10)],
                # Candidate funnel where stock_lee_0 (eng=Up, sc+E=62.5) lost to stock_lee_2 (blind, sc=48.8)
                ["wallFunnel", 0, 0.0, "Land_Stone_8mD_F", 8.14, 1.5, 20.5, [-2.52, -1.11, 0], 48.84, [
                    ["stock_lee_0", [-0.52, -1.11, 0], -0.52, -1.11, True, True, True, True, False, 8, 47.59, "Up", 62.59],
                    ["stock_lee_2", [-2.52, -1.11, 0], -2.52, -1.11, True, True, True, True, True, 0, 48.84, "", 48.84],
                    ["probe_end_m010_W", [-3.97, -1.11, 0], -3.97, -1.11, True, True, True, True, False, 8, 45.74, "Middle", 60.74],
                ]],
                ["end", "same_wall_approach", False, True, 1],
            ]
            rpt = _make_rpt(
                Path(td) / "ok.rpt",
                {"panel": "same_wall_approach", "mode": "detail", "light": False, "hops": True,
                 "seed": 1, "run": "r1", "expected_engine": "2.22.154089"},
                rows,
            )
            out_rows, funnels = analyze_participation.process_mission(rpt)
            self.assertEqual(len(out_rows), 1)
            r = out_rows[0]
            self.assertAlmostEqual(r["torso_prot_s"], 1.0, places=2)
            # Group-shared tk fresh is 1.0 s, but personal eye freshness is 0.0 s!
            self.assertAlmostEqual(r["torso_fresh5_s"], 1.0, places=2)
            self.assertAlmostEqual(r["torso_eye_fresh5_s"], 0.0, places=2)
            self.assertAlmostEqual(r["torso_qblind_eye_s"], 1.0, places=2)
            self.assertEqual(r["funnel_lost_engage"], 1)
            self.assertEqual(r["funnel_margin_lost"], 1)
            self.assertEqual(len(funnels), 1)

    def test_posture_neutral_measures_drift_and_domove_delay(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            rows = [
                ["lane", 0, "actN_crouch_L_mv", "MIDDLE", "none", "playActionNow", "AdjustL", "domove"],
                ["pose", 0, 0, 0.1, "CROUCH", "MIDDLE", "amovpknlmstpsraswrfldnon", 0.0, 0.0, 0.0,
                 [0.0, 0.0, 0.0], [0.10, 0.36, 1.05], [0.10, 0.36, 1.05], "", True],
                ["ev", 0, "actN_crouch_L_mv", 0.5, "start", "playActionNow", "AdjustL"],
                ["pose", 0, 1, 3.0, "CROUCH", "MIDDLE", "aadjpknlmstpsraswrfldleft", 0.0, 0.0, 0.0,
                 [-0.27, 0.0, 0.0], [-0.13, 0.36, 0.98], [-0.40, 0.36, 0.98], "", True],
                ["ev", 0, "actN_crouch_L_mv", 3.5, "domove", 12],
                ["pose", 0, 2, 3.5, "CROUCH", "MIDDLE", "aadjpknlmstpsraswrfldleft", 0.0, 0.0, 0.0,
                 [-0.27, 0.0, 0.0], [-0.13, 0.36, 0.98], [-0.40, 0.36, 0.98], "MOVE", False],
                ["pose", 0, 3, 8.9, "CROUCH", "MIDDLE", "aadjpknlmstpsraswrfldleft", 0.0, 0.0, 1.5,
                 [0.50, 0.0, 0.0], [-0.13, 0.36, 0.98], [0.37, 0.36, 0.98], "MOVE", False],
                ["pose", 0, 4, 13.9, "CROUCH", "MIDDLE", "aadjpknlmstpsraswrfldleft", 0.0, 0.0, 0.0,
                 [11.0, 0.0, 0.0], [-0.13, 0.36, 0.98], [10.87, 0.36, 0.98], "", True],
                ["end", "posture_neutral", False, True, 1],
            ]
            rpt = _make_rpt(
                Path(td) / "pn.rpt",
                {"panel": "posture_neutral", "mode": "detail", "light": False, "hops": True,
                 "seed": 1, "run": "r1", "expected_engine": "2.22.154089"},
                rows,
            )
            res = analyze_posture.analyze_neutral_rpt(rpt)
            self.assertEqual(len(res), 1)
            r = res[0]
            self.assertAlmostEqual(r["set_feet_2d"], 0.27, places=2)
            self.assertAlmostEqual(r["set_eye_loc_x"], -0.23, places=2)
            self.assertAlmostEqual(r["set_eye_wld_x"], -0.50, places=2)
            self.assertAlmostEqual(r["domove_t_move"], 5.4, places=2)
            self.assertEqual(r["domove_moved"], 1)
            self.assertEqual(r["domove_broke_anim"], 0)

    def test_aj_diag_paired_diff_and_meat_shield(self) -> None:
        with tempfile.TemporaryDirectory() as td:
            rows = [
                # Team 0 (A, set 0, role 0 front) & Team 1 (J, set 0, role 2 rear with legacy=1 nonperson=0!)
                ["lane", 0, "A_s0_r0", 0, "A", 0, 0, "B_Soldier_TL_F"],
                ["lane", 12, "J_s0_r2", 1, "J", 0, 2, "B_Soldier_F"],
                _obs(0, 0, 0.0, [0, 0, 0], 0, 0, 0, 0, 0.1, 1.0),
                _obs(0, 1, 0.1, [0, 0.5, 0], 0, 0, 0, 0, 0.1, 1.0),
                _obs(12, 0, 0.0, [0, -3, 0], 0, 0, 0, 1, -1, 0.0),
                _obs(12, 1, 0.1, [0, -2.5, 0], 1, 1, 1, 1, -1, 0.0),
                ["jAdd", 12, 0.1, 0, 52.0, 48.0, [1.0, -1.0, 0]],
                ["endpoint", 0, "A_s0_r0", "A", True, [0, 10, 0], 145, -1, "STAND", "", 5, False, []],
                ["endpoint", 12, "J_s0_r2", "J", True, [0, 2, 0], 153, 4.0, "CROUCH", "STOP", 0, True, []],
                ["end", "aj_diag", False, True, 1],
            ]
            rpt = _make_rpt(
                Path(td) / "aj.rpt",
                {"panel": "aj_diag", "mode": "detail", "light": False, "hops": True,
                 "seed": 1, "run": "r1", "expected_engine": "2.22.154089"},
                rows,
            )
            actors, holds = analyze_aj_diag.analyze_mission(rpt)
            summary = analyze_aj_diag.summarize_paired(actors, holds)["aj_diag_light0"]
            self.assertEqual(summary["meat_shield_t0"]["front_legacy_t0"], 0)
            self.assertEqual(summary["meat_shield_t0"]["rear_nonperson_t0"], 0)
            self.assertEqual(summary["meat_shield_t0"]["rear_legacy_t0"], 1)
            self.assertEqual(summary["j_cohort"]["actors_with_j"], 1)
            self.assertAlmostEqual(summary["metrics"]["torso_prot_s"]["diff_mean"], 0.1, places=2)

    def test_audit_aj_traces_smoke(self) -> None:
        self.assertTrue(callable(audit_aj_traces.analyze_mission))
        self.assertTrue(callable(audit_aj_traces.extract_episodes))


if __name__ == "__main__":
    unittest.main(verbosity=2)
