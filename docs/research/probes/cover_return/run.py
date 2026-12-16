"""Run the opt-in comparison with a disposable copy of the stock VR mission."""
import argparse
import functools
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tarfile
import tempfile

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[3]
sys.path.insert(0, str(ROOT / "tools"))
import run_tests as runner

MERGED = "cfe279992dcd8304f523191efba15fa5abc588da"
PINS = {"release": "9ad144b48a22e056dc0c54e07a79a71dbecd2601",
        "parent": "7bde7bfdfd2d5e95b1862b217be6cb19ce0d8eed", "merged": MERGED}


def wire(mission):
    shutil.copytree(runner.MISSION_SRC_DIR, mission)
    init = mission / "initServer.sqf"
    before = "private _bench = [\n"
    source = init.read_text()
    if source.count(before) != 1:
        raise ValueError("unexpected benchmark registry")
    init.write_text(source.replace(before, before +
                    '\t["bench_return", "bench\\bench_return.sqf"],\n'))
    for name in ("bench_return.sqf", "return_watch.sqf"):
        shutil.copyfile(HERE / name, mission / "bench" / name)


def overlay(temp, variant):
    """Build an export, then supply it as an explicitly local --no-build snapshot."""
    archive = temp / "source.tar"
    subprocess.run(["git", "archive", "-o", archive, MERGED], check=True)
    src = temp / "source"
    with tarfile.open(archive) as tar:
        tar.extractall(src, filter="data")
    util = src / "addons/main/lib/utility.sqf"
    start = 'bcombat_fnc_cover_choose = {\n\tparams ["_s", "_options"];\n'
    original = util.read_text()
    if original.count(start) != 1:
        raise ValueError("unexpected entry to comparison")
    util.write_text(original.replace(start, start + (HERE / (variant + ".sqf")).read_text()))
    subprocess.run(["hemtt", "check"], cwd=src, check=True)
    runner.run_hemtt_build(src)
    runner.HEMTT_BUILD_DIR = src / ".hemttout/build"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for name in ("base", "head"):
        parser.add_argument(name, choices=[*PINS, "anchor"])
    parser.add_argument("scenarios", help="comma-separated scenario filter")
    parser.add_argument("--repeat", type=int, default=1)
    parser.add_argument("-j", type=int, default=1)
    args = parser.parse_args()
    os.chdir(ROOT)
    if runner._git("diff", "--name-only", MERGED, "--", "tools", "addons", ".hemtt") or \
            runner._git("status", "--porcelain", "-uall", "--", "tools", "addons", ".hemtt"):
        parser.error("runtime or harness drift from cfe2799")
    with tempfile.TemporaryDirectory() as tmp:
        temp = Path(tmp)
        mission = temp / "mission"
        wire(mission)
        runner.MISSION_SRC_DIR = mission
        runner.INIT_SERVER_PATH = mission / "initServer.sqf"
        runner.load_bench_scenarios = functools.partial(runner.load_bench_scenarios, mission_dir=mission)
        print("Mission", runner.artifacts.tree_digest(mission), flush=True)
        extra = []
        if "anchor" in (args.base, args.head):
            overlay(temp, "anchor")
            extra.append("--no-build")
        return runner.main(["ab", "--base", PINS.get(args.base, "."), "--head", PINS.get(args.head, "."),
                            "-k", "bench_return", "--scenario", args.scenarios,
                            "--repeat", str(args.repeat), "-j", str(args.j), *extra])


if __name__ == "__main__":
    sys.exit(main())
