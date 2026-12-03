// Initiative in lulls: after a quiet spell a soldier who knows where the enemy is takes one short action
// (fire, suppress, peek shift, hand-back), yields to every mission lock, and leaves no AI state behind.
// The maintenance sweep is kept out of the way (bcombat_allow_initiative stays false outside the atomic
// direct calls below) so each assertion sees exactly one decision.

private _savedDetail = bcombat_degradation_distance;
private _savedAllow = bcombat_allow_initiative;
private _savedLull = bcombat_initiative_lull;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_initiative_lull = 4;

// Builds [subject, target, objects]. The target is seen in the open first, then the cover goes up,
// so the subject's knowledge is a fresh personal sighting.
// _walls: [[class, offset from base], ...]; offsets are relative to _base. North is the threat side.
BCT_ini_make = {
	params ["_base", "_walls", "_subOff", "_tgtOff", ["_mode", "YELLOW"]];
	private _sub = [west, _base vectorAdd _subOff] call BCT_spawnUnit;
	private _tgt = [east, _base vectorAdd _tgtOff] call BCT_spawnUnit;
	_tgt allowDamage false;
	_tgt disableAI "ALL";
	removeAllWeapons _tgt;
	_sub allowDamage false;
	_sub allowFleeing 0;
	_sub disableAI "AUTOCOMBAT";
	_sub setDir 0;
	(group _sub) setBehaviour "COMBAT";
	(group _sub) setCombatMode "BLUE";
	[_sub, 8] call BCT_waitUnitInit;
	_sub reveal [_tgt, 4];
	[{ ((_sub targetKnowledge _tgt) select 2) >= 0 }, 6, 0.1] call BCT_waitUntil;
	private _objs = _walls apply {
		private _o = createVehicle [_x select 0, _base vectorAdd (_x select 1), [], 0, "CAN_COLLIDE"];
		_o setDir 0;
		_o
	};
	// Hold fire until the decision itself, so the danger queue and grenades stay out of the fixture.
	_sub setVariable ["BCT_mode", _mode];
	[_sub, _tgt, _objs]
};

// A quiet spell: nothing fired, no incoming fire, no recent task, no suppression, steady temperament.
BCT_ini_quiet = {
	params ["_u"];
	{ _u setVariable [_x, time - 60]; } forEach ["bcombat_fire_time", "bcombat_suppression_time", "bcombat_task_end_time"];
	_u setVariable ["bcombat_initiative", nil];
	_u setVariable ["bcombat_suppression_level", 0];
	_u setVariable ["bcombat_disposition", 0.5];
};

// One atomic decision with the layer switched on and the fixture's combat mode applied.
// _holdAfter puts the group back on hold fire straight after (for cases that must stay inert).
BCT_ini_try = {
	params ["_u", "_tgt", ["_holdAfter", false]];
	private _res = "";
	isNil {
		(group _u) setCombatMode (_u getVariable ["BCT_mode", "YELLOW"]);
		bcombat_allow_initiative = true;
		_res = [_u, _tgt, !isNil { _u getVariable "bcombat_cover_handoff" }] call bcombat_fnc_initiative_try;
		bcombat_allow_initiative = false;
		if (_holdAfter) then { (group _u) setCombatMode "BLUE"; };
	};
	_res
};

BCT_ini_clean = {
	params ["_u", "_label"];
	[getForcedSpeed _u, -1, format ["%1: forceSpeed must not be stranded", _label]] call BCT_assertEqual;
	[_u checkAIFeature "TARGET" && { _u checkAIFeature "AUTOTARGET" }, format ["%1: TARGET/AUTOTARGET must be enabled", _label]] call BCT_assertTrue;
	[currentCommand _u != "STOP", format ["%1: must not be stranded in STOP (cmd=%2)", _label, currentCommand _u]] call BCT_assertTrue;
	[isNil { _u getVariable "bcombat_peek_move" }, format ["%1: bcombat_peek_move must be cleared", _label]] call BCT_assertTrue;
};

private _taskPrio = { params ["_u"]; (_u getVariable ["bcombat_task", []]) param [2, -99] };

// Low barrier (0.78 m): prone the soldier is hidden, crouched it sees over.
private _barrier = [["Land_CncBarrier_F", [0, 0, 0]]];
// Tall wall (8.5 m long, 2.6 m high): the east end is 1.75 m from the subject at [2.5, -1.2]. The target
// stands 50 m north, beyond hand-grenade range, so only a 3 m step east of the subject sees it.
private _wall = [["Land_Stone_8m_F", [0, 0, 0]]];

