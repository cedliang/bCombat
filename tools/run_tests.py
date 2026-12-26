#!/usr/bin/env python3
"""bCombat headless Arma 3 automated test runner (Docker + pure-Python PBO packer).

Subcommands:
  run (default)  Build bCombat with HEMTT, pack per-shard VR test mission PBOs,
                 launch one or more ephemeral BrettMayson/Arma3Server containers
                 in parallel (`-j N` / `-j auto`), and verify both SQF assertions
                 and zero Arma 3 runtime script errors.
  ab             Build two git refs (or the working tree), run the opt-in benchmark
                 scenarios against each in parallel containers, and write a
                 Markdown comparison, raw CSV rows, worker plan and run manifest.
  pool           Start, inspect or stop optional warm SQF iteration workers.
  seed           One-time interactive seeding of the persistent named Docker volume
                 via native `/steamcmd/steamcmd.sh` for Arma 3 Dedicated Server
                 (233780) and CBA_A3 Workshop (450814997).
  self-test      Offline deterministic validation of PBO packing (round-tripped
                 through `hemtt utils pbo inspect` & `unpack`), shard planning,
                 and RPT log parsing.
"""

from __future__ import annotations

import argparse
from collections import Counter
import csv
from concurrent.futures import ThreadPoolExecutor, wait, FIRST_COMPLETED
import dataclasses
from datetime import datetime, timezone
import getpass
import hashlib
import json
import os
import queue
import random
import re
import shutil
import struct
import subprocess
import sys
import tarfile
import tempfile
import threading
import time
import uuid
from pathlib import Path
from statistics import median
from typing import Iterable, Sequence

if __package__:
    from . import benchmark_clock
    from . import remote_node
    from . import run_conditions as conditions
    from . import warm_pool
    from .benchmark_analysis import manifest as artifacts
    from .benchmark_analysis.tables import comparison_cells, format_summary, summarize_values
    from .harness_scheduler import Admission, Cancelled, Capacity, exclusive, host_capacity, resources
else:
    import benchmark_clock
    import remote_node
    import run_conditions as conditions
    import warm_pool
    from benchmark_analysis import manifest as artifacts
    from benchmark_analysis.tables import comparison_cells, format_summary, summarize_values
    from harness_scheduler import Admission, Cancelled, Capacity, exclusive, host_capacity, resources

REPO_ROOT = Path(__file__).resolve().parent.parent
HARNESS_DIR = REPO_ROOT / "tools" / "test_harness"
MISSION_SRC_DIR = HARNESS_DIR / "bcombat_test.VR"
INIT_SERVER_PATH = MISSION_SRC_DIR / "initServer.sqf"
SERVER_CFG_PATH = HARNESS_DIR / "server.cfg"
SHARD_PLAN_PATH = HARNESS_DIR / "shard_plan.json"
CBA_PRESET_PATH = HARNESS_DIR / "cba_preset.html"
HEMTT_BUILD_DIR = REPO_ROOT / ".hemttout" / "build"
TEST_OUT_DIR = REPO_ROOT / ".hemttout" / "test"
MISSION_PBO_PATH = TEST_OUT_DIR / "bcombat_test.VR.pbo"
TIMINGS_CACHE_PATH = TEST_OUT_DIR / "timings.json"
HISTORY_PATH = TEST_OUT_DIR / "history.jsonl"

DEFAULT_IMAGE = "ghcr.io/brettmayson/arma3server/arma3server:latest"
DEFAULT_VOLUME = "bcombat_arma3_test"
DEFAULT_TIMEOUT = 120


def shard_timeout(explicit: int | None, est_seconds: float, floor: int, margin: int = 60) -> int:
    """Per-container deadline: an explicit `--timeout` wins; otherwise twice the shard's expected
    in-mission time plus boot margin, never below `floor`. A fixed default cut off long shards."""
    if explicit is not None:
        return int(explicit)
    return max(floor, int(margin + 2.0 * max(0.0, est_seconds)))


SUBCOMMANDS = {"pool", "run", "ab", "seed", "self-test", "shard-plan"}

# Tests that interact with Headless Client `HC1` when `--hc` is enabled.
# Kept together on the HC-enabled shard during parallel execution so other shards
# skip the redundant HC1 process and 4s client boot delay.
HC_TESTS: tuple[str, ...] = (
    "test_settings_init",
    "test_hc_locality",
    "test_hc_cover_launch",
    "test_hc_long_strides",
    "test_hc_combat_order",
    "test_hc_cover_convention",
    "test_hc_attack_codex",
    "test_hc_steady_travel",
    "test_hc_action_records",
    "test_hc_corner",
    "test_hc_skill_baseline",
    "test_hc_framework_guards",
    "test_hc_order_ends_pause",
    "test_mp_hearing",
)

# Baseline test weights (seconds) for LPT shard balancing before timings.json is populated.
DEFAULT_TEST_WEIGHTS: dict[str, float] = {
    # Initial estimates until this checkout has local samples.
    "test_contact_cover": 22.0,
    "test_contact_cover_hold": 12.0,
    "test_contact_cover_guards": 10.0,
    "test_wall_route": 22.0,
    "test_hop_ends": 37.0,
    "test_house_walls": 11.0,
    "test_halt_cover": 30.0,
    "test_halt_position": 9.0,
    "test_opening": 9.0,
    "test_fallback_scope": 34.0,
    "test_edge_response": 14.0,
    "test_lean": 12.0,
    "test_halt_cover_leader": 15.0,
    "test_halt_cover_guards": 33.0,
    "test_hc_locality": 70.0,
    "test_initiative": 62.0,
    "test_lof_safety": 23.0,
    "test_lof_safety_crossing": 31.0,
    "test_halt_player_squad": 52.5,
    "test_initiative_guards": 46.5,
    "test_ownership": 44.5,
    "test_ownership_fight": 34.0,
    "test_ownership_fight_leader": 24.0,
    "test_task_invariants": 41.0,
    "test_phase2_cover_stance": 40.5,
    "test_t9_suppression": 38.0,
    "test_fire_pause": 31.0,
    "test_fire_pause_ownership": 5.0,
    "test_order_ends_pause": 28.0,
    "test_hc_order_ends_pause": 24.0,
    "test_cover_hold": 27.0,
    "test_cover_reassessment": 20.0,
    "test_successive_cover": 14.0,
    "test_voluntary_positioning": 14.0,
    "test_cover_route": 18.0,
    "test_evidence": 8.0,
    "test_contact_loss": 20.0,
    "test_chase_orders": 6.0,
    "test_search_return": 10.0,
    "test_peek_return": 10.0,
    "test_peek_completion": 12.0,
    "test_peek_arrival": 8.0,
    "test_waypoint_activation": 10.0,
    "test_recovery_measurements": 3.0,
    "test_formation_refresh": 15.0,
    "test_long_strides": 60.0,
    "test_combat_order": 90.0,
    "test_combat_order_fire": 58.0,
    "test_hearing_evidence": 22.0,
    "test_close_awareness": 6.0,
    "test_perception": 24.0,
    "test_tasks": 20.0,
    "test_combat_stress": 17.5,
    "test_ownership_rules": 15.0,
    "test_cover_launch": 22.0,
    "test_cover_cooldown": 6.0,
    "test_wounded_cover_time": 45.0,
    "test_cover_launch_waypoints": 35.0,
    "test_cover_convention": 31.0,
    "test_cover_followers": 24.0,
    "test_cover_behind_leader": 38.0,
    "test_cover_run_interrupted": 20.0,
    "test_hc_cover_launch": 35.0,
    "test_hc_long_strides": 60.0,
    "test_hc_combat_order": 50.0,
    "test_hc_cover_convention": 43.0,
    "test_hc_attack_codex": 30.0,
    "test_hc_steady_travel": 14.0,
    "test_hc_action_records": 20.0,
    "test_hc_corner": 45.0,
    "test_action_records": 30.0,
    "test_blind_hold_trace": 12.0,
    "test_blind_hold": 53.0,
    "test_sight_memory": 40.0,
    "test_corner_watch": 60.0,
    "test_look_memory": 90.0,
    "test_blind_rise": 85.0,
    "test_hc_skill_baseline": 42.0,
    "test_hc_framework_guards": 45.0,
    "test_smoke_evidence": 7.0,
    "test_smoke_scores": 1.0,
    "test_smoke_decision": 6.0,
    "test_smoke_release": 9.0,
    "test_throwables": 14.0,
    "test_throw_over_wall": 14.0,
    "test_c3_direct_hop": 40.0,
    "test_c3_hop_guards": 30.0,
    "test_framework_guards": 45.0,
    "test_leaderless_cover": 40.0,
    "test_leaderless_motion": 45.0,
    "test_body_orders": 35.0,
    "test_cover_lock": 6.0,
    "test_frame_watch": 8.0,
    "test_c3_hop_extensions": 60.0,
    "test_hop_motion": 14.0,
    "test_wounded_hop": 25.0,
    "test_hop_silent_handler": 25.0,
    "test_moving_start": 75.0,
    "test_upright_start": 55.0,
    "test_screened_stop": 45.0,
    "test_walk_arrival": 60.0,
    "test_step": 25.0,
    "test_corner_find": 4.0,
    "test_corner_claims": 6.0,
    "test_corner_silent_handler": 65.0,
    "test_corner": 55.0,
    "test_corner_moment": 65.0,
    "test_corner_guard": 45.0,
    "test_corner_others": 50.0,
    "test_corner_orders": 60.0,
    "test_corner_permission": 50.0,
    "test_corner_handover": 50.0,
    "test_step_limits": 25.0,
    "test_cover_slope": 25.0,
    "test_attack_cover": 55.0,
    "test_attack_codex": 16.0,
    "test_cover_decide": 12.0,
    "test_evade_posture": 12.0,
    "test_grenade_evade": 15.0,
    "test_halt_cover_rules": 11.5,
    "test_halt_keep": 65.0,
    "test_cover_intents": 11.0,
    "test_cover_path": 3.0,
    "test_steady_travel": 45.0,
    "test_overlay_paths": 40.0,
    "test_overlay_routines": 8.0,
    "test_long_frame_retry": 6.0,
    "test_long_frame_landing": 8.0,
    "test_suppression_fsm": 11.0,
    "test_skill_baseline": 27.0,
    "test_alertness": 8.0,
    "test_mp_hearing": 7.5,
    "test_evasive_cover": 7.0,
    "test_fire_bearing": 6.0,
    "test_hold_fire": 6.0,
    "test_fire_order": 18.0,
    "test_bullet_sensor": 2.5,
    "test_mission_compat": 1.0,
    "test_smoke_init": 0.9,
    "test_cover_geometry": 0.8,
    "test_waypointless_movement": 0.6,
    "test_danger_queue": 0.5,
    "test_degradation": 0.5,
    "test_settings_init": 0.5,
}
DEFAULT_UNKNOWN_TEST_WEIGHT = 5.0
HC_BOOT_OVERHEAD_WEIGHT = 4.0

# Structured test log markers emitted by initServer.sqf.
# Arma 3 `diag_log` wraps logged strings in double quotes; strip optional trailing quote.
RE_SUITE_START = re.compile(r"\[BCOMBAT_TEST\]\s+SUITE_START\b")
RE_PASS = re.compile(r'\[BCOMBAT_TEST\]\s+PASS\s+(.+?)"?\s*$')
RE_FAIL = re.compile(r'\[BCOMBAT_TEST\]\s+FAIL\s+(.+?)"?\s*$')
RE_SKIP = re.compile(r'\[BCOMBAT_TEST\]\s+SKIP\s+(.+?)"?\s*$')
# Each failed assertion in full, in numbered parts (the RPT cuts the one-line FAIL summary at about 1 kB).
RE_DETAIL = re.compile(r'\[BCOMBAT_TEST\]\s+DETAIL\s+(\S+)\s+(\d+)\.(\d+)/(\d+):\s?(.*?)"?\s*$')
RE_SUITE_DONE = re.compile(
    r"\[BCOMBAT_TEST\]\s+SUITE_DONE\s+total=(\d+)\s+passed=(\d+)\s+failed=(\d+)\s+skipped=(\d+)"
)
RE_REGISTERED_TEST = re.compile(r'\[\s*"(test_[A-Za-z0-9_]+)"\s*,\s*"tests\\[^"]+\.sqf"\s*\]')
RE_REGISTERED_BENCH = re.compile(r'\[\s*"(bench_[A-Za-z0-9_]+)"\s*,\s*"bench\\[^"]+\.sqf"\s*\]')
# Metric rows emitted by bench/helpers.sqf (BCB_emit): space-separated key=value pairs.
RE_BENCH_ROW = re.compile(r'\[BCOMBAT_BENCH\]\s+(.+?)"?\s*$')
BENCH_ID_KEYS: tuple[str, ...] = ("bench", "scenario", "trial", "rep")
# The settings record (initServer.sqf): what differs from the shipped defaults at boot and in each scenario, and the defaults.
RE_SETTINGS = re.compile(r"\[BCOMBAT_TEST\]\s+(SETTINGS|DEFAULTS)\s+(\S+)\s+(.*\S)\s*$")
SETTINGS_FILE = "cba_settings.sqf"
DEFAULT_AB_TIMEOUT = 600


# Arma 3 runtime script error / warning patterns.
SCRIPT_ERROR_PATTERNS: tuple[re.Pattern[str], ...] = (
    re.compile(r"Error in expression\b"),
    re.compile(r"Error Undefined variable\b"),
    re.compile(r"Error Type "),
    re.compile(r"Error Zero divisor\b"),
    re.compile(r"Error Generic error\b"),
    re.compile(r"Error Foreign error\b"),
    re.compile(r"Script .+ not found\b"),
    re.compile(r"Warning Message:"),
)

# Narrow allowlist for known benign Arma 3 2.22 Linux Dedicated Server engine boot warnings
# emitted during pre-init before any mission is loaded. All other `Warning Message:` lines fail.
BENIGN_ENGINE_WARNINGS: tuple[re.Pattern[str], ...] = (
    re.compile(
        r"Warning Message: You cannot play/edit this mission; it is dependent on downloadable content that has been deleted\.\\na3_characters_f\s*$"
    ),
)

RE_WORKSHOP_ID = re.compile(r"steamcommunity\.com/sharedfiles/filedetails/\?id=(\d+)")


@dataclasses.dataclass
class TestReport:
    suite_started: bool = False
    suite_done: bool = False
    passed: list[str] = dataclasses.field(default_factory=list)
    failed: list[str] = dataclasses.field(default_factory=list)
    skipped: list[str] = dataclasses.field(default_factory=list)
    script_errors: list[str] = dataclasses.field(default_factory=list)
    reported_total: int | None = None
    reported_passed: int | None = None
    reported_failed: int | None = None
    reported_skipped: int | None = None
    timed_out: bool = False

    def is_success(self, *, require_hc: bool = False) -> bool:
        if self.timed_out or not self.suite_done:
            return False
        if self.failed or self.script_errors:
            return False
        if len(self.passed) <= 0:
            return False
        if self.reported_failed is not None and self.reported_failed != 0:
            return False
        if self.reported_passed is not None and self.reported_passed <= 0:
            return False
        if require_hc and "test_hc_locality" not in self.passed:
            return False
        return True


@dataclasses.dataclass
class ShardSpec:
    index: int
    tests: list[str]
    use_hc: bool
    est_weight: float


@dataclasses.dataclass
class ShardResult:
    spec: ShardSpec
    container_name: str
    elapsed: float
    report: TestReport
    captured_lines: list[str]
    timings: dict[str, float]
    boot_seconds: float | None = None
    # One entry per finished test: verdict, position, mission PERF fields, container stalls (run_conditions).
    tests: list[dict] = dataclasses.field(default_factory=list)
    started_wall: float | None = None
    started_utc: str | None = None
    finished_utc: str | None = None
    launch_index: int | None = None
    # CPU seconds the container had used when the mission started (cgroup v2), the cost of booting it.
    boot_cpu_seconds: float | None = None
    # The most the container took: memory without cached files, and CPUs over ten seconds of the mission (cgroup v2).
    peak_gib: float | None = None
    peak_cores: float | None = None
    cpu_seconds: float | None = None
    # The kernel's own memory peak for the container, cached files included. Read for runs with a benchmark clock.
    peak_bytes: int | None = None
    # The machine that ran it (run_conditions.environment), or None for this one.
    environment: dict | None = None


def _utc_now() -> str:
    return datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%S.%fZ")


def validate_world_name(world: str) -> str:
    value = (world or "VR").strip()
    if not re.fullmatch(r"[A-Za-z0-9_]+", value):
        raise RuntimeError(f"Invalid --world value {world!r}; expected letters, digits or underscores.")
    return value


def world_mount_name(world: str) -> str:
    return f"bcombat_test.{validate_world_name(world)}.pbo"


def parse_registered_tests(init_server_path: Path = INIT_SERVER_PATH) -> list[str]:
    """Read the ordered list of registered test names from initServer.sqf."""
    content = init_server_path.read_text(encoding="utf-8")
    tests: list[str] = []
    for match in RE_REGISTERED_TEST.finditer(content):
        name = match.group(1)
        if name not in tests:
            tests.append(name)
    if not tests:
        raise RuntimeError(f"No registered tests found in {init_server_path}")
    return tests


def parse_registered_bench(init_server_path: Path = INIT_SERVER_PATH, *, world: str = "VR") -> list[str]:
    """Read the ordered list of opt-in benchmark names from initServer.sqf for a world."""
    content = init_server_path.read_text(encoding="utf-8")
    world_name = validate_world_name(world)
    var_name = "_bench" if world_name.lower() == "vr" else f"_bench_{world_name.lower()}"
    block = re.search(rf"^private {re.escape(var_name)} = \[\n(.*?)^\];", content, re.M | re.S)
    if block is None:
        return []
    names: list[str] = []
    for match in RE_REGISTERED_BENCH.finditer(block.group(1)):
        if match.group(1) not in names:
            names.append(match.group(1))
    return names


def filter_tests(tests: Sequence[str], expr: str | None) -> list[str]:
    """Filter test names by comma-separated case-insensitive substrings."""
    if not expr:
        return list(tests)
    tokens = [tok.strip().lower() for tok in expr.split(",") if tok.strip()]
    if not tokens:
        return list(tests)
    selected = [t for t in tests if any(tok in t.lower() for tok in tokens)]
    if not selected:
        raise RuntimeError(
            f"Filter `{expr}` matched 0 tests. Available: {', '.join(tests)}"
        )
    return selected


def wide_open(raw: str | int | None) -> bool:
    """No number given: the queue decides mission by mission how many run side by side (harness_scheduler.py)."""
    return str(raw or "auto").lower() == "auto"


def run_capacity(args) -> Capacity:
    """The machine the servers will run on: this one, or the one --on names."""
    node = remote_node.wanted(args)
    return node.capacity if node else host_capacity()


