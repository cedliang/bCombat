"""Opt-in Docker mission launcher for cover_participation research.

Runs isolated research VR missions against pinned executable baseline e98f9f6
with zero modifications to production addons or tools. Stores raw RPT logs,
digests, plans and load samples in the caller-supplied output directory.
"""
from __future__ import annotations

import argparse
from contextlib import contextmanager
from datetime import datetime, timezone
from functools import partial
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile
import threading
from types import SimpleNamespace
from unittest.mock import patch
import uuid

HERE = Path(__file__).resolve().parent
PROBES_DIR = HERE.parent
REPO_ROOT = PROBES_DIR.parents[2]
sys.path.insert(0, str(REPO_ROOT / "tools"))
sys.path.insert(0, str(PROBES_DIR))

import run_tests as harness  # noqa: E402
from harness_scheduler import cpu_ticks  # noqa: E402
from records import expected_engine, parse_rpt_log, verify_engine  # noqa: E402
from run import start_read_only  # noqa: E402

BASELINE_REF = "e98f9f6af9529748967afd24addce7d7419d985a"

PANELS = {
    "calibrate": ("scene_calibrate.sqf", 60),
    "same_wall_rest": ("scene_same_wall_rest.sqf", 90),
    "same_wall_approach": ("scene_same_wall_approach.sqf", 90),
    "same_wall_matched": ("scene_same_wall_matched.sqf", 90),
    "same_wall_restrictions": ("scene_same_wall_restrictions.sqf", 90),
    "posture_neutral": ("scene_posture_neutral.sqf", 60),
    "posture_combat": ("scene_posture_combat.sqf", 90),
    "aj_diag": ("scene_aj_diag.sqf", 120),
    "aj_diag_aa": ("scene_aj_diag.sqf", 120),
}

SERVER_INIT = r'''// Isolated research mission initServer (never registered in default test suite).
if (!isServer) exitWith {};
call compile preprocessFileLineNumbers "tests\helpers.sqf";
diag_log "[BCOMBAT_TEST] SUITE_START";
BCT_currentTest = "test_probe";
BCR_log = { diag_log text format ["[BCR] %1", _this] };
BCR_clearStock = {
	private _slot = missionNamespace getVariable ["HC1", objNull];
	private _stock = allUnits select { _x != _slot };
	["roster", _stock apply { [netId _x, typeOf _x, getPosATL _x, isPlayer _x, local _x] }] call BCR_log;
	if (_stock findIf {
		isPlayer _x || { !local _x } || { typeOf _x != "B_Soldier_F" } || { _x distance2D [1011, 1011] > 12 }
	} >= 0) exitWith { false };
	[_stock] call BCT_cleanup;
	sleep 0.5;
	allUnits findIf { _x != _slot } < 0
};
(call compile preprocessFileLineNumbers "params.sqf") params ["_mode", "_case", "_window", "_cycles", "_hc"];
private _native = _mode == "native";
private _loaded = isClass (configFile >> "CfgPatches" >> "bcombat");
private _cba = isClass (configFile >> "CfgPatches" >> "cba_main");
private _fsm = getText (configFile >> "CfgVehicles" >> "CAManBase" >> "fsmDanger");
private _overridden = (toLower _fsm) find "bcombat" >= 0;
private _settingNames = ["bcombat_enable", "bcombat_allow_reveal", "bcombat_allow_hearing",
	"bcombat_degradation_distance", "bcombat_allowed_sides"];
private _save = [];
private _ready = [{
	time > 0.5 && { _native || { missionNamespace getVariable ["bcombat_init_done", false]
		&& { missionNamespace getVariable ["cba_settings_ready", false] } } }
}, 20, 0.1] call BCT_waitUntil;
[_ready && { _loaded == !_native } && { _cba == _loaded } && { _overridden == _loaded },
	"boot, CBA, mod and danger FSM must match arm"] call BCT_assertTrue;
diag_log text format ["[BCR CONFIG] %1 | %2 | %3 | %4", productVersion, _fsm,
	getArray (configFile >> "CfgPatches" >> "cba_main" >> "versionAr"),
	getText (configFile >> "CfgPatches" >> "bcombat" >> "versionStr")];
if (BCT_currentFailures isEqualTo []) then {
	[call BCR_clearStock, "clear stock mission AI"] call BCT_assertTrue;
};
if (BCT_currentFailures isEqualTo []) then {
	if (_loaded) then {
		_save = _settingNames apply { missionNamespace getVariable _x };
		if (_mode == "excluded") then { bcombat_allowed_sides = [civilian] };
		if (_mode == "detail") then { bcombat_degradation_distance = -1 };
	};
	["setup", _mode, _case, _window, _cycles, clientOwner, _hc, time, _loaded, _cba, _overridden,
		if (_loaded) then { _settingNames apply { str (missionNamespace getVariable _x) } } else { [] }] call BCR_log;
	private _ok = call compile preprocessFileLineNumbers "probe.sqf";
	[!isNil "_ok" && { _ok isEqualTo true }, "fixture did not complete"] call BCT_assertTrue;
	if (_loaded) then {
		{ missionNamespace setVariable [_x, _save select _forEachIndex] } forEach _settingNames;
	};
};
if (BCT_currentFailures isEqualTo []) then {
	diag_log "[BCOMBAT_TEST] PASS test_probe";
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0";
} else {
	diag_log format ["[BCOMBAT_TEST] FAIL test_probe: %1", BCT_currentFailures joinString ", "];
	diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=0 failed=1 skipped=0";
};
'''.encode()


