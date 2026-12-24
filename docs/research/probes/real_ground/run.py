"""One script of this study on a real map, one mission with one server.

    python3 docs/research/probes/real_ground/run.py scout.sqf --out DIR
    python3 docs/research/probes/real_ground/run.py survey.sqf --place 0 --place 1 --out DIR [--ref REV] [--world Altis] [--set "RG_spots=20;"]

Each --place is a mission of its own (its number is RG_place in the script). bCombat is the build of --ref, unmodified. The corner is
recognised by the prototype of the step-and-corner study, loaded from where it lies. Every server takes its turn in the host's queue.
"""
import argparse
import json
import sys
import tempfile
import uuid
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[3] / "tools"))
import run_tests as harness  # noqa: E402

REF = "9b2ac597"
CORNER = HERE.parent / "step_and_corner" / "StepAndCorner.VR"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("script")
    parser.add_argument("--place", type=int, action="append")
    parser.add_argument("--world", default="Altis")
    parser.add_argument("--set", default="")
    parser.add_argument("--timeout", type=int, default=1200)
    parser.add_argument("--ref", default=REF)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    script = HERE / args.script
    if not script.is_file():
        parser.error(f"no script {script}")
    args.out.mkdir(parents=True, exist_ok=True)
    harness.check_docker_available()
    world = harness.validate_world_name(args.world)
    run_id = "rg-" + uuid.uuid4().hex[:8]
    desc = (harness.MISSION_SRC_DIR / "description.ext").read_bytes().split(b"class Extended_InitPost_EventHandlers")[0]
    with tempfile.TemporaryDirectory(prefix="real-ground-") as temp:
        root = Path(temp)
        built = harness._prepare_ab_build("bcombat", args.ref, root, harness.ab_checkout(), no_build=False)
        cfg = harness.frame_server_config(harness.SERVER_CFG_PATH, 60, root)
        if world.lower() != "vr":
            text = cfg.read_bytes()
            assert text.count(b"bcombat_test.VR") == 1
            cfg.write_bytes(text.replace(b"bcombat_test.VR", f"bcombat_test.{world}".encode()))
        tasks, metas = [], []
        for number, place in enumerate(args.place or [0], 1):
            files = {"initServer.sqf": (HERE / "server.sqf").read_bytes(), "rg_options.sqf": f"RG_place={place};{args.set}".encode(),
                     "rg_script.sqf": script.read_bytes(), "sc_tool.sqf": (CORNER / "tool.sqf").read_bytes(),
                     "sc_corner.sqf": (CORNER / "corner.sqf").read_bytes(), "cba_settings.sqf": b"", "description.ext": desc}
            if world.lower() != "vr":
                files["mission.sqm"] = (harness.HARNESS_DIR / "worlds" / world / "mission.sqm").read_bytes()
            pbo = root / f"m{number}" / f"probe.{world}.pbo"
            harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
            tasks.append((harness.ShardSpec(number, ["test_probe"], False, 300), pbo, f"m{number}", built.mod_dir))
            metas.append({"script": script.stem, "place": place, "world": world, "set": args.set, "build": built.revision})
        ns = argparse.Namespace(image=harness.DEFAULT_IMAGE, volume=harness.DEFAULT_VOLUME, verbose=False, timeout=args.timeout, jobs="auto")
        results = harness.dispatch(ns, run_id, tasks, server_cfg=cfg, world=world)
    bad = 0
    for (spec, *_), meta, result in zip(tasks, metas, results):
        report = harness.merge_reports([result], expected_tests=spec.tests)
        meta["ok"], meta["seconds"] = report.is_success() and report.passed == spec.tests, round(result.elapsed, 1)
        (args.out / f"{script.stem}-{world.lower()}-{meta['place']}.rpt").write_text(json.dumps(meta) + "\n" + "".join(result.captured_lines))
        if not meta["ok"]:
            bad += 1
            print(f"place {meta['place']} FAILED", report.script_errors[:4], report.failed)
    print(f"{run_id}: {len(tasks) - bad} of {len(tasks)} missions passed, {sum(m['seconds'] for m in metas) / 3600:.2f} server hours")
    return int(bad > 0)


if __name__ == "__main__":
    sys.exit(main())
