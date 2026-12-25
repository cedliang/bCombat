// Extensions of the cover move's direct hops (task_move_to_cover on lib/hop.sqf):
//   E1: A clear 11 m move runs whole as one hop (past the first cut's 8 m), with no doMove.
//   E2: A wall across an 8 m line is rounded on a two-leg corner hop that never touches it, with no doMove.
//   E3: A 24 m move under fire launches with an 8 m hop along the line, then the doMove takes it on. Without fire or
//       a stall near the cover, the doMove is never snapped.
//   E4: The launch is refused when a wall stands across the rest of the line: the move runs as a doMove only.
//   E5: A 20 m doMove under fire near the cover hands its last metres to a hop (the snap) and arrives without teleporting.
//   E7: A mission's STOP ends that snap before the cover task wakes up again. The task goes too, and the STOP stands.
//   E8: The same for a follower who is told to go elsewhere, in a snap and in a run along a route that takes over the walk. An
//       ATTACK covers the new order before the task wakes up. bCombat gives no further command, and he goes where he was told.
//   E6: A 15 m move under fire launches 8 m and completes the short remaining doMove (<= 12 m) crouched without teleporting.

private _savedDetail = bcombat_degradation_distance;
private _savedAllowCover = bcombat_allow_cover;
private _savedAllowSmoke = bcombat_allow_smoke_grenades;
private _savedAllowHop = bcombat_allow_driven_movement;
private _savedSides = +bcombat_allowed_sides;

bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_cover = true;
bcombat_allow_smoke_grenades = false;
bcombat_allow_driven_movement = true;
bcombat_allowed_sides = [west];

private _cleanup = [];
private _logHas = {
	params ["_u", "_outcome", ["_reasonPart", ""]];
	(([_u] call BCT_ownerEntries) findIf { (_x select 4) == _outcome && { _reasonPart == "" || { _reasonPart in (_x select 5) } } }) >= 0
};
private _log = { params ["_u"]; _u getVariable ["bcombat_owner_log", []] };
private _restored = {
	params ["_u"];
	_u checkAIFeature "MOVE" && { _u checkAIFeature "PATH" } && { getForcedSpeed _u == -1 }
		&& { isNil { _u getVariable "bcombat_hop" } } && { isNil { _u getVariable "bcombat_hop_ai_state" } }
};
private _spawnSubject = {
	params ["_pos"];
	private _s = [west, _pos] call BCT_spawnUnit;
	_s allowDamage false;
	_s allowFleeing 0;
	_s setDir 90;
	(group _s) setBehaviour "AWARE";
	(group _s) setCombatMode "BLUE";
	_cleanup pushBack _s;
	_s
};
private _startCover = {
	params ["_u", "_dest", "_trigger"];
	_u setVariable ["bcombat_owner_log", []];
	// As bcombat_fnc_evasive_cover does when it queues a move: no new cover search during this one.
	_u setVariable ["bcombat_move_to_cover_checktime", time + 60];
	[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_dest, objNull, 2, createHashMap], objNull, _trigger]] call bcombat_fnc_task_set
};

private _e1Base = [5600, 5800, 0];
private _u1 = [_e1Base] call _spawnSubject;
private _e2Base = [5700, 5800, 0];
private _u2 = [_e2Base] call _spawnSubject;
private _e3Base = [5800, 5800, 0];
private _u3 = [_e3Base] call _spawnSubject;
private _e4Base = [5900, 5850, 0];
private _u4 = [_e4Base] call _spawnSubject;
private _e5Base = [6000, 5800, 0];
private _u5 = [_e5Base] call _spawnSubject;
private _e6Base = [6100, 5800, 0];
private _u6 = [_e6Base] call _spawnSubject;
{ [[_x, 8] call BCT_waitUnitInit, format ["E subject %1 init", _forEachIndex + 1]] call BCT_assertTrue; } forEach [_u1, _u2, _u3, _u4, _u5, _u6];

