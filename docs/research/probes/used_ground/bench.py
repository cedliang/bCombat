"""A benchmark's scenes chained in one mission against each scene in a fresh mission: same build, same moment, shipped settings.

    python3 docs/research/probes/used_ground/bench.py BENCH [BENCH ...] [--repeat 4] [--jobs 8] [--arms chained,fresh] [--build REV]

A repeat is one mission with every scene of the benchmark in registration order, as `ab` runs them, and one mission for each scene.
The first scene of a chained mission has seen no fight and is the control. Arm `reset` is `chained` with reset.sqf between scenes.
Arm `late` is `fresh` after 60 s in which nothing happens (`late20` after 20 s), for what comes from a mission's age and not from an earlier scene.
routes.sqf is added to every mission and only reads. It queues itself (tools/arma_queue.py status). Read the logs with read_bench.py.
"""
import argparse
import json
from pathlib import Path
import random
import sys
import tempfile
import uuid

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[3] / "tools"))
import run_tests as harness  # noqa: E402


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("benches", nargs="+")
    parser.add_argument("--repeat", type=int, default=4)
    parser.add_argument("--first", type=int, default=0)
    parser.add_argument("--jobs", type=int, default=8)
    parser.add_argument("--arms", default="chained,fresh")
    parser.add_argument("--build", default="956b3c3")
    parser.add_argument("--scenes", default="", help="comma-separated names, all by default")
    parser.add_argument("--name", default="")
    args = parser.parse_args()
    run_id = f"ugb-{args.name + '-' if args.name else ''}{uuid.uuid4().hex[:8]}"
    out = harness.TEST_OUT_DIR / "used_ground" / run_id
    out.mkdir(parents=True)
    harness.check_docker_available()
    source = harness.MISSION_SRC_DIR
    scenes = harness.load_bench_scenarios(args.benches, source)
    scenes = [s for s in scenes if not args.scenes or s.name in args.scenes.split(",")]
    reset = HERE / "reset.sqf"
    tail = (HERE / "routes.sqf").read_text() + (reset.read_text() if reset.exists() else "")
    with tempfile.TemporaryDirectory(prefix="bcombat-ugb-") as temp:
        root = Path(temp)
        checkout = harness.ab_checkout()
        build = harness._prepare_ab_build("mod", args.build, root, checkout, no_build=False)
        jobs = []
        for rep in range(args.first, args.first + args.repeat):
            for bench in args.benches:
                own = [s for s in scenes if s.bench == bench]
                for arm in args.arms.split(","):
                    jobs += [(rep, arm, [s]) for s in own] if (arm == "fresh" or arm.startswith("late")) else [(rep, arm, own)]
        random.Random(run_id).shuffle(jobs)
        jobs.sort(key=lambda job: job[0])
        tasks, metas = [], []
        for rep, arm, own in jobs:
            tag = f"r{rep:02d}-{arm}-{own[0].bench[6:]}" + (f"-{own[0].name}" if (arm == "fresh" or arm.startswith("late")) else "")
            pbo = root / tag / "ugb.VR.pbo"
            late = int(arm[4:] or 60) if arm.startswith("late") else 0
            harness.pack_pbo(source, pbo, overrides={
                "bench/helpers.sqf": (source / "bench/helpers.sqf").read_bytes() + f"\nUG_reset = {str(arm == 'reset').lower()};\nUG_late = {late};\n".encode() + tail.encode(),
                "cba_settings.sqf": b"",
                "bench_manifest.sqf": json.dumps([[s.bench, s.name] for s in own]).encode(),
                "test_manifest.sqf": harness.render_test_manifest([own[0].bench]),
            })
            seconds = sum(s.seconds for s in own) + late
            # The same weight for every server keeps the shuffled order.
            tasks.append((harness.ShardSpec(len(tasks) + 1, [own[0].bench], False, 100.0), pbo, tag, build.mod_dir))
            metas.append(dict(run=run_id, rep=rep, arm=arm, scenes=[s.key for s in own], trials=[s.trials for s in own], seconds=seconds,
                              build=args.build, checkout=checkout["revision"], dirty=checkout["dirty"], tag=tag))
        limit = max(m["seconds"] for m in metas) * 2 + 240
        ns = argparse.Namespace(image=harness.DEFAULT_IMAGE, volume=harness.DEFAULT_VOLUME, verbose=False, timeout=limit, jobs=str(args.jobs))
        bad = 0
        for meta, result in zip(metas, harness.dispatch(ns, run_id, tasks, max_live=args.jobs)):
            rows = harness.parse_bench_rows(result.captured_lines)
            meta.update(ok=result.report.is_success() and len(rows) == sum(meta["trials"]), started=result.started_utc, finished=result.finished_utc)
            (out / f"{meta['tag']}.rpt").write_text(json.dumps(meta) + "\n" + "".join(result.captured_lines))
            if not meta["ok"]:
                bad += 1
                print(f"{meta['tag']} FAILED: {len(rows)} of {sum(meta['trials'])} rows, {result.report.failed}, {result.report.script_errors[:3]}")
    print(f"{run_id}: {len(tasks) - bad} of {len(tasks)} missions passed, logs in {out.relative_to(harness.REPO_ROOT)}")
    return int(bad > 0)


if __name__ == "__main__":
    sys.exit(main())
