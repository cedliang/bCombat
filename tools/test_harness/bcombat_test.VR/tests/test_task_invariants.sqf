// Contract & regression test: task/stop preemption, handoff, cleanup invariants,
// and regressions for Leads #1, #2, #3, #5, #6, #7, #8, #9.

private _savedEnable = bcombat_enable;
private _savedDegrade = bcombat_degradation_distance;
private _savedDangerMax = bcombat_danger_max_distance;
private _savedOverwatch = bcombat_stop_overwatch;
private _savedOverwatchMode = bcombat_stop_overwatch_mode;
private _savedCoverRadius = bcombat_cover_radius;
private _savedAllowSmoke = bcombat_allow_smoke_grenades;

bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;

private _cleanupObjs = [];
private _cleanupUnits = [];

// =========================================================================
// 1. Lead #1: Mid-cover-sprint !is_ai_unit exit must never strand in STOP
//    (bcombat_enable=false, setUnconscious true, setCaptive true)
// =========================================================================
{
	_x params ["_label", "_disableCode", "_restoreCode"];
	private _baseX = 7000 + (_forEachIndex * 40);
	private _grp = createGroup [west, true];
	private _ldr = _grp createUnit ["B_Soldier_F", [_baseX, 5000, 0], [], 0, "NONE"];
	private _sub = _grp createUnit ["B_Soldier_F", [_baseX + 5, 5000, 0], [], 0, "NONE"];
	_ldr allowDamage false;
	_sub allowDamage false;
	_ldr disableAI "MOVE";
	_ldr disableAI "PATH";
	_grp setBehaviour "COMBAT";
	_grp setCombatMode "BLUE";
	_cleanupUnits append [_ldr, _sub, _grp];
	[_ldr, 8] call BCT_waitUnitInit;
	[_sub, 8] call BCT_waitUnitInit;

	_sub doFollow _ldr;
	private _inForm = [{ [_sub] call bcombat_fnc_in_formation }, 3, 0.05] call BCT_waitUntil;
	[_inForm, format ["Lead1(%1): subordinate should start in formation", _label]] call BCT_assertTrue;

	private _coverDest = [_baseX + 35, 5000, 0];
	private _started = [_sub, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_coverDest, objNull, 2]]] call bcombat_fnc_task_set;
	[_started, format ["Lead1(%1): task_move_to_cover should dispatch", _label]] call BCT_assertTrue;
	private _moving = [{ currentCommand _sub == "MOVE" && { getForcedSpeed _sub == 20 } }, 3, 0.05] call BCT_waitUntil;
	[_moving, format ["Lead1(%1): subordinate should enter cover sprint MOVE", _label]] call BCT_assertTrue;

	[_sub] call _disableCode;
	private _exited = [{ !([_sub] call bcombat_fnc_has_task) }, 4, 0.05] call BCT_waitUntil;
	[_exited, format ["Lead1(%1): task_move_to_cover should exit when is_ai_unit becomes false", _label]] call BCT_assertTrue;

	[_sub] call _restoreCode;
	sleep 0.2;
	[currentCommand _sub != "STOP", format ["Lead1(%1): restored unit must not be stranded in STOP (cmd=%2)", _label, currentCommand _sub]] call BCT_assertTrue;
	[[_sub] call bcombat_fnc_can_reposition, format ["Lead1(%1): restored unit must remain reposition-eligible", _label]] call BCT_assertTrue;
	[getForcedSpeed _sub, -1, format ["Lead1(%1): forceSpeed must restore to -1", _label]] call BCT_assertEqual;
	[_sub checkAIFeature "TARGET" && { _sub checkAIFeature "AUTOTARGET" }, format ["Lead1(%1): TARGET/AUTOTARGET must be restored", _label]] call BCT_assertTrue;
	[isNil { _sub getVariable "bcombat_cover_pos" }, format ["Lead1(%1): bcombat_cover_pos must be cleared", _label]] call BCT_assertTrue;
} forEach [
	["bcombat_disable", { bcombat_enable = false; }, { bcombat_enable = true; }],
	["unconscious", { params ["_u"]; _u setUnconscious true; }, { params ["_u"]; _u setUnconscious false; [{ lifeState _u != "INCAPACITATED" }, 3, 0.05] call BCT_waitUntil; }],
	["captive", { (_this select 0) setCaptive true; }, { (_this select 0) setCaptive false; }]
];

