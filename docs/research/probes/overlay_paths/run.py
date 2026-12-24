"""Run probe.sqf: which moves raise PathCalculated on a soldier, and how far he keeps to the path. Or, with --tests, watch
what the developer overlay would draw while ordinary tests run (observe.sqf), each test in a mission of its own.

    python3 docs/research/probes/overlay_paths/run.py --out DIR [--arms none,mod] [--repeat 1]
    python3 docs/research/probes/overlay_paths/run.py --out DIR --tests test_long_strides,test_attack_cover

`none` is a server without any mod, `mod` the build in .hemttout/build. One fresh mission each, started through the run queue.
"""
import argparse
from pathlib import Path
import sys
import tempfile
import uuid

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[3] / "tools"))
import run_tests as harness  # noqa: E402


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--arms", default="none,mod")
    parser.add_argument("--tests", default="")
    parser.add_argument("--repeat", type=int, default=1)
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=False)
    harness.check_docker_available()
    # A mod folder without bCombat means a server without mods.
    mods = 'MODS="workshop/450814997;mods/@bcombat"'
    assert harness.CONTAINER_LAUNCH_SCRIPT.count(mods) == 1
    harness.CONTAINER_LAUNCH_SCRIPT = harness.CONTAINER_LAUNCH_SCRIPT.replace(
        mods, 'if [ -d mods/@bcombat/addons ]; then ' + mods + '; else MODS=""; fi')
    source = harness.MISSION_SRC_DIR
    files = {
        "initServer.sqf": (HERE / "server.sqf").read_bytes(),
        "probe.sqf": (HERE / "probe.sqf").read_bytes(),
        "cba_settings.sqf": b"",
        "description.ext": (source / "description.ext").read_bytes().split(b"class Extended_InitPost_EventHandlers")[0],
    }
    with tempfile.TemporaryDirectory(prefix="bcombat-paths-") as temp:
        root = Path(temp)
        (root / "empty").mkdir()
        pbo = root / "probe.VR.pbo"
        harness.pack_pbo(source, pbo, overrides=files)
        tests = [t for t in args.tests.split(",") if t]
        tags = [(arm, rep) for rep in range(args.repeat) for arm in args.arms.split(",")]
        work = [(harness.ShardSpec(i + 1, ["test_probe"], False, 75.0), pbo, None,
                 root / "empty" if arm == "none" else harness.REPO_ROOT / ".hemttout" / "build") for i, (arm, _) in enumerate(tags)]
        if tests:
            tags, work = [(t, rep) for rep in range(args.repeat) for t in tests], []
            helpers = (source / "tests" / "helpers.sqf").read_bytes() + (HERE / "observe.sqf").read_bytes()
            for i, (test, _) in enumerate(tags):
                pbo = root / f"{i}" / "probe.VR.pbo"
                harness.pack_pbo(source, pbo, overrides={"tests/helpers.sqf": helpers, "test_manifest.sqf": harness.render_test_manifest([test])})
                work.append((harness.ShardSpec(i + 1, [test], False, 75.0), pbo, None, harness.REPO_ROOT / ".hemttout" / "build"))
        ns = argparse.Namespace(image=harness.DEFAULT_IMAGE, volume=harness.DEFAULT_VOLUME, verbose=False, timeout=300, jobs="auto")
        results = harness.dispatch(ns, uuid.uuid4().hex[:8], work)
    bad = 0
    for (arm, rep), result in zip(tags, results):
        (args.out / f"{arm}-{rep}.rpt").write_text("".join(result.captured_lines))
        report = harness.merge_reports([result], expected_tests=[arm if tests else "test_probe"])
        if not report.is_success():
            bad += 1
            print(f"{arm}-{rep} FAILED: {report.script_errors[:3]} {report.failed}")
    print(f"{len(tags) - bad} of {len(tags)} missions ran, logs in {args.out}")
    return int(bad > 0)


if __name__ == "__main__":
    sys.exit(main())
