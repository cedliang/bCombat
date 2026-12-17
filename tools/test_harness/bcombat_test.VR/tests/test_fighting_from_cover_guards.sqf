// Cover-hold participation guards: strong mission setUnitPos restrictions (pre- and mid-hold),
// AI feature locks, hold-fire modes, replacement Move/Stop orders, waypoint change, and locality loss.

private _savedDetail = bcombat_degradation_distance;
private _savedDanger = bcombat_danger_max_distance;
private _savedAllow = bcombat_allow_initiative;
private _savedSmoke = bcombat_allow_smoke_grenades;
private _savedHalt = bcombat_allow_halt_cover;
private _savedContact = bcombat_allow_contact_cover;
private _savedEnable = bcombat_enable;
private _savedDebug = bcombat_debug_enable;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_smoke_grenades = false;
bcombat_allow_halt_cover = false;
bcombat_allow_contact_cover = false;
bcombat_debug_enable = true;

private _cleanup = [];

private _makeFenceHold = {
	params ["_base", ["_mode", "YELLOW"], ["_preStance", "AUTO"]];
	private _grp = createGroup [west, true];
	private _ldr = _grp createUnit ["B_Soldier_F", _base vectorAdd [-8, -6, 0], [], 0, "NONE"];
	private _sub = _grp createUnit ["B_Soldier_F", _base vectorAdd [0, -1.55, 0], [], 0, "NONE"];
	private _tgt = [east, _base vectorAdd [0, 75, 0]] call BCT_spawnUnit;
	_cleanup append [_ldr, _sub, _tgt, _grp];
	{ _x allowDamage false; _x allowFleeing 0; _x disableAI "AUTOCOMBAT"; } forEach [_ldr, _sub];
	_ldr disableAI "PATH";
	_ldr disableAI "MOVE";
	_ldr disableAI "FIREWEAPON";
	_ldr setPosATL (_base vectorAdd [-8, -6, 0]);
	_sub disableAI "PATH";
	_sub setPosATL (_base vectorAdd [0, -1.55, 0]);
	_sub setDir 0;
	if (_preStance != "AUTO") then { _sub setUnitPos _preStance; };
	_tgt allowDamage false;
	_tgt disableAI "ALL";
	removeAllWeapons _tgt;
	_grp setBehaviour "COMBAT";
	_grp setCombatMode "BLUE";
	_sub setUnitCombatMode "BLUE";
	{ [_x, 8] call BCT_waitUnitInit; } forEach [_ldr, _sub, _tgt];
	_sub reveal [_tgt, 4];
	[{ ((_sub targetKnowledge _tgt) select 2) >= 0 }, 8, 0.1] call BCT_waitUntil;
	private _fence = createVehicle ["Land_HBarrier_3_F", _base vectorAdd [0, 0, -0.32], [], 0, "CAN_COLLIDE"];
	_fence setDir 0;
	_fence setPosATL (_base vectorAdd [0, 0, -0.32]);
	_cleanup pushBack _fence;
	doStop _sub;
	private _stoppedInit = [{ currentCommand _sub == "STOP" }, 4, 0.05] call BCT_waitUntil;
	[_stoppedInit, format ["guard fixture: doStop should reach STOP before hold claim (cmd=%1)", currentCommand _sub]] call BCT_assertTrue;
	isNil {
		[_sub, _ldr, getPosATL _sub, []] call bcombat_fnc_cover_claim_move;
		[_sub, "move", ["STOP", getPosATL _sub]] call bcombat_fnc_owner_note_issued;
		[_sub, time + 5, time + 60, 5, _tgt] call bcombat_fnc_cover_hold_begin;
		_sub setVariable ["bcombat_suppression_level", 0];
		_sub setVariable ["bcombat_suppression_time", time - 30];
		_sub setVariable ["bcombat_fire_time", time - 30];
		_sub setVariable ["bcombat_task_end_time", time - 30];
		_sub setVariable ["bcombat_disposition", 0.5];
		_sub setVariable ["bcombat_initiative", nil];
	};
	_sub enableAI "PATH";
	_sub setVariable ["BCT_ffcMode", _mode];
	[_sub, _ldr, _tgt, _fence]
};

