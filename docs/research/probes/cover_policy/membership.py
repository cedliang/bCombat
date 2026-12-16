"""Run a fresh VR group-event probe from the pinned baseline in a temporary checkout."""
import argparse
import json
from pathlib import Path
import shutil
import subprocess
import sys
from tempfile import TemporaryDirectory

from audit import HERE, check, runner
from play import identity
from rebuild import export
from run import PINS


def prepare(root):
    export(PINS["B"], root)
    runner.run_hemtt_build(root)
    hashes = identity(root / ".hemttout/build")
    check(hashes == json.loads((HERE / "pins.json").read_text())["builds"]["B"], "baseline changed")
    mission = root / "tools/test_harness/bcombat_test.VR"
    init = mission / "initServer.sqf"
    marker = 'private _tests = [\n'
    source = init.read_text()
    check(source.count(marker) == 1, "registry")
    init.write_text(source.replace(marker, marker + '\t["test_unit_left", "tests\\test_unit_left.sqf"],\n'))
    shutil.copyfile(HERE / "unit_left.sqf", mission / "tests/test_unit_left.sqf")
    print(json.dumps(dict(build="B", revision=PINS["B"], mod=hashes[0], pbo=hashes[1],
                          mission=runner.artifacts.tree_digest(mission),
                          config=runner.artifacts.file_digest(mission.parent / "server.cfg"))), flush=True)


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    mode = ap.add_mutually_exclusive_group(required=True)
    mode.add_argument("--log", type=Path)
    mode.add_argument("--prepare", action="store_true")
    args = ap.parse_args()
    with TemporaryDirectory() as tmp:
        root = Path(tmp) / "source"
        prepare(root)
        if args.log:
            check(not args.log.exists(), args.log)
            cmd = [sys.executable, "-B", "tools/run_tests.py", "--no-build", "-j", "1", "-k", "test_unit_left",
                   "--repeat", "4", "--save-log", str(args.log.resolve())]
            print(cmd, flush=True)
            raise SystemExit(subprocess.run(cmd, cwd=root).returncode)
