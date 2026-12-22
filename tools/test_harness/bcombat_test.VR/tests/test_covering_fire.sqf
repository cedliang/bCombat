// Covering fire: a settled soldier who sees a squadmate run for cover across ground an enemy he knows can see lays
// a burst on that enemy for the run. Every hard permission and the lane rule keep him from it. Cases:
//   L1-L6  the burst's corridor: a man in it, beside it, behind the muzzle, past its end, the runner's margin
//   P1-P4  which squadmates a soldier perceives: close, in view, behind a wall, out of range
//   W1-W2  the runner's way to his cover across the line refuses the burst; along the squad it does not
//   G1-G15 one run, one comparison per guard taken in the same frame: hold fire (group BLUE, GREEN, the soldier's
//          own BLUE), FIREWEAPON, TARGET, AUTOTARGET, SUPPRESSION locks, captive, the setting off, suppressive fire
//          off, no spare magazine, a friendly in the lane, a soldier engaging keeps at it, resting after a burst,
//          suppressed
//   C1     the same run, nothing in the way: he covers at initiative priority, fires, stops when the runner reaches
//          cover, and leaves nothing behind
//   C2     a second run: a squadmate steps into the burst's lane and the burst ends at once
//   H1-H5  why a running burst ends, on a covering record set up for the check: nothing (it goes on), the runner
//          still for over a second, no round fired in the first 2 s, a squadmate or the runner in the corridor
// The maintenance sweep is kept out of the way (bcombat_allow_initiative stays false) and the group holds fire
// outside the comparisons, so the cue that the run itself sends finds the shooter on hold fire. The other men of
// the group carry a SUPPRESSION lock, so they never cover a run themselves.

private _savedDetail = bcombat_degradation_distance;
private _savedAllow = bcombat_allow_initiative;
private _savedCovering = bcombat_allow_covering_fire;
private _savedSuppressive = bcombat_allow_suppressive_fire;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allow_covering_fire = true;
bcombat_allow_suppressive_fire = true;

(call compile preprocessFileLineNumbers "tests\initiative_helpers.sqf") params ["", "_iniQuiet"];

// -------------------------------------------------------------------------
// L. The corridor along a line 100 m north, 0.75 m wide at the muzzle and 2.75 m at the far end.
// -------------------------------------------------------------------------
private _a = [0, 0, 1];
private _b = [0, 100, 1];
{
	_x params ["_label", "_p", "_extra", "_want"];
	[[_p, _a, _b, _extra] call bcombat_fnc_covering_in_lane, _want, format ["%1", _label]] call BCT_assertEqual;
} forEach [
	["L1 a man 0.5 m off the line 10 m out is in the corridor", [0.5, 10, 0], 0, true],
	["L2 a man 2 m off the line 10 m out is clear of it", [2, 10, 0], 0, false],
	["L3 the corridor widens: 2.5 m off the line 90 m out is in it", [2.5, 90, 0], 0, true],
	["L4 a man behind the muzzle is not in front of it", [0, -1, 0], 0, false],
	["L5 a man past the end of the line is not in it", [0, 101, 0], 0, false],
	["L6 the runner's margin widens the corridor", [2, 10, 0], bcombat_covering_path_margin, true]
];
[([[0, 0, 1], [0, 80, 1]] call bcombat_fnc_covering_line) select 1, [0, 104, 1], "L: the line runs on 30% past the aim point"] call BCT_assertEqual;

