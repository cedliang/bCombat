// Covering fire at a remembered place: the enemy a squadmate runs in front of has gone behind reeds, so a settled
// soldier fires where he knows him to be. Cases:
//   R1-R6  what refuses it, each checked in one frame: a machine gun, a personal MOVE, a STOP that is not his cover
//          hold's, a friendly 3 m off the line at 40 m (clear of an ordinary burst's corridor), reeds beside the
//          shooter, a wall half way
//   K1     he covers the run: the command is the engine's Suppress, aimed at his own knowledge of the place and not
//          at the enemy; his rounds follow the line; it ends when the runner is in cover, and command, combat mode,
//          assigned target and records are as before; for five more seconds the engine starts no attack on the place
//   K2     from the STOP of a cover hold: the claim outlives the burst and the STOP is given back; he has not moved
//   K3     a cover move of his own takes over at once and he walks
//   K4     the group holds fire: not a round more, and his own combat mode is as before
//   K5     an enemy steps into view: the burst ends. Whom the engine then has him fire at is the engine's own choice
// The other men of the group carry a SUPPRESSION lock, so they never cover a run themselves.

private _savedDetail = bcombat_degradation_distance;
private _savedAllow = bcombat_allow_initiative;
private _savedCovering = bcombat_allow_covering_fire;
private _savedSuppressive = bcombat_allow_suppressive_fire;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_covering_fire = true;
bcombat_allow_suppressive_fire = true;
// Why each burst began and ended goes to the log.
private _savedDebug = [bcombat_debug_enable, bcombat_debug_levels];
bcombat_debug_enable = true;
bcombat_debug_levels = [40];

(call compile preprocessFileLineNumbers "tests\initiative_helpers.sqf") params ["", "_iniQuiet"];

// -------------------------------------------------------------------------
// Fixture: shooter at the base, enemy 100 m north in the open. The runners wait 6 to 16 m east, held by a speed cap;
// their cover is a wall 40 m east. An autorifleman of the group stands behind.
// -------------------------------------------------------------------------
private _base = [5200, 8200, 0];
private _sub = [west, _base] call BCT_spawnUnit;
private _grp = group _sub;
// The easternmost runs first: nobody stands in his way.
private _runners = [16, 14, 12, 10, 8, 6] apply { _grp createUnit ["B_Soldier_F", _base vectorAdd [_x, -1 - 0.4 * (_x - 6), 0], [], 0, "CAN_COLLIDE"] };
private _byst = _grp createUnit ["B_soldier_AR_F", _base vectorAdd [-6, -6, 0], [], 0, "CAN_COLLIDE"];
_grp selectLeader _sub;
private _enemy = {
	private _e = [east, _this] call BCT_spawnUnit;
	_e allowDamage false;
	_e disableAI "ALL";
	removeAllWeapons _e;
	_e
};
private _tgt = (_base vectorAdd [0, 100, 0]) call _enemy;
// Far off until K5.
private _tgt2 = (_base vectorAdd [0, 1500, 0]) call _enemy;
private _wall = createVehicle ["Land_CncWall4_F", _base vectorAdd [46, 0.6, 0], [], 0, "CAN_COLLIDE"];
_wall setDir 0;
private _objs = [_wall];
private _reeds = {
	params ["_y", "_from", "_to"];
	private _made = [];
	for "_x" from _from to _to step 1.5 do {
		_made pushBack createSimpleObject ["a3\plants_f\Bush\b_arundoD2s_F.p3d", AGLToASL (_base vectorAdd [_x, _y, 0])];
	};
	_made
};
{
	_x allowDamage false;
	_x allowFleeing 0;
	_x disableAI "AUTOCOMBAT";
	_x setDir 0;
} forEach ([_sub, _byst] + _runners);
{ _x forceSpeed 0; _x disableAI "SUPPRESSION"; } forEach (_runners + [_byst]);
_byst disableAI "PATH";
_grp setBehaviour "COMBAT";
_grp setCombatMode "BLUE";
private _ready = true;
{ if !([_x, 8] call BCT_waitUnitInit) then { _ready = false } } forEach ([_sub, _byst, _tgt, _tgt2] + _runners);
[_ready, "fixture units should initialize"] call BCT_assertTrue;

