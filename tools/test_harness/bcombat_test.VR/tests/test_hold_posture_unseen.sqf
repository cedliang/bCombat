// An enemy that moves while the soldier cannot see it. Every posture and opening test aims at the position the
// soldier perceives, so the move changes nothing the soldier decides from until it looks again.
//   U1  a soldier holding cover: the perceived situation is the same to the last value after the move, so it still
//       rises, finds nothing, settles back, and does not rise again at the same position without news
//   U2  a soldier who is not holding: the initiative fire option and the firing peek still go to the perceived
//       position, where standing sees over the barrier
// The engine keeps following a target for some seconds after the last line of sight (VR, December 2026: 6.5 to
// 12.5 s behind a concrete wall), so both fixtures wait until the sighting has aged before the enemy moves.
call compile preprocessFileLineNumbers "tests\hold_posture_helpers.sqf";

private _cleanup = [];
// The perceived inputs of the choice, for comparison.
private _inputs = {
	params ["_s"];
	["works", "rise", "screen", "riseScreen", "age", "evidence", "point", "gap", "attack"] apply { _s get _x }
};

// U1 fixture: kneeling blind behind a barrier a standing soldier sees over.
private _b1 = [1880, 4150, 0];
([_b1, ["Land_HBarrier_3_F", -0.17]] call BCT_holdMake) params ["_u1", "", "_e1", "_o1"];
_cleanup append _o1;

// U2 fixture: a kneeling soldier on its own who is not holding cover, behind the same barrier.
private _b2 = [3440, 4150, 0];
private _u2 = [west, _b2] call BCT_spawnUnit;
private _e2 = [east, _b2 vectorAdd [0, 70, 0]] call BCT_spawnUnit;
_cleanup append [_u2, _e2];
{ _x allowDamage false; _x allowFleeing 0; } forEach [_u2, _e2];
removeAllWeapons _e2;
_e2 disableAI "ALL";
_u2 disableAI "AUTOCOMBAT";
_u2 setDir 0;
(group _u2) setBehaviour "COMBAT";
(group _u2) setCombatMode "BLUE";
[_u2, 8] call BCT_waitUnitInit;
_u2 setUnitPosWeak "Middle";
_u2 setVariable ["bcombat_stance", "Middle"];
[[{ stance _u2 == "CROUCH" && { vectorMagnitude (velocity _u2) < 0.1 } && { ((_u2 targetKnowledge _e2) select 2) > time - 1.5 } }, 20, 0.1] call BCT_waitUntil,
	"U2 fixture: the kneeling soldier should see the enemy"] call BCT_assertTrue;
private _barrier2 = createVehicle ["Land_HBarrier_3_F", _b2 vectorAdd [0, 1.3, 0], [], 0, "CAN_COLLIDE"];
_barrier2 setDir 0;
_barrier2 setPosATL (_b2 vectorAdd [0, 1.3, -0.17]);
_cleanup pushBack _barrier2;

// Both sightings age at once: each must have aged before its enemy moves.
[[_u1, _e1] call BCT_holdWaitBlind, "U1 fixture: the kneeling soldier should lose sight of the enemy"] call BCT_assertTrue;
[[_u2, _e2] call BCT_holdWaitBlind, "U2 fixture: the kneeling soldier should lose sight of the enemy"] call BCT_assertTrue;

// U1: the enemy moves unseen before the decision. Nothing the soldier perceives changes.
[_u1] call BCT_holdQuiet;
private _same1 = false;
isNil {
	private _before = [[_u1, _e1] call BCT_holdSituation] call _inputs;
	_cleanup pushBack ([_b1, _e1] call BCT_holdHide);
	private _after = [[_u1, _e1] call BCT_holdSituation] call _inputs;
	_same1 = _before isEqualTo _after;
	if (!_same1) then { diag_log format ["[BCOMBAT_TEST] INFO U1 before=%1 after=%2", _before, _after]; };
};
[_same1, "U1 an unseen move must not change what the soldier's choice sees"] call BCT_assertTrue;
private _r1 = [_u1, _e1] call BCT_holdTry;
[_r1, "rise", format ["U1 the soldier should still look where it believes the enemy is (choice %1)", _u1 getVariable ["bcombat_hold_choice", []]]] call BCT_assertEqual;
private _up1 = [{ stance _u1 == "STAND" }, 4, 0.05] call BCT_waitUntil;
[_up1, "U1 the soldier should stand up to look"] call BCT_assertTrue;
private _done1 = [{ !([_u1] call bcombat_fnc_has_task) }, 8, 0.1] call BCT_waitUntil;
[_done1, "U1 a look that finds nothing should end within seconds"] call BCT_assertTrue;
[((_u1 targetKnowledge _e1) select 2) < time - 3, "U1 the soldier must not have seen the hidden enemy"] call BCT_assertTrue;
[_u1 getVariable ["bcombat_peek_stance", ""], "", "U1 the peek should end with the task"] call BCT_assertEqual;
[[_u1, "move"] call bcombat_fnc_owner_holds, "U1 the hold should go on"] call BCT_assertTrue;
// No news since that look: neither the next opportunity nor the choice itself rises again at once.
private _again1 = "";
private _choice1 = [];
isNil {
	{ _u1 setVariable [_x, time - 60]; } forEach ["bcombat_fire_time", "bcombat_suppression_time", "bcombat_task_end_time"];
	_again1 = [_u1, _e1] call BCT_holdTry;
	private _s = [_u1, _e1] call BCT_holdSituation;
	_choice1 = [_u1, _s] call bcombat_fnc_hold_choice;
};
[_again1, "", "U1 the back-off should hold the next attempt"] call BCT_assertEqual;
[(_choice1 select 0) != "rise", format ["U1 a second look at the same position should lose (%1)", _choice1]] call BCT_assertTrue;

// U2: the enemy moves unseen; the opening is judged towards where the soldier believes it is.
_cleanup pushBack ([_b2 vectorAdd [0, 10, 0], _e2] call BCT_holdHide);
[_u2] call BCT_holdQuiet;
private _r2 = "";
isNil {
	(group _u2) setCombatMode "YELLOW";
	_u2 setUnitCombatMode "YELLOW";
	bcombat_allow_initiative = true;
	_r2 = [_u2, _e2, false] call bcombat_fnc_initiative_try;
	bcombat_allow_initiative = false;
};
[_r2, "fire", "U2 the soldier should rise to the position it believes in"] call BCT_assertEqual;
private _peek2 = [{ (_u2 getVariable ["bcombat_peek_stance", ""]) != "" }, 3, 0.05] call BCT_waitUntil;
[_peek2 && { (_u2 getVariable ["bcombat_peek_stance", ""]) == "Up" }, "U2 the firing peek should stand towards the perceived position"] call BCT_assertTrue;
[[{ !([_u2] call bcombat_fnc_has_task) }, 8, 0.1] call BCT_waitUntil, "U2 the look should end on its own"] call BCT_assertTrue;
[_u2 getVariable ["bcombat_peek_stance", ""], "", "U2 no peek outlives the task"] call BCT_assertEqual;

[_cleanup] call BCT_cleanup;
call BCT_holdEnd;
