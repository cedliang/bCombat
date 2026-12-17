// Permissions, orders and release around the posture choice of a cover hold.
//   R1  a mission stance pins the soldier: no rise, it carries on
//   R2  hold fire: no opportunity at all
//   R3  an order while the soldier stands in the peek and fires: the claim goes at once, the soldier obeys, and the
//       peek ends with its task
//   R4  a lost threat ends the hold at once, as before: no look is slipped in on the way out
//   R5  the enemy is killed while the soldier stands in the peek: the look ends, the peek goes, nothing follows
//   R6  the enemy vanishes (deleted) while the soldier stands in the peek: the same
//   R7  a holder behind a full wall carries on; when the hold ends, the opportunity it spent carrying on still backs off
//       the next one, so no shift is chained onto the hand-back
call compile preprocessFileLineNumbers "tests\hold_posture_helpers.sqf";

private _rise = ["Land_HBarrier_3_F", -0.17];
private _cleanup = [];

// R1: a mission stance order (setUnitPos) pins the posture.
([[2400, 4150, 0], _rise] call BCT_holdMake) params ["_u1", "", "_e1", "_o1"];
_cleanup append _o1;
[_u1] call BCT_holdQuiet;
_u1 setUnitPos "MIDDLE";
_u1 setVariable ["bcombat_stance", nil];
private _r1 = [_u1, _e1] call BCT_holdTry;
[_r1, "", "R1 a pinned stance should not rise"] call BCT_assertEqual;
[(([_u1, _e1] call BCT_holdSituation) get "rise"), "", "R1 a pinned stance has no rise"] call BCT_assertEqual;
[[_u1] call bcombat_fnc_has_task, "R1 no task"] call BCT_assertFalse;
_u1 setUnitPos "AUTO";

// R2: hold fire. The hold stays, nothing is tried.
([[2660, 4150, 0], _rise] call BCT_holdMake) params ["_u2", "", "_e2", "_o2"];
_cleanup append _o2;
[_u2] call BCT_holdQuiet;
private _r2 = "";
isNil {
	bcombat_allow_initiative = true;
	_r2 = [_u2, _e2, true] call bcombat_fnc_initiative_try;
	bcombat_allow_initiative = false;
};
[_r2, "", "R2 hold fire allows no rise"] call BCT_assertEqual;
[isNil { _u2 getVariable "bcombat_hold_choice" }, "R2 hold fire never reaches the choice"] call BCT_assertTrue;
[[_u2, "move"] call bcombat_fnc_owner_holds, "R2 the hold stays"] call BCT_assertTrue;

// R3: an order arrives while the soldier stands in the peek, with the enemy in sight.
([[3180, 4150, 0], _rise] call BCT_holdMake) params ["_u3", "", "_e3", "_o3"];
_cleanup append _o3;
// No engine ATTACK: once the soldier sees the enemy again the engine may give one, and a scripted doMove under an
// ATTACK leaves the soldier where it is (1 of 10 copies, December 2026), whatever bCombat does.
(group _u3) enableAttack false;
[_u3] call BCT_holdQuiet;
[[_u3, _e3] call BCT_holdTry, "rise", "R3 the soldier should rise"] call BCT_assertEqual;
[[{ stance _u3 == "STAND" && { (_u3 getVariable ["bcombat_peek_stance", ""]) != "" } }, 4, 0.05] call BCT_waitUntil, "R3 standing in the peek"] call BCT_assertTrue;
private _from3 = getPosATL _u3;
_u3 doMove (_from3 vectorAdd [0, -30, 0]);
[[{ !([_u3, "move"] call bcombat_fnc_owner_holds) }, 1, 0.02] call BCT_waitUntil, "R3 the order should release the hold at once"] call BCT_assertTrue;
private _went3 = [{ (getPosATL _u3) distance2D _from3 > 3 }, 12, 0.1] call BCT_waitUntil;
[_went3, format ["R3 the soldier should obey the order (cmd=%1 moved=%2)", currentCommand _u3, (getPosATL _u3) distance2D _from3]] call BCT_assertTrue;
// The engagement may run on while the soldier walks, as any fire task does; the peek goes with it.
[[{ !([_u3] call bcombat_fnc_has_task) }, 15, 0.1] call BCT_waitUntil, "R3 the fire task should end"] call BCT_assertTrue;
[_u3 getVariable ["bcombat_peek_stance", ""], "", "R3 no peek outlives the task"] call BCT_assertEqual;