def digest_map(items: dict[str, bytes]) -> str:
    h = sha256()
    for name, data in sorted(items.items()):
        h.update(name.encode() + b"\0" + data)
    return h.hexdigest()


def verify_clean_runtime() -> dict[str, bytes]:
    diff = harness._git("diff", "--name-only", BASELINE_REF, "--", "addons", "tools")
    untracked = harness._git("ls-files", "--others", "--exclude-standard", "--", "addons", "tools")
    if diff or untracked:
        raise ValueError(f"Runtime or harness drift from {BASELINE_REF[:7]}: {diff!r} {untracked!r}")
    return {p.name: p.read_bytes() for p in sorted(HERE.iterdir()) if p.suffix in (".sqf", ".py")}


def validate_rpt(path: Path) -> tuple[dict, list[list]]:
    text = path.read_text()
    lines = text.splitlines()
    meta = json.loads(lines[0])
    verdict = parse_rpt_log(lines)
    counts = (verdict.reported_total, verdict.reported_passed, verdict.reported_failed, verdict.reported_skipped)
    if (meta.get("timeout") or not verdict.suite_started or not verdict.is_success()
            or verdict.passed != ["test_probe"] or counts != (1, 1, 0, 0)):
        raise ValueError(f"{path.name}: verdict failed {counts} {verdict.failed} {verdict.script_errors[:3]}")
    verify_engine(text)
    loaded = meta["mode"] != "native"
    configs = re.findall(r"\[BCR CONFIG\] (.*)", text)
    if len(configs) != 1:
        raise ValueError(f"{path.name}: expected 1 config header, saw {len(configs)}")
    product, fsm, cba, mod = configs[0].split(" | ")
    major, minor, build = expected_engine().split(".")
    expected_prefix = ["Arma 3", "Arma3", int(major + minor), int(build), "Stable", loaded, "Linux", "x64"]
    if json.loads(product)[:8] != expected_prefix:
        raise ValueError(f"{path.name}: unexpected product {product}")
    expected_addons = (r"x\bcombat\addons\main\fsm\danger.fsm", "[3,20,0,261124]", "1.26") if loaded else ("-", "[]", "")
    if (fsm, cba, mod.strip()) != expected_addons:
        raise ValueError(f"{path.name}: unexpected addons {configs[0]}")
    rows = [json.loads(line.split("[BCR] ", 1)[1]) for line in lines if "[BCR] " in line]
    if not rows or rows[0][0] != "roster" or rows[-1][0] != "end":
        raise ValueError(f"{path.name}: missing roster/end boundary markers")
    return meta, rows


