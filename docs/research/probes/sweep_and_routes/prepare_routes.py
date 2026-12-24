"""Put the route probe into a disposable checkout and give it the mod of one revision: prepare_routes.py CHECKOUT ADDONS_REV [PROBE]

PROBE is routes (default), scheduled_ask, dead_leader, dead_walk or turn_load (server only). Give the revision as a hash: HEAD would be the checkout's own.
"""
import pathlib
import subprocess
import sys

here = pathlib.Path(__file__).resolve().parent
checkout, rev = pathlib.Path(sys.argv[1]).resolve(), sys.argv[2]
probe = sys.argv[3] if len(sys.argv) > 3 else "routes"
if (checkout / ".git").is_dir():
    sys.exit("refusing: that is a main checkout, not a disposable worktree")
subprocess.run(["git", "checkout", rev, "--", "addons"], cwd=checkout, check=True)
mission = checkout / "tools/test_harness/bcombat_test.VR"
(mission / "probes").mkdir(exist_ok=True)
for name in ("common", probe):
    (mission / "probes" / f"{name}.sqf").write_text((here / f"{name}.sqf").read_text())
(mission / "tests/test_cm_routes.sqf").write_text((here / "run_probe.sqf").read_text().replace("PROBE", probe))
init = mission / "initServer.sqf"
text = init.read_text()
entry = '\t["test_cm_routes", "tests\\test_cm_routes.sqf"],\n'
if entry not in text:
    init.write_text(text.replace("private _tests = [\n", "private _tests = [\n" + entry, 1))