{ _x reveal [_tgt, 4] } forEach ([_sub] + _runners);
private _saw = [{ [_sub, _tgt] call bcombat_fnc_is_visible && { ((_sub targetKnowledge _tgt) select 2) >= 0 } }, 8, 0.1] call BCT_waitUntil;
[_saw, "fixture: the shooter should see the enemy"] call BCT_assertTrue;
private _place = { (_sub targetKnowledge _tgt) select 6 };
// The shooter stands at the base, sees the enemy 100 m north and loses him behind reeds that stand 20 m in front of him.
// The eastern reeds then go, so that a man at the remembered place can see the runner, off to the east.
private _belt = [];
private _remember = {
	params ["_label"];
	{ deleteVehicle _x } forEach _belt;
	_sub setPosATL _base;
	_sub setDir 0;
	// A new man each time: Arma can leave the last sighting of one it has known for long many seconds old.
	deleteVehicle _tgt;
	_tgt = (_base vectorAdd [0, 100, 0]) call _enemy;
	[_tgt, 8] call BCT_waitUnitInit;
	{ _x reveal [_tgt, 4] } forEach ([_sub] + _runners);
	_sub doWatch (_base vectorAdd [0, 100, 1]);
	private _sees = [{ [_sub, _tgt] call bcombat_fnc_is_visible && { time - ((_sub targetKnowledge _tgt) select 2) < 0.5 }
		&& { (call _place) distance2D _tgt < 2 } }, 10, 0.05] call BCT_waitUntil;
	_belt = [80, -5.8, 6.2] call _reeds;
	_sub doWatch objNull;
	sleep 1.5;
	{ if ((getPosATL _x select 0) > (_base select 0) + 0.5) then { deleteVehicle _x } } forEach _belt;
	_belt = _belt select { !isNull _x };
	sleep 0.1;
	private _lost = !([_sub, _tgt] call bcombat_fnc_is_visible) && { (call _place) distance2D _tgt < 3 };
	[_sees && { _lost }, format ["%1 fixture: he should have seen the enemy, lost him and remember the place (seen=%2 in view=%3 place=%4 last seen %5 s ago)",
		_label, _sees, [_sub, _tgt] call bcombat_fnc_is_visible, (call _place) vectorDiff _base, (time - ((_sub targetKnowledge _tgt) select 2)) toFixed 1]] call BCT_assertTrue;
};

BCT_cpRounds = [];
private _firedEH = _sub addEventHandler ["FiredMan", {
	params ["", "", "", "", "", "", "_projectile"];
	if (!isNull _projectile) then { BCT_cpRounds pushBack [time, getPosASL _projectile, vectorNormalized velocity _projectile]; };
}];