// -------------------------------------------------------------------------
// Fixture: shooter at the base facing an unarmed enemy 80 m north in the open. Two runners of his group wait 6
// and 8 m east, held by a speed cap; their cover is a wall 40 m east. A bystander of the group stands behind.
// -------------------------------------------------------------------------
private _base = [3400, 8200, 0];
private _sub = [west, _base] call BCT_spawnUnit;
private _grp = group _sub;
private _run = _grp createUnit ["B_Soldier_F", _base vectorAdd [6, -1, 0], [], 0, "CAN_COLLIDE"];
private _run2 = _grp createUnit ["B_Soldier_F", _base vectorAdd [8, -2.5, 0], [], 0, "CAN_COLLIDE"];
private _byst = _grp createUnit ["B_Soldier_F", _base vectorAdd [-6, -6, 0], [], 0, "CAN_COLLIDE"];
_grp selectLeader _sub;
private _tgt = [east, _base vectorAdd [0, 80, 0]] call BCT_spawnUnit;
_tgt allowDamage false;
_tgt disableAI "ALL";
removeAllWeapons _tgt;
private _wall = createVehicle ["Land_CncWall4_F", _base vectorAdd [46, 0.6, 0], [], 0, "CAN_COLLIDE"];
_wall setDir 0;
// P3: a 2.6 m stone wall with a man of the group behind it, 60 m from the shooter.
private _stone = createVehicle ["Land_Stone_8m_F", _base vectorAdd [-40, -45, 0], [], 0, "CAN_COLLIDE"];
_stone setDir 0;
private _objs = [_wall, _stone];
{
	_x allowDamage false;
	_x allowFleeing 0;
	_x disableAI "AUTOCOMBAT";
	_x setDir 0;
} forEach [_sub, _run, _run2, _byst];
{ _x forceSpeed 0; _x disableAI "SUPPRESSION"; } forEach [_run, _run2, _byst];
_byst disableAI "PATH";
_grp setBehaviour "COMBAT";
_grp setCombatMode "BLUE";
private _ready = true;
{ if !([_x, 8] call BCT_waitUnitInit) then { _ready = false } } forEach [_sub, _run, _run2, _byst, _tgt];
[_ready, "fixture units should initialize"] call BCT_assertTrue;
{ _x reveal [_tgt, 4] } forEach [_sub, _run, _run2];
private _saw = [{ [_sub, _tgt] call bcombat_fnc_is_visible && { ((_sub targetKnowledge _tgt) select 2) >= 0 } }, 8, 0.1] call BCT_waitUntil;
[_saw, "fixture: the shooter should see the enemy"] call BCT_assertTrue;
[{ vectorMagnitude velocity _sub < 0.1 && { vectorMagnitude velocity _run < 0.1 } }, 6, 0.1] call BCT_waitUntil;

// Rounds the shooter fires, counted from here.
_sub setVariable ["BCT_shots", 0];
private _firedEH = _sub addEventHandler ["FiredMan", { (_this select 0) setVariable ["BCT_shots", ((_this select 0) getVariable ["BCT_shots", 0]) + 1] }];

// -------------------------------------------------------------------------
// P. Which squadmates the shooter perceives.
// -------------------------------------------------------------------------
private _bystHome = getPosASL _byst;
[[_sub, _run] call bcombat_fnc_covering_perceives, "P1 a squadmate 6 m away is perceived"] call BCT_assertTrue;
private _perceived = [];
isNil {
	{
		_byst setPosASL (AGLToASL (_base vectorAdd _x));
		_perceived pushBack ([_sub, _byst] call bcombat_fnc_covering_perceives);
	} forEach [[-40, -42, 0], [-40, -47, 0], [-110, 0, 0]];
	_byst setPosASL _bystHome;
};
[_perceived select 0, "P2 a squadmate 60 m away in the open is perceived"] call BCT_assertTrue;
[_perceived select 1, "P3 a squadmate 60 m away behind a wall is not perceived"] call BCT_assertFalse;
[_perceived select 2, "P4 a squadmate 110 m away is not perceived"] call BCT_assertFalse;

// -------------------------------------------------------------------------
// W. The runner's way to his cover against the burst's line, the shooter's muzzle to the enemy's chest.
// -------------------------------------------------------------------------
private _muzzle = [_sub] call bcombat_fnc_lof_muzzle_pos;
[[_sub, _muzzle, aimPos _tgt, _tgt, _run, _base vectorAdd [-20, 40, 0]] call bcombat_fnc_covering_lane_clear,
	"W1 a run across the line to the enemy must refuse the burst"] call BCT_assertFalse;
[[_sub, _muzzle, aimPos _tgt, _tgt, _run, _base vectorAdd [44.8, -1, 0]] call bcombat_fnc_covering_lane_clear,
	"W2 a run along the squad, clear of the line, allows it"] call BCT_assertTrue;

