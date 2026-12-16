"""Run an additional ownership round trip on a freshly rebuilt experimental addon."""
import argparse
import json
from pathlib import Path
import shutil
from tempfile import TemporaryDirectory

from audit import check, HERE, runner
from rebuild import export
import run


def after_change(script, personal):
    """Instrument only the two extra missions. Preserve the earlier transfer bytes."""
    edits = {
        '["holding"] call _status;': (HERE / "anchor_transfer.sqf").read_text().replace(
            "CP_PERSONAL", "true" if personal else "false"),
        "if (local _holder) then { _lastPeer": "if (local _holder) then { _lastAnchor = call _changed; _lastPeer",
        '[_lastPeer,_hasPeer,"last local peer evidence"]': '''diag_log format ["[BCOMBAT_TEST] INFO last local anchor %1", _lastAnchor];
[_lastAnchor,"observed assignment still active at transfer"] call BCT_assertTrue;
[_lastPeer,false,"the original peer was withdrawn"]''',
        '|| { ([_x,"routePeer",[]]': '''|| { ([_x,"anchorMove",grpNull] call bcombat_fnc_cover_field) != grpNull }
			|| { ([_x,"routePeer",[]]''',
        '&& { ([_x,"routePeer",[]]': '''&& { ([_x,"anchorMove",grpNull] call bcombat_fnc_cover_field) == grpNull }
				&& { ([_x,"routePeer",[]]''',
        '[[_pairs],{\n\tparams ["_teams"];': '''[[_pairs,_goals,_personalOrder],{
	params ["_teams","_prior","_split"];''',
        '{ _target pushBack [getPosATL _x,_point]; } forEach _x;': '''private _pair = _x;
		private _old = _prior select _forEachIndex;
		{
			private _keep = _split && { count _pair == 2 } && { _forEachIndex == 0 };
			_target pushBack [getPosATL _x,[_point,_old] select _keep];
		} forEach _pair;''',
    }
    for old, new in edits.items():
        check(script.count(old) == 1, old, "transfer phase changed")
        script = script.replace(old, new)
    return script


def prepare(arm, root, holder, fps):
    defaults = "-limitFPS=1000"
    check(runner.CONTAINER_LAUNCH_SCRIPT.count(defaults) == 2, "rate controls")
    runner.CONTAINER_LAUNCH_SCRIPT = runner.CONTAINER_LAUNCH_SCRIPT.replace(defaults, f"-limitFPS={fps}")
    # Keep the stock locality test. Only the disposable mission has the
    # extra exercise, on the very same HC and server.
    mission = root / "mission"
    export(run.BASE, root / "reference", "tools/test_harness")
    harness = root / "reference/tools/test_harness"
    shutil.copytree(harness / "bcombat_test.VR", mission)
    test = "test_hc_policy"
    init = mission / "initServer.sqf"
    marker = '\t["test_hc_locality", "tests\\test_hc_locality.sqf"],'
    contents = init.read_text()
    check(contents.count(marker) == 1, "locality registry changed")
    extra = f'\n\t["{test}", "tests\\{test}.sqf"],'
    init.write_text(contents.replace(marker, marker + extra))
    study = mission / "tests" / (test + ".sqf")
    holder_option = "true" if holder != "leader" else "false"
    script = (HERE / "transfer.sqf").read_text()
    if holder in ("personal", "refresh"):
        script = after_change(script, holder == "personal")
    if holder == "reciprocal":
        # Apply the fixture's matched leader caps only after the first
        # actual return, so both actors were free to reach their holds.
        cue = '[[_holder,["ordinary","whole"]'
        pause = 'if (_subordinate) then {\n\t{ _x forceSpeed 0; } forEach [_leader,_control];\n};'
        release = '["holding"] call _status;'
        check(all(script.count(token) == 1 for token in (pause, cue, release)), "transfer phase changed")
        before, after = (HERE / "reciprocal.sqf").read_text().split("// Return\n")
        script = script.replace(pause, "").replace(cue, before + cue).replace(release, after + release)
    if holder == "hop":
        # The ordinary native leg can discard peer evidence before
        # arrival. Require physical progress during this alternative.
        before = '[[_holder,["ordinary","whole"]'
        after = '"route member accepted"] call BCT_assertTrue;'
        check(script.count(before) == 1 and script.count(after) == 1, "transfer phase changed")
        script = script.replace(before, '''
[[{ vectorMagnitude velocity _holder < 0.3 && { formLeader _holder == _leader }
    && { formationLeader _holder == _leader } },10,0.04] call BCT_waitUntil,"direct follower at rest"] call BCT_assertTrue;
_holder setDir 90;
private _origin = getPosATL _holder;
bcombat_allow_direct_hop = true;
''' + before).replace(after, after + '''
[[{ [_holder] call bcombat_fnc_hop_active && { _holder distance2D _origin > 1 } },6,0.02] call BCT_waitUntil,
    "real displacement during the follower hop"] call BCT_assertTrue;
bcombat_allow_direct_hop = false;
''')
    study.write_text(f"CP_transferFollower = {holder_option};\n" + script)
    runner.HC_TESTS += (test,)
    runner.MISSION_SRC_DIR = mission
    runner.INIT_SERVER_PATH = init
    runner.SERVER_CFG_PATH = harness / "server.cfg"

    src = root / "build"
    export(run.PINS[arm], src)
    runner.run_hemtt_build(src)
    mod = runner.HEMTT_BUILD_DIR = src / ".hemttout/build"
    hashes = [runner.artifacts.tree_digest(mod), runner.artifacts.file_digest(mod / "addons/bcombat_main.pbo")]
    check(hashes == json.loads((HERE / "pins.json").read_text())["builds"][arm], arm, hashes)
    info = dict(build=arm, holder=holder, fps=fps, revision=run.PINS[arm], mod=hashes[0], pbo=hashes[1], source=run.BASE,
                mission=runner.artifacts.tree_digest(mission), config=runner.artifacts.file_digest(runner.SERVER_CFG_PATH))
    print(json.dumps(info), flush=True)


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("build", choices=sorted(run.PINS))
    parser.add_argument("--fps", type=int, choices=[50, 1000], default=1000)
    parser.add_argument("--holder", choices=["leader", "follower", "hop", "reciprocal", "personal", "refresh"],
                        default="follower")
    parser.add_argument("--prepare", action="store_true")
    parser.add_argument("--repeat", default=1, type=int)
    parser.add_argument("--log", type=Path)
    a = parser.parse_args()
    with TemporaryDirectory() as tmp:
        prepare(a.build, Path(tmp), a.holder, a.fps)
        if a.prepare:
            raise SystemExit(0)
        cmd = ["--hc", "--no-build", "-j", "1", "-k", "test_hc_locality,test_hc_policy",
               "--repeat", str(a.repeat), "--timeout", "520"]
        if a.log:
            check(not a.log.exists(), a.log, "use a fresh file")
            cmd += ["--save-log", str(a.log.resolve())]
        print(cmd, flush=True)
        raise SystemExit(runner.main(cmd))