private _startRun = {
	params ["_r"];
	_r forceSpeed -1;
	private _goal = _base vectorAdd [44.8, -1, 0];
	private _ok = [_r, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover,
		[[_goal, objNull, 2, createHashMapFromArray [["threatASL", aimPos _tgt]]], _tgt, "incoming fire"]] call bcombat_fnc_task_set;
	[_ok, "run: the cover move should be accepted"] call BCT_assertTrue;
	private _going = [{ [_r] call bcombat_fnc_cover_moving && { vectorMagnitude velocity _r >= 2 } }, 6, 0.05] call BCT_waitUntil;
	[_going, "run: the runner should be on his way"] call BCT_assertTrue;
};
private _options = {
	params ["_r"];
	[_sub] call _iniQuiet;
	private _s = createHashMapFromArray [["unit", _sub], ["level", 0], ["bold", 0.5], ["held", [_sub, "move"] call bcombat_fnc_owner_holds], ["options", []]];
	[_s, _r] call bcombat_fnc_covering_offer;
	(_s get "options") isNotEqualTo []
};
private _cover = {
	params ["_r", "_label"];
	private _res = "";
	isNil {
		[_sub] call _iniQuiet;
		_sub setVariable ["bcombat_covering_next", nil];
		_sub setAmmo [currentWeapon _sub, 30];
		_grp setCombatMode "YELLOW";
		_res = [_sub, _tgt, [_sub, "move"] call bcombat_fnc_owner_holds, false, false, "", _r] call bcombat_fnc_initiative_try;
	};
	private _runTo = [_r] call bcombat_fnc_cover_target;
	private _aim = [_sub, _tgt, call _place] call bcombat_fnc_covering_aim;
	[_res, "cover", format ["%1: he should cover the run (command=%2 task=%3 permitted=%4 stopped=%5 busy=%6 scout=%7 speed=%8 lean=%9 perceives runner=%10 his speed=%11 cover=%12 contact=%13 may fire at a place=%14 line open=%15 sees an enemy=%16 lane clear=%17 enemy to runner=%18)",
		_label, currentCommand _sub, [_sub] call bcombat_fnc_task_get_name, [_sub] call bcombat_fnc_may_give_covering_fire, [_sub] call bcombat_fnc_is_stopped, [_sub, true] call bcombat_fnc_is_command_busy,
		[_sub] call bcombat_fnc_scout_active, vectorMagnitude velocity _sub, _sub getVariable ["bcombat_lean", []], [_sub, _r] call bcombat_fnc_covering_perceives, vectorMagnitude velocity _r, _runTo,
		[_sub, _tgt] call bcombat_fnc_perceived_contact, [_sub] call bcombat_fnc_covering_may_fire_point, [_sub, _aim, _tgt] call bcombat_fnc_covering_point_open, [_sub] call bcombat_fnc_covering_sees_enemy,
		[_sub, [_sub] call bcombat_fnc_lof_muzzle_pos, _aim, _tgt, _r, _runTo, bcombat_covering_point_lane] call bcombat_fnc_covering_lane_clear,
		[_tgt, "VIEW", _r] checkVisibility [call _place, aimPos _r]]] call BCT_assertEqual;
	private _began = [{ !isNil { _sub getVariable "bcombat_covering_point" } }, 2, 0.02] call BCT_waitUntil;
	[_began, format ["%1: the burst at the remembered place should start", _label]] call BCT_assertTrue;
	private _took = [{ currentCommand _sub == "Suppress" }, 0.5, 0.02] call BCT_waitUntil;
	[_took, format ["%1: the engine should take the command (%2)", _label, currentCommand _sub]] call BCT_assertTrue;
};
// Everything the burst borrowed is back.
private _clean = {
	params ["_label", "_mode"];
	private _gone = [{ isNil { _sub getVariable "bcombat_covering_point" } && { currentCommand _sub != "Suppress" } }, 1, 0.02] call BCT_waitUntil;
	[_gone, format ["%1: the command should be gone within a second (%2)", _label, currentCommand _sub]] call BCT_assertTrue;
	[unitCombatMode _sub, _mode, format ["%1: his combat mode should be as before", _label]] call BCT_assertEqual;
	[isNil { _sub getVariable "bcombat_suppress_burst" }, format ["%1: no burst record may be left", _label]] call BCT_assertTrue;
	[time >= (_sub getVariable ["bcombat_lof_suppress_until", 0]), format ["%1: no suppressive window may be left open", _label]] call BCT_assertTrue;
	[typeOf assignedTarget _sub != "SuppressTarget" && { typeOf getAttackTarget _sub != "SuppressTarget" }, format ["%1: the marker of the place may not stay his target", _label]] call BCT_assertTrue;
};