// ============================================================================
// E1: a clear 11 m move is one hop
// ============================================================================
private _e1Dest = _e1Base vectorAdd [11, 0, 0];
[[_u1, _e1Dest, "incoming fire"] call _startCover, "E1 the cover task should start"] call BCT_assertTrue;
private _e1Done = [{ !([_u1] call bcombat_fnc_has_task) }, 12, 0.05] call BCT_waitUntil;
[_e1Done && { [_u1, "direct hop", "11 m"] call _logHas }, format ["E1 an 11 m clear move should run as one hop (log=%1)", [_u1] call _log]] call BCT_assertTrue;
[[_u1, "doMove"] call _logHas, format ["E1 a whole hop needs no doMove (log=%1)", [_u1] call _log]] call BCT_assertFalse;
[[{ vectorMagnitude (velocity _u1) < 0.2 }, 3, 0.05] call BCT_waitUntil, "E1 the soldier should come to rest"] call BCT_assertTrue;
[(_u1 distance2D _e1Dest) <= 1.0, format ["E1 the soldier should stop on the spot (%1 m)", (_u1 distance2D _e1Dest) toFixed 2]] call BCT_assertTrue;
[_u1 getVariable ["bcombat_stance", ""], "", "E1 a quiet hop arrival should release the hop's stance"] call BCT_assertEqual;
[[_u1] call _restored, "E1 MOVE, PATH and speed must be back"] call BCT_assertTrue;

// ============================================================================
// E2: a wall's end across the line is rounded on a smooth curved corner hop
// ============================================================================
// Offset 1.5 m so the wall still deeply blocks the straight 8 m line (spans y in [-1.18, +4.18]),
// while rounding its near end is a natural ~64 deg curve rather than an L-shaped 90 deg dogleg.
private _w2 = createVehicle ["Land_CncWall4_F", _e2Base vectorAdd [4.0, 1.5, 0], [], 0, "CAN_COLLIDE"];
_w2 setDir 90;
_cleanup pushBack _w2;
private _e2Dest = _e2Base vectorAdd [8.0, 0, 0];
private _e2Plan = [_u2, _e2Dest] call bcombat_fnc_hop_probe;
[[_e2Plan get "why", count (_e2Plan getOrDefault ["path", []])], ["", 2], format ["E2 the probe should find a corner hop (plan=%1)", _e2Plan]] call BCT_assertEqual;
[([_u2, _e2Dest, "", -1, false] call bcombat_fnc_hop_probe) get "why", "obstacle", "E2 the straight line itself is blocked"] call BCT_assertEqual;
// The closest the runner's centre ever comes to the wall's Geometry box. Rays cannot measure this wall: they pass
// through its long faces (lib/hop.sqf, bcombat_fnc_hop_boxes_clear).
BCT_e2Closest = 99;
BCT_e2At = [];
private _e2Pfh = [{
	params ["_args"];
	_args params ["_u", "_w", "_base"];
	(boundingBoxReal [_w, "Geometry"]) params ["_mn", "_mx"];
	private _m = _w worldToModel (ASLToAGL (getPosASL _u));
	private _dx = (((_mn select 0) - (_m select 0)) max 0) max ((_m select 0) - (_mx select 0));
	private _dy = (((_mn select 1) - (_m select 1)) max 0) max ((_m select 1) - (_mx select 1));
	private _d = sqrt (_dx * _dx + _dy * _dy);
	if (_d < BCT_e2Closest) then {
		BCT_e2Closest = _d;
		BCT_e2At = [(getPosATL _u) vectorDiff _base, getDir _u, ((_u getVariable ["bcombat_hop", createHashMap]) getOrDefault ["leg", -1])];
	};
}, 0, [_u2, _w2, _e2Base]] call CBA_fnc_addPerFrameHandler;
[[_u2, _e2Dest, "incoming fire"] call _startCover, "E2 the cover task should start"] call BCT_assertTrue;
private _e2Done = [{ !([_u2] call bcombat_fnc_has_task) }, 12, 0.05] call BCT_waitUntil;
[{ vectorMagnitude (velocity _u2) < 0.2 }, 3, 0.05] call BCT_waitUntil;
[_e2Pfh] call CBA_fnc_removePerFrameHandler;
diag_log format ["[BCOMBAT_TEST] INFO test_c3_hop_extensions: E2 corner hop %1, at least %2 m from the wall's box (at %4), rest %3 m from the spot", (_e2Plan getOrDefault ["path", []]) apply { (ASLToAGL _x) vectorDiff _e2Base }, BCT_e2Closest toFixed 2, (_u2 distance2D _e2Dest) toFixed 2, BCT_e2At];
[_e2Done && { [_u2, "direct hop", "corner"] call _logHas }, format ["E2 the move should run as a corner hop (log=%1)", [_u2] call _log]] call BCT_assertTrue;
[[_u2, "doMove"] call _logHas, format ["E2 a corner hop that arrives needs no doMove (log=%1)", [_u2] call _log]] call BCT_assertFalse;
// A man's body is about 0.25 m either side of his centre.
[BCT_e2Closest >= 0.25, format ["E2 the runner must keep his body off the wall (closest %1 m)", BCT_e2Closest toFixed 2]] call BCT_assertTrue;
[(_u2 distance2D _e2Dest) <= 1.0, format ["E2 the soldier should stop on the spot (%1 m)", (_u2 distance2D _e2Dest) toFixed 2]] call BCT_assertTrue;
[[_u2] call _restored, "E2 MOVE, PATH and speed must be back"] call BCT_assertTrue;
BCT_e2Closest = nil;

