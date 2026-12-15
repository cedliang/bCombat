"""Run isolated read-only VR missions for contact-opportunity research on e98f9f6."""
import argparse
from functools import partial
from hashlib import sha256
import json
from pathlib import Path
import subprocess
import sys
import tempfile
from types import SimpleNamespace
from unittest.mock import patch
import uuid

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent))
from run import harness, start_read_only
from evidence import BASE, read
from records import expected_engine

SCENES = {
    "controlled": ("controlled", ("common", "observe")),
    "controlled_lof": ("controlled", ("common", "observe")),
    "team_open": ("natural", ("common", "observe")),
    "duel_open": ("natural", ("common", "observe")),
    "overlap": ("natural", ("common", "observe")),
    "staggered": ("natural", ("common", "observe")),
    "sudden_pair": ("natural", ("common", "observe")),
    "cqb_team": ("natural", ("common", "observe")),
    "hc_overlap": ("hc_natural", ("common", "observe", "natural")),
}

OBS_MODES = ("full", "minimal", "quiet")


def bootstrap_sqf():
    """Minimal mission bootstrap: strips test settings, enforces detail=-1, counts rows."""
    return (
        '// Disposable research mission bootstrap (not registered in default suite).\n'
        'if (!isServer) exitWith {};\n'
        'call compile preprocessFileLineNumbers "tests\\helpers.sqf";\n'
        'diag_log "[BCOMBAT_TEST] SUITE_START";\n'
        'BCT_currentTest = "test_probe";\n'
        'BCR_rowCount = 0;\n'
        'BCR_log = {\n'
        '    BCR_rowCount = BCR_rowCount + 1;\n'
        '    diag_log text format ["[BCR] %1", _this];\n'
        '};\n'
        'BCR_clearStock = {\n'
        '    private _slot = missionNamespace getVariable ["HC1", objNull];\n'
        '    private _stock = allUnits select { _x != _slot };\n'
        '    ["roster", _stock apply { [netId _x, typeOf _x, getPosATL _x, isPlayer _x, local _x] }] call BCR_log;\n'
        '    if (_stock findIf {\n'
        '        isPlayer _x || { !local _x } || { typeOf _x != "B_Soldier_F" } || { _x distance2D [1011, 1011] > 12 }\n'
        '    } >= 0) exitWith { false };\n'
        '    [_stock] call BCT_cleanup;\n'
        '    sleep 0.5;\n'
        '    allUnits findIf { _x != _slot } < 0\n'
        '};\n'
        '(call compile preprocessFileLineNumbers "params.sqf") params ["_scene", "_obs", "_cycle", "_window", "_hc"];\n'
        'private _loaded = isClass (configFile >> "CfgPatches" >> "bcombat");\n'
        'private _cba = isClass (configFile >> "CfgPatches" >> "cba_main");\n'
        'private _fsm = getText (configFile >> "CfgVehicles" >> "CAManBase" >> "fsmDanger");\n'
        'private _overridden = (toLower _fsm) find "bcombat" >= 0;\n'
        'private _ready = [{\n'
        '    time > 0.5 && { missionNamespace getVariable ["bcombat_init_done", false]\n'
        '        && { missionNamespace getVariable ["cba_settings_ready", false] } }\n'
        '}, 25, 0.1] call BCT_waitUntil;\n'
        '[_ready && _loaded && _cba && _overridden, "boot, CBA, bCombat and danger FSM must be active"] call BCT_assertTrue;\n'
        'diag_log text format ["[BCR CONFIG] %1 | %2 | %3 | %4", productVersion, _fsm,\n'
        '    getArray (configFile >> "CfgPatches" >> "cba_main" >> "versionAr"),\n'
        '    getText (configFile >> "CfgPatches" >> "bcombat" >> "versionStr")];\n'
        'if (_hc) then {\n'
        '    [[{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 25, 0.1] call BCT_waitUntil, "HC join"] call BCT_assertTrue;\n'
        '};\n'
        'if (BCT_currentFailures isEqualTo []) then {\n'
        '    // Enable full-detail processing on the dedicated server (no human players connected).\n'
        '    bcombat_degradation_distance = -1;\n'
        '    bcombat_player_positions_until = -1;\n'
        '    { if (!isNil { _x getVariable "bcombat_degradation_cache" }) then { _x setVariable ["bcombat_degradation_cache", nil]; }; } forEach allUnits;\n'
        '    ["setup", _scene, _obs, _cycle, _window, clientOwner, _hc, round (time * 1000) / 1000] call BCR_log;\n'
        '    if !(call BCR_clearStock) then {\n'
        '        [false, "stock roster cleanup failed"] call BCT_assertTrue;\n'
        '    } else {\n'
        '        private _ok = [_scene, _obs, _cycle, _window, _hc] call compile preprocessFileLineNumbers "entry.sqf";\n'
        '        [!isNil "_ok" && { _ok isEqualTo true }, "fixture did not complete"] call BCT_assertTrue;\n'
        '    };\n'
        '    ["rows", BCR_rowCount] call BCR_log;\n'
        '    ["end", _scene] call BCR_log;\n'
        '};\n'
        'if (BCT_currentFailures isEqualTo []) then {\n'
        '    diag_log "[BCOMBAT_TEST] PASS test_probe";\n'
        '    diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0";\n'
        '} else {\n'
        '    diag_log format ["[BCOMBAT_TEST] FAIL test_probe: %1", BCT_currentFailures joinString ", "];\n'
        '    diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=0 failed=1 skipped=0";\n'
        '};\n'
    ).encode()