// -------------------------------------------------------------------------
// R. Refusals, against the same run.
// -------------------------------------------------------------------------
["R"] call _remember;
[{ vectorMagnitude velocity _sub < 0.1 }, 4, 0.1] call BCT_waitUntil;
[_runners select 0] call _startRun;
private _refused = [];
private _near = [6, -4.5, 4.5] call _reeds;
{ _x hideObjectGlobal true } forEach _near;
isNil {
	private _r = _runners select 0;
	private _home = getPosASL _byst;
	_grp setCombatMode "YELLOW";
	_refused pushBack ["R0 nothing in the way", [_r] call _options, true];
	_refused pushBack ["R1 a machine gun", [_byst] call bcombat_fnc_covering_may_fire_point, false];
	_byst setPosASL ((getPosASL _sub) vectorAdd [3, 40, 0]);
	_refused pushBack ["R4 a friendly 3 m off the line 40 m out", [_r] call _options, false];
	private _aim = [_sub, _tgt, call _place] call bcombat_fnc_covering_aim;
	_refused pushBack ["R4 the same friendly and an ordinary burst's corridor",
		[_sub, [_sub] call bcombat_fnc_lof_muzzle_pos, _aim, _tgt, objNull, []] call bcombat_fnc_covering_lane_clear, true];
	_byst setPosASL _home;
	_sub doMove (_base vectorAdd [0, -8, 0]);
	_refused pushBack ["R2 a personal MOVE", [_sub] call bcombat_fnc_covering_may_fire_point, false];
	doStop _sub;
	_refused pushBack ["R3 a STOP that is not his cover hold's", [_sub] call bcombat_fnc_covering_may_fire_point, false];
	_sub doFollow _sub;
	_grp setCombatMode "BLUE";
};
{ deleteVehicle _x } forEach _near;
_near = [6, -4.5, 4.5] call _reeds;
sleep 0.2;
private _aimR = [_sub, _tgt, call _place] call bcombat_fnc_covering_aim;
_refused pushBack ["R5 reeds beside the shooter", [_sub, _aimR, _tgt] call bcombat_fnc_covering_point_open, false];
{ deleteVehicle _x } forEach _near;
private _mid = createVehicle ["Land_CncWall4_F", _base vectorAdd [0, 50, 0], [], 0, "CAN_COLLIDE"];
sleep 0.2;
_refused pushBack ["R6 a wall half way", [_sub, _aimR, _tgt] call bcombat_fnc_covering_point_open, false];
deleteVehicle _mid;
sleep 0.2;
_refused pushBack ["R6 the wall gone", [_sub, _aimR, _tgt] call bcombat_fnc_covering_point_open, true];
{
	_x params ["_label", "_got", "_want"];
	[_got, _want, _label] call BCT_assertEqual;
} forEach _refused;
[{ !([_runners select 0] call bcombat_fnc_cover_moving) }, 16, 0.1] call BCT_waitUntil;

