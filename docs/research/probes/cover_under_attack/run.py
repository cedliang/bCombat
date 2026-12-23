"""Cover moves under Arma's ATTACK in controlled lanes, on disposable dedicated servers.

    python3 docs/research/probes/cover_under_attack/run.py PLAN --missions N [--fps 30|60] [--jobs 2] [--ref REV] [--hops on|off] [--out DIR]

PLAN names a set of lanes in plans.json. Each mission runs the plan's lanes side by side, shifted by one place from mission to
mission so that no lane keeps its ground. lanes.sqf describes the fight and the options. Start it through the shared queue and
read the logs with read.py.
"""
import argparse
import json
from pathlib import Path
import sys
import tempfile
import uuid

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parents[3] / "tools"))
import run_tests as harness  # noqa: E402


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("plan")
    parser.add_argument("--missions", type=int, default=2)
    parser.add_argument("--first", type=int, default=0)
    parser.add_argument("--fps", default="30", help="one rate or several, separated by commas: missions take turns")
    parser.add_argument("--jobs", type=int, default=2)
    parser.add_argument("--ref", default="a5bbf36")
    parser.add_argument("--hops", choices=["on", "off"], default="off")
    parser.add_argument("--out", type=Path)
    args = parser.parse_args()
    lanes = json.loads((HERE / "plans.json").read_text())[args.plan]
    rates = [int(x) for x in args.fps.split(",")]
    run_id = "cua-" + uuid.uuid4().hex[:8]
    out = args.out or harness.TEST_OUT_DIR / "cover_under_attack" / f"{args.plan}-{run_id}"
    out.mkdir(parents=True, exist_ok=True)
    harness.check_docker_available()
    capacity = harness.Capacity

    class Limited(capacity):
        live = property(lambda self: min(args.jobs, capacity.live.fget(self)))

    harness.Capacity = Limited
    desc = (harness.MISSION_SRC_DIR / "description.ext").read_bytes().split(b"class Extended_InitPost_EventHandlers")[0]
    bad = 0
    with tempfile.TemporaryDirectory(prefix="bcombat-cua-") as temp:
        root = Path(temp)
        built = harness._prepare_ab_build("bcombat", args.ref, root, harness.ab_checkout(), no_build=False)
        for rate in sorted(set(rates)):
            cfg = root / f"server{rate}.cfg"
            cfg.write_text(harness.SERVER_CFG_PATH.read_text() + f"\nidleFPSLimit = {rate};\n")
            tasks, metas = [], []
            for i in range(args.missions):
                number = args.first + i
                if rates[i % len(rates)] != rate:
                    continue
                order = [lanes[(k + number) % len(lanes)] for k in range(len(lanes))]
                params = json.dumps([[[name, list(opt.items())] for name, opt in order],
                                     [["bcombat_allow_direct_hop", args.hops == "on"]]])
                files = {"initServer.sqf": (HERE / "server.sqf").read_bytes(), "cua_lanes.sqf": (HERE / "lanes.sqf").read_bytes(),
                         "cua_candidates.sqf": (HERE / "candidates.sqf").read_bytes(),
                         "cua_params.sqf": params.encode(), "cba_settings.sqf": b"", "description.ext": desc}
                pbo = root / f"m{number}" / "probe.VR.pbo"
                harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
                tasks.append((harness.ShardSpec(number + 1, ["test_probe"], False, 90.0), pbo, f"m{number}", built.mod_dir))
                metas.append(dict(run=run_id, plan=args.plan, mission=number, fps=rate, hops=args.hops, build=built.revision))
            ns = argparse.Namespace(image=harness.DEFAULT_IMAGE, volume=harness.DEFAULT_VOLUME, verbose=False, timeout=600, jobs=str(args.jobs))
            for (spec, *_), meta, result in zip(tasks, metas, harness.dispatch(ns, run_id, tasks, server_cfg=cfg)):
                report = harness.merge_reports([result], expected_tests=spec.tests)
                meta["ok"] = report.is_success() and report.passed == spec.tests and not report.skipped
                (out / f"m{meta['mission']:03d}.rpt").write_text(json.dumps(meta) + "\n" + "".join(result.captured_lines))
                if not meta["ok"]:
                    bad += 1
                    print(f"mission {meta['mission']} FAILED")
                    print(report)
                    print("".join(result.captured_lines[-8:]))
    print(f"{run_id}: {args.missions - bad} of {args.missions} missions passed; logs in {out}")
    return int(bad > 0)


if __name__ == "__main__":
    sys.exit(main())