def docker_image_id(image):
    proc = subprocess.run(
        ["docker", "image", "inspect", "--format", "{{.Id}}", image],
        capture_output=True,
        text=True,
        check=True,
    )
    return proc.stdout.strip()


def overlays(scene, obs, cycle, window, hc):
    entry, deps = SCENES[scene]
    files = {}
    for name in deps:
        files[f"{name}.sqf"] = (HERE / f"{name}.sqf").read_bytes()
    files["entry.sqf"] = (HERE / f"{entry}.sqf").read_bytes()
    files["initServer.sqf"] = bootstrap_sqf()
    files["params.sqf"] = json.dumps([scene, obs, cycle, window, hc]).encode()
    files["cba_settings.sqf"] = b""
    desc = (harness.MISSION_SRC_DIR / "description.ext").read_bytes()
    files["description.ext"] = desc.split(b"class Extended_InitPost_EventHandlers")[0]
    return files


def run_one(path, scene, obs, cycle, window, volume, timeout):
    if path.exists():
        raise FileExistsError(path)
    hc = scene == "hc_overlap"
    files = overlays(scene, obs, cycle, window, hc)
    digest = sha256()
    for name, data in sorted(files.items()):
        digest.update(name.encode() + b"\0" + data)

    run_id = uuid.uuid4().hex[:10]
    args = SimpleNamespace(
        image=harness.DEFAULT_IMAGE,
        volume=volume,
        jobs="1",
        verbose=False,
        timeout=timeout,
    )
    meta = dict(
        topic="contact_opportunities",
        scene=scene,
        obs=obs,
        cycle=cycle,
        window=window,
        hc=hc,
        baseline=BASE,
        checkout=harness._git("rev-parse", "HEAD"),
        run=run_id,
        overlays=digest.hexdigest(),
        dirty=harness._git("status", "--porcelain", "--", str(HERE)),
        expected_engine=expected_engine(),
        volume=volume,
        image=args.image,
        image_id=docker_image_id(args.image),
        load=Path("/proc/loadavg").read_text().strip(),
    )
    print(f"Running {path.name} (scene={scene} obs={obs} cycle={cycle} run={run_id})", flush=True)
    proxy = SimpleNamespace(**vars(subprocess))
    proxy.Popen = partial(start_read_only, volume=volume)

    with tempfile.TemporaryDirectory(prefix="contact-opp-") as tmp:
        root = Path(tmp)
        checkout = harness.ab_checkout()
        mod = harness._prepare_ab_build("pinned", BASE, root, checkout, no_build=False).mod_dir
        meta["pbo"] = sha256((mod / "addons/bcombat_main.pbo").read_bytes()).hexdigest()
        pbo = root / "probe.VR.pbo"
        harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
        spec = harness.ShardSpec(1, ["test_probe"], hc, 0)
        with patch.object(harness, "subprocess", proxy):
            result, = harness.dispatch(args, run_id, [(spec, pbo, None, mod)])

    meta.update(
        seconds=round(result.elapsed, 3),
        boot=result.boot_seconds,
        timeout=result.report.timed_out,
    )
    with path.open("x") as fh:
        fh.write(json.dumps(meta) + "\n" + "".join(result.captured_lines))

    report = harness.merge_reports([result], expected_tests=spec.tests)
    if not report.is_success() or report.passed != spec.tests or report.skipped:
        sys.exit(
            f"{path} failed. Inspect RPT. errors={report.script_errors[:3]} failed={report.failed[:3]}"
        )
    _, rows = read(path)
    print(f"  PASS {path.name}: {len(rows)} rows, elapsed {result.elapsed:.2f}s", flush=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="Output directory for raw RPT artifacts")
    parser.add_argument("scenes", nargs="+", choices=sorted(SCENES))
    parser.add_argument("--obs", nargs="+", choices=OBS_MODES, default=["full"])
    parser.add_argument("--repeat", type=int, default=1)
    parser.add_argument("--start", type=int, default=1)
    parser.add_argument("--window", type=float, default=0, help="Override scene window seconds (0 = scene default)")
    parser.add_argument("--timeout", type=int, default=300)
    parser.add_argument("--volume", default=harness.DEFAULT_VOLUME)
    args = parser.parse_args()

    if not (1 <= args.repeat <= 30 and 1 <= args.start <= 100 and 30 <= args.timeout <= 1800):
        parser.error("Invalid repeat, start, or timeout")

    # Verify zero drift in production code and harness relative to pinned baseline e98f9f6.
    if harness._git("diff", "--name-only", BASE, "--", "addons", "tools") or harness._git(
        "ls-files", "--others", "--exclude-standard", "--", "addons", "tools"
    ):
        parser.error(f"Runtime or harness drift from executable baseline {BASE[:7]}")

    harness.check_docker_available()
    if not harness.docker_volume_exists(args.volume):
        parser.error(f"Seeded Docker volume {args.volume} is missing")

    args.directory.mkdir(parents=True, exist_ok=True)
    for cycle in range(args.start, args.start + args.repeat):
        for scene in args.scenes:
            obs_order = list(args.obs) if (cycle % 2 == 1) else list(reversed(args.obs))
            for obs in obs_order:
                if scene in ("controlled", "controlled_lof") and obs != "full":
                    continue
                path = args.directory / f"{scene}-{obs}-{cycle:02d}.rpt"
                run_one(path, scene, obs, cycle, args.window, args.volume, args.timeout)


if __name__ == "__main__":
    main()
