// Contract & regression test: task/stop preemption, handoff, cleanup invariants,
// and regressions for Leads #1, #2, #3, #5, #6, #7, #8, #9.

private _savedEnable = bcombat_enable;
private _savedDegrade = bcombat_degradation_distance;
private _savedDangerMax = bcombat_danger_max_distance;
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
	[!([_sub] call bcombat_fnc_cover_moving), format ["Lead1(%1): the cover move must be over", _label]] call BCT_assertTrue;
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
[_l2Sub, _l2Ldr, [7155, 5000, 0], [], time - 1, time + 12] call BCT_fakeCoverHold;
_l2Sub disableAI "PATH";
[_l2Sub] call bcombat_fnc_task_rejoin;
[[_l2Sub, "move"] call bcombat_fnc_owner_holds, "Lead2a: task_rejoin must keep the cover hold while STOP cannot be released due to PATH lock"] call BCT_assertTrue;
[_l2Sub] call bcombat_fnc_task_rejoin;
private _l2aRetained = [_l2Sub, "retained"] call BCT_ownerEntries;
[_l2aRetained apply { _x select 5 }, ["PATH lock"], "Lead2a: the decision log should record the retained hold once, naming the PATH lock"] call BCT_assertEqual;
// A new hold logs its retained reason again.
[_l2Sub, _l2Ldr, [7155, 5000, 0], [], time - 1, time + 12] call BCT_fakeCoverHold;
[_l2Sub] call bcombat_fnc_task_rejoin;
[([_l2Sub, "retained"] call BCT_ownerEntries) apply { _x select 5 }, ["PATH lock", "PATH lock"], "Lead2a: a new hold should log its retained reason again"] call BCT_assertEqual;
_l2Sub enableAI "PATH";
[_l2Sub] call bcombat_fnc_task_rejoin;
private _l2aReleased = [{ currentCommand _l2Sub != "STOP" && { !([_l2Sub, "move"] call bcombat_fnc_owner_holds) } }, 2, 0.05] call BCT_waitUntil;
[_l2aReleased, format ["Lead2a: restoring PATH + task_rejoin must release STOP (cmd=%1 handoff=%2)", currentCommand _l2Sub, _l2Sub getVariable ["bcombat_owner", "NIL"]]] call BCT_assertTrue;
private _l2aLast = [_l2Sub] call BCT_ownerLastEntry;
[[_l2aLast param [2, ""], _l2aLast param [4, ""], _l2aLast param [5, ""]], ["released", "doFollow anchor", "threat lost"], format ["Lead2a: the release should name the lost threat (none recorded) and the doFollow (entry=%1)", _l2aLast]] call BCT_assertEqual;
[[_l2Sub] call bcombat_fnc_can_reposition, "Lead2a: unit must pass can_reposition after cover hold release"] call BCT_assertTrue;