@contextmanager
def monitor_load():
    samples = []
    done = threading.Event()
    folder = Path("/tmp") / f"bcombat-workers-{os.getuid()}"

    def record():
        while True:
            active = len(list(folder.glob("slot-*")))
            samples.append([datetime.now(timezone.utc).isoformat(), os.getloadavg()[0], active, *cpu_ticks()])
            if done.wait(2):
                break

    thread = threading.Thread(target=record, daemon=True)
    thread.start()
    try:
        yield samples
    finally:
        done.set()
        thread.join()
        samples.append([datetime.now(timezone.utc).isoformat(), os.getloadavg()[0], 0, *cpu_ticks()])


def build_overlays(panel: str, mode: str, light: bool, hops: bool, seed: int, extra_files: dict[str, bytes]) -> dict[str, bytes]:
    scene_file, window = PANELS[panel]
    scene_path = HERE / scene_file
    if not scene_path.is_file():
        raise FileNotFoundError(f"Missing scene file {scene_path}")
    desc = (harness.MISSION_SRC_DIR / "description.ext").read_bytes()
    params = [mode, panel, window, seed, False]
    design = [panel, light, hops, seed]
    files = {
        "initServer.sqf": SERVER_INIT,
        "params.sqf": json.dumps(params).encode(),
        "design.sqf": json.dumps(design).encode(),
        "description.ext": desc.split(b"class Extended_InitPost_EventHandlers")[0],
        "cba_settings.sqf": b"",
        "observer.sqf": (HERE / "observer.sqf").read_bytes(),
        "probe.sqf": (HERE / "probe.sqf").read_bytes(),
        "scene.sqf": scene_path.read_bytes(),
    }
    if panel in ("aj_diag", "aj_diag_aa"):
        files["j_overlay.sqf"] = (HERE / "j_overlay.sqf").read_bytes()
    files.update(extra_files)
    return files