// ============================================================================
// E3: a long move under fire launches, then the doMove takes it on
// ============================================================================
// E3 to E6 are the walks a soldier makes where no route is run. test_steady_travel covers the routes.
private _steady = bcombat_allow_steady_travel;
bcombat_allow_steady_travel = false;
private _e3Dest = _e3Base vectorAdd [24, 0, 0];
// The cover stands beside the spot: only the line's last metres may be blocked.
private _w3 = createVehicle ["Land_Stone_8m_F", _e3Base vectorAdd [24, 1.5, 0], [], 0, "CAN_COLLIDE"];
_cleanup pushBack _w3;
[[_u3, _e3Dest, "incoming fire"] call _startCover, "E3 the cover task should start"] call BCT_assertTrue;
private _e3Launch = [{ [_u3, "doMove", "after launch"] call _logHas }, 8, 0.05] call BCT_waitUntil;
[_e3Launch && { [_u3, "direct hop", "8 m launch"] call _logHas }, format ["E3 the move should launch with an 8 m hop, then doMove (log=%1)", [_u3] call _log]] call BCT_assertTrue;
private _e3HandAt = time;
private _e3HandPos = getPosATL _u3;
[{ _u3 distance2D _e3HandPos > 1 }, 6, 0.05] call BCT_waitUntil;
diag_log format ["[BCOMBAT_TEST] INFO test_c3_hop_extensions: E3 launch ended %1 m along, doMove moved him on after %2 s", (_e3HandPos distance2D _e3Base) toFixed 2, (time - _e3HandAt) toFixed 2];
private _e3Done = [{ !([_u3] call bcombat_fnc_has_task) }, 25, 0.1] call BCT_waitUntil;
[_e3Done && { (_u3 distance2D _e3Dest) <= 2.5 }, format ["E3 the soldier should reach the cover (%1 m, log=%2)", (_u3 distance2D _e3Dest) toFixed 2, [_u3] call _log]] call BCT_assertTrue;
[[_u3, "direct hop", "snap"] call _logHas, format ["E3 a doMove that runs freely must not be snapped (log=%1)", [_u3] call _log]] call BCT_assertFalse;
[[_u3] call _restored, "E3 MOVE, PATH and speed must be back"] call BCT_assertTrue;