// =========================================================================
// 2. Lead #2: Cover hold handoff retained while temporarily unable to rejoin,
//    then released cleanly once unit recovers (disableAI PATH & unconscious+fire exit)
// =========================================================================
private _l2Grp = createGroup [west, true];
private _l2Ldr = _l2Grp createUnit ["B_Soldier_F", [7150, 5000, 0], [], 0, "NONE"];
private _l2Sub = _l2Grp createUnit ["B_Soldier_F", [7155, 5000, 0], [], 0, "NONE"];
private _l2Enemy = [east, [7155, 5055, 0]] call BCT_spawnUnit;
_l2Enemy disableAI "ALL";
_l2Enemy allowDamage false;
removeAllWeapons _l2Enemy;
_l2Ldr allowDamage false;
_l2Sub allowDamage false;
_l2Ldr disableAI "MOVE";
_l2Ldr disableAI "PATH";
_l2Grp setBehaviour "COMBAT";
_l2Grp setCombatMode "BLUE";
_cleanupUnits append [_l2Ldr, _l2Sub, _l2Enemy, _l2Grp];
{ [_x, 8] call BCT_waitUnitInit; } forEach [_l2Ldr, _l2Sub, _l2Enemy];

// 2a. Temporary disableAI "PATH" during cover hold + task_rejoin
doStop _l2Sub;
[{ currentCommand _l2Sub == "STOP" }, 2, 0.05] call BCT_waitUntil;
_l2Sub setVariable ["bcombat_cover_handoff", [_l2Ldr, [7155, 5000, 0], [], time - 1, time + 12]];
_l2Sub disableAI "PATH";
[_l2Sub] call bcombat_fnc_task_rejoin;
[!isNil { _l2Sub getVariable "bcombat_cover_handoff" }, "Lead2a: task_rejoin must retain bcombat_cover_handoff while STOP cannot be released due to PATH lock"] call BCT_assertTrue;
_l2Sub enableAI "PATH";
[_l2Sub] call bcombat_fnc_task_rejoin;
private _l2aReleased = [{ currentCommand _l2Sub != "STOP" && { isNil { _l2Sub getVariable "bcombat_cover_handoff" } } }, 2, 0.05] call BCT_waitUntil;
[_l2aReleased, format ["Lead2a: restoring PATH + task_rejoin must release STOP (cmd=%1 handoff=%2)", currentCommand _l2Sub, _l2Sub getVariable ["bcombat_cover_handoff", "NIL"]]] call BCT_assertTrue;
[[_l2Sub] call bcombat_fnc_can_reposition, "Lead2a: unit must pass can_reposition after cover hold release"] call BCT_assertTrue;

// 2b. Unconscious during concurrent task_fire exit while holding cover
[_l2Sub] call bcombat_fnc_task_clear;
doStop _l2Sub;
[{ currentCommand _l2Sub == "STOP" }, 2, 0.05] call BCT_waitUntil;
_l2Sub setVariable ["bcombat_cover_handoff", [_l2Ldr, [7155, 5000, 0], [], time - 1, time + 12]];
_l2Grp setCombatMode "YELLOW";
_l2Sub setUnitCombatMode "YELLOW";
[{ [_l2Sub] call bcombat_fnc_may_open_fire }, 2, 0.05] call BCT_waitUntil;
_l2Sub reveal [_l2Enemy, 4];
private _l2FireOk = [_l2Sub, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_l2Enemy, 2]] call bcombat_fnc_task_set;
[_l2FireOk, format ["Lead2b: task_fire should start while holding cover (mayFire=%1 task=%2 prio=%3)", [_l2Sub] call bcombat_fnc_may_open_fire, [_l2Sub] call bcombat_fnc_task_get_name, (_l2Sub getVariable ["bcombat_task", []]) param [2, -1]]] call BCT_assertTrue;
sleep 0.15;
_l2Sub setUnconscious true;
private _l2FireExited = [{ !([_l2Sub] call bcombat_fnc_has_task) }, 3, 0.05] call BCT_waitUntil;
[_l2FireExited, "Lead2b: task_fire should exit when unit becomes unconscious"] call BCT_assertTrue;
[!isNil { _l2Sub getVariable "bcombat_cover_handoff" }, "Lead2b: task_fire exit while unconscious must retain bcombat_cover_handoff while STOP persists"] call BCT_assertTrue;
_l2Sub setUnconscious false;
[{ lifeState _l2Sub != "INCAPACITATED" && { [_l2Sub] call bcombat_fnc_is_ai_unit } }, 3, 0.05] call BCT_waitUntil;
[_l2Sub] call bcombat_fnc_task_rejoin;
private _l2bReleased = [{ currentCommand _l2Sub != "STOP" && { isNil { _l2Sub getVariable "bcombat_cover_handoff" } } }, 2, 0.05] call BCT_waitUntil;
[_l2bReleased, format ["Lead2b: reviving + task_rejoin must release STOP cleanly (cmd=%1 handoff=%2)", currentCommand _l2Sub, _l2Sub getVariable ["bcombat_cover_handoff", "NIL"]]] call BCT_assertTrue;
[[_l2Sub] call bcombat_fnc_can_reposition, "Lead2b: revived unit must pass can_reposition"] call BCT_assertTrue;
_l2Grp setCombatMode "BLUE";

