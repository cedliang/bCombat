"""The fire-effect study's case F1 again, with a record of every round its riflemen fire.

    python3 docs/research/probes/skill_hit_curve/fire_shots.py ARM --log PATH [--ref REV] [--params SQF] [--what-if FILE]

ARM is `bcombat` or `native`. The scene, the passes, the launcher and the build are the study's own, read from its branch at
STUDY and unchanged. shots.sqf is appended to its common.sqf: it observes and gives no order. --what-if appends a file of
cases/ after it, which runs once before the first lane: an arm that switches something off or gives a schedule.
One server process. It queues itself (tools/arma_queue.py status).
"""
import argparse
from pathlib import Path
import runpy
import subprocess
import sys

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
STUDY = "4b7ddca"  # origin/claude/fire_effect
FOLDER = "docs/research/probes/fire_effect"


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("arm", choices=["bcombat", "native"])
    ap.add_argument("--log", type=Path, required=True)
    ap.add_argument("--ref", default="c1302e7", help="bCombat build, by default the study's")
    ap.add_argument("--params", help="SQF array instead of the study's F1 parameters")
    ap.add_argument("--what-if", type=Path)
    ap.add_argument("--timeout", default="1500")
    args = ap.parse_args()

    def show(name):
        return subprocess.run(["git", "show", f"{STUDY}:{FOLDER}/{name}"], cwd=ROOT, check=True, capture_output=True).stdout

    # The study's launcher finds its files beside itself and the harness three folders up, so its copy lies as deep.
    work = ROOT / "tmp/fe_study/docs/research/probes" / args.log.stem
    work.mkdir(parents=True, exist_ok=True)
    for name in ("batch.sqf", "calib.sqf", "common.sqf", "curve.sqf", "place.sqf", "server.sqf", "run.py"):
        (work / name).write_bytes(show(name))
    with open(work / "common.sqf", "ab") as f:
        f.write(b"\n" + (HERE / "shots.sqf").read_bytes() + b"\n" + (args.what_if.read_bytes() if args.what_if else b""))
    tools = work.parents[3] / "tools"
    if not tools.exists():
        tools.symlink_to(ROOT / "tools")
    params = args.params or show(f"cases/F1-{args.arm}.txt").decode().strip()
    sys.argv = [str(work / "run.py"), args.arm, "batch.sqf", "--case", "F1", "--params", params, "--ref", args.ref,
                "--timeout", args.timeout, "--log", str(args.log.resolve())]
    runpy.run_path(str(work / "run.py"), run_name="__main__")


if __name__ == "__main__":
    main()
