"""One scene of the step-and-corner study on the VR map, each mission fresh.

    python3 docs/research/probes/step_and_corner/run.py SCENE MISSIONS --fps 30|60 [--speed 2] [--plain]
        [--client idle|owner] [--sqm] [--set "A=1;B=2;"] [--first 0] [--jobs N] --out DIR

SCENE is a script of this directory, run on the server. --client idle connects a Headless Client that owns nothing: its
unit stands at (1000, 1000), so soldiers near it are near a client. --client owner runs the scene on that client, which
then owns the soldiers while the server sees them from outside. --sqm loads the mission file of the mission to watch. --plain leaves out bCombat and CBA. --speed 2 runs the mission at twice the speed
(the scene keeps its own clock check, see server.sqf). --set is put in front of the scene. bCombat is the build of --ref,
unmodified: what the prototype changes lies in the scene's own scripts. Every server takes its turn in the host's queue
through the harness, and with no --jobs as many missions run side by side as the queue has room for.
"""
import argparse
import hashlib
import json
from pathlib import Path
import sys
import tempfile
import uuid

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[3] / "tools"))
import run_tests as harness  # noqa: E402

# master when the study began: v1.29.1 and the COMBAT hand-back.
REF = "27917665b5ebad375fa3ce8d4788c7adfb07c3bb"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("scene")
    parser.add_argument("missions", type=int)
    parser.add_argument("--fps", type=int, choices=[30, 60], required=True)
    parser.add_argument("--speed", type=int, choices=[1, 2], default=1)
    parser.add_argument("--plain", action="store_true")
    parser.add_argument("--client", choices=["idle", "owner"])
    parser.add_argument("--set", default="")
    parser.add_argument("--first", type=int, default=0)
    parser.add_argument("--of", type=int, default=0, help="missions the panel is spread over, when this call runs only some")
    parser.add_argument("--jobs", default="auto")
    parser.add_argument("--timeout", type=int, default=900)
    parser.add_argument("--sqm", action="store_true", help="with the mission file of the mission to watch in place of the harness's")
    parser.add_argument("--ref", default=REF)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    scene = HERE / args.scene
    if not scene.is_file():
        parser.error(f"no scene {scene}")
    if args.sqm and args.client:
        parser.error("the mission to watch has no slot for a client")
    if args.speed == 2 and args.client:
        parser.error("twice the speed is for a server without a client")
    hc, owner = bool(args.client), args.client == "owner"
    args.out.mkdir(parents=True, exist_ok=True)
    harness.check_docker_available()
    run_id = "sc-" + uuid.uuid4().hex[:8]
    desc = (harness.MISSION_SRC_DIR / "description.ext").read_bytes().split(b"class Extended_InitPost_EventHandlers")[0]
    with tempfile.TemporaryDirectory(prefix="step-corner-") as temp:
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
        # The scenes of this directory, and the prototype, which lives in the folder of the mission to watch.
        sources = [p for p in sorted(HERE.glob("*.sqf")) if p.name != "server.sqf"] + sorted((HERE / "StepAndCorner.VR").glob("*.sqf"))
        scripts = {f"sc_{p.name}": p.read_bytes() for p in sources}
        tasks, metas = [], []
        for number in range(args.first, args.first + args.missions):
            options = (f"SC_mission={number};SC_mod={str(not args.plain).lower()};SC_hc={str(owner).lower()};SC_client={str(hc).lower()};SC_fps={args.fps};"
                       f"SC_speed={args.speed};SC_missions={args.of or args.missions};SC_scene=\"sc_{scene.name}\";{args.set}")
            files = dict(scripts)
            files.update({
                "initServer.sqf": (HERE / "server.sqf").read_bytes(),
                "sc_options.sqf": options.encode(),
                "cba_settings.sqf": b"",
                "description.ext": desc,
            })
            if args.sqm:
                files["mission.sqm"] = (HERE / "StepAndCorner.VR" / "mission.sqm").read_bytes()
            digest = hashlib.sha256(b"".join(k.encode() + b"\0" + v for k, v in sorted(files.items()))).hexdigest()
            pbo = root / f"m{number}" / "probe.VR.pbo"
            harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
            spec = harness.ShardSpec(number + 1, ["test_probe"], hc, 240)
            tasks.append((spec, pbo, f"m{number}", mod))
            metas.append(dict(run=run_id, scene=scene.stem, mission=number, fps=args.fps, speed=args.speed, plain=args.plain, client=args.client,
                              set=args.set, build=build, mission_sha=digest, checkout=harness._git("rev-parse", "HEAD")))
        ns = argparse.Namespace(image=harness.DEFAULT_IMAGE, volume=harness.DEFAULT_VOLUME, verbose=False, timeout=args.timeout,
                                jobs=args.jobs)
        if args.speed == 2:
            # Tells the queue that this run is fast: while it is up, servers start only on a calm machine.
            ns.clock = {"time_scale": 2, "server_fps": args.fps, "idle_client": False}
        limit = None if args.jobs == "auto" else int(args.jobs)
        results = harness.dispatch(ns, run_id, tasks, server_cfg=cfg, max_live=limit)
        bad = 0
        for (spec, *_), meta, result in zip(tasks, metas, results):
            report = harness.merge_reports([result], expected_tests=spec.tests)
            meta["ok"] = report.is_success() and report.passed == spec.tests
            meta["seconds"] = round(result.elapsed, 1)
            meta["cpu_seconds"] = result.cpu_seconds
            kind = ("plain" if args.plain else "mod") + (f"-{args.client}" if args.client else "") + f"-{args.fps}" + ("-x2" if args.speed == 2 else "")
            name = f"{scene.stem}-{kind}-{meta['mission']:03d}.rpt"
            (args.out / name).write_text(json.dumps(meta) + "\n" + "".join(result.captured_lines))
            if not meta["ok"]:
                bad += 1
                print(f"mission {meta['mission']} FAILED ({len(report.script_errors)} script errors)", report.script_errors[:4], report.failed)
    spent = sum(m["seconds"] for m in metas)
    print(f"{run_id}: {len(tasks) - bad} of {len(tasks)} missions passed, {spent / 3600:.2f} process hours; logs in {args.out}")
    return int(bad > 0)


if __name__ == "__main__":
    sys.exit(main())