// ============================================================================
// E4: no launch toward a wall
// ============================================================================
private _e4Dest = _e4Base vectorAdd [24, 0, 0];
private _w4 = createVehicle ["Land_Stone_8m_F", _e4Base vectorAdd [16, 0, 0], [], 0, "CAN_COLLIDE"];
_w4 setDir 90;
_cleanup pushBack _w4;
[([_u4, _e4Dest] call bcombat_fnc_hop_launch_probe) get "why", "no launch", "E4 the launch probe should refuse a line with a wall across it"] call BCT_assertEqual;
[[_u4, _e4Dest, "incoming fire"] call _startCover, "E4 the cover task should start"] call BCT_assertTrue;
private _e4Moving = [{ [_u4, "doMove"] call _logHas }, 4, 0.05] call BCT_waitUntil;
[_e4Moving && { !([_u4, "direct hop"] call _logHas) }, format ["E4 the move should run as a doMove without a launch (log=%1)", [_u4] call _log]] call BCT_assertTrue;
[_u4] call bcombat_fnc_task_clear;
// Also verify a Land_CncWall4_F (whose long faces can pass rays) fails hop_line_open via hop_boxes_clear.
deleteVehicle _w4;
[{ isNull _w4 }, 2, 0.05] call BCT_waitUntil;
private _w4Cnc = createVehicle ["Land_CncWall4_F", _e4Base vectorAdd [16, 0, 0], [], 0, "CAN_COLLIDE"];
_w4Cnc setDir 90;
_cleanup pushBack _w4Cnc;
[([_u4, _e4Dest] call bcombat_fnc_hop_launch_probe) get "why", "no launch", "E4 a Land_CncWall4_F across the rest of the line must also refuse a launch"] call BCT_assertEqual;

// ============================================================================
// E5: the snap
// ============================================================================
private _e5Dest = _e5Base vectorAdd [20, 0, 0];
// Fire on him throughout: what the snap answers is a doMove under fire (here only its timestamp, no rounds).
private _e5Fire = [{
	params ["_u"];
	_u setVariable ["bcombat_suppression_time", time];
}, 0.5, _u5] call CBA_fnc_addPerFrameHandler;
BCT_e5MaxStep = 0;
BCT_e5Prev = getPosASL _u5;
private _e5StepPfh = [{
	params ["_u"];
	private _p = getPosASL _u;
	private _s = _p distance2D BCT_e5Prev;
	if (_s > BCT_e5MaxStep) then { BCT_e5MaxStep = _s; };
	BCT_e5Prev = _p;
}, 0, _u5] call CBA_fnc_addPerFrameHandler;
// "request": not a launch, which only incoming fire makes.
[[_u5, _e5Dest, "request"] call _startCover, "E5 the cover task should start"] call BCT_assertTrue;
private _e5Snap = [{ [_u5, "direct hop", "snap"] call _logHas }, 20, 0.05] call BCT_waitUntil;
private _e5SnapAt = _u5 distance2D _e5Dest;
[_e5Snap, format ["E5 the doMove under fire should be snapped near the cover (log=%1)", [_u5] call _log]] call BCT_assertTrue;
[_e5SnapAt <= bcombat_hop_snap_dist + 0.5, format ["E5 the snap should start within %1 m of the cover (%2 m)", bcombat_hop_snap_dist, _e5SnapAt toFixed 2]] call BCT_assertTrue;
private _e5Done = [{ !([_u5] call bcombat_fnc_has_task) }, 10, 0.05] call BCT_waitUntil;
[_e5Fire] call CBA_fnc_removePerFrameHandler;
[{ vectorMagnitude (velocity _u5) < 0.2 }, 3, 0.05] call BCT_waitUntil;
sleep 1.0;
[_e5StepPfh] call CBA_fnc_removePerFrameHandler;
diag_log format ["[BCOMBAT_TEST] INFO test_c3_hop_extensions: E5 snap at %1 m, rest %2 m from the spot, maxStep=%3 m", _e5SnapAt toFixed 2, (_u5 distance2D _e5Dest) toFixed 2, BCT_e5MaxStep toFixed 2];
[_e5Done && { (_u5 distance2D _e5Dest) <= 1.0 }, format ["E5 the snapped soldier should arrive (%1 m, log=%2)", (_u5 distance2D _e5Dest) toFixed 2, [_u5] call _log]] call BCT_assertTrue;
[BCT_e5MaxStep <= 1.15, format ["E5 snap must not teleport on handoff or arrival (maxStep=%1 m)", BCT_e5MaxStep toFixed 2]] call BCT_assertTrue;
[[_u5, "direct hop", "launch"] call _logHas, "E5 a request is never launched"] call BCT_assertFalse;
[[_u5] call _restored, "E5 MOVE, PATH and speed must be back"] call BCT_assertTrue;
BCT_e5MaxStep = nil;
BCT_e5Prev = nil;

