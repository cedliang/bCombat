"""One probe scene of this study, one fresh mission each, on the VR map or on a real one.

    python3 docs/research/probes/holds_and_places/run.py SCRIPT MISSIONS [--world Altis] [--plain] [--hc] [--fps 60]
        [--set "A=1;B=2;"] [--first 0] [--timeout 600] --out DIR

SCRIPT runs on the server. --plain leaves out bCombat and CBA. --hc starts a Headless Client, which SCRIPT may hand
soldiers to. --set is put in front of the script; HP_mission is the number of the mission. bCombat is the build of
--ref, unmodified. place.sqf is loaded before every script. Every run takes its turn in the host's queue through the
harness, at normal speed.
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

REF = "27917665"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("script", type=Path)
    parser.add_argument("missions", type=int)
    parser.add_argument("--world", default="VR")
    parser.add_argument("--plain", action="store_true")
    parser.add_argument("--hc", action="store_true")
    parser.add_argument("--fps", type=int, default=60)
    parser.add_argument("--set", default="")
    parser.add_argument("--first", type=int, default=0)
    parser.add_argument("--timeout", type=int, default=600)
    parser.add_argument("--ref", default=REF)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)
    harness.check_docker_available()
    world = harness.validate_world_name(args.world)
    run_id = "hap-" + uuid.uuid4().hex[:8]
    desc = (harness.MISSION_SRC_DIR / "description.ext").read_bytes().split(b"class Extended_InitPost_EventHandlers")[0]
    with tempfile.TemporaryDirectory(prefix="holds-places-") as temp:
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
        if world.lower() != "vr":
            text = cfg.read_bytes()
            assert text.count(b"bcombat_test.VR") == 1
            cfg.write_bytes(text.replace(b"bcombat_test.VR", f"bcombat_test.{world}".encode()))
        tasks, metas = [], []
        for number in range(args.first, args.first + args.missions):
            options = f"HP_mission={number};HP_mod={str(not args.plain).lower()};HP_hc={str(args.hc).lower()};{args.set}"
            files = {
                "initServer.sqf": (HERE / "server.sqf").read_bytes(),
                "hp_options.sqf": options.encode(),
                "hp_place.sqf": (HERE / "place.sqf").read_bytes(),
                "hp_script.sqf": args.script.read_bytes(),
                "cba_settings.sqf": b"",
                "description.ext": desc,
            }
            if world.lower() != "vr":
                files["mission.sqm"] = (harness.HARNESS_DIR / "worlds" / world / "mission.sqm").read_bytes()
            digest = hashlib.sha256(b"".join(k.encode() + b"\0" + v for k, v in sorted(files.items()))).hexdigest()
            pbo = root / f"m{number}" / f"probe.{world}.pbo"
            harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
            spec = harness.ShardSpec(number + 1, ["test_probe"], args.hc, 240)
            tasks.append((spec, pbo, f"m{number}", mod))
            metas.append(dict(run=run_id, script=args.script.stem, mission=number, world=world, fps=args.fps,
                              plain=args.plain, hc=args.hc, set=args.set, build=build, mission_sha=digest,
                              checkout=harness._git("rev-parse", "HEAD")))
        ns = argparse.Namespace(image=harness.DEFAULT_IMAGE, volume=harness.DEFAULT_VOLUME, verbose=False, timeout=args.timeout, jobs="auto")
        results = harness.dispatch(ns, run_id, tasks, server_cfg=cfg, world=world)
        bad = 0
        for (spec, *_), meta, result in zip(tasks, metas, results):
            report = harness.merge_reports([result], expected_tests=spec.tests)
            meta["ok"] = report.is_success() and report.passed == spec.tests
            name = f"{args.script.stem}-{world.lower()}-{'plain' if args.plain else 'mod'}-{'hc' if args.hc else 'server'}-{meta['mission']:03d}.rpt"
            (args.out / name).write_text(json.dumps(meta) + "\n" + "".join(result.captured_lines))
            if not meta["ok"]:
                bad += 1
                print(f"mission {meta['mission']} FAILED ({len(report.script_errors)} script errors)", report.script_errors[:4], report.failed)
    print(f"{run_id}: {len(tasks) - bad} of {len(tasks)} missions passed; logs in {args.out}")
    return int(bad > 0)


if __name__ == "__main__":
    sys.exit(main())