// 2b. Unconscious during concurrent task_fire exit while holding cover
[_l2Sub] call bcombat_fnc_task_clear;
doStop _l2Sub;
[{ currentCommand _l2Sub == "STOP" }, 2, 0.05] call BCT_waitUntil;
[_l2Sub, _l2Ldr, [7155, 5000, 0], [], time - 1, time + 12] call BCT_fakeCoverHold;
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
[[_l2Sub, "move"] call bcombat_fnc_owner_holds, "Lead2b: task_fire exit while unconscious must keep the cover hold while STOP persists"] call BCT_assertTrue;
[([_l2Sub] call BCT_ownerLastEntry) param [5, ""], "unconscious", "Lead2b: the decision log should name the unconscious soldier's retained hold"] call BCT_assertEqual;
_l2Sub setUnconscious false;
[{ lifeState _l2Sub != "INCAPACITATED" && { [_l2Sub] call bcombat_fnc_is_ai_unit } }, 3, 0.05] call BCT_waitUntil;
// The revealed enemy stands in view, which keeps a hold until its cap; end the hold at its cap now.
[_l2Sub, time, time] call bcombat_fnc_cover_hold_begin;
[_l2Sub] call bcombat_fnc_task_rejoin;
private _l2bReleased = [{ currentCommand _l2Sub != "STOP" && { !([_l2Sub, "move"] call bcombat_fnc_owner_holds) } }, 2, 0.05] call BCT_waitUntil;
[_l2bReleased, format ["Lead2b: reviving + task_rejoin must release STOP cleanly (cmd=%1 handoff=%2)", currentCommand _l2Sub, _l2Sub getVariable ["bcombat_owner", "NIL"]]] call BCT_assertTrue;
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
		&& { (([_sub] call bcombat_fnc_cover_hold) param [3, -1]) > 0 }
	}, 15, 0.05] call BCT_waitUntil;
	[_holding, format ["Lead2%1: subordinate should reach a cover hold (cmd=%2 handoff=%3)", _label, currentCommand _sub, _sub getVariable ["bcombat_owner", "NIL"]]] call BCT_assertTrue;

	if (_holding) then {
		[_sub] call _leaveCode;
		private _t0 = time;
		// One maintenance cycle plus margin; the hold itself would last at least the soldier's 4-6 s quiet window.
		private _released = [{ currentCommand _sub != "STOP" && { !([_sub, "move"] call bcombat_fnc_owner_holds) } }, bcombat_features_clock + 3, 0.1] call BCT_waitUntil;
		[_released, format ["Lead2%1: leaving bCombat's scope must release the hold's STOP within one maintenance cycle (after %2 s cmd=%3 handoff=%4)", _label, time - _t0, currentCommand _sub, _sub getVariable ["bcombat_owner", "NIL"]]] call BCT_assertTrue;
		private _log = [_sub] call BCT_ownerEntries;
		[_log apply { _x select 2 }, ["requested", "moving", "holding", "released"], format ["Lead2%1: the decision log should record the hold's life (log=%2)", _label, _log]] call BCT_assertEqual;
		private _last = [_sub] call BCT_ownerLastEntry;
		[[_last param [4, ""], _last param [5, ""]], ["doFollow anchor", "out of scope"], format ["Lead2%1: the release should name the scope and the doFollow (entry=%2)", _label, _last]] call BCT_assertEqual;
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

// 2e. The decision log follows a real cover hold to its end, and keeps ten entries. There is no enemy, so
// the hold ends after the soldier's quiet window as "threat lost".
// Level 70 prints each entry, so a formatting error shows up as an RPT script error.
private _l2eSavedDebug = [bcombat_debug_enable, +bcombat_debug_levels];
bcombat_debug_enable = true;
bcombat_debug_levels pushBackUnique 70;
private _l2eGrp = createGroup [west, true];
private _l2eLdr = _l2eGrp createUnit ["B_Soldier_F", [6700, 3000, 0], [], 0, "NONE"];
private _l2eSub = _l2eGrp createUnit ["B_Soldier_F", [6704, 3000, 0], [], 0, "NONE"];
{ _x allowDamage false; } forEach [_l2eLdr, _l2eSub];
_l2eLdr disableAI "MOVE";
_l2eLdr disableAI "PATH";
_l2eGrp setBehaviour "COMBAT";
_l2eGrp setCombatMode "BLUE";
_cleanupUnits append [_l2eLdr, _l2eSub, _l2eGrp];
{ [_x, 8] call BCT_waitUnitInit; } forEach [_l2eLdr, _l2eSub];
_l2eSub doFollow _l2eLdr;
[{ [_l2eSub] call bcombat_fnc_in_formation }, 3, 0.05] call BCT_waitUntil;
private _l2eStarted = [_l2eSub, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[[6704, 3008, 0], objNull, 2]]] call bcombat_fnc_task_set;
[_l2eStarted, "Lead2e: task_move_to_cover should dispatch"] call BCT_assertTrue;
private _l2eHolding = [{ (([_l2eSub] call bcombat_fnc_cover_hold) param [3, -1]) > 0 }, 15, 0.05] call BCT_waitUntil;
[_l2eHolding, format ["Lead2e: the subordinate should reach a cover hold (log=%1)", [_l2eSub] call BCT_ownerEntries]] call BCT_assertTrue;
// The quiet window lasts 4-6 s, and the maintenance tick releases the hold within one more cycle.
private _l2eReleased = [{ !([_l2eSub, "move"] call bcombat_fnc_owner_holds) }, 6 + bcombat_features_clock + 2, 0.1] call BCT_waitUntil;
[_l2eReleased, format ["Lead2e: the hold should expire and be released (cmd=%1 record=%2)", currentCommand _l2eSub, _l2eSub getVariable ["bcombat_owner", "NIL"]]] call BCT_assertTrue;
private _l2eLog = [_l2eSub] call BCT_ownerEntries;
[_l2eLog apply { _x select 2 }, ["requested", "moving", "holding", "released"], format ["Lead2e: the decision log should record the hold's life (log=%1)", _l2eLog]] call BCT_assertEqual;
[_l2eLog apply { _x select 3 }, ["direct", "direct", "direct", "direct"], "Lead2e: every entry should carry the request's trigger"] call BCT_assertEqual;
[(_l2eLog param [2, []]) param [4, ""], "doStop", "Lead2e: the holding entry should record the arrival doStop"] call BCT_assertEqual;
private _l2eLast = [_l2eSub] call BCT_ownerLastEntry;
[[_l2eLast param [4, ""], _l2eLast param [5, ""]], ["doFollow anchor", "threat lost"], format ["Lead2e: the release should name the lost threat and the doFollow (entry=%1)", _l2eLast]] call BCT_assertEqual;
[isNil { _l2eSub getVariable "bcombat_owner" }, format ["Lead2e: a released soldier should keep no owner record (record=%1)", _l2eSub getVariable ["bcombat_owner", "NIL"]]] call BCT_assertTrue;
for "_i" from 1 to 12 do {
	[_l2eSub, "probe", "probe", "none", str _i] call bcombat_fnc_owner_log;
};
private _l2eRing = [_l2eSub] call BCT_ownerEntries;
[[count _l2eRing, (_l2eRing param [0, []]) param [5, ""], (_l2eRing param [9, []]) param [5, ""]], [10, "3", "12"], "Lead2e: the decision log should keep only the newest ten entries"] call BCT_assertEqual;
bcombat_debug_enable = _l2eSavedDebug select 0;
bcombat_debug_levels = _l2eSavedDebug select 1;