// 2c/2d. Leaving bCombat's scope during a real cover hold releases the hold's STOP through the maintenance
// loop, instead of keeping it until bCombat takes the unit back (invariant 3): bcombat_enable = false, and a
// mission that drops the unit from bcombat_allowed_units.
private _savedAllowedUnits = +bcombat_allowed_units;
{
	_x params ["_label", "_baseX", "_leaveCode", "_returnCode"];
	private _grp = createGroup [west, true];
	private _ldr = _grp createUnit ["B_Soldier_F", [_baseX, 3000, 0], [], 0, "NONE"];
	private _sub = _grp createUnit ["B_Soldier_F", [_baseX + 4, 3000, 0], [], 0, "NONE"];
	{ _x allowDamage false; } forEach [_ldr, _sub];
	_ldr disableAI "MOVE";
	_ldr disableAI "PATH";
	_grp setBehaviour "COMBAT";
	_grp setCombatMode "BLUE";
	_cleanupUnits append [_ldr, _sub, _grp];
	{ [_x, 8] call BCT_waitUnitInit; } forEach [_ldr, _sub];
	_sub doFollow _ldr;
	[{ [_sub] call bcombat_fnc_in_formation }, 3, 0.05] call BCT_waitUntil;

	private _coverPos = [_baseX + 4, 3008, 0];
	private _started = [_sub, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_coverPos, objNull, 2]]] call bcombat_fnc_task_set;
	[_started, format ["Lead2%1: task_move_to_cover should dispatch", _label]] call BCT_assertTrue;
	// Reserve the spot as evasive cover does, so the release can be checked.
	[_sub, _coverPos, 45] call bcombat_fnc_cover_blacklist_add;
	private _holding = [{
		!([_sub] call bcombat_fnc_has_task)
		&& { currentCommand _sub == "STOP" }
		&& { ((_sub getVariable ["bcombat_cover_handoff", []]) param [3, -1]) > 0 }
	}, 15, 0.05] call BCT_waitUntil;
	[_holding, format ["Lead2%1: subordinate should reach a cover hold (cmd=%2 handoff=%3)", _label, currentCommand _sub, _sub getVariable ["bcombat_cover_handoff", "NIL"]]] call BCT_assertTrue;

	if (_holding) then {
		[_sub] call _leaveCode;
		private _t0 = time;
		// One maintenance cycle plus margin; the hold itself would last 3-6 s or more under suppression.
		private _released = [{ currentCommand _sub != "STOP" && { isNil { _sub getVariable "bcombat_cover_handoff" } } }, bcombat_features_clock + 3, 0.1] call BCT_waitUntil;
		[_released, format ["Lead2%1: leaving bCombat's scope must release the hold's STOP within one maintenance cycle (after %2 s cmd=%3 handoff=%4)", _label, time - _t0, currentCommand _sub, _sub getVariable ["bcombat_cover_handoff", "NIL"]]] call BCT_assertTrue;
		[!([group _sub, AGLToASL _coverPos] call bcombat_fnc_cover_is_reserved), format ["Lead2%1: the released hold must free its cover reservation", _label]] call BCT_assertTrue;
		[_sub] call _returnCode;
		sleep 1;
		[currentCommand _sub != "STOP", format ["Lead2%1: taking the unit back must not restore the released STOP (cmd=%2)", _label, currentCommand _sub]] call BCT_assertTrue;
	};
	[_sub] call _returnCode;
} forEach [
	["c(disable)", 6500, { bcombat_enable = false; }, { bcombat_enable = true; }],
	["d(allowedUnits)", 6600, { bcombat_allowed_units = [objNull]; }, { bcombat_allowed_units = +_savedAllowedUnits; }]
];
bcombat_allowed_units = +_savedAllowedUnits;

