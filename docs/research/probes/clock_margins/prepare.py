#!/usr/bin/env python3
"""Put the clock-margin probes into a disposable runner checkout and give it the mod of one revision.

usage: prepare.py CHECKOUT ADDONS_REV

CHECKOUT is a detached worktree at 7f4778e or later, which has --idle-fps and --limit-fps. Its addons/ becomes that of
ADDONS_REV. Never run it on a checkout you want to keep. Then, from CHECKOUT:
    python3 tools/run_tests.py --idle-fps 60 -j 1 -k test_cm_callbacks --timeout 600 --save-log out.rpt
"""
import subprocess
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
PROBES = ("clock", "callbacks", "routes")


def main() -> None:
    checkout, rev = Path(sys.argv[1]).resolve(), sys.argv[2]
    if (checkout / ".git").is_dir():
        sys.exit("refusing: that is a main checkout, not a disposable worktree")
    subprocess.run(["git", "checkout", rev, "--", "addons"], cwd=checkout, check=True)
    mission = checkout / "tools/test_harness/bcombat_test.VR"
    (mission / "probes").mkdir(exist_ok=True)
    for name in ("common", *PROBES):
        (mission / "probes" / f"{name}.sqf").write_text((HERE / f"{name}.sqf").read_text())
    for name in PROBES:
        (mission / "tests" / f"test_cm_{name}.sqf").write_text((HERE / "run_probe.sqf").read_text())
    init = mission / "initServer.sqf"
    text = init.read_text()
    for name in PROBES:
        entry = f'\t["test_cm_{name}", "tests\\test_cm_{name}.sqf"],\n'
        if entry not in text:
            text = text.replace("private _tests = [\n", "private _tests = [\n" + entry, 1)
    init.write_text(text)


main()
