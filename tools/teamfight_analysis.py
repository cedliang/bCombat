#!/usr/bin/env python3
"""Offline paired analysis for bCombat multi-squad teamfight benchmarks.

Reads one or more `ab1-*` or `fast1-*` directories produced by `tools/run_tests.py ab`
(including `manifest.json`, `plan.json`, `rows.csv`, `schedule.json`, and raw
worker RPT logs with `[BTF_*]` records).

Statistical invariants:
- A matched fresh mission pair is the sole independent unit of replication.
- Squads, soldiers, shots and frames are nested observations and are never
  pooled across missions as independent samples.
- Original-roster denominators (e.g., 8/squad, 24/side) are preserved alongside
  survivor counts and conditional timing availability.
- Failed/problem missions are preserved in the Mission Ledger and never hidden.
- Observer ground truth is kept explicitly separate from soldier knowledge and
  labeled proxies. No single composite score is produced.
"""

from __future__ import annotations

import argparse
import csv
import json
import math
import random
import re
import sys
from collections import defaultdict
from pathlib import Path
from statistics import mean, median
from typing import Any, Sequence

TOOLS_DIR = Path(__file__).resolve().parent
if str(TOOLS_DIR) not in sys.path:
    sys.path.insert(0, str(TOOLS_DIR))

from benchmark_analysis import manifest as ba_manifest  # noqa: E402

RE_BTF_LINE = re.compile(r'\[BTF_([A-Z_]+)\]\s+(\[.*\])(?:"\s*$|\s*$)')

METRIC_GROUPS: list[tuple[str, list[tuple[str, str, str]]]] = [
    (
        "Movement fluidity & squad cohesion (observer truth)",
        [
            ("aSync4", "frac", "Original squad >=4/8 advancing concurrently"),
            ("aSync6", "frac", "Original squad >=6/8 advancing concurrently"),
            ("aConcFwd", "soldiers", "Mean original squad members moving forward concurrently"),
            ("aStrideM", "m", "Mean longest uninterrupted purposeful stride per original attacker"),
            ("aShortMv", "frac", "Short movement bouts (<3 m) share"),
            ("aSustStp", "frac", "Alive attacker time in sustained stops (>=4 s)"),
            ("aLagFrac", "frac", "Living attacker time lagging >25 m behind squad median or >30 m behind leader"),
            ("aSlowGn", "m", "Mean across attacker squads of slowest surviving member forward gain"),
            ("aLeadPau", "count", "Leader pauses (>=2 s) while advancing toward objective"),
            ("aFlwPauM", "frac", "Free followers continuing forward during a leader pause"),
            ("aResS", "s", "Time to resume >=5 m forward progress after cover release (conditional)"),
            ("aFwdM", "m", "Mean net forward progress along ordered axis (all original attackers)"),
            ("aLatM", "m", "Mean cumulative lateral travel perpendicular to ordered axis"),
            ("aStaleM", "frac", "Moving time pursuing a stale perceived enemy (>15 m off) or pre-edit axis [proxy]"),
        ],
    ),
    (
        "Cover movement funnel & route obedience (owner log + observer truth)",
        [
            ("covReq", "count", "Admitted cover requests (bcombat_owner_log)"),
            ("covMov", "count", "Cover movement commands issued"),
            ("covArr", "count", "Cover arrivals without hold"),
            ("covHold", "count", "Cover holds entered"),
            ("covAband", "count", "Cover moves abandoned before arrival"),
            ("covPhysM", "frac", "Issued cover moves with >=2 m physical travel within 4 s"),
            ("covProtL", "frac", "Cover landings with observer torso screening >=2/3"),
            ("editPlan", "frac", "Leader expectedDestination matching edited waypoint after route edit"),
            ("editGain", "m", "Mean physical gain along edited axis after route edit"),
        ],
    ),
    (
        "Cover participation vs blind stagnation (observer truth vs soldier knowledge)",
        [
            ("protObs", "frac", "Protected personal observation (observer screened >=2/3 + fresh personal sight)"),
            ("covUseSh", "rds/man", "Primary rounds fired while screened >=2/3 with fresh personal sight"),
            ("covHitLk", "hits/man", "HitPart-linked enemy impacts fired from screened personal-sight cover"),
            ("supRec", "frac", "Screened recovery under suppression >=15 or near-miss <=4 s [proxy]"),
            ("blindSt", "frac", "Blind stationary time behind cover (low suppression, no sight/fire) [proxy]"),
            ("blind12", "frac", "Original combatants with a continuous blind stationary bout >=12 s"),
            ("expIdle", "frac", "Exposed idle time (still, unscreened, no fire/cover move)"),
            ("sightOpp", "frac", "Geometric observer sight opportunity (<=300 m)"),
            ("regSightS", "s", "Time to regain personal sight after blind hold or shift (conditional)"),
            ("regFireS", "s", "Time to regain fire after blind hold or shift (conditional)"),
            ("aEvFire", "frac", "Original attackers who fired at least one round"),
            ("aEvCov", "frac", "Original attackers who ever arrived at a cover hold/position"),
        ],
    ),
    (
        "Casualties, damage & objectives (original-roster denominators)",
        [
            ("aAlive", "frac", "Surviving attackers / original attackers"),
            ("dAlive", "frac", "Surviving defenders / original defenders"),
            ("aDmg", "dmg", "Mean attacker damage across original roster (dead = 1.0)"),
            ("dDmg", "dmg", "Mean defender damage across original roster (dead = 1.0)"),
            ("aObjArr", "frac", "Original attackers reaching within 35 m of squad objective"),
            ("aObjEnd", "count", "Objectives held at window end (>=4 alive attackers outnumbering defenders)"),
        ],
    ),
    (
        "Simulation health, locality, observer overhead & search competition",
        [
            ("simWall", "ratio", "Simulation elapsed / wall-clock elapsed (1.00 = real time)"),
            ("fpsMean", "FPS", "Mean server FPS over observation window"),
            ("ftP95", "ms", "95th percentile server frame time (ms)"),
            ("ftP99", "ms", "99th percentile server frame time (ms)"),
            ("obsMs", "ms", "Mean observer sampling tick duration (ms)"),
            ("srchTot", "count", "Total bcombat_fnc_cover_evaluate calls"),
            ("srchMaxF", "count", "Max competing cover searches in a single frame"),
            ("locSrv", "frac", "Fraction of unit-ticks local to server"),
        ],
    ),
]