// ============================================================================
// E7: the same walk back. He is told to stop during the snap, and the snap has ended before the task wakes up again.
// ============================================================================
E7_start = bcombat_fnc_hop_start;
E7_result = "";
bcombat_fnc_hop_start = {
	private _hop = _this call E7_start;
	if (canSuspend && { (_this param [3, []]) isNotEqualTo [] } && { "start" in _hop }) then {
		doStop (_this select 0);
		[{ (_hop get "result") != "" }, 3, 0.02] call BCT_waitUntil;
		E7_result = _hop get "result";
	};
	_hop
};
_e5Fire = [{
	params ["_u"];
	_u setVariable ["bcombat_suppression_time", time];
}, 0.5, _u5] call CBA_fnc_addPerFrameHandler;
[[_u5, _e5Base, "request"] call _startCover, "E7 the cover task should start"] call BCT_assertTrue;
[[{ E7_result != "" }, 20, 0.05] call BCT_waitUntil && { E7_result == "order" }, format ["E7 the snap should end for the order (%1, log=%2)", E7_result, [_u5] call _log]] call BCT_assertTrue;
private _e7Done = [{ !([_u5] call bcombat_fnc_has_task) }, 1, 0.02] call BCT_waitUntil;
[_e5Fire] call CBA_fnc_removePerFrameHandler;
[_e7Done && { [_u5, "none", "order replaced"] call _logHas }, format ["E7 and the task with it (log=%1)", [_u5] call _log]] call BCT_assertTrue;
[currentCommand _u5 == "STOP" && { !([_u5, "move"] call bcombat_fnc_owner_holds) }, format ["E7 the STOP is the mission's (%1)", currentCommand _u5]] call BCT_assertTrue;
E7_result = nil;

