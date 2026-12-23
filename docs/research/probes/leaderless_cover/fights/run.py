"""First contact with the leaderless cover on and off, on disposable dedicated servers, a fresh mission for every wave.

    python3 docs/research/probes/leaderless_cover/fights/run.py MISSIONS --ref REV --out DIR
        [--range 80|200] [--mode YELLOW|RED] [--fps 30|60] [--value 1|2] [--window 40] [--jobs 8] [--first 0] [--safe-leader]

fight.sqf describes the scene and the arms. The bCombat build is that of --ref, unmodified. The runner follows that of the
first-contact arms (branch claude/contact_posture). Start it through the shared queue and read the logs with read.py.
"""
import argparse
import json
from pathlib import Path
import sys
import tempfile
import uuid

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[4] / "tools"))
import run_tests as harness  # noqa: E402

ARMS = ["R1", "L", "R2"]


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("missions", type=int)
    parser.add_argument("--range", type=int, default=80, choices=[80, 200])
    parser.add_argument("--mode", default="YELLOW", choices=["YELLOW", "RED"], help="combat mode of the squads")
    parser.add_argument("--fps", type=int, default=60, choices=[30, 60])
    parser.add_argument("--value", type=int, default=1, choices=[1, 2], help="bcombat_leaderless_cover for the soldiers of arm L")
    parser.add_argument("--window", type=float, default=40)
    parser.add_argument("--jobs", type=int, default=8)
    parser.add_argument("--first", type=int, default=0, help="number of the first mission, to extend an earlier run")
    parser.add_argument("--safe-leader", action="store_true", help="no leader can be hurt")
    parser.add_argument("--ref", required=True)
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    args.out.mkdir(parents=True)
    harness.check_docker_available()

    # dispatch() starts as many servers as the host holds. The queue ticket allows --jobs.
    capacity = harness.Capacity

    class Limited(capacity):
        live = property(lambda self: min(args.jobs, capacity.live.fget(self)))

    harness.Capacity = Limited
    run_id = "llf-" + uuid.uuid4().hex[:8]
    desc = (harness.MISSION_SRC_DIR / "description.ext").read_bytes().split(b"class Extended_InitPost_EventHandlers")[0]
    with tempfile.TemporaryDirectory(prefix="bcombat-llf-") as temp:
        root = Path(temp)
        built = harness._prepare_ab_build("bcombat", args.ref, root, harness.ab_checkout(), no_build=False)
        addon = root / "bct_arms"
        addon.mkdir()
        (addon / "config.cpp").write_bytes((HERE / "addon_config.cpp").read_bytes())
        harness.pack_pbo(addon, built.mod_dir / "addons" / "bct_arms.pbo", prefix="bct_arms")
        cfg = root / "server.cfg"
        cfg.write_text(harness.SERVER_CFG_PATH.read_text() + (f"\nidleFPSLimit = {args.fps};\n" if args.fps != 30 else ""))
        tasks, metas = [], []
        for index in range(args.missions):
            number = args.first + index
            quoted = ", ".join(f'"{arm}"' for arm in ARMS)
            files = {
                "initServer.sqf": (HERE / "server.sqf").read_bytes(),
                "llf_fight.sqf": (HERE / "fight.sqf").read_bytes(),
                "llf_params.sqf": f'[{number}, {args.range}, "{args.mode}", {args.window}, [{quoted}], {args.value}, {str(args.safe_leader).lower()}]'.encode(),
                # Shipped defaults: the test mission's own settings file forces a 0.2 s burst.
                "cba_settings.sqf": b"",
                "description.ext": desc,
            }
            pbo = root / f"m{number}" / "probe.VR.pbo"
            harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
            tasks.append((harness.ShardSpec(index + 1, ["test_probe"], False, 60 + args.window), pbo, f"m{number}", built.mod_dir))
            metas.append(dict(run=run_id, mission=number, fps=args.fps, range=args.range, mode=args.mode, value=args.value, safe_leader=args.safe_leader, window=args.window, build=built.revision))
        ns = argparse.Namespace(image=harness.DEFAULT_IMAGE, volume=harness.DEFAULT_VOLUME, verbose=False, timeout=600, jobs=str(args.jobs))
        results = harness.dispatch(ns, run_id, tasks, server_cfg=cfg)
        bad = 0
        for (spec, *_), meta, result in zip(tasks, metas, results):
            report = harness.merge_reports([result], expected_tests=spec.tests)
            meta["ok"] = report.is_success() and report.passed == spec.tests and not report.skipped
            (args.out / f"m{meta['mission']:03d}.rpt").write_text(json.dumps(meta) + "\n" + "".join(result.captured_lines))
            if not meta["ok"]:
                bad += 1
                print(f"mission {meta['mission']} FAILED ({len(report.script_errors)} script errors)")
                print(report)
    print(f"{run_id}: {len(tasks) - bad} of {len(tasks)} missions passed")
    return int(bad > 0)


if __name__ == "__main__":
    sys.exit(main())