ALL_METRIC_KEYS = [key for _, items in METRIC_GROUPS for key, _, _ in items]


def base_scenario_family(scenario: str) -> str:
    if scenario.endswith("_w") or scenario.endswith("_e"):
        return scenario[:-2]
    return scenario


def parse_float(val: Any) -> float | None:
    if val is None:
        return None
    s = str(val).strip()
    if not s or s.lower() in ("na", "unobs", "null", "none"):
        return None
    try:
        v = float(s)
        return None if math.isnan(v) or math.isinf(v) else v
    except ValueError:
        return None


def paired_bootstrap_ci(
    deltas: Sequence[float], *, n_boot: int = 10000, seed: int = 20261222
) -> tuple[float | None, float | None]:
    """Deterministic paired percentile 95% bootstrap interval over mission pairs."""
    n = len(deltas)
    if n == 0:
        return None, None
    if n == 1:
        return deltas[0], deltas[0]
    rng = random.Random(seed)
    means: list[float] = []
    for _ in range(n_boot):
        s = 0.0
        for _ in range(n):
            s += deltas[rng.randrange(n)]
        means.append(s / n)
    means.sort()
    lo = means[int(0.025 * (n_boot - 1))]
    hi = means[int(0.975 * (n_boot - 1))]
    return lo, hi


def parse_worker_log(log_path: Path) -> dict[str, Any]:
    """Parse all [BTF_*] JSON records from one Arma 3 worker RPT log."""
    result: dict[str, Any] = {
        "log_file": log_path.name,
        "meta": None,
        "squads_meta": [],
        "roster": [],
        "objects": [],
        "ticks": defaultdict(dict),  # t_sec -> squad_idx -> list of unit tuples
        "leads": [],  # observer version 2 on: who leads and whom each soldier follows, per squad and frame
        "events": [],
        "unit_summaries": [],
        "squad_summaries": [],
        "perf": None,
        "parse_errors": [],
        "truncated_lines": 0,
    }
    if not log_path.is_file():
        result["parse_errors"].append(f"missing log file: {log_path.name}")
        return result

    with log_path.open("r", encoding="utf-8", errors="replace") as fh:
        for line_no, raw in enumerate(fh, 1):
            if "[BTF_" not in raw:
                continue
            m = RE_BTF_LINE.search(raw.rstrip("\r\n"))
            if not m:
                result["truncated_lines"] += 1
                result["parse_errors"].append(f"{log_path.name}:{line_no}: malformed/truncated BTF line")
                continue
            tag, payload_str = m.group(1), m.group(2)
            # Arma diag_log escapes double quotes inside quoted strings as ""
            clean_json = payload_str.replace('""', '"')
            try:
                data = json.loads(clean_json)
            except json.JSONDecodeError as exc:
                result["truncated_lines"] += 1
                result["parse_errors"].append(f"{log_path.name}:{line_no}: JSON decode error ({tag}): {exc}")
                continue

            if tag == "META":
                if result["meta"] is not None:
                    # Ticks are keyed by time alone, so a second fight in one log would merge into the first.
                    result["parse_errors"].append(
                        f"{log_path.name}:{line_no}: a second fight in one worker log; run teamfight scenarios with --fresh-missions"
                    )
                    break
                result["meta"] = {
                    "scenario": data[0],
                    "world": data[1],
                    "orientation": data[2],
                    "mode": data[3],
                    "window": data[4],
                    "origin": data[5],
                    "observables": {
                        "cover_evaluate": bool(data[6][0]),
                        "task_get_name": bool(data[6][1]),
                        "owner_holds": bool(data[6][2]),
                        "direct_hop": bool(data[6][3]),
                        "lean": bool(data[6][4]),
                        "bcombat_version": data[6][5],
                    },
                    # 1: before the observer logged a number. See BTF_observerVersion in teamfight_observer.sqf.
                    "observer": data[7] if len(data) > 7 else 1,
                }
            elif tag == "SQMETA":
                sq_idx, sq = data[0], data[1]
                result["squads_meta"].append({
                    "index": sq_idx,
                    "name": sq[0],
                    "role": sq[1],
                    "is_atk": bool(sq[2]),
                    "side": sq[3],
                    "combat_mode": sq[4],
                    "formation": sq[5],
                    "init_pos": sq[6],
                    "goal_pos": sq[7],
                    "axis_dir": sq[8],
                    "edit_time": sq[9],
                    "edit_goal_pos": sq[10],
                })
            elif tag == "ROSTER":
                for entry in data:
                    result["roster"].append({
                        "uid": entry[0],
                        "squad": entry[1],
                        "slot": entry[2],
                        "side": entry[3],
                        "is_atk": bool(entry[4]),
                        "classname": entry[5],
                    })
            elif tag == "OBJ":
                for o in data:
                    result["objects"].append({
                        "cls": o[0], "x": o[1], "y": o[2], "dir": o[3],
                        "w": o[4], "l": o[5], "h": o[6], "kind": o[7],
                    })
            elif tag == "TICK":
                t_sec, sq_idx, tuples = int(data[0]), int(data[1]), data[2]
                result["ticks"][t_sec][sq_idx] = tuples
            elif tag == "LEAD":
                result["leads"].append({
                    "t": data[0], "t_exact": data[1], "squad": data[2], "leader": data[3], "waypoint": data[4],
                    "units": [dict(zip(("uid", "form_leader", "formation_leader", "plan_mode", "target", "target_vis",
                                        "forced_speed"), u)) for u in data[5]],
                })
            elif tag == "EVT":
                result["events"].append({
                    "t": data[0], "kind": data[1], "uid": data[2], "data": data[3],
                })
            elif tag == "UNIT_SUM":
                result["unit_summaries"].append({
                    "uid": data[0], "squad": data[1], "is_atk": bool(data[2]),
                    "alive": bool(data[3]), "dmg": data[4], "fwd_m": data[5],
                    "lat_m": data[6], "path_m": data[7], "max_stride_m": data[8],
                    "sust_stop_frac": data[9], "scr_frac": data[10], "prot_obs_frac": data[11],
                    "sup_rec_frac": data[12], "blind_frac": data[13], "max_blind_s": data[14],
                    "exp_idle_frac": data[15], "opp_frac": data[16], "shots": data[17],
                    "useful_shots": data[18], "hit_links": data[19], "cov_hit_links": data[20],
                    "cov_req": data[21], "cov_mov": data[22], "cov_arr": data[23],
                    "cov_hold": data[24], "cov_aband": data[25], "reached_obj": bool(data[26]),
                    "killed_at": data[27], "reg_sight_opp": data[28], "reg_sight_ok": data[29],
                    "reg_fire_opp": data[30], "reg_fire_ok": data[31],
                })
            elif tag == "SQUAD_SUM":
                result["squad_summaries"].append({
                    "index": data[0], "name": data[1], "is_atk": bool(data[2]),
                    "roster_n": data[3], "alive_n": data[4], "sync4": data[5],
                    "sync6": data[6], "conc_fwd": data[7], "lag_frac": data[8],
                    "mean_gain_m": data[9], "slowest_gain_m": data[10], "spread_p90_m": data[11],
                    "lead_pauses": data[12],
                    "flw_pause_move": None if data[13] < 0 else data[13],
                    "edit_plan_ok": None if data[14] < 0 else data[14],
                    "edit_gain_m": None if data[15] < -900 else data[15],
                    "obj_held": bool(data[16]),
                })
            elif tag == "PERF":
                # -1: the fight did not time cover searches, which only the "searches" control does.
                data[14:19] = [None if isinstance(v, (int, float)) and v < 0 else v for v in data[14:19]]
                result["perf"] = {
                    "mode": data[0], "sim_s": data[1], "wall_s": data[2],
                    "sim_wall": data[3], "fps_mean": data[4], "fps_min": data[5],
                    "ft_p50": data[6], "ft_p95": data[7], "ft_p99": data[8],
                    "ft_max": data[9], "frames": data[10],
                    "obs_mean_ms": data[11], "obs_max_ms": data[12], "obs_pct": data[13],
                    "srch_calls": data[14], "srch_max_frame": data[15],
                    "srch_multi_frames": data[16], "srch_mean_ms": data[17],
                    "srch_p95_ms": data[18], "ft_counts": data[19],
                }

    # Convert ticks to sorted list of [t, flattened_units]
    sorted_ticks = []
    for t_sec in sorted(result["ticks"]):
        by_sq = result["ticks"][t_sec]
        units_at_t = []
        for sq_idx in sorted(by_sq):
            units_at_t.extend(by_sq[sq_idx])
        sorted_ticks.append({"t": t_sec, "units": units_at_t})
    result["ticks"] = sorted_ticks
    return result