// -------------------------------------------------------------------------
// The run. Starts a cover move for _r to _goal and waits until he is on his way at a run's pace.
// -------------------------------------------------------------------------
private _startRun = {
	params ["_r", "_goal"];
	_r forceSpeed -1;
	private _meta = createHashMapFromArray [["threatASL", aimPos _tgt]];
	private _ok = [_r, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 2, _meta], _tgt, "incoming fire"]] call bcombat_fnc_task_set;
	[_ok, format ["run: the cover move to %1 should be accepted", _goal]] call BCT_assertTrue;
	[{ [_r] call bcombat_fnc_cover_moving && { vectorMagnitude velocity _r >= 2 } }, 6, 0.05] call BCT_waitUntil
};
private _goal = _base vectorAdd [44.8, -1, 0];
private _going = [_run, _goal] call _startRun;
[_going, "run: the runner should be on his way"] call BCT_assertTrue;
// The cue the run sends looks once or twice in the next 1.9 s and finds the group on hold fire.
[[_sub] call bcombat_fnc_has_task, "run: on hold fire the cue must start nothing"] call BCT_assertFalse;

private _mags = [];
private _guards = [
	["G1 group hold fire (BLUE)", { _grp setCombatMode "BLUE" }, {}],
	["G2 group hold fire (GREEN)", { _grp setCombatMode "GREEN" }, {}],
	["G3 the soldier's own hold fire", { _sub setUnitCombatMode "BLUE" }, { _sub setUnitCombatMode "YELLOW" }],
	["G4 FIREWEAPON lock", { _sub disableAI "FIREWEAPON" }, { _sub enableAI "FIREWEAPON" }],
	["G5 TARGET lock", { _sub disableAI "TARGET" }, { _sub enableAI "TARGET" }],
	["G6 AUTOTARGET lock", { _sub disableAI "AUTOTARGET" }, { _sub enableAI "AUTOTARGET" }],
	["G7 SUPPRESSION lock", { _sub disableAI "SUPPRESSION" }, { _sub enableAI "SUPPRESSION" }],
	["G8 captive", { _sub setCaptive true }, { _sub setCaptive false }],
	["G9 covering fire off", { bcombat_allow_covering_fire = false }, { bcombat_allow_covering_fire = true }],
	["G10 suppressive fire off", { bcombat_allow_suppressive_fire = false }, { bcombat_allow_suppressive_fire = true }],
	["G11 no spare magazine", { _mags = magazines _sub; _sub removeMagazines currentMagazine _sub }, { { _sub addMagazine _x } forEach _mags }],
	["G12 a friendly in the lane", { _byst setPosASL ((getPosASL _sub) vectorAdd [0.3, 15, 0]) }, { _byst setPosASL _bystHome }],
	["G13 a soldier who has just fired keeps at it", { _sub setVariable ["bcombat_fire_time", time] }, {}],
	["G14 resting after a burst", { _sub setVariable ["bcombat_covering_next", time + 5] }, { _sub setVariable ["bcombat_covering_next", nil] }],
	["G15 suppressed", { _sub setVariable ["bcombat_suppression_level", 80] }, {}]
];
private _try = {
	params ["_r"];
	[_sub] call _iniQuiet;
	_grp setCombatMode "YELLOW";
	[_sub, _tgt, [_sub, "move"] call bcombat_fnc_owner_holds, false, false, "", _r] call bcombat_fnc_initiative_try
};
private _results = [];
private _res1 = "";
private _working = false;
isNil {
	{
		_x params ["_label", "_apply", "_undo"];
		[_sub] call _iniQuiet;
		_grp setCombatMode "YELLOW";
		call _apply;
		private _res = [_sub, _tgt, [_sub, "move"] call bcombat_fnc_owner_holds, false, false, "", _run] call bcombat_fnc_initiative_try;
		private _task = [_sub] call bcombat_fnc_task_get_name;
		call _undo;
		_grp setCombatMode "BLUE";
		if ([_sub] call bcombat_fnc_has_task) then { [_sub] call bcombat_fnc_task_yield_initiative; };
		_results pushBack [_label, _res, _task];
	} forEach _guards;
	// G13 needs a working view: the carrying-on score it relies on.
	_working = ([_sub, _tgt] call bcombat_fnc_is_visible) && { ([_sub, _sub targetKnowledge _tgt, time] call bcombat_fnc_sight_fix) isNotEqualTo [] };
	// C1: nothing in the way.
	_res1 = [_run] call _try;
};
{
	_x params ["_label", "_res", "_task"];
	[_res != "cover" && { _task != "bcombat_fnc_task_fire" }, format ["%1: must not lay covering fire (result=%2 task=%3)", _label, _res, _task]] call BCT_assertTrue;
} forEach _results;
[_working, "G13: the shooter should have a working view of the enemy"] call BCT_assertTrue;

