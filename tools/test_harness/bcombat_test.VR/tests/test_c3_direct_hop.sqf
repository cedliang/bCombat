// Direct hops inside the cover move (task_move_to_cover on lib/hop.sqf):
//   hop-1: A clear ~6 m hop under sustained close fire runs as a "direct hop", holds MOVE off at speed 20 in
//         the hop's stance, stops in cover near the spot without dropping prone, and gives every override back.
//   hop-2: A wall across the line too long to round refuses the hop; the move runs as a doMove and says why.
//   hop-3: A squadmate stepping into the path mid-run ends the hop ("blocked") short of him, and doMove takes over.
//   hop-4: A run that does not begin in time ("no start") brakes and hands over to doMove.
//   hop-5: A new order mid-hop ends the hop and the cover move, and the soldier follows the order.
//   hop-6: Preempting the task mid-hop brakes the soldier and gives every override back.
//   hop-7: A mission Move during braking survives both the arrival Stop and the next leg after a launch.

private _savedDetail = bcombat_degradation_distance;
private _savedAllowCover = bcombat_allow_cover;
private _savedAllowSmoke = bcombat_allow_smoke_grenades;
private _savedAllowHop = bcombat_allow_direct_hop;
private _savedSides = +bcombat_allowed_sides;
private _savedFallback = bcombat_fnc_danger_fallback_may_stop;
private _savedStartTime = bcombat_hop_start_time;

bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_cover = true;
bcombat_allow_smoke_grenades = false;
bcombat_allow_direct_hop = true;
bcombat_allowed_sides = [west];
bcombat_fnc_danger_fallback_may_stop = { false };

private _cleanup = [];
private _restored = {
	params ["_u"];
	_u checkAIFeature "MOVE" && { _u checkAIFeature "PATH" } && { _u checkAIFeature "TARGET" } && { _u checkAIFeature "AUTOTARGET" }
		&& { getForcedSpeed _u == -1 }
		&& { isNil { _u getVariable "bcombat_hop" } } && { isNil { _u getVariable "bcombat_hop_ai_state" } }
};
private _logHas = {
	params ["_u", "_outcome", ["_reasonPart", ""]];
	(([_u] call BCT_ownerEntries) findIf { (_x select 4) == _outcome && { _reasonPart == "" || { _reasonPart in (_x select 5) } } }) >= 0
};
private _spawnSubject = {
	params ["_pos", "_dir"];
	private _s = [west, _pos] call BCT_spawnUnit;
	_s allowDamage false;
	_s allowFleeing 0;
	_s setDir _dir;
	(group _s) setBehaviour "AWARE";
	(group _s) setCombatMode "BLUE";
	_cleanup pushBack _s;
	_s
};

// Every subject first, so their inits overlap.
private _c1Base = [4600, 5400, 0];
private _u1 = [_c1Base, 0] call _spawnSubject;
private _c2Base = [4750, 5400, 0];
private _u2 = [_c2Base, 90] call _spawnSubject;
private _c3Base = [4900, 5400, 0];
private _u3 = [_c3Base, 90] call _spawnSubject;
private _c4Base = [5050, 5400, 0];
private _u4 = [_c4Base, 270] call _spawnSubject;
private _c5Base = [5200, 5400, 0];
private _u5 = [_c5Base, 90] call _spawnSubject;
private _c6Base = [5350, 5400, 0];
private _u6 = [_c6Base, 90] call _spawnSubject;
{ [[_x, 8] call BCT_waitUnitInit, format ["hop subject %1 init", _forEachIndex + 1]] call BCT_assertTrue; } forEach [_u1, _u2, _u3, _u4, _u5, _u6];