def load_ab_run(run_dir: Path, *, parse_logs: bool = True) -> dict[str, Any]:
    """Load one benchmark run directory, preserving provenance, health, rows and logs."""
    run_dir = run_dir.resolve()
    manifest = ba_manifest.read_manifest(run_dir)
    meta = (manifest or {}).get("metadata", {})
    rejected = {(m["side"], m["pair"]) for m in meta.get("clock", {}).get("missions", []) if m["reasons"]}
    excluded_pairs = ba_manifest.excluded_pairs(meta)
    plan = json.loads((run_dir / "plan.json").read_text(encoding="utf-8"))
    schedule_path = run_dir / "schedule.json"
    schedule = json.loads(schedule_path.read_text(encoding="utf-8")) if schedule_path.is_file() else None
    report_text = (run_dir / "report.md").read_text(encoding="utf-8") if (run_dir / "report.md").is_file() else ""

    problems: list[str] = []
    m_prob = re.search(r"^- \*\*Run problems \((\d+)\)", report_text, re.M)
    if m_prob:
        problems = re.findall(r"^  - (.+)$", report_text[m_prob.end():], re.M)

    rows: list[dict[str, str]] = []
    with (run_dir / "rows.csv").open("r", encoding="utf-8", newline="") as fh:
        for row in csv.DictReader(fh):
            rows.append(dict(row))

    # Map (build, bench, scenario, rep) -> row and pair_index
    pair_lookup: dict[tuple[str, str, int], int] = {}
    for pair_idx, mapping in enumerate(plan, 1):
        for key, rep in mapping.items():
            bench, scen = key.split("/", 1)
            pair_lookup[(bench, scen, int(rep))] = pair_idx

    missions: list[dict[str, Any]] = []
    launch_by_label = {}
    if schedule:
        for item in schedule.get("launches", []):
            launch_by_label[item["label"]] = item

    # Build mission entries from plan so failed/missing missions are STILL preserved!
    rows_index: dict[tuple[str, str, str, int], dict[str, str]] = {}
    for r in rows:
        rows_index[(r["build"], r["bench"], r["scenario"], int(r["rep"]))] = r

    for pair_idx, mapping in enumerate(plan, 1):
        for key, rep in mapping.items():
            bench, scen = key.split("/", 1)
            for build in ("base", "head"):
                label = f"{build}-s{pair_idx}"
                row = rows_index.get((build, bench, scen, int(rep)))
                launch = launch_by_label.get(label, {})
                log_path = run_dir / f"{label}.log"
                log_data = parse_worker_log(log_path) if (parse_logs and log_path.is_file()) else None
                status = "ok"
                if launch.get("timed_out"):
                    status = "timeout"
                elif launch.get("script_error_count", 0) > 0 or launch.get("failed_count", 0) > 0:
                    status = "error"
                elif row is None:
                    status = "missing_row"
                elif log_data and log_data["parse_errors"]:
                    status = "parse_error"
                elif (build, pair_idx) in rejected:
                    status = "clock_excluded"
                elif pair_idx in excluded_pairs:
                    status = "partner_excluded"

                missions.append({
                    "run_id": run_dir.name,
                    "pair_index": pair_idx,
                    "rep": int(rep),
                    "build": build,
                    "label": label,
                    "bench": bench,
                    "scenario": scen,
                    "family": base_scenario_family(scen),
                    "orientation": "w" if scen.endswith("_w") else ("e" if scen.endswith("_e") else "single"),
                    "status": status,
                    "launch": launch,
                    "row": row,
                    "log": log_data,
                })

    builds_meta = (manifest or {}).get("metadata", {}).get("builds", {})
    return {
        "run_id": run_dir.name,
        "path": str(run_dir),
        "manifest": manifest,
        "schedule": schedule,
        "plan": plan,
        "problems": problems,
        "health": "ok" if not problems else "problems",
        "base_rev": (builds_meta.get("base") or {}).get("revision"),
        "head_rev": (builds_meta.get("head") or {}).get("revision"),
        "base_pbo": (builds_meta.get("base") or {}).get("pbo_sha256"),
        "head_pbo": (builds_meta.get("head") or {}).get("pbo_sha256"),
        "is_aa": bool(
            builds_meta.get("base") and builds_meta.get("head")
            and builds_meta["base"].get("pbo_sha256") == builds_meta["head"].get("pbo_sha256")
            and builds_meta["base"].get("revision") == builds_meta["head"].get("revision")
            and ba_manifest.side_setup(meta, "base") == ba_manifest.side_setup(meta, "head")
        ),
        "setups": {side: ba_manifest.side_setup(meta, side) for side in ba_manifest.SIDES},
        "missions": missions,
    }


