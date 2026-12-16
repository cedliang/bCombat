"""Run an additional ownership round trip on a freshly rebuilt experimental addon."""
import argparse
import json
from pathlib import Path
import shutil
from tempfile import TemporaryDirectory

from audit import check, HERE, runner
from rebuild import export
import run


def matched_solo(script):
    """Give the unused solo the same real encounter, then withdraw just its second opportunity."""
    edits = {
        "private _solo = objNull;": """private _twin = objNull;
private _other = objNull;
private _screen = objNull;
private _solo = objNull;""",
        "[[4960,1450,0],true] call _make;": """_twin = [[4960,1450,0],true] call _make;
	_other = [east,[4960,1615,0]] call BCT_spawnUnit;
	[_other] call BCB_prepUnarmed;
	_other disableAI "ALL";
	[_twin] call BCB_prepPassive;
	_twin setUnitPos "UP";
	_twin reveal [_other,4];""",
        '_solo setVariable ["CP_edit",true];': '''_solo setVariable ["CP_edit",true];
	_twin reveal [_other,4];
	private _spot = (getPosATL _twin) vectorAdd [-12,0,0];
	_screen = createVehicle ["Land_Stone_8m_F",_spot,[],0,"CAN_COLLIDE"];
	_screen setDir 0;
	_screen setPosATL _spot;
	_twin setVariable ["CP_edit",true];
	_twin setVariable ["CP_goal",[4760,1610,0]];''',
        "setWaypointPosition [[4010,1610,0],0]": 'setWaypointPosition [_u getVariable ["CP_goal",[4010,1610,0]],0]',
        "[_solo,_enemy,getPosATL _enemy,1] call bcombat_fnc_bullet_incoming;": '''[_solo,_enemy,getPosATL _enemy,1] call bcombat_fnc_bullet_incoming;
		_twin setVariable ["bcombat_suppression_level",100];
		[_twin,_other,getPosATL _other,1] call bcombat_fnc_bullet_incoming;''',
        '"reconsideration confirmed"] call BCT_assertTrue;': '''"reconsideration confirmed"] call BCT_assertTrue;
	[[{ (_twin getVariable ["bcombat_cover_replan",[]]) param [5,false] },0.4,0.01] call BCT_waitUntil,
		"control has the same confirmed opportunity"] call BCT_assertTrue;
	diag_log format ["[BCOMBAT_TEST] INFO matched control %1",[_solo,_twin] apply {
		[currentCommand _x,expectedDestination _x,(_x getVariable ["bcombat_cover_replan",[]]) param [5,false]]
	}];
	[_twin] call bcombat_fnc_task_clear;
	[isNil { _twin getVariable "bcombat_cover_replan" },"explicit withdrawal on control"] call BCT_assertTrue;''',
        "deleteVehicle _enemy;": "deleteVehicle _enemy;\n\tdeleteVehicle _other;",
        "[_people + [_wall]]": "[_people + [_wall,_screen]]",
    }
    for old, new in edits.items():
        check(script.count(old) == 1, old, "solo control changed")
        script = script.replace(old, new)
    return script