// =========================================================================
// Case 1: Strong mission setUnitPos restrictions (MIDDLE pre-hold, MIDDLE mid-hold, DOWN, restore AUTO).
// =========================================================================
// 1a. Pre-hold strong setUnitPos "MIDDLE" applied before reveal/contact.
([[4500, 1600, 0], "YELLOW", "MIDDLE"] call _makeFenceHold) params ["_u1", "", "_t1"];
[{ stance _u1 == "CROUCH" }, 6, 0.05] call BCT_waitUntil;
private _perm1a = [_u1] call bcombat_fnc_permitted_fire_stances;
[_perm1a, ["Middle"], format ["guard1a: strong pre-hold setUnitPos MIDDLE must restrict permitted stances to Middle (unitPos=%1 own=%2)", unitPos _u1, _u1 getVariable ["bcombat_stance", ""]]] call BCT_assertEqual;
(group _u1) setCombatMode "YELLOW";
_u1 setUnitCombatMode "YELLOW";
[[_u1, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_t1, 2]] call bcombat_fnc_task_set, "guard1a: fire task should start"] call BCT_assertTrue;
sleep 0.6;
[_u1 getVariable ["bcombat_peek_stance", ""], "", "guard1a: task_fire_update_peek must not set peek_stance under strong MIDDLE"] call BCT_assertEqual;
[toUpper (unitPos _u1), "MIDDLE", "guard1a: mission unitPos MIDDLE must remain unchanged"] call BCT_assertEqual;
[_u1] call bcombat_fnc_task_clear;

// 1b. Mid-hold strong setUnitPos "MIDDLE" applied AFTER bCombat already wrote weak bcombat_stance = "Middle".
_u1 setUnitPos "AUTO";
_u1 setUnitPosWeak "Middle";
_u1 setVariable ["bcombat_stance", "Middle"];
_u1 setVariable ["bcombat_mission_unitpos", nil];
[{ stance _u1 == "CROUCH" }, 4, 0.05] call BCT_waitUntil;
_u1 setUnitPos "MIDDLE";
[[_u1, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_t1, 2]] call bcombat_fnc_task_set, "guard1b: fire task should start"] call BCT_assertTrue;
sleep 0.6;
[_u1 getVariable ["bcombat_peek_stance", ""], "", "guard1b: rejected setUnitPosWeak must not set peek_stance when mission locked MIDDLE mid-hold"] call BCT_assertEqual;
[toUpper (unitPos _u1), "MIDDLE", "guard1b: mission strong MIDDLE must remain intact"] call BCT_assertEqual;
[_u1 getVariable ["bcombat_mission_unitpos", ""], "MIDDLE", "guard1b: rejected weak stance must record bcombat_mission_unitpos=MIDDLE"] call BCT_assertEqual;
[[_u1] call bcombat_fnc_permitted_fire_stances, ["Middle"], "guard1b: recorded strong MIDDLE must keep permitted stances restricted"] call BCT_assertEqual;
[_u1] call bcombat_fnc_task_clear;

// 1c. Strong setUnitPos "DOWN".
_u1 setUnitPos "DOWN";
[{ stance _u1 == "PRONE" }, 6, 0.05] call BCT_waitUntil;
[[_u1] call bcombat_fnc_permitted_fire_stances, ["Down"], "guard1c: strong DOWN must restrict permitted stances to Down"] call BCT_assertEqual;
[[_u1, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_t1, 2]] call bcombat_fnc_task_set, "guard1c: fire task should start"] call BCT_assertTrue;
sleep 0.6;
[_u1 getVariable ["bcombat_peek_stance", ""], "", "guard1c: strong DOWN must block peek_stance"] call BCT_assertEqual;
[_u1] call bcombat_fnc_task_clear;