// =========================================================================
// 3. Lead #3: unstuck_unit must not strand subordinates in STOP during dead-leader window
// =========================================================================
private _l3Grp = createGroup [west, true];
private _l3Ldr = _l3Grp createUnit ["B_Soldier_F", [7220, 5000, 0], [], 0, "NONE"];
private _l3Mate = _l3Grp createUnit ["B_Soldier_F", [7224, 5000, 0], [], 0, "NONE"];
private _l3Sub = _l3Grp createUnit ["B_Soldier_F", [7228, 5000, 0], [], 0, "NONE"];
_l3Grp setBehaviour "COMBAT";
_l3Grp setCombatMode "BLUE";
_cleanupUnits append [_l3Ldr, _l3Mate, _l3Sub, _l3Grp];
{ [_x, 8] call BCT_waitUnitInit; } forEach [_l3Ldr, _l3Mate, _l3Sub];

private _l3Wp = _l3Grp addWaypoint [[7420, 5000, 0], 0];
_l3Wp setWaypointType "MOVE";
_l3Grp setCurrentWaypoint _l3Wp;
_l3Mate doMove [7420, 5000, 0];
_l3Sub doMove [7420, 5000, 0];
sleep 0.25;
_l3Ldr setDamage 1;
[{ !alive _l3Ldr }, 3, 0.05] call BCT_waitUntil;
// Force stationary velocity and invoke unstuck_unit while leader is dead.
_l3Sub setVelocity [0, 0, 0];
[_l3Sub] call bcombat_fnc_unstuck_unit;
sleep 0.2;
[currentCommand _l3Sub != "STOP", format ["Lead3: unstuck_unit during dead-leader window must not strand subordinate in STOP (cmd=%1)", currentCommand _l3Sub]] call BCT_assertTrue;
[[_l3Sub] call bcombat_fnc_can_reposition, "Lead3: subordinate must remain reposition-eligible after unstuck_unit"] call BCT_assertTrue;

// =========================================================================
// 4. Lead #5: INCAPACITATED unit excluded by bcombat_fnc_is_ai_unit
// =========================================================================
private _l5Unit = [west, [7280, 5000, 0]] call BCT_spawnUnit;
_l5Unit allowDamage false;
_cleanupUnits pushBack _l5Unit;
[_l5Unit, 8] call BCT_waitUnitInit;
[[_l5Unit] call bcombat_fnc_is_ai_unit, "Lead5: conscious AI unit should pass is_ai_unit"] call BCT_assertTrue;
_l5Unit setUnconscious true;
[{ lifeState _l5Unit == "INCAPACITATED" }, 2, 0.05] call BCT_waitUntil;
[lifeState _l5Unit, "INCAPACITATED", "Lead5: unit should enter INCAPACITATED lifeState"] call BCT_assertEqual;
[[_l5Unit] call bcombat_fnc_is_ai_unit, "Lead5: INCAPACITATED unit must fail bcombat_fnc_is_ai_unit"] call BCT_assertFalse;
_l5Unit setUnconscious false;

// =========================================================================
// 5. Lead #6: bcombat_fnc_stop respects can_reposition & never strands on overwatch exit
// =========================================================================
bcombat_stop_overwatch = true;
bcombat_stop_overwatch_mode = 1;

private _l6Grp = createGroup [west, true];
private _l6Ldr = _l6Grp createUnit ["B_Soldier_F", [7340, 5000, 0], [], 0, "NONE"];
private _l6Sub = _l6Grp createUnit ["B_Soldier_F", [7345, 5000, 0], [], 0, "NONE"];
private _l6Sub2 = _l6Grp createUnit ["B_Soldier_F", [7340, 4995, 0], [], 0, "NONE"];
_l6Ldr allowDamage false;
_l6Sub allowDamage false;
_l6Sub2 allowDamage false;
_l6Ldr disableAI "MOVE";
_l6Sub2 disableAI "MOVE";
_l6Grp setBehaviour "COMBAT";
_l6Grp setCombatMode "BLUE";
_cleanupUnits append [_l6Ldr, _l6Sub, _l6Sub2, _l6Grp];
{ [_x, 8] call BCT_waitUnitInit; } forEach [_l6Ldr, _l6Sub, _l6Sub2];

// 5a. PATH-locked unit must not be stopped by bcombat_fnc_stop
_l6Sub disableAI "PATH";
[_l6Sub, 5, 10, 3, 50] call bcombat_fnc_stop;
[[_l6Sub] call bcombat_fnc_is_stopped, "Lead6a: bcombat_fnc_stop must ignore PATH-disabled unit"] call BCT_assertFalse;
[getForcedSpeed _l6Sub, -1, "Lead6a: bcombat_fnc_stop must not apply forceSpeed 0 to PATH-disabled unit"] call BCT_assertEqual;
[currentCommand _l6Sub != "STOP", "Lead6a: bcombat_fnc_stop must not issue doStop to PATH-disabled unit"] call BCT_assertTrue;
_l6Sub enableAI "PATH";

