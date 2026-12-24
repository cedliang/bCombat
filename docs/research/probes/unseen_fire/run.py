"""One probe mission on fire at an unseen enemy, on a disposable dedicated server, with bCombat or plain Arma.

    python3 docs/research/probes/unseen_fire/run.py ARM PROBE [--case NAME] [--params SQF] [--log PATH] [--hc]

ARM is `bcombat` (CBA and the bCombat build of --ref, mod defaults: the test mission's settings file is dropped)
or `native` (no mods at all: no CBA, no bCombat, the game's own danger FSM). PROBE is a .sqf file in this folder.
The mission is the test harness's VR mission with its initServer replaced by server.sqf from this folder, which
runs the probe. --params is an SQF array literal handed to the probe as `UF_params`. With --hc a Headless Client joins
and runs the probe itself, so every soldier is local to it.

Each launch waits for its place among all Arma runs of the machine by itself (tools/arma_queue.py status).
"""
import argparse
import hashlib
import json
from pathlib import Path
import sys
import shutil
import tempfile
import uuid

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[3] / "tools"))
import run_tests as harness  # noqa: E402


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("arm", choices=["bcombat", "native"])
    parser.add_argument("probe", help="probe file in this folder, e.g. lanes.sqf")
    parser.add_argument("--case", default="pilot")
    parser.add_argument("--params", default="[]", help="SQF array literal, available to the probe as UF_params")
    parser.add_argument("--ref", default="67a037c", help="bCombat build for the bcombat arm (cached by commit)")
    parser.add_argument("--log", type=Path)
    parser.add_argument("--timeout", type=int, default=900)
    parser.add_argument("--server-fps", type=int, help="run this server with idleFPSLimit = N (a copy of the harness's"
                        " server.cfg; the default, as in the suite, is the engine's 30 for a server without a client)")
    parser.add_argument("--hc", action="store_true", help="run the probe on a Headless Client")
    parser.add_argument("--dry", type=Path, help="build and pack only, writing the mission PBO here; no server")
    args = parser.parse_args()

    probe = (HERE / args.probe).resolve()
    if probe.parent != HERE or probe.suffix != ".sqf" or not probe.is_file():
        parser.error("probe must be a .sqf file in this folder")
    files = {
        "initServer.sqf": (HERE / "server.sqf").read_bytes(),
        "uf_probe.sqf": probe.read_bytes(),
        "uf_params.sqf": f'["{args.arm}", "{args.case}", {args.params}, {"true" if args.hc else "false"}]'.encode(),
        "cba_settings.sqf": b"",
        "uf_watch.sqf": (HERE / "burst_watch.sqf").read_bytes(),
    }
    # Drop the test-only init probe, which reads bCombat globals, and the settings override.
    desc = (harness.MISSION_SRC_DIR / "description.ext").read_bytes()
    files["description.ext"] = desc.split(b"class Extended_InitPost_EventHandlers")[0]

    native = args.arm == "native"
    launch = harness.CONTAINER_LAUNCH_SCRIPT
    if native:
        mods = 'MODS="workshop/450814997;mods/@bcombat"'
        assert launch.count(mods) == 1
        launch = launch.replace(mods, 'MODS=""')
    harness.CONTAINER_LAUNCH_SCRIPT = launch

    run_id = "uf-" + uuid.uuid4().hex[:8]
    log = args.log or harness.TEST_OUT_DIR / "unseen_fire" / f"{probe.stem}-{args.arm}-{args.case}-{run_id}.rpt"
    log.parent.mkdir(parents=True, exist_ok=True)
    if log.exists() and not args.dry:
        parser.error(f"{log} exists")
    digest = hashlib.sha256()
    for name, blob in sorted(files.items()):
        digest.update(name.encode() + b"\0" + blob)
    ns = argparse.Namespace(image=harness.DEFAULT_IMAGE, volume=harness.DEFAULT_VOLUME, verbose=False,
                            timeout=args.timeout, jobs="1")
    if not args.dry:
        harness.check_docker_available()
    with tempfile.TemporaryDirectory(prefix="bcombat-uf-") as temp:
        root = Path(temp)
        if native:
            mod = root / "empty"
            mod.mkdir()
            build = "none"
        else:
            built = harness._prepare_ab_build("bcombat", args.ref, root, harness.ab_checkout(), no_build=False)
            mod, build = built.mod_dir, built.revision
        server_cfg = harness.SERVER_CFG_PATH
        if args.server_fps:
            server_cfg = root / "server.cfg"
            server_cfg.write_text(harness.SERVER_CFG_PATH.read_text() + f"\nidleFPSLimit = {args.server_fps};\n")
        meta = dict(probe=probe.name, arm=args.arm, case=args.case, params=args.params, build=build, server_fps=args.server_fps,
                    overlays=digest.hexdigest(), checkout=harness._git("rev-parse", "HEAD"), run_id=run_id)
        print(f"Log {log}\n{meta}", flush=True)
        pbo = root / "probe.VR.pbo"
        harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
        if args.dry:
            shutil.copyfile(pbo, args.dry)
            print(f"Packed {args.dry}; mod {mod} ({sum(1 for _ in mod.rglob('*'))} files)")
            return 0
        spec = harness.ShardSpec(1, ["test_probe"], args.hc, args.timeout / 2)
        result, = harness.dispatch(ns, run_id, [(spec, pbo, None, mod)], server_cfg=server_cfg)
    log.write_text(json.dumps(meta) + "\n" + "".join(result.captured_lines))
    report = harness.merge_reports([result], expected_tests=spec.tests)
    ok = report.is_success() and report.passed == spec.tests and not report.skipped
    print(f"{result.elapsed:.0f}s, boot {result.boot_seconds}, {len(report.script_errors)} RPT script errors, "
          f"{'PASS' if ok else 'FAIL'}")
    if not ok:
        print(report)
        print("".join(result.captured_lines[-15:]))
    return int(not ok)


if __name__ == "__main__":
    sys.exit(main())