// ============================================================================
// hop-1: a clear ~6 m hop under sustained aimed fire
// ============================================================================
private _w1 = createVehicle ["Land_Stone_8m_F", _c1Base vectorAdd [6.0, 1.5, 0], [], 0, "CAN_COLLIDE"];
_w1 setDir 0;
private _e1a = [east, _c1Base vectorAdd [-1.5, 16, 0]] call BCT_spawnUnit;
private _e1b = [east, _c1Base vectorAdd [1.5, 16, 0]] call BCT_spawnUnit;
_cleanup append [_w1, _e1a, _e1b];
(group _u1) setCombatMode "YELLOW";
{
	_x allowDamage false;
	_x setCaptive true;
	_x disableAI "MOVE";
	_x disableAI "PATH";
	_x disableAI "TARGET";
	_x disableAI "AUTOTARGET";
	_x setUnitPos "UP";
	_x setSkill ["aimingAccuracy", 0.99];
	_x setSkill ["aimingShake", 0.99];
	(group _x) setBehaviour "COMBAT";
	(group _x) setCombatMode "BLUE";
	private _aimPos = _c1Base vectorAdd [[-0.4, 0.4] select _forEachIndex, -5, 1.15];
	_x setDir (_x getDir _aimPos);
	_x doWatch _aimPos;
} forEach [_e1a, _e1b];
sleep 2.0;
{ _x setCaptive false; } forEach [_e1a, _e1b];
_u1 reveal [_e1a, 4];

private _c1Dest = _c1Base vectorAdd [6.0, -0.5, 0];
[([_u1, _c1Dest] call bcombat_fnc_hop_probe) get "why", "", "hop-1 the 6 m line should pass the probe"] call BCT_assertEqual;

// Fire continuously past _u1, so that the engine's planner would hold a doMove while he runs.
BCT_c3Shooters = [[_e1a, time + 5.5, -1], [_e1b, time + 5.5, -1]];
private _firePfh = [{
	private _any = false;
	{
		_x params ["_s", "_endF", "_last"];
		if (!isNull _s && { alive _s } && { time < _endF }) then {
			_any = true;
			if (time - _last >= 0.08) then {
				_x set [2, time];
				private _w = currentWeapon _s;
				if (_w != "") then {
					_s setWeaponReloadingTime [_s, currentMuzzle _s, 0];
					_s forceWeaponFire [_w, (getArray (configFile >> "CfgWeapons" >> _w >> "modes")) select 0];
				};
			};
		};
	} forEach BCT_c3Shooters;
	if (!_any) then { [_this select 1] call CBA_fnc_removePerFrameHandler; };
}, 0] call CBA_fnc_addPerFrameHandler;

_u1 setVariable ["bcombat_owner_log", []];
private _c1Cover = [_c1Dest, _w1, 2, createHashMapFromArray [["class", "hard"], ["height", "full"], ["threatASL", eyePos _e1a]]];
[[_u1, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [_c1Cover, _e1a, "incoming fire"]] call bcombat_fnc_task_set, "hop-1 cover task should start"] call BCT_assertTrue;
// As bcombat_fnc_evasive_cover does when it queues a move: no new cover search for the next 11 s. Without it the
// next pass, landing while he still slides from the brake, searches again and queues a second move.
_u1 setVariable ["bcombat_move_to_cover_checktime", time + 10];