// 5b. Overwatch stop + bcombat_enable=false -> true must not strand in STOP
_l6Sub doFollow _l6Ldr;
[{ [_l6Sub] call bcombat_fnc_in_formation }, 3, 0.05] call BCT_waitUntil;
_l6Sub setVariable ["bcombat_suppression_level", 0];
[_l6Sub, 5, 10, 3, 50] call bcombat_fnc_stop;
[[_l6Sub] call bcombat_fnc_is_stopped, "Lead6b: mobile subordinate should enter bcombat_fnc_stop"] call BCT_assertTrue;
bcombat_enable = false;
private _l6bDone = [{ !([_l6Sub] call bcombat_fnc_is_stopped) }, 3, 0.05] call BCT_waitUntil;
[_l6bDone, "Lead6b: stop_loop should exit when bcombat_enable becomes false"] call BCT_assertTrue;
bcombat_enable = true;
sleep 0.2;
[currentCommand _l6Sub != "STOP", format ["Lead6b: overwatch stop exit on bcombat_enable=false must not strand in STOP (cmd=%1)", currentCommand _l6Sub]] call BCT_assertTrue;
[getForcedSpeed _l6Sub, -1, "Lead6b: forceSpeed must restore to -1"] call BCT_assertEqual;
[[_l6Sub] call bcombat_fnc_can_reposition, "Lead6b: subordinate must stay reposition-eligible"] call BCT_assertTrue;

// 5c. Overwatch stop + dead leader must not strand in STOP
_l6Sub doFollow _l6Ldr;
[{ [_l6Sub] call bcombat_fnc_in_formation }, 3, 0.05] call BCT_waitUntil;
[_l6Sub, 5, 10, 3, 50] call bcombat_fnc_stop;
_l6Ldr allowDamage true;
_l6Ldr setDamage 1;
[{ !alive _l6Ldr }, 3, 0.05] call BCT_waitUntil;
[_l6Sub] call bcombat_fnc_stop_clear;
_l6Grp selectLeader _l6Sub2;
sleep 0.2;
[currentCommand _l6Sub != "STOP", format ["Lead6c: overwatch stop cleared during dead-leader window must not strand in STOP (cmd=%1)", currentCommand _l6Sub]] call BCT_assertTrue;
[[_l6Sub] call bcombat_fnc_can_reposition, "Lead6c: subordinate must stay reposition-eligible after dead-leader stop_clear"] call BCT_assertTrue;

// =========================================================================
// 6. Lead #7: task_move_to_cover must never capture [0,0,0] as _priorMove
// =========================================================================
private _l7Grp = createGroup [west, true];
private _l7Ldr = _l7Grp createUnit ["B_Soldier_F", [7420, 5000, 0], [], 0, "NONE"];
private _l7Sub = _l7Grp createUnit ["B_Soldier_F", [7425, 5000, 0], [], 0, "NONE"];
_l7Ldr allowDamage false;
_l7Sub allowDamage false;
_l7Ldr disableAI "MOVE";
_l7Grp setBehaviour "COMBAT";
_l7Grp setCombatMode "BLUE";
_cleanupUnits append [_l7Ldr, _l7Sub, _l7Grp];
{ [_x, 8] call BCT_waitUnitInit; } forEach [_l7Ldr, _l7Sub];

_l7Sub doMove [0, 0, 0];
[{ currentCommand _l7Sub == "MOVE" }, 2, 0.05] call BCT_waitUntil;
private _l7Started = [_l7Sub, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[[7440, 5000, 0], objNull, 2]]] call bcombat_fnc_task_set;
[_l7Started, "Lead7: task_move_to_cover should dispatch"] call BCT_assertTrue;
private _l7HandoffReady = [{ !isNil { _l7Sub getVariable "bcombat_cover_handoff" } }, 3, 0.05] call BCT_waitUntil;
[_l7HandoffReady, "Lead7: task_move_to_cover should record bcombat_cover_handoff"] call BCT_assertTrue;
if (_l7HandoffReady) then {
	private _l7Handoff = _l7Sub getVariable "bcombat_cover_handoff";
	[(_l7Handoff select 2) isEqualTo [], format ["Lead7: [0,0,0] expectedDestination must not be stored as _priorMove (got %1)", _l7Handoff select 2]] call BCT_assertTrue;
	[!isNull (_l7Handoff select 0), format ["Lead7: subordinate must still capture squad anchor when [0,0,0] move is rejected (handoff=%1)", _l7Handoff]] call BCT_assertTrue;
};
[_l7Sub] call bcombat_fnc_task_clear;

