// The posture choice of a soldier holding cover (bcombat_fnc_hold_choice, bcombat_fnc_hold_try): carry on,
// stay down to recover, or rise into the firing peek, decided from what the soldier perceives.
//   P1  kneeling blind behind a barrier a standing soldier sees over: it rises into the firing peek, sees the enemy,
//       and the peek ends with the task while the hold goes on at the same spot (no engine ATTACK in this group)
//   P2  a low barrier it already sees over kneeling: it fires from where it kneels, with no peek
//   P3  a wall no posture sees over: it carries on, no task
//   P4  as P1 with the engine free to give a native ATTACK once the soldier sees the enemy: bCombat leaves it alone,
//       no command of its own against it, and the hold's claim stays underneath
//   P5  heavy fire just now: it stays down to recover
//   P6  no opening, but the muzzle line is open up to the cover the enemy has gone behind: it lays a burst, as a
//       holder did before this choice existed
// An enemy that moves unseen is in test_hold_posture_unseen.
call compile preprocessFileLineNumbers "tests\hold_posture_helpers.sqf";

// Each case builds its own hold just before it decides, so the soldier's knowledge is seconds old.
private _rise = ["Land_HBarrier_3_F", -0.17];
private _cleanup = [];

// P1: a blind kneel with an opening one posture up. No engine ATTACK in this group: an ATTACK given once the soldier
// sees the enemy is the engine's own progress towards it (P4), not the posture choice's.
([[1100, 4150, 0], _rise] call BCT_holdMake) params ["_u1", "", "_e1", "_o1"];
_cleanup append _o1;
(group _u1) enableAttack false;
[_u1] call BCT_holdQuiet;
private _s1 = [_u1, _e1] call BCT_holdSituation;
[[_s1 get "works", _s1 get "rise"], [false, "Up"], "P1 kneeling should be blind with an opening standing"] call BCT_assertEqual;
private _spot1 = getPosATL _u1;
private _g1 = [_u1, _e1] call BCT_holdGates;
private _r1 = [_u1, _e1] call BCT_holdTry;
[_r1, "rise", format ["P1 should rise (choice %1, failing gates %2)", _u1 getVariable ["bcombat_hold_choice", []], _g1]] call BCT_assertEqual;
[([_u1] call bcombat_fnc_task_get_name), "bcombat_fnc_task_fire", "P1 the rise is the fire task"] call BCT_assertEqual;
[[_u1, "move"] call bcombat_fnc_owner_holds, "P1 the hold must survive the decision"] call BCT_assertTrue;
private _up1 = [{ (_u1 getVariable ["bcombat_peek_stance", ""]) == "Up" && { stance _u1 == "STAND" } }, 4, 0.05] call BCT_waitUntil;
[_up1, format ["P1 the firing peek should stand the soldier up (peek=%1 stance=%2)", _u1 getVariable ["bcombat_peek_stance", ""], stance _u1]] call BCT_assertTrue;
private _seen1 = [{ ((_u1 targetKnowledge _e1) select 2) > time - 1 }, 6, 0.1] call BCT_waitUntil;
[_seen1, "P1 standing, the soldier should see the enemy again"] call BCT_assertTrue;
private _done1 = [{ !([_u1] call bcombat_fnc_has_task) }, 25, 0.1] call BCT_waitUntil;
[_done1, "P1 the fire task should end on its own"] call BCT_assertTrue;
[_u1 getVariable ["bcombat_peek_stance", ""], "", "P1 the peek should end with the task"] call BCT_assertEqual;
[[_u1, "move"] call bcombat_fnc_owner_holds, "P1 the hold should go on after the rise"] call BCT_assertTrue;
[currentCommand _u1, "STOP", "P1 the hold keeps its STOP"] call BCT_assertEqual;
sleep 2;
private _off1 = (getPosATL _u1) vectorDiff _spot1;
[vectorMagnitude [_off1 select 0, _off1 select 1, 0] < 1, format ["P1 the soldier stays at its cover (offset %1, cmd %2, stance %3)",
	_off1, currentCommand _u1, stance _u1]] call BCT_assertTrue;