def run_batch(args: argparse.Namespace) -> None:
    inputs = verify_clean_runtime()
    checkout = harness.ab_checkout()
    rid = uuid.uuid4().hex[:12]
    suffix = "-light" if args.light else ""
    hops_tag = "-nohops" if args.no_hops else ""
    mode_tag = f"-{args.mode}" if args.mode != "detail" else ""
    folder = args.directory / f"{args.panel}{mode_tag}{hops_tag}{suffix}-{args.start:02d}-{rid}"
    folder.mkdir(parents=True, exist_ok=False)
    print(folder, flush=True)
    src_copy = folder / "fixture"
    src_copy.mkdir()
    for name, data in inputs.items():
        (src_copy / name).write_bytes(data)

    native = args.mode == "native"
    launch_script = harness.CONTAINER_LAUNCH_SCRIPT
    if native:
        mods = 'MODS="workshop/450814997;mods/@bcombat"'
        assert launch_script.count(mods) == 1
        launch_script = launch_script.replace(mods, 'MODS=""')

    proxy = SimpleNamespace(**vars(subprocess))
    proxy.Popen = partial(start_read_only, volume=args.volume)

    extra_files: dict[str, bytes] = {}
    if args.panel == "aj_diag":
        for fname in ("j_overlay.sqf",):
            p = HERE / fname
            if p.is_file():
                extra_files[fname] = p.read_bytes()

    cycles = list(range(args.start, args.start + args.repeat))
    with tempfile.TemporaryDirectory(prefix="cover-part-") as tmp:
        root = Path(tmp)
        cfg = root / "server.cfg"
        config_bytes = harness.SERVER_CFG_PATH.read_bytes()
        cfg.write_bytes(config_bytes)
        if native:
            mod_dir = root / "empty"
            mod_dir.mkdir()
            identity = {"mode": "native", "revision": BASELINE_REF}
        else:
            build = harness._prepare_ab_build("baseline", BASELINE_REF, root, checkout, no_build=False)
            mod_dir = build.mod_dir
            identity = build.provenance()

        common = dict(
            topic="cover_participation",
            panel=args.panel,
            mode=args.mode,
            light=args.light,
            hops=not args.no_hops,
            baseline=BASELINE_REF,
            checkout=checkout,
            build=identity,
            world="VR",
            image=args.image,
            volume=args.volume,
            expected_engine=expected_engine(),
            python=sys.version.split()[0],
            fixture=digest_map(inputs),
            cfg=sha256(config_bytes).hexdigest(),
            mission_source=harness.artifacts.tree_digest(harness.MISSION_SRC_DIR),
            command=sys.argv,
            batch=rid,
            jobs=args.jobs,
        )
        common["image_id"] = subprocess.check_output(
            ["docker", "image", "inspect", args.image, "--format", "{{.Id}}"], text=True
        ).strip()

        params_list, tasks = [], []
        for i, seed in enumerate(cycles, start=1):
            files = build_overlays(args.panel, args.mode, args.light, not args.no_hops, seed, extra_files)
            pbo = root / f"mission-{i}.pbo"
            harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
            meta = dict(
                common,
                seed=seed,
                overlays=digest_map(files),
                mission=harness.artifacts.file_digest(pbo),
                run=f"{rid}-{i}",
            )
            params_list.append(meta)
            tasks.append((harness.ShardSpec(i, ["test_probe"], False, 0), pbo, None, mod_dir))

        (folder / "plan.json").write_text(json.dumps(params_list, indent=2) + "\n")
        with patch.object(harness, "subprocess", proxy), \
             patch.object(harness, "CONTAINER_LAUNCH_SCRIPT", launch_script), \
             monitor_load() as samples:
            results = harness.dispatch(args, rid, tasks, server_cfg=cfg)
        (folder / "load.json").write_text(json.dumps(samples, indent=1) + "\n")

        bad = []
        index = []
        for meta, result in zip(params_list, results, strict=True):
            path = folder / f"{args.panel}-{meta['seed']:02d}.rpt"
            meta.update(
                seconds=round(result.elapsed, 2),
                boot=round(result.boot_seconds, 2) if result.boot_seconds is not None else None,
                timeout=result.report.timed_out,
                worker=result.container_name,
            )
            path.write_text(json.dumps(meta) + "\n" + "".join(result.captured_lines))
            error = ""
            try:
                _, rows = validate_rpt(path)
                print(path.name, len(rows), "records", f"({meta['seconds']}s)", flush=True)
            except Exception as exc:
                error = f"{type(exc).__name__}: {exc}"
                bad.append(path.name)
                print(path.name, "ERROR:", error[:450], flush=True)
            index.append([path.name, harness.artifacts.file_digest(path), error])
        (folder / "index.json").write_text(json.dumps(index, indent=2) + "\n")
        if bad:
            raise SystemExit(f"Validation failed for {bad}. Logs preserved in {folder}.")


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path)
    parser.add_argument("panel", choices=sorted(PANELS))
    parser.add_argument("--mode", choices=["detail", "excluded", "native"], default="detail")
    parser.add_argument("--start", type=int, default=1)
    parser.add_argument("--repeat", type=int, default=1)
    parser.add_argument("-j", "--jobs", type=int, default=1)
    parser.add_argument("--no-hops", action="store_true")
    parser.add_argument("--light", action="store_true")
    parser.add_argument("--timeout", type=int, default=240)
    args = parser.parse_args()
    args.image = harness.DEFAULT_IMAGE
    args.volume = harness.DEFAULT_VOLUME
    args.verbose = False
    harness.check_docker_available()
    if not harness.docker_volume_exists(args.volume):
        parser.error("Missing seeded volume bcombat_arma3_test")
    run_batch(args)


if __name__ == "__main__":
    main()