def summarize_paired_metric(
    pairs: Sequence[tuple[dict[str, Any], dict[str, Any]]], metric: str
) -> dict[str, Any]:
    """Compute paired mission-level summary with bootstrap 95% CI over mission pairs."""
    base_vals: list[float] = []
    head_vals: list[float] = []
    deltas: list[float] = []
    neg = zero = pos = 0
    for bm, hm in pairs:
        bv = parse_float((bm.get("row") or {}).get(metric))
        hv = parse_float((hm.get("row") or {}).get(metric))
        if bv is not None:
            base_vals.append(bv)
        if hv is not None:
            head_vals.append(hv)
        if bv is not None and hv is not None:
            d = hv - bv
            deltas.append(d)
            if abs(d) < 1e-12:
                zero += 1
            elif d < 0:
                neg += 1
            else:
                pos += 1
    ci_lo, ci_hi = paired_bootstrap_ci(deltas)
    return {
        "metric": metric,
        "total_pairs": len(pairs),
        "base_n": len(base_vals),
        "head_n": len(head_vals),
        "paired_n": len(deltas),
        "base_mean": mean(base_vals) if base_vals else None,
        "base_median": median(base_vals) if base_vals else None,
        "base_min": min(base_vals) if base_vals else None,
        "base_max": max(base_vals) if base_vals else None,
        "head_mean": mean(head_vals) if head_vals else None,
        "head_median": median(head_vals) if head_vals else None,
        "head_min": min(head_vals) if head_vals else None,
        "head_max": max(head_vals) if head_vals else None,
        "delta_mean": mean(deltas) if deltas else None,
        "delta_median": median(deltas) if deltas else None,
        "delta_min": min(deltas) if deltas else None,
        "delta_max": max(deltas) if deltas else None,
        "ci95_lo": ci_lo,
        "ci95_hi": ci_hi,
        "signs": {"neg": neg, "zero": zero, "pos": pos},
        "descriptive_small_n": len(deltas) < 8,
    }


def build_mission_pairs(runs: Sequence[dict[str, Any]]) -> list[dict[str, Any]]:
    """Pair (base, head) missions strictly by (run_id, pair_index, bench, scenario, rep)."""
    grouped: dict[tuple[str, int, str, str, int], dict[str, dict[str, Any]]] = defaultdict(dict)
    for run in runs:
        for m in run["missions"]:
            key = (run["run_id"], m["pair_index"], m["bench"], m["scenario"], m["rep"])
            grouped[key][m["build"]] = m
    pairs = []
    for (run_id, pair_idx, bench, scen, rep), sides in sorted(grouped.items()):
        if "base" in sides and "head" in sides:
            pairs.append({
                "pair_key": f"{run_id}:s{pair_idx}:{scen}:r{rep}",
                "run_id": run_id,
                "pair_index": pair_idx,
                "bench": bench,
                "scenario": scen,
                "family": base_scenario_family(scen),
                "orientation": sides["base"]["orientation"],
                "rep": rep,
                "base": sides["base"],
                "head": sides["head"],
            })
    return pairs


def squad_role_summary(pairs: Sequence[dict[str, Any]]) -> list[dict[str, Any]]:
    """Aggregate per original squad role across missions (each mission has equal weight)."""
    by_role: dict[str, dict[str, list[dict[str, Any]]]] = defaultdict(lambda: {"base": [], "head": []})
    for p in pairs:
        for side in ("base", "head"):
            log = p[side].get("log") or {}
            for sq in log.get("squad_summaries", []):
                by_role[sq["name"]][side].append(sq)
    out = []
    for name in sorted(by_role):
        row: dict[str, Any] = {"squad": name}
        for side in ("base", "head"):
            items = by_role[name][side]
            if not items:
                row[side] = None
                continue
            row[side] = {
                "missions": len(items),
                "alive_mean": mean(x["alive_n"] for x in items),
                "roster_n": items[0]["roster_n"],
                "sync4": mean(x["sync4"] for x in items),
                "conc_fwd": mean(x["conc_fwd"] for x in items),
                "lag_frac": mean(x["lag_frac"] for x in items),
                "mean_gain_m": mean(x["mean_gain_m"] for x in items),
                "slowest_gain_m": mean(x["slowest_gain_m"] for x in items),
                "spread_p90_m": mean(x["spread_p90_m"] for x in items),
                "lead_pauses": mean(x["lead_pauses"] for x in items),
                "obj_held_frac": mean(1.0 if x["obj_held"] else 0.0 for x in items),
            }
        out.append(row)
    return out


def find_peak_time(log: dict[str, Any], uid: int, target_mode: int) -> int:
    """Find a representative timestamp where unit `uid` is in tactical mode `target_mode`."""
    best_t = 30
    best_run = 0
    cur_run = 0
    for tick in log.get("ticks", []):
        matched = False
        for u in tick["units"]:
            if u[0] == uid and u[6] == target_mode:
                matched = True
                break
        if matched:
            cur_run += 1
            if cur_run > best_run:
                best_run = cur_run
                best_t = tick["t"]
        else:
            cur_run = 0
    return best_t