def resolve_jobs(raw: str | int, *, bench=False, host: Capacity | None = None) -> int:
    """How many missions to share the work out over. `auto` is what the machine could hold at this moment."""
    try:
        value = 0 if str(raw).lower() == "auto" else int(raw)
    except ValueError as exc:
        raise RuntimeError(f"Invalid --jobs value {raw}") from exc
    if value < 0:
        raise RuntimeError("--jobs must be positive or auto")
    if value:
        return value
    host = host or host_capacity()
    return host.automatic if bench else min(host.automatic, max(1, host.cpus * 3 // 2))


def load_test_weights(cache_path: Path = TIMINGS_CACHE_PATH) -> dict[str, float]:
    """Load test duration weights, preferring measured timings over static defaults."""
    weights = dict(DEFAULT_TEST_WEIGHTS)
    try:
        if cache_path.is_file():
            raw = json.loads(cache_path.read_text(encoding="utf-8"))
            if isinstance(raw, dict):
                for key, val in raw.items():
                    # Pre-split measurements combine cases now assigned to different shards.
                    if "server_boot" not in raw and key in (
                        "test_halt_cover", "test_hc_locality", "test_lof_safety", "test_ownership_fight"
                    ):
                        continue
                    if isinstance(key, str) and isinstance(val, (int, float)) and val >= 0:
                        weights[key] = float(val)
    except (OSError, ValueError):
        pass
    return weights


def save_test_weights(measured: dict[str, float], cache_path: Path = TIMINGS_CACHE_PATH) -> None:
    """Median of the last five passes. Publish atomically across simultaneous runs."""
    if not measured:
        return
    history = cache_path.with_suffix(".history.json")
    try:
        with exclusive(cache_path.with_suffix(".lock")):
            existing = load_test_weights(cache_path)
            try:
                samples = json.loads(history.read_text())
                if not isinstance(samples, dict):
                    samples = {}
            except (OSError, ValueError):
                samples = {}
            for key, value in measured.items():
                if value < 0:
                    continue
                recent = samples.get(key, [])
                if not isinstance(recent, list):
                    recent = []
                recent = [x for x in recent if isinstance(x, (int, float)) and x >= 0]
                samples[key] = recent[-4:] + [round(value, 2)]
                existing[key] = round(median(samples[key]), 2)
            for path, data in ((history, samples), (cache_path, existing)):
                tmp = path.with_suffix(".tmp")
                tmp.write_text(json.dumps(data, indent=2, sort_keys=True) + "\n")
                tmp.replace(path)
    except OSError:
        pass


def partition_tests(
    tests: Sequence[str],
    jobs: int,
    *,
    enable_hc: bool = False,
    weights: dict[str, float] | None = None,
    boot_width: int | None = None,
    boot_seconds: float = 0,
) -> list[ShardSpec]:
    """Partition tests across up to `jobs` balanced shards using LPT bin-packing.

    When `enable_hc` is True and `jobs > 1`, all HC-aware tests are colocated on Shard 1
    (the only shard that spawns HC1), with non-HC tests on that shard ordered first so
    HC1 finishes connecting in the background before `test_hc_locality` / `test_mp_hearing`.
    """
    test_list = list(tests)
    if not test_list:
        return []

    wmap = weights if weights is not None else DEFAULT_TEST_WEIGHTS

    def _weight(name: str) -> float:
        return float(wmap.get(name, DEFAULT_UNKNOWN_TEST_WEIGHT))

    effective_jobs = max(1, min(jobs, len(test_list)))
    if effective_jobs == 1:
        total_w = sum(_weight(t) for t in test_list) + (HC_BOOT_OVERHEAD_WEIGHT if enable_hc else 0.0)
        return [ShardSpec(index=1, tests=test_list, use_hc=enable_hc, est_weight=total_w)]

    hc_selected = [t for t in HC_TESTS if t in test_list] if enable_hc else []
    non_hc = [t for t in test_list if t not in hc_selected]

    # Initialize buckets: [tests_list, est_weight, use_hc]
    buckets: list[list[object]] = [[[], 0.0, False] for _ in range(effective_jobs)]
    if hc_selected:
        buckets[0][0] = list(hc_selected)
        buckets[0][1] = sum(_weight(t) for t in hc_selected) + HC_BOOT_OVERHEAD_WEIGHT
        buckets[0][2] = True

    # Longest Processing Time first (stable tie-break by original order).
    indexed_non_hc = list(enumerate(non_hc))
    indexed_non_hc.sort(key=lambda item: (-_weight(item[1]), item[0]))

    # Later waves have less time to simulate before the early workers finish.
    delays = [boot_seconds * (i // boot_width) if boot_width else 0 for i in range(effective_jobs)]
    for _orig_idx, name in indexed_non_hc:
        target = buckets[min(range(effective_jobs), key=lambda i: float(buckets[i][1]) + delays[i])]
        cast_tests: list[str] = target[0]  # type: ignore[assignment]
        cast_tests.append(name)
        target[1] = float(target[1]) + _weight(name)

    shards: list[ShardSpec] = []
    for bucket in buckets:
        b_tests: list[str] = bucket[0]  # type: ignore[assignment]
        if not b_tests:
            continue
        use_hc = bool(bucket[2])
        if use_hc:
            # Run non-HC tests (and test_settings_init) before test_hc_locality / test_mp_hearing
            # so HC1 connects cleanly in parallel with early tests.
            early = [t for t in b_tests if t not in ("test_hc_locality", "test_mp_hearing")]
            late = [t for t in ("test_hc_locality", "test_mp_hearing") if t in b_tests]
            ordered = early + late
        else:
            # Preserve registration order inside each non-HC shard for predictable output.
            order_pos = {name: idx for idx, name in enumerate(test_list)}
            ordered = sorted(b_tests, key=lambda n: order_pos[n])
        shards.append(
            ShardSpec(
                index=len(shards) + 1,
                tests=ordered,
                use_hc=use_hc,
                est_weight=float(bucket[1]),
            )
        )

    return shards


# A fixed shard plan (--fixed-shards): which tests share a mission, in which order, written down in
# SHARD_PLAN_PATH and the same on every host and every run. -j then decides only how many shards run at once.
# The plan is generated from the weights recorded in the file, never from the checkout's timing cache.
PLAN_SHARDS = 12
PLAN_HC_SHARDS = 3
# Run at the end of their shard. test_hc_long_strides switches a setting on the client, and in the first seconds of a
# mission the client can lose that change again.
HC_LAST = ("test_hc_long_strides", "test_hc_locality", "test_mp_hearing")


def generate_shard_plan(tests: Sequence[str], weights: dict[str, float], *, shards: int = PLAN_SHARDS,
                        hc_shards: int = PLAN_HC_SHARDS) -> dict:
    """Deterministic plan: the HC tests spread over `hc_shards` server and client pairs, every other test placed
    by LPT over all shards. Ties break by position, so equal inputs give an identical plan on any host."""
    tests = list(tests)
    if not 1 <= hc_shards < shards:
        raise RuntimeError("A fixed plan needs at least one shard with a client and one without.")

    def weight(name: str) -> float:
        return float(weights.get(name, DEFAULT_TEST_WEIGHTS.get(name, DEFAULT_UNKNOWN_TEST_WEIGHT)))

    hc = [t for t in HC_TESTS if t in tests]
    buckets = [{"hc": i < hc_shards, "tests": [], "estimate": 0.0} for i in range(shards)]
    for name in sorted(hc, key=lambda t: (-weight(t), HC_TESTS.index(t))):
        target = buckets[min(range(hc_shards), key=lambda i: (buckets[i]["estimate"], i))]
        target["tests"].append(name)
        target["estimate"] += weight(name)
    for bucket in buckets[:hc_shards]:
        bucket["estimate"] += HC_BOOT_OVERHEAD_WEIGHT
    for name in sorted((t for t in tests if t not in hc), key=lambda t: (-weight(t), tests.index(t))):
        target = buckets[min(range(shards), key=lambda i: (buckets[i]["estimate"], i))]
        target["tests"].append(name)
        target["estimate"] += weight(name)
    plan = []
    for bucket in buckets:
        if not bucket["tests"]:
            continue
        # The order of the single HC shard of partition_tests: HC tests first, then ordinary tests in
        # registration order, then HC_LAST, which gives the client the longest to connect and settle.
        ordered = [t for t in HC_TESTS if t in bucket["tests"] and t not in HC_LAST]
        ordered += sorted((t for t in bucket["tests"] if t not in hc), key=tests.index)
        ordered += [t for t in HC_LAST if t in bucket["tests"]]
        plan.append({"hc": bucket["hc"], "estimate": round(bucket["estimate"], 1), "tests": ordered})
    plan.sort(key=lambda shard: (-shard["estimate"], shard["tests"][0]))
    return {"version": 1, "shards": plan, "weights": {t: round(weight(t), 1) for t in tests}}


def load_shard_plan(path: Path = SHARD_PLAN_PATH) -> dict:
    try:
        plan = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, ValueError) as exc:
        raise RuntimeError(f"Cannot read the shard plan {path}: {exc}") from exc
    if plan.get("version") != 1 or not isinstance(plan.get("shards"), list):
        raise RuntimeError(f"Unsupported shard plan {path}")
    return plan


def check_shard_plan(plan: dict, registered: Sequence[str]) -> list[str]:
    """Problems that make a plan unusable: a registered test missing or repeated, an unknown test, an HC test
    on a shard without a client, or no shard for the locality check."""
    problems = []
    listed = [t for shard in plan["shards"] for t in shard["tests"]]
    counts = Counter(listed)
    problems += [f"{t} is listed {n} times" for t, n in counts.items() if n > 1]
    problems += [f"{t} is registered but not in the plan" for t in registered if t not in counts]
    problems += [f"{t} is in the plan but not registered" for t in counts if t not in registered]
    for index, shard in enumerate(plan["shards"], 1):
        problems += [f"{t} needs a client but shard {index} has none" for t in shard["tests"]
                     if t in HC_TESTS and not shard["hc"]]
    if "test_hc_locality" in registered and not any(
            shard["hc"] and "test_hc_locality" in shard["tests"] for shard in plan["shards"]):
        problems.append("no shard with a client runs test_hc_locality")
    return problems


def fixed_shards(plan: dict, selected: Sequence[str], *, enable_hc: bool) -> list[ShardSpec]:
    """The plan's shards restricted to the selected tests, in plan order. A -k filter drops tests and empty
    shards but never moves a test to another shard."""
    problems = check_shard_plan(plan, parse_registered_tests(INIT_SERVER_PATH))
    if problems:
        raise RuntimeError("Shard plan out of date (python3 tools/run_tests.py shard-plan --write): "
                           + "; ".join(problems[:5]))
    chosen = set(selected)
    weights = plan.get("weights", {})
    specs = []
    for shard in plan["shards"]:
        tests = [t for t in shard["tests"] if t in chosen]
        if tests:
            use_hc = bool(shard["hc"] and enable_hc)
            est = sum(float(weights.get(t, DEFAULT_UNKNOWN_TEST_WEIGHT)) for t in tests)
            specs.append(ShardSpec(index=len(specs) + 1, tests=tests, use_hc=use_hc,
                                   est_weight=est + (HC_BOOT_OVERHEAD_WEIGHT if use_hc else 0.0)))
    return specs


def render_test_manifest(test_names: Sequence[str], *, step_trace: bool = False,
                         ground_cell: int = conditions.GROUND_CELL, action_records: int = 0) -> bytes:
    """Render SQF manifest array consumed by initServer.sqf. With `step_trace` it first installs the injected
    step observer (STEP_TRACE_SQF), which initServer reads before any test runs. A `ground_cell` other than 250 asks
    the mission to log each test's ground in cells of that size. `action_records` above 0 asks it to run every test
    with the mod's action records at that level, below 0 takes the way to switch them on out of the mission, which the
    fight observer reads as a build without them."""
    escaped = ", ".join(f'"{name}"' for name in test_names)
    install = 'call compile preprocessFileLineNumbers "frame_trace.sqf";\n' if step_trace else ""
    if ground_cell != conditions.GROUND_CELL:
        install += f"BCT_groundCellAsked = {ground_cell};\n"
    if action_records > 0:
        install += f"BCT_actionRecordsAsked = {action_records};\n"
    elif action_records < 0:
        install += "bcombat_fnc_action_set = nil;\n"
    return f"{install}[{escaped}]\n".encode("utf-8")


def pack_pbo(
    src_dir: Path,
    dst_pbo: Path,
    *,
    overrides: dict[str, bytes] | None = None,
    prefix: str = "",
) -> str:
    """Pack a directory into an uncompressed Arma 3 PBO with SHA-1 footer.

    Layout:
      1. Version header entry: b"\\0" + b"sreV" + 16 zero bytes + b"\\0" (end of extensions)
      2. Sorted file header entries using Windows backslash separators
      3. 21 zero bytes terminating the header table
      4. Raw file payloads in header order
      5. b"\\0" + 20-byte SHA-1 digest of all bytes preceding this trailing b"\\0"

    Optional `overrides` maps relative POSIX or backslash paths to raw bytes to inject or
    replace in the PBO without modifying `src_dir` on disk. Returns the hex SHA-1 digest.
    """
    src_dir = Path(src_dir).resolve()
    dst_pbo = Path(dst_pbo)
    if not src_dir.is_dir():
        raise FileNotFoundError(f"PBO source directory does not exist: {src_dir}")

    entry_map: dict[str, tuple[str, int, bytes]] = {}
    for path in sorted(src_dir.rglob("*")):
        if not path.is_file():
            continue
        rel_posix = path.relative_to(src_dir).as_posix()
        rel_arma = rel_posix.replace("/", "\\")
        data = path.read_bytes()
        mtime = int(path.stat().st_mtime) & 0xFFFFFFFF
        entry_map[rel_arma.lower()] = (rel_arma, mtime, data)

    if overrides:
        now_ts = int(time.time()) & 0xFFFFFFFF
        for raw_rel, data in overrides.items():
            rel_arma = raw_rel.replace("/", "\\").lstrip("\\")
            entry_map[rel_arma.lower()] = (rel_arma, now_ts, data)

    entries = [entry_map[k] for k in sorted(entry_map.keys())]
    if not entries:
        raise ValueError(f"Refusing to pack empty PBO directory: {src_dir}")

    buf = bytearray()

    # 1. Version / product-info header entry, with optional addon prefix.
    buf.append(0)
    buf.extend(struct.pack("<4sIIII", b"sreV", 0, 0, 0, 0))
    if prefix:
        buf.extend(b"prefix\0" + prefix.encode() + b"\0")
    buf.append(0)

    # 2. File entries.
    for rel_arma, mtime, data in entries:
        buf.extend(rel_arma.encode("utf-8"))
        buf.append(0)
        size = len(data)
        buf.extend(struct.pack("<IIIII", 0, size, 0, mtime, size))

    # 3. End-of-header sentinel entry.
    buf.append(0)
    buf.extend(struct.pack("<IIIII", 0, 0, 0, 0, 0))

    # 4. File payloads.
    for _, _, data in entries:
        buf.extend(data)

    # 5. Trailing null byte + 20-byte SHA-1 checksum over all preceding bytes.
    digest_bytes = hashlib.sha1(buf).digest()
    buf.append(0)
    buf.extend(digest_bytes)

    dst_pbo.parent.mkdir(parents=True, exist_ok=True)
    dst_pbo.write_bytes(buf)
    return digest_bytes.hex()


def parse_preset_workshop_ids(preset_path: Path) -> list[str]:
    """Extract unique Steam Workshop item IDs from an Arma 3 Launcher HTML preset."""
    html = preset_path.read_text(encoding="utf-8")
    seen: list[str] = []
    for match in RE_WORKSHOP_ID.finditer(html):
        item_id = match.group(1)
        if item_id not in seen:
            seen.append(item_id)
    return seen


def _is_script_error(line: str) -> bool:
    return any(p.search(line) for p in SCRIPT_ERROR_PATTERNS) and not any(
        b.search(line) for b in BENIGN_ENGINE_WARNINGS
    )


def parse_rpt_log(lines: Iterable[str], *, timed_out: bool = False) -> TestReport:
    """Parse Arma 3 RPT/console lines for test outcomes and runtime script errors."""
    report = TestReport(timed_out=timed_out)
    for raw_line in lines:
        line = raw_line.rstrip("\r\n")

        if RE_SUITE_START.search(line):
            report.suite_started = True

        m_pass = RE_PASS.search(line)
        if m_pass:
            report.passed.append(m_pass.group(1))

        m_fail = RE_FAIL.search(line)
        if m_fail:
            report.failed.append(m_fail.group(1))

        m_skip = RE_SKIP.search(line)
        if m_skip:
            report.skipped.append(m_skip.group(1))

        m_done = RE_SUITE_DONE.search(line)
        if m_done:
            report.suite_done = True
            report.reported_total = int(m_done.group(1))
            report.reported_passed = int(m_done.group(2))
            report.reported_failed = int(m_done.group(3))
            report.reported_skipped = int(m_done.group(4))

        if _is_script_error(line):
            report.script_errors.append(line)

    return report


def _extract_test_name(entry: str) -> str:
    """Extract the leading test identifier from a PASS/FAIL/SKIP report entry."""
    return entry.split(":", 1)[0].split(" ", 1)[0].strip()


def expand_repeats(shards: Sequence[ShardSpec], repeat: int) -> list[tuple[int, ShardSpec]]:
    """Copy one shard plan `repeat` times for concurrent flakiness runs.

    Returns (repeat number, spec) pairs. Specs get globally unique indexes so container names and log
    sections never collide; within each copy the tests, order and HC placement are unchanged.
    """
    count = len(shards)
    return [
        (r, dataclasses.replace(spec, index=(r - 1) * count + spec.index))
        for r in range(1, max(1, repeat) + 1)
        for spec in shards
    ]


def summarize_repeats(
    reports: dict[int, TestReport], expected_tests: Sequence[str]
) -> dict[str, tuple[int, int]]:
    """Per test: (repeats it passed in, repeats run). A test missing from a repeat's output counts as failed."""
    summary: dict[str, tuple[int, int]] = {}
    for name in expected_tests:
        passed = sum(1 for rep in reports.values() if name in rep.passed)
        summary[name] = (passed, len(reports))
    return summary


RE_HC_CONNECTED = re.compile(r"Player headlessclient connected\b")


def client_problems(shard_results: Sequence[ShardResult]) -> list[str]:
    """With a client on several shards, each must show it connected and none of its tests may skip."""
    problems = []
    for res in sorted(shard_results, key=lambda r: r.spec.index):
        if not res.spec.use_hc:
            continue
        if not any(RE_HC_CONNECTED.search(line) for line in res.captured_lines):
            problems.append(f"[S{res.spec.index}] no Headless Client connected to this shard")
        problems += [f"[S{res.spec.index}] {item}: skipped on a shard with a client" for item in res.report.skipped
                     if _extract_test_name(item) in HC_TESTS]
    return problems


def merge_reports(
    shard_results: Sequence[ShardResult],
    *,
    expected_tests: Sequence[str] | None = None,
) -> TestReport:
    """Merge per-shard TestReports into one deterministic aggregate TestReport."""
    ordered = sorted(shard_results, key=lambda r: r.spec.index)
    multi = len(ordered) > 1
    merged = TestReport()

    if not ordered:
        return merged

    merged.suite_started = all(r.report.suite_started for r in ordered)
    merged.timed_out = any(r.report.timed_out for r in ordered)
    merged.suite_done = all(r.report.suite_done and not r.report.timed_out for r in ordered)

    total_reported = 0
    passed_reported = 0
    failed_reported = 0
    skipped_reported = 0
    all_have_reported = True

    for res in ordered:
        prefix = f"[S{res.spec.index}] " if multi else ""
        r = res.report
        merged.passed.extend(r.passed)
        merged.failed.extend(f"{prefix}{item}" if multi else item for item in r.failed)
        merged.skipped.extend(f"{prefix}{item}" if multi else item for item in r.skipped)
        merged.script_errors.extend(f"{prefix}{err}" if multi else err for err in r.script_errors)

        if r.reported_total is None:
            all_have_reported = False
        else:
            total_reported += r.reported_total
            passed_reported += r.reported_passed or 0
            failed_reported += r.reported_failed or 0
            skipped_reported += r.reported_skipped or 0

    if expected_tests:
        seen_names: set[str] = set()
        for res in ordered:
            for item in res.report.passed:
                seen_names.add(_extract_test_name(item))
            for item in res.report.failed:
                seen_names.add(_extract_test_name(item))
            for item in res.report.skipped:
                seen_names.add(_extract_test_name(item))

        for name in expected_tests:
            if name not in seen_names:
                merged.failed.append(f"{name}: missing from shard output")
                failed_reported += 1

    if all_have_reported:
        merged.reported_total = total_reported
        merged.reported_passed = passed_reported
        merged.reported_failed = failed_reported
        merged.reported_skipped = skipped_reported

    return merged


def parse_bench_rows(lines: Iterable[str]) -> list[dict[str, str]]:
    """Extract `[BCOMBAT_BENCH] key=value ...` metric rows from RPT/console lines."""
    rows: list[dict[str, str]] = []
    for raw_line in lines:
        match = RE_BENCH_ROW.search(raw_line.rstrip("\r\n"))
        if not match:
            continue
        fields: dict[str, str] = {}
        for token in match.group(1).split():
            key, sep, value = token.partition("=")
            if sep:
                fields[key] = value
        if "bench" in fields and "scenario" in fields:
            rows.append(fields)
    return rows


def build_ab_report(
    labels: tuple[str, str],
    rows_by_label: dict[str, list[dict[str, str]]],
    *,
    header_lines: Sequence[str] = (),
) -> str:
    """Render a markdown comparison table: one row per (bench, scenario, metric)."""
    base_label, head_label = labels
    order: list[tuple[str, str, str]] = []
    values: dict[tuple[str, str, str], dict[str, list[str]]] = {}
    for label in labels:
        for row in rows_by_label.get(label, []):
            bench = row.get("bench", "?")
            scenario = row.get("scenario", "?")
            for metric, value in row.items():
                if metric in BENCH_ID_KEYS:
                    continue
                key = (bench, scenario, metric)
                if key not in values:
                    values[key] = {}
                    order.append(key)
                values[key].setdefault(label, []).append(value)

    lines = ["# bCombat A/B benchmark", ""]
    lines.extend(header_lines)
    current_bench = None
    for key in order:
        bench, scenario, metric = key
        if bench != current_bench:
            current_bench = bench
            lines += [
                "",
                f"## {bench}",
                "",
                f"| Scenario | Metric | {base_label} | {head_label} | Δ |",
                "| --- | --- | --- | --- | --- |",
            ]
        per_label = values[key]
        cells = comparison_cells(per_label.get(base_label, []), per_label.get(head_label, []))
        lines.append(f"| {scenario} | {metric} | {' | '.join(cells)} |")
    lines.append("")
    return "\n".join(lines)


def parse_forced_settings(items: Sequence[str] | None, option: str = "--force-setting") -> dict[str, str]:
    """`--force-setting NAME=VALUE` options as {name: value}, sorted. Empty means the defaults players get."""
    forced: dict[str, str] = {}
    for item in items or ():
        name, _, value = item.partition("=")
        if (not re.fullmatch(artifacts.SETTING_NAME, name) or not re.fullmatch(artifacts.SETTING_VALUE, value)
                or name in forced):
            raise RuntimeError(f"{option} needs bcombat_NAME=VALUE once per setting, with a number, true or false: {item!r}")
        forced[name] = value
    return dict(sorted(forced.items()))


def side_setups(args, forced: dict[str, str]) -> dict[str, dict] | None:
    """What each side of an `ab` run has to itself, or None when neither has anything, which leaves the run as it always was."""
    records = getattr(args, "action_records", None)
    if getattr(args, "action_trace", False) and records in (None, "none"):
        raise RuntimeError("--action-trace needs --action-records both, base or head")
    on = "trace" if getattr(args, "action_trace", False) else "on"
    setups = {side: {"settings": parse_forced_settings(getattr(args, f"{side}_setting", None), f"--{side}-setting"),
                     "records": records and (on if records in (side, "both") else "off")} for side in artifacts.SIDES}
    base, head = (setups[side]["settings"] for side in artifacts.SIDES)
    for name in sorted(base.keys() | head.keys()):
        if name in forced or (name in base and base[name] == head.get(name)):
            raise RuntimeError(f"{name} is the same on both sides or forced on both: give it once, with --force-setting")
    return setups if records or base or head else None


def render_settings_file(forced: dict[str, str]) -> bytes:
    """The settings file of a benchmark mission. Empty, CBA leaves every setting at its default."""
    return "".join(f"force {name} = {value};\n" for name, value in forced.items()).encode("utf-8")


def parse_settings(lines: Iterable[str]) -> dict:
    """The settings a server logged: {"boot": changes or None, "defaults": {name: value}, "scenarios": {id: changes}}.
    A change is `name=value(default)`. A scenario's changes are all it held at any time."""
    boot = None
    defaults: dict[str, str] = {}
    scenarios: dict[str, set[str]] = {}
    for line in lines:
        match = RE_SETTINGS.search(line.rstrip("\r\n"))
        if not match:
            continue
        kind, where, items = match[1], match[2], [item for item in match[3].split() if item != "none"]
        if kind == "DEFAULTS":
            defaults.update(item.partition("=")[::2] for item in items)
        elif where == "boot":
            boot = sorted({*(boot or ()), *items})
        else:
            scenarios.setdefault(where, set()).update(items)
    return {"boot": boot, "defaults": defaults, "scenarios": {k: sorted(v) for k, v in scenarios.items()}}


def same_value(a: str, b: str | None) -> bool:
    try:
        return b is not None and float(a) == float(b)
    except ValueError:
        return a == b


def settings_problems(record: dict, forced: dict[str, str], scenarios: Sequence[str]) -> list[str]:
    """A benchmark server must start on the shipped defaults plus exactly what the run forced, and say what it ran."""
    if record["boot"] is None:
        return ["the server logged no settings"]
    problems = []
    # `name=value(default)`. Forcing a setting to its own default changes nothing and is not logged.
    changed = {name: rest.partition("(")[0] for name, _, rest in (item.partition("=") for item in record["boot"])}

    for name in sorted(changed.keys() - forced.keys()):
        problems.append(f"{name} is {changed[name]} before the first scenario, not its shipped default, and the run did not force it")
    for name, value in forced.items():
        if not same_value(value, changed.get(name, record["defaults"].get(name))):
            problems.append(f"forced {name}={value} did not take effect ({changed.get(name, record['defaults'].get(name, 'no such setting'))})")
    problems.extend(f"no settings record for {name}" for name in scenarios if name not in record["scenarios"])
    return problems


def overridden_settings(lines: Iterable[str], expected: dict[str, str]) -> dict[str, list[str]]:
    """{scenario: names} for each setting that did not keep its expected value through a scenario, because the scene writes
    the variable itself. The scene wins, so a comparison of that setting says nothing there. A snapshot of the log may take
    several lines of ten changes each, sorted by name."""
    snapshots: dict[str, list[list[str]]] = {}
    for line in lines:
        match = RE_SETTINGS.search(line.rstrip("\r\n"))
        if not match or match[1] != "SETTINGS" or match[2] == "boot":
            continue
        items = [item for item in match[3].split() if item != "none"]
        seen = snapshots.setdefault(match[2], [])
        if seen and items and seen[-1] and len(seen[-1]) % 10 == 0 and items[0] > seen[-1][-1]:
            seen[-1].extend(items)
        else:
            seen.append(items)
    defaults = parse_settings(lines)["defaults"]
    out: dict[str, set[str]] = {}
    for scenario, taken in snapshots.items():
        for items in taken:
            held = {name: rest.partition("(")[0] for name, _, rest in (item.partition("=") for item in items)}
            out.setdefault(scenario, set()).update(
                name for name, value in expected.items()
                if name in defaults and not same_value(value, held.get(name, defaults[name])))
    return {scenario: sorted(names) for scenario, names in out.items() if names}


def record_problems(lines: Iterable[str], records: str | None) -> list[str]:
    """A side asked to record must have, and a side asked not to must not."""
    if records is None:
        return []
    written = any("[BC_ACT] " in line for line in lines)
    if records in ("on", "trace") and not written:
        return ["the action records were switched on and wrote nothing (a build without them?)"]
    return ["the action records were switched off and wrote lines"] if records == "off" and written else []


def merge_settings(records: Sequence[dict]) -> dict:
    """One build's record over all its servers."""
    out: dict = {"defaults": {}, "scenarios": {}}
    for record in records:
        out["defaults"].update(record["defaults"])
        for scenario, changes in record["scenarios"].items():
            out["scenarios"][scenario] = sorted({*out["scenarios"].get(scenario, ()), *changes})
    return out


def write_ab_csv(path: Path, rows_by_label: dict[str, list[dict[str, str]]]) -> None:
    """Write every raw metric row with its build label, for analysis elsewhere."""
    keys: list[str] = ["build", *BENCH_ID_KEYS]
    for rows in rows_by_label.values():
        for row in rows:
            for k in row:
                if k not in keys:
                    keys.append(k)
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="", encoding="utf-8") as fh:
        writer = csv.DictWriter(fh, fieldnames=keys)
        writer.writeheader()
        for label, rows in rows_by_label.items():
            for row in rows:
                writer.writerow({"build": label, **row})


def _hemtt_env() -> dict[str, str]:
    """Return environment for HEMTT, falling back to /tmp if XDG_DATA_HOME is read-only."""
    env = os.environ.copy()
    data_home = Path(env.get("XDG_DATA_HOME", Path.home() / ".local" / "share"))
    try:
        data_home.mkdir(parents=True, exist_ok=True)
        probe = data_home / f".hemtt_write_probe_{os.getpid()}"
        probe.touch()
        probe.unlink()
    except OSError:
        fallback = Path(tempfile.gettempdir()) / "bcombat-hemtt-data"
        fallback.mkdir(parents=True, exist_ok=True)
        env["XDG_DATA_HOME"] = str(fallback)
    return env


def run_hemtt_build(project_dir: Path = REPO_ROOT) -> None:
    where = "" if project_dir == REPO_ROOT else f" in {project_dir}"
    print(f"[run_tests] Building mod with `hemtt build --no-bin`{where}...")
    proc = subprocess.run(
        ["hemtt", "build", "--no-bin"],
        cwd=project_dir,
        env=_hemtt_env(),
        check=False,
    )
    if proc.returncode != 0:
        raise RuntimeError(f"`hemtt build --no-bin` failed with exit code {proc.returncode}")


def check_docker_available() -> None:
    if shutil.which("docker") is None:
        raise RuntimeError("`docker` executable not found in PATH.")
    proc = subprocess.run(
        ["docker", "info"],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.PIPE,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        raise RuntimeError(f"Docker daemon is not reachable: {proc.stderr.strip()}")


def docker_volume_exists(volume: str) -> bool:
    proc = subprocess.run(
        ["docker", "volume", "inspect", volume],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )
    return proc.returncode == 0


def cmd_seed(args: argparse.Namespace) -> int:
    """One-time interactive seeding of Arma 3 Dedicated Server + CBA_A3 via native SteamCMD."""
    try:
        check_docker_available()
    except RuntimeError as exc:
        print(f"[run_tests] ERROR: {exc}", file=sys.stderr)
        return 2

    workshop_ids = parse_preset_workshop_ids(CBA_PRESET_PATH)
    if "450814997" not in workshop_ids:
        print(
            f"[run_tests] ERROR: CBA_A3 (450814997) not found in {CBA_PRESET_PATH}",
            file=sys.stderr,
        )
        return 2

    steam_user = os.environ.get("STEAM_USER") or input("Steam username (owns Arma 3): ").strip()
    if not steam_user:
        print("[run_tests] ERROR: Steam username cannot be empty.", file=sys.stderr)
        return 2
    steam_password = os.environ.get("STEAM_PASSWORD") or getpass.getpass("Steam password: ")
    if not steam_password:
        print("[run_tests] ERROR: Steam password cannot be empty.", file=sys.stderr)
        return 2

    print(f"[run_tests] Ensuring Docker volume `{args.volume}` exists...")
    subprocess.run(["docker", "volume", "create", args.volume], check=True)

    # Invoke native `/steamcmd/steamcmd.sh` via Python subprocess argv list (no shell
    # interpolation, safe for passwords containing $, !, quotes, or spaces, with TTY passthrough).
    seed_script = """
import os
import shutil
import subprocess
import sys
from pathlib import Path

steamcmd = Path("/steamcmd/steamcmd.sh")
if not steamcmd.is_file():
    sys.exit(f"[seed] ERROR: Native SteamCMD not found at {steamcmd}.")

for sub in ("mods", "configs", "mpmissions", "workshop"):
    Path("/arma3/server", sub).mkdir(parents=True, exist_ok=True)

workshop_ids = [w.strip() for w in os.environ["WORKSHOP_IDS"].split(",") if w.strip()]
workshop_args = []
for wid in workshop_ids:
    workshop_args.extend(["+workshop_download_item", "107410", wid, "validate"])

cmd = [
    str(steamcmd),
    "+force_install_dir",
    "/arma3/server",
    "+login",
    os.environ["STEAM_USER"],
    os.environ["STEAM_PASSWORD"],
    "+app_update",
    "233780",
    "validate",
    *workshop_args,
    "+quit",
]

print("[seed] Running native SteamCMD (Arma 3 Dedicated Server 233780 + Workshop)...", flush=True)
proc = subprocess.run(cmd, check=False)
if proc.returncode != 0:
    sys.exit(f"[seed] ERROR: SteamCMD exited with code {proc.returncode}.")

for wid in workshop_ids:
    candidates = [
        Path("/arma3/server/steamapps/workshop/content/107410") / wid,
        Path("/root/Steam/steamapps/workshop/content/107410") / wid,
        Path("/root/.local/share/Steam/steamapps/workshop/content/107410") / wid,
        Path.home() / "Steam" / "steamapps" / "workshop" / "content" / "107410" / wid,
        Path.home() / ".local" / "share" / "Steam" / "steamapps" / "workshop" / "content" / "107410" / wid,
    ]
    src = next((p for p in candidates if p.is_dir()), None)
    if src is None:
        sys.exit(f"[seed] ERROR: Downloaded Workshop item {wid} not found in any SteamCMD content path.")

    dst = Path("/arma3/server/workshop") / wid
    print(f"[seed] Mirroring {src} -> {dst} (lowercase)...", flush=True)
    if dst.exists():
        shutil.rmtree(dst)
    for root, _dirs, files in os.walk(src):
        rel = os.path.relpath(root, src)
        target_dir = dst if rel == "." else dst / rel.lower()
        target_dir.mkdir(parents=True, exist_ok=True)
        for fname in files:
            shutil.copy2(Path(root) / fname, target_dir / fname.lower())

server_bin = Path("/arma3/server/arma3server_x64")
cba_dir = Path("/arma3/server/workshop/450814997")
if not (server_bin.is_file() and os.access(server_bin, os.X_OK)):
    sys.exit(f"[seed] ERROR: Executable {server_bin} missing after SteamCMD install.")
if not cba_dir.is_dir():
    sys.exit(f"[seed] ERROR: Missing {cba_dir} after workshop mirror.")

print("[seed] Seeding complete! Volume is ready for offline test runs.", flush=True)
"""

    docker_cmd = [
        "docker",
        "run",
        "--rm",
        *(["-i", "-t"] if sys.stdin.isatty() else ["-i"]),
        "--entrypoint",
        "python3",
        "-w",
        "/arma3",
        "-e",
        "PYTHONUNBUFFERED=1",
        "-e",
        "STEAM_USER",
        "-e",
        "STEAM_PASSWORD",
        "-e",
        f"WORKSHOP_IDS={','.join(workshop_ids)}",
        "-v",
        f"{args.volume}:/arma3/server",
        args.image,
        "-c",
        seed_script,
    ]

    env = os.environ.copy()
    env["STEAM_USER"] = steam_user
    env["STEAM_PASSWORD"] = steam_password

    print(f"[run_tests] Seeding volume `{args.volume}` using image `{args.image}`...")
    proc = subprocess.run(docker_cmd, env=env, check=False)
    if proc.returncode != 0:
        print(f"[run_tests] ERROR: Seeding failed (exit code {proc.returncode}).", file=sys.stderr)
        return proc.returncode

    print("[run_tests] Seed succeeded. Run `python3 tools/run_tests.py` to execute the test suite.")
    return 0


def _stop_container(container_name: str) -> None:
    subprocess.run(
        # `-v` also removes the image's anonymous volumes (/steamcmd, /arma3/<dlc>). Without it,
        # every killed container leaked eight of them, which `--rm` would otherwise have removed.
        ["docker", "rm", "-f", "-v", container_name],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        check=False,
    )


# Bypass upstream `/launch.py` (which has mod-path and HC-cwd bugs) and invoke
# `./arma3server_x64` directly in `/arma3/server` with ephemeral `/tmp/arma3_profiles`.
CONTAINER_LAUNCH_SCRIPT = r"""
set -euo pipefail

if [ ! -x ./arma3server_x64 ] || [ ! -d workshop/450814997 ]; then
    echo "[run] ERROR: Volume is not seeded (missing ./arma3server_x64 or workshop/450814997)." >&2
    echo "[run] Run: python3 tools/run_tests.py seed" >&2
    exit 2
fi

mkdir -p /tmp/arma3_profiles
MODS="workshop/450814997;mods/@bcombat"

if [ "${HEADLESS_CLIENTS:-0}" -gt 0 ]; then
    SERVER_PID=""
    HC_PID=""
    cleanup() {
        [ -n "$HC_PID" ] && kill "$HC_PID" 2>/dev/null || true
        [ -n "$SERVER_PID" ] && kill "$SERVER_PID" 2>/dev/null || true
        wait 2>/dev/null || true
    }
    trap cleanup TERM INT EXIT

    ./arma3server_x64 \
        "-limitFPS=${LIMIT_FPS:-1000}" \
        -world=empty \
        -autoInit \
        -port=2302 \
        -name=main \
        -profiles=/tmp/arma3_profiles \
        -config=/arma3/server/configs/test.cfg \
        "-mod=${MODS}" &
    SERVER_PID=$!

    sleep 4

    # The client gets a frame limit only when the run sets one (--limit-fps); otherwise the engine default.
    ./arma3server_x64 \
        -client \
        -connect=127.0.0.1 \
        -port=2302 \
        -name=hc1 \
        -profiles=/tmp/arma3_profiles \
        ${LIMIT_FPS:+"-limitFPS=${LIMIT_FPS}"} \
        "-mod=${MODS}" &
    HC_PID=$!

    wait "$SERVER_PID"
else
    exec ./arma3server_x64 \
        "-limitFPS=${LIMIT_FPS:-1000}" \
        -world=empty \
        -autoInit \
        -port=2302 \
        -name=main \
        -profiles=/tmp/arma3_profiles \
        -config=/arma3/server/configs/test.cfg \
        "-mod=${MODS}"
fi
"""


# Frame settings of a run. None leaves the engine or harness default: no `idleFPSLimit` (the engine's 30 for a
# server without a client), `-limitFPS=1000` on the server and no limit argument on the Headless Client.
IDLE_FPS_RANGE = (5, 60)
LIMIT_FPS_RANGE = (5, 1000)
FRAME_DEFAULTS = {"idle_fps": None, "limit_fps": None, "step_trace": False}

# Injected into the mission PBO by --step-trace only, never into the mission source. An EachFrame handler counts
# every server frame's wall step in whole milliseconds, rounded down, 200 meaning 200 ms or more. The counts start
# afresh when a new test begins and are reported when the runner's PERF line samples the mission: the report
# immediately before a test's PERF line covers that test.
STEP_TRACE_FILE = "frame_trace.sqf"
STEP_TRACE_SQF = r"""// Generated by tools/run_tests.py --step-trace.
BCT_stepHist = [];
BCT_stepHist resize 201;
BCT_stepHist = BCT_stepHist apply { 0 };
BCT_stepMax = 0;
BCT_stepTest = "";
BCT_stepReset = { BCT_stepHist = BCT_stepHist apply { 0 }; BCT_stepMax = 0; };
BCT_stepReport = {
	private _n = 0;
	{ _n = _n + _x; } forEach BCT_stepHist;
	if (_n == 0) exitWith {};
	private _quantile = {
		private _target = _n * _this;
		private _seen = 0;
		private _at = 200;
		{ _seen = _seen + _x; if (_seen >= _target) exitWith { _at = _forEachIndex; }; } forEach BCT_stepHist;
		_at
	};
	private _over = {
		private _from = _this;
		private _count = 0;
		{ if (_forEachIndex >= _from) then { _count = _count + _x; }; } forEach BCT_stepHist;
		_count
	};
	diag_log text format ["[BCOMBAT_TEST] STEPS %1 n=%2 p50=%3 p95=%4 p99=%5 max=%6 ge50=%7 ge100=%8",
		BCT_stepTest, _n, 0.5 call _quantile, 0.95 call _quantile, 0.99 call _quantile, BCT_stepMax toFixed 1,
		50 call _over, 100 call _over];
};
addMissionEventHandler ["EachFrame", {
	private _test = missionNamespace getVariable ["BCT_currentTest", ""];
	if (_test != BCT_stepTest) then { BCT_stepTest = _test; call BCT_stepReset; };
	private _ms = diag_deltaTime * 1000;
	private _bin = (floor _ms) min 200;
	BCT_stepHist set [_bin, (BCT_stepHist select _bin) + 1];
	BCT_stepMax = BCT_stepMax max _ms;
	if (isNil "BCT_stepCensus" && { !isNil "BCT_perfCensus" }) then {
		BCT_stepCensus = BCT_perfCensus;
		BCT_perfCensus = { call BCT_stepReport; call BCT_stepReset; call BCT_stepCensus };
	};
}];
"""
RE_STEPS = re.compile(r"\[BCOMBAT_TEST\]\s+STEPS\s+(\S+)\s+(.*?)\"?\s*$")
STEP_FIELDS = ("n", "p50", "p95", "p99", "max", "ge50", "ge100")


# What `ab` runs unless told otherwise (maintainer's decision, 24 December 2026): 60 server frames a second, nearer to a
# real server than the engine's idle cap of 30, and every scene in a mission of its own (docs/research/used_ground.md).
AB_IDLE_FPS = 60


def benchmark_clock_request(args) -> dict | None:
    """Resolve an explicit benchmark clock before filling in the legacy idle cap.

    Only --server-fps can request an idle client. A legacy limit on its own
    never does so, even when it is higher than the engine's idle ceiling.
    """
    scale = getattr(args, "time_scale", 1)
    fps = getattr(args, "server_fps", None)
    if type(scale) is not int or scale not in (1, 2):
        raise RuntimeError("--time-scale must be 1 or 2 for benchmarks")
    if scale == 1 and fps is None:
        return None
    frame = frame_settings(args)
    idle, limit = frame["idle_fps"], frame["limit_fps"]
    if fps is None:
        fps = min(idle or AB_IDLE_FPS, limit or 1000)
    if type(fps) is not int or not LIMIT_FPS_RANGE[0] <= fps <= LIMIT_FPS_RANGE[1]:
        raise RuntimeError("--server-fps must be a whole number from 5 to 1000")
    client = fps > IDLE_FPS_RANGE[1]
    if idle is not None and (client or fps != idle):
        raise RuntimeError("--idle-fps contradicts the benchmark server frame target")
    if limit is not None and (limit < fps or (client and limit != fps)):
        raise RuntimeError("--limit-fps contradicts the benchmark server frame target")
    if not client:
        args.idle_fps = fps
    return {"time_scale": scale, "server_fps": fps, "idle_client": client}


def ab_defaults(args) -> bool:
    """Fill in what an `ab` run leaves open. Returns whether every scene runs in a fresh mission."""
    args.clock = benchmark_clock_request(args)
    if getattr(args, "idle_fps", None) is None:
        args.idle_fps = AB_IDLE_FPS
    chained = bool(getattr(args, "chained", False))
    if chained and getattr(args, "fresh_missions", False):
        raise RuntimeError("--chained and --fresh-missions contradict each other. Fresh missions are the default.")
    return not chained


def use_written_plan(args) -> bool:
    """The full suite runs the written shard plan, so that the same tests share a mission on every host and run. A
    focused selection (-k) or a pool is shared out by weight as before, unless --fixed-shards asks for the plan."""
    fixed, timed = bool(getattr(args, "fixed_shards", False)), bool(getattr(args, "timed_shards", False))
    if fixed and timed:
        raise RuntimeError("--fixed-shards and --timed-shards contradict each other.")
    return fixed or not (timed or getattr(args, "filter", None) or getattr(args, "pool", False))


def frame_settings(args) -> dict:
    """The frame settings a run requested, validated. Missing attributes mean the defaults."""
    settings = {key: getattr(args, key, default) for key, default in FRAME_DEFAULTS.items()}
    settings["step_trace"] = bool(settings["step_trace"])
    for key, (low, high) in (("idle_fps", IDLE_FPS_RANGE), ("limit_fps", LIMIT_FPS_RANGE)):
        value = settings[key]
        if value is not None and not (type(value) is int and low <= value <= high):
            raise RuntimeError(f"--{key.replace('_', '-')} must be a whole number from {low} to {high}, got {value!r}")
    return settings


def describe_frame(settings: dict) -> str:
    idle = settings.get("idle_fps")
    limit = settings.get("limit_fps")
    return (f"idle cap {idle if idle is not None else 'stock (engine 30)'}, "
            f"-limitFPS {limit if limit is not None else '1000 on the server, none on the client'}"
            f"{', step trace' if settings.get('step_trace') else ''}")


def frame_server_config(source: Path, idle_fps: int | None, out_dir: Path) -> Path:
    """The server config to mount: the harness file itself, or a copy that adds `idleFPSLimit`."""
    if idle_fps is None:
        return source
    text = source.read_text(encoding="utf-8")
    if re.search(r"^\s*idleFPSLimit\b", text, re.M | re.I):
        raise RuntimeError(f"{source} already sets idleFPSLimit; remove it or drop --idle-fps")
    out_dir.mkdir(parents=True, exist_ok=True)
    target = out_dir / "server.cfg"
    target.write_text(text.rstrip("\n") + f"\n\n// Added by run_tests.py --idle-fps.\nidleFPSLimit = {idle_fps};\n",
                      encoding="utf-8")
    return target


def frame_overrides(settings: dict, manifest_tests: Sequence[str],
                    ground_cell: int = conditions.GROUND_CELL, action_records: int = 0) -> dict[str, bytes]:
    """PBO overrides for one shard: its test manifest and, with --step-trace, the step observer."""
    overrides = {"test_manifest.sqf": render_test_manifest(manifest_tests, step_trace=settings["step_trace"],
                                                          ground_cell=ground_cell, action_records=action_records)}
    if settings["step_trace"]:
        overrides[STEP_TRACE_FILE] = STEP_TRACE_SQF.encode("utf-8")
    return overrides


def launch_env(hc_count: str, limit_fps: int | None) -> list[str]:
    """`docker run` environment for CONTAINER_LAUNCH_SCRIPT. Without a limit it is what it always was."""
    env = ["-e", f"HEADLESS_CLIENTS={hc_count}"]
    if limit_fps is not None:
        env += ["-e", f"LIMIT_FPS={int(limit_fps)}"]
    return env


def clock_width(clock: dict, host: Capacity) -> int:
    """Most missions at once in a run with a benchmark clock. A client is a second process, and at twice the speed there
    are never more processes than logical CPUs. The queue decides how many of them start."""
    cost = 1 + int(clock["idle_client"])
    if clock["time_scale"] == 2 and host.cpus < cost:
        raise RuntimeError("Accelerated benchmark needs one logical CPU per server and client")
    return max(1, (min(host.live, host.cpus) if clock["time_scale"] == 2 else host.live) // cost)


def launch_script(clock: dict | None) -> str:
    """Cap only the connected server. --limit-fps still applies to both processes."""
    if not clock or not clock["idle_client"]:
        return CONTAINER_LAUNCH_SCRIPT
    flag = "-limitFPS=${LIMIT_FPS:-1000}"
    if CONTAINER_LAUNCH_SCRIPT.count(flag) != 2:
        raise RuntimeError("Check the connected server's -limitFPS argument")
    return CONTAINER_LAUNCH_SCRIPT.replace(flag, f"-limitFPS={clock['server_fps']}", 1)


def parse_steps_line(line: str) -> tuple[str, dict] | None:
    match = RE_STEPS.search(line.rstrip("\r\n"))
    if not match:
        return None
    fields = {}
    for pair in match.group(2).split():
        key, _, value = pair.partition("=")
        if key in STEP_FIELDS:
            try:
                fields[key] = float(value) if key == "max" else int(value)
            except ValueError:
                pass
    return match.group(1), fields


def frame_observed(records: Sequence[dict], *, min_real: float = 5.0) -> dict:
    """Achieved server frame rate and step tail over finished tests or benchmarks. A test shorter than
    `min_real` seconds says little about the rate and is left out of the rate, not of the step counts."""
    fps = sorted(r["perf"]["fps"] for r in records
                 if r.get("perf", {}).get("fps", 0) > 0 and r["perf"].get("real", 0) >= min_real)
    steps = [r["steps"] for r in records if r.get("steps", {}).get("n")]
    out: dict = {"tests": len(records)}
    if fps:
        out["fps"] = {"min": fps[0], "median": round(median(fps), 1), "max": fps[-1], "n": len(fps)}
    if steps:
        out["steps"] = {"frames": sum(s["n"] for s in steps), "p95_median": median(s.get("p95", 0) for s in steps),
                        "p95_max": max(s.get("p95", 0) for s in steps), "p99_max": max(s.get("p99", 0) for s in steps),
                        "max": max(s.get("max", 0) for s in steps), "ge50": sum(s.get("ge50", 0) for s in steps),
                        "ge100": sum(s.get("ge100", 0) for s in steps), "n": len(steps)}
    return out


def describe_observed(observed: dict) -> str:
    parts = []
    if "fps" in observed:
        f = observed["fps"]
        parts.append(f"server {f['median']:.1f} fps median over {f['n']} (range {f['min']:.1f} to {f['max']:.1f})")
    if "steps" in observed:
        s = observed["steps"]
        parts.append(f"step p95 {s['p95_median']:g} ms median (worst {s['p95_max']:g}), p99 worst {s['p99_max']:g} ms, "
                     f"longest {s['max']:.0f} ms, {s['ge50']} of {s['frames']} frames at 50 ms or more, "
                     f"{s['ge100']} at 100 ms or more")
    return "; ".join(parts) or "no frame measurements"


def container_name_of(run_id: str, spec: ShardSpec, label: str | None, multi_shard: bool) -> str:
    if label:
        return f"bcombat-test-{run_id}-{label}"
    return f"bcombat-test-{run_id}-s{spec.index}" if multi_shard else f"bcombat-test-{run_id}"


def _run_single_shard(
    spec: ShardSpec,
    *,
    run_id: str,
    pbo_path: Path,
    image: str,
    volume: str,
    timeout: int,
    verbose: bool,
    multi_shard: bool,
    print_lock: threading.Lock,
    cancel_event: threading.Event,
    on_ready,
    mod_dir: Path = HEMTT_BUILD_DIR,
    server_cfg: Path = SERVER_CFG_PATH,
    label: str | None = None,
    world: str = "VR",
    launch_index: int | None = None,
    limit_fps: int | None = None,
    clock: dict | None = None,
    lifetime: int | None = None,
) -> ShardResult:
    """Execute one test shard in an isolated Docker container and parse its RPT output.

    With `lifetime` the container ends by itself after so many seconds, whatever became of this program."""
    container_name = container_name_of(run_id, spec, label, multi_shard)
    prefix = f"[{label}] " if label else f"[S{spec.index}] " if multi_shard else ""
    hc_count = "1" if spec.use_hc else "0"
    # Docker writes the container ID here, which locates its cgroup for CPU and memory stalls.
    cid_dir = Path(tempfile.mkdtemp(prefix="bcombat-cid-"))
    watch = conditions.ContainerWatch(cid_dir / "cid")
    mission_mount = world_mount_name(world)

    docker_cmd = [
        "docker",
        "run",
        "--rm",
        "--cidfile",
        str(watch.cidfile),
        "--name",
        container_name,
        "--entrypoint",
        "timeout" if lifetime else "/bin/bash",
        "-w",
        "/arma3/server",
        *launch_env(hc_count, limit_fps),
        "-v",
        f"{volume}:/arma3/server",
        "-v",
        f"{mod_dir}:/arma3/server/mods/@bcombat:ro",
        "-v",
        f"{server_cfg}:/arma3/server/configs/test.cfg:ro",
        "-v",
        f"{pbo_path}:/arma3/server/mpmissions/{mission_mount}:ro",
        image,
        *(["--kill-after=10", str(lifetime), "/bin/bash"] if lifetime else []),
        "-c",
        launch_script(clock),
    ]

    with print_lock:
        if multi_shard or label:
            print(
                f"{prefix}Starting `{container_name}` (hc={hc_count}, tests={len(spec.tests)}: "
                f"{', '.join(spec.tests)})...",
                flush=True,
            )
        else:
            print(
                f"[run_tests] Starting container `{container_name}` "
                f"(image={image}, volume={volume}, hc={hc_count}, timeout={timeout}s)...",
                flush=True,
            )

    started_utc = _utc_now()
    start_time = time.monotonic()
    started_wall = time.time()
    captured_lines: list[str] = []
    timings: dict[str, float] = {}
    last_marker_time: float | None = None
    line_queue: queue.Queue[str | None] = queue.Queue()
    test_records: list[dict] = []
    perf_by_test: dict[str, dict] = {}
    test_snap = None
    errors_in_test = 0
    details: list[str] = []
    state_by_test: dict[str, list[str]] = {}
    ground_by_test: dict[str, list[str]] = {}
    ground_cell_by_test: dict[str, int] = {}
    pose_by_test: dict[str, tuple[int, float]] = {}
    steps_by_test: dict[str, dict] = {}

    proc = subprocess.Popen(
        docker_cmd,
        stdout=subprocess.PIPE,
        stderr=subprocess.STDOUT,
        text=True,
        encoding="utf-8",
        errors="replace",
        bufsize=1,
    )

    def _reader() -> None:
        assert proc.stdout is not None
        try:
            for line in proc.stdout:
                line_queue.put(line)
        finally:
            line_queue.put(None)

    reader_thread = threading.Thread(target=_reader, daemon=True)
    reader_thread.start()

    boot_seconds = None
    boot_cpu = None
    meter = conditions.Meter()
    meter_at = start_time
    suite_done_at: float | None = None
    timed_out = False
    deadline = start_time + timeout

    try:
        while not cancel_event.is_set():
            now = time.monotonic()
            if now >= meter_at:
                meter.add(watch.snapshot())
                meter_at = now + meter.EVERY
            if suite_done_at is not None and now - suite_done_at >= 1.5:
                break
            if suite_done_at is None and now >= deadline:
                timed_out = True
                with print_lock:
                    print(
                        f"{prefix}[run_tests] TIMEOUT reached after {timeout}s.",
                        file=sys.stderr,
                        flush=True,
                    )
                break

            wait_s = 0.25
            if suite_done_at is not None:
                wait_s = min(wait_s, max(0.05, 1.5 - (now - suite_done_at)))
            else:
                wait_s = min(wait_s, max(0.05, deadline - now))

            try:
                item = line_queue.get(timeout=wait_s)
            except queue.Empty:
                if proc.poll() is not None and not reader_thread.is_alive():
                    break
                continue

            if item is None:
                break

            captured_lines.append(item)
            stripped = item.rstrip("\r\n")
            now_line = time.monotonic()

            if RE_SUITE_START.search(stripped):
                boot_seconds = now_line - start_time
                meter.mission_started()
                on_ready()
                last_marker_time = now_line
                test_snap = watch.snapshot()
                if test_snap and "usage_usec" in test_snap:
                    boot_cpu = test_snap["usage_usec"] / 1e6
            else:
                perf = conditions.parse_perf_line(stripped)
                if perf:
                    perf_by_test[perf[0]] = perf[1]
                state = conditions.parse_state_line(stripped)
                if state:
                    state_by_test[state[0]] = state[1]
                ground = conditions.parse_ground_line(stripped)
                if ground:
                    # A finer grid takes several lines a test.
                    ground_by_test.setdefault(ground[0], []).extend(ground[1])
                    ground_cell_by_test[ground[0]] = conditions.ground_cell_of(stripped)
                pose = conditions.parse_pose_line(stripped)
                if pose:
                    pose_by_test[pose[0]] = pose[1:]
                steps = parse_steps_line(stripped)
                if steps:
                    # The last report before a test's verdict covers that test (STEP_TRACE_SQF).
                    steps_by_test[steps[0]] = steps[1]
                m_detail = RE_DETAIL.search(stripped)
                if m_detail:
                    sep = "; " if m_detail.group(3) == "1" and details else ""
                    details.append(sep + m_detail.group(5))
                m_test = RE_PASS.search(stripped) or RE_FAIL.search(stripped) or RE_SKIP.search(stripped)
                if m_test and last_marker_time is not None:
                    tname = _extract_test_name(m_test.group(1))
                    if RE_PASS.search(stripped):
                        timings[tname] = max(0.0, now_line - last_marker_time)
                    snap = watch.snapshot()
                    verdict = "pass" if RE_PASS.search(stripped) else ("fail" if RE_FAIL.search(stripped) else "skip")
                    record = {"test": tname, "verdict": verdict, "position": len(test_records) + 1,
                              "start_mono": last_marker_time, "end_mono": now_line,
                              "seconds": round(now_line - last_marker_time, 2),
                              "perf": perf_by_test.pop(tname, {}), **conditions.container_delta(test_snap, snap)}
                    if verdict != "pass":
                        record["message"] = ("".join(details) or m_test.group(1))[:8000]
                    if tname in state_by_test:
                        record["state_changed"] = state_by_test.pop(tname)
                    if tname in ground_by_test:
                        record["ground"] = ground_by_test.pop(tname)
                        if ground_cell_by_test.get(tname, conditions.GROUND_CELL) != conditions.GROUND_CELL:
                            record["ground_cell"] = ground_cell_by_test[tname]
                    if tname in pose_by_test:
                        record["drag_pose"], record["drag_pose_first"] = pose_by_test.pop(tname)
                    if tname in steps_by_test:
                        record["steps"] = steps_by_test.pop(tname)
                    if errors_in_test:
                        record["script_errors"] = errors_in_test
                    errors_in_test = 0
                    details = []
                    test_records.append(record)
                    test_snap = snap
                    last_marker_time = now_line
                elif last_marker_time is not None and _is_script_error(stripped):
                    errors_in_test += 1

            if (
                verbose
                or ("[BCOMBAT_TEST]" in stripped and not conditions.RE_PERF.search(stripped)
                    and not conditions.RE_STATE.search(stripped) and not conditions.RE_GROUND.search(stripped)
                    and not RE_STEPS.search(stripped) and not RE_SETTINGS.search(stripped))
                or stripped.startswith("[run]")
                or _is_script_error(stripped)
            ):
                with print_lock:
                    print(f"{prefix}{stripped}", flush=True)

            if suite_done_at is None and RE_SUITE_DONE.search(stripped):
                suite_done_at = time.monotonic()
    finally:
        meter.add(watch.snapshot())
        peak_bytes = None
        if clock and watch.directory:
            # Read before Docker removes the cgroup. The counter includes boot and any client.
            try:
                peak_bytes = int((watch.directory / "memory.peak").read_text())
            except (OSError, ValueError):
                pass
        _stop_container(container_name)
        try:
            proc.wait(timeout=10)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()
        reader_thread.join(timeout=2)
        shutil.rmtree(cid_dir, ignore_errors=True)

    elapsed = time.monotonic() - start_time
    finished_utc = _utc_now()
    report = parse_rpt_log(captured_lines, timed_out=timed_out)
    conditions.mark_shared_ground(test_records)
    return ShardResult(
        spec=spec,
        container_name=container_name,
        elapsed=elapsed,
        report=report,
        captured_lines=captured_lines,
        timings=timings,
        boot_seconds=boot_seconds,
        tests=test_records,
        started_wall=started_wall,
        started_utc=started_utc,
        finished_utc=finished_utc,
        launch_index=launch_index,
        boot_cpu_seconds=round(boot_cpu, 2) if boot_cpu is not None else None,
        peak_gib=round(meter.held_bytes / 2**30, 3) if meter.held_bytes is not None else None,
        peak_cores=round(meter.cores, 2) if meter.cores is not None else None,
        cpu_seconds=round(meter.cpu_seconds, 1) if meter.cpu_seconds is not None else None,
        peak_bytes=peak_bytes,
    )


def build_ab_dispatch_order(
    pair_count: int, *, randomize_order: bool, order_seed: int | None, scenes: Sequence | None = None
) -> tuple[int | None, list[tuple[int, tuple[int, int]]]]:
    """Return (resolved_seed, [(pair_idx, (first_side_offset, second_side_offset)), ...]).

    Each side is launched first in half of the pairs, and in half of each scene's where `scenes` names every pair's scene.
    Balanced over the run alone, one scene of forty pairs drew 8 to 2 (docs/research/pair_symmetry.md).
    """
    if not randomize_order:
        return None, [(p, (0, 1)) for p in range(pair_count)]
    seed = int(order_seed) if order_seed is not None else random.SystemRandom().randrange(1, 2**31)
    rng = random.Random(seed)
    pair_order = list(range(pair_count))
    rng.shuffle(pair_order)
    by_scene: dict = {}
    for p in pair_order:
        by_scene.setdefault(scenes[p] if scenes else None, []).append(p)
    flips: dict[int, bool] = {}
    odd = []
    for members in by_scene.values():
        half = len(members) // 2
        draw = [False] * half + [True] * half
        rng.shuffle(draw)
        flips.update(zip(members, draw))
        odd += members[2 * half:]
    # The one left over in each scene of an odd number: these are balanced among themselves.
    spare = [False] * (len(odd) // 2) + [True] * (len(odd) // 2) + [bool(rng.randrange(2))] * (len(odd) % 2)
    rng.shuffle(spare)
    flips.update(zip(odd, spare))
    return seed, [(p, (1, 0) if flips[p] else (0, 1)) for p in pair_order]


def dispatch(
    args,
    run_id,
    tasks,
    *,
    paired=False,
    server_cfg=SERVER_CFG_PATH,
    world: str = "VR",
    pair_order: Sequence[tuple[int, tuple[int, int]]] | None = None,
    max_live: int | None = None,
    cancel: threading.Event | None = None,
    on_result=None,
    outlive: int | None = None,
):
    """Run (spec, pbo, label, mod_dir) tasks. Return in original order for reporting.

    Setting `cancel` stops the servers and the waiting, and raises Cancelled. It is also set when dispatch ends.
    `on_result(index, result)` is called from a worker thread as each server ends, before the host's conditions are added.
    With `outlive` each container ends by itself that many seconds after its deadline, should this program be killed."""
    node = remote_node.wanted(args)
    if node:
        return remote_node.run(node, sys.modules[__name__], args, run_id, tasks, paired=paired, server_cfg=server_cfg, world=world,
                               pair_order=pair_order, max_live=max_live, cancel=cancel, on_result=on_result)
    host = host_capacity()
    limit = min(len(tasks), host.live)
    clock = getattr(args, "clock", None)
    accelerated = bool(clock and clock["time_scale"] == 2)
    if clock:
        limit = min(limit, clock_width(clock, host))
    if max_live:
        limit = min(limit, max_live)
    if paired and not wide_open(args.jobs):
        limit = min(limit, resolve_jobs(args.jobs, bench=True))
    width = 2 if paired and limit >= 2 else 1
    if paired and pair_order is not None:
        if width == 2:
            groups = [[2 * p + first, 2 * p + second] for p, (first, second) in pair_order]
        else:
            groups = [[2 * p + offset] for p, offsets in pair_order for offset in offsets]
    else:
        groups = [list(range(i, i + width)) for i in range(0, len(tasks), width)]
        groups.sort(key=lambda g: -tasks[g[0]][0].est_weight)
    gate = Admission()
    # At twice the speed a real frame over 50 ms loses mission time, so everyone starts less while such a run is up.
    gate.quiet = gate.quiet or accelerated
    cancel = cancel or threading.Event()
    launch_lock = threading.Lock()
    launch_counter = [0]
    shared = dict(run_id=run_id, image=args.image, volume=args.volume, verbose=args.verbose, server_cfg=server_cfg,
                  multi_shard=len(tasks) > 1, print_lock=threading.Lock(), cancel_event=cancel, world=world,
                  limit_fps=getattr(args, "limit_fps", None), clock=clock)
    print(f"[run_tests] Up to {limit} missions at once, as the shared queue lets them start "
          "(python3 tools/arma_queue.py status)", flush=True)
    results = {}
    pending = set()

    def kind(spec):
        name = spec.tests[0] if len(spec.tests) == 1 else "suite"
        return f"{name} at speed" if accelerated else name  # What a mission takes at speed is learned apart.

    def execute(index, ticket, launch_idx):
        # A server that never says it is up must not reserve memory for the rest of its life.
        overdue = threading.Timer(gate.boot_limit(), gate.ready, [ticket])
        overdue.daemon = True
        overdue.start()
        result = None
        try:
            spec, pbo, label, mod_dir = tasks[index]
            timeout = shard_timeout(args.timeout, spec.est_weight,
                                    DEFAULT_AB_TIMEOUT if paired else DEFAULT_TIMEOUT,
                                    margin=120 if paired else 60)
            result = results[index] = _run_single_shard(
                spec, pbo_path=pbo, label=label, mod_dir=mod_dir, timeout=timeout,
                on_ready=lambda: gate.ready(ticket), launch_index=launch_idx, **shared,
                **({"lifetime": timeout + outlive} if outlive is not None else {}))
            if on_result and not cancel.is_set():
                on_result(index, result)
            if clock and paired:
                lines = results[index].captured_lines
                refusal = next((s for s in lines if "[BC_CLOCK] refused " in s), None)
                if refusal:
                    cancel.set()
                    (TEST_OUT_DIR / "ab" / run_id / f"{label}.log").write_text("".join(lines))
                    raise RuntimeError(f"{run_id}/{label}: {refusal.strip()}")
        finally:
            overdue.cancel()
            gate.release(ticket, **server_costs(result, args))

    with conditions.HostSampler(gate.root) as host_samples, ThreadPoolExecutor(max_workers=limit) as pool:
        try:
            for group in groups:
                if cancel.is_set():
                    break
                while len(pending) + len(group) > limit:
                    done, pending = wait(pending, return_when=FIRST_COMPLETED)
                    for future in done:
                        future.result()
                try:
                    tickets = gate.acquire([1 + int(tasks[i][0].use_hc) for i in group],
                                           kind=kind(tasks[group[0]][0]), world=world, cancel=cancel)
                except Cancelled:
                    break  # If one of the missions asked for it, its own error comes first.
                for i, ticket in zip(group, tickets):
                    with launch_lock:
                        launch_counter[0] += 1
                        launch_idx = launch_counter[0]
                    pending.add(pool.submit(execute, i, ticket, launch_idx))
            for future in pending:
                future.result()
            if cancel.is_set():
                raise Cancelled("The run was stopped")
        finally:
            cancel.set()
    # Order of admission, and the host during each test.
    for order, result in enumerate(sorted(results.values(), key=lambda r: r.started_wall or 0), start=1):
        for record in result.tests:
            record["admitted"] = order
            record.update(host_samples.window(record["start_mono"], record["end_mono"]))
    boots = [r.boot_seconds for r in results.values() if r.boot_seconds and r.report.is_success()]
    if boots and not accelerated:
        save_test_weights({"server_boot": median(boots)})
    return [results[i] for i in range(len(tasks))]


def server_costs(result: ShardResult | None, args) -> dict:
    """What a finished server took, for the queue to judge the next one by, and whether it kept its frame rate."""
    if result is None:
        return {"failed": True}
    out = {"boot": result.boot_seconds and round(result.boot_seconds, 1), "boot_cpu": result.boot_cpu_seconds, "gib": result.peak_gib,
           "cores": result.peak_cores, "cpu_s": result.cpu_seconds}
    # A server beside an uncapped client runs as fast as it can, so it has no rate to keep.
    limit = getattr(args, "limit_fps", None)
    cap = limit if result.spec.use_hc else min(limit or 1000, getattr(args, "idle_fps", None) or 30)
    rates = [t["perf"]["fps"] for t in result.tests if t.get("perf", {}).get("fps") and t["perf"].get("real", 0) >= 5]
    if cap and rates:
        out["rate"] = round(min(rates) / cap, 2)
    return out


def record_history(args, run_id: str, results: Sequence[ShardResult], *, repeats: Sequence[int] | None = None,
                   shard_count: int | None = None) -> list[dict]:
    """Append one line per test to HISTORY_PATH, with the run, shard and conditions. Return the records."""
    rev = conditions.checkout_revision(REPO_ROOT)
    env = conditions.environment()
    now_wall, now_mono = time.time(), time.monotonic()
    count = shard_count or len(results)
    records = []
    for i, res in enumerate(results):
        seen = {t["test"] for t in res.tests}
        common = {"run": run_id, "rev": rev, "filter": args.filter or "", "hc_run": bool(args.hc),
                  "jobs": str(args.jobs), "shards": count, "shard": (res.spec.index - 1) % count + 1,
                  "shard_hc": res.spec.use_hc, "shard_tests": len(res.spec.tests),
                  "repeat": repeats[i] if repeats else 1, "boot_seconds": res.boot_seconds,
                  "boot_cpu_s": res.boot_cpu_seconds, "peak_gib": res.peak_gib, "peak_cores": res.peak_cores,
                  "started_utc": res.started_utc, "shard_timed_out": res.report.timed_out,
                  "plan": getattr(args, "plan_id", "lpt"),
                  **frame_settings(args), **(res.environment or env)}
        for test in res.tests:
            rec = {k: v for k, v in test.items() if k not in ("start_mono", "end_mono")}
            rec["time"] = round(now_wall - (now_mono - test["start_mono"]), 1)
            records.append({**common, **rec})
        for position, name in enumerate(res.spec.tests, start=1):
            if name not in seen:
                records.append({**common, "test": name, "verdict": "missing", "position": position})
    conditions.append_history(HISTORY_PATH, records, exclusive)
    return records


def print_conditions(records: Sequence[dict]) -> None:
    """Conditions of each failed or missing test, so a failure can be tied to load or to earlier tests."""
    bad = [r for r in records if r.get("verdict") in ("fail", "missing") or r.get("script_errors")]
    if not bad:
        return
    print("\nConditions of failed tests (history: python3 tools/suite_history.py):")
    for rec in bad:
        tag = f"R{rec['repeat']} " if rec.get("repeat", 1) > 1 or len({r.get('repeat') for r in records}) > 1 else ""
        errors = f", {rec['script_errors']} script errors" if rec.get("script_errors") else ""
        print(f"  - {tag}S{rec['shard']} {rec['test']} [{rec['verdict']}{errors}]: {conditions.describe(rec)}")


def print_host(results: Sequence[ShardResult]) -> None:
    """Say so when the servers ran on another machine."""
    for host in sorted({res.environment["host"] for res in results if res.environment}):
        print(f"Host:          {host}")


def _print_summary(
    report: TestReport,
    elapsed: float,
    *,
    require_hc: bool = False,
    shard_results: Sequence[ShardResult] | None = None,
    records: Sequence[dict] = (),
    frame: dict | None = None,
) -> None:
    print("\n================ bCombat Test Summary ================")
    print(f"Elapsed:       {elapsed:.1f}s")
    print_host(shard_results or ())
    if frame is not None:
        print(f"Frame:         {describe_frame(frame)}")
        for name, with_client in (("no client", False), ("with client", True)):
            group = [t for res in shard_results or () if res.spec.use_hc == with_client for t in res.tests]
            if group:
                print(f"  {name + ':':13}{describe_observed(frame_observed(group))}")
    if shard_results and len(shard_results) > 1:
        print(f"Workers:       {len(shard_results)} parallel shards")
    print(f"Suite Done:    {report.suite_done} (timed_out={report.timed_out})")
    print(f"Passed:        {len(report.passed)}")
    print(f"Failed:        {len(report.failed)}")
    print(f"Skipped:       {len(report.skipped)}")
    print(f"Script Errors: {len(report.script_errors)}")
    if require_hc:
        hc_passed = "test_hc_locality" in report.passed
        print(f"HC Required:   True (test_hc_locality passed={hc_passed})")

    if shard_results and len(shard_results) > 1:
        print("\nShard breakdown:")
        for res in sorted(shard_results, key=lambda r: r.spec.index):
            r = res.report
            # Only the shard that holds the locality test must pass it; a written plan has other client shards.
            status = "PASS" if r.is_success(require_hc=(require_hc and "test_hc_locality" in res.spec.tests)) else (
                "TIMEOUT" if r.timed_out else "FAIL"
            )
            hc_tag = " hc=1" if res.spec.use_hc else ""
            fps = [t["perf"]["fps"] for t in res.tests if "fps" in t.get("perf", {})]
            fps_min = [t["perf"]["fpsmin"] for t in res.tests if t.get("perf", {}).get("fpsmin", -1) >= 0]
            if fps:
                hc_tag += f" fps={min(fps):.0f}/{min(fps_min) if fps_min else -1:.0f}"
            longest = max(((t["perf"]["maxms"], t["test"]) for t in res.tests if t.get("perf", {}).get("maxms", -1) >= 0),
                          default=None)
            if longest:
                hc_tag += f" longest={longest[0]:.0f}ms({longest[1]})"
            p95 = [t["steps"]["p95"] for t in res.tests if "p95" in t.get("steps", {})]
            if p95:
                hc_tag += f" step95={max(p95)}ms"
            print(
                f"  - S{res.spec.index} [{status}] {res.elapsed:5.1f}s{hc_tag} "
                f"pass={len(r.passed)} fail={len(r.failed)} skip={len(r.skipped)} err={len(r.script_errors)} "
                f"({', '.join(res.spec.tests)})"
            )

    if report.failed:
        print("\nFailed tests:")
        for item in report.failed:
            print(f"  - {item}")

    if require_hc and "test_hc_locality" not in report.passed:
        print("\nHeadless Client requirement failed:")
        print("  - --hc was requested, but `test_hc_locality` did not pass (check HC1 connection).")

    if report.script_errors:
        print("\nDetected Arma 3 script errors / warnings:")
        for err in report.script_errors[:25]:
            print(f"  ! {err}")
        if len(report.script_errors) > 25:
            print(f"  ... ({len(report.script_errors) - 25} more)")

    print_conditions(records)

    verdict = "PASS" if report.is_success(require_hc=require_hc) else "FAIL"
    print(f"\nVerdict:       {verdict}")
    print("======================================================")


def _run_repeats(
    args: argparse.Namespace,
    selected_tests: Sequence[str],
    shards: Sequence[ShardSpec],
    repeat: int,
) -> int:
    """Run the same shard plan `repeat` times at once and report how often each test passed.

    Concurrent copies load the host more than sequential runs do, so they flush out timing flakes
    faster. Timings are not cached from these runs because the extra load inflates them.
    """
    run_id = uuid.uuid4().hex[:8]
    run_dir = TEST_OUT_DIR / "runs" / run_id
    run_dir.mkdir(parents=True, exist_ok=True)
    plan = expand_repeats(shards, repeat)
    base_count = len(shards)

    try:
        print(
            f"[run_tests] Flakiness run {run_id}: {len(selected_tests)} test(s) in {base_count} shard(s) "
            f"× {repeat} repeat(s) = {len(plan)} container(s)"
        )
        frame = frame_settings(args)
        server_cfg = frame_server_config(SERVER_CFG_PATH, frame["idle_fps"], run_dir)
        base_pbos: dict[int, Path] = {}
        for shard in shards:
            tmp_pbo = run_dir / f"shard_{shard.index}.VR.pbo"
            digest = pack_pbo(
                MISSION_SRC_DIR,
                tmp_pbo,
                overrides=frame_overrides(frame, shard.tests, args.ground_cell, args.action_records),
            )
            hashed_pbo = run_dir / f"shard_{shard.index}_{digest[:8]}.VR.pbo"
            tmp_pbo.rename(hashed_pbo)
            base_pbos[shard.index] = hashed_pbo

        start_time = time.monotonic()
        tasks = [(spec, base_pbos[(spec.index - 1) % base_count + 1],
                  f"r{rep}s{(spec.index - 1) % base_count + 1}", args.mod_dir) for rep, spec in plan]
        results = [(rep, result) for (rep, _), result in zip(plan, dispatch(
            args, run_id, tasks, server_cfg=server_cfg,
            max_live=getattr(args, "max_live", None) and args.max_live * repeat))]

        elapsed = time.monotonic() - start_time
        results.sort(key=lambda item: item[1].spec.index)

        if args.save_log:
            log_path = Path(args.save_log)
            log_path.parent.mkdir(parents=True, exist_ok=True)
            sections = [
                f"===== REPEAT {rep}/{repeat} SHARD {(res.spec.index - 1) % base_count + 1}/{base_count} "
                f"(container={res.container_name}, hc={int(res.spec.use_hc)}, elapsed={res.elapsed:.1f}s, "
                f"tests={','.join(res.spec.tests)}) =====\n" + "".join(res.captured_lines)
                for rep, res in results
            ]
            log_path.write_text("\n".join(sections), encoding="utf-8")
            print(f"[run_tests] Saved captured log to {log_path}")

        require_hc = bool(args.hc and "test_hc_locality" in selected_tests)
        reports: dict[int, TestReport] = {}
        for rep in range(1, repeat + 1):
            rep_results = [res for r, res in results if r == rep]
            reports[rep] = merge_reports(rep_results, expected_tests=selected_tests)
            if getattr(args, "fixed_shards", False):
                reports[rep].failed.extend(client_problems(rep_results))

        print("\n================ bCombat Flakiness Summary ================")
        print(f"Elapsed:       {elapsed:.1f}s ({len(plan)} containers)")
        print_host([res for _, res in results])
        print(f"Frame:         {describe_frame(frame)}; "
              f"{describe_observed(frame_observed([t for _, res in results for t in res.tests]))}")
        for rep, rep_report in reports.items():
            ok = rep_report.is_success(require_hc=require_hc)
            print(
                f"  - R{rep} [{'PASS' if ok else 'FAIL'}] pass={len(rep_report.passed)} "
                f"fail={len(rep_report.failed)} err={len(rep_report.script_errors)}"
                f"{' TIMEOUT' if rep_report.timed_out else ''}"
            )
        print("\nPer test (repeats passed / run):")
        for name, (passed, total) in summarize_repeats(reports, selected_tests).items():
            flag = "" if passed == total else "   <-- flaky or failing"
            print(f"  {passed:>3}/{total:<3} {name}{flag}")
        failures = [(rep, item) for rep, rr in reports.items() for item in rr.failed]
        if failures:
            print("\nFailures:")
            for rep, item in failures:
                print(f"  - R{rep} {item}")
        errors = [(rep, err) for rep, rr in reports.items() for err in rr.script_errors]
        if errors:
            print("\nDetected Arma 3 script errors / warnings:")
            for rep, err in errors[:25]:
                print(f"  ! R{rep} {err}")
        print_conditions(record_history(args, run_id, [res for _, res in results],
                                        repeats=[rep for rep, _ in results], shard_count=base_count))
        all_ok = all(rr.is_success(require_hc=require_hc) for rr in reports.values())
        print(f"\nVerdict:       {'PASS' if all_ok else 'FAIL'} ({sum(rr.is_success(require_hc=require_hc) for rr in reports.values())}/{repeat} repeats passed)")
        print("===========================================================")
        if all_ok:
            return 0
        return 2 if any(rr.timed_out for rr in reports.values()) else 1
    finally:
        shutil.rmtree(run_dir, ignore_errors=True)


def cmd_run(args: argparse.Namespace) -> int:
    """Build mod, pack per-shard VR mission PBOs, run Docker Arma 3 servers, and evaluate logs."""
    try:
        repeat = max(1, int(getattr(args, "repeat", 1) or 1))
        host = run_capacity(args)
        jobs = resolve_jobs(args.jobs or (1 if repeat > 1 or args.pool else "auto"), host=host)
        all_tests = parse_registered_tests(INIT_SERVER_PATH)
        selected_tests = filter_tests(all_tests, args.filter)
        weights = load_test_weights()
        args.fixed_shards = use_written_plan(args)
        if args.fixed_shards:
            # Composition from the written plan; -j only bounds how many shards run at once.
            plan = load_shard_plan()
            shards = fixed_shards(plan, selected_tests, enable_hc=args.hc)
            args.plan_id = "fixed-" + hashlib.sha256(SHARD_PLAN_PATH.read_bytes()).hexdigest()[:8]
            args.max_live = None if wide_open(args.jobs) and repeat == 1 else jobs
            print(f"[run_tests] Shard plan {args.plan_id} ({SHARD_PLAN_PATH.name}): {len(shards)} shard(s), "
                  f"{sum(sp.use_hc for sp in shards)} with a client, "
                  + (f"at most {args.max_live} at a time" if args.max_live else "as many at a time as there is room for"))
        else:
            shards = partition_tests(selected_tests, jobs, enable_hc=args.hc, weights=weights,
                                     boot_width=host.cpus, boot_seconds=weights.get("server_boot", 0))
        frame = frame_settings(args)

        if args.pool:
            if (not args.filter or args.hc or repeat > 1 or args.no_build
                    or set(selected_tests).intersection((*HC_TESTS, "test_smoke_init"))):
                raise RuntimeError("--pool requires a focused -k selection without HC or startup tests, "
                                   "--hc, --repeat or --no-build. Omit --pool for fresh servers.")
            if frame != FRAME_DEFAULTS or getattr(args, "fixed_shards", False):
                raise RuntimeError("--idle-fps, --limit-fps, --step-trace and --fixed-shards need fresh servers. "
                                   "Omit --pool.")
            if args.ground_cell != conditions.GROUND_CELL:
                raise RuntimeError("--ground-cell needs fresh servers. Omit --pool.")
            if args.action_records:
                raise RuntimeError("--action-records needs fresh servers. Omit --pool.")
        else:
            args.mod_dir = snapshot_build(args.snapshot, args.no_build)
        check_docker_available()
        if not docker_volume_exists(args.volume):
            raise RuntimeError(
                f"Docker volume `{args.volume}` does not exist. "
                f"Run `python3 tools/run_tests.py seed --volume {args.volume}` first."
            )
    except RuntimeError as exc:
        print(f"[run_tests] ERROR: {exc}", file=sys.stderr)
        return 2

    if repeat > 1:
        return _run_repeats(args, selected_tests, shards, repeat)

    run_id = uuid.uuid4().hex[:8]
    run_dir = TEST_OUT_DIR / "runs" / run_id
    run_dir.mkdir(parents=True, exist_ok=True)
    multi_shard = len(shards) > 1
    need_manifest = (multi_shard or bool(args.filter) or frame["step_trace"]
                     or args.ground_cell != conditions.GROUND_CELL or bool(args.action_records))

    shard_pbos: list[tuple[ShardSpec, Path]] = []
    try:
        if args.pool:
            start_time = time.monotonic()
            outputs = warm_pool.run(
                args, MISSION_SRC_DIR, pack_pbo, snapshot_build, parse_rpt_log, shards,
                lambda spec: shard_timeout(args.timeout, spec.est_weight, DEFAULT_TIMEOUT))
            shard_results = [ShardResult(spec, *output, {}) for spec, output in zip(shards, outputs)]
        elif not need_manifest:
            print(f"[run_tests] Packing mission PBO -> {MISSION_PBO_PATH}")
            isolated_pbo = run_dir / "shard_1.VR.pbo"
            pack_pbo(MISSION_SRC_DIR, isolated_pbo)
            published = run_dir / "published.VR.pbo"
            shutil.copy2(isolated_pbo, published)
            published.replace(MISSION_PBO_PATH)
            shard_pbos.append((shards[0], isolated_pbo))
        else:
            print(
                f"[run_tests] Packing {len(shards)} shard mission PBO(s) "
                f"({len(selected_tests)} test(s), run_id={run_id})..."
            )
            for shard in shards:
                tmp_pbo = run_dir / f"shard_{shard.index}.VR.pbo"
                digest = pack_pbo(
                    MISSION_SRC_DIR,
                    tmp_pbo,
                    overrides=frame_overrides(frame, shard.tests, args.ground_cell, args.action_records),
                )
                hashed_pbo = run_dir / f"shard_{shard.index}_{digest[:8]}.VR.pbo"
                tmp_pbo.rename(hashed_pbo)
                shard_pbos.append((shard, hashed_pbo))

        if not args.pool:
            server_cfg = frame_server_config(SERVER_CFG_PATH, frame["idle_fps"], run_dir)
            start_time = time.monotonic()
            tasks = [(spec, pbo, None, args.mod_dir) for spec, pbo in shard_pbos]
            shard_results = dispatch(args, run_id, tasks, server_cfg=server_cfg,
                                     max_live=getattr(args, "max_live", None))

        elapsed = time.monotonic() - start_time
        ordered_results = sorted(shard_results, key=lambda r: r.spec.index)

        if args.save_log:
            log_path = Path(args.save_log)
            log_path.parent.mkdir(parents=True, exist_ok=True)
            if len(ordered_results) == 1:
                log_path.write_text("".join(ordered_results[0].captured_lines), encoding="utf-8")
            else:
                sections: list[str] = []
                for res in ordered_results:
                    header = (
                        f"===== SHARD {res.spec.index}/{len(ordered_results)} "
                        f"(container={res.container_name}, hc={int(res.spec.use_hc)}, "
                        f"elapsed={res.elapsed:.1f}s, tests={','.join(res.spec.tests)}) =====\n"
                    )
                    sections.append(header + "".join(res.captured_lines))
                log_path.write_text("\n".join(sections), encoding="utf-8")
            print(f"[run_tests] Saved captured log to {log_path}")

        require_hc = bool(args.hc and "test_hc_locality" in selected_tests)
        report = merge_reports(ordered_results, expected_tests=selected_tests)
        if getattr(args, "fixed_shards", False):
            report.failed.extend(client_problems(ordered_results))
        records = record_history(args, run_id, ordered_results) if not args.pool else []
        _print_summary(report, elapsed, require_hc=require_hc, shard_results=ordered_results, records=records,
                       frame=None if args.pool else frame)

        if report.is_success(require_hc=require_hc):
            measured_timings: dict[str, float] = {}
            for res in ordered_results:
                if res.environment is None:  # Another machine's durations say nothing about this one's.
                    measured_timings.update(res.timings)
            save_test_weights(measured_timings)
            return 0
        return 2 if report.timed_out else 1
    finally:
        shutil.rmtree(run_dir, ignore_errors=True)


WORKTREE_REF = "."


@dataclasses.dataclass
class AbBuild:
    label: str
    ref: str
    description: str
    mod_dir: Path
    mode: str
    revision: str | None

    def provenance(self) -> dict:
        return {"mode": self.mode, "revision": self.revision,
                "mod_sha256": artifacts.tree_digest(self.mod_dir),
                "pbo_sha256": artifacts.file_digest(self.mod_dir / "addons/bcombat_main.pbo")}


@dataclasses.dataclass(frozen=True)
class BenchScenario:
    bench: str
    name: str
    seconds: int
    trials: int

    @property
    def key(self) -> str:
        return f"{self.bench}/{self.name}"


def load_bench_scenarios(
    benches: Sequence[str], mission_dir: Path = MISSION_SRC_DIR
) -> list[BenchScenario]:
    """Read the shared SQF scenario headers: [name, window, trials, fixture arguments...]."""
    scenarios: list[BenchScenario] = []
    for bench in benches:
        path = mission_dir / "bench" / f"{bench}.sqf"
        source = path.read_text(encoding="utf-8")
        block = re.search(r"^private _scenarios = \[\n(.*?)^\];", source, re.M | re.S)
        if block is None:
            raise RuntimeError(f"No scenario declarations in {path}.")
        seen: set[str] = set()
        for line in block[1].splitlines():
            if not line.strip() or line.lstrip().startswith("//"):
                continue
            row = re.match(r'^\s*\["(\w+)",\s*([1-9]\d*),\s*([1-9]\d*),', line, re.ASCII)
            if row is None or row[1] in seen:
                raise RuntimeError(f"Invalid or duplicate scenario declaration in {path}: {line.strip()}")
            seen.add(row[1])
            scenarios.append(BenchScenario(bench, row[1], int(row[2]), int(row[3])))
        if not seen:
            raise RuntimeError(f"No scenario declarations in {path}.")
    return scenarios


def plan_bench_repeats(scenarios: Sequence[BenchScenario], repeat: int, jobs: int,
                       boot_width: int | None = None, boot_seconds: float = 0,
                       *, fresh_missions: bool = False) -> list[dict[BenchScenario, int]]:
    """Assign each copy to a distinct pair. Each value is the original repeat number."""
    if fresh_missions:
        return [{scenario: rep} for rep in range(1, repeat + 1) for scenario in scenarios]
    count = min(repeat * len(scenarios), max(repeat, jobs // 2))
    bins = [{} for _ in range(count)]
    loads = [boot_seconds * (i // boot_width) if boot_width else 0 for i in range(count)]
    for scenario in sorted(scenarios, key=lambda s: -s.seconds):
        for rep, index in enumerate(sorted(range(count), key=loads.__getitem__)[:repeat], 1):
            bins[index][scenario] = rep
            loads[index] += scenario.seconds
    # Keep registration order and original scenario coordinates within each mission.
    return [{s: bucket[s] for s in scenarios if s in bucket} for bucket in bins if bucket]


def filter_scenarios(scenarios, expr):
    if not expr:
        return scenarios
    # `=name` picks the scene of exactly that name: `cover_80_lethal` alone also matches `cover_80_lethal_bare`.
    parts = [part.strip() for part in expr.split(",") if part.strip()]
    keys = set()
    for part in (part[1:] for part in parts if part.startswith("=")):
        exact = {s.key for s in scenarios if part in (s.name, s.key)}
        if not exact:
            raise RuntimeError(f"No scenario is named `{part}`. Available: {', '.join(s.key for s in scenarios)}")
        keys |= exact
    loose = [part for part in parts if not part.startswith("=")]
    if loose or not keys:
        keys |= set(filter_tests([s.key for s in scenarios], ",".join(loose)))
    return [s for s in scenarios if s.key in keys]


def bench_row_problems(
    rows: Sequence[dict[str, str]], scenarios: Sequence[BenchScenario]
) -> list[str]:
    """Require exactly one metric row per declared trial, including on partial runs."""
    expected = Counter((s.bench, s.name, str(trial)) for s in scenarios for trial in range(s.trials))
    actual = Counter((r["bench"], r["scenario"], r.get("trial", "")) for r in rows)
    return [
        f"{label} rows: {', '.join('/'.join(key) for key in sorted(difference))}"
        for label, difference in (("missing", expected - actual), ("extra or duplicate", actual - expected))
        if difference
    ]


def _git(*args: str, cwd: Path = REPO_ROOT) -> str:
    proc = subprocess.run(
        ["git", *args],
        cwd=cwd,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
        check=False,
    )
    if proc.returncode != 0:
        raise RuntimeError(f"`git {' '.join(args)}` failed: {proc.stderr.strip()}")
    return proc.stdout.strip()


def ab_checkout() -> dict:
    return {"revision": _git("rev-parse", "HEAD"),
            "dirty": bool(_git("status", "--porcelain", "--untracked-files=all"))}


def check_ab_source(checkout: dict) -> tuple[str, str]:
    if ab_checkout() != checkout:
        raise RuntimeError("Checkout revision or dirty state changed during A/B preparation. Retry on a stable checkout.")
    # A second edit to an already dirty addon can leave Git status unchanged.
    return artifacts.tree_digest(REPO_ROOT / "addons"), artifacts.tree_digest(REPO_ROOT / ".hemtt")


def freeze_ab_fixtures(root: Path, checkout: dict, mission_digest: str, config_digest: str) -> tuple[Path, Path]:
    """Use exactly the mission and configuration checked at scenario selection for every worker."""
    mission = shutil.copytree(MISSION_SRC_DIR, root / "mission")
    server_cfg = shutil.copyfile(SERVER_CFG_PATH, root / "server.cfg")
    if (artifacts.tree_digest(mission) != mission_digest
            or artifacts.file_digest(server_cfg) != config_digest or ab_checkout() != checkout):
        raise RuntimeError("Benchmark inputs changed during preparation. Retry on a stable checkout.")
    return mission, server_cfg


def apply_world_fixtures(
    mission: Path, server_cfg: Path, checkout: dict, world: str
) -> tuple[str, str]:
    """Adapt frozen VR fixtures for a non-VR world and return updated (mission_digest, config_digest)."""
    world_name = validate_world_name(world)
    if world_name.lower() == "vr":
        return artifacts.tree_digest(mission), artifacts.file_digest(server_cfg)
    world_sqm = HARNESS_DIR / "worlds" / world_name / "mission.sqm"
    if world_sqm.is_file():
        shutil.copyfile(world_sqm, mission / "mission.sqm")
    cfg_bytes = server_cfg.read_bytes()
    if cfg_bytes.count(b"bcombat_test.VR") != 1:
        raise RuntimeError(f"Expected one `bcombat_test.VR` template entry in {SERVER_CFG_PATH}.")
    server_cfg.write_bytes(cfg_bytes.replace(b"bcombat_test.VR", f"bcombat_test.{world_name}".encode("ascii")))
    if ab_checkout() != checkout:
        raise RuntimeError("Benchmark inputs changed during preparation. Retry on a stable checkout.")
    return artifacts.tree_digest(mission), artifacts.file_digest(server_cfg)


def snapshot_build(root: Path, no_build: bool, *, expected_checkout: dict | None = None) -> Path:
    """A second harness invocation can rebuild the checkout while servers are running."""
    frozen = root / "current"
    if not frozen.exists():
        with exclusive(TEST_OUT_DIR / "build.lock"):
            if expected_checkout is not None:
                source = check_ab_source(expected_checkout)
            if not no_build:
                run_hemtt_build()
            if not (HEMTT_BUILD_DIR / "addons/bcombat_main.pbo").is_file():
                raise RuntimeError("Missing bCombat build. Run without --no-build first.")
            shutil.copytree(HEMTT_BUILD_DIR, frozen)
            if expected_checkout is not None and check_ab_source(expected_checkout) != source:
                raise RuntimeError("Addon or HEMTT inputs changed during the A/B build. Retry on a stable checkout.")
    return frozen


def _prepare_ab_build(label: str, ref: str, tmp_root: Path, checkout: dict, *, no_build: bool) -> AbBuild:
    if ref == WORKTREE_REF:
        mode = "no_build" if no_build else "working_tree"
        sha = None if no_build else checkout["revision"]
        description = ("existing build (--no-build, source unknown)" if no_build else
                       f"working tree ({sha}{' + uncommitted changes' if checkout['dirty'] else ''})")
        mod_dir = snapshot_build(tmp_root, no_build, expected_checkout=None if no_build else checkout)
    else:
        sha = _git("rev-parse", "--verify", f"{ref}^{{commit}}")
        version = Path(shutil.which("hemtt") or "hemtt").read_bytes()
        key = sha + "-" + hashlib.sha256(version + b"build --no-bin").hexdigest()[:12]
        cache = TEST_OUT_DIR / "builds"
        mod_dir = cache / key
        with exclusive(cache / f"{key}.lock"):
            if (mod_dir / "addons/bcombat_main.pbo").is_file():
                mode = "cached"
                print(f"[run_tests] Reusing {ref} ({sha[:7]})")
            else:
                mode = "git"
                # Export tracked inputs only. No mutation or pruning of the user's worktrees.
                src = tmp_root / label
                archive = tmp_root / f"{label}.tar"
                subprocess.run(["git", "archive", "-o", str(archive), sha], cwd=REPO_ROOT, check=True)
                with tarfile.open(archive) as tar:
                    tar.extractall(src, filter="data")
                run_hemtt_build(src)
                with tempfile.TemporaryDirectory(dir=cache) as temp:
                    staged = Path(temp) / "build"
                    shutil.copytree(src / ".hemttout/build", staged)
                    if not (staged / "addons/bcombat_main.pbo").is_file():
                        raise RuntimeError(f"Missing mod PBO for {ref}")
                    staged.rename(mod_dir)
            mod_dir = shutil.copytree(mod_dir, tmp_root / f"{label}-mod")
        description = f"`Git build` ({sha})"
    return AbBuild(label, ref, description, mod_dir, mode, sha)


def ab_environment(results) -> dict:
    """Only record observed versions, never raw log lines, image arguments or environment."""
    def versions(pattern):
        return [match[1] if (match := re.search(pattern, "".join(result.captured_lines))) else None
                for *_, result in results]

    try:
        output = subprocess.run(["hemtt", "--version"], stdout=subprocess.PIPE,
                                stderr=subprocess.STDOUT, text=True).stdout
    except OSError:
        output = ""
    hemtt = re.search(r"hemtt (\d+(?:\.\d+)+)", output, re.I)
    return {"hemtt": hemtt[1] if hemtt else None, "python": sys.version.split()[0],
            "arma": versions(r"Arma 3 Console version (\d+(?:\.\d+)+)"),
            "cba": versions(r"(?:VERSIONING:cba=|cba_main\.pbo - )(\d+(?:\.\d+)+)")}


def observe_clock(clock: dict, side: str, result: ShardResult, shard: list[BenchScenario]) -> list[str]:
    """Preserve raw observations. Faulty instrumentation fails the run, bad cadence excludes a pair."""
    census, observations, errors = benchmark_clock.parse(result.captured_lines)
    if sorted(s.key for s in shard) != sorted(f"{s['benchmark']}/{s['scenario']}" for s in observations):
        errors.append("missing or unexpected scenario clock")
    if clock["time_scale"] == 2:
        if not census:
            errors.append("missing compensation census")
        elif clock["census"][side] and clock["census"][side] != census:
            errors.append("compensation census changed between missions")
        else:
            clock["census"][side] = census
    reasons = list(errors)
    for s in observations:
        if s["mission_s"] > 0 and s["real_s"] > 0:
            s["speed"] = s["mission_s"] / s["real_s"]
            s["fps_mission"] = s["frames"] / s["mission_s"]
        reasons.extend(f"{s['scenario']} {reason}" for reason in artifacts.clock_reasons(clock, s))
    clock["missions"].append({"side": side, "pair": result.spec.index, "scenarios": observations,
                              "reasons": reasons})
    return errors


def retained_rows(metadata: dict, plan, rows_by_label: dict) -> dict:
    """Drop both sides of an affected mission pair, including its other scenes if chained."""
    rejected = artifacts.excluded_pairs(metadata)
    if not rejected:
        return rows_by_label
    omitted = {(s.bench, s.name, str(rep)) for pair in rejected for s, rep in plan[pair - 1].items()}
    return {label: [r for r in rows if (r["bench"], r["scenario"], r["rep"]) not in omitted]
            for label, rows in rows_by_label.items()}


def cmd_ab(args: argparse.Namespace) -> int:
    """Run the opt-in benchmark scenarios against two builds and compare their metrics."""
    try:
        world = validate_world_name(getattr(args, "world", "VR"))
        fresh_missions = ab_defaults(args)
        randomize_order = bool(getattr(args, "randomize_order", False))
        order_seed_arg = getattr(args, "order_seed", None)
        frame = frame_settings(args)
        forced = parse_forced_settings(getattr(args, "force_setting", None))
        setups = side_setups(args, forced)
        if args.clock and args.clock["time_scale"] == 2 and os.environ.get("BCOMBAT_ARMA_BACKGROUND") == "1":
            raise RuntimeError("A run at twice the speed holds the others back, so it cannot be a background run")
        checkout = ab_checkout()
        src_mission_digest = artifacts.tree_digest(MISSION_SRC_DIR)
        src_config_digest = artifacts.file_digest(SERVER_CFG_PATH)
        benches = parse_registered_bench(INIT_SERVER_PATH, world=world)
        if not benches:
            raise RuntimeError(
                f"No benchmarks registered for world `{world}` in {INIT_SERVER_PATH}."
            )
        selected = filter_tests(benches, args.filter)
        scenarios = filter_scenarios(load_bench_scenarios(selected, MISSION_SRC_DIR), args.scenario)
        selected = list(dict.fromkeys(s.bench for s in scenarios))
        repeat = max(1, int(args.repeat))
        node = remote_node.wanted(args)
        host = run_capacity(args)
        # Fresh missions are planned one by one, so without a number the queue alone sets how many run at once.
        jobs = host.live if fresh_missions and wide_open(args.jobs) else resolve_jobs(args.jobs, bench=True, host=host)
        if args.clock:
            jobs = min(jobs, clock_width(args.clock, host))
        plan = plan_bench_repeats(
            scenarios, repeat, jobs, max(1, min(jobs, host.cpus) // 2),
            load_test_weights().get("server_boot", 0), fresh_missions=fresh_missions,
        )
        resolved_seed, pair_order = build_ab_dispatch_order(
            len(plan), randomize_order=randomize_order, order_seed=order_seed_arg,
            scenes=[tuple(sorted(s.key for s in copies)) for copies in plan],
        )
        check_docker_available()
        if not docker_volume_exists(args.volume):
            raise RuntimeError(
                f"Docker volume `{args.volume}` does not exist. "
                f"Run `python3 tools/run_tests.py seed --volume {args.volume}` first."
            )
    except (OSError, RuntimeError) as exc:
        print(f"[run_tests] ERROR: {exc}", file=sys.stderr)
        return 2

    run_id = (artifacts.ACCELERATED_PREFIX if args.clock and args.time_scale == 2 else "ab1-") + uuid.uuid4().hex[:12]
    out_dir = TEST_OUT_DIR / "ab" / run_id
    out_dir.mkdir(parents=True)
    tmp_root = Path(tempfile.mkdtemp(prefix=f"bcombat_ab_{run_id}_"))
    builds: list[AbBuild] = []

    try:
        try:
            for label, ref in (("base", args.base), ("head", args.head)):
                builds.append(_prepare_ab_build(label, ref, tmp_root, checkout, no_build=args.no_build))
            mission, server_cfg = freeze_ab_fixtures(tmp_root, checkout, src_mission_digest, src_config_digest)
            # Benchmarks run what players get. The checked-in file forces a value that only test_settings_init needs. The
            # frozen copy is changed before its digest is taken, so the digest tells runs of different settings apart.
            (mission / SETTINGS_FILE).write_bytes(render_settings_file(forced))
            if args.clock:
                files = {}
                benchmark_clock.overlay(args.time_scale, args.clock["idle_client"], files, source=mission)
                for name, data in files.items():
                    (mission / name).parent.mkdir(exist_ok=True, parents=True)
                    (mission / name).write_bytes(data)
            mission_digest, config_digest = apply_world_fixtures(mission, server_cfg, checkout, world)
            if frame["idle_fps"] is not None:
                # The cap is part of the frozen configuration, so its digest tells runs of different caps apart.
                server_cfg = frame_server_config(server_cfg, frame["idle_fps"], tmp_root / "frame")
                config_digest = artifacts.file_digest(server_cfg)
            # A side with settings of its own gets a copy of the same mission that differs in the settings file alone.
            side_missions = {b.label: mission for b in builds}
            for side, own in (setups or {}).items():
                if own["settings"]:
                    side_missions[side] = shutil.copytree(mission, tmp_root / f"mission-{side}")
                    (side_missions[side] / SETTINGS_FILE).write_bytes(
                        render_settings_file(dict(sorted({**forced, **own["settings"]}.items()))))
                own["mission_sha256"] = artifacts.tree_digest(side_missions[side])
        except (OSError, RuntimeError, ValueError) as exc:
            print(f"[run_tests] ERROR: {exc}", file=sys.stderr)
            return 2

        # Pack each distinct assignment once from this checkout and give both builds that PBO, or each its own where the
        # sides are set up differently.
        missions: dict[tuple, Path] = {}
        worker_pbos: dict[str, list[str]] = {b.label: [] for b in builds}
        runs = []
        for index, copies in enumerate(plan, 1):
            shard = list(copies)
            spec = ShardSpec(index, list(dict.fromkeys(s.bench for s in shard)), bool(args.clock and args.clock["idle_client"]),
                             sum(s.seconds for s in shard))
            for build in builds:
                own = (setups or {}).get(build.label, {"settings": {}, "records": None})
                assignment = (tuple(shard), side_missions[build.label], own["records"])
                if assignment not in missions:
                    pbo_path = out_dir / f"bench-{len(missions) + 1}.{world}.pbo"
                    manifest = json.dumps([[s.bench, s.name] for s in shard])
                    pack_pbo(side_missions[build.label], pbo_path, overrides={
                        **frame_overrides(frame, spec.tests, action_records={"on": 1, "trace": 2, "off": -1}.get(own["records"], 0)),
                        "bench_manifest.sqf": manifest.encode("utf-8"),
                    })
                    missions[assignment] = pbo_path
                worker_pbos[build.label].append(artifacts.file_digest(missions[assignment]))
                runs.append((build, copies, f"{build.label}-s{index}", spec, missions[assignment], shard))
        (out_dir / "plan.json").write_text(json.dumps([
            {s.key: rep for s, rep in copies.items()} for copies in plan], indent=2))
        workers = max(1, min(jobs, len(runs)))
        metadata = {
            "table_sum": artifacts.TABLE_SUM,
            "checkout": checkout, "builds": {b.label: b.provenance() for b in builds},
            "mission_sha256": mission_digest, "server_cfg_sha256": config_digest,
            "worker_pbos": worker_pbos["base"],
            "scenarios": {s.key: {"seconds": s.seconds, "trials": s.trials} for s in scenarios},
            "options": {"repeat": repeat, "jobs": jobs, "workers": workers,
                        "timeout": args.timeout, "no_build": args.no_build},
            "frame": frame,
            "forced_settings": forced,
        }
        if node:
            metadata["host"] = node.host
        if setups:
            metadata["sides"] = {side: {**own, "worker_pbos": worker_pbos[side]} for side, own in setups.items()}
        if args.clock:
            metadata["clock"] = {**args.clock, "census": {"base": {}, "head": {}}, "missions": []}
        print(
            f"[run_tests] A/B run {run_id} (world={world}, fresh_missions={fresh_missions}, "
            f"randomize_order={randomize_order}): {', '.join(selected)} × {repeat} repeat(s) per build, "
            f"at most {workers} container(s) at a time, {'; '.join([artifacts.describe_forced(forced), *artifacts.side_lines(metadata)])}..."
        )

        started_utc = _utc_now()
        start_time = time.monotonic()
        tasks = [(spec, pbo, label, build.mod_dir) for build, _, label, spec, pbo, _ in runs]
        dispatched = dispatch(
            args, run_id, tasks, paired=True, server_cfg=server_cfg, world=world,
            pair_order=pair_order if randomize_order else None, max_live=workers,
        )
        results = [(build, copies, label, shard, result)
                   for (build, copies, label, _, _, shard), result in zip(runs, dispatched)]
        elapsed = time.monotonic() - start_time
        finished_utc = _utc_now()

        schedule_launches = []
        for build, copies, tag, shard, res in results:
            schedule_launches.append({
                "launch_index": res.launch_index,
                "pair_index": res.spec.index,
                "build": build.label,
                "label": tag,
                "scenarios": [s.key for s in shard],
                "reps": {s.key: rep for s, rep in copies.items()},
                "fresh_mission": len(shard) == 1,
                "container_name": res.container_name,
                "host": res.environment and res.environment["host"],  # None is the machine that ran the command
                "started_utc": res.started_utc,
                "finished_utc": res.finished_utc,
                "boot_seconds": round(res.boot_seconds, 3) if res.boot_seconds is not None else None,
                "boot_cpu_s": res.boot_cpu_seconds,
                **({"cpu_s": res.cpu_seconds, "peak_bytes": res.peak_bytes} if args.clock else {}),
                "wall_elapsed_s": round(res.elapsed, 3),
                "timed_out": res.report.timed_out,
                "suite_done": res.report.suite_done,
                "failed_count": len(res.report.failed),
                "script_error_count": len(res.report.script_errors),
            })
        schedule_launches.sort(key=lambda item: (item["launch_index"] or 0, item["pair_index"], item["build"]))
        schedule_doc = {
            "version": 1,
            "run_id": run_id,
            "world": world,
            "fresh_missions": fresh_missions,
            "randomize_order": randomize_order,
            "order_seed": resolved_seed,
            "jobs_requested": jobs,
            "workers_effective": workers,
            "pair_count": len(plan),
            "started_utc": started_utc,
            "finished_utc": finished_utc,
            "wall_elapsed_s": round(elapsed, 3),
            "planned_pair_order": [
                {"pair_index": p + 1, "first_build": ("base", "head")[first], "second_build": ("base", "head")[second]}
                for p, (first, second) in pair_order
            ],
            "launches": schedule_launches,
        }
        (out_dir / "schedule.json").write_text(json.dumps(schedule_doc, indent=2) + "\n", encoding="utf-8")

        rows_by_label: dict[str, list[dict[str, str]]] = {b.label: [] for b in builds}
        problems: list[str] = []
        metadata["environment"] = ab_environment(results)
        metadata["frame_observed"] = {b.label: frame_observed([t for build, *_, res in results if build is b
                                                               for t in res.tests]) for b in builds}
        settings_by_build: dict[str, list[dict]] = {b.label: [] for b in builds}
        overridden: dict[str, dict[str, list[str]]] = {b.label: {} for b in builds}
        own_settings = {b.label: (setups or {}).get(b.label, {}).get("settings", {}) for b in builds}
        for build, copies, tag, shard, res in results:
            settings = parse_settings(res.captured_lines)
            settings_by_build[build.label].append(settings)
            # What the other side alone forced must stay at its default here.
            other = own_settings["head" if build.label == "base" else "base"]
            expected = {**{name: settings["defaults"][name] for name in other if name in settings["defaults"]},
                        **forced, **own_settings[build.label]}
            for scenario, names in overridden_settings(res.captured_lines, expected).items():
                overridden[build.label][scenario] = sorted({*overridden[build.label].get(scenario, ()), *names})
            (out_dir / f"{tag}.log").write_text("".join(res.captured_lines), encoding="utf-8")
            rows = parse_bench_rows(res.captured_lines)
            repetitions = {(s.bench, s.name): rep for s, rep in copies.items()}
            for row in rows:
                row["rep"] = str(repetitions.get((row["bench"], row["scenario"]), 0))
            rows_by_label[build.label].extend(rows)
            previous = len(problems)
            report = res.report
            if report.timed_out or not report.suite_done:
                problems.append(f"{tag}: did not finish (timed_out={report.timed_out})")
            problems.extend(f"{tag}: {item}" for item in report.failed)
            problems.extend(f"{tag}: script error: {err.strip()}" for err in report.script_errors[:5])
            if Counter(report.passed) != Counter(res.spec.tests) or report.skipped or report.reported_failed:
                problems.append(f"{tag}: expected passes for {', '.join(res.spec.tests)}")
            problems.extend(f"{tag}: {item}" for item in bench_row_problems(rows, shard))
            if report.suite_done:
                problems.extend(f"{tag}: {item}" for item in settings_problems(
                    settings, {**forced, **own_settings[build.label]}, [s.key for s in shard]))
                problems.extend(f"{tag}: {item}" for item in record_problems(
                    res.captured_lines, (setups or {}).get(build.label, {}).get("records")))
            if args.clock:
                errors = observe_clock(metadata["clock"], build.label, res, shard)
                if len(problems) > previous:
                    metadata["clock"]["missions"][-1]["reasons"].append("fixture failed")
                problems.extend(f"{tag}: {item}" for item in errors)

        scenario_order = {(s.bench, s.name): index for index, s in enumerate(scenarios)}
        for rows in rows_by_label.values():
            rows.sort(key=lambda row: (
                int(row["rep"]), scenario_order.get((row["bench"], row["scenario"]), len(scenarios))
            ))

        merged = {label: merge_settings(records) for label, records in settings_by_build.items()}
        metadata["settings_observed"] = {label: record["scenarios"] for label, record in merged.items()}
        if any(overridden.values()):
            metadata["settings_overridden"] = overridden
        base_defaults, head_defaults = (merged[b.label]["defaults"] for b in builds)
        metadata["defaults_differ"] = {
            name: [base_defaults.get(name), head_defaults.get(name)]
            for name in sorted(base_defaults.keys() | head_defaults.keys())
            if base_defaults.get(name) != head_defaults.get(name)}

        header = [f"- **{b.label}**: {b.description}" for b in builds]
        header += [
            f"- Benchmarks: {', '.join(selected)}. {repeat} repeat(s) and {len(plan)} "
            f"container(s) per build, {elapsed:.0f} s wall clock.",
            "- Cells are means over all trials. `(n/N)` means only n of N trials produced a value "
            "(for example, the rest were never protected). Δ is head minus base.",
            ("- Screening only. Repeat at normal speed before drawing conclusions." if artifacts.accelerated(metadata)
             else "- Live scenarios vary from run to run. Use `--repeat`, or an A/A run (same ref twice), to judge noise."),
            f"- Frame: {artifacts.describe_frame(metadata) if args.clock else describe_frame(frame)}. "
            + "; ".join(f"{b.label}: {describe_observed(metadata['frame_observed'][b.label])}" for b in builds) + ".",
        ]
        if args.clock:
            header += [f"- {line}" for line in artifacts.clock_lines(metadata)]
        header += [f"- {line[0].upper()}{line[1:]}" for line in artifacts.settings_lines(metadata)]
        if problems:
            header.append(f"- **Run problems ({len(problems)})**, so read the numbers with care:")
            header += [f"  - {p}" for p in problems]
        else:
            header.append("- Run health: every container finished with no fixture failures and no script errors.")

        markdown = build_ab_report(("base", "head"), retained_rows(metadata, plan, rows_by_label), header_lines=header)
        report_path = out_dir / "report.md"
        csv_path = out_dir / "rows.csv"
        write_ab_csv(csv_path, rows_by_label)
        markdown = artifacts.publish(out_dir, markdown, metadata)
        if args.report:
            Path(args.report).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(report_path, args.report)
        if args.csv:
            Path(args.csv).parent.mkdir(parents=True, exist_ok=True)
            shutil.copy2(csv_path, args.csv)

        print("\n" + markdown)
        print(f"[run_tests] Report: {args.report or report_path}")
        print(f"[run_tests] Raw rows: {args.csv or csv_path}")
        print(f"[run_tests] Manifest: {out_dir / artifacts.MANIFEST}")
        print(f"[run_tests] Container logs: {out_dir}")
        return 1 if problems else 0
    finally:
        shutil.rmtree(tmp_root, ignore_errors=True)


def _run_parser_unit_tests() -> None:
    """Verify RPT log parsing, sharding, filtering, and merge verdict logic."""
    # 1. Clean pass with skip (diag_log quoted format) -> PASS without --hc, FAIL with --hc
    clean_log = [
        "20:00:01 [bcombat] config=packed defaults enable=true detector=native",
        '20:00:02 "[BCOMBAT_TEST] SUITE_START"',
        '20:00:03 "[BCOMBAT_TEST] PASS test_smoke_init"',
        '20:00:04 "[BCOMBAT_TEST] PASS test_degradation"',
        '20:00:05 "[BCOMBAT_TEST] SKIP test_hc_locality (HC1 not connected)"',
        '20:00:05 "[BCOMBAT_TEST] SUITE_DONE total=3 passed=2 failed=0 skipped=1"',
    ]
    r = parse_rpt_log(clean_log)
    assert r.is_success(), f"Expected clean log to pass: {r}"
    assert not r.is_success(require_hc=True), "Expected require_hc=True to fail when test_hc_locality is skipped"
    assert r.passed == ["test_smoke_init", "test_degradation"], f"Unexpected passed names: {r.passed}"
    assert r.skipped == ["test_hc_locality (HC1 not connected)"], f"Unexpected skipped entries: {r.skipped}"
    assert r.failed == []

    # 1b. Clean pass with HC -> PASS with require_hc=True
    hc_pass_log = [
        '20:00:02 "[BCOMBAT_TEST] SUITE_START"',
        '20:00:03 "[BCOMBAT_TEST] PASS test_smoke_init"',
        '20:00:04 "[BCOMBAT_TEST] PASS test_hc_locality"',
        '20:00:05 "[BCOMBAT_TEST] SUITE_DONE total=2 passed=2 failed=0 skipped=0"',
    ]
    r_hc = parse_rpt_log(hc_pass_log)
    assert r_hc.is_success(require_hc=True), f"Expected require_hc=True to pass when test_hc_locality passes: {r_hc}"
    assert r_hc.passed == ["test_smoke_init", "test_hc_locality"]

    # 2. Test assertion failure (quoted diag_log) -> FAIL with quote-free entry
    fail_log = [
        '20:00:01 "[BCOMBAT_TEST] SUITE_START"',
        '20:00:02 "[BCOMBAT_TEST] PASS test_smoke_init"',
        '20:00:03 "[BCOMBAT_TEST] FAIL test_degradation: expected false (got true)"',
        '20:00:04 "[BCOMBAT_TEST] SUITE_DONE total=2 passed=1 failed=1 skipped=0"',
    ]
    r = parse_rpt_log(fail_log)
    assert not r.is_success(), "Expected FAIL log to fail verdict"
    assert r.failed == ["test_degradation: expected false (got true)"], f"Unexpected failed entries: {r.failed}"

    # 3. Every Arma 3 runtime script error pattern must fail even when all SQF tests pass
    error_samples = [
        "Error in expression <1 / 0>",
        "Error Undefined variable in expression: _foo",
        "Error Type Number, expected Bool",
        "Error Zero divisor",
        "Error Generic error in expression",
        "Error Foreign error: Unknown enum value",
        "Script x\\bcombat\\addons\\main\\missing.sqf not found",
        "Warning Message: Script x\\bcombat\\addons\\main\\missing.sqf not found",
        r"12:02:54 Warning Message: You cannot play/edit this mission; it is dependent on downloadable content that has been deleted.\nsome_other_addon",
    ]
    for sample in error_samples:
        err_log = [
            "[BCOMBAT_TEST] SUITE_START",
            "[BCOMBAT_TEST] PASS test_smoke_init",
            sample,
            "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0",
        ]
        r = parse_rpt_log(err_log)
        assert len(r.script_errors) == 1, f"Failed to detect error pattern: {sample}"
        assert not r.is_success(), f"Expected script error to fail verdict: {sample}"

    # 3b. Narrow benign Linux dedicated-server pre-init boot warning must NOT fail a passing run
    benign_boot_log = [
        r"12:02:54 Warning Message: You cannot play/edit this mission; it is dependent on downloadable content that has been deleted.\na3_characters_f",
        '12:03:00 "[BCOMBAT_TEST] SUITE_START"',
        '12:03:05 "[BCOMBAT_TEST] PASS test_smoke_init"',
        '12:03:06 "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0"',
    ]
    r_benign = parse_rpt_log(benign_boot_log)
    assert r_benign.script_errors == [], f"Benign boot warning should be ignored: {r_benign.script_errors}"
    assert r_benign.is_success(), f"Expected benign boot warning log to pass: {r_benign}"

    # 4. Timeout / missing SUITE_DONE -> FAIL
    timeout_log = [
        "[BCOMBAT_TEST] SUITE_START",
        "[BCOMBAT_TEST] PASS test_smoke_init",
    ]
    r = parse_rpt_log(timeout_log, timed_out=True)
    assert not r.is_success(), "Expected timeout log to fail verdict"

    # 5. Missing SUITE_DONE without explicit timeout -> FAIL
    r = parse_rpt_log(timeout_log, timed_out=False)
    assert not r.is_success(), "Expected missing SUITE_DONE to fail verdict"

    # 6. Zero passed tests (e.g. only skips) -> FAIL
    zero_pass_log = [
        "[BCOMBAT_TEST] SUITE_START",
        "[BCOMBAT_TEST] SKIP test_hc_locality (HC1 not connected)",
        "[BCOMBAT_TEST] SUITE_DONE total=1 passed=0 failed=0 skipped=1",
    ]
    r = parse_rpt_log(zero_pass_log)
    assert not r.is_success(), "Expected 0 passed tests to fail verdict"

    # 7. Registered test discovery, filtering, and LPT sharding with HC colocation
    registered = parse_registered_tests(INIT_SERVER_PATH)
    assert "test_hc_locality" in registered and "test_smoke_init" in registered
    assert filter_tests(registered, "hc_locality,smoke_init") == ["test_smoke_init", "test_hc_locality"]

    shards_hc = partition_tests(registered, 4, enable_hc=True, weights=DEFAULT_TEST_WEIGHTS)
    assert len(shards_hc) == 4, f"Expected 4 shards, got {len(shards_hc)}"
    flat = [t for s in shards_hc for t in s.tests]
    assert sorted(flat) == sorted(registered), "Shards must cover every registered test exactly once"
    assert sum(1 for s in shards_hc if s.use_hc) == 1, "Only the HC shard should launch HC1"
    hc_shard = next(s for s in shards_hc if s.use_hc)
    for hc_name in HC_TESTS:
        assert hc_name in hc_shard.tests, f"{hc_name} must be placed on the HC shard"
    assert hc_shard.tests.index("test_hc_locality") < hc_shard.tests.index("test_mp_hearing")

    # Clamping when jobs > len(tests)
    shards_clamped = partition_tests(["test_smoke_init", "test_tasks"], 8, enable_hc=False)
    assert len(shards_clamped) == 2

    from unittest.mock import patch

    # resolve_jobs edge cases
    assert resolve_jobs("4") == 4
    assert resolve_jobs("auto") >= 1
    assert resolve_jobs(0) >= 1
    assert wide_open("auto") and wide_open(None) and not wide_open(4) and not wide_open("4")
    gib = 1024**3
    assert Capacity(4, 64*gib, 60*gib).automatic == 10
    assert Capacity(64, 8*gib, 6*gib).automatic == 3
    # The reserve is a fifth of the memory up to 40 GiB and 8 GiB above.
    small, large = Capacity(32, 31*gib, 22*gib), Capacity(32, 62*gib, 50*gib)
    assert (small.reserve, small.automatic, small.live) == (31*gib//5, 11, 18), small
    assert (large.reserve, large.automatic) == (8*gib, 31), large
    # A run with a benchmark clock: a client is a second process, and at twice the speed a process has a logical CPU.
    fast, slow = dict(time_scale=2, idle_client=False), dict(time_scale=1, idle_client=False)
    assert (large.live, clock_width(slow, large), clock_width(fast, large)) == (40, 40, 32), large
    assert (clock_width(slow | {"idle_client": True}, large), clock_width(fast | {"idle_client": True}, large)) == (20, 16)
    one = Capacity(1, 62*gib, 50*gib)
    assert clock_width(fast, one) == 1
    try:
        clock_width(fast | {"idle_client": True}, one)
        raise AssertionError("a server and its client at twice the speed fitted one CPU")
    except RuntimeError:
        pass
    with tempfile.TemporaryDirectory() as td:
        root = Path(td)
        cache = root / "weights.json"
        for duration in [4, 100, 5]:
            save_test_weights({"case": duration}, cache)
        assert load_test_weights(cache)["case"] == 5
        # Cached Arma reads must never be accepted for the next iteration.
        sources = warm_pool.script_sources()
        old = warm_pool.stage(root, 1, ["test_degradation"], sources)
        new = warm_pool.stage(root, 2, ["test_danger_queue"], sources)
        assert new and set(new).isdisjoint(old)
        assert b"gen2_lib_debug.sqf" in (root / "gen2_xeh_preinit.sqf").read_bytes()
        assert json.loads((root / "gen2_request.sqf").read_text()) == ["test_danger_queue"]
        stale = '\n'.join(['[BCT_RESTART] 2"', *old, '[BCT_READY] 2"'])
        with patch.object(warm_pool, "docker", return_value=stale), patch.object(warm_pool, "POOL", root):
            try:
                warm_pool.collect(".", 2, new, 1)
            except RuntimeError as exc:
                assert "did not load fresh scripts" in str(exc)
            else:
                raise AssertionError("Stale SQF accepted after mission restart")

    # What a finished server tells the queue.
    def finished(use_hc, fps, real=20.0):
        return ShardResult(ShardSpec(1, ["test_a"], use_hc, 1.0), "c", 30.0, parse_rpt_log([]), [], {}, boot_seconds=8.0,
                           tests=[{"perf": {"fps": fps, "real": real}}], boot_cpu_seconds=7.5, peak_gib=1.1, peak_cores=0.4,
                           cpu_seconds=14.0)

    ns = argparse.Namespace
    assert server_costs(finished(False, 27.0), ns()) == {
        "boot": 8.0, "boot_cpu": 7.5, "gib": 1.1, "cores": 0.4, "cpu_s": 14.0, "rate": 0.9}
    assert server_costs(finished(False, 54.0), ns(idle_fps=60, limit_fps=None))["rate"] == 0.9
    assert "rate" not in server_costs(finished(True, 900.0), ns()) and "rate" not in server_costs(finished(False, 9.0, 2.0), ns())
    assert server_costs(None, ns()) == {"failed": True}

    # shard_timeout: an explicit value wins; otherwise it scales with the shard and keeps a floor.
    assert shard_timeout(90, 500.0, DEFAULT_TIMEOUT) == 90
    assert shard_timeout(None, 10.0, DEFAULT_TIMEOUT) == DEFAULT_TIMEOUT
    assert shard_timeout(None, 140.0, DEFAULT_TIMEOUT) == 340
    assert shard_timeout(None, 804.0, DEFAULT_AB_TIMEOUT, margin=120) == 1728

    # 8. Multi-shard report merging & missing-test detection
    s1 = ShardResult(
        spec=ShardSpec(1, ["test_smoke_init", "test_hc_locality"], True, 10.0),
        container_name="c1",
        elapsed=12.0,
        report=parse_rpt_log(hc_pass_log),
        captured_lines=hc_pass_log,
        timings={"test_smoke_init": 1.0, "test_hc_locality": 2.0},
    )
    s2_log = [
        '20:00:02 "[BCOMBAT_TEST] SUITE_START"',
        '20:00:05 "[BCOMBAT_TEST] PASS test_tasks"',
        '20:00:05 "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0"',
    ]
    s2 = ShardResult(
        spec=ShardSpec(2, ["test_tasks"], False, 17.0),
        container_name="c2",
        elapsed=18.0,
        report=parse_rpt_log(s2_log),
        captured_lines=s2_log,
        timings={"test_tasks": 17.0},
    )
    m_ok = merge_reports([s2, s1], expected_tests=["test_smoke_init", "test_hc_locality", "test_tasks"])
    assert m_ok.is_success(require_hc=True), f"Expected merged shards to pass: {m_ok}"
    assert m_ok.passed == ["test_smoke_init", "test_hc_locality", "test_tasks"]

    m_missing = merge_reports([s1], expected_tests=["test_smoke_init", "test_hc_locality", "test_tasks"])
    assert not m_missing.is_success(require_hc=True), "Missing expected test must fail merged verdict"
    assert any("test_tasks: missing" in f for f in m_missing.failed)

    # 8b. Concurrent repeats: unique indexes, unchanged tests and HC placement, per-test pass counts.
    base_plan = partition_tests(registered, 3, enable_hc=True, weights=DEFAULT_TEST_WEIGHTS)
    expanded = expand_repeats(base_plan, 3)
    assert len(expanded) == 3 * len(base_plan)
    assert len({spec.index for _rep, spec in expanded}) == len(expanded), "Repeat indexes must be unique"
    for rep, spec in expanded:
        base = base_plan[(spec.index - 1) % len(base_plan)]
        assert spec.tests == base.tests and spec.use_hc == base.use_hc, (rep, spec, base)
        assert (spec.index - 1) // len(base_plan) + 1 == rep
    assert expand_repeats(base_plan, 0) == [(1, s) for s in base_plan]
    rep_counts = summarize_repeats(
        {1: m_ok, 2: m_missing}, ["test_smoke_init", "test_hc_locality", "test_tasks"]
    )
    assert rep_counts == {"test_smoke_init": (2, 2), "test_hc_locality": (2, 2), "test_tasks": (1, 2)}, rep_counts

    # 9. Opt-in benchmarks are registered separately and never join the default suite.
    benches = parse_registered_bench(INIT_SERVER_PATH)
    assert "bench_evasive_cover" in benches, f"Expected bench_evasive_cover in {benches}"
    assert not set(benches) & set(registered), "Benchmarks must not be registered as default tests"
    assert filter_tests(benches, "evasive") == ["bench_evasive_cover"]

    scenarios = load_bench_scenarios(benches)
    for repeat, jobs in [(1, 1), (1, 6), (2, 5), (2, 6), (3, 6), (4, 12), (8, 2)]:
        plan = plan_bench_repeats(scenarios, repeat, jobs)
        assert len(plan) == max(repeat, jobs // 2)
        assert Counter(item for bucket in plan for item in bucket.items()) == Counter(
            (s, rep) for s in scenarios for rep in range(1, repeat+1))
        for bucket in plan:
            assert list(bucket) == [s for s in scenarios if s in bucket]
    weighted = [BenchScenario("bench_x", f"s{i}", seconds, 1) for i, seconds in enumerate([6, 5, 4, 3, 2])]
    assert [sum(s.seconds for s in b) for b in plan_bench_repeats(weighted, 1, 4)] == [11, 9]
    assert len(plan_bench_repeats(weighted[:2], 1, 4, boot_width=1, boot_seconds=10)) == 1
    assert filter_scenarios(weighted, "x/s2,s4") == [weighted[2], weighted[4]]
    assert filter_scenarios(weighted, "=s2, s4") == filter_scenarios(weighted, "=bench_x/s2,=s4") == [weighted[2], weighted[4]]
    assert len(plan_bench_repeats(weighted[:1], 2, 20)) == 2
    assert max(sum(s.seconds for s in b) for b in plan_bench_repeats(scenarios, 4, 12)) < sum(s.seconds for s in scenarios)
    # 9b. Fresh-mission planning, randomized balanced build order and world selection.
    fresh = plan_bench_repeats(weighted[:3], 4, 2, fresh_missions=True)
    assert len(fresh) == 12 and all(len(b) == 1 for b in fresh), fresh
    assert Counter(item for bucket in fresh for item in bucket.items()) == Counter(
        (s, rep) for s in weighted[:3] for rep in range(1, 5)
    )
    seed_a, order_a = build_ab_dispatch_order(10, randomize_order=True, order_seed=42)
    seed_b, order_b = build_ab_dispatch_order(10, randomize_order=True, order_seed=42)
    assert seed_a == 42 and order_a == order_b
    assert sorted(p for p, _ in order_a) == list(range(10))
    assert sum(1 for _, (first, _) in order_a if first == 0) == 5
    assert sum(1 for _, (first, _) in order_a if first == 1) == 5
    # Each scene has each side first equally often, and the odd ones out balance each other.
    for seed in range(30):
        scenes = [i % 4 for i in range(20)]
        _, order_c = build_ab_dispatch_order(20, randomize_order=True, order_seed=seed, scenes=scenes)
        assert sorted(p for p, _ in order_c) == list(range(20)) and sum(first for _, (first, _) in order_c) == 10
        assert all(sum(first for p, (first, _) in order_c if scenes[p] == k) in (2, 3) for k in range(4)), order_c
        _, order_d = build_ab_dispatch_order(7, randomize_order=True, order_seed=seed, scenes=[0, 0, 0, 1, 1, 1, 2])
        assert sum(first for _, (first, _) in order_d) in (3, 4)
    assert build_ab_dispatch_order(4, randomize_order=False, order_seed=None) == (
        None, [(0, (0, 1)), (1, (0, 1)), (2, (0, 1)), (3, (0, 1))]
    )
    assert world_mount_name("VR") == "bcombat_test.VR.pbo"
    assert world_mount_name("Altis") == "bcombat_test.Altis.pbo"
    with tempfile.TemporaryDirectory() as td_world:
        sample_init = Path(td_world) / "initServer.sqf"
        sample_init.write_text(
            'private _bench = [\n\t["bench_vr_one", "bench\\bench_vr_one.sqf"]\n];\n'
            'private _bench_altis = [\n\t["bench_altis_one", "bench\\bench_altis_one.sqf"]\n];\n',
            encoding="utf-8",
        )
        assert parse_registered_bench(sample_init, world="VR") == ["bench_vr_one"]
        assert parse_registered_bench(sample_init, world="Altis") == ["bench_altis_one"]
        assert parse_registered_bench(sample_init, world="Stratis") == []

    # 10. Benchmark metric rows (quoted diag_log format), summaries and the A/B table.
    bench_log = [
        '20:00:01 "[BCOMBAT_TEST] SUITE_START"',
        '20:00:02 "[BCOMBAT_BENCH] bench=bench_x scenario=s1 trial=0 coverTask=1 tProtected=1.5 endStance=CROUCH"',
        '20:00:02 "[BCOMBAT_BENCH] bench=bench_x scenario=s1 trial=1 coverTask=0 tProtected=na endStance=PRONE"',
        "20:00:03 unrelated line with [BCOMBAT_BENCH] but no scenario",
        '20:00:04 "[BCOMBAT_TEST] PASS bench_x"',
    ]
    rows_a = parse_bench_rows(bench_log)
    assert len(rows_a) == 2, f"Expected 2 bench rows, got {rows_a}"
    assert rows_a[1] == {
        "bench": "bench_x", "scenario": "s1", "trial": "1", "coverTask": "0", "tProtected": "na", "endStance": "PRONE"
    }, f"Unexpected bench row: {rows_a[1]}"
    expected_scenario = [BenchScenario("bench_x", "s1", 12, 2)]
    assert bench_row_problems(rows_a, expected_scenario) == []
    assert bench_row_problems(rows_a[:1], expected_scenario) == ["missing rows: bench_x/s1/1"]
    assert bench_row_problems([rows_a[0], rows_a[0]], expected_scenario) == [
        "missing rows: bench_x/s1/1", "extra or duplicate rows: bench_x/s1/0"
    ]
    t_prot = summarize_values(["1.5", "na"])
    assert t_prot["kind"] == "num" and t_prot["n"] == 1 and t_prot["total"] == 2
    assert format_summary(t_prot) == "1.50 (1/2)", format_summary(t_prot)
    assert format_summary(summarize_values(["na", "na"])) == "na (0/2)"
    assert format_summary(summarize_values(["CROUCH", "PRONE", "PRONE"])) == "PRONE×2, CROUCH×1"
    rows_b = [
        {"bench": "bench_x", "scenario": "s1", "trial": "0", "coverTask": "1", "tProtected": "2.5", "endStance": "PRONE"},
    ]
    table = build_ab_report(("base", "head"), {"base": rows_a, "head": rows_b})
    assert "| s1 | coverTask | 0.50 | 1.00 | +0.50 |" in table, table
    assert "| s1 | tProtected | 1.50 (1/2) | 2.50 | +1.00 |" in table, table
    assert "| s1 | endStance | CROUCH×1, PRONE×1 | PRONE×1 |  |" in table, table
    assert "| s1 | trial |" not in table, "Identity columns must not be reported as metrics"
    never = build_ab_report(("base", "head"), {"base": [rows_a[1]], "head": rows_b})
    assert "| s1 | tProtected | na (0/1) | 2.50 |  |" in never, never

    # 11. Conditions: the mission's PERF line, container deltas, host windows and the failure line.
    perf_line = ('20:01:00 "[BCOMBAT_TEST] PERF test_tasks t0=12.5 real=10.00 sim=9.00 fps=48.2 fpsmin=7.0 '
                 'ratiomin=0.61 lag=0.30 before=4/0/6/12/3/0/9 after=4/2/7/12/5"')
    name, perf = conditions.parse_perf_line(perf_line)
    assert name == "test_tasks" and perf["fps"] == 48.2 and perf["ratiomin"] == 0.61, perf
    assert perf["before"] == {"units": 4, "dead": 0, "groups": 6, "objects": 12, "scripts": 3, "agents": 0, "pfh": 9}, perf
    assert perf["after"]["dead"] == 2
    assert "maxms" not in perf and "(min 7)" in conditions.describe({"perf": perf}), "a record from before maxms stays readable"
    _, longest = conditions.parse_perf_line(perf_line[:-1] + ' maxms=63.4 maxat=12.6"')
    assert longest["maxms"] == 63.4 and longest["maxat"] == 12.6 and longest["after"] == perf["after"], longest
    assert "longest frame 63 ms at 13 s of the test" in conditions.describe({"perf": longest})
    assert conditions.parse_perf_line('20:01:00 "[BCOMBAT_TEST] PASS test_tasks"') is None
    for line in (perf_line,):
        assert not RE_PASS.search(line) and not RE_FAIL.search(line) and not _is_script_error(line)
    assert parse_rpt_log([perf_line]).passed == [], "PERF lines must not count as results"
    delta = conditions.container_delta(
        {"mono": 0.0, "usage_usec": 0, "cpu_some": 0, "memory_some": 0, "pgmajfault": 5},
        {"mono": 10.0, "usage_usec": 5_000_000, "cpu_some": 1_000_000, "memory_some": 0, "pgmajfault": 9,
         "swap_bytes": 2**21})
    assert delta == {"ctr_cpu_cores": 0.5, "ctr_cpu_stall": 0.1, "ctr_memory_stall": 0.0, "ctr_majflt": 4,
                     "ctr_swap_mb": 2.0}, delta
    assert conditions.container_delta(None, {"mono": 1.0}) == {}
    with tempfile.TemporaryDirectory() as tmp:
        (Path(tmp) / "memory.current").write_text("1000\n")
        (Path(tmp) / "memory.stat").write_text("anon 700\nfile 300\npgmajfault 2\n")
        assert conditions.container_snapshot(Path(tmp))["held_bytes"] == 700, "cached files are given back"
        (Path(tmp) / "memory.swap.current").write_text("250\n")
        assert conditions.container_snapshot(Path(tmp))["held_bytes"] == 950, "pages in swap are still the server's"
    meter = conditions.Meter()
    for second, cpu, held in ((0, 0, 5), (5, 8e6, 9), (10, 10e6, 7)):
        meter.add({"mono": second, "usage_usec": cpu, "held_bytes": held})
    assert meter.held_bytes == 9 and meter.cores == 1.0 and meter.cpu_seconds == 10.0, "a boot's mean over ten seconds"
    meter.mission_started()
    for second in range(12, 60, 5):
        meter.add({"mono": second, "usage_usec": 10e6 + (max(0, min(second, 42) - 30)) * 2e6})
    assert 1.9 < meter.cores <= 2.0, "the ten busiest seconds of the mission, not its mean"
    meter.add(None)
    sampler = conditions.HostSampler()
    sampler.samples = [{"mono": 1.0, "busy": 0.2, "workers": 3, "swap_in": 10},
                       {"mono": 2.0, "busy": 0.6, "workers": 5, "swap_in": 0},
                       {"mono": 9.0, "busy": 1.0, "workers": 9}]
    win = sampler.window(0.5, 2.0)
    assert win == {"host_samples": 2, "host_busy_mean": 0.4, "host_busy_max": 0.6, "workers_max": 5,
                   "host_swap_in": 10}, win
    assert sampler.window(20, 30) == {}
    described = conditions.describe({"perf": perf, "position": 3, "ctr_cpu_cores": 0.5, "ctr_cpu_stall": 0.1})
    assert "server 48 fps (min 7)" in described and "sim/real 0.90 (min 0.61)" in described, described
    assert "test 3" in described and "4/0/6/12/3/0/9 -> 4/2/7/12/5/?/?" in described, described
    assert conditions.describe({}) == "no conditions recorded"
    assert conditions.parse_state_line("20:01:02 [BCOMBAT_TEST] STATE test_tasks left changed: bcombat_enable,(sides)") == (
        "test_tasks", ["bcombat_enable", "(sides)"])
    detail = "20:01:02 [BCOMBAT_TEST] DETAIL test_tasks 2.1/2: K3 the attacker should reach the cover"
    m_detail = RE_DETAIL.search(detail)
    assert m_detail and m_detail.groups() == ("test_tasks", "2", "1", "2", "K3 the attacker should reach the cover")
    assert not RE_FAIL.search(detail) and parse_rpt_log([detail]).failed == [], "DETAIL lines must not count as results"
    ground = conditions.parse_ground_line("20:01:03 [BCOMBAT_TEST] GROUND test_lean 4:4 17:4 -1:31")
    assert ground == ("test_lean", ["4:4", "17:4", "-1:31"]), ground
    assert parse_rpt_log(["20:01:03 [BCOMBAT_TEST] GROUND test_lean 4:4"]).passed == []
    mission = [{"test": "test_a", "ground": ["4:4", "17:4"]}, {"test": "test_b", "ground": ["30:30"]},
               {"test": "test_c"}, {"test": "test_d", "ground": ["5:5", "17:6", "30:31"]}]
    conditions.mark_shared_ground(mission)
    assert "ground_shared" not in mission[1] and "ground_shared" not in mission[2], mission
    assert mission[3]["ground_shared"] == {"test_a": 1, "test_b": 1}, mission[3]
    assert "on ground earlier tests used: a (1 cells), b (1 cells)" in conditions.describe(mission[3])
    pose = conditions.parse_pose_line('20:01:03 [BCOMBAT_TEST] POSE test_lean drag=3 first=12.5 units=[["B Alpha 1-2:1",WEST]]')
    assert pose == ("test_lean", 3, 12.5), pose
    assert "3 soldiers stuck in the pose for dragging" in conditions.describe({"drag_pose": 3, "drag_pose_first": 12.5})

    # 12. Frame settings: defaults change nothing, a cap is generated, the step observer is opt-in.
    ns = argparse.Namespace
    # The full suite runs the written plan; a selection or a pool does not unless asked. `ab` fills in its own defaults.
    assert use_written_plan(ns(filter=None, pool=False)) and use_written_plan(ns(filter="lean", fixed_shards=True))
    assert not use_written_plan(ns(filter="lean")) and not use_written_plan(ns(filter=None, timed_shards=True))
    assert not use_written_plan(ns(filter="lean", pool=True))
    plain, capped, chain = ns(), ns(idle_fps=30, fresh_missions=True), ns(chained=True)
    assert ab_defaults(plain) and plain.idle_fps == AB_IDLE_FPS == 60 and ab_defaults(capped) and capped.idle_fps == 30
    assert not ab_defaults(chain) and frame_settings(chain)["idle_fps"] == 60
    for bad in (lambda: use_written_plan(ns(fixed_shards=True, timed_shards=True)),
                lambda: ab_defaults(ns(chained=True, fresh_missions=True))):
        try:
            bad()
            raise AssertionError("accepted contradicting options")
        except RuntimeError:
            pass
    assert frame_settings(ns()) == FRAME_DEFAULTS == frame_settings(ns(idle_fps=None, limit_fps=None, step_trace=False))
    parser = build_parser()
    normal = parser.parse_args(["ab"])
    assert ab_defaults(normal) and normal.clock is None and normal.time_scale == 1
    assert benchmark_clock_request(ns(limit_fps=1000)) is None
    for fps in (5, 30, 60, 61, 120, 1000):
        for scale in (1, 2):
            opts = parser.parse_args(["ab", "--time-scale", str(scale), "--server-fps", str(fps)])
            assert ab_defaults(opts) and opts.clock == dict(time_scale=scale, server_fps=fps, idle_client=fps > 60)
            assert opts.idle_fps == min(fps, 60)
            script = launch_script(opts.clock)
            if fps <= 60:
                assert script == CONTAINER_LAUNCH_SCRIPT
            else:
                assert script.count(f'"-limitFPS={fps}"') == 1
                assert script.count('${LIMIT_FPS:+"-limitFPS=${LIMIT_FPS}"}') == 1
    assert benchmark_clock_request(ns(time_scale=2)) == dict(time_scale=2, server_fps=60, idle_client=False)
    assert benchmark_clock_request(ns(time_scale=2, limit_fps=1000))["idle_client"] is False
    assert benchmark_clock_request(ns(time_scale=2, idle_fps=30))["server_fps"] == 30
    assert benchmark_clock_request(ns(server_fps=60, idle_fps=60, limit_fps=1000))["server_fps"] == 60
    assert benchmark_clock_request(ns(server_fps=120, limit_fps=120))["idle_client"]
    assert parser.parse_args(["run", "--time-scale", "1", "--hc"]).hc
    from contextlib import redirect_stderr
    import io
    for argv in (["run", "--time-scale", "2"], ["run", "--server-fps", "60"],
                 ["ab", "--time-scale", "3"], ["ab", "--time-scale", "1.5"], ["ab", "--hc"]):
        try:
            with redirect_stderr(io.StringIO()):
                parser.parse_args(argv)
            raise AssertionError(f"accepted {argv}")
        except SystemExit as exc:
            assert exc.code == 2
    for bad in (ns(server_fps=1001), ns(server_fps=4), ns(server_fps=60, idle_fps=30),
                ns(server_fps=120, idle_fps=60), ns(server_fps=60, limit_fps=45),
                ns(server_fps=120, limit_fps=1000)):
        try:
            ab_defaults(bad)
            raise AssertionError(f"accepted {bad}")
        except RuntimeError:
            pass
    synthetic = BenchScenario("bench_a", "scene", 10, 1)
    rows = [{"bench": "bench_a", "scenario": "scene", "rep": str(i)} for i in (1, 2)]
    meta = {"clock": {"missions": [{"pair": 1, "reasons": ["lost step"]}]}}
    assert retained_rows(meta, [{synthetic: 1}, {synthetic: 2}], {"base": rows, "head": rows}) == {
        "base": rows[1:], "head": rows[1:]}
    for bad in (ns(idle_fps=61), ns(idle_fps=4), ns(limit_fps=1001), ns(idle_fps="60")):
        try:
            frame_settings(bad)
            raise AssertionError(f"accepted {bad}")
        except RuntimeError:
            pass
    assert render_test_manifest(["test_a", "test_b"]) == b'["test_a", "test_b"]\n'
    assert frame_overrides(FRAME_DEFAULTS, ["test_a"]) == {"test_manifest.sqf": b'["test_a"]\n'}
    traced = frame_overrides({**FRAME_DEFAULTS, "step_trace": True}, ["test_a"])
    assert traced["test_manifest.sqf"].startswith(b'call compile preprocessFileLineNumbers "frame_trace.sqf";')
    assert traced["test_manifest.sqf"].endswith(b'["test_a"]\n') and STEP_TRACE_FILE in traced
    assert launch_env("0", None) == ["-e", "HEADLESS_CLIENTS=0"]
    assert launch_env("1", 60) == ["-e", "HEADLESS_CLIENTS=1", "-e", "LIMIT_FPS=60"]
    assert CONTAINER_LAUNCH_SCRIPT.count('"-limitFPS=${LIMIT_FPS:-1000}"') == 2
    assert CONTAINER_LAUNCH_SCRIPT.count('${LIMIT_FPS:+"-limitFPS=${LIMIT_FPS}"}') == 1
    if shutil.which("bash"):
        for env, expected in (({}, ["-limitFPS=1000", "|"]), ({"LIMIT_FPS": "60"}, ["-limitFPS=60", "|", "-limitFPS=60"])):
            out = subprocess.run(["bash", "-c", 'set -u; printf "%s\\n" "-limitFPS=${LIMIT_FPS:-1000}" "|" '
                                  '${LIMIT_FPS:+"-limitFPS=${LIMIT_FPS}"}'], env={"PATH": os.environ.get("PATH", "")}
                                 | env, capture_output=True, text=True, check=True).stdout.split()
            assert out == expected, (env, out)
    with tempfile.TemporaryDirectory() as tmp:
        cfg = Path(tmp) / "src.cfg"
        cfg.write_text('hostname = "x";\n')
        assert frame_server_config(cfg, None, Path(tmp) / "out") == cfg
        made = frame_server_config(cfg, 60, Path(tmp) / "out")
        assert made != cfg and made.read_text().startswith('hostname = "x";') and "\nidleFPSLimit = 60;\n" in made.read_text()
        try:
            frame_server_config(made, 45, Path(tmp) / "again")
            raise AssertionError("a second idleFPSLimit must be refused")
        except RuntimeError:
            pass
    assert not re.search(r"^\s*idleFPSLimit", SERVER_CFG_PATH.read_text(), re.M | re.I), "server.cfg sets the cap"
    steps = parse_steps_line("20:01:04 [BCOMBAT_TEST] STEPS test_lean n=1800 p50=16 p95=17 p99=33 max=61.2 ge50=2 ge100=0")
    assert steps == ("test_lean", {"n": 1800, "p50": 16, "p95": 17, "p99": 33, "max": 61.2, "ge50": 2, "ge100": 0}), steps
    assert parse_rpt_log(["20:01:04 [BCOMBAT_TEST] STEPS test_lean n=1"]).passed == []
    observed = frame_observed([
        {"perf": {"fps": 62.0, "real": 20.0}, "steps": steps[1]},
        {"perf": {"fps": 61.0, "real": 30.0}, "steps": {**steps[1], "p95": 20, "max": 99.0, "ge100": 1}},
        {"perf": {"fps": 12.0, "real": 1.0}},
    ])
    assert observed["fps"] == {"min": 61.0, "median": 61.5, "max": 62.0, "n": 2}, observed
    assert observed["steps"]["frames"] == 3600 and observed["steps"]["p95_max"] == 20 and observed["steps"]["ge100"] == 1
    assert "longest 99 ms" in describe_observed(observed) and describe_observed({}) == "no frame measurements"
    assert "idle cap 60" in describe_frame({**FRAME_DEFAULTS, "idle_fps": 60})

    # 13. Benchmark settings: the shipped defaults unless forced, logged by the server, and wrong ones are a run problem.
    forced = parse_forced_settings(["bcombat_b=-1", "bcombat_a=0.2", "bcombat_c=true"])
    assert list(forced.items()) == [("bcombat_a", "0.2"), ("bcombat_b", "-1"), ("bcombat_c", "true")]
    assert parse_forced_settings(None) == {} and render_settings_file({}) == b""
    assert render_settings_file({"bcombat_a": "0.2", "bcombat_b": "-1"}) == b"force bcombat_a = 0.2;\nforce bcombat_b = -1;\n"
    for bad in (["bcombat_a"], ["bcombat_a="], ["bcombat_a=1; x"], ["other_a=1"], ["bcombat_a=1", "bcombat_a=2"]):
        try:
            parse_forced_settings(bad)
            raise AssertionError(f"accepted {bad}")
        except RuntimeError:
            pass
    parser = build_parser()
    assert parser.parse_args(["ab", "--force-setting", "bcombat_a=1", "--force-setting", "bcombat_b=2"]).force_setting == ["bcombat_a=1", "bcombat_b=2"]
    assert parser.parse_args(["ab"]).force_setting is None
    logged = [
        '20:01:00 "[BCOMBAT_TEST] DEFAULTS boot bcombat_a=1.5 bcombat_b=1250"\n', '20:01:00 "[BCOMBAT_TEST] DEFAULTS boot bcombat_c=false"\n',
        '20:01:00 "[BCOMBAT_TEST] SETTINGS boot bcombat_a=0.2(1.5)"\n',
        '20:01:09 "[BCOMBAT_TEST] SETTINGS bench_x/lane none"\n', '20:01:19 "[BCOMBAT_TEST] SETTINGS bench_x/lane bcombat_b=-1(1250)"\n',
        '20:01:29 "[BCOMBAT_TEST] SETTINGS bench_x/open none"\n',
    ]
    logged = [line.replace('"', "") for line in logged]
    record = parse_settings(logged)
    assert record == {"boot": ["bcombat_a=0.2(1.5)"], "defaults": {"bcombat_a": "1.5", "bcombat_b": "1250", "bcombat_c": "false"},
                      "scenarios": {"bench_x/lane": ["bcombat_b=-1(1250)"], "bench_x/open": []}}, record
    assert settings_problems(record, {"bcombat_a": "0.2"}, ["bench_x/lane", "bench_x/open"]) == []
    # A setting forced to its own default changes nothing, whatever its spelling. An unforced change is a problem, and so is a
    # force that did not arrive or a scenario without a record.
    assert settings_problems(record, {"bcombat_a": "0.20", "bcombat_b": "1250.0"}, []) == []
    assert ["did not force it" in p for p in settings_problems(record, {}, [])] == [True]
    assert any("did not take effect (1250)" in p for p in settings_problems(record, {"bcombat_a": "0.2", "bcombat_b": "-1"}, []))
    assert any("no such setting" in p for p in settings_problems(record, {"bcombat_a": "0.2", "bcombat_z": "-1"}, []))
    assert settings_problems(record, {"bcombat_a": "0.2"}, ["bench_x/other"]) == ["no settings record for bench_x/other"]
    assert settings_problems(parse_settings([]), {}, []) == ["the server logged no settings"]
    assert merge_settings([record, record])["scenarios"] == record["scenarios"]
    # One side alone: what it had to itself, and a scene that writes the variable itself is named.
    sides = lambda *argv: side_setups(parser.parse_args(["ab", *argv]), {"bcombat_c": "true"})  # noqa: E731
    assert sides() is None
    assert sides("--head-setting", "bcombat_a=1", "--action-records", "base") == {
        "base": {"settings": {}, "records": "on"}, "head": {"settings": {"bcombat_a": "1"}, "records": "off"}}
    assert sides("--base-setting", "bcombat_a=1", "--head-setting", "bcombat_a=2")["head"]["settings"] == {"bcombat_a": "2"}
    assert [s["records"] for s in sides("--action-records", "both").values()] == ["on", "on"]
    assert [s["records"] for s in sides("--action-records", "head", "--action-trace").values()] == ["off", "trace"]
    for bad in (("--action-trace",), ("--head-setting", "bcombat_c=false"), ("--head-setting", "a=1"),
                ("--base-setting", "bcombat_a=1", "--head-setting", "bcombat_a=1")):
        try:
            sides(*bad)
            raise AssertionError(f"accepted {bad}")
        except RuntimeError:
            pass
    assert overridden_settings(logged, {"bcombat_a": "0.2", "bcombat_b": "1250"}) == {
        "bench_x/lane": ["bcombat_a", "bcombat_b"], "bench_x/open": ["bcombat_a"]}
    assert overridden_settings(logged, {"bcombat_c": "false", "bcombat_z": "1"}) == {}
    many = [f"[BCOMBAT_TEST] DEFAULTS boot {' '.join(f'bcombat_{n:02}=0' for n in range(12))}",
            f"[BCOMBAT_TEST] SETTINGS bench_x/lane {' '.join(f'bcombat_{n:02}=1(0)' for n in range(10))}",
            "[BCOMBAT_TEST] SETTINGS bench_x/lane bcombat_10=1(0) bcombat_11=1(0)"]
    assert overridden_settings(many, {"bcombat_00": "1", "bcombat_11": "1"}) == {}
    assert overridden_settings([*many, "[BCOMBAT_TEST] SETTINGS bench_x/lane bcombat_00=1(0)"],
                               {"bcombat_00": "1", "bcombat_11": "1"}) == {"bench_x/lane": ["bcombat_11"]}
    assert render_test_manifest(["test_a"], action_records=0) == b'["test_a"]\n'
    assert render_test_manifest(["test_a"], action_records=1) == b'BCT_actionRecordsAsked = 1;\n["test_a"]\n'
    assert render_test_manifest(["test_a"], action_records=-1) == b'bcombat_fnc_action_set = nil;\n["test_a"]\n'
    acted = ['"[BC_ACT] [""DEF"",1]"']
    assert not record_problems(acted, "on") and not record_problems([], "off") and not record_problems(acted, None)
    assert record_problems([], "on") and record_problems(acted, "off")
    assert parse_rpt_log(logged).passed == [] and parse_bench_rows(logged) == []
    init_source = INIT_SERVER_PATH.read_text(encoding="utf-8")
    listed = set(re.findall(r'"(bcombat_\w+)"', re.search(r"BCT_settingsLists = \[(.*?)\];", init_source, re.S)[1]))
    derived = set(re.findall(r"^(bcombat_\w+) = \[", (REPO_ROOT / "addons/main/XEH_preInit.sqf").read_text(encoding="utf-8"), re.M))
    assert derived and derived <= listed, f"initServer.sqf does not record {sorted(derived - listed)}"
    # Two missions that differ in the settings file alone have different digests.
    with tempfile.TemporaryDirectory() as tmp:
        frozen = shutil.copytree(MISSION_SRC_DIR, Path(tmp) / "mission")
        digests = {artifacts.tree_digest(frozen)}
        for choice in ({}, {"bcombat_a": "0.2"}):
            (frozen / SETTINGS_FILE).write_bytes(render_settings_file(choice))
            digests.add(artifacts.tree_digest(frozen))
        assert len(digests) == 3, digests

    # 14. Fixed shard plan: covers the registry, regenerates identically, filters without moving tests.
    registered = parse_registered_tests(INIT_SERVER_PATH)
    committed = load_shard_plan()
    assert check_shard_plan(committed, registered) == [], check_shard_plan(committed, registered)
    regenerated = generate_shard_plan(registered, committed["weights"], shards=len(committed["shards"]),
                                      hc_shards=sum(sh["hc"] for sh in committed["shards"]))
    assert regenerated == committed, "shard_plan.json differs from its generator: run `shard-plan --write`"
    shuffled = dict(reversed(list(committed["weights"].items())))
    assert generate_shard_plan(registered, shuffled) == generate_shard_plan(registered, committed["weights"])
    assert sum(sh["hc"] for sh in committed["shards"]) >= 2, "the plan must divide the HC tests"
    for shard in committed["shards"]:
        if shard["hc"]:
            tail = [t for t in shard["tests"] if t in HC_LAST]
            assert shard["tests"][len(shard["tests"]) - len(tail):] == tail, shard
    specs = fixed_shards(committed, registered, enable_hc=True)
    assert [sp.tests for sp in specs] == [sh["tests"] for sh in committed["shards"]]
    assert [sp.use_hc for sp in specs] == [sh["hc"] for sh in committed["shards"]]
    assert not any(sp.use_hc for sp in fixed_shards(committed, registered, enable_hc=False))
    picked = [t for t in registered if t in ("test_hc_locality", "test_lean", "test_degradation")]
    narrow = fixed_shards(committed, picked, enable_hc=True)
    homes = {t: i for i, sh in enumerate(committed["shards"]) for t in sh["tests"]}
    assert sorted(t for sp in narrow for t in sp.tests) == sorted(picked)
    assert all(len({homes[t] for t in sp.tests}) == 1 for sp in narrow), "a filter must not move a test"
    broken = {"version": 1, "shards": [{"hc": False, "estimate": 1, "tests": ["test_hc_locality", "test_lean", "test_lean"]}]}
    issues = check_shard_plan(broken, ["test_hc_locality", "test_lean", "test_tasks"])
    assert any("test_lean is listed 2 times" in i for i in issues) and any("test_tasks is registered" in i for i in issues)
    assert any("needs a client" in i for i in issues) and any("no shard with a client" in i for i in issues), issues
    hc_spec = ShardSpec(2, ["test_settings_init", "test_hc_locality"], True, 1.0)
    connected = ShardResult(hc_spec, "c", 1.0, parse_rpt_log(['"[BCOMBAT_TEST] SKIP test_hc_locality (HC1 not connected)"']),
                            ["10:00:00 Player headlessclient connected (id=HC34).\n"], {})
    alone = ShardResult(ShardSpec(3, ["test_hc_long_strides"], True, 1.0), "d", 1.0, parse_rpt_log([]), [], {})
    plain = ShardResult(ShardSpec(4, ["test_lean"], False, 1.0), "e", 1.0, parse_rpt_log([]), [], {})
    assert client_problems([plain, alone, connected]) == [
        "[S2] test_hc_locality (HC1 not connected): skipped on a shard with a client",
        "[S3] no Headless Client connected to this shard"], client_problems([plain, alone, connected])


def cmd_self_test(_args: argparse.Namespace) -> int:
    """Offline self-test: PBO pack + manifest injection round-trip + sharding & RPT parser unit tests."""
    print("[self-test] 1/6 Checking CBA preset parsing...")
    workshop_ids = parse_preset_workshop_ids(CBA_PRESET_PATH)
    if workshop_ids != ["450814997"]:
        print(
            f"[self-test] FAIL: Expected ['450814997'] from {CBA_PRESET_PATH}, got {workshop_ids}",
            file=sys.stderr,
        )
        return 1
    print("[self-test]     OK: cba_preset.html -> ['450814997']")

    print("[self-test] 2/6 Packing mission PBO & verifying via HEMTT inspect + unpack...")
    hemtt_env = _hemtt_env()
    with tempfile.TemporaryDirectory(prefix="bcombat_pbo_selftest_") as tmp:
        tmp_path = Path(tmp)
        pbo_path = tmp_path / "bcombat_test.VR.pbo"
        unpack_dir = tmp_path / "unpacked"

        pack_pbo(MISSION_SRC_DIR, pbo_path)
        # Also refresh the canonical output artifact under .hemttout/test/.
        pack_pbo(MISSION_SRC_DIR, MISSION_PBO_PATH)

        inspect_proc = subprocess.run(
            ["hemtt", "utils", "pbo", "inspect", str(pbo_path)],
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            env=hemtt_env,
            check=False,
        )
        if inspect_proc.returncode != 0:
            print(
                f"[self-test] FAIL: `hemtt utils pbo inspect` failed:\n{inspect_proc.stdout}",
                file=sys.stderr,
            )
            return 1

        unpack_proc = subprocess.run(
            ["hemtt", "utils", "pbo", "unpack", str(pbo_path), str(unpack_dir)],
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            env=hemtt_env,
            check=False,
        )
        if unpack_proc.returncode != 0:
            print(
                f"[self-test] FAIL: `hemtt utils pbo unpack` failed:\n{unpack_proc.stdout}",
                file=sys.stderr,
            )
            return 1

        src_files = {
            p.relative_to(MISSION_SRC_DIR).as_posix(): p.read_bytes()
            for p in MISSION_SRC_DIR.rglob("*")
            if p.is_file()
        }
        unpacked_files = {
            p.relative_to(unpack_dir).as_posix(): p.read_bytes()
            for p in unpack_dir.rglob("*")
            if p.is_file()
        }

        if set(src_files.keys()) != set(unpacked_files.keys()):
            print(
                f"[self-test] FAIL: Unpacked file set mismatch.\n"
                f"  expected: {sorted(src_files.keys())}\n"
                f"  actual:   {sorted(unpacked_files.keys())}",
                file=sys.stderr,
            )
            return 1

        for rel_path, expected_bytes in sorted(src_files.items()):
            actual_bytes = unpacked_files[rel_path]
            if actual_bytes != expected_bytes:
                print(
                    f"[self-test] FAIL: Byte mismatch in unpacked file `{rel_path}` "
                    f"(expected {len(expected_bytes)} bytes, got {len(actual_bytes)} bytes)",
                    file=sys.stderr,
                )
                return 1

        # Also verify in-memory test_manifest.sqf injection round-trips cleanly without dirtying MISSION_SRC_DIR.
        shard_pbo = tmp_path / "shard.VR.pbo"
        shard_unpack = tmp_path / "shard_unpacked"
        manifest_bytes = render_test_manifest(["test_smoke_init", "test_tasks"])
        pack_pbo(MISSION_SRC_DIR, shard_pbo, overrides={"test_manifest.sqf": manifest_bytes})
        unpack_shard = subprocess.run(
            ["hemtt", "utils", "pbo", "unpack", str(shard_pbo), str(shard_unpack)],
            stdout=subprocess.PIPE,
            stderr=subprocess.STDOUT,
            text=True,
            env=hemtt_env,
            check=False,
        )
        if unpack_shard.returncode != 0:
            print(
                f"[self-test] FAIL: shard PBO unpack failed:\n{unpack_shard.stdout}",
                file=sys.stderr,
            )
            return 1
        unpacked_manifest = (shard_unpack / "test_manifest.sqf").read_bytes()
        if unpacked_manifest != manifest_bytes or (MISSION_SRC_DIR / "test_manifest.sqf").exists():
            print("[self-test] FAIL: shard manifest override verification failed.", file=sys.stderr)
            return 1

        print(
            f"[self-test]     OK: {len(src_files)} files + injected shard manifest packed, "
            f"inspected, and unpacked with byte-for-byte equality."
        )

    print("[self-test] 3/6 Running sharding, filtering & RPT parser unit tests...")
    try:
        _run_parser_unit_tests()
    except AssertionError as exc:
        print(f"[self-test] FAIL: unit test assertion failed: {exc}", file=sys.stderr)
        return 1
    if subprocess.run([sys.executable, str(REPO_ROOT / "tools/test_benchmark_clock.py")], check=False).returncode:
        print("[self-test] FAIL: tools/test_benchmark_clock.py", file=sys.stderr)
        return 1
    print("[self-test]     OK: All sharding, filtering, merge, and RPT parser cases passed.")

    print("[self-test] 4/6 Checking that no release ships a dev feature and that the action records are off...", flush=True)
    for script in ("release_guard.py", "test_release_guard.py"):
        if subprocess.run([sys.executable, str(REPO_ROOT / "tools" / script)], check=False).returncode:
            print(f"[self-test] FAIL: tools/{script}", file=sys.stderr)
            return 1

    print("[self-test] 5/6 Running the run queue's tests on simulated machines...", flush=True)
    if subprocess.run([sys.executable, str(REPO_ROOT / "tools/test_harness_scheduler.py")], check=False).returncode:
        print("[self-test] FAIL: tools/test_harness_scheduler.py", file=sys.stderr)
        return 1

    print("[self-test] 6/6 Running servers on another host, through a local shell...", flush=True)
    if subprocess.run([sys.executable, str(REPO_ROOT / "tools/test_remote_node.py")], check=False).returncode:
        print("[self-test] FAIL: tools/test_remote_node.py", file=sys.stderr)
        return 1

    print("[self-test] PASS")
    return 0


def add_host_argument(sub: argparse.ArgumentParser) -> None:
    sub.add_argument(
        "--on", metavar="HOST",
        help="Run the servers on another machine, any SSH destination, in that machine's own queue. It needs Docker, Python 3 and "
             "the same game in its volume. Logs, history and reports land here. Also $BCOMBAT_ARMA_ON.",
    )


def add_frame_arguments(sub: argparse.ArgumentParser) -> None:
    """Frame settings for fresh servers. The suite's defaults leave the engine as it is and are recorded as such."""
    group = sub.add_argument_group("frame rate (the suite's defaults leave the server and client as they are)")
    group.add_argument(
        "--idle-fps", type=int, default=None, metavar="N",
        help=f"Generate the run's server config with `idleFPSLimit = N;` ({IDLE_FPS_RANGE[0]}-{IDLE_FPS_RANGE[1]}). "
             f"It caps a server without a connected client; the engine's default is 30. `ab` runs at {AB_IDLE_FPS} "
             "unless told otherwise.",
    )
    group.add_argument(
        "--limit-fps", type=int, default=None, metavar="N",
        help=f"Pass `-limitFPS=N` ({LIMIT_FPS_RANGE[0]}-{LIMIT_FPS_RANGE[1]}) to the server and the Headless Client. "
             "Default: 1000 on the server, none on the client. It caps a server with a client connected.",
    )
    group.add_argument(
        "--step-trace", action="store_true",
        help="Inject a per-frame observer that reports each test's server step times (STEPS lines). "
             "It changes the worker missions, so compare traced runs only with traced runs.",
    )


def cmd_shard_plan(args: argparse.Namespace) -> int:
    """Show the fixed shard plan with this checkout's measured durations, or regenerate it."""
    registered = parse_registered_tests(INIT_SERVER_PATH)
    if args.write:
        pinned = load_shard_plan().get("weights", {}) if SHARD_PLAN_PATH.exists() else {}
        if args.weights:
            raw = json.loads(Path(args.weights).read_text(encoding="utf-8"))
            pinned = {k: float(v) for k, v in raw.items() if k.startswith("test_") and isinstance(v, (int, float))}
        plan = generate_shard_plan(registered, pinned, shards=args.shards, hc_shards=args.hc_shards)
        SHARD_PLAN_PATH.write_text(json.dumps(plan, indent=1) + "\n", encoding="utf-8")
        print(f"[shard-plan] Wrote {SHARD_PLAN_PATH} ({len(plan['shards'])} shards)")
    plan = load_shard_plan()
    problems = check_shard_plan(plan, registered)
    local = load_test_weights()
    for index, shard in enumerate(plan["shards"], 1):
        here = sum(local.get(t, DEFAULT_UNKNOWN_TEST_WEIGHT) for t in shard["tests"])
        print(f"S{index:<2} {'hc' if shard['hc'] else '  '} planned {shard['estimate']:6.1f}s here {here:6.1f}s "
              f"{', '.join(shard['tests'])}")
    for problem in problems:
        print(f"[shard-plan] PROBLEM: {problem}")
    return 1 if problems else 0


def build_parser() -> argparse.ArgumentParser:
    default_image = os.environ.get("BCOMBAT_ARMA3_IMAGE", DEFAULT_IMAGE)
    default_volume = os.environ.get("BCOMBAT_ARMA3_VOLUME", DEFAULT_VOLUME)
    default_jobs = os.environ.get("BCOMBAT_TEST_JOBS")

    parser = argparse.ArgumentParser(
        prog="run_tests.py",
        description="bCombat headless Arma 3 test harness (Docker + pure-Python PBO packer).",
    )
    subparsers = parser.add_subparsers(dest="command")

    pool = subparsers.add_parser("pool", help="Manage local warm iteration servers.")
    pool.add_argument("action", choices=["start", "status", "stop"])
    pool.add_argument("-j", "--jobs", type=int, default=1)
    pool.add_argument("--image", default=default_image)
    pool.add_argument("--volume", default=default_volume)
    pool.add_argument("--timeout", type=int)
    pool.set_defaults(func=lambda args: warm_pool.manage(
        args, MISSION_SRC_DIR, pack_pbo, snapshot_build, parse_rpt_log))

    # run
    p_run = subparsers.add_parser(
        "run",
        help="Build mod, pack test mission PBO(s), run headless Arma 3 test suite (default).",
    )
    p_run.add_argument("--pool", action="store_true",
                       help="Reuse warm servers for focused -k tests, reloading working-tree SQF each time.")
    p_run.add_argument("--hc", action="store_true", help="Launch 1 Headless Client (HC1) on the HC shard.")
    p_run.add_argument("--time-scale", type=int, choices=(1,), default=1, help=argparse.SUPPRESS)
    p_run.add_argument(
        "-j",
        "--jobs",
        default=default_jobs,
        metavar="N|auto",
        help=(
            "Parallel Docker test shards (default auto, 1 for repeats or --pool, or $BCOMBAT_TEST_JOBS)."
        ),
    )
    p_run.add_argument(
        "-k",
        "--filter",
        metavar="EXPR",
        help="Run only tests matching comma-separated case-insensitive substrings (e.g. `-k phase2,perception`).",
    )
    p_run.add_argument(
        "--repeat",
        type=int,
        default=1,
        metavar="N",
        help=(
            "Queue the selected tests N times, each copy split into -j shards (N × shards containers), "
            "and report how many copies each test passed in. Use it to hunt flaky tests, e.g. "
            "`--no-build -k lof_safety --repeat 10`."
        ),
    )
    p_run.add_argument(
        "--no-build",
        action="store_true",
        help="Skip `hemtt build --no-bin` and reuse existing `.hemttout/build`.",
    )
    p_run.add_argument(
        "--timeout",
        type=int,
        default=None,
        help=(
            "Maximum wall-clock seconds per shard to wait for SUITE_DONE (default: twice the shard's "
            f"expected test time plus 60, at least {DEFAULT_TIMEOUT})."
        ),
    )
    p_run.add_argument(
        "--verbose",
        action="store_true",
        help="Stream all Arma 3 container stdout/stderr lines live.",
    )
    p_run.add_argument(
        "--save-log",
        metavar="PATH",
        help="Write the full captured container RPT/stdout log (sectioned per shard if -j > 1) to PATH.",
    )
    p_run.add_argument(
        "--image",
        default=default_image,
        help=f"Docker image (default: {default_image} or $BCOMBAT_ARMA3_IMAGE).",
    )
    p_run.add_argument(
        "--volume",
        default=default_volume,
        help=f"Named Docker volume mounted at /arma3/server (default: {default_volume} or $BCOMBAT_ARMA3_VOLUME).",
    )
    p_run.add_argument(
        "--fixed-shards",
        action="store_true",
        help=f"Run the written shard plan ({SHARD_PLAN_PATH.relative_to(REPO_ROOT)}): the same tests share a "
             "mission in the same order on every host and run, with the Headless Client tests on several server "
             "and client pairs. -j then sets only how many shards run at once. The default for the full suite; "
             "give it with -k to keep a selection in its planned missions.",
    )
    p_run.add_argument(
        "--timed-shards",
        action="store_true",
        help="Share the full suite out over -j missions by the tests' weights, as before the written plan became "
             "the default. A -k selection is always shared out this way unless --fixed-shards is given.",
    )
    add_host_argument(p_run)
    add_frame_arguments(p_run)
    p_run.add_argument(
        "--ground-cell", type=int, default=conditions.GROUND_CELL, metavar="M",
        choices=[1, 2, 5, 10, 25, 50, 125, 250],
        help="Log each test's ground in cells of M metres (a divisor of 250) instead of 250, for "
             "tools/ground_map.py.",
    )
    p_run.add_argument(
        "--action-records", type=int, default=0, choices=[0, 1, 2], metavar="LEVEL",
        help="Run every test with the mod's action records at this level (1, or 2 to trace every option), on every "
             "machine. Read the saved log with tools/action_records.py. Default 0: off, as shipped.",
    )
    p_run.set_defaults(func=cmd_run)

    # ab
    p_ab = subparsers.add_parser(
        "ab",
        help="Compare two builds and save a Markdown report, CSV, worker plan and run manifest.",
    )
    p_ab.add_argument("--base", default="master", help="Git ref for the baseline build (default: master).")
    p_ab.add_argument(
        "--head",
        default=WORKTREE_REF,
        help="Git ref for the candidate build, or `.` for the working tree as it is (default: `.`).",
    )
    p_ab.add_argument(
        "-k",
        "--filter",
        metavar="EXPR",
        help="Run only benchmarks matching comma-separated case-insensitive substrings.",
    )
    p_ab.add_argument("--scenario", help="Comma-separated substrings of benchmark/scenario IDs, or `=name` for exactly that scene.")
    p_ab.add_argument("--repeat", type=int, default=1, help="Full sets of benchmark scenarios per build (default: 1).")
    p_ab.add_argument(
        "--world",
        default="VR",
        help="Arma 3 world suffix for benchmark mission template (default: VR; e.g. Altis).",
    )
    p_ab.add_argument(
        "--fresh-missions",
        action="store_true",
        help="Each scenario repeat gets its own fresh server container and mission. This is the default; the option "
             "is kept for older command lines.",
    )
    p_ab.add_argument(
        "--chained",
        action="store_true",
        help="Run a benchmark's scenarios one after another in one mission, as before fresh missions became the "
             "default. A later scenario then meets what an earlier one left (docs/research/used_ground.md), and the "
             "analysers refuse to mix such a run with fresh ones.",
    )
    p_ab.add_argument(
        "--randomize-order",
        action="store_true",
        help="Shuffle worker-pair launch order and balance which build starts first within each pair.",
    )
    p_ab.add_argument(
        "--order-seed",
        type=int,
        default=None,
        help="Deterministic integer seed for --randomize-order (recorded in schedule.json).",
    )
    p_ab.add_argument(
        "-j",
        "--jobs",
        default="auto",
        metavar="N|auto",
        help="Parallel containers across both builds. Pairs share work across repeats (default: auto).",
    )
    p_ab.add_argument(
        "--no-build",
        action="store_true",
        help="Reuse `.hemttout/build` for a `.` side instead of rebuilding. Git refs use the commit and HEMTT cache.",
    )
    p_ab.add_argument(
        "--timeout",
        type=int,
        default=None,
        help=(
            "Maximum wall-clock seconds per container (default: twice its scenario windows plus 120, "
            f"at least {DEFAULT_AB_TIMEOUT})."
        ),
    )
    p_ab.add_argument(
        "--force-setting", action="append", metavar="NAME=VALUE",
        help="Force a bCombat setting for the whole run, on both builds. Repeatable, recorded, and never compared with a run "
             "that forced anything else. Without it benchmarks run the shipped defaults.",
    )
    for side, other in (("head", "base"), ("base", "head")):
        p_ab.add_argument(
            f"--{side}-setting", action="append", metavar="NAME=VALUE",
            help=f"Force a bCombat setting on the {side} side alone, which leaves it at its default on {other}. Repeatable. "
                 "`--base . --head . --head-setting bcombat_dev_<line>=true` compares one build with a switch on and off.",
        )
    p_ab.add_argument(
        "--action-records", choices=["both", "base", "head", "none"], default=None,
        help="Switch the mod's action records on for these sides and off for the others. Without it the scene decides: "
             "the fights record, nothing else does.",
    )
    p_ab.add_argument(
        "--action-trace", action="store_true",
        help="Record at level 2 on the sides --action-records names: every option of a comparison and every look at a "
             "hold as well. tools/blind_holds.py reads the holds.",
    )
    p_ab.add_argument("--verbose", action="store_true", help="Stream all Arma 3 container output live.")
    p_ab.add_argument("--report", metavar="PATH", help="Also copy the markdown report to PATH.")
    p_ab.add_argument("--csv", metavar="PATH", help="Also copy the raw metric rows (CSV) to PATH.")
    p_ab.add_argument(
        "--image",
        default=default_image,
        help=f"Docker image (default: {default_image} or $BCOMBAT_ARMA3_IMAGE).",
    )
    p_ab.add_argument(
        "--volume",
        default=default_volume,
        help=f"Named Docker volume mounted at /arma3/server (default: {default_volume} or $BCOMBAT_ARMA3_VOLUME).",
    )
    add_host_argument(p_ab)
    add_frame_arguments(p_ab)
    p_ab.add_argument("--time-scale", type=int, choices=(1, 2), default=1,
                      help="Mission speed (default 1). 2 is experimental screening only, never merge or release evidence.")
    p_ab.add_argument("--server-fps", type=int, metavar="N",
                      help="Target real server frames/s. 5–60 sets the idle cap. 61–1000 starts an idle client "
                           "and caps the connected server. Incompatible frame caps are refused.")
    p_ab.set_defaults(func=cmd_ab)

    # seed
    p_seed = subparsers.add_parser(
        "seed",
        help="One-time interactive SteamCMD seeding of Arma 3 Dedicated Server + CBA_A3 into the Docker volume.",
    )
    p_seed.add_argument(
        "--image",
        default=default_image,
        help=f"Docker image (default: {default_image} or $BCOMBAT_ARMA3_IMAGE).",
    )
    p_seed.add_argument(
        "--volume",
        default=default_volume,
        help=f"Named Docker volume mounted at /arma3/server (default: {default_volume} or $BCOMBAT_ARMA3_VOLUME).",
    )
    p_seed.set_defaults(func=cmd_seed)

    # shard-plan
    p_plan = subparsers.add_parser("shard-plan", help="Show or regenerate the fixed shard plan for --fixed-shards.")
    p_plan.add_argument("--write", action="store_true",
                        help="Regenerate the plan from its recorded weights (new tests take DEFAULT_TEST_WEIGHTS).")
    p_plan.add_argument("--weights", metavar="JSON", help="With --write: take the weights from this file instead.")
    p_plan.add_argument("--shards", type=int, default=PLAN_SHARDS)
    p_plan.add_argument("--hc-shards", type=int, default=PLAN_HC_SHARDS)
    p_plan.set_defaults(func=cmd_shard_plan)

    # self-test
    p_self = subparsers.add_parser(
        "self-test",
        help="Offline deterministic check of PBO packer (via HEMTT), sharding, and RPT log parser.",
    )
    p_self.set_defaults(func=cmd_self_test)

    return parser


def main(argv: Sequence[str] | None = None) -> int:
    raw_argv = list(sys.argv[1:] if argv is None else argv)
    # Default to `run` when invoked with no subcommand or directly with `run` flags (e.g. `--hc`, `-j 4`).
    if not raw_argv:
        raw_argv = ["run"]
    elif raw_argv[0] not in SUBCOMMANDS and raw_argv[0] not in ("-h", "--help"):
        raw_argv = ["run", *raw_argv]

    parser = build_parser()
    args = parser.parse_args(raw_argv)
    if not hasattr(args, "func"):
        parser.print_help()
        return 2
    try:
        with tempfile.TemporaryDirectory(prefix="bcombat-snapshot-") as snapshot:
            args.snapshot = Path(snapshot)
            return int(args.func(args))
    except KeyboardInterrupt:
        return 130
    except (RuntimeError, OSError, subprocess.CalledProcessError) as exc:
        print(f"[run_tests] ERROR: {exc}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