// -------------------------------------------------------------------------
// 1. fire: a prone soldier behind a low barrier gets a fire task at initiative priority.
// -------------------------------------------------------------------------
([[1000, 7000, 0], _barrier, [0, -1.2, 0], [0, 80, 0]] call BCT_ini_make) params ["_u1", "_t1", "_o1"];
_u1 setUnitPosWeak "Down";
_u1 setVariable ["bcombat_stance", "Down"];
[{ stance _u1 == "PRONE" }, 6, 0.1] call BCT_waitUntil;
// The drop to prone carries the soldier forward; initiative only acts on a soldier standing still.
[{ vectorMagnitude (velocity _u1) < 0.1 }, 4, 0.1] call BCT_waitUntil;
[_u1] call BCT_ini_quiet;
private _r1 = [_u1, _t1] call BCT_ini_try;
[_r1, "fire", format ["fire: prone soldier behind a low barrier should take a fire action (stance=%1)", stance _u1]] call BCT_assertEqual;
[[_u1] call bcombat_fnc_task_get_name, "bcombat_fnc_task_fire", "fire: a fire task should run"] call BCT_assertEqual;
[[_u1] call _taskPrio, bcombat_task_prio_initiative, "fire: the task should run at initiative priority"] call BCT_assertEqual;
// Any reactive trigger outranks it: a normal fire order refreshes it, return fire takes priority.
[[_u1, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_t1, 2]] call bcombat_fnc_task_set, "fire: return fire should preempt or refresh an initiative task"] call BCT_assertTrue;
[[_u1] call _taskPrio, bcombat_task_prio_return_fire, "fire: the refreshed task should carry the reactive priority"] call BCT_assertEqual;
private _ended1 = [{ !([_u1] call bcombat_fnc_has_task) }, 25, 0.2] call BCT_waitUntil;
[_ended1, "fire: the fire task should end on its own"] call BCT_assertTrue;
[_u1, "fire"] call BCT_ini_clean;
// The attempt starts the hysteresis: an immediate second try does nothing.
[_u1] call BCT_ini_quiet;
_u1 setVariable ["bcombat_initiative", [time, 1, "fire"]];
[[_u1, _t1] call BCT_ini_try, "", "fire: a second attempt inside the backoff window should do nothing"] call BCT_assertEqual;
[[_u1, _t1] + _o1] call BCT_cleanup;

// -------------------------------------------------------------------------
// 2. shift: a soldier hidden behind a tall wall walks to its end and engages from there.
// -------------------------------------------------------------------------
([[1300, 7000, 0], _wall, [2.5, -1.2, 0], [0, 50, 0]] call BCT_ini_make) params ["_u2", "_t2", "_o2"];
[{ unitReady _u2 && { vectorMagnitude (velocity _u2) < 0.1 } }, 6, 0.1] call BCT_waitUntil;
[!([_u2, _t2] call bcombat_fnc_is_visible), "shift: fixture subject should start hidden behind the wall"] call BCT_assertTrue;
private _start2 = getPosATL _u2;
[_u2] call BCT_ini_quiet;
private _r2 = [_u2, _t2] call BCT_ini_try;
[_r2, "shift", "shift: hidden soldier with a firing spot along the wall should shift"] call BCT_assertEqual;
[[_u2] call bcombat_fnc_task_get_name, "bcombat_fnc_task_peek", "shift: a peek task should run"] call BCT_assertEqual;
[_u2 checkAIFeature "TARGET" && { _u2 checkAIFeature "AUTOTARGET" }, "shift: a peek walk keeps engine targeting on (C2)"] call BCT_assertTrue;
private _saw2 = [{ [_u2, _t2] call bcombat_fnc_is_visible }, 10, 0.1] call BCT_waitUntil;
[_saw2, format ["shift: the soldier should see the enemy from the peek spot (moved=%1)", (getPosATL _u2) distance2D _start2]] call BCT_assertTrue;
private _peekDone2 = [{ ([_u2] call bcombat_fnc_task_get_name) != "bcombat_fnc_task_peek" }, 8, 0.1] call BCT_waitUntil;
[_peekDone2, "shift: the peek task should end"] call BCT_assertTrue;
// The walk stops as soon as the enemy shows, which can be short of the 1.5 m spot itself.
[(getPosATL _u2) distance2D _start2 > 1.0, format ["shift: the soldier should have moved along the wall (moved=%1)", (getPosATL _u2) distance2D _start2]] call BCT_assertTrue;
[{ !([_u2] call bcombat_fnc_has_task) }, 25, 0.2] call BCT_waitUntil;
[_u2, "shift"] call BCT_ini_clean;
[[_u2, _t2] + _o2] call BCT_cleanup;