def select_showcases(pairs: Sequence[dict[str, Any]]) -> dict[str, Any]:
    """Identify representative, bad-tail, misleading-protection, misleading-speed and justified-hold cases."""
    ok_pairs = [
        p for p in pairs
        if p["base"]["status"] == "ok" and p["head"]["status"] == "ok"
        and p["base"].get("log") and p["head"].get("log")
        and (p["base"]["log"].get("ticks") or [])
    ]
    if not ok_pairs:
        return {}

    # 1. Representative fight: pair closest to median aFwdM and protObs across ok_pairs.
    fwds = [parse_float((p["base"]["row"] or {}).get("aFwdM")) or 0.0 for p in ok_pairs]
    prots = [parse_float((p["base"]["row"] or {}).get("protObs")) or 0.0 for p in ok_pairs]
    med_fwd = median(fwds)
    med_prot = median(prots)
    fwd_scale = max(10.0, max(fwds) - min(fwds))
    prot_scale = max(0.05, max(prots) - min(prots))

    rep_pair = min(
        ok_pairs,
        key=lambda p: (
            abs(((parse_float((p["base"]["row"] or {}).get("aFwdM")) or 0.0) - med_fwd) / fwd_scale)
            + abs(((parse_float((p["base"]["row"] or {}).get("protObs")) or 0.0) - med_prot) / prot_scale)
        ),
    )

    # 2. Bad tail: highest (aLagFrac + aSustStp + (1 - aAlive)) or lowest aSlowGn across all missions.
    bad_cand = None
    bad_score = -1e9
    for p in ok_pairs:
        for side in ("base", "head"):
            row = p[side]["row"] or {}
            lag = parse_float(row.get("aLagFrac")) or 0.0
            stop = parse_float(row.get("aSustStp")) or 0.0
            alive = parse_float(row.get("aAlive"))
            alive_loss = (1.0 - alive) if alive is not None else 0.0
            slow = parse_float(row.get("aSlowGn")) or 0.0
            sc = lag * 2.0 + stop * 1.5 + alive_loss * 1.2 - slow / 120.0
            if sc > bad_score:
                bad_score = sc
                bad_cand = (p, side, lag, stop, alive_loss, slow)

    # 3. Misleading protection (blind fence): soldier with high screening, high blind stationary time, 0 useful shots.
    blind_cand = None
    blind_score = -1e9
    for p in ok_pairs:
        for side in ("base", "head"):
            log = p[side]["log"]
            for u in log.get("unit_summaries", []):
                sc = (u["scr_frac"] * 1.2 + u["blind_frac"] * 2.0 + min(u["max_blind_s"], 60.0) / 30.0
                      - u["useful_shots"] * 0.25 - u["prot_obs_frac"] * 1.5)
                if u["scr_frac"] >= 0.35 and u["blind_frac"] >= 0.15 and sc > blind_score:
                    blind_score = sc
                    blind_cand = (p, side, u)
    if blind_cand is None:
        # Fallback: highest max_blind_s soldier even if thresholds not met.
        for p in ok_pairs:
            for side in ("base", "head"):
                for u in p[side]["log"].get("unit_summaries", []):
                    if u["max_blind_s"] > blind_score:
                        blind_score = u["max_blind_s"]
                        blind_cand = (p, side, u)

    # 4. Misleading speed (left behind): attacking squad with largest (mean_gain_m - slowest_gain_m) gap.
    left_cand = None
    left_gap = -1e9
    for p in ok_pairs:
        for side in ("base", "head"):
            for sq in p[side]["log"].get("squad_summaries", []):
                if sq["is_atk"]:
                    gap = sq["mean_gain_m"] - sq["slowest_gain_m"]
                    if gap > left_gap:
                        left_gap = gap
                        left_cand = (p, side, sq, gap)

    # 5. Justified cover hold: soldier with modest forward gain but high protected personal obs + useful cover fire.
    hold_cand = None
    hold_score = -1e9
    for p in ok_pairs:
        for side in ("base", "head"):
            for u in p[side]["log"].get("unit_summaries", []):
                sc = u["cov_hit_links"] * 3.0 + u["useful_shots"] * 0.25 + u["prot_obs_frac"] * 4.0 - max(0.0, u["fwd_m"]) / 80.0
                if (u["useful_shots"] > 0 or u["prot_obs_frac"] >= 0.15) and sc > hold_score:
                    hold_score = sc
                    hold_cand = (p, side, u)

    showcases: dict[str, Any] = {
        "representative": {
            "label": "Representative fight",
            "pair_key": rep_pair["pair_key"],
            "side": "base",
            "squad": 0,
            "uid": None,
            "t": 55,
            "reason": (
                f"Closest to median advance ({(rep_pair['base']['row'] or {}).get('aFwdM')} m) "
                f"and protected personal observation ({(rep_pair['base']['row'] or {}).get('protObs')})."
            ),
        }
    }
    if bad_cand:
        p, side, lag, stop, alive_loss, slow = bad_cand
        showcases["bad_tail"] = {
            "label": "Bad tail",
            "pair_key": p["pair_key"],
            "side": side,
            "squad": 0,
            "uid": None,
            "t": 95,
            "reason": (
                f"Worst tail on {side}: lagFrac={lag:.2f}, sustStop={stop:.2f}, "
                f"slowestGain={slow:.1f} m, losses={alive_loss:.0%}."
            ),
        }
    if blind_cand:
        p, side, u = blind_cand
        t_peak = find_peak_time(p[side]["log"], u["uid"], 6)
        showcases["misleading_protection"] = {
            "label": "Misleading protection (blind cover)",
            "pair_key": p["pair_key"],
            "side": side,
            "squad": u["squad"],
            "uid": u["uid"],
            "t": t_peak,
            "reason": (
                f"Soldier #{u['uid']} ({side}, squad {u['squad']}): screened {u['scr_frac']:.0%} of alive time "
                f"yet blind stationary {u['blind_frac']:.0%} (longest bout {u['max_blind_s']:.1f} s) "
                f"with {u['useful_shots']} useful cover shots."
            ),
        }
    if left_cand:
        p, side, sq, gap = left_cand
        showcases["misleading_speed"] = {
            "label": "Misleading speed (laggard gap)",
            "pair_key": p["pair_key"],
            "side": side,
            "squad": sq["index"],
            "uid": None,
            "t": 110,
            "reason": (
                f"Squad {sq['name']} ({side}): mean gain {sq['mean_gain_m']:.1f} m vs slowest survivor "
                f"{sq['slowest_gain_m']:.1f} m (gap {gap:.1f} m, p90 spread {sq['spread_p90_m']:.1f} m)."
            ),
        }
    if hold_cand:
        p, side, u = hold_cand
        t_peak = find_peak_time(p[side]["log"], u["uid"], 4)
        showcases["justified_hold"] = {
            "label": "Justified cover hold (productive fire)",
            "pair_key": p["pair_key"],
            "side": side,
            "squad": u["squad"],
            "uid": u["uid"],
            "t": t_peak,
            "reason": (
                f"Soldier #{u['uid']} ({side}, squad {u['squad']}): fwd gain {u['fwd_m']:.1f} m, "
                f"protected personal obs {u['prot_obs_frac']:.0%}, {u['useful_shots']} useful cover shots "
                f"({u['cov_hit_links']} enemy hits from cover)."
            ),
        }
    return showcases