// While it runs: MOVE off, PATH left to the mission, speed 20 against the vanilla Stop_to_fire, the crouched stance.
private _c1During = [];
private _c1Hop = createHashMap;
private _c1Running = [{
	if ([_u1] call bcombat_fnc_hop_active) then {
		_c1Hop = _u1 getVariable "bcombat_hop";
		_c1During = [_u1 checkAIFeature "MOVE", _u1 checkAIFeature "PATH", getForcedSpeed _u1, _u1 getVariable ["bcombat_stance", ""]];
	};
	_c1During isNotEqualTo []
}, 3, 0.03] call BCT_waitUntil;
[_c1Running, format ["hop-1 the move should run as a hop (log=%1)", _u1 getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;
[_c1During, [false, true, 20, "Middle"], "hop-1 a running hop holds MOVE off at speed 20, crouched, and leaves PATH to the mission"] call BCT_assertEqual;

private _c1Done = [{ !([_u1] call bcombat_fnc_has_task) && { _u1 distance2D _c1Dest <= 2.2 } }, 7.0, 0.05] call BCT_waitUntil;
[_firePfh] call CBA_fnc_removePerFrameHandler;
BCT_c3Shooters = nil;
[_c1Done, format ["hop-1 the soldier should reach cover within 7 s under fire (pos=%1 dest=%2 log=%3)", getPosATL _u1, _c1Dest, _u1 getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;
[[_u1, "direct hop"] call _logHas, "hop-1 the log should record the direct hop"] call BCT_assertTrue;
[[_u1, "doMove"] call _logHas, format ["hop-1 a clean hop needs no doMove (log=%1)", _u1 getVariable ["bcombat_owner_log", []]]] call BCT_assertFalse;
[[_u1] call _restored, "hop-1 MOVE, PATH, TARGET, AUTOTARGET and speed must be back after arrival"] call BCT_assertTrue;
private _c1ExpectStance = ["", "Middle"] select ([_u1] call bcombat_fnc_suppression_is_active);
[_u1 getVariable ["bcombat_stance", ""], _c1ExpectStance, "hop-1 active suppression should keep the crouched stance after arrival; quiet arrival should release it"] call BCT_assertEqual;
// The hop ends near the spot once the cover hides him at his running height, not deeper at the spot.
[{ vectorMagnitude (velocity _u1) < 0.2 }, 2, 0.05] call BCT_waitUntil;
[stance _u1 != "PRONE", format ["hop-1 soldier under close fire should stay crouched behind full cover, not drop prone (stance=%1)", stance _u1]] call BCT_assertTrue;
diag_log format [
	"[BCOMBAT_TEST] INFO test_c3_direct_hop: hop-1 hop %1 %2 m from the spot after %3 s, came to rest %4 m from it",
	_c1Hop getOrDefault ["result", "?"], ((_c1Hop getOrDefault ["endPos", [0, 0, 0]]) distance2D (AGLToASL _c1Dest)) toFixed 2,
	((_c1Hop getOrDefault ["endedAt", 0]) - (_c1Hop getOrDefault ["start", 0])) toFixed 2, (_u1 distance2D _c1Dest) toFixed 2
];
[(_u1 distance2D _c1Dest) <= 2.2 && { ([_u1, eyePos _e1a, _e1a] call bcombat_fnc_unit_in_cover) select 0 }, format ["hop-1 the soldier should stop in cover near the spot (%1 m)", (_u1 distance2D _c1Dest) toFixed 2]] call BCT_assertTrue;

// ============================================================================
// hop-2: a wall across the line refuses the hop, doMove runs and says why
// ============================================================================
// 8 m across the line: no corner point within the hop's limits rounds it (a short wall is rounded, test_c3_hop_extensions).
private _w2Mid = createVehicle ["Land_Stone_8m_F", _c2Base vectorAdd [3.0, 0, 0], [], 0, "CAN_COLLIDE"];
_w2Mid setDir 90;
private _w2Cov = createVehicle ["Land_Stone_8m_F", _c2Base vectorAdd [6.0, 1.5, 0], [], 0, "CAN_COLLIDE"];
_w2Cov setDir 0;
_cleanup append [_w2Mid, _w2Cov];
private _c2Dest = _c2Base vectorAdd [6.0, -0.5, 0];
[([_u2, _c2Dest] call bcombat_fnc_hop_probe) get "why", "obstacle", "hop-2 a wall across the line should fail the probe"] call BCT_assertEqual;
// Without a route round it (test_steady_travel covers that one).
private _steady = bcombat_allow_steady_travel;
bcombat_allow_steady_travel = false;
_u2 setVariable ["bcombat_owner_log", []];
[[_u2, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_c2Dest, _w2Cov, 2, createHashMap], objNull, "incoming fire"]] call bcombat_fnc_task_set, "hop-2 the cover task should start"] call BCT_assertTrue;
private _c2Moving = [{ [_u2, "doMove"] call _logHas }, 3.0, 0.05] call BCT_waitUntil;
[_c2Moving && { [_u2, "doMove", "no hop (obstacle)"] call _logHas }, format ["hop-2 the move should run as a doMove naming the obstacle (log=%1)", _u2 getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;
[[_u2, "direct hop"] call _logHas, "hop-2 a blocked line must never hop"] call BCT_assertFalse;
[_u2] call bcombat_fnc_task_clear;
bcombat_allow_steady_travel = _steady;

// ============================================================================
// hop-3: a squadmate steps into the path mid-run
// ============================================================================
private _c3Dest = _c3Base vectorAdd [7.0, 0, 0];
private _m3 = (group _u3) createUnit ["B_Soldier_F", _c3Base vectorAdd [3.5, 8, 0], [], 0, "CAN_COLLIDE"];
_cleanup pushBack _m3;
_m3 allowDamage false;
_m3 disableAI "MOVE";
_m3 disableAI "PATH";
[[_m3, 8] call BCT_waitUnitInit, "hop-3 squadmate init"] call BCT_assertTrue;
_u3 setVariable ["bcombat_owner_log", []];
[[_u3, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_c3Dest, objNull, 2, createHashMap], objNull, "incoming fire"]] call bcombat_fnc_task_set, "hop-3 the cover task should start"] call BCT_assertTrue;
private _c3Hop = [];
private _c3Running = [{
	if ([_u3] call bcombat_fnc_hop_active && { vectorMagnitude (velocity _u3) > 1.5 }) then { _c3Hop = _u3 getVariable "bcombat_hop"; };
	_c3Hop isNotEqualTo []
}, 4, 0.02] call BCT_waitUntil;
[_c3Running, format ["hop-3 the move should run as a hop (log=%1)", _u3 getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;
if (_c3Running) then {
	// Put him 2.5 m ahead on the line, and track how close the runner ever gets.
	private _ahead = (getPosASL _u3) vectorAdd ((vectorNormalized ((AGLToASL _c3Dest) vectorDiff (getPosASL _u3))) vectorMultiply 2.5);
	_m3 setPosASL [_ahead select 0, _ahead select 1, getTerrainHeightASL _ahead];
	private _m3Stance = stance _m3;
	BCT_c3Closest = 99;
	private _trackPfh = [{
		params ["_args"];
		_args params ["_a", "_b"];
		BCT_c3Closest = BCT_c3Closest min (_a distance2D _b);
	}, 0, [_u3, _m3]] call CBA_fnc_addPerFrameHandler;
	private _c3Ended = [{ (_c3Hop get "result") != "" }, 3, 0.01] call BCT_waitUntil;
	private _c3AtBrake = _u3 distance2D _m3;
	[_c3Ended && { (_c3Hop get "result") == "blocked" }, format ["hop-3 the hop should end blocked (result=%1)", _c3Hop get "result"]] call BCT_assertTrue;
	// Through the stop's slide only: the doMove after it is the engine's to path around him.
	sleep 0.8;
	[_trackPfh] call CBA_fnc_removePerFrameHandler;
	diag_log format ["[BCOMBAT_TEST] INFO test_c3_direct_hop: hop-3 squadmate (%3) %1 m away at the brake, closest %2 m", _c3AtBrake toFixed 2, BCT_c3Closest toFixed 2, _m3Stance];
	[BCT_c3Closest >= 0.4, format ["hop-3 the runner must stop short of the squadmate (closest %1 m, %2 m at the brake)", BCT_c3Closest toFixed 2, _c3AtBrake toFixed 2]] call BCT_assertTrue;
	BCT_c3Closest = nil;
	[{ [_u3, "doMove", "after hop (blocked)"] call _logHas }, 3, 0.05] call BCT_waitUntil;
	[[_u3, "doMove", "after hop (blocked)"] call _logHas, format ["hop-3 doMove should take the move on (log=%1)", _u3 getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;
};
[_u3] call bcombat_fnc_task_clear;

// ============================================================================
// hop-4: a run that does not begin in time brakes and hands over to doMove
// ============================================================================
// Facing away, the turn alone outlasts the start window.
bcombat_hop_start_time = 0.05;
private _c4Dest = _c4Base vectorAdd [7.0, 0, 0];
_u4 setVariable ["bcombat_owner_log", []];
[[_u4, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_c4Dest, objNull, 2, createHashMap], objNull, "incoming fire"]] call bcombat_fnc_task_set, "hop-4 the cover task should start"] call BCT_assertTrue;
private _c4Fallback = [{ [_u4, "doMove", "after hop (no start)"] call _logHas }, 3, 0.05] call BCT_waitUntil;
bcombat_hop_start_time = _savedStartTime;
[_c4Fallback, format ["hop-4 the move should go on as a doMove after no start (log=%1)", _u4 getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;
[!(_u4 checkAIFeature "TARGET") && { _u4 checkAIFeature "MOVE" } && { _u4 checkAIFeature "PATH" } && { isNil { _u4 getVariable "bcombat_hop_ai_state" } }, "hop-4 the doMove runs with MOVE and PATH back under the task's own overrides"] call BCT_assertTrue;
private _c4Done = [{ !([_u4] call bcombat_fnc_has_task) }, 12, 0.1] call BCT_waitUntil;
[_c4Done && { (_u4 distance2D _c4Dest) <= 2.0 }, format ["hop-4 the doMove should reach the spot (%1 m, log=%2)", (_u4 distance2D _c4Dest) toFixed 1, _u4 getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;
[[_u4] call _restored, "hop-4 every override must be back after the move"] call BCT_assertTrue;

// ============================================================================
// hop-5: a new order mid-hop ends the hop and the move; the soldier follows the order
// ============================================================================
private _c5Dest = _c5Base vectorAdd [7.0, 0, 0];
private _c5Order = _c5Base vectorAdd [0, 25, 0];
_u5 setVariable ["bcombat_owner_log", []];
[[_u5, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_c5Dest, objNull, 2, createHashMap], objNull, "incoming fire"]] call bcombat_fnc_task_set, "hop-5 the cover task should start"] call BCT_assertTrue;
private _c5Hop = [];
private _c5Running = [{
	if ([_u5] call bcombat_fnc_hop_active && { vectorMagnitude (velocity _u5) > 1 }) then { _c5Hop = _u5 getVariable "bcombat_hop"; };
	_c5Hop isNotEqualTo []
}, 4, 0.03] call BCT_waitUntil;
[_c5Running, "hop-5 the move should run as a hop"] call BCT_assertTrue;
if (_c5Running) then {
	_u5 doMove _c5Order;
	private _c5Ended = [{ (_c5Hop get "result") != "" }, 2, 0.03] call BCT_waitUntil;
	[_c5Ended && { (_c5Hop get "result") == "order" }, format ["hop-5 the hop should end on the order (result=%1)", _c5Hop get "result"]] call BCT_assertTrue;
	private _c5Abandoned = [{ (([_u5, "abandoned"] call BCT_ownerLastEntry) param [5, ""]) == "order replaced" }, 2, 0.05] call BCT_waitUntil;
	[_c5Abandoned, format ["hop-5 the cover move should end as replaced (log=%1)", _u5 getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;
	private _c5From = _u5 distance2D _c5Order;
	private _c5Follows = [{
		currentCommand _u5 == "MOVE" && { (_c5From - (_u5 distance2D _c5Order)) >= 2 }
	}, 6, 0.1] call BCT_waitUntil;
	[_c5Follows, format ["hop-5 the soldier should follow the new order (cmd=%1, gained %2 m)", currentCommand _u5, (_c5From - (_u5 distance2D _c5Order)) toFixed 1]] call BCT_assertTrue;
	[[_u5] call _restored, "hop-5 every override must be back after the order"] call BCT_assertTrue;
};

// ============================================================================
// hop-6: preempting the task mid-hop
// ============================================================================
private _c6Dest = _c6Base vectorAdd [7.5, 0, 0];
[[_u6, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_c6Dest, objNull, 2, createHashMap], objNull, "incoming fire"]] call bcombat_fnc_task_set, "hop-6 the cover task should start"] call BCT_assertTrue;
private _c6Running = [{ [_u6] call bcombat_fnc_hop_active && { vectorMagnitude (velocity _u6) > 1 } }, 4, 0.03] call BCT_waitUntil;
[_c6Running, "hop-6 the move should run as a hop"] call BCT_assertTrue;
// A per-frame trace, printed only on failure.
BCT_c3Trace = [];
private _tracePfh = [{
	params ["_u"];
	BCT_c3Trace pushBack [time toFixed 2, (getPosATL _u select 0) toFixed 2, animationState _u, currentCommand _u, (vectorMagnitude (velocity _u)) toFixed 1];
}, 0, _u6] call CBA_fnc_addPerFrameHandler;
[_u6] call bcombat_fnc_task_clear;
[[{ !([_u6] call bcombat_fnc_has_task) && { [_u6] call _restored } }, 1.5, 0.03] call BCT_waitUntil, "hop-6 preemption must end the hop and give every override back"] call BCT_assertTrue;
[_u6 getVariable ["bcombat_stance", ""], "", "hop-6 preemption must release the hop's stance"] call BCT_assertEqual;
sleep 1.0;
private _pPre = getPosATL _u6;
sleep 0.4;
[_tracePfh] call CBA_fnc_removePerFrameHandler;
if ((_u6 distance2D _pPre) >= 0.3) then {
	{ diag_log format ["[BCOMBAT_TEST] INFO test_c3_direct_hop: hop-6 trace %1", _x]; } forEach (BCT_c3Trace select { _forEachIndex % 3 == 0 });
};
BCT_c3Trace = nil;
[(_u6 distance2D _pPre) < 0.3, format ["hop-6 the preempted soldier must stop (drifted %1 m, log=%2)", (_u6 distance2D _pPre) toFixed 2, _u6 getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;

// A subordinate would hold on STOP after a whole hop and take a doMove after a launch.
private _orders = [];
{
	private _base = [5500 + 100 * _forEachIndex, 5400, 0];
	private _leader = [_base vectorAdd [0, 8, 0], 90] call _spawnSubject;
	_leader disableAI "PATH";
	private _u = (group _leader) createUnit ["B_Soldier_F", _base, [], 0, "NONE"];
	_cleanup pushBack _u;
	_u setDir 90;
	_u allowFleeing 0;
	[[_u] call BCT_waitUnitInit, "hop-7 subordinate init"] call BCT_assertTrue;
	_u setVariable ["bcombat_owner_log", []];
	_u setVariable ["bcombat_move_to_cover_checktime", time + 60];
	private _cover = [_base vectorAdd [_x, 0, 0], objNull, 2, createHashMap];
	[[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [_cover, objNull, "incoming fire"]] call bcombat_fnc_task_set, "hop-7 cover should start"] call BCT_assertTrue;
	_orders pushBack [_u, _base vectorAdd [7, -12, 0], _x, createHashMap, animationState _u];
} forEach [7, 22];
[{
	{
		_x params ["_u", "_order", "", "_issued"];
		private _hop = _u getVariable "bcombat_hop";
		if (count _issued == 0 && { !isNil "_hop" } && { (_hop get "braking") == "arrived" }) then {
			_x set [3, _hop];
			_u doMove _order;
		};
	} forEach _orders;
	(_orders findIf { count (_x select 3) == 0 }) < 0
}, 9, 0.02] call BCT_waitUntil;
{
	_x params ["_u", "_order", "_length", "_hop", "_pose"];
	private _followed = [{
		(_hop getOrDefault ["result", ""]) == "order" && { !([_u] call bcombat_fnc_cover_moving) }
			&& { currentCommand _u == "MOVE" } && { _u distance2D _order < 9 }
	}, 7, 0.05] call BCT_waitUntil;
	[_followed && { [_u] call _restored } && { !([_u, "move"] call bcombat_fnc_owner_holds) },
		format ["hop-7 %1 m move should yield during braking and follow the new order (cmd=%2 pose at cover start %3, now %4, log=%5)", _length, currentCommand _u, _pose, animationState _u, [_u] call BCT_ownerEntries]] call BCT_assertTrue;
} forEach _orders;

[_cleanup] call BCT_cleanup;
bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
bcombat_allow_cover = _savedAllowCover;
bcombat_allow_smoke_grenades = _savedAllowSmoke;
bcombat_allow_direct_hop = _savedAllowHop;
bcombat_allowed_sides = _savedSides;
bcombat_fnc_danger_fallback_may_stop = _savedFallback;
bcombat_hop_start_time = _savedStartTime;