def after_change(script, personal):
    """Instrument only the two extra missions. Preserve the earlier transfer bytes."""
    edits = {
        '["holding"] call _status;': (HERE / "anchor_transfer.sqf").read_text().replace(
            "CP_PERSONAL", "true" if personal else "false"),
        "if (local _holder) then { _lastPeer": "if (local _holder) then { _lastAnchor = call _changed; _lastPeer",
        '[_lastPeer,_hasPeer,"last local peer evidence"]': '''diag_log format ["[BCOMBAT_TEST] INFO last local anchor %1", _lastAnchor];
[_lastAnchor,"observed assignment still active at transfer"] call BCT_assertTrue;
[_lastPeer,false,"the original peer was withdrawn"]''',
        '|| { ([_x,"routePeer",[]]': '''|| { ([_x,"anchorMove",[]] call bcombat_fnc_cover_field) isNotEqualTo [] }
			|| { ([_x,"routePeer",[]]''',
        '&& { ([_x,"routePeer",[]]': '''&& { ([_x,"anchorMove",[]] call bcombat_fnc_cover_field) isEqualTo [] }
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


def point_control(script, arm, holder):
    """Keep the native objective fixed, replace only the personal duty and its checks."""
    if holder == "distinct":
        start = 'private _personalOrder = true;'
        check(script.count(start) == 1, start)
        script = script.replace(start, start + '''
{
	_goals set [_forEachIndex, _x vectorAdd [140,0,0]];
} forEach (_goals select [0,2]);''')
    if arm == "B":
        # Expect no peer or anchor capability on the unmodified build.
        # Wait for the real MOVE event in addition to the observed plan.
        changes = {
            'private _personalOrder = true;': '''private _personalOrder = true;
private _watch = _g addEventHandler ["CommandChanged",{
	params ["_group","_command"];
	if (_command == "MOVE") then { _group setVariable ["CP_newMove",true]; };
}];''',
            '[[{ call _changed &&': '[[{ (_g getVariable ["CP_newMove",false]) && { !(call _changed) } &&',
            '["changed"] call _status;': '''_g removeEventHandler ["CommandChanged",_watch];
["changed"] call _status;''',
            '[_lastAnchor,"observed assignment still active at transfer"] call BCT_assertTrue;':
                '[_lastAnchor,"no anchor memory on the baseline"] call BCT_assertFalse;',
        }
        for old, new in changes.items():
            check(script.count(old) == 1, old, "baseline control")
            script = script.replace(old, new)
    return script


def recent_observation(script):
    """Check the returning leader on both owners, independently of the partner's live peer."""
    edits = {
        '[_leader,"ordinary","control"] call BCT_submitCoverLaunch':
            '[_leader,"partial","control",{},true] call BCT_submitCoverLaunch',
        '[_leader] call bcombat_fnc_task_rejoin;': '''[_leader] call bcombat_fnc_task_rejoin;
private _observed = {
    private _value = [_leader,"recentRoute",[]] call bcombat_fnc_cover_field;
    _value isNotEqualTo [] && { (_value select 0) == _g } && { (_value select 1) == _peer }
        && { (_value select 2) distance2D (_goals select 0) < 0.1 }
        && { (_value select 3) == currentWaypoint _g } && { (_value select 4) > time }
        && { !([_leader,"move"] call bcombat_fnc_owner_holds) }
};
private _lastRecent = false;
[call _observed,"original hand-back is visible without a movement claim"] call BCT_assertTrue;''',
        'if (local _holder) then { _lastPeer': '''if (local _leader) then { _lastRecent = call _observed; };
    if (local _holder) then { _lastPeer''',
        '[_lastStop,"the original cover hold': '''diag_log format ["[BCOMBAT_TEST] INFO last local recent %1", _lastRecent];
[_lastRecent,"original hand-back remained observable until transfer"] call BCT_assertTrue;
[_lastStop,"the original cover hold''',
        '|| { ([_x,"routePeer",[]]': '''|| { ([_x,"recentRoute",[]] call bcombat_fnc_cover_field) isNotEqualTo [] }
            || { [_x,"resumed",false] call bcombat_fnc_cover_field }
            || { ([_x,"routePeer",[]]''',
        '&& { ([_x,"routePeer",[]]': '''&& { ([_x,"recentRoute",[]] call bcombat_fnc_cover_field) isEqualTo [] }
                && { !([_x,"resumed",false] call bcombat_fnc_cover_field) }
                && { ([_x,"routePeer",[]]''',
    }
    for old, new in edits.items():
        check(script.count(old) == 1, old, "recent transfer changed")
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
    if holder in ("personal", "refresh", "distinct"):
        script = after_change(script, holder != "refresh")
        if holder != "refresh":
            script = point_control(script, arm, holder)
        if arm == "Combined":
            script = matched_solo(script)
    if holder in ("reciprocal","recent"):
        # Apply the fixture's matched leader caps only after the first
        # actual return, so both actors were free to reach their holds.
        cue = '[[_holder,["ordinary","whole"]'
        pause = 'if (_subordinate) then {\n\t{ _x forceSpeed 0; } forEach [_leader,_control];\n};'
        release = '["holding"] call _status;'
        check(all(script.count(token) == 1 for token in (pause, cue, release)), "transfer phase changed")
        before, after = (HERE / "reciprocal.sqf").read_text().split("// Return\n")
        script = script.replace(pause, "").replace(cue, before + cue).replace(release, after + release)
    if holder == "recent":
        script = recent_observation(script)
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
    parser.add_argument("--holder", choices=["leader", "follower", "hop", "reciprocal", "recent", "personal", "refresh", "distinct"],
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