// 2f. A soldier who leads its own group resumes its ordered move after a hold. The maintenance tick used to
// run unstuck_unit in the frame of the hand-back's doMove, before the engine had planned it. The soldier was still
// at rest with a DoNotPlan plan, so unstuck ordered it to follow itself and the order was lost.
private _l2fUnit = [west, [6800, 3000, 0]] call BCT_spawnUnit;
_l2fUnit allowDamage false;
(group _l2fUnit) setBehaviour "COMBAT";
(group _l2fUnit) setCombatMode "BLUE";
_cleanupUnits pushBack _l2fUnit;
[_l2fUnit, 8] call BCT_waitUnitInit;
private _l2fGoal = [6800, 3030, 0];
_l2fUnit doMove _l2fGoal;
private _l2fPlanned = [{
	currentCommand _l2fUnit == "MOVE" && { ((expectedDestination _l2fUnit) param [1, ""]) == "LEADER PLANNED" }
}, 3, 0.05] call BCT_waitUntil;
private _l2fStarted = _l2fPlanned && {
	[_l2fUnit, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[[6806, 3004, 0], objNull, 2]]] call bcombat_fnc_task_set
};
[_l2fStarted, format ["Lead2f: the cover move should dispatch from the planned order (cmd=%1 plan=%2)", currentCommand _l2fUnit, expectedDestination _l2fUnit]] call BCT_assertTrue;
private _l2fHolding = _l2fStarted && { [{ (([_l2fUnit] call bcombat_fnc_cover_hold) param [3, -1]) > 0 }, 15, 0.05] call BCT_waitUntil };
[_l2fHolding, format ["Lead2f: the soldier should hold cover (log=%1)", [_l2fUnit] call BCT_ownerEntries]] call BCT_assertTrue;
if (_l2fHolding) then {
	[(([_l2fUnit] call bcombat_fnc_cover_hold) param [2, []]) isNotEqualTo [], "Lead2f: the hold should keep the order to resume"] call BCT_assertTrue;
	private _l2fReleased = [{ !([_l2fUnit, "move"] call bcombat_fnc_owner_holds) }, 6 + bcombat_features_clock + 2, 0.1] call BCT_waitUntil;
	[_l2fReleased, format ["Lead2f: the hold should expire and be released (cmd=%1)", currentCommand _l2fUnit]] call BCT_assertTrue;
	private _l2fLast = [_l2fUnit] call BCT_ownerLastEntry;
	[[_l2fLast param [4, ""], _l2fLast param [5, ""]], ["doMove prior move", "threat lost"], format ["Lead2f: the release should hand the order back (entry=%1)", _l2fLast]] call BCT_assertEqual;
	// The cover spot is 27 m from the goal. Under load the walk has ended up to 4.3 m short (2 of 10 copies), so this
	// asks only that the soldier walked on: before the fix it stayed at the cover spot.
	private _l2fReached = [{ (_l2fUnit distance2D _l2fGoal) < 6 }, 25, 0.1] call BCT_waitUntil;
	[_l2fReached, format ["Lead2f: the soldier should walk on to its order (%1 m away, cmd=%2)", (_l2fUnit distance2D _l2fGoal) toFixed 1, currentCommand _l2fUnit]] call BCT_assertTrue;
};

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
// 5. Lead #6: ending an overwatch fire pause never strands a soldier in STOP, even while the leader is dead.
//    The pause is set up as task_fire_engage sets it (saved speed and TARGET, overwatch flag), so the case does
//    not depend on a live firefight. bCombat switched off during a real pause is test_tasks 12c+.
// =========================================================================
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