def check_poolable(runs: Sequence[dict[str, Any]], minimal_runs: Sequence[dict[str, Any]] = ()) -> None:
    """Refuse to pool runs whose fights were not made under the same conditions: another observer (it logs and costs
    something else), another server config (the frame cap) or other forced settings. Comparing two such runs needs two
    reports. The same goes for fights that followed another in one mission and fights in fresh ones."""
    # The overhead comparison deliberately changes observer, but must hold clocks constant.
    inputs = [(r["run_id"], (r.get("manifest") or {}).get("metadata", {})) for r in [*runs, *minimal_runs]]
    ba_manifest.check_clocks(inputs)
    if len({json.dumps(ba_manifest.frame_settings(meta), sort_keys=True) for _, meta in inputs}) > 1:
        raise ValueError("cannot pool runs with different frame settings")
    hosts = {ba_manifest.run_host(meta): name for name, meta in inputs}
    if len(hosts) > 1:
        raise ValueError("cannot pool runs of different hosts: " + ", ".join(f"{name} ran on {host}" for host, name in hosts.items()))
    if (len(runs) > 1 and ba_manifest.accelerated(inputs[0][1]) and any(r["is_aa"] for r in runs)):
        raise ValueError("review each accelerated A/A separately")
    for what, value in (
        ("teamfight observer", lambda r: sorted({m["log"]["meta"].get("observer", 1) for m in r["missions"]
                                                 if m.get("log") and m["log"].get("meta")})),
        ("kind of mission", lambda r: "several scenes chained" if ba_manifest.chained(r["plan"]) else "one scene each"),
        ("server config", lambda r: (r.get("manifest") or {}).get("metadata", {}).get("server_cfg_sha256")),
        ("set of forced settings", lambda r: ba_manifest.forced_settings((r.get("manifest") or {}).get("metadata", {}))),
        ("setup of base and head", lambda r: [r["setups"]["base"] or "none", r["setups"]["head"] or "none"]),
    ):
        seen = {}
        for r in runs:
            seen.setdefault(json.dumps(value(r), sort_keys=True), r["run_id"])
        if len(seen) > 1:
            raise ValueError(f"cannot pool runs with a different {what}: "
                             + ", ".join(f"{run} has {v}" for v, run in seen.items()))


def analyze_runs(run_dirs: Sequence[Path], *, minimal_dirs: Sequence[Path] = ()) -> dict[str, Any]:
    runs = [load_ab_run(p, parse_logs=True) for p in run_dirs]
    minimal_runs = [load_ab_run(p, parse_logs=True) for p in minimal_dirs]
    check_poolable(runs, minimal_runs)
    pairs = build_mission_pairs(runs)

    # Group pairs by exact scenario AND by balanced mirrored family.
    by_scenario: dict[str, list[dict[str, Any]]] = defaultdict(list)
    by_family: dict[str, list[dict[str, Any]]] = defaultdict(list)
    for p in pairs:
        by_scenario[p["scenario"]].append(p)
        by_family[p["family"]].append(p)

    family_summaries: dict[str, Any] = {}
    for fam, fam_pairs in sorted(by_family.items()):
        ok_pairs = [(p["base"], p["head"]) for p in fam_pairs if p["base"]["status"] == "ok" and p["head"]["status"] == "ok"]
        w_cnt = sum(1 for p in fam_pairs if p["orientation"] == "w")
        e_cnt = sum(1 for p in fam_pairs if p["orientation"] == "e")
        metrics = {k: summarize_paired_metric(ok_pairs, k) for k in ALL_METRIC_KEYS}
        family_summaries[fam] = {
            "total_pairs": len(fam_pairs),
            "ok_pairs": len(ok_pairs),
            "orientations": {"w": w_cnt, "e": e_cnt},
            "metrics": metrics,
            "squad_roles": squad_role_summary([p for p in fam_pairs if p["base"]["status"] == "ok" and p["head"]["status"] == "ok"]),
        }

    scenario_summaries: dict[str, Any] = {}
    for scen, sc_pairs in sorted(by_scenario.items()):
        ok_pairs = [(p["base"], p["head"]) for p in sc_pairs if p["base"]["status"] == "ok" and p["head"]["status"] == "ok"]
        scenario_summaries[scen] = {
            "total_pairs": len(sc_pairs),
            "ok_pairs": len(ok_pairs),
            "metrics": {k: summarize_paired_metric(ok_pairs, k) for k in ALL_METRIC_KEYS},
        }

    # Overhead comparison if minimal-observation runs were supplied.
    overhead: dict[str, Any] | None = None
    if minimal_runs:
        min_missions = [
            m for r in minimal_runs for m in r["missions"]
            if m["status"] == "ok" and ((m.get("log") or {}).get("perf") or {}).get("mode") == "minimal"
        ]
        full_missions = [
            m for r in runs for m in r["missions"]
            if m["status"] == "ok" and "broken_ground_24v24" in m["scenario"]
            and ((m.get("log") or {}).get("perf") or {}).get("mode") == "full"
        ]
        def _perf_agg(ms: list[dict[str, Any]]) -> dict[str, Any]:
            perfs = [(m.get("log") or {}).get("perf") for m in ms if (m.get("log") or {}).get("perf")]
            if not perfs:
                return {"missions": len(ms)}
            return {
                "missions": len(perfs),
                "sim_wall_mean": mean(p["sim_wall"] for p in perfs),
                "fps_mean": mean(p["fps_mean"] for p in perfs),
                "ft_p95_mean": mean(p["ft_p95"] for p in perfs),
                "ft_p99_mean": mean(p["ft_p99"] for p in perfs),
                "ft_max_mean": mean(p["ft_max"] for p in perfs),
                "obs_mean_ms": mean(p["obs_mean_ms"] for p in perfs),
                "obs_pct_mean": mean(p["obs_pct"] for p in perfs),
            }
        overhead = {
            "minimal": _perf_agg(min_missions),
            "full": _perf_agg(full_missions),
        }

    # Mission ledger (preserves every run including failures & outliers!).
    ledger = []
    for r in runs:
        for m in r["missions"]:
            row = m.get("row") or {}
            perf = (m.get("log") or {}).get("perf") or {}
            ledger.append({
                "run_id": r["run_id"],
                "pair_index": m["pair_index"],
                "build": m["build"],
                "label": m["label"],
                "scenario": m["scenario"],
                "rep": m["rep"],
                "status": m["status"],
                "launch_index": m["launch"].get("launch_index"),
                "fresh_mission": m["launch"].get("fresh_mission"),
                "wall_s": m["launch"].get("wall_elapsed_s"),
                "boot_s": m["launch"].get("boot_seconds"),
                "sim_wall": row.get("simWall"),
                "fps_mean": row.get("fpsMean"),
                "ft_p95": row.get("ftP95"),
                "ft_p99": row.get("ftP99"),
                "obs_ms": row.get("obsMs"),
                "obs_pct": perf.get("obs_pct"),
                "a_fwd_m": row.get("aFwdM"),
                "a_slow_gn": row.get("aSlowGn"),
                "blind_st": row.get("blindSt"),
                "prot_obs": row.get("protObs"),
                "a_alive": row.get("aAlive"),
                "d_alive": row.get("dAlive"),
                "parse_errors": (m.get("log") or {}).get("parse_errors", []),
            })

    showcases = select_showcases(pairs)
    return {
        "runs": [
            {
                "run_id": r["run_id"],
                "health": r["health"],
                "problems": r["problems"],
                "is_aa": r["is_aa"],
                "base_rev": r["base_rev"],
                "head_rev": r["head_rev"],
                "base_pbo": r["base_pbo"],
                "head_pbo": r["head_pbo"],
                "setups": r["setups"],
                "mission_sha256": (r["manifest"] or {}).get("metadata", {}).get("mission_sha256"),
                "server_cfg_sha256": (r["manifest"] or {}).get("metadata", {}).get("server_cfg_sha256"),
                **({"clock": r["manifest"]["metadata"]["clock"]} if r["manifest"]
                   and "clock" in r["manifest"]["metadata"] else {}),
                "settings": ba_manifest.settings_lines(r["manifest"]["metadata"]) if r["manifest"] else [],
                "schedule": r["schedule"],
            }
            for r in runs
        ],
        "families": family_summaries,
        "scenarios": scenario_summaries,
        "overhead": overhead,
        "ledger": ledger,
        "showcases": showcases,
        "pairs": pairs,
    }


