"""Hand grenades and the wall in front of the thrower.

    python3 docs/research/probes/throw_at_wall/run.py lanes --out DIR [--ref HEAD]
    python3 docs/research/probes/throw_at_wall/run.py close --out DIR [--missions 4] [--ref HEAD]
    python3 docs/research/probes/throw_at_wall/run.py fights --out DIR --bench village_24v24_w,village_24v24_e [--missions 2] [--ref HEAD]

`lanes` throws over ten things from eight distances, kneeling, standing and prone, a mission for each stance (lanes.sqf). `close`
has eight fights a mission at the distance for grenades, among walls (close.sqf). `fights` has ordinary benchmark fights. Both
write every grenade down through observe.sqf. --ref names the build, a dot the files as they are.
Every server takes its turn in the host's queue. read.py reads the logs.
"""
import argparse
from pathlib import Path
import sys
import tempfile
import uuid

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[3] / "tools"))
import run_tests as harness  # noqa: E402

STANCES = ("kneel", "stand", "prone")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("what", choices=["lanes", "close", "fights"])
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--ref", default="HEAD")
    parser.add_argument("--bench", default="broken_ground_24v24_w,broken_ground_24v24_e,village_24v24_w,village_24v24_e", help="scenes of bench_teamfight")
    parser.add_argument("--missions", type=int, default=1)
    parser.add_argument("--fps", type=int, default=60)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=False)
    harness.check_docker_available()
    source = harness.MISSION_SRC_DIR
    with tempfile.TemporaryDirectory(prefix="bcombat-throw-") as temp:
        root = Path(temp)
        build = harness._prepare_ab_build("bcombat", args.ref, root, harness.ab_checkout(), no_build=False)
        cfg = harness.frame_server_config(harness.SERVER_CFG_PATH, args.fps, root)
        helpers = (source / "tests" / "helpers.sqf").read_bytes() + b"\n" + (HERE / "observe.sqf").read_bytes()
        if args.what == "lanes":
            tags = [(stance, "test_throwables", {"tests/test_throwables.sqf": f'TW_stance = "{stance}";\n'.encode() + (HERE / "lanes.sqf").read_bytes()})
                    for stance in STANCES]
        elif args.what == "close":
            tags = [(f"close-{n}", "test_throwables", {"tests/helpers.sqf": helpers, "tests/test_throwables.sqf": f"TW_mission = {n};\n".encode() + (HERE / "close.sqf").read_bytes()})
                    for n in range(args.missions)]
        else:
            tags = [(f"{scene}-{n}", "bench_teamfight", {"tests/helpers.sqf": helpers, "bench_manifest.sqf": f'[["bench_teamfight", "{scene}"]]\n'.encode()})
                    for n in range(args.missions) for scene in args.bench.split(",")]
        work = []
        for i, (_, test, files) in enumerate(tags):
            pbo = root / str(i) / "probe.VR.pbo"
            harness.pack_pbo(source, pbo, overrides={**files, "test_manifest.sqf": harness.render_test_manifest([test])})
            work.append((harness.ShardSpec(i + 1, [test], False, 200.0), pbo, None, build.mod_dir))
        ns = argparse.Namespace(image=harness.DEFAULT_IMAGE, volume=harness.DEFAULT_VOLUME, verbose=False, timeout=1200, jobs="auto")
        results = harness.dispatch(ns, "throw-" + uuid.uuid4().hex[:8], work, server_cfg=cfg)
    bad = 0
    for (tag, test, _), result in zip(tags, results):
        (args.out / f"{tag}.rpt").write_text(f"build {build.revision}\n" + "".join(result.captured_lines))
        report = harness.merge_reports([result], expected_tests=[test])
        if not report.is_success():
            bad += 1
            print(f"{tag} FAILED: {report.script_errors[:3]} {report.failed}")
    print(f"{len(tags) - bad} of {len(tags)} missions ran, {sum(r.elapsed for r in results) / 3600:.2f} process hours, logs in {args.out}")
    return int(bad > 0)


if __name__ == "__main__":
    sys.exit(main())