// =========================================================================
// 7. Lead #8: bcombat_fnc_soundalert passes absolute (time + ...) deadlines
// =========================================================================
private _l8Listener = [west, [7500, 5000, 0]] call BCT_spawnUnit;
private _l8Shooter = [east, [7580, 5000, 0]] call BCT_spawnUnit;
{
	_x allowDamage false;
	_x disableAI "MOVE";
	_x disableAI "AUTOTARGET";
	(group _x) setCombatMode "BLUE";
} forEach [_l8Listener, _l8Shooter];
_l8Listener setDir 270;
(group _l8Listener) setBehaviour "SAFE";
_cleanupUnits append [_l8Listener, _l8Shooter];
{ [_x, 8] call BCT_waitUnitInit; } forEach [_l8Listener, _l8Shooter];

private _tBeforeSound = time;
[_l8Shooter, objNull, getPosATL _l8Shooter, 200] call bcombat_fnc_soundalert;
private _midDl = _l8Listener getVariable ["bcombat_suppression_timeout_mid", -1];
private _maxDl = _l8Listener getVariable ["bcombat_suppression_timeout_max", -1];
[_midDl >= (_tBeforeSound + 4.9), format ["Lead8: soundalert timeout_mid (%1) should be absolute time + 5..15 (now=%2)", _midDl, _tBeforeSound]] call BCT_assertTrue;
[_maxDl >= (_tBeforeSound + 29.9), format ["Lead8: soundalert timeout_max (%1) should be absolute time + 30..60 (now=%2)", _maxDl, _tBeforeSound]] call BCT_assertTrue;
[_l8Listener] call bcombat_fnc_suppression_end;

// =========================================================================
// 8. Lead #9: task_move_to_cover early exit releases react_cover blacklist entry
// =========================================================================
private _l9Unit = [west, [7560, 5000, 0]] call BCT_spawnUnit;
private _l9Enemy = [east, [7620, 5000, 0]] call BCT_spawnUnit;
private _l9Wall = createVehicle ["Land_Stone_8m_F", [7572, 5000, 0], [], 0, "CAN_COLLIDE"];
_cleanupObjs pushBack _l9Wall;
_l9Enemy disableAI "ALL";
_l9Enemy allowDamage false;
_l9Unit allowDamage false;
(group _l9Unit) setBehaviour "COMBAT";
(group _l9Unit) setCombatMode "BLUE";
_cleanupUnits append [_l9Unit, _l9Enemy];
{ [_x, 8] call BCT_waitUnitInit; } forEach [_l9Unit, _l9Enemy];
_l9Unit reveal [_l9Enemy, 4];
bcombat_cover_radius = [30, 0];

private _l9Dispatched = false;
isNil {
	_l9Unit setVariable ["bcombat_move_to_cover_checktime", -999];
	_l9Unit setVariable ["bcombat_suppression_level", 40];
	_l9Dispatched = [_l9Unit, _l9Enemy, true, 60, 0] call bcombat_fnc_react_cover;
	// Disable COVER atomically before the spawned task_move_to_cover runs line 1 (early exit L709-715).
	_l9Unit disableAI "COVER";
};
[_l9Dispatched, "Lead9: react_cover should dispatch task_move_to_cover"] call BCT_assertTrue;
private _l9Exited = [{ !([_l9Unit] call bcombat_fnc_has_task) }, 3, 0.05] call BCT_waitUntil;
[_l9Exited, "Lead9: task_move_to_cover should exit immediately on early COVER disable"] call BCT_assertTrue;
[(group _l9Unit) getVariable ["bcombat_cover_blacklist", []], [], "Lead9: early exit of task_move_to_cover must release cover blacklist reservation"] call BCT_assertEqual;
_l9Unit enableAI "COVER";

