"""One positive control and its A/A on identically timed fixtures. See README.md."""
import argparse
from concurrent.futures import ThreadPoolExecutor
from dataclasses import replace
from pathlib import Path
import shutil
import tempfile

from run import config, h, overlay


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("mode", choices=["1x0", "1x50", "1x60", "1x50h", "2x0", "2x60", "4x60"])
    parser.add_argument("--pairs", type=int, default=3, help="fresh parent/candidate pairs")
    parser.add_argument("--noise", type=int, default=2, help="fresh parent/parent pairs")
    args = parser.parse_args()
    if args.pairs < 0 or args.noise < 0 or args.pairs + args.noise == 0:
        parser.error("specify at least one pair and nonnegative counts")
    hc = args.mode.endswith("h")
    speed, fps = map(int, args.mode.rstrip("h").split("x"))
    with tempfile.TemporaryDirectory() as temp:
        mission = shutil.copytree(h.MISSION_SRC_DIR, Path(temp) / "mission")
        for name, data in overlay(speed, hc).items():
            (mission / name).write_bytes(data)
        cfg = Path(temp) / "server.cfg"
        cfg.write_bytes(config(0 if hc else fps))
        if hc:
            # Omit the server override for the native connected default. The HC always uses stock args.
            script = h.CONTAINER_LAUNCH_SCRIPT
            if script.count("-limitFPS=1000") != 2:
                raise ValueError("recheck server launch arguments")
            h.CONTAINER_LAUNCH_SCRIPT = script.replace("-limitFPS=1000", "", 1)
            # The manifest has no client or launch fields. Bind this distinction to the mission digest.
            (mission / "server_cap.txt").write_text("connected default")
            dispatch = h.dispatch

            def connected(options, run_id, tasks, **kwargs):
                jobs = [(replace(spec, use_hc=True), *rest) for spec, *rest in tasks]
                return dispatch(options, run_id, jobs, **kwargs)

            h.dispatch = connected
        # Have cmd_ab fingerprint the exact inputs it will freeze, including the rate.
        h.MISSION_SRC_DIR = mission
        h.SERVER_CFG_PATH = cfg
        h.INIT_SERVER_PATH = mission / "initServer.sqf"

        def compare(head, repeats):
            return h.main(["ab", "--base", "72629aa", "--head", head, "-k", "bench_steady_travel",
                           "--scenario", "travel_ambush", "--repeat", str(repeats), "-j", str(2 * repeats)])

        with ThreadPoolExecutor(max_workers=2) as pool:
            jobs = [pool.submit(compare, head, count)
                    for head, count in [("72629aa", args.noise), ("6eb6de8", args.pairs)] if count]
            return max(job.result() for job in jobs)


if __name__ == "__main__":
    raise SystemExit(main())