def fmt(v: float | None, digits: int = 2) -> str:
    if v is None:
        return "na"
    return f"{v:.{digits}f}"


def fmt_delta(v: float | None, digits: int = 2) -> str:
    if v is None:
        return "na"
    return f"{v:+.{digits}f}"


def render_markdown(result: dict[str, Any]) -> str:
    lines: list[str] = ["# Multi-squad teamfight paired analysis", ""]
    if any(ba_manifest.accelerated(r) for r in result["runs"]):
        lines[:0] = [ba_manifest.ACCELERATED_WARNING, ""]
    lines.append(
        "> **Method note:** Every estimate uses the matched fresh **mission pair** as the unit of replication. "
        "Soldiers, squads, shots and frames are nested inside missions. Original-roster denominators are preserved. "
        "Observer ground truth is separated from soldier knowledge; proxies are labeled explicitly. No single composite score is computed."
    )
    lines.append("")

    # 1. Provenance & scheduling
    lines.append("## Provenance & scheduling")
    lines.append("")
    lines.append("| Run ID | Role | Base rev | Head rev | Health | World | Fresh missions | Randomized order | Seed |")
    lines.append("| --- | --- | --- | --- | --- | --- | --- | --- | --- |")
    for r in result["runs"]:
        sch = r.get("schedule") or {}
        role = "A/A" if r["is_aa"] else "A/B"
        brev, hrev = (f"`{(r[f'{side}_rev'] or '?')[:7]}`" + (f" with {setup.replace('+', ', ')}" if setup else "")
                      for side, setup in r["setups"].items())
        lines.append(
            f"| `{r['run_id']}` | {role} | {brev} | {hrev} | {r['health']} | "
            f"{sch.get('world', 'VR')} | {sch.get('fresh_missions', '?')} | "
            f"{sch.get('randomize_order', '?')} | {sch.get('order_seed', '-')} |"
        )
    lines.append("")
    for r in result["runs"]:
        lines.extend(f"- `{r['run_id']}` {line}" for line in r.get("settings", []) + ba_manifest.clock_lines(r))
    lines.append("")

    # 2. Observer overhead comparison (when supplied)
    if result.get("overhead"):
        ov = result["overhead"]
        lines.append("## Observer overhead comparison (full vs minimal observation)")
        lines.append("")
        lines.append("| Mode | Missions | sim/wall | FPS mean | ft p95 (ms) | ft p99 (ms) | ft max (ms) | Obs tick (ms) | Obs wall % |")
        lines.append("| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |")
        for key in ("minimal", "full"):
            d = ov.get(key) or {}
            lines.append(
                f"| {key} | {d.get('missions', 0)} | {fmt(d.get('sim_wall_mean'))} | "
                f"{fmt(d.get('fps_mean'), 1)} | {fmt(d.get('ft_p95_mean'), 1)} | "
                f"{fmt(d.get('ft_p99_mean'), 1)} | {fmt(d.get('ft_max_mean'), 1)} | "
                f"{fmt(d.get('obs_mean_ms'))} | {fmt(d.get('obs_pct_mean'))}% |"
            )
        lines.append("")

    # 3. Balanced family summaries
    for fam, fdata in result["families"].items():
        orients = fdata["orientations"]
        lines.append(
            f"## Family: `{fam}` ({fdata['ok_pairs']}/{fdata['total_pairs']} healthy matched mission pairs; "
            f"orientations _w={orients['w']}, _e={orients['e']})"
        )
        lines.append("")
        if fdata["ok_pairs"] < 8:
            lines.append("_Note: fewer than 8 matched mission pairs; paired bootstrap 95% intervals below are descriptive only._")
            lines.append("")
        for group_title, items in METRIC_GROUPS:
            lines.append(f"### {group_title}")
            lines.append("")
            lines.append("| Metric | Unit | Base mean [min..max] | Head mean [min..max] | Paired Δ mean | Paired 95% CI | Signs (-/=/+) | n/M |")
            lines.append("| --- | --- | ---: | ---: | ---: | ---: | :---: | ---: |")
            for key, unit_lbl, _desc in items:
                s = fdata["metrics"][key]
                b_str = f"{fmt(s['base_mean'])} [{fmt(s['base_min'])}..{fmt(s['base_max'])}]" if s["base_n"] else "na"
                h_str = f"{fmt(s['head_mean'])} [{fmt(s['head_min'])}..{fmt(s['head_max'])}]" if s["head_n"] else "na"
                ci_str = f"[{fmt_delta(s['ci95_lo'])}, {fmt_delta(s['ci95_hi'])}]" if s["paired_n"] else "na"
                sg = s["signs"]
                lines.append(
                    f"| `{key}` | {unit_lbl} | {b_str} | {h_str} | {fmt_delta(s['delta_mean'])} | "
                    f"{ci_str} | {sg['neg']}-/{sg['zero']}=/{sg['pos']}+ | {s['paired_n']}/{s['total_pairs']} |"
                )
            lines.append("")

        if fdata["squad_roles"]:
            lines.append(f"### Per-original-squad role breakdown (`{fam}`)")
            lines.append("")
            lines.append("| Squad | Missions | Base alive | Head alive | Base sync4 | Head sync4 | Base gain (m) | Head gain (m) | Base slowest (m) | Head slowest (m) | Base lag | Head lag |")
            lines.append("| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |")
            for sq in fdata["squad_roles"]:
                b, h = sq["base"] or {}, sq["head"] or {}
                lines.append(
                    f"| `{sq['squad']}` | {b.get('missions', 0)} | "
                    f"{fmt(b.get('alive_mean'), 1)}/{b.get('roster_n', 8)} | "
                    f"{fmt(h.get('alive_mean'), 1)}/{h.get('roster_n', 8)} | "
                    f"{fmt(b.get('sync4'))} | {fmt(h.get('sync4'))} | "
                    f"{fmt(b.get('mean_gain_m'), 1)} | {fmt(h.get('mean_gain_m'), 1)} | "
                    f"{fmt(b.get('slowest_gain_m'), 1)} | {fmt(h.get('slowest_gain_m'), 1)} | "
                    f"{fmt(b.get('lag_frac'))} | {fmt(h.get('lag_frac'))} |"
                )
            lines.append("")

    # 4. Showcase sequences
    if result.get("showcases"):
        lines.append("## Representative, bad-tail & misleading-metric sequences")
        lines.append("")
        for key, item in result["showcases"].items():
            lines.append(
                f"- **{item['label']}** (`{item['pair_key']}`, side=`{item['side']}`, "
                f"squad={item['squad']}, uid={item['uid']}, t≈{item['t']} s): {item['reason']}"
            )
        lines.append("")

    # 5. Mission ledger (preserving failures & outliers)
    lines.append("## Mission ledger (all executed missions, failures preserved)")
    lines.append("")
    lines.append("| Run | Pair | Build | Scenario | Rep | Launch # | Status | Wall (s) | sim/wall | FPS | ft p95 | aFwdM | aSlowGn | blindSt | protObs | aAlive | dAlive |")
    lines.append("| --- | ---: | --- | --- | ---: | ---: | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |")
    for m in result["ledger"]:
        lines.append(
            f"| `{m['run_id']}` | s{m['pair_index']} | {m['build']} | `{m['scenario']}` | {m['rep']} | "
            f"{m['launch_index'] if m['launch_index'] is not None else '-'} | {m['status']} | "
            f"{fmt(parse_float(m['wall_s']), 1)} | {m['sim_wall'] or 'na'} | {m['fps_mean'] or 'na'} | "
            f"{m['ft_p95'] or 'na'} | {m['a_fwd_m'] or 'na'} | {m['a_slow_gn'] or 'na'} | "
            f"{m['blind_st'] or 'na'} | {m['prot_obs'] or 'na'} | {m['a_alive'] or 'na'} | {m['d_alive'] or 'na'} |"
        )
    lines.append("")
    return "\n".join(lines)