// =========================================================================
// 9. Preemption, mission-lock preservation, mid-rotation throw cancel,
//    vehicle mount & joinSilent cleanup, and suppression PFH drain
// =========================================================================
private _pUnit = [west, [7650, 5000, 0]] call BCT_spawnUnit;
private _pEnemy = [east, [7650, 5050, 0]] call BCT_spawnUnit;
private _pFence = createVehicle ["Land_BagFence_Long_F", [7650, 5001.2, 0], [], 0, "CAN_COLLIDE"];
_pFence setDir 0;
_cleanupObjs pushBack _pFence;
_pEnemy disableAI "ALL";
_pEnemy allowDamage false;
removeAllWeapons _pEnemy;
_pUnit allowDamage false;
_pUnit allowFleeing 0;
_pUnit disableAI "AUTOCOMBAT";
_pUnit disableAI "FSM";
(group _pUnit) setBehaviour "COMBAT";
(group _pUnit) setCombatMode "YELLOW";
_cleanupUnits append [_pUnit, _pEnemy];
{ [_x, 8] call BCT_waitUnitInit; } forEach [_pUnit, _pEnemy];
_pUnit reveal [_pEnemy, 4];

// 9a. Mission disableAI "TARGET" + forceSpeed 2 preserved across task_fire -> task_throw preemption
_pUnit disableAI "TARGET";
_pUnit forceSpeed 2;
_pUnit setDir 0;
[_pUnit, 1, 40, time + 20, time + 30, time + 45, _pEnemy] call bcombat_fnc_fsm_trigger;
[{ stance _pUnit == "CROUCH" }, 4, 0.05] call BCT_waitUntil;

private _pFire = [_pUnit, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_pEnemy, 2]] call bcombat_fnc_task_set;
[_pFire, "9a: task_fire should start"] call BCT_assertTrue;
private _pPeeked = [{ (_pUnit getVariable ["bcombat_peek_stance", ""]) == "Up" }, 4, 0.05] call BCT_waitUntil;
[_pPeeked, "9a: suppressed unit behind bag fence should enter peek before preemption"] call BCT_assertTrue;

// Preempt active peeking task_fire with task_throw (frag)
if !("HandGrenade" in magazines _pUnit) then { _pUnit addMagazine "HandGrenade"; };
private _pSavedWep = primaryWeapon _pUnit;
_pUnit setDir 180; // Force 180-deg lookat rotation in task_throw
private _pPreemptThrow = [_pUnit, "bcombat_fnc_task_throw", bcombat_task_prio_throw, [_pEnemy, "frag"]] call bcombat_fnc_task_set;
[_pPreemptThrow, "9a: task_throw should preempt task_fire"] call BCT_assertTrue;
[isNil { _pUnit getVariable "bcombat_peek_stance" }, "9a: preempting task_fire must clear bcombat_peek_stance"] call BCT_assertTrue;
[isNil { _pUnit getVariable "bcombat_fire_stopped" }, "9a: preempting task_fire must clear bcombat_fire_stopped"] call BCT_assertTrue;

// Interrupt task_throw mid-rotation / mid-reload via task_clear
private _pThrowLock = [{ !isNil { _pUnit getVariable "bcombat_throw_override" } }, 3, 0.02] call BCT_waitUntil;
[_pThrowLock, "9a: task_throw should set bcombat_throw_override"] call BCT_assertTrue;
sleep 0.3;
[_pUnit] call bcombat_fnc_task_clear;
[isNil { _pUnit getVariable "bcombat_throw_override" }, "9a: clearing interrupted task_throw must clear bcombat_throw_override"] call BCT_assertTrue;
[isNil { _pUnit getVariable "bcombat_rotating" }, "9a: clearing interrupted task_throw must clear bcombat_rotating"] call BCT_assertTrue;
[isNil { _pUnit getVariable "bcombat_task_saved_weapon" }, "9a: clearing interrupted task_throw must clear bcombat_task_saved_weapon"] call BCT_assertTrue;
[_pUnit checkAIFeature "TARGET", "9a: mission disableAI TARGET must be preserved across task_fire -> task_throw cleanup"] call BCT_assertFalse;
[_pUnit checkAIFeature "AUTOTARGET", "9a: AUTOTARGET must be restored after task_throw cleanup"] call BCT_assertTrue;
[getForcedSpeed _pUnit, 2, "9a: mission forceSpeed 2 must be preserved across task_fire -> task_throw cleanup"] call BCT_assertEqual;
private _pWepBack = [{ currentWeapon _pUnit == _pSavedWep }, 2, 0.05] call BCT_waitUntil;
[_pWepBack, "9a: original primary weapon must be restored after interrupted task_throw"] call BCT_assertTrue;
[_pUnit] call bcombat_fnc_suppression_end;
_pUnit enableAI "TARGET";
_pUnit forceSpeed -1;