// 1d. Releasing mission stance to AUTO restores permission to rise.
_u1 setUnitPos "AUTO";
_u1 setUnitPosWeak "Middle";
_u1 setVariable ["bcombat_stance", "Middle"];
[{ stance _u1 == "CROUCH" }, 6, 0.05] call BCT_waitUntil;
[[_u1] call bcombat_fnc_permitted_fire_stances, ["Middle", "Up"], "guard1d: returning to AUTO must clear pinned mission stance and allow Up"] call BCT_assertEqual;
(group _u1) setCombatMode "BLUE";
_u1 setUnitCombatMode "BLUE";

// =========================================================================
// Case 2: Feature locks, hold-fire modes, LOF block, dry weapon, and disabled initiative.
// =========================================================================
private _lockCases = [
	["hold_blue", { params ["_u"]; _u setVariable ["BCT_ffcMode", "BLUE"]; }, {}],
	["hold_green", { params ["_u"]; _u setVariable ["BCT_ffcMode", "GREEN"]; }, {}],
	["fireweapon", { params ["_u"]; _u disableAI "FIREWEAPON"; }, { params ["_u"]; _u enableAI "FIREWEAPON"; }],
	["target", { params ["_u"]; _u disableAI "TARGET"; }, { params ["_u"]; _u enableAI "TARGET"; }],
	["autotarget", { params ["_u"]; _u disableAI "AUTOTARGET"; }, { params ["_u"]; _u enableAI "AUTOTARGET"; }],
	["lof_blocked", { params ["_u"]; _u setVariable ["bcombat_lof_blocked", true]; }, { params ["_u"]; _u setVariable ["bcombat_lof_blocked", false]; }],
	["empty_ammo", { params ["_u"]; _u setAmmo [currentWeapon _u, 0]; }, { params ["_u"]; _u setAmmo [currentWeapon _u, 30]; }],
	["ini_off", { bcombat_allow_initiative = false; }, { bcombat_allow_initiative = true; }]
];
([[4850, 1600, 0]] call _makeFenceHold) params ["_u2", "", "_t2"];
_u2 setUnitPosWeak "Middle";
_u2 setVariable ["bcombat_stance", "Middle"];
[{ stance _u2 == "CROUCH" }, 5, 0.05] call BCT_waitUntil;
{
	_x params ["_label", "_on", "_off"];
	private _act = "unset";
	private _win = "unset";
	isNil {
		_u2 setVariable ["BCT_ffcMode", "YELLOW"];
		bcombat_allow_initiative = true;
		[_u2] call _on;
		private _m = _u2 getVariable ["BCT_ffcMode", "YELLOW"];
		(group _u2) setCombatMode _m;
		_u2 setUnitCombatMode _m;
		private _sit = [_u2, _t2] call bcombat_fnc_cover_hold_situation;
		_win = ([_u2, _sit] call bcombat_fnc_cover_hold_choice) select 0;
		_act = [_u2, _t2, true] call bcombat_fnc_initiative_try;
		[_u2] call _off;
		bcombat_allow_initiative = false;
		(group _u2) setCombatMode "BLUE";
		_u2 setUnitCombatMode "BLUE";
	};
	[_win != "rise", format ["guard2-%1: must not choose rise (got %2)", _label, _win]] call BCT_assertTrue;
	[_act, "", format ["guard2-%1: initiative_try must return empty (got %2)", _label, _act]] call BCT_assertEqual;
	[_u2 getVariable ["bcombat_peek_stance", ""], "", format ["guard2-%1: peek_stance must stay empty", _label]] call BCT_assertEqual;
} forEach _lockCases;

