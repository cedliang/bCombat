"""Run isolated alarm-strides missions, at most -j at a time, and collect their rows as CSV.

python3 docs/research/probes/alarm_strides/run.py stride --case AWARE-control.ac.accb --window 200 --out tmp/as/x
Copied from the combat-alarm runner on claude/combat_handback (28bd50b).
"""
import argparse
import csv
import json
from pathlib import Path
import re
import sys
import tempfile
import uuid

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
sys.path.insert(0, str(ROOT / "tools"))
import run_tests as harness


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("probe", help="name of a probe_<name>.sqf in this directory")
    parser.add_argument("--case", default="open")
    parser.add_argument("--rotations", type=int, default=2)
    parser.add_argument("--first", type=int, default=1)
    parser.add_argument("--mode", default="excluded", choices=["excluded", "normal"])
    parser.add_argument("--window", type=float, default=16)
    parser.add_argument("--param", default="", help="free text passed to the probe")
    parser.add_argument("--hc", action="store_true")
    parser.add_argument("--fps", type=int, default=0,
                        help="frame rate limit with a client connected (an empty server runs at 30 whatever the limit)")
    parser.add_argument("-j", "--jobs", default="4")
    parser.add_argument("--timeout", type=int, default=240)
    parser.add_argument("--build", type=Path, default=ROOT / ".hemttout" / "build", help="built mod to run")
    parser.add_argument("--out", type=Path, required=True)
    args = parser.parse_args()
    args.image, args.volume, args.verbose = harness.DEFAULT_IMAGE, harness.DEFAULT_VOLUME, False
    if args.fps:
        args.hc = True
        script = harness.CONTAINER_LAUNCH_SCRIPT
        assert "-limitFPS=1000" in script
        harness.CONTAINER_LAUNCH_SCRIPT = script.replace("-limitFPS=1000", f"-limitFPS={args.fps}")
    # The harness sizes unpaired runs by the host alone. The machine is shared, so hold to -j.
    jobs = int(args.jobs)
    real = harness.Capacity

    class Capped(real):
        @property
        def live(self):
            return min(jobs, real.live.fget(self))
    harness.Capacity = Capped
    harness.check_docker_available()
    args.out.mkdir(parents=True, exist_ok=False)
    desc = (harness.MISSION_SRC_DIR / "description.ext").read_bytes()
    base = {p.name: p.read_bytes() for p in HERE.glob("*.sqf")}
    base["initServer.sqf"] = (HERE / "server.sqf").read_bytes()
    base["description.ext"] = desc.split(b"class Extended_InitPost_EventHandlers")[0]
    base["cba_settings.sqf"] = b""
    with tempfile.TemporaryDirectory(prefix="bcombat-alarm-strides-") as temp:
        root = Path(temp)
        mod = root / "mod"
        import shutil
        shutil.copytree(args.build, mod)
        work, keys = [], []
        for case in args.case.split(","):
            for rotation in range(args.first, args.first + args.rotations):
                files = dict(base)
                files["params.sqf"] = json.dumps(
                    [args.probe, args.mode, case, args.window, rotation, args.param, args.hc]).encode()
                pbo = root / f"probe{len(work)}.VR.pbo"
                harness.pack_pbo(harness.MISSION_SRC_DIR, pbo, overrides=files)
                work.append((harness.ShardSpec(len(work) + 1, ["test_probe"], args.hc, 0), pbo, None, mod))
                keys.append((case, rotation))
        results = harness.dispatch(args, uuid.uuid4().hex[:8], work)
    rows, bad = [], 0
    for (case, rotation), result in zip(keys, results):
        text = "".join(result.captured_lines)
        (args.out / f"{case}-{rotation}.rpt").write_text(text)
        report = harness.merge_reports([result], expected_tests=["test_probe"])
        if not report.is_success():
            bad += 1
            print(f"INVALID {case}-{rotation}: {report.script_errors[:4]} {report.failed}")
            continue
        for line in re.findall(r"\[ROW\] (.*)", text):
            rows.append({"case": case, "rotation": rotation, **dict(json.JSONDecoder().raw_decode(line)[0])})
    if rows:
        names = list(dict.fromkeys(k for r in rows for k in r))
        with open(args.out / "rows.csv", "w", newline="") as f:
            writer = csv.DictWriter(f, names)
            writer.writeheader()
            writer.writerows(rows)
    print(f"{len(rows)} rows, {bad} invalid missions, {args.out}")
    return int(bad > 0)


if __name__ == "__main__":
    sys.exit(main())
