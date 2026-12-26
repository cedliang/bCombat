#!/usr/bin/env python3
"""Offline unit and Node.js controller validation tests for teamfight analysis and replay tools."""

from __future__ import annotations

import csv
import json
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

from benchmark_analysis import manifest as ba_manifest  # noqa: E402
from benchmark_analysis.tables import comparison_cells  # noqa: E402
import teamfight_analysis as tfa  # noqa: E402
import teamfight_replay as tfr  # noqa: E402


def make_synthetic_ab_run(
    root: Path,
    run_id: str,
    *,
    scenarios: tuple[str, ...] = ("broken_ground_24v24_w", "broken_ground_24v24_e"),
    repeats: int = 2,
    same_build: bool = True,
    fail_last_head: bool = False,
    v125_missing_fields: bool = False,
    forced: dict | None = None,
    head_setting: dict | None = None,
    clock: dict | None = None,
    lost_pair: int | None = None,
) -> Path:
    run_dir = root / run_id
    run_dir.mkdir(parents=True, exist_ok=True)

    plan = []
    rows = []
    launches = []
    pair_idx = 0
    for rep in range(1, repeats + 1):
        for scen in scenarios:
            pair_idx += 1
            plan.append({f"bench_teamfight/{scen}": rep})
            orient = "w" if scen.endswith("_w") else "e"
            for side in ("base", "head"):
                is_failed = fail_last_head and side == "head" and pair_idx == repeats * len(scenarios)
                label = f"{side}-s{pair_idx}"
                launches.append({
                    "launch_index": pair_idx * 2 - (1 if side == "base" else 0),
                    "pair_index": pair_idx,
                    "build": side,
                    "label": label,
                    "scenarios": [f"bench_teamfight/{scen}"],
                    "reps": {f"bench_teamfight/{scen}": rep},
                    "fresh_mission": True,
                    "container_name": f"c-{run_id}-{label}",
                    "started_utc": "2026-12-22T00:00:00Z",
                    "finished_utc": "2026-12-22T00:02:30Z",
                    "boot_seconds": 8.0,
                    "wall_elapsed_s": 158.0,
                    "timed_out": is_failed,
                    "suite_done": not is_failed,
                    "failed_count": 0,
                    "script_error_count": 0,
                })
                delta = 0.0 if same_build else (0.12 if side == "head" else 0.0)
                if not is_failed:
                    row = {
                        "build": side, "bench": "bench_teamfight", "scenario": scen, "trial": "0", "rep": str(rep),
                        "aSync4": f"{0.35 + delta:.2f}", "aSync6": f"{0.12 + delta / 2:.2f}",
                        "aConcFwd": f"{3.2 + delta * 5:.2f}", "aStrideM": f"{14.0 + rep:.1f}",
                        "aShortMv": "0.25", "aSustStp": f"{0.30 - delta / 2:.2f}",
                        "aLagFrac": f"{0.15 + 0.02 * pair_idx:.2f}", "aSlowGn": f"{22.0 + rep * 3:.1f}",
                        "aLeadPau": "4", "aFlwPauM": "0.30", "aResS": "6.5",
                        "aFwdM": f"{72.0 + rep * 4 + (8.0 if side == 'head' and not same_build else 0):.1f}",
                        "aLatM": "24.0", "aStaleM": "0.08",
                        "covReq": "24", "covMov": "22", "covArr": "6", "covHold": "14", "covAband": "2",
                        "covPhysM": "0.86", "covProtL": "0.75",
                        "protObs": f"{0.22 + delta / 3:.2f}", "covUseSh": "4.2", "covHitLk": "0.35",
                        "supRec": "0.14", "blindSt": f"{0.20 - delta / 3:.2f}", "blind12": "0.25",
                        "expIdle": "0.10", "sightOpp": "0.42", "regSightS": "7.2", "regFireS": "9.1",
                        "aEvFire": "0.88", "aEvCov": "0.75",
                        "aAlive": "0.75", "dAlive": "0.67", "aDmg": "0.31", "dDmg": "0.38",
                        "aObjArr": "0.50", "aObjEnd": "1",
                        "editPlan": "na", "editGain": "na",
                        "simWall": "0.99", "fpsMean": "48.5", "ftP95": "25", "ftP99": "33",
                        "obsMs": "2.10", "srchTot": "110", "srchMaxF": "3", "locSrv": "1.00",
                    }
                    rows.append(row)

                # Write realistic [BTF_*] worker log with 2 squads of 8 (16 units)
                log_lines = ['12:00:00 "[BCOMBAT_TEST] SUITE_START"']
                obs_flags = [1, 1, 1, 0 if v125_missing_fields else 1, 0, "1.25" if v125_missing_fields else "1.28.0"]
                log_lines.append(f'12:00:01 "[BTF_META] {json.dumps([scen, "VR", orient, "full", 20, [3000, 3000], obs_flags]).replace(chr(34), chr(34)*2)}"')
                sq_meta = [
                    [0, ["A1_AssaultL", "assault_yellow", 1, "W", "YELLOW", "WEDGE", [-60, 10], [-60, 220], 0, -1, []]],
                    [1, ["D1_Screen", "screen_shift", 0, "E", "YELLOW", "LINE", [0, 140], [], 180, -1, []]],
                ]
                for sm in sq_meta:
                    log_lines.append(f'12:00:01 "[BTF_SQMETA] {json.dumps(sm).replace(chr(34), chr(34)*2)}"')
                for sq_i in (0, 1):
                    chunk = [[sq_i * 8 + k, sq_i, k, "W" if sq_i == 0 else "E", 1 if sq_i == 0 else 0, "B_Soldier_F" if sq_i == 0 else "O_Soldier_F"] for k in range(8)]
                    log_lines.append(f'12:00:01 "[BTF_ROSTER] {json.dumps(chunk).replace(chr(34), chr(34)*2)}"')
                objs = [["Land_HBarrier_3_F", -50, 90, 0, 3.0, 1.2, 1.1, "low"], ["Land_CncWall4_F", 40, 110, 0, 4.0, 0.5, 2.4, "tall"]]
                log_lines.append(f'12:00:01 "[BTF_OBJ] {json.dumps(objs).replace(chr(34), chr(34)*2)}"')
                for t_sec in (0, 5, 10, 15, 20):
                    for sq_i in (0, 1):
                        tuples = []
                        for k in range(8):
                            uid = sq_i * 8 + k
                            # Unit #2 is a blind-fence case; Unit #3 is a justified cover-hold shooter; Unit #7 dies at t=15
                            alive = 0 if (uid == 7 and t_sec >= 15) else 1
                            mode_c = 6 if (uid == 2 and t_sec >= 5) else (4 if (uid == 3 and t_sec >= 5) else (1 if sq_i == 0 else 4))
                            rx = (-60 + k * 2) if sq_i == 0 else (k * 2 - 8)
                            ry = (10 + t_sec * (3 if uid != 2 else 0.5)) if sq_i == 0 else 140
                            tuples.append([uid, round(rx, 1), round(ry, 1), 0 if sq_i == 0 else 180, 2.5 if mode_c == 1 else 0.0, 1, mode_c, 1, 2 if mode_c in (4, 6) else 0, -1 if v125_missing_fields else 10, 100 if not alive else 0, alive, 3 if mode_c in (4, 6) else 0, 1 if mode_c == 4 else 0, 1 if mode_c == 4 else 0, [0, 140], [-60, 220]])
                        log_lines.append(f'12:00:05 "[BTF_TICK] {json.dumps([t_sec, sq_i, tuples]).replace(chr(34), chr(34)*2)}"')
                evts = [
                    [6.0, "own", 2, ["cover", "holding", "incoming fire", "quiet"]],
                    [8.0, "shot", 3, [8, 1, 3, 1]],
                    [8.1, "hit", 3, [8, 3, 1]],
                    [15.0, "kill", 7, [8, -46.0, 55.0]],
                ]
                for ev in evts:
                    log_lines.append(f'12:00:08 "[BTF_EVT] {json.dumps(ev).replace(chr(34), chr(34)*2)}"')
                for uid in range(16):
                    sq_i = 0 if uid < 8 else 1
                    is_atk = 1 if sq_i == 0 else 0
                    alive = 0 if uid == 7 else 1
                    blind_f = 0.65 if uid == 2 else 0.05
                    max_b = 24.0 if uid == 2 else 2.0
                    scr_f = 0.85 if uid in (2, 3) else 0.30
                    prot_f = 0.55 if uid == 3 else (0.02 if uid == 2 else 0.20)
                    use_sh = 0 if uid == 2 else (14 if uid == 3 else 4)
                    cov_hl = 3 if uid == 3 else 0
                    fwd_m = 12.0 if uid in (2, 3) else (78.0 if is_atk else 4.0)
                    us = [uid, sq_i, is_atk, alive, 1.0 if not alive else 0.1, fwd_m, 10.0, fwd_m + 12.0, 18.0, 0.2, scr_f, prot_f, 0.1, blind_f, max_b, 0.05, 0.4, use_sh + 2, use_sh, cov_hl + 1, cov_hl, 2, 2, 0, 1, 0, 1 if fwd_m > 50 else 0, 15.0 if uid == 7 else -1, 1, 1 if uid != 2 else 0, 1, 1 if uid != 2 else 0]
                    log_lines.append(f'12:00:21 "[BTF_UNIT_SUM] {json.dumps(us).replace(chr(34), chr(34)*2)}"')
                sq_sums = [
                    [0, "A1_AssaultL", 1, 8, 7, 0.42, 0.15, 3.6, 0.18, 72.0, 12.0, 28.5, 2, 0.35, -1, -999, 1],
                    [1, "D1_Screen", 0, 8, 6, 0.05, 0.0, 0.4, 0.0, 2.0, -4.0, 14.0, 0, -1, -1, -999, 0],
                ]
                for ss in sq_sums:
                    log_lines.append(f'12:00:21 "[BTF_SQUAD_SUM] {json.dumps(ss).replace(chr(34), chr(34)*2)}"')
                perf = ["full", 20.0, 20.2, 0.99, 48.5, 31.0, 20, 25, 33, 45.0, 970, 2.1, 4.5, 0.84, 110, 3, 8, 0.42, 1.1, [0, 0, 100, 500, 300, 50, 20, 0, 0, 0, 0, 0, 0]]
                log_lines.append(f'12:00:21 "[BTF_PERF] {json.dumps(perf).replace(chr(34), chr(34)*2)}"')
                log_lines.append('12:00:22 "[BCOMBAT_TEST] PASS bench_teamfight"')
                log_lines.append('12:00:22 "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0"')
                (run_dir / f"{label}.log").write_text("\n".join(log_lines) + "\n", encoding="utf-8")

    cols = list(dict.fromkeys(k for r in rows for k in r))
    with (run_dir / "rows.csv").open("w", encoding="utf-8", newline="") as fh:
        w = csv.DictWriter(fh, fieldnames=cols)
        w.writeheader()
        w.writerows(rows)
    (run_dir / "plan.json").write_text(json.dumps(plan, indent=2), encoding="utf-8")
    (run_dir / "schedule.json").write_text(json.dumps({
        "version": 1, "run_id": run_id, "world": "VR", "fresh_missions": True,
        "randomize_order": True, "order_seed": 123, "jobs_requested": 2,
        "workers_effective": 2, "pair_count": len(plan), "launches": launches,
    }, indent=2), encoding="utf-8")

    # Build report.md + manifest.json using the real manifest publisher
    base_sha = "0aa4540434698e4d766aba5fb6b22267ba87d035"
    head_sha = base_sha if same_build else "527e4d969801b751566ffc311f150317ab97b534"
    status_line = (
        "- **Run problems (1)**, so read the numbers with care:\n  - head-s4: did not finish (timed_out=True)"
        if fail_last_head else
        "- Run health: every container finished with no fixture failures and no script errors."
    )
    table_lines = ["| Scenario | Metric | base | head | Δ |", "| --- | --- | --- | --- | --- |"]
    for scen in scenarios:
        for k in cols[5:]:
            b_vals = [r[k] for r in rows if r["build"] == "base" and r["scenario"] == scen]
            h_vals = [r[k] for r in rows if r["build"] == "head" and r["scenario"] == scen]
            table_lines.append(f"| {scen} | {k} | {' | '.join(comparison_cells(b_vals, h_vals))} |")
    report = (
        f"# bCombat A/B benchmark\n\n"
        f"- **base**: `Git build` ({base_sha})\n"
        f"- **head**: `Git build` ({head_sha})\n"
        f"- Benchmarks: bench_teamfight. {repeats} repeat(s) and {len(plan)} container(s) per build, 10 s wall clock.\n"
        f"{status_line}\n\n## bench_teamfight\n\n" + "\n".join(table_lines) + "\n"
    )
    meta = {
        "table_sum": ba_manifest.TABLE_SUM,
        "checkout": {"revision": base_sha, "dirty": False},
        "builds": {
            "base": {"mode": "git", "revision": base_sha, "mod_sha256": "1" * 64, "pbo_sha256": "a" * 64},
            "head": {"mode": "cached" if same_build else "git", "revision": head_sha,
                     "mod_sha256": ("1" if same_build else "2") * 64, "pbo_sha256": ("a" if same_build else "b") * 64},
        },
        "mission_sha256": "3" * 64,
        "server_cfg_sha256": "4" * 64,
        "worker_pbos": ["5" * 64 for _ in plan],
        "scenarios": {f"bench_teamfight/{s}": {"seconds": 150, "trials": 1} for s in scenarios},
        "options": {"repeat": repeats, "jobs": 2, "workers": 2, "timeout": None, "no_build": False},
        "environment": {"python": "3.14.10", "hemtt": "1.22.0", "arma": ["2.22"] * (2 * len(plan)), "cba": ["3.20"] * (2 * len(plan))},
    }
    if forced is not None:
        meta["forced_settings"] = forced
    if head_setting is not None:
        meta["forced_settings"] = forced or {}
        meta["sides"] = {side: {"settings": own, "records": None, "mission_sha256": digit * 64, "worker_pbos": ["5" * 64 for _ in plan]}
                         for side, own, digit in (("base", {}, "3"), ("head", head_setting, "6"))}
    if clock:
        client = clock.get("idle_client", False)
        fps = clock.get("server_fps", 60)
        census = {"delays": clock.get("delays", 2)}
        meta["clock"] = dict(time_scale=2, server_fps=fps, idle_client=client,
                             census=dict(base=census, head=census), missions=[])
        for pair, mapping in enumerate(plan, 1):
            for side in ("base", "head"):
                clipped = pair == lost_pair and side == "head"
                scenario = dict(benchmark="bench_teamfight", scenario=next(iter(mapping)).split("/")[1],
                                mission_s=20, real_s=10, frames=10 * fps, lost=int(clipped),
                                median_ms=32, p95_ms=34, max_ms=100 if clipped else 40, lag_s=10 if client else None)
                meta["clock"]["missions"].append(dict(side=side, pair=pair, scenarios=[scenario],
                                                      reasons=["lost step"] if clipped else []))
    ba_manifest.publish(run_dir, report, meta)
    return run_dir


class TeamfightToolsTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self.tmp.cleanup)
        self.root = Path(self.tmp.name)

    def test_paired_analysis_and_showcases(self):
        run_dir = make_synthetic_ab_run(self.root, "ab1-aa0000000001", repeats=2, same_build=True)
        res = tfa.analyze_runs([run_dir])
        self.assertTrue(res["runs"][0]["is_aa"])
        fam = res["families"]["broken_ground_24v24"]
        self.assertEqual(fam["total_pairs"], 4)
        self.assertEqual(fam["ok_pairs"], 4)
        self.assertEqual(fam["orientations"], {"w": 2, "e": 2})
        self.assertAlmostEqual(fam["metrics"]["aFwdM"]["delta_mean"], 0.0, places=6)
        self.assertTrue(fam["metrics"]["aFwdM"]["descriptive_small_n"])

        # Showcase selector must identify representative, bad_tail, blind fence (#2), left-behind, justified hold (#3)
        sc = res["showcases"]
        self.assertIn("representative", sc)
        self.assertIn("bad_tail", sc)
        self.assertEqual(sc["misleading_protection"]["uid"], 2)
        self.assertEqual(sc["justified_hold"]["uid"], 3)
        self.assertIn("misleading_speed", sc)

        md = tfa.render_markdown(res)
        self.assertIn("No single composite score", md)
        self.assertIn("A1_AssaultL", md)

    def test_failed_run_preservation_and_truncation_detection(self):
        run_dir = make_synthetic_ab_run(self.root, "ab1-fail00000002", repeats=2, same_build=False, fail_last_head=True)
        res = tfa.analyze_runs([run_dir])
        statuses = [m["status"] for m in res["ledger"]]
        self.assertIn("timeout", statuses)
        self.assertEqual(res["families"]["broken_ground_24v24"]["total_pairs"], 4)
        self.assertEqual(res["families"]["broken_ground_24v24"]["ok_pairs"], 3)

        # Truncated [BTF_TICK] line must be caught explicitly
        bad_log = self.root / "trunc.log"
        bad_log.write_text('12:00:00 "[BTF_TICK] [1, 0, [[0, 1.0, 2.0\n', encoding="utf-8")
        parsed = tfa.parse_worker_log(bad_log)
        self.assertGreater(parsed["truncated_lines"], 0)
        self.assertTrue(parsed["parse_errors"])

    def test_second_fight_in_one_log_is_an_error(self):
        log = self.root / "two_fights.log"
        meta = '12:00:00 "[BTF_META] [""broken_ground_24v24_w"",""VR"",""w"",""full"",150,[3000,3000],[1,1,1,1,1,""1.28""]]"\n'
        log.write_text(meta + meta.replace("_w", "_e"), encoding="utf-8")
        parsed = tfa.parse_worker_log(log)
        self.assertEqual(parsed["meta"]["scenario"], "broken_ground_24v24_w")
        self.assertTrue(any("second fight" in e for e in parsed["parse_errors"]), parsed["parse_errors"])

    def test_observer_version_and_leader_line(self):
        log = self.root / "v2.log"
        meta = '12:00:00 "[BTF_META] [""broken_ground_24v24_w"",""VR"",""w"",""full"",150,[3000,3000],[1,1,1,1,1,""1.28""]{}]"\n'
        lead = '12:00:01 "[BTF_LEAD] [1,0.61,0,3,1,[[3,3,3,2,27,64,-1],[4,3,3,4,-1,-1,0]]]"\n'
        perf = '12:00:02 "[BTF_PERF] [""full"",150,150,1,30.1,3.9,34,42,50,62,4521,5.9,27,3.5,-1,-1,-1,-1,-1,[0,5]]"\n'
        log.write_text(meta.format(",2") + lead + perf, encoding="utf-8")
        parsed = tfa.parse_worker_log(log)
        self.assertEqual(parsed["parse_errors"], [])
        self.assertEqual(parsed["meta"]["observer"], 2)
        self.assertEqual((parsed["leads"][0]["leader"], parsed["leads"][0]["t_exact"]), (3, 0.61))
        self.assertEqual(parsed["leads"][0]["units"][1]["form_leader"], 3)
        self.assertIsNone(parsed["perf"]["srch_calls"], "searches that were not timed are not zero searches")
        log.write_text(meta.format(""), encoding="utf-8")
        self.assertEqual(tfa.parse_worker_log(log)["meta"]["observer"], 1)

    def test_runs_of_two_hosts_are_not_pooled(self):
        here, there = ({"run_id": name, "manifest": {"metadata": meta}} for name, meta in (("ab1-a", {}), ("ab1-b", {"host": "second"})))
        with self.assertRaisesRegex(ValueError, "different hosts: ab1-a ran on the machine that gave the command, ab1-b ran on second"):
            tfa.check_poolable([here, there])
        with self.assertRaisesRegex(ValueError, "different hosts"):
            tfa.check_poolable([here], [there])

    def test_runs_of_two_observers_are_not_pooled(self):
        old = make_synthetic_ab_run(self.root, "ab1-aa0000000005", repeats=1, same_build=True)
        new = make_synthetic_ab_run(self.root, "ab1-aa0000000006", repeats=1, same_build=True)
        self.assertEqual(len(tfa.analyze_runs([old, new])["runs"]), 2)
        for log in new.glob("*-s*.log"):
            text = log.read_text(encoding="utf-8")
            log.write_text(re.sub(r'(\[BTF_META\] .*)\]"', r'\1, 2]"', text), encoding="utf-8")
        with self.assertRaisesRegex(ValueError, "different teamfight observer"):
            tfa.analyze_runs([old, new])

    def test_runs_of_different_settings_are_not_pooled(self):
        old, suite, shipped = (make_synthetic_ab_run(self.root, f"ab1-aa000000000{i}", repeats=1, forced=forced) for i, forced in (
            (7, None), (8, {"bcombat_suppressive_fire_duration_infantry": "0.2"}), (9, {})))
        self.assertEqual(len(tfa.analyze_runs([old, suite])["runs"]), 2)
        with self.assertRaisesRegex(ValueError, "different set of forced settings"):
            tfa.analyze_runs([old, shipped])

    def test_a_switch_on_one_side_is_named_and_never_pooled_with_anything_else(self):
        plain, on, again, other = (make_synthetic_ab_run(self.root, f"ab1-ab000000000{i}", repeats=1, forced={}, head_setting=own)
                                   for i, own in enumerate((None, {"bcombat_dev_body": "true"}, {"bcombat_dev_body": "true"}, {"bcombat_dev_other": "true"})))
        result = tfa.analyze_runs([on, again])
        self.assertEqual([r["is_aa"] for r in result["runs"]], [False, False])
        text = tfa.render_markdown(result)
        self.assertIn("| A/B | `0aa4540` | `0aa4540` with bcombat_dev_body=true |", text)
        self.assertIn("each side's own setup · base: nothing of its own · head: bcombat_dev_body=true", text)
        self.assertTrue(tfa.analyze_runs([plain])["runs"][0]["is_aa"])
        for run in (plain, other):
            with self.assertRaisesRegex(ValueError, "different setup of base and head"):
                tfa.analyze_runs([on, run])

    def test_accelerated_teamfight_reports_and_exclusions(self):
        fast = make_synthetic_ab_run(self.root, "fast1-example", clock={"server_fps": 60}, lost_pair=3)
        result = tfa.analyze_runs([fast])
        self.assertTrue(tfa.render_markdown(result).startswith(ba_manifest.ACCELERATED_WARNING))
        self.assertIn("1/8 missions excluded", tfa.render_markdown(result))
        self.assertEqual([m["status"] for m in result["ledger"] if m["pair_index"] == 3],
                         ["partner_excluded", "clock_excluded"])
        family = result["families"]["broken_ground_24v24"]
        self.assertEqual(family["ok_pairs"], 3)
        self.assertEqual(family["metrics"]["aFwdM"]["paired_n"], 3)
        replay = self.root / "replay.html"
        payload = tfr.generate_html([fast], replay)
        self.assertIn("Accelerated", payload["title"])
        self.assertTrue(tfr.validate_replay_against_raw(replay, [fast])["ok"])

    def test_incompatible_clocks_never_enter_teamfight_comparisons(self):
        fast = make_synthetic_ab_run(self.root, "fast1-example", clock={"server_fps": 60}, same_build=False)
        normal = make_synthetic_ab_run(self.root, "ab1-normal", same_build=False)
        with self.assertRaisesRegex(ValueError, "clock time_scale"):
            tfa.analyze_runs([fast, normal])
        for key, value in (("server_fps", 30), ("idle_client", True), ("delays", 3)):
            other = make_synthetic_ab_run(self.root, "fast1-" + key, clock={key: value}, same_build=False)
            with self.assertRaisesRegex(ValueError, "incompatible clock"):
                tfa.analyze_runs([fast, other])
            with self.assertRaisesRegex(ValueError, "incompatible clock"):
                tfa.analyze_runs([fast], minimal_dirs=[other])

    def test_v125_missing_fields_graceful(self):
        run_dir = make_synthetic_ab_run(self.root, "ab1-v12500000003", repeats=1, same_build=False, v125_missing_fields=True)
        res = tfa.analyze_runs([run_dir])
        first_log = res["pairs"][0]["head"]["log"]
        self.assertEqual(first_log["parse_errors"], [])
        self.assertEqual(first_log["meta"]["observables"]["bcombat_version"], "1.25")
        self.assertFalse(first_log["meta"]["observables"]["direct_hop"])

    def test_bootstrap_determinism(self):
        lo1, hi1 = tfa.paired_bootstrap_ci([1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0])
        lo2, hi2 = tfa.paired_bootstrap_ci([1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0])
        self.assertEqual((lo1, hi1), (lo2, hi2))
        self.assertLess(lo1, 4.5)
        self.assertGreater(hi1, 4.5)

    def test_replay_generation_and_raw_validation(self):
        run_dir = make_synthetic_ab_run(self.root, "ab1-rep000000004", repeats=2, same_build=False)
        html_path = self.root / "replay.html"
        tfr.generate_html([run_dir], html_path, title="Unit Test Replay")
        val = tfr.validate_replay_against_raw(html_path, [run_dir])
        self.assertTrue(val["ok"], val)
        self.assertEqual(val["checked_pairs"], 4)
        self.assertEqual(val["checked_missions"], 8)
        self.assertEqual(val["checked_units"], 8 * 16)

    @unittest.skipUnless(shutil.which("node"), "node is not installed: the replay controller is not exercised")
    def test_replay_controller_in_node(self):
        run_dir = make_synthetic_ab_run(self.root, "ab1-rep000000005", repeats=2, same_build=False)
        html_path = self.root / "replay.html"
        tfr.generate_html([run_dir], html_path, title="Unit Test Replay")
        node_bin = shutil.which("node")
        payload, ctrl_js = tfr.extract_embedded_data(html_path)
        js_harness = self.root / "test_ctrl.cjs"
        js_harness.write_text(
            ctrl_js
            + "\nconst assert = require('assert');\n"
            + f"const data = {json.dumps(payload)};\n"
            + """
const c = new BTFReplayController(data);
assert.strictEqual(c.currentPair().pair_key, data.pairs[0].pair_key);
assert.strictEqual(c.viewMode, "side_by_side");
c.togglePlay();
assert.strictEqual(c.playing, true);
c.togglePlay();
assert.strictEqual(c.playing, false);
c.setSpeed(4);
assert.strictEqual(c.speed, 4);
c.setTime(15);
assert.strictEqual(c.t, 15);
c.step(-5);
assert.strictEqual(c.t, 10);
c.setViewMode("head");
assert.strictEqual(c.viewMode, "head");
c.setViewMode("side_by_side");
assert.strictEqual(c.jumpShowcase("misleading_protection"), true);
assert.strictEqual(c.selectedUid, 2);
assert.strictEqual(c.selectedSquad, 0);
const pair = c.currentPair();
const u2 = c.unitAt(pair[c.selectedSide], 2, c.t);
assert(u2 && u2[0] === 2 && u2[6] === 6, "Expected unit #2 in blind stationary mode (6)");
assert.strictEqual(c.jumpShowcase("justified_hold"), true);
assert.strictEqual(c.selectedUid, 3);
const evts3 = c.soldierEvents(pair[c.selectedSide], 3, 0);
assert(evts3.some((e) => e.kind === "hit"), "Expected hit event for soldier #3");
console.log("NODE_CONTROLLER_OK");
""",
            encoding="utf-8",
        )
        proc = subprocess.run([node_bin, str(js_harness)], capture_output=True, text=True, timeout=15)
        self.assertEqual(proc.returncode, 0, proc.stdout + proc.stderr)
        self.assertIn("NODE_CONTROLLER_OK", proc.stdout)


if __name__ == "__main__":
    unittest.main()