// P4: as P1, with the engine free to give an ATTACK once the soldier sees the enemy.
([[1880, 4450, 0], _rise] call BCT_holdMake) params ["_u4", "", "_e4", "_o4"];
_cleanup append _o4;
[_u4] call BCT_holdQuiet;
private _spot4 = getPosATL _u4;
[[_u4, _e4] call BCT_holdTry, "rise", format ["P4 should rise (choice %1)", _u4 getVariable ["bcombat_hold_choice", []]]] call BCT_assertEqual;
[{ ((_u4 targetKnowledge _e4) select 2) > time - 1 }, 6, 0.1] call BCT_waitUntil;
// bCombat issues nothing against an ATTACK: no Move, Stop or stance of its own while it lasts.
private _cmds4 = [];
private _t4 = time;
waitUntil {
	sleep 0.1;
	_cmds4 pushBackUnique currentCommand _u4;
	!([_u4] call bcombat_fnc_has_task) || { time - _t4 > 25 }
};
[!([_u4] call bcombat_fnc_has_task), "P4 the fire task should end on its own"] call BCT_assertTrue;
[_u4 getVariable ["bcombat_peek_stance", ""], "", "P4 the peek should end with the task"] call BCT_assertEqual;
[(_cmds4 - ["STOP", "ATTACK"]) isEqualTo [], format ["P4 only the hold's STOP and the engine's ATTACK (%1)", _cmds4]] call BCT_assertTrue;
// The hold's claim stays under an ATTACK until a hold rule (distance, time, threat) gives it back.
private _held4 = [_u4, "move"] call bcombat_fnc_owner_holds;
private _off4 = (getPosATL _u4) vectorDiff _spot4;
diag_log format ["[BCOMBAT_TEST] INFO P4 after the look: offset %1, commands %2, now %3, claim %4, release %5",
	_off4, _cmds4, currentCommand _u4, _held4, (_u4 getVariable ["bcombat_owner_log", []]) select { (_x select 2) == "release" }];
if (_held4) then {
	[currentCommand _u4 in ["STOP", "ATTACK"], format ["P4 the claim keeps its STOP under the ATTACK (%1)", currentCommand _u4]] call BCT_assertTrue;
};

// P2: a low barrier the kneeling soldier already sees over.
([[1360, 4150, 0], ["Land_CncBarrier_F", 0]] call BCT_holdMake) params ["_u2", "", "_e2", "_o2"];
_cleanup append _o2;
[_u2] call BCT_holdQuiet;
private _s2 = [_u2, _e2] call BCT_holdSituation;
[_s2 get "works", format ["P2 kneeling should already have the opening (%1)", _s2]] call BCT_assertTrue;
private _spot2 = getPosATL _u2;
private _r2 = [_u2, _e2] call BCT_holdTry;
[_r2, "fire", format ["P2 should fire from where it kneels (choice %1)", _u2 getVariable ["bcombat_hold_choice", []]]] call BCT_assertEqual;
sleep 1;
[_u2 getVariable ["bcombat_peek_stance", ""], "", "P2 a working kneel needs no peek"] call BCT_assertEqual;
[stance _u2 != "STAND", "P2 the soldier should not stand up"] call BCT_assertTrue;
// The same engagement as before this change: a reference for the slide an engine ATTACK gives a holder who sees.
[{ !([_u2] call bcombat_fnc_has_task) }, 25, 0.1] call BCT_waitUntil;
sleep 2;
private _off2 = (getPosATL _u2) vectorDiff _spot2;
diag_log format ["[BCOMBAT_TEST] INFO P2 offset after the engagement %1 (cmd %2)", _off2, currentCommand _u2];
[[_u2, "move"] call bcombat_fnc_owner_holds, "P2 the hold should go on"] call BCT_assertTrue;