def strip_heavy_ticks(result: dict[str, Any]) -> dict[str, Any]:
    """Return JSON-serializable summary without full per-second ticks (use --parsed for replay data)."""
    compact = dict(result)
    compact.pop("pairs", None)
    return compact


def main(argv: Sequence[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("runs", nargs="+", type=Path, help="One or more benchmark run directories.")
    parser.add_argument("--minimal", nargs="*", type=Path, default=[], help="Optional minimal-observation benchmark run directories.")
    parser.add_argument("--report", type=Path, help="Write Markdown paired report to PATH.")
    parser.add_argument("--json", dest="json_out", type=Path, help="Write summary JSON to PATH.")
    parser.add_argument("--parsed", type=Path, help="Write full parsed replay dataset JSON to PATH.")
    args = parser.parse_args(argv)

    try:
        result = analyze_runs(args.runs, minimal_dirs=args.minimal)
    except (ValueError, OSError) as error:
        parser.error(str(error))
    md = render_markdown(result)
    # The mod's own action records of these fights, where the builds wrote them (tools/action_records.py).
    import action_records
    try:
        funnel = action_records.report(args.runs, or_nothing=True)
    except action_records.RecordError as error:
        funnel = f"Refused: {error}\n"
    if funnel:
        md += "\n# Action records: the funnel of each action, by scene and build\n\n" + funnel
    if args.report:
        args.report.parent.mkdir(parents=True, exist_ok=True)
        args.report.write_text(md, encoding="utf-8")
    else:
        print(md)
    if args.json_out:
        args.json_out.parent.mkdir(parents=True, exist_ok=True)
        args.json_out.write_text(json.dumps(strip_heavy_ticks(result), indent=2) + "\n", encoding="utf-8")
    if args.parsed:
        args.parsed.parent.mkdir(parents=True, exist_ok=True)
        args.parsed.write_text(json.dumps(result, separators=(",", ":")) + "\n", encoding="utf-8")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