// =========================================================================
// Case 3: Replacement Move, replacement Stop, and hold release during active cover-hold peek.
// =========================================================================
// 3a. Replacement Move.
private _base3a = [5200, 1600, 0];
([_base3a] call _makeFenceHold) params ["_u3a", "", "_t3a"];
_u3a setUnitPosWeak "Middle";
_u3a setVariable ["bcombat_stance", "Middle"];
[{ stance _u3a == "CROUCH" }, 5, 0.05] call BCT_waitUntil;
// Wait past bcombat_owner_own_frames so CommandChanged treats subsequent orders as external.
sleep 0.3;
isNil {
	(group _u3a) setCombatMode "YELLOW";
	_u3a setUnitCombatMode "YELLOW";
	bcombat_allow_initiative = true;
	[_u3a, _t3a, true] call bcombat_fnc_initiative_try;
	bcombat_allow_initiative = false;
};
private _peek3a = [{ (_u3a getVariable ["bcombat_peek_stance", ""]) == "Up" }, 4, 0.05] call BCT_waitUntil;
[_peek3a, "guard3a fixture: hold peek should enter Up before replacement Move"] call BCT_assertTrue;
private _dest3a = _base3a vectorAdd [0, -25, 0];
private _start3a = getPosATL _u3a;
_u3a doMove _dest3a;
private _yield3a = [{
	!([_u3a, "move"] call bcombat_fnc_owner_holds)
		&& { !([_u3a] call bcombat_fnc_has_task) }
		&& { (_u3a getVariable ["bcombat_peek_stance", ""]) == "" }
		&& { getForcedSpeed _u3a == -1 }
}, 2, 0.05] call BCT_waitUntil;
[_yield3a, format ["guard3a: replacement Move must yield hold fire task and clear peek/forceSpeed (holds=%1 task=%2 peek=%3 spd=%4 cmd=%5)", [_u3a, "move"] call bcombat_fnc_owner_holds, [_u3a] call bcombat_fnc_task_get_name, _u3a getVariable ["bcombat_peek_stance", ""], getForcedSpeed _u3a, currentCommand _u3a]] call BCT_assertTrue;
(group _u3a) setCombatMode "BLUE";
_u3a setUnitCombatMode "BLUE";
private _moved3a = [{ (getPosATL _u3a) distance2D _start3a >= 3 }, 10, 0.1] call BCT_waitUntil;
[_moved3a, format ["guard3a: soldier must move >= 3 m toward replacement Move destination (moved=%1 cmd=%2)", (getPosATL _u3a) distance2D _start3a, currentCommand _u3a]] call BCT_assertTrue;
private _anim3a = toLower (animationState _u3a);
[_anim3a find "adj" < 0, format ["guard3a: replacement Move must not leave adjusted gait (anim=%1)", _anim3a]] call BCT_assertTrue;

// 3b. Hold release via task_rejoin during active cover-hold peek (simulating waypoint/max-hold release).
private _base3b = [5550, 1600, 0];
([_base3b] call _makeFenceHold) params ["_u3b", "", "_t3b"];
_u3b setUnitPosWeak "Middle";
_u3b setVariable ["bcombat_stance", "Middle"];
[{ stance _u3b == "CROUCH" }, 5, 0.05] call BCT_waitUntil;
sleep 0.3;
isNil {
	(group _u3b) setCombatMode "YELLOW";
	_u3b setUnitCombatMode "YELLOW";
	bcombat_allow_initiative = true;
	[_u3b, _t3b, true] call bcombat_fnc_initiative_try;
	bcombat_allow_initiative = false;
};
private _peek3b = [{ (_u3b getVariable ["bcombat_peek_stance", ""]) == "Up" }, 4, 0.05] call BCT_waitUntil;
[_peek3b, "guard3b fixture: hold peek should enter Up before hold release"] call BCT_assertTrue;
isNil {
	[_u3b, time - 1, time - 1, 5, _t3b] call bcombat_fnc_cover_hold_begin;
	[_u3b, false] call bcombat_fnc_task_rejoin;
};
private _yield3b = [{
	!([_u3b] call bcombat_fnc_has_task)
		&& { (_u3b getVariable ["bcombat_peek_stance", ""]) == "" }
		&& { getForcedSpeed _u3b == -1 }
}, 2, 0.05] call BCT_waitUntil;
[_yield3b, "guard3b: releasing the cover hold must end active hold fire task and clear peek"] call BCT_assertTrue;
(group _u3b) setCombatMode "BLUE";
_u3b setUnitCombatMode "BLUE";