// -------------------------------------------------------------------------
// C1. He covers the run.
// -------------------------------------------------------------------------
[_res1, "cover", "C1: a watching soldier should cover the run"] call BCT_assertEqual;
[[_sub] call bcombat_fnc_task_get_name, "bcombat_fnc_task_fire", "C1: a fire task should run"] call BCT_assertEqual;
[(_sub getVariable ["bcombat_task", []]) param [2, -99], bcombat_task_prio_initiative, "C1: at initiative priority"] call BCT_assertEqual;
[[_sub, _run] call bcombat_fnc_task_covers, "C1: the fire task should cover this runner"] call BCT_assertTrue;
[[_sub] call bcombat_fnc_has_reactive_task, "C1: covering fire is not a reaction"] call BCT_assertFalse;
private _burst1 = [{ !isNil { _sub getVariable "bcombat_suppress_burst" } }, 2, 0.05] call BCT_waitUntil;
[_burst1, "C1: the covering burst should start"] call BCT_assertTrue;
[(_sub getVariable ["bcombat_covering_next", -1]) > time, "C1: a rest should follow the burst"] call BCT_assertTrue;
private _shots0 = _sub getVariable ["BCT_shots", 0];
private _arrived = [{ !([_run] call bcombat_fnc_cover_moving) || { !alive _run } }, 16, 0.1] call BCT_waitUntil;
[_arrived, format ["C1: the runner should reach his cover (%1 m to go)", (_run distance2D _goal) toFixed 1]] call BCT_assertTrue;
private _shots = (_sub getVariable ["BCT_shots", 0]) - _shots0;
[_shots >= 2, format ["C1: the shooter should fire during the run (rounds=%1)", _shots]] call BCT_assertTrue;
// Still for a second, the runner has reached his cover: the burst ends.
private _ended1 = [{ isNil { _sub getVariable "bcombat_suppress_burst" } }, 3, 0.05] call BCT_waitUntil;
[_ended1, "C1: the burst should end once the runner is in cover"] call BCT_assertTrue;
private _done1 = [{ !([_sub] call bcombat_fnc_has_task) }, 6, 0.1] call BCT_waitUntil;
[_done1, "C1: the fire task should end"] call BCT_assertTrue;
[getForcedSpeed _sub, -1, "C1: forceSpeed must not be stranded"] call BCT_assertEqual;
[_sub checkAIFeature "TARGET" && { _sub checkAIFeature "AUTOTARGET" } && { _sub checkAIFeature "FIREWEAPON" }, "C1: TARGET, AUTOTARGET and FIREWEAPON must be enabled"] call BCT_assertTrue;
[currentCommand _sub != "STOP", format ["C1: must not be stranded in STOP (cmd=%1)", currentCommand _sub]] call BCT_assertTrue;
[time >= (_sub getVariable ["bcombat_lof_suppress_until", 0]), "C1: no suppressive window may be left open"] call BCT_assertTrue;