// R4: a lost threat ends the hold as before. The posture choice never keeps a hold going to make room for a look.
([[2920, 4150, 0], _rise] call BCT_holdMake) params ["_u4", "", "_e4", "_o4"];
_cleanup append _o4;
[[_u4, _e4] call BCT_holdWaitBlind, "R4 fixture: the kneeling soldier should lose sight of the enemy"] call BCT_assertTrue;
_cleanup pushBack ([[2920, 4150, 0], _e4] call BCT_holdHide);
[_u4] call BCT_holdQuiet;
private _savedLost = bcombat_cover_threat_lost_age;
bcombat_cover_threat_lost_age = 0.5;
private _kept4 = true;
isNil {
	(group _u4) setCombatMode "YELLOW";
	_u4 setUnitCombatMode "YELLOW";
	bcombat_allow_initiative = true;
	[_u4] call bcombat_fnc_task_rejoin;
	bcombat_allow_initiative = false;
	_kept4 = [_u4, "move"] call bcombat_fnc_owner_holds;
};
bcombat_cover_threat_lost_age = _savedLost;
[_kept4, format ["R4 the lost threat should end the hold at once (log=%1)", [_u4] call BCT_ownerEntries]] call BCT_assertFalse;
private _rel4 = [_u4, "released"] call BCT_ownerLastEntry;
[_rel4 param [5, ""], "threat lost", format ["R4 the hold should end on the lost threat (%1)", _rel4]] call BCT_assertEqual;
[[_u4] call bcombat_fnc_has_task, "R4 no look on the way out"] call BCT_assertFalse;
[_u4 getVariable ["bcombat_peek_stance", ""], "", "R4 no peek"] call BCT_assertEqual;

// R5, R6: the enemy is gone while the soldier looks at it.
{
	_x params ["_label", "_base", "_gone"];
	([_base, _rise] call BCT_holdMake) params ["_u", "", "_e", "_o"];
	_cleanup append _o;
	(group _u) enableAttack false;
	[_u] call BCT_holdQuiet;
	[[_u, _e] call BCT_holdTry, "rise", format ["%1 the soldier should rise", _label]] call BCT_assertEqual;
	[[{ stance _u == "STAND" && { (_u getVariable ["bcombat_peek_stance", ""]) != "" } }, 4, 0.05] call BCT_waitUntil,
		format ["%1 standing in the peek", _label]] call BCT_assertTrue;
	[_e] call _gone;
	[[{ !([_u] call bcombat_fnc_has_task) }, 8, 0.1] call BCT_waitUntil, format ["%1 the look should end with its target", _label]] call BCT_assertTrue;
	[_u getVariable ["bcombat_peek_stance", ""], "", format ["%1 no peek outlives the task", _label]] call BCT_assertEqual;
	private _held = [_u, "move"] call bcombat_fnc_owner_holds;
	diag_log format ["[BCOMBAT_TEST] INFO %1 after the target went: claim %2, command %3, stance %4", _label, _held, currentCommand _u, stance _u];
	if (_held) then {
		[_u] call BCT_holdQuiet;
		[[_u, _e] call BCT_holdTry, "", format ["%1 nothing to look at any more", _label]] call BCT_assertEqual;
		[[_u] call bcombat_fnc_has_task, format ["%1 no task after the target went", _label]] call BCT_assertFalse;
	};
} forEach [
	["R5", [2400, 4450, 0], { params ["_e"]; _e allowDamage true; _e setDamage 1; }],
	["R6", [2660, 4450, 0], { params ["_e"]; deleteVehicle _e; }]
];

// R7: carry on behind a full wall, then the hold ends on the lost threat.
private _b7 = [2920, 4450, 0];
([_b7, ["Land_CncWall4_F", 0]] call BCT_holdMake) params ["_u7", "", "_e7", "_o7"];
_cleanup append _o7;
[[_u7, _e7] call BCT_holdWaitBlind, "R7 fixture: the soldier should lose sight of the enemy"] call BCT_assertTrue;
_cleanup pushBack ([_b7, _e7] call BCT_holdHide);
[_u7] call BCT_holdQuiet;
[[_u7, _e7] call BCT_holdTry, "", "R7 behind a full wall the soldier should carry on"] call BCT_assertEqual;
[((_u7 getVariable ["bcombat_hold_choice", []]) param [1, ""]), "continue", "R7 the choice is to carry on"] call BCT_assertEqual;
private _savedLost7 = bcombat_cover_threat_lost_age;
bcombat_cover_threat_lost_age = 0.5;
private _kept7 = true;
private _next7 = "";
isNil {
	bcombat_allow_initiative = true;
	[_u7] call bcombat_fnc_task_rejoin;
	_kept7 = [_u7, "move"] call bcombat_fnc_owner_holds;
	// The maintenance tick that releases a hold offers the same soldier an opportunity straight after.
	_next7 = [_u7, _e7, _kept7] call bcombat_fnc_initiative_try;
	bcombat_allow_initiative = false;
};
bcombat_cover_threat_lost_age = _savedLost7;
[_kept7, "R7 the lost threat should end the hold"] call BCT_assertFalse;
[_next7, "", format ["R7 nothing should be chained onto the hand-back (%1)", ([_u7] call bcombat_fnc_task_get_name)]] call BCT_assertEqual;
[[_u7] call bcombat_fnc_has_task, "R7 no task after the hand-back"] call BCT_assertFalse;

[_cleanup] call BCT_cleanup;
call BCT_holdEnd;