// 3c. Replacement doStop while holding cover and peeking.
private _base3c = [5900, 1600, 0];
([_base3c] call _makeFenceHold) params ["_u3c", "", "_t3c"];
_u3c setUnitPosWeak "Middle";
_u3c setVariable ["bcombat_stance", "Middle"];
[{ stance _u3c == "CROUCH" }, 5, 0.05] call BCT_waitUntil;
sleep 0.3;
isNil {
	(group _u3c) setCombatMode "YELLOW";
	_u3c setUnitCombatMode "YELLOW";
	bcombat_allow_initiative = true;
	[_u3c, _t3c, true] call bcombat_fnc_initiative_try;
	bcombat_allow_initiative = false;
};
private _peek3c = [{ (_u3c getVariable ["bcombat_peek_stance", ""]) == "Up" }, 4, 0.05] call BCT_waitUntil;
[_peek3c, "guard3c fixture: hold peek should enter Up before replacement doStop"] call BCT_assertTrue;
doStop _u3c;
[{ currentCommand _u3c == "STOP" }, 2, 0.05] call BCT_waitUntil;
sleep 0.2;
if !([_u3c, "move"] call bcombat_fnc_owner_holds) then {
	private _yield3c = [{
		!([_u3c] call bcombat_fnc_has_task) && { (_u3c getVariable ["bcombat_peek_stance", ""]) == "" }
	}, 2, 0.05] call BCT_waitUntil;
	[_yield3c, "guard3c: replacement doStop releasing hold must end hold peek cleanly"] call BCT_assertTrue;
} else {
	diag_log "[BCOMBAT_TEST] INFO guard3c: engine did not emit CommandChanged for redundant doStop over STOP";
};
[currentCommand _u3c, "STOP", "guard3c: mission STOP must remain intact"] call BCT_assertEqual;
(group _u3c) setCombatMode "BLUE";
_u3c setUnitCombatMode "BLUE";
[_u3c] call bcombat_fnc_task_clear;

// =========================================================================
// Case 4: Simulated locality loss & bcombat_enable = false cleanup.
// =========================================================================
private _base4 = [6250, 1600, 0];
([_base4] call _makeFenceHold) params ["_u4", "", "_t4"];
_u4 setVariable ["bcombat_mission_unitpos", "MIDDLE"];
_u4 setVariable ["bcombat_hold_decision", [time, "recover", 45, [], createHashMap]];
[_u4, _t4, getPosASL _t4, time] call bcombat_fnc_cover_note_inspected;
_u4 setVariable ["bcombat_peek_stance", "Up"];
[_u4, false] call bcombat_fnc_on_unit_local;
[isNil { _u4 getVariable "bcombat_mission_unitpos" }, "guard4: locality loss must clear bcombat_mission_unitpos"] call BCT_assertTrue;
[isNil { _u4 getVariable "bcombat_hold_decision" }, "guard4: locality loss must clear bcombat_hold_decision"] call BCT_assertTrue;
[isNil { _u4 getVariable "bcombat_peek_stance" }, "guard4: locality loss must clear bcombat_peek_stance"] call BCT_assertTrue;
[([_u4, "inspected", []] call bcombat_fnc_cover_field), [], "guard4: locality loss must drop inspected hold record"] call BCT_assertEqual;
[_u4, true] call bcombat_fnc_on_unit_local;

[_cleanup] call BCT_cleanup;
bcombat_degradation_distance = _savedDetail;
bcombat_danger_max_distance = _savedDanger;
bcombat_allow_initiative = _savedAllow;
bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_allow_halt_cover = _savedHalt;
bcombat_allow_contact_cover = _savedContact;
bcombat_enable = _savedEnable;
bcombat_debug_enable = _savedDebug;
bcombat_player_positions_until = -1;