// -------------------------------------------------------------------------
// 3. Locks and quiet-spell guards, each on a fresh copy of the shift fixture.
// -------------------------------------------------------------------------
private _lockCases = [
	["path_lock", { params ["_u"]; _u disableAI "PATH"; }],
	["fireweapon_lock", { params ["_u"]; _u disableAI "FIREWEAPON"; }],
	["hold_fire_blue", { params ["_u"]; _u setVariable ["BCT_mode", "BLUE"]; }],
	["hold_fire_green", { params ["_u"]; _u setVariable ["BCT_mode", "GREEN"]; }],
	["mission_dostop", { params ["_u"]; doStop _u; }],
	["mission_forcespeed", { params ["_u"]; _u forceSpeed 0; }],
	// A HOLD waypoint pins the soldier, but firing from where it stands stays allowed.
	// The waypoint itself may walk the leader onto its exact position, so movement is not checked.
	["hold_waypoint", { params ["_u"]; private _wp = (group _u) addWaypoint [getPosATL _u, 0]; _wp setWaypointType "HOLD"; }, ["", "fire"], false],
	["recent_fire", { params ["_u"]; [_u] call BCT_ini_quiet; _u setVariable ["bcombat_fire_time", time]; }],
	["recent_incoming", { params ["_u"]; [_u] call BCT_ini_quiet; _u setVariable ["bcombat_suppression_time", time]; }],
	["suppressed", { params ["_u"]; [_u] call BCT_ini_quiet; _u setVariable ["bcombat_suppression_level", 90]; }],
	["bcombat_disabled", { bcombat_enable = false; }]
];
{
	_x params ["_label", "_apply", ["_allowed", [""]], ["_checkMove", true]];
	([[1600 + _forEachIndex * 300, 7400, 0], _wall, [2.5, -1.2, 0], [0, 50, 0]] call BCT_ini_make) params ["_u", "_t", "_o"];
	[{ unitReady _u && { vectorMagnitude (velocity _u) < 0.1 } }, 6, 0.1] call BCT_waitUntil;
	[_u] call _apply;
	sleep 1;
	[{ vectorMagnitude (velocity _u) < 0.1 }, 4, 0.1] call BCT_waitUntil;
	if !(_label in ["recent_fire", "recent_incoming", "suppressed"]) then { [_u] call BCT_ini_quiet; };
	private _start = getPosATL _u;
	private _res = [_u, _t, true] call BCT_ini_try;
	bcombat_enable = true;
	[_res in _allowed, format ["%1: initiative must not act (got %2)", _label, _res]] call BCT_assertTrue;
	[([_u] call bcombat_fnc_task_get_name) in ["", ["", "bcombat_fnc_task_fire"] select (_res == "fire")], format ["%1: no initiative task should start", _label]] call BCT_assertTrue;
	sleep 1.5;
	if (_checkMove) then {
		[(getPosATL _u) distance2D _start < 0.5, format ["%1: the soldier must not move (moved=%2)", _label, (getPosATL _u) distance2D _start]] call BCT_assertTrue;
	};
	[[_u, _t] + _o] call BCT_cleanup;
} forEach _lockCases;

// Switched off: no decision at all.
([[1000, 7800, 0], _wall, [2.5, -1.2, 0], [0, 50, 0]] call BCT_ini_make) params ["_u3", "_t3", "_o3"];
[_u3] call BCT_ini_quiet;
(group _u3) setCombatMode "YELLOW";
[[_u3, _t3, false] call bcombat_fnc_initiative_try, "", "disabled: bcombat_allow_initiative = false must do nothing"] call BCT_assertEqual;
(group _u3) setCombatMode "BLUE";