// -------------------------------------------------------------------------
// K1. The run is covered.
// -------------------------------------------------------------------------
[_sub] call bcombat_fnc_task_clear;
[{ currentCommand _sub == "" && { vectorMagnitude velocity _sub < 0.1 } }, 8, 0.1] call BCT_waitUntil;
[currentCommand _sub, "", "K1: the shooter should hold no command"] call BCT_assertEqual;
["K1"] call _remember;
[_runners select 1] call _startRun;
BCT_cpRounds = [];
private _believed = call _place;
[_runners select 1, "K1"] call _cover;
private _aim1 = (_sub getVariable ["bcombat_covering_point", createHashMap]) getOrDefault ["aim", [0, 0, 0]];
[_aim1 distance2D _believed < 1.5, format ["K1: the aim is his own knowledge of the place (%1 m off it)", (_aim1 distance2D _believed) toFixed 1]] call BCT_assertTrue;
private _set = [{ typeOf assignedTarget _sub == "SuppressTarget" || { typeOf getAttackTarget _sub == "SuppressTarget" } }, 3, 0.05] call BCT_waitUntil;
[_set, format ["K1: he is set on the place and not on the enemy (%1)", [assignedTarget _sub, getAttackTarget _sub]]] call BCT_assertTrue;
private _t1 = time;
private _ended = [{ isNil { _sub getVariable "bcombat_suppress_burst" } }, 12, 0.05] call BCT_waitUntil;
[_ended, "K1: the burst should end with the run"] call BCT_assertTrue;
private _long = time - _t1;
[_long < bcombat_covering_burst_max + 0.5, format ["K1: the burst is bounded (%1 s)", _long toFixed 1]] call BCT_assertTrue;
["K1", "YELLOW"] call _clean;
private _rounds = +BCT_cpRounds;
// Once he has turned to the place.
private _off = (_rounds select { (_x select 0) - _t1 > 2.5 }) apply {
	_x params ["", "_p", "_v"];
	acos ((_v vectorDotProduct (vectorNormalized (_aim1 vectorDiff _p))) min 1)
};
[count _rounds >= 3, format ["K1: he should fire during the run (rounds=%1)", count _rounds]] call BCT_assertTrue;
[(_off findIf { _x > 5 }) < 0, format ["K1: every round follows the line (degrees off: %1)", _off apply { _x toFixed 1 }]] call BCT_assertTrue;
diag_log text format ["[BCOMBAT_TEST] INFO covering point K1 rounds=%1 lasted=%2 degrees=%3", count _rounds, _long toFixed 1, _off apply { _x toFixed 1 }];
private _again = [{ currentCommand _sub == "Suppress" || { typeOf getAttackTarget _sub == "SuppressTarget" } }, 5, 0.1] call BCT_waitUntil;
[_again, "K1: the engine must not take up the place again"] call BCT_assertFalse;
[_sub checkAIFeature "TARGET" && { _sub checkAIFeature "AUTOTARGET" } && { _sub checkAIFeature "FIREWEAPON" }, "K1: no lock may be left"] call BCT_assertTrue;

// -------------------------------------------------------------------------
// K2. From the STOP of a cover hold.
// -------------------------------------------------------------------------
_grp setCombatMode "BLUE";
[_sub] call bcombat_fnc_task_clear;
[{ vectorMagnitude velocity _sub < 0.1 }, 4, 0.1] call BCT_waitUntil;
doStop _sub;
[_sub, _sub, getPosATL _sub, [], time + 60, time + 90] call BCT_fakeCoverHold;
[_sub, "move", ["STOP", getPosATL _sub]] call bcombat_fnc_owner_note_issued;
[{ !([_sub] call bcombat_fnc_cover_stop_pending) }, 2, 0.02] call BCT_waitUntil;
[[_sub] call bcombat_fnc_cover_owns_stop, "K2 fixture: the hold should own the STOP"] call BCT_assertTrue;
private _spot = getPosATL _sub;
["K2"] call _remember;
[_runners select 2] call _startRun;
[_runners select 2, "K2"] call _cover;
sleep 1;
[[_sub] call bcombat_fnc_cover_owns_stop, "K2: the hold keeps its claim during the burst"] call BCT_assertTrue;
[{ isNil { _sub getVariable "bcombat_suppress_burst" } }, 12, 0.05] call BCT_waitUntil;
["K2", "YELLOW"] call _clean;
[currentCommand _sub, "STOP", "K2: the STOP is given back"] call BCT_assertEqual;
[[_sub] call bcombat_fnc_cover_owns_stop, "K2: and the hold still owns it"] call BCT_assertTrue;
[_sub distance2D _spot < 1.5, format ["K2: he has kept his place (%1 m)", (_sub distance2D _spot) toFixed 1]] call BCT_assertTrue;