// ============================================================================
// E8: a follower, another place to go, and an ATTACK over it
// ============================================================================
private _attacks = +bcombat_engine_attack_commands;
private _waits = [bcombat_allow_steady_travel, bcombat_route_first_wait, bcombat_route_wait, bcombat_route_quiet_wait];
bcombat_fnc_hop_start = {
	private _u = _this select 0;
	private _hop = _this call E7_start;
	if (canSuspend && { _u isEqualTo E8_unit } && { E8_result == "" } && { (_this param [3, []]) isNotEqualTo [] } && { "start" in _hop }) then {
		E8_route = "route" in _hop;
		waitUntil { sleep 0.01; (_hop get "runAt") >= 0 || { (_hop get "result") != "" } };
		_u doMove E8_away;
		[{ (_hop get "result") != "" }, 3, 0.02] call BCT_waitUntil;
		isNil {
			E8_result = _hop get "result";
			E8_calls = [];
			// No ATTACK can be had for a chosen moment, so his MOVE passes for one.
			bcombat_engine_attack_commands = bcombat_engine_attack_commands + ["MOVE"];
		};
		sleep 0.1;
	};
	_hop
};
// Whatever moves, stops or holds a soldier on his way to cover goes through one of these.
private _movers = ["bcombat_fnc_cover_travel", "bcombat_fnc_owner_move_order", "bcombat_fnc_cover_lock"];
E8_movers = _movers apply { missionNamespace getVariable _x };
{
	missionNamespace setVariable [_x, compile format [
		"if ((_this select 0) isEqualTo E8_unit) then { E8_calls pushBack [%1, _this select 1] }; _this call (E8_movers select %2)", str _x, _forEachIndex
	]];
} forEach _movers;
{
	private _case = _x;
	private _base = _e5Base vectorAdd [0, 60 + 40 * _forEachIndex, 0];
	private _lead = [_base vectorAdd [-5, 5, 0]] call _spawnSubject;
	_lead disableAI "PATH";
	private _man = (group _lead) createUnit ["B_Soldier_F", _base, [], 0, "CAN_COLLIDE"];
	_cleanup pushBack _man;
	_man setPosATL _base;
	_man setDir 90;
	_man allowDamage false;
	_man allowFleeing 0;
	{ [[_x, 8] call BCT_waitUnitInit, format ["E8 %1 init", _case]] call BCT_assertTrue; } forEach [_lead, _man];
	_man forceSpeed 0;
	sleep 1;
	_man forceSpeed -1;
	bcombat_allow_steady_travel = _case == "route";
	if (_case == "route") then { bcombat_route_first_wait = 0; bcombat_route_wait = 0; bcombat_route_quiet_wait = 0; };
	E8_unit = _man;
	E8_away = _base vectorAdd [-60, -20, 0];
	E8_result = "";
	E8_route = false;
	E8_calls = [];
	private _fire = [{
		params ["_u"];
		_u setVariable ["bcombat_suppression_time", time];
	}, 0.5, _man] call CBA_fnc_addPerFrameHandler;
	[[_man, _base vectorAdd [20, 0, 0], "request"] call _startCover, format ["E8 %1: the cover task should start", _case]] call BCT_assertTrue;
	[[{ E8_result != "" }, 20, 0.05] call BCT_waitUntil && { E8_result == "order" } && { E8_route isEqualTo (_case == "route") },
		format ["E8 %1: the run should end for the order (%2, route %3, log=%4)", _case, E8_result, E8_route, [_man] call _log]] call BCT_assertTrue;
	[_fire] call CBA_fnc_removePerFrameHandler;
	private _left = _man distance2D E8_away;
	sleep 3;
	private _calls = +E8_calls;
	bcombat_engine_attack_commands = +_attacks;
	[_calls, [], format ["E8 %1: no command after the order (log=%2)", _case, [_man] call _log]] call BCT_assertEqual;
	[!([_man] call bcombat_fnc_has_task) && { !([_man, "move"] call bcombat_fnc_owner_holds) } && { [_man, "none", "order replaced"] call _logHas },
		format ["E8 %1: bCombat let go of him (log=%2)", _case, [_man] call _log]] call BCT_assertTrue;
	private _goes = [{ _man distance2D E8_away < _left - 3 }, 8, 0.1] call BCT_waitUntil;
	[_goes && { currentCommand _man == "MOVE" } && { ((expectedDestination _man) select 0) distance2D E8_away < 1 },
		format ["E8 %1: he goes where he was told (%2, %3, %4 m of %5)", _case, currentCommand _man, expectedDestination _man, _man distance2D E8_away, _left]] call BCT_assertTrue;
	[[_man] call _restored && { isNil { _man getVariable "bcombat_stance" } }, format ["E8 %1: MOVE, PATH, speed and stance must be back", _case]] call BCT_assertTrue;
} forEach ["snap", "route"];
{ missionNamespace setVariable [_x, E8_movers select _forEachIndex]; } forEach _movers;
_waits params ["_wSteady", "_wFirst", "_wNext", "_wQuiet"];
bcombat_allow_steady_travel = _wSteady;
bcombat_route_first_wait = _wFirst;
bcombat_route_wait = _wNext;
bcombat_route_quiet_wait = _wQuiet;
bcombat_fnc_hop_start = E7_start;
{ missionNamespace setVariable [_x, nil]; } forEach ["E7_start", "E8_unit", "E8_away", "E8_result", "E8_route", "E8_calls", "E8_movers"];