// -------------------------------------------------------------------------
// 4. Exit paths: preemption, task_clear (bcombat_enable off / locality), death. All restore state.
// -------------------------------------------------------------------------
[_u3] call BCT_ini_quiet;
[[_u3, _t3] call BCT_ini_try, "shift", "exit: fixture should start a peek shift"] call BCT_assertEqual;
[[_u3, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_t3, 2]] call bcombat_fnc_task_set, "exit: return fire should preempt a peek shift"] call BCT_assertTrue;
[[_u3] call bcombat_fnc_task_get_name, "bcombat_fnc_task_fire", "exit: the preempting fire task should run"] call BCT_assertEqual;
[isNil { _u3 getVariable "bcombat_peek_move" }, "exit: preemption should clear the peek walk"] call BCT_assertTrue;
// Back on hold fire first, so no fresh reactive task is running when the restored state is checked.
(group _u3) setCombatMode "BLUE";
[_u3] call bcombat_fnc_task_clear;
[{ unitReady _u3 && { !([_u3] call bcombat_fnc_has_task) } }, 8, 0.1] call BCT_waitUntil;
[_u3, "exit-preempt"] call BCT_ini_clean;

[_u3] call BCT_ini_quiet;
_u3 setVariable ["bcombat_task_end_time", time - 60];
private _r4 = [_u3, _t3] call BCT_ini_try;
if (_r4 != "") then {
	// Simulated locality loss runs the same clean-up as a transfer to another machine.
	[_u3, false] call bcombat_fnc_on_unit_local;
	[isNil { _u3 getVariable "bcombat_peek_move" }, "exit: locality loss should clear the peek walk"] call BCT_assertTrue;
	[isNil { _u3 getVariable "bcombat_initiative" }, "exit: locality loss should clear initiative state"] call BCT_assertTrue;
	[isNil { _u3 getVariable "bcombat_task_end_time" }, "exit: locality loss should clear the task clock"] call BCT_assertTrue;
	[!isNil { _u3 getVariable "bcombat_disposition" }, "exit: the disposition is identity and survives locality changes"] call BCT_assertTrue;
	[_u3, true] call bcombat_fnc_on_unit_local;
	[_u3, "exit-locality"] call BCT_ini_clean;
};

[[_u3, _t3] + _o3] call BCT_cleanup;

([[1300, 7800, 0], _wall, [2.5, -1.2, 0], [0, 50, 0]] call BCT_ini_make) params ["_u5", "_t5", "_o5"];
[{ unitReady _u5 && { vectorMagnitude (velocity _u5) < 0.1 } }, 6, 0.1] call BCT_waitUntil;
[_u5] call BCT_ini_quiet;
private _r5 = [_u5, _t5] call BCT_ini_try;
if (_r5 == "shift") then {
	_u5 allowDamage true;
	_u5 setDamage 1;
	private _gone = [{ !([_u5] call bcombat_fnc_has_task) }, 5, 0.1] call BCT_waitUntil;
	[_gone, "exit: a peek task should end when the soldier dies"] call BCT_assertTrue;
	[isNil { _u5 getVariable "bcombat_peek_move" }, "exit: death should clear the peek walk"] call BCT_assertTrue;
} else {
	[format ["exit: could not start a peek shift for the death case (got %1)", _r5]] call BCT_fail;
};
[[_u5, _t5] + _o5] call BCT_cleanup;

// -------------------------------------------------------------------------
// 5. handback: a RED lone leader deep behind a long wall, after one fruitless attempt, gets its target back.
//    The same soldier in a YELLOW group does not.
// -------------------------------------------------------------------------
// Two overlapping walls (16 m) leave no firing spot within the 6 m peek-shift reach.
private _longWall = [["Land_Stone_8m_F", [-3.9, 0, 0]], ["Land_Stone_8m_F", [3.9, 0, 0]]];
{
	_x params ["_mode", "_expect"];
	([[1000 + _forEachIndex * 300, 8200, 0], _longWall, [0, -1.2, 0], [0, 60, 0], _mode] call BCT_ini_make) params ["_u", "_t", "_o"];
	[{ unitReady _u && { vectorMagnitude (velocity _u) < 0.1 } }, 6, 0.1] call BCT_waitUntil;
	[_u] call BCT_ini_quiet;
	// Both attempts in one atomic block, so the engine cannot start an attack of its own in between.
	private _first = "";
	private _second = "";
	private _st = [];
	isNil {
		(group _u) setCombatMode _mode;
		bcombat_allow_initiative = true;
		_first = [_u, _t, false] call bcombat_fnc_initiative_try;
		_st = +(_u getVariable ["bcombat_initiative", []]);
		// Back-date the attempt, but keep it after the last contact so it still counts as fruitless.
		_u setVariable ["bcombat_initiative", [time - 50, _st param [1, 1], ""]];
		_second = [_u, _t, false] call bcombat_fnc_initiative_try;
		bcombat_allow_initiative = false;
	};
	[_first, "", format ["handback-%1: nothing else is possible and the first attempt must not hand back", _mode]] call BCT_assertEqual;
	[(_st param [1, 0]) >= 1, format ["handback-%1: the fruitless attempt should be counted", _mode]] call BCT_assertTrue;
	[_second, _expect, format ["handback-%1: second attempt", _mode]] call BCT_assertEqual;
	if (_expect == "handback") then {
		[assignedTarget _u == _t, format ["handback-%1: the engine should hold the target again (assigned=%2)", _mode, assignedTarget _u]] call BCT_assertTrue;
	};
	[[_u, _t] + _o] call BCT_cleanup;
} forEach [["RED", "handback"], ["YELLOW", ""]];

