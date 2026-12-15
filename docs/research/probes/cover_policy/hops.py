"""Diagnose the unscheduled first hop on fresh copies of the registered movement tests."""
import argparse
import json
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory

from audit import HERE, check, runner
from play import identity
from rebuild import export
from run import PINS

OBSERVER = r'''
	CP_checkedStart = bcombat_fnc_hop_start;
	bcombat_fnc_hop_start = {
		private _answer = _this call CP_checkedStart;
		if (!canSuspend && { (_this param [5, []]) isNotEqualTo [] }) then {
			_this params ["_actor", "_plan"];
			if (!isNil { _actor getVariable "BCT_routePair" } && { isNil { _actor getVariable "CP_answer" } }) then {
				_actor setVariable ["CP_answer", [_answer get "result", "start" in _answer,
					time - (_plan get "at"), (getPosASL _actor) distance2D (_plan get "from"),
					diag_deltaTime, diag_frameNo, _plan get "from", getPosASL _actor]];
			};
		};
		_answer
	};
'''
LOG = r'''
		if (_case in ["hop","hopClear","opening","openingClear","fallback","cross"]) then {
			diag_log format ["[BCOMBAT_TEST] INFO unscheduled start %1", [clientOwner, _case,
				_u getVariable ["CP_answer", []], _issue, _stride, _u getVariable ["BCT_boundary", []]]];
		};
'''


def prepare(tmp, label):
    sha = PINS[label]
    export(sha, tmp)
    runner.run_hemtt_build(tmp)
    hashes = identity(tmp / ".hemttout/build")
    check(hashes == json.loads((HERE / "pins.json").read_text())["builds"][label], label, hashes)
    mission = tmp / "tools/test_harness/bcombat_test.VR"
    helper = mission / "tests/cover_waypoint_helpers.sqf"
    source = helper.read_text()
    for marker, new in (
        ("BCT_routeObserve = {", OBSERVER),
        ("BCT_routeRestore = {", "\n\tbcombat_fnc_hop_start = CP_checkedStart;\n\tCP_checkedStart = nil;"),
        ('private _method = _issue param [0, "none"];', LOG),
    ):
        check(source.count(marker) == 1, label, marker)
        source = source.replace(marker, marker + new)
    helper.write_text(source)
    print(json.dumps(dict(build=label, revision=sha, mod=hashes[0], pbo=hashes[1],
                          mission=runner.artifacts.tree_digest(mission),
                          config=runner.artifacts.file_digest(mission.parent / "server.cfg"))), flush=True)


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("arm", choices=list(PINS))
    ap.add_argument("--repeat", type=int, default=10)
    mode = ap.add_mutually_exclusive_group(required=True)
    mode.add_argument("--log", type=Path)
    mode.add_argument("--prepare", action="store_true")
    args = ap.parse_args()
    with TemporaryDirectory() as td:
        root = Path(td) / "source"
        prepare(root, args.arm)
        if args.log:
            check(not args.log.exists(), args.log)
            cmd = [sys.executable, "-B", "tools/run_tests.py", "--no-build", "--hc", "-j", "2",
                   "--repeat", str(args.repeat), "--timeout", "500", "--save-log", str(args.log.resolve()),
                   "-k", "test_cover_launch_waypoints,test_hc_cover_launch"]
            print(cmd, flush=True)
            raise SystemExit(subprocess.run(cmd, cwd=root).returncode)