_l6Sub doFollow _l6Ldr;
[{ [_l6Sub] call bcombat_fnc_in_formation }, 3, 0.05] call BCT_waitUntil;
[_l6Sub, "bcombat_stop_ai_state", ["TARGET"], true, 0] call bcombat_fnc_save_ai_state;
_l6Sub forceSpeed 0;
_l6Sub setVariable ["bcombat_stop_overwatch", true];
_l6Ldr allowDamage true;
_l6Ldr setDamage 1;
[{ !alive _l6Ldr }, 3, 0.05] call BCT_waitUntil;
[_l6Sub] call bcombat_fnc_stop_clear;
_l6Grp selectLeader _l6Sub2;
sleep 0.2;
[currentCommand _l6Sub != "STOP", format ["Lead6: overwatch pause cleared during dead-leader window must not strand in STOP (cmd=%1)", currentCommand _l6Sub]] call BCT_assertTrue;
[[_l6Sub] call bcombat_fnc_can_reposition, "Lead6: subordinate must stay reposition-eligible after dead-leader stop_clear"] call BCT_assertTrue;
[getForcedSpeed _l6Sub, -1, "Lead6: stop_clear must restore forceSpeed -1"] call BCT_assertEqual;
[_l6Sub checkAIFeature "TARGET", "Lead6: stop_clear must restore TARGET"] call BCT_assertTrue;
[isNil { _l6Sub getVariable "bcombat_stop_overwatch" }, "Lead6: stop_clear must clear the overwatch flag"] call BCT_assertTrue;