// P3: a wall no posture sees over.
([[1620, 4150, 0], ["Land_CncWall4_F", 0]] call BCT_holdMake) params ["_u3", "", "_e3", "_o3"];
_cleanup append _o3;
[_u3] call BCT_holdQuiet;
private _s3 = [_u3, _e3] call BCT_holdSituation;
[[_s3 get "works", _s3 get "rise"], [false, ""], "P3 no posture should have an opening"] call BCT_assertEqual;
private _r3 = [_u3, _e3] call BCT_holdTry;
[_r3, "", "P3 should carry on"] call BCT_assertEqual;
[((_u3 getVariable ["bcombat_hold_choice", []]) param [1, ""]), "continue", "P3 the choice is to carry on"] call BCT_assertEqual;
[[_u3] call bcombat_fnc_has_task, "P3 no task"] call BCT_assertFalse;

// P5: heavy fire a moment ago. The soldier stays down.
([[2140, 4150, 0], _rise] call BCT_holdMake) params ["_u5", "", "_e5", "_o5"];
_cleanup append _o5;
[_u5] call BCT_holdQuiet;
private _r5 = "";
isNil {
	// Fire five seconds ago, just past the opportunity's own lull, with the suppression still high.
	_u5 setVariable ["bcombat_suppression_level", 50];
	_u5 setVariable ["bcombat_suppression_time", time - 5];
	_r5 = [_u5, _e5] call BCT_holdTry;
};
[_r5, "", "P5 under heavy fire the soldier should not rise"] call BCT_assertEqual;
[((_u5 getVariable ["bcombat_hold_choice", []]) param [1, ""]), "recover", format ["P5 the choice should be to recover (%1)", _u5 getVariable ["bcombat_hold_choice", []]]] call BCT_assertEqual;
// The same soldier at a later opportunity, once the pressure has gone.
_u5 setVariable ["bcombat_suppression_level", 0];
_u5 setVariable ["bcombat_suppression_time", time - 60];
_u5 setVariable ["bcombat_initiative", nil];
private _r5b = [_u5, _e5] call BCT_holdTry;
[_r5b, "rise", "P5 with the pressure gone the soldier should rise"] call BCT_assertEqual;
[{ !([_u5] call bcombat_fnc_has_task) }, 25, 0.1] call BCT_waitUntil;

// P6: kneeling in the open, the enemy now behind a wall of its own, at the position the soldier saw it.
private _b6 = [1100, 4450, 0];
([_b6, []] call BCT_holdMake) params ["_u6", "", "_e6", "_o6"];
_cleanup append _o6;
private _w6 = createVehicle ["Land_CncWall4_F", _b6 vectorAdd [0, 57, 0], [], 0, "CAN_COLLIDE"];
_w6 setDir 0;
_cleanup pushBack _w6;
[_u6] call BCT_holdQuiet;
(group _u6) setVariable ["bcombat_initiative_burst_time", nil];
private _s6 = [_u6, _e6] call BCT_holdSituation;
private _r6 = [_u6, _e6] call BCT_holdTry;
[_r6, "suppress", format ["P6 a hidden position with an open muzzle line should get a burst (choice %1, works %2, rise %3)",
	_u6 getVariable ["bcombat_hold_choice", []], _s6 get "works", _s6 get "rise"]] call BCT_assertEqual;
[([_u6] call bcombat_fnc_task_get_name), "bcombat_fnc_task_fire", "P6 the burst is the fire task"] call BCT_assertEqual;
[_u6 getVariable ["bcombat_peek_stance", ""], "", "P6 a burst from where it kneels needs no peek"] call BCT_assertEqual;
[{ !([_u6] call bcombat_fnc_has_task) }, 25, 0.1] call BCT_waitUntil;
[[_u6, "move"] call bcombat_fnc_owner_holds, "P6 the hold should go on"] call BCT_assertTrue;

[_cleanup] call BCT_cleanup;
call BCT_holdEnd;
