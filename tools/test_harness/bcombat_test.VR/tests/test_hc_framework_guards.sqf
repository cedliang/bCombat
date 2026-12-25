// What a round trip between machines does to what bCombat holds on a soldier. disableAI, forceSpeed, the weak stance
// and doWatch act on the machine that called them, so the old owner still has them when the soldier comes back.
//
// L1  suppressed prone on the server, to HC1 and back: free to stand again
// L2  the same, crouched
// L3  a dash on HC1 when the soldier leaves it: nothing locked on the server, and nothing left behind on HC1
// L4  a running soldier taken over by a hop on HC1 (dev feature Body) who leaves in the middle of his stop: the same
// L5  held in cover on the server while his squad has no leader: no speed cap on HC1, and none on the server after the return
// W1  watching the threat at the end of a peek when he leaves: does not turn to the old point when he comes back
// W2  the same for the spot watched on a cover walk by moveTo
// W3  a watch of the mission's own: still his when he comes back
private _ready = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 8, 0.25] call BCT_waitUntil;
if (!_ready) exitWith { ["HC1 not connected"] call BCT_skip; };
private _hc = owner HC1;
private _names = ["bcombat_degradation_distance", "bcombat_player_positions_until", "bcombat_stance_prone_min_distance", "bcombat_allow_prone_rolls",
	"bcombat_allow_direct_hop", "bcombat_hop_start_time", "bcombat_hop_stall_time", "bcombat_dev_body"];
private _saved = _names apply { [_x, missionNamespace getVariable _x] };
// A transfer takes 6 to 16 s and a dash about 3, so the runner is pinned and its time limits stretched.
private _set = _names apply { [_x, createHashMapFromArray [["bcombat_degradation_distance", -1], ["bcombat_player_positions_until", -1],
	["bcombat_stance_prone_min_distance", 0], ["bcombat_allow_prone_rolls", false], ["bcombat_allow_direct_hop", true],
	["bcombat_hop_start_time", 90], ["bcombat_hop_stall_time", 90], ["bcombat_dev_body", true]] get _x] };
private _apply = { { missionNamespace setVariable _x; } forEach _this; };
_set call _apply;
[_set, _apply] remoteExec ["call", _hc];