// -------------------------------------------------------------------------
// 6. A stalled engine attack (currentCommand ATTACK, standing silent through a lull): firing from where
//    the soldier stands is allowed, a peek shift is not, because the engine still owns the soldier's moves.
//    The engine reports ATTACK only in RED (probe: YELLOW keeps currentCommand "" even after doTarget), and
//    a RED soldier may fire on its own, so the quiet spell and the decision share one atomic block that
//    first confirms the soldier is in a standing, task-free ATTACK at that instant.
// -------------------------------------------------------------------------
BCT_ini_attack_try = {
	params ["_u", "_t"];
	private _res = "not_ready";
	isNil {
		if (
			currentCommand _u == "ATTACK"
			&& { vectorMagnitude (velocity _u) < 0.5 }
			&& { !([_u] call bcombat_fnc_has_task) }
		) then {
			[_u] call BCT_ini_quiet;
			_res = [_u, _t, true] call BCT_ini_try;
		};
	};
	_res
};
{
	_x params ["_label", "_walls", "_subOff", "_tgtOff", "_prone", "_allowed", "_mustReach"];
	([[2200 + _forEachIndex * 300, 7800, 0], _walls, _subOff, _tgtOff, "RED"] call BCT_ini_make) params ["_u", "_t", "_o"];
	if (_prone) then {
		// PATH off keeps the engine's attack from walking the soldier out from behind the barrier.
		_u disableAI "PATH";
		_u setUnitPosWeak "Down";
		_u setVariable ["bcombat_stance", "Down"];
		[{ stance _u == "PRONE" }, 6, 0.1] call BCT_waitUntil;
	};
	[{ unitReady _u && { vectorMagnitude (velocity _u) < 0.1 } }, 6, 0.1] call BCT_waitUntil;
	(group _u) setCombatMode "RED";
	_u doTarget _t;
	private _res = "not_ready";
	private _deadline = time + 10;
	waitUntil {
		sleep 0.1;
		_res = [_u, _t] call BCT_ini_attack_try;
		(group _u) setCombatMode "RED";
		_res != "not_ready" || { time > _deadline }
	};
	(group _u) setCombatMode "BLUE";
	if (_res == "not_ready") then {
		if (_mustReach) then {
			[format ["attack-%1: fixture never reached a standing, task-free ATTACK (cmd=%2)", _label, currentCommand _u]] call BCT_fail;
		} else {
			// Behind a tall wall the engine does not always keep attacking an unseen target.
			diag_log format ["[BCOMBAT_TEST] INFO attack-%1: fixture never reached ATTACK, case not exercised", _label];
		};
	} else {
		[_res in _allowed, format ["attack-%1: got %2, allowed %3 (stance=%4)", _label, _res, _allowed, stance _u]] call BCT_assertTrue;
		// The engine's own attack may walk the soldier afterwards, so only the decision is checked.
		[([_u] call bcombat_fnc_task_get_name) != "bcombat_fnc_task_peek", format ["attack-%1: no peek walk during an engine attack", _label]] call BCT_assertTrue;
		[isNil { _u getVariable "bcombat_peek_move" }, format ["attack-%1: no peek destination during an engine attack", _label]] call BCT_assertTrue;
	};
	[[_u, _t] + _o] call BCT_cleanup;
} forEach [
	["fire", _barrier, [0, -1.2, 0], [0, 80, 0], true, ["fire"], true],
	["no_shift", _wall, [2.5, -1.2, 0], [0, 50, 0], false, ["", "fire", "suppress"], false]
];
BCT_ini_attack_try = nil;

bcombat_degradation_distance = _savedDetail;
bcombat_allow_initiative = _savedAllow;
bcombat_initiative_lull = _savedLull;
bcombat_player_positions_until = -1;
bcombat_enable = true;