// -------------------------------------------------------------------------
// C2. A second run; a squadmate steps into the burst's lane.
// -------------------------------------------------------------------------
_grp setCombatMode "BLUE";
_sub setVariable ["bcombat_covering_next", nil];
diag_log text format ["[BCOMBAT_TEST] INFO covering C1 rounds=%1 left=%2", _shots, _sub ammo currentWeapon _sub];
// The first burst can leave fewer rounds in the magazine than a covering burst needs.
_sub setAmmo [currentWeapon _sub, 30];
[{ vectorMagnitude velocity _sub < 0.1 }, 4, 0.1] call BCT_waitUntil;
private _going2 = [_run2, _base vectorAdd [47.2, -1, 0]] call _startRun;
[_going2, "C2: the second runner should be on his way"] call BCT_assertTrue;
private _res2 = "";
private _why2 = [];
isNil {
	_res2 = [_run2] call _try;
	_why2 = [behaviour _sub, currentCommand _sub, [_sub] call bcombat_fnc_has_task, _sub ammo currentWeapon _sub, _sub getVariable ["bcombat_suppression_level", 0],
		vectorMagnitude velocity _sub, [_sub, _run2] call bcombat_fnc_covering_perceives, [_run2] call bcombat_fnc_cover_target, vectorMagnitude velocity _run2];
};
[_res2, "cover", format ["C2: the shooter should cover the second run (behaviour, command, task, rounds, level, speed, perceives, cover, runner speed: %1)", _why2]] call BCT_assertEqual;
private _burst2 = [{ !isNil { _sub getVariable "bcombat_suppress_burst" } }, 2, 0.05] call BCT_waitUntil;
[_burst2, "C2: the covering burst should start"] call BCT_assertTrue;
sleep 0.5;
_byst setPosASL ((getPosASL _sub) vectorAdd [0.3, 15, 0]);
private _ended2 = [{ isNil { _sub getVariable "bcombat_suppress_burst" } }, 0.6, 0.02] call BCT_waitUntil;
[_ended2, "C2: a squadmate in the lane must end the burst at once"] call BCT_assertTrue;
private _rec2 = (_sub getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["covering", []];
[_rec2 isEqualTo [] || { (_rec2 select 1) <= 0 }, format ["C2: the covering record must be spent (%1)", _rec2]] call BCT_assertTrue;
private _done2 = [{ !([_sub] call bcombat_fnc_has_task) }, 4, 0.1] call BCT_waitUntil;
[_done2, "C2: the fire task should end"] call BCT_assertTrue;
[time >= (_sub getVariable ["bcombat_lof_suppress_until", 0]), "C2: no suppressive window may be left open"] call BCT_assertTrue;
_byst setPosASL _bystHome;

// -------------------------------------------------------------------------
// H. The burst's watch, on a record set up and removed in one frame: the runner stands in his cover.
// -------------------------------------------------------------------------
private _hold = [];
isNil {
	private _runHome = getPosASL _run;
	private _savedFire = _sub getVariable ["bcombat_fire_time", -1e6];
	private _check = {
		params ["_moved", "_start", "_fired"];
		_sub setVariable ["bcombat_fire_time", _fired];
		_sub setVariable ["bcombat_fire_state", createHashMapFromArray [["covering", [_run, time + 5, aimPos _tgt, _moved, _start]]]];
		private _why = [_sub] call bcombat_fnc_covering_hold;
		_sub setVariable ["bcombat_fire_state", nil];
		_why
	};
	_hold pushBack ([time, time - 1, time] call _check);
	_hold pushBack ([time - 1.5, time - 3, time] call _check);
	_hold pushBack ([time, time - 3, time - 10] call _check);
	_byst setPosASL ((getPosASL _sub) vectorAdd [0.3, 15, 0]);
	_hold pushBack ([time, time - 1, time] call _check);
	_byst setPosASL _bystHome;
	_run setPosASL ((getPosASL _sub) vectorAdd [-0.3, 25, 0]);
	_hold pushBack ([time, time - 1, time] call _check);
	_run setPosASL _runHome;
	_sub setVariable ["bcombat_fire_time", _savedFire];
};
[_hold, ["", "runner stopped", "no rounds", "friendly near the line", "runner near the line"],
	"H1-H5: the burst goes on, then ends for a still runner, no rounds, a squadmate and the runner in its corridor"] call BCT_assertEqual;

_sub removeEventHandler ["FiredMan", _firedEH];
[[_sub, _run, _run2, _byst, _tgt] + _objs] call BCT_cleanup;
bcombat_degradation_distance = _savedDetail;
bcombat_allow_initiative = _savedAllow;
bcombat_allow_covering_fire = _savedCovering;
bcombat_allow_suppressive_fire = _savedSuppressive;