private _cleanup = [];
private _soldier = {
	params ["_p"];
	private _g = createGroup [west, true];
	private _u = _g createUnit ["B_Soldier_F", _p, [], 0, "NONE"];
	_u allowDamage false;
	_u setDir 90;
	_g setFormDir 90;
	_g setBehaviour "AWARE";
	_g setCombatMode "BLUE";
	_cleanup pushBack _u;
	[[_u, 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue;
	_u
};
private _lanes = [["L1", "DOWN", 60], ["L2", "MIDDLE", 0]] apply {
	_x params ["_label", "_stance", "_min"];
	private _u = [[3300 + 40 * (count _cleanup), 100, 0]] call _soldier;
	[[_u, 1, 90, time + _min, time + 60, time + 60, objNull] call bcombat_fnc_fsm_trigger, format ["%1 suppressed", _label]] call BCT_assertTrue;
	[_label, _stance, _u]
};
private _runner = [[3300, 160, 0]] call _soldier;
private _pin = createVehicle ["Land_HelipadEmpty_F", getPosATL _runner, [], 0, "CAN_COLLIDE"];
_cleanup pushBack _pin;
private _taken = [[3260, 160, 0]] call _soldier;
private _held = [[10300, 400, 0]] call _soldier;
private _dead = (group _held) createUnit ["B_Soldier_F", [10300, 490, 0], [], 0, "CAN_COLLIDE"];
private _mate = (group _held) createUnit ["B_Soldier_F", [10354, 400, 0], [], 0, "CAN_COLLIDE"];
// East of the map: the band at y 250 to 1000 across the map is test_attack_codex's.
// The mate does not see him fall, so Arma takes its time to name the next leader.
_cleanup append [_dead, _mate, createVehicle ["Land_CncWall4_F", [10300, 487, 0], [], 0, "CAN_COLLIDE"]];
(group _held) selectLeader _dead;
private _watchers = [["W1", 3340], ["W2", 3380], ["W3", 3420]] apply { [_x select 0, [[_x select 1, 160, 0]] call _soldier] };
private _all = (_lanes apply { _x select 2 }) + [_runner, _taken, _held] + (_watchers apply { _x select 1 });
sleep 3;
{
	_x params ["_label", "_stance", "_u"];
	[toUpper unitPos _u, _stance, format ["%1 stance before the trip", _label]] call BCT_assertEqual;
} forEach _lanes;

isNil {
	_dead setDamage 1;
	[_held, _mate, getPosATL _held, [], time + 90, time + 90] call BCT_fakeCoverHold;
	if (!isNil "bcombat_fnc_cover_lock") then { [_held, getPosATL _held] call bcombat_fnc_cover_lock; };
};
sleep 0.5;
[getForcedSpeed _held > 0 && { !alive leader _held }, "L5 held without a leader before the trip"] call BCT_assertTrue;
// They face east and leave in the frame that gives them a point behind them to watch. W1 and W2 leave in the middle of
// the action, with the marks its task sets.
private _transfers = [];
isNil {
	{
		_x params ["_label", "_u"];
		private _point = _u getPos [100, 300];
		private _task = createHashMapFromArray [["W1", "bcombat_fnc_task_peek"], ["W2", "bcombat_fnc_task_move_to_cover"]] getOrDefault [_label, ""];
		if (_task != "") then { _u setVariable ["bcombat_task", [[] spawn { sleep 60; }, _task, bcombat_task_prio_initiative, []]]; };
		if (_label == "W1") then { _u setVariable ["bcombat_peek_watch", true]; };
		if (_label == "W2") then {
			[_u, _point, "direct"] call bcombat_fnc_cover_begin;
			[_u, _point, "Up", "moveTo"] call bcombat_fnc_cover_issue_move;
		};
		_u doWatch _point;
	} forEach _watchers;
	_transfers = _all apply { (group _x) setGroupOwner _hc };
};
[_transfers, _all apply { true }, "transfer to HC1"] call BCT_assertEqual;
[[{ _all findIf { local _x || { owner _x != _hc } } < 0 }, 40, 0.1] call BCT_waitUntil, "all on HC1"] call BCT_assertTrue;
BCT_fgHc = nil;
[[_runner, _pin, _lanes apply { _x select 2 }, _taken, _held], {
	params ["_u", "_pin", "_others", "_v", "_held"];
	private _until = diag_tickTime + 10;
	waitUntil { diag_tickTime > _until || { ([_u, _v] + _others) findIf { !local _x || { !(_x getVariable ["bcombat_init_done", false]) } } < 0 } };
	private _hop = createHashMap;
	isNil {
		_hop = [_u, [_u, (getPosATL _u) vectorAdd [7, 0, 0]] call bcombat_fnc_hop_probe] call bcombat_fnc_hop_start;
		_u attachTo [_pin];
	};
	// The client's own settings can still arrive after the ones this test sent it.
	bcombat_dev_body = true;
	((group _v) addWaypoint [(getPosATL _v) vectorAdd [0, 300, 0], 0]) setWaypointType "MOVE";
	_until = diag_tickTime + 15;
	private _spot = [0, 0, 0];
	waitUntil {
		private _dir = getDir _v + 135;
		_spot = (getPosATL _v) vectorAdd [7 * sin _dir, 7 * cos _dir, 0];
		diag_tickTime > _until || { vectorMagnitude velocity _v > 3 && { [_v, AGLToASL _spot] call bcombat_fnc_hop_takeover_wanted } }
	};
	private _stop = createHashMap;
	isNil {
		_stop = [_v, [_v, _spot, "", -1, true, false, createHashMap, true] call bcombat_fnc_hop_probe] call bcombat_fnc_hop_start;
		// He is held in the first step of his stop, however long the transfer takes.
		BCT_fgSteer = bcombat_fnc_hop_steer_stop;
		bcombat_fnc_hop_steer_stop = {};
		_v attachTo [_pin, [-40, 0, 0]];
	};
	sleep 0.5;
	BCT_fgHc = [_hop get "result", _others apply { toUpper unitPos _x }, _u checkAIFeature "MOVE", _stop get "result", _stop getOrDefault ["takeover", "none"], _v checkAIFeature "MOVE",
		getForcedSpeed _held, isNil { _held getVariable "bcombat_cover_pause" }];
	publicVariableServer "BCT_fgHc";
}] remoteExec ["spawn", _hc];
[[{ !isNil "BCT_fgHc" }, 28, 0.1] call BCT_waitUntil, "HC1 answers"] call BCT_assertTrue;
private _report = missionNamespace getVariable ["BCT_fgHc", ["none", [], true, "none", "none", true, 0, false]];
diag_log format ["[BCOMBAT_TEST] INFO test_hc_framework_guards: on HC1 dash='%1' stances=%2 MOVE=%3", _report select 0, _report select 1, _report select 2];
[_report select 0, "", "L3 the dash starts on HC1"] call BCT_assertEqual;
[_report select 2, "L3 and holds MOVE there"] call BCT_assertFalse;
[_report select [3, 3], ["", "slide", false], "L4 the running soldier is taken over on HC1 and leaves in his stop"] call BCT_assertEqual;
[_report select [6, 2], [-1, true], "L5 speed and record on HC1"] call BCT_assertEqual;
sleep 1;

{ [(group _x) setGroupOwner 2, "transfer to the server"] call BCT_assertTrue; } forEach _all;
[[{ _all findIf { !local _x } < 0 }, 40, 0.1] call BCT_waitUntil, "all back on the server"] call BCT_assertTrue;
sleep 1.5;
{
	_x params ["_label", "_stance", "_u"];
	[toUpper unitPos _u, "AUTO", format ["%1 stance after the trip", _label]] call BCT_assertEqual;
	[_u getVariable ["bcombat_stance", ""], "", format ["%1 no stance claimed", _label]] call BCT_assertEqual;
} forEach _lanes;
private _features = ["MOVE", "TARGET", "AUTOTARGET", "PATH"];
{
	_x params ["_label", "_u"];
	[_features apply { _u checkAIFeature _x }, [true, true, true, true], format ["%1 features on the server", _label]] call BCT_assertEqual;
	[getForcedSpeed _u, -1, format ["%1 speed on the server", _label]] call BCT_assertEqual;
	detach _u;
} forEach [["L3", _runner], ["L4", _taken]];
[[getForcedSpeed _held, isNil { _held getVariable "bcombat_cover_pause" }], [-1, true], "L5 speed and record on the server after the return"] call BCT_assertEqual;

{ [(group _x) setGroupOwner _hc, "L3 and L4 back to HC1"] call BCT_assertTrue; } forEach [_runner, _taken];
[[{ !local _runner && { !local _taken } }, 40, 0.1] call BCT_waitUntil, "L3 and L4 on HC1 again"] call BCT_assertTrue;
BCT_fgHc = nil;
[[_runner, _features, _taken], {
	params ["_u", "_features", "_v"];
	private _until = diag_tickTime + 10;
	waitUntil { diag_tickTime > _until || { [_u, _v] findIf { !local _x || { !(_x getVariable ["bcombat_init_done", false]) } } < 0 } };
	sleep 1;
	bcombat_fnc_hop_steer_stop = BCT_fgSteer;
	BCT_fgHc = [_u, _v] apply { private _who = _x; [_features apply { _who checkAIFeature _x }, getForcedSpeed _who, isNil { _who getVariable "bcombat_hop_ai_state" }] };
	publicVariableServer "BCT_fgHc";
}] remoteExec ["spawn", _hc];
[[{ !isNil "BCT_fgHc" }, 14, 0.1] call BCT_waitUntil, "L3 HC1 answers"] call BCT_assertTrue;
[missionNamespace getVariable ["BCT_fgHc", []], [[[true, true, true, true], -1, true], [[true, true, true, true], -1, true]], "L3 and L4 features, speed and record on HC1 after the return"] call BCT_assertEqual;
BCT_fgHc = nil;

// An idle soldier stops turning about 30 degrees short of the point he watches or of the way his group faces.
private _off = { params ["_u"]; private _dir = (getDir _u - 300 + 360) % 360; round (_dir min (360 - _dir)) };
[{ ((_watchers select 2 select 1) call _off) < 45 }, 6, 0.1] call BCT_waitUntil;
private _angles = _watchers apply { (_x select 1) call _off };
diag_log format ["[BCOMBAT_TEST] INFO test_hc_framework_guards: W1, W2, W3 face %1 degrees off the point they watched", _angles];
[(_angles select 0) > 90, format ["W1 the look of a peek stays over (%1 degrees off the old point)", _angles select 0]] call BCT_assertTrue;
[(_angles select 1) > 90, format ["W2 the watch of a cover walk stays over (%1 degrees off the old point)", _angles select 1]] call BCT_assertTrue;
[(_angles select 2) < 45, format ["W3 the mission's watch is left alone (%1 degrees off its point)", _angles select 2]] call BCT_assertTrue;

{ (group _x) setGroupOwner 2; } forEach [_runner, _taken];
[{ local _runner && { local _taken } }, 40, 0.1] call BCT_waitUntil;
_saved call _apply;
[_saved, _apply] remoteExec ["call", _hc];
[_cleanup] call BCT_cleanup;