// An order the mission gives during such a pause is his. The end of the pause owes him no doFollow: a speed cap never
// took him out of his formation.
[_l6Sub, "bcombat_stop_ai_state", ["TARGET"], true, 0] call bcombat_fnc_save_ai_state;
_l6Sub forceSpeed 0;
_l6Sub setVariable ["bcombat_stop_overwatch", true];
private _l6Goal = [7380, 5030, 0];
_l6Sub doMove _l6Goal;
[{ currentCommand _l6Sub == "MOVE" && { ((expectedDestination _l6Sub) select 0) distance2D _l6Goal < 2 } }, 3, 0.05] call BCT_waitUntil;
[_l6Sub] call bcombat_fnc_stop_clear;
sleep 0.3;
[currentCommand _l6Sub == "MOVE" && { ((expectedDestination _l6Sub) select 0) distance2D _l6Goal < 2 },
	format ["Lead6: a mission's order given during an overwatch pause must outlast it (cmd=%1 plan=%2)", currentCommand _l6Sub, expectedDestination _l6Sub]] call BCT_assertTrue;
[getForcedSpeed _l6Sub, -1, "Lead6: the pause's speed cap must be gone for that order"] call BCT_assertEqual;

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
// MOVE appears one frame before the plan. Exercise the actual zero point,
// since a change from DoNotPlan during dispatch now cancels a launch.
[[{
	currentCommand _l7Sub == "MOVE" && { ((expectedDestination _l7Sub) select [0,2]) isEqualTo [[0,0,0], "LEADER PLANNED"] }
}, 2, 0.05] call BCT_waitUntil, "Lead7: the zero-destination Move should be planned before dispatch"] call BCT_assertTrue;
private _l7Started = [_l7Sub, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[[7440, 5000, 0], objNull, 2]]] call bcombat_fnc_task_set;
[_l7Started, "Lead7: task_move_to_cover should dispatch"] call BCT_assertTrue;
private _l7HandoffReady = [{ [_l7Sub, "move"] call bcombat_fnc_owner_holds }, 3, 0.05] call BCT_waitUntil;
[_l7HandoffReady, "Lead7: task_move_to_cover should record a cover hold"] call BCT_assertTrue;
if (_l7HandoffReady) then {
	private _l7Handoff = [_l7Sub] call bcombat_fnc_cover_hold;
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
private _l9Log = [_l9Unit] call BCT_ownerEntries;
[_l9Log apply { [_x select 2, _x select 3] }, [["requested", "request"], ["abandoned", "request"]], format ["Lead9: the decision log should record the request from react_cover and its early end (log=%1)", _l9Log]] call BCT_assertEqual;
[([_l9Unit] call BCT_ownerLastEntry) param [5, ""], "COVER lock", "Lead9: the abandoned move should name the COVER lock"] call BCT_assertEqual;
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
_pUnit setDir 180; // Force a 180-degree turn in task_throw
private _pPreemptThrow = [_pUnit, "bcombat_fnc_task_throw", bcombat_task_prio_throw, [_pEnemy, "frag"]] call bcombat_fnc_task_set;
[_pPreemptThrow, "9a: task_throw should preempt task_fire"] call BCT_assertTrue;
[isNil { _pUnit getVariable "bcombat_peek_stance" }, "9a: preempting task_fire must clear bcombat_peek_stance"] call BCT_assertTrue;
[isNil { _pUnit getVariable "bcombat_fire_stopped" }, "9a: preempting task_fire must clear bcombat_fire_stopped"] call BCT_assertTrue;

// Interrupt task_throw mid-turn / mid-load via task_clear
private _pThrowLock = [{ !isNil { _pUnit getVariable "bcombat_throw_override" } }, 3, 0.02] call BCT_waitUntil;
[_pThrowLock, "9a: task_throw should set bcombat_throw_override"] call BCT_assertTrue;
sleep 0.3;
[_pUnit] call bcombat_fnc_task_clear;
[isNil { _pUnit getVariable "bcombat_throw_override" }, "9a: clearing interrupted task_throw must clear bcombat_throw_override"] call BCT_assertTrue;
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
bcombat_cover_radius = _savedCoverRadius;
bcombat_allow_smoke_grenades = _savedAllowSmoke;
bcombat_player_positions_until = -1;

{ if (!isNull _x) then { deleteVehicle _x; }; } forEach _cleanupObjs;
[_cleanupUnits] call BCT_cleanup;
