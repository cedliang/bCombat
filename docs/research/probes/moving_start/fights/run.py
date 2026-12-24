"""Shipped bCombat in ambushes, with every cover request followed frame by frame. One fresh mission a wave, normal speed.

    python3 docs/research/probes/moving_start/fights/run.py MISSIONS --kind cover|tall|open --range 80|200 --fps 30|60
        [--bearing 35] [--mood AWARE] [--first 0] [--jobs 2] [--extra FILE ...] --out DIR

Nine squads of six a mission, each ambushed by three of Arma's own soldiers 8 s into its walk. A low barrier (cover), a
wall that hides a standing man (tall) or nothing (open) 6 m from every soldier towards the ambush. fight.sqf describes
the scene and the records, read.py reads them. The bCombat build is that of --ref, unmodified. The run enters the shared
queue of the main checkout by itself when that exists.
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
    parser.add_argument("missions", type=int)
    parser.add_argument("--kind", choices=["cover", "tall", "open"], default="cover")
    parser.add_argument("--range", type=int, default=80)
    parser.add_argument("--fps", type=int, choices=[30, 60], default=60)
    parser.add_argument("--bearing", type=int, default=35, help="of the ambush from the squad's course")
    parser.add_argument("--mood", default="AWARE", choices=["AWARE", "SAFE"], help="behaviour of the squads before contact")
    parser.add_argument("--mode", default="YELLOW", choices=["YELLOW", "RED"])
    parser.add_argument("--window", type=int, default=60)
    parser.add_argument("--first", type=int, default=0)
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--ref", default=REF)
    parser.add_argument("--extra", type=Path, nargs="*", default=[], help="scripts to put in front of the scene, for example the dry run of a prototype")
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--queued", action="store_true", help=argparse.SUPPRESS)
    args = parser.parse_args()
    main_git = Path(harness._git("rev-parse", "--path-format=absolute", "--git-common-dir"))
    queue = main_git.parent / "tmp/overnight/arma_run.sh"
    if queue.is_file() and not args.queued:
        return subprocess.call([queue, "small", sys.executable, *sys.argv, "--queued"])

    args.out.mkdir(parents=True, exist_ok=True)
    harness.check_docker_available()
    run_id = "msf-" + uuid.uuid4().hex[:8]
    desc = (harness.MISSION_SRC_DIR / "description.ext").read_bytes().split(b"class Extended_InitPost_EventHandlers")[0]
    with tempfile.TemporaryDirectory(prefix="moving-start-") as temp:
        root = Path(temp)
        built = harness._prepare_ab_build("bcombat", args.ref, root, harness.ab_checkout(), no_build=False)
        addon = root / "bct_arms"
        addon.mkdir()
        (addon / "config.cpp").write_bytes((HERE / "addon_config.cpp").read_bytes())
        harness.pack_pbo(addon, built.mod_dir / "addons" / "bct_arms.pbo", prefix="bct_arms")
        cfg = harness.frame_server_config(harness.SERVER_CFG_PATH, args.fps, root)
        fight = (HERE / "fight.sqf").read_bytes()
        for extra in reversed(args.extra):
            fight = extra.read_bytes() + b"\n" + fight
        tasks, metas = [], []
        for number in range(args.first, args.first + args.missions):
            files = {
                "initServer.sqf": (HERE / "server.sqf").read_bytes(),
                "ms_fight.sqf": fight,
                "ms_params.sqf": f'[{number}, ["{args.kind}", {args.range}, {args.window}, "{args.mode}", {args.bearing}, "{args.mood}"]]'.encode(),
                "cba_settings.sqf": b"",
                "description.ext": desc,
            }
            digest = hashlib.sha256(b"".join(k.encode() + b"\0" + v for k, v in sorted(files.items()))).hexdigest()
            pbo = root / f"m{number}" / "probe.VR.pbo"
            harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
            spec = harness.ShardSpec(number + 1, ["test_probe"], False, 60 + args.window * 1.2)
            tasks.append((spec, pbo, f"m{number}", built.mod_dir))
            metas.append(dict(run=run_id, mission=number, fps=args.fps, kind=args.kind, range=args.range, bearing=args.bearing, mood=args.mood,
                              mode=args.mode, window=args.window, extra=[p.name for p in args.extra], build=built.revision, mission_sha=digest,
                              checkout=harness._git("rev-parse", "HEAD")))
        ns = argparse.Namespace(image=harness.DEFAULT_IMAGE, volume=harness.DEFAULT_VOLUME, verbose=False, timeout=600, jobs=str(args.jobs))
        results = harness.dispatch(ns, run_id, tasks, server_cfg=cfg, max_live=args.jobs)
        bad = 0
        for (spec, *_), meta, result in zip(tasks, metas, results):
            report = harness.merge_reports([result], expected_tests=spec.tests)
            meta["ok"] = report.is_success() and report.passed == spec.tests
            name = f"{args.kind}{args.range}-{args.bearing}-{args.mood.lower()}-{args.fps}-{meta['mission']:03d}.rpt"
            (args.out / name).write_text(json.dumps(meta) + "\n" + "".join(result.captured_lines))
            if not meta["ok"]:
                bad += 1
                print(f"mission {meta['mission']} FAILED ({len(report.script_errors)} script errors)", report.script_errors[:4], report.failed)
    print(f"{run_id}: {len(tasks) - bad} of {len(tasks)} missions passed; logs in {args.out}")
    return int(bad > 0)


if __name__ == "__main__":
    sys.exit(main())
