"""One controlled scene of the moving start on the VR map, at normal speed, one fresh mission each.

    python3 docs/research/probes/moving_start/start/run.py SCRIPT MISSIONS --fps 30|60 [--plain] [--hc] [--set "A=1;B=2;"]
        [--first 0] [--of 0] [--jobs 2] --out DIR

SCRIPT runs on the server, or with --hc on a Headless Client that owns the soldiers. --plain leaves out bCombat and CBA.
--set is put in front of the script. MS_mission is the number of the mission. bCombat is the build of --ref, unmodified:
what a prototype changes lies in SCRIPT. The run enters the shared queue of the main checkout by itself when that exists.
"""
import argparse
import hashlib
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import uuid

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[4] / "tools"))
import run_tests as harness  # noqa: E402

REF = "cd01b80c94d4d6f09b898494be99efbd07d8a0e3"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("script", type=Path)
    parser.add_argument("missions", type=int)
    parser.add_argument("--fps", type=int, choices=[30, 60], required=True)
    parser.add_argument("--plain", action="store_true")
    parser.add_argument("--hc", action="store_true")
    parser.add_argument("--set", default="")
    parser.add_argument("--first", type=int, default=0)
    parser.add_argument("--of", type=int, default=0, help="missions the panel is spread over, when this call runs only some of them")
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--timeout", type=int, default=900)
    parser.add_argument("--ref", default=REF)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--queued", action="store_true", help=argparse.SUPPRESS)
    args = parser.parse_args()
    main_git = Path(harness._git("rev-parse", "--path-format=absolute", "--git-common-dir"))
    queue = main_git.parent / "tmp/overnight/arma_run.sh"
    if queue.is_file() and not args.queued:
        return subprocess.call([queue, "small", sys.executable, *sys.argv, "--queued"])

    args.out.mkdir(parents=True, exist_ok=True)
    harness.check_docker_available()
    run_id = "mss-" + uuid.uuid4().hex[:8]
    desc = (harness.MISSION_SRC_DIR / "description.ext").read_bytes().split(b"class Extended_InitPost_EventHandlers")[0]
    with tempfile.TemporaryDirectory(prefix="moving-start-") as temp:
        root = Path(temp)
        if args.plain:
            mod, build = root / "empty", "none"
            mod.mkdir()
            token = 'MODS="workshop/450814997;mods/@bcombat"'
            assert harness.CONTAINER_LAUNCH_SCRIPT.count(token) == 1
            harness.CONTAINER_LAUNCH_SCRIPT = harness.CONTAINER_LAUNCH_SCRIPT.replace(token, 'MODS=""')
        else:
            built = harness._prepare_ab_build("bcombat", args.ref, root, harness.ab_checkout(), no_build=False)
            mod, build = built.mod_dir, built.revision
        cfg = harness.frame_server_config(harness.SERVER_CFG_PATH, args.fps, root)
        script = args.script.read_bytes()
        tasks, metas = [], []
        for number in range(args.first, args.first + args.missions):
            options = f"MS_mission={number};MS_mod={str(not args.plain).lower()};MS_hc={str(args.hc).lower()};MS_fps={args.fps};MS_missions={args.of or args.missions};{args.set}"
            files = {
                "initServer.sqf": (HERE / "server.sqf").read_bytes(),
                "ms_options.sqf": options.encode(),
                "ms_common.sqf": (HERE / "common.sqf").read_bytes(),
                "ms_script.sqf": script,
                "ms_arc.sqf": (HERE / "arc.sqf").read_bytes(),
                "ms_prototype.sqf": (HERE / "prototype.sqf").read_bytes(),
                "ms_plans.sqf": (HERE / "plans.sqf").read_bytes(),
                "cba_settings.sqf": b"",
                "description.ext": desc,
            }
            digest = hashlib.sha256(b"".join(k.encode() + b"\0" + v for k, v in sorted(files.items()))).hexdigest()
            pbo = root / f"m{number}" / "probe.VR.pbo"
            harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
            spec = harness.ShardSpec(number + 1, ["test_probe"], args.hc, 240)
            tasks.append((spec, pbo, f"m{number}", mod))
            metas.append(dict(run=run_id, script=args.script.stem, mission=number, fps=args.fps, plain=args.plain, hc=args.hc, set=args.set,
                              build=build, mission_sha=digest, checkout=harness._git("rev-parse", "HEAD")))
        ns = argparse.Namespace(image=harness.DEFAULT_IMAGE, volume=harness.DEFAULT_VOLUME, verbose=False, timeout=args.timeout, jobs=str(args.jobs))
        results = harness.dispatch(ns, run_id, tasks, server_cfg=cfg, max_live=args.jobs)
        bad = 0
        for (spec, *_), meta, result in zip(tasks, metas, results):
            report = harness.merge_reports([result], expected_tests=spec.tests)
            meta["ok"] = report.is_success() and report.passed == spec.tests
            name = f"{args.script.stem}-{'plain' if args.plain else 'mod'}-{'hc' if args.hc else 'server'}-{args.fps}-{meta['mission']:03d}.rpt"
            (args.out / name).write_text(json.dumps(meta) + "\n" + "".join(result.captured_lines))
            if not meta["ok"]:
                bad += 1
                print(f"mission {meta['mission']} FAILED ({len(report.script_errors)} script errors)", report.script_errors[:4], report.failed)
    print(f"{run_id}: {len(tasks) - bad} of {len(tasks)} missions passed; logs in {args.out}")
    return int(bad > 0)


if __name__ == "__main__":
    sys.exit(main())
