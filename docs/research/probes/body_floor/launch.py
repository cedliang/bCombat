"""One disposable VR mission. Use the main checkout's small queue when present."""
import argparse
from pathlib import Path
import subprocess
import sys
import tempfile
import uuid

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[3] / "tools"))
import run_tests as harness

BASE = "58724f7e5ee6130acd3bfaf3df34dfb37a0208bf"


def main():
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("probe", type=Path)
    p.add_argument("log", type=Path)
    p.add_argument("--fps", type=int, choices=(30, 60), required=True)
    p.add_argument("--hc", action="store_true")
    p.add_argument("--mod", action="store_true")
    p.add_argument("--timeout", type=int, default=180)
    p.add_argument("--queued", action="store_true", help=argparse.SUPPRESS)
    args = p.parse_args()
    main_git = Path(harness._git("rev-parse", "--path-format=absolute", "--git-common-dir"))
    queue = main_git.parent / "tmp/overnight/arma_run.sh"
    if queue.is_file() and not args.queued:
        return subprocess.call([queue, "small", sys.executable, *sys.argv, "--queued"])
    source = harness.MISSION_SRC_DIR
    files = {
        "initServer.sqf": (HERE / "mission.sqf").read_bytes(),
        "probe.sqf": args.probe.read_bytes(),
        "clock.sqf": (HERE / "clock.sqf").read_bytes(),
        "options.sqf": f"BF_mod={args.mod}; BF_hc={args.hc}; BF_fps={args.fps};".lower().encode(),
        "description.ext": (source / "description.ext").read_bytes().split(b"class Extended_InitPost_EventHandlers")[0],
        "cba_settings.sqf": b"",
    }
    with tempfile.TemporaryDirectory(prefix="body-floor-") as td:
        root = Path(td)
        pbo = root / "probe.VR.pbo"
        harness.pack_pbo(source, pbo, overrides=files)
        cfg = harness.frame_server_config(harness.SERVER_CFG_PATH, args.fps, root)
        if args.mod:
            mod = harness._prepare_ab_build("base", BASE, root, harness.ab_checkout(), no_build=False).mod_dir
        else:
            mod = root / "empty"
            mod.mkdir()
            token = 'MODS="workshop/450814997;mods/@bcombat"'
            assert harness.CONTAINER_LAUNCH_SCRIPT.count(token) == 1
            harness.CONTAINER_LAUNCH_SCRIPT = harness.CONTAINER_LAUNCH_SCRIPT.replace(token, 'MODS=""')
        args.image, args.volume = harness.DEFAULT_IMAGE, harness.DEFAULT_VOLUME
        args.limit_fps, args.verbose = args.fps, False
        spec = harness.ShardSpec(1, ["test_body_floor"], args.hc, 60)
        result, = harness.dispatch(args, "body-" + uuid.uuid4().hex[:10], [(spec, pbo, None, mod)],
                                   server_cfg=cfg, max_live=1)
        args.log.parent.mkdir(parents=True, exist_ok=True)
        args.log.write_text("".join(result.captured_lines))
        print(args.log, result.report.passed, result.report.failed, result.report.script_errors[:3])
        return int(not result.report.is_success())


if __name__ == "__main__":
    sys.exit(main())