// ============================================================================
// E6: 15 m launch stays crouched on short remaining doMove (<= 12 m) without teleporting
// ============================================================================
// Incoming fire always escalates the group to COMBAT, where setUnitPosWeak "Middle" holds crouch during doMove
// (in AWARE, Arma overrides weak crouch and stands up to sprint).
(group _u6) setBehaviour "COMBAT";
private _e6Dest = _e6Base vectorAdd [15, 0, 0];
private _w6 = createVehicle ["Land_Stone_8m_F", _e6Base vectorAdd [15, 1.5, 0], [], 0, "CAN_COLLIDE"];
_cleanup pushBack _w6;
BCT_e6MaxStep = 0;
BCT_e6Prev = getPosASL _u6;
BCT_e6SawCrouchMove = false;
BCT_e6StoodAfterLaunch = false;
private _e6Pfh = [{
	params ["_u"];
	private _p = getPosASL _u;
	private _s = _p distance2D BCT_e6Prev;
	if (_s > BCT_e6MaxStep) then { BCT_e6MaxStep = _s; };
	BCT_e6Prev = _p;
	if (([_u, "moveStance", ""] call bcombat_fnc_cover_field) == "Middle") then {
		BCT_e6SawCrouchMove = true;
		if (stance _u == "STAND") then { BCT_e6StoodAfterLaunch = true; };
	};
}, 0, _u6] call CBA_fnc_addPerFrameHandler;
[[_u6, _e6Dest, "incoming fire"] call _startCover, "E6 the cover task should start"] call BCT_assertTrue;
private _e6Done = [{ !([_u6] call bcombat_fnc_has_task) }, 20, 0.05] call BCT_waitUntil;
sleep 1.0;
[_e6Pfh] call CBA_fnc_removePerFrameHandler;
diag_log format ["[BCOMBAT_TEST] INFO test_c3_hop_extensions: E6 dist=%1 m maxStep=%2 m sawCrouchMove=%3 stood=%4", (_u6 distance2D _e6Dest) toFixed 2, BCT_e6MaxStep toFixed 2, BCT_e6SawCrouchMove, BCT_e6StoodAfterLaunch];
[_e6Done && { [_u6, "direct hop", "8 m launch"] call _logHas } && { [_u6, "doMove", "after launch"] call _logHas }, format ["E6 should launch 8 m then finish with doMove (log=%1)", [_u6] call _log]] call BCT_assertTrue;
[BCT_e6SawCrouchMove && { !BCT_e6StoodAfterLaunch }, format ["E6 post-launch <= 12 m doMove must stay crouched without standing up (saw=%1 stood=%2)", BCT_e6SawCrouchMove, BCT_e6StoodAfterLaunch]] call BCT_assertTrue;
[BCT_e6MaxStep <= 1.15, format ["E6 launch->doMove handoff and arrival must not teleport (maxStep=%1 m)", BCT_e6MaxStep toFixed 2]] call BCT_assertTrue;
[(_u6 distance2D _e6Dest) <= 2.5, format ["E6 should reach the cover (%1 m)", (_u6 distance2D _e6Dest) toFixed 2]] call BCT_assertTrue;
[[_u6] call _restored, "E6 MOVE, PATH and speed must be back"] call BCT_assertTrue;
BCT_e6MaxStep = nil;
BCT_e6Prev = nil;
bcombat_allow_steady_travel = _steady;
BCT_e6SawCrouchMove = nil;
BCT_e6StoodAfterLaunch = nil;

[_cleanup] call BCT_cleanup;
bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
bcombat_allow_cover = _savedAllowCover;
bcombat_allow_smoke_grenades = _savedAllowSmoke;
bcombat_allow_driven_movement = _savedAllowHop;
bcombat_allowed_sides = _savedSides;