// 9b. Mid-task vehicle mount and joinSilent during task_move_to_cover
private _mUnit = [west, [7720, 5000, 0]] call BCT_spawnUnit;
private _mVeh = createVehicle ["C_Offroad_01_F", [7715, 5000, 0], [], 0, "NONE"];
private _mOtherGrp = createGroup [west, true];
_cleanupObjs pushBack _mVeh;
_cleanupUnits append [_mUnit, _mOtherGrp];
_mUnit allowDamage false;
(group _mUnit) setBehaviour "COMBAT";
(group _mUnit) setCombatMode "BLUE";
[_mUnit, 8] call BCT_waitUnitInit;

[_mUnit, [7760, 5000, 0], 30] call bcombat_fnc_cover_blacklist_add;
private _mOldGrp = group _mUnit;
private _mCov = [_mUnit, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[[7760, 5000, 0], objNull, 2]]] call bcombat_fnc_task_set;
[_mCov, "9b: move_to_cover should start before vehicle mount"] call BCT_assertTrue;
[{ getForcedSpeed _mUnit == 20 }, 3, 0.05] call BCT_waitUntil;
[_mUnit] joinSilent _mOtherGrp;
_mUnit moveInCargo _mVeh;
private _mExited = [{ !([_mUnit] call bcombat_fnc_has_task) }, 3, 0.05] call BCT_waitUntil;
[_mExited, "9b: move_to_cover should exit promptly on vehicle mount"] call BCT_assertTrue;
[getForcedSpeed _mUnit, -1, "9b: vehicle mount exit must restore forceSpeed -1"] call BCT_assertEqual;
[_mUnit checkAIFeature "TARGET" && { _mUnit checkAIFeature "AUTOTARGET" }, "9b: vehicle mount exit must restore TARGET/AUTOTARGET"] call BCT_assertTrue;
[[_mOldGrp] call bcombat_fnc_cover_blacklist_purge, [], "9b: original group blacklist purge must clear departed unit reservation"] call BCT_assertEqual;
moveOut _mUnit;
unassignVehicle _mUnit;

// 9c. Suppression PFH auto-unregisters cleanly when all tracked units die / delete / end
// Clean up earlier fixtures first so no background unit can re-enter suppression during PFH drain check.
{ if (!isNull _x) then { deleteVehicle _x; }; } forEach _cleanupObjs;
_cleanupObjs = [];
[_cleanupUnits] call BCT_cleanup;
_cleanupUnits = [];
{
	if (!isNull _x) then { [_x] call bcombat_fnc_suppression_end; };
} forEach (+bcombat_suppression_units);
private _pfhClearedBefore = [{ bcombat_suppression_units isEqualTo [] && { bcombat_suppression_pfh == -1 } }, 3, 0.05] call BCT_waitUntil;
[_pfhClearedBefore, "9c: suppression PFH should start idle before multi-unit drain check"] call BCT_assertTrue;

private _pfhA = [west, [7780, 5000, 0]] call BCT_spawnUnit;
private _pfhB = [west, [7785, 5000, 0]] call BCT_spawnUnit;
_cleanupUnits append [_pfhA, _pfhB];
{ [_x, 8] call BCT_waitUnitInit; } forEach [_pfhA, _pfhB];

[_pfhA, 1, 50, time + 10, time + 20, time + 30, objNull] call bcombat_fnc_fsm_trigger;
[_pfhB, 1, 50, time + 10, time + 20, time + 30, objNull] call bcombat_fnc_fsm_trigger;
[bcombat_suppression_pfh != -1, "9c: suppression PFH should register while units are suppressed"] call BCT_assertTrue;
_pfhA setDamage 1;
deleteVehicle _pfhB;
private _pfhDrained = [{ bcombat_suppression_units isEqualTo [] && { bcombat_suppression_pfh == -1 } }, 3, 0.05] call BCT_waitUntil;
[_pfhDrained, format ["9c: suppression PFH should drain and unregister after death/deletion (units=%1 pfh=%2)", count bcombat_suppression_units, bcombat_suppression_pfh]] call BCT_assertTrue;

// Restore globals & clean up all fixtures.
bcombat_enable = _savedEnable;
bcombat_degradation_distance = _savedDegrade;
bcombat_danger_max_distance = _savedDangerMax;
bcombat_stop_overwatch = _savedOverwatch;
bcombat_stop_overwatch_mode = _savedOverwatchMode;
bcombat_cover_radius = _savedCoverRadius;
bcombat_allow_smoke_grenades = _savedAllowSmoke;
bcombat_player_positions_until = -1;

{ if (!isNull _x) then { deleteVehicle _x; }; } forEach _cleanupObjs;
[_cleanupUnits] call BCT_cleanup;