// -------------------------------------------------------------------------
// K3. A reaction of his own. The hold's STOP is his, so the cover move replaces it.
// -------------------------------------------------------------------------
_grp setCombatMode "BLUE";
[_sub] call bcombat_fnc_task_clear;
[_sub, "move"] call bcombat_fnc_owner_release;
_sub doFollow _sub;
[{ currentCommand _sub == "" && { vectorMagnitude velocity _sub < 0.1 } }, 8, 0.1] call BCT_waitUntil;
["K3"] call _remember;
[_runners select 3] call _startRun;
[_runners select 3, "K3"] call _cover;
sleep 1.5;
private _from = getPosATL _sub;
private _own = [_sub, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover,
	[[_base vectorAdd [-12, -3, 0], objNull, 2, createHashMapFromArray [["threatASL", _aim1]]], _tgt, "incoming fire"]] call bcombat_fnc_task_set;
[_own, "K3: his own cover move should be accepted over the burst"] call BCT_assertTrue;
["K3", "YELLOW"] call _clean;
private _walked = [{ _sub distance2D _from > 3 }, 5, 0.1] call BCT_waitUntil;
[_walked, format ["K3: and he should walk (%1 m, command=%2)", (_sub distance2D _from) toFixed 1, currentCommand _sub]] call BCT_assertTrue;
[{ !([_sub] call bcombat_fnc_cover_moving) }, 10, 0.1] call BCT_waitUntil;

// -------------------------------------------------------------------------
// K4. The group holds fire. K5. An enemy in view.
// -------------------------------------------------------------------------
_grp setCombatMode "BLUE";
[_sub] call bcombat_fnc_task_clear;
[_sub, "move"] call bcombat_fnc_owner_release;
_sub doFollow _sub;
_sub setPosATL _base;
_sub setDir 0;
[{ currentCommand _sub == "" && { vectorMagnitude velocity _sub < 0.1 } }, 8, 0.1] call BCT_waitUntil;
["K4"] call _remember;
[_runners select 4] call _startRun;
[_runners select 4, "K4"] call _cover;
[{ BCT_cpRounds isNotEqualTo [] && { time - (BCT_cpRounds select -1 select 0) < 0.5 } }, 4, 0.05] call BCT_waitUntil;
_grp setCombatMode "BLUE";
private _held = time;
[{ isNil { _sub getVariable "bcombat_suppress_burst" } }, 1, 0.02] call BCT_waitUntil;
["K4", "BLUE"] call _clean;
sleep 2;
private _late = { (_x select 0) - _held > 0.2 } count BCT_cpRounds;
[_late, 0, "K4: not a round after the group holds fire"] call BCT_assertEqual;

[_sub] call bcombat_fnc_task_clear;
["K5"] call _remember;
[_runners select 5] call _startRun;
[_runners select 5, "K5"] call _cover;
sleep 1;
_tgt2 setPosATL (_base vectorAdd [60, 100, 0]);
_sub reveal [_tgt2, 4];
// The engine can take some seconds to have him see a man off to the side.
private _seen5 = [{ time - ((_sub targetKnowledge _tgt2) select 2) < 1 }, 5, 0.02] call BCT_waitUntil;
private _broke = [{ isNil { _sub getVariable "bcombat_covering_point" } }, 1, 0.02] call BCT_waitUntil;
[_broke, format ["K5: an enemy in view should end the burst (seen=%1)", _seen5]] call BCT_assertTrue;
["K5", "YELLOW"] call _clean;

_sub removeEventHandler ["FiredMan", _firedEH];
BCT_cpRounds = nil;
[[_sub, _byst, _tgt, _tgt2] + _runners + _objs + _belt] call BCT_cleanup;
bcombat_degradation_distance = _savedDetail;
bcombat_allow_initiative = _savedAllow;
bcombat_allow_covering_fire = _savedCovering;
bcombat_allow_suppressive_fire = _savedSuppressive;
bcombat_debug_enable = _savedDebug select 0;
bcombat_debug_levels = _savedDebug select 1;
