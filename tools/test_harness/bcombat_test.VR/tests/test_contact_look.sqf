// Experimental: Look Before Lying Down. The first close round gives a soldier who is up a few seconds on one knee
// before he goes flat.
//
// The stance asked of him, straight after the round:
//   L1 setting off: flat                     L2 setting on: one knee, and the record has an end
//   L3 hit since: flat                       L4 a round within a metre, first or later: flat
//   L5 heavy suppression: flat               L6 the time is up: flat
//   L7 he knows the shooter: one knee while it shows him the shooter, flat once a wall blocks it
//   L8 already prone: flat                   L9 a round shortly before: no second look
//   L10 what the stance rules refuse stays refused: captive, throwing, a roof under him, an enemy at close range
//   L11 the end of suppression and the loss of the soldier clear the record
// The body, under a round every second for 11 s:
//   L12 setting off: prone within 4 s        L13 setting on: not prone during the look, prone after it

private _saved = [bcombat_degradation_distance, bcombat_allow_contact_look, bcombat_allow_cover, bcombat_allow_fire_back,
	bcombat_allow_smoke_grenades, bcombat_allow_suppressive_fire, bcombat_allow_prone_rolls, bcombat_stance_prone_min_distance];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_cover = false;
bcombat_allow_fire_back = false;
bcombat_allow_smoke_grenades = false;
bcombat_allow_suppressive_fire = false;
bcombat_allow_prone_rolls = false;
bcombat_stance_prone_min_distance = 50;

private _base = [4700, 7800, 0];
private _u = [west, _base] call BCT_spawnUnit;
private _e = [east, _base vectorAdd [0, 90, 0]] call BCT_spawnUnit;
{
	_x allowDamage false;
	_x allowFleeing 0;
	(group _x) setCombatMode "BLUE";
} forEach [_u, _e];
// Outside COMBAT Arma takes a weak stance request back within a frame.
(group _u) setBehaviour "COMBAT";
{ _u disableAI _x } forEach ["PATH", "AUTOCOMBAT", "TARGET", "AUTOTARGET"];
_e disableAI "ALL";
removeAllWeapons _e;
_u setDir 0;
[[_u, 8] call BCT_waitUnitInit, "the soldier should initialize"] call BCT_assertTrue;
private _objects = [];

// A quiet soldier again, with no suppression and no record of a round.
private _quiet = {
	[_u] call bcombat_fnc_suppression_end;
	_u setVariable ["bcombat_suppression_time", -999];
	_u setVariable ["bcombat_bullet_last_window", nil];
	_u setVariable ["bcombat_last_hit", nil];
};
private _round = { [_u, _e, getPosATL _e, _this] call bcombat_fnc_bullet_incoming; };
// The stance bCombat wants of him now, while the prone part of the suppression window is open. A stance he already
// has comes back empty, so the caller reads it from a soldier in another one.
private _wanted = { [_u, time + 8, time + 15, time + 25] call bcombat_fnc_stance_set };
private _stand = {
	call _quiet;
	_u setUnitPos "UP";
	[[{ stance _u == "STAND" }, 8] call BCT_waitUntil, format ["the soldier should stand (%1)", stance _u]] call BCT_assertTrue;
	_u setUnitPos "AUTO";
};
call _stand;

isNil {
	bcombat_allow_contact_look = false;
	call _quiet;
	3 call _round;
	[_u getVariable ["bcombat_contact_look", []], [], "L1 setting off: no record"] call BCT_assertEqual;
	[call _wanted, "Down", "L1 setting off: flat"] call BCT_assertEqual;

	bcombat_allow_contact_look = true;
	call _quiet;
	3 call _round;
	private _look = _u getVariable ["bcombat_contact_look", []];
	[_look, [time, time + bcombat_contact_look_seconds], "L2 the first close round opens a look"] call BCT_assertEqual;
	[call _wanted, "Middle", "L2 one knee"] call BCT_assertEqual;
	bcombat_allow_contact_look = false;
	[call _wanted, "Down", "L2 switching the setting off ends it at once"] call BCT_assertEqual;
	bcombat_allow_contact_look = true;

	_u setVariable ["bcombat_last_hit", time];
	[call _wanted, "Down", "L3 a hit since: flat"] call BCT_assertEqual;
	_u setVariable ["bcombat_last_hit", nil];

	0.5 call _round;
	[call _wanted, "Down", "L4 a later round within a metre: flat"] call BCT_assertEqual;
	call _quiet;
	0.5 call _round;
	[call _wanted, "Down", "L4 a first round within a metre: flat"] call BCT_assertEqual;

	call _quiet;
	3 call _round;
	_u setVariable ["bcombat_suppression_level", 61];
	[call _wanted, "Down", "L5 heavy suppression: flat"] call BCT_assertEqual;
	_u setVariable ["bcombat_suppression_level", 60];
	[call _wanted, "Middle", "L5 at the limit: one knee"] call BCT_assertEqual;

	_u setVariable ["bcombat_contact_look", [time - 7, time - 1]];
	[call _wanted, "Down", "L6 the time is up: flat"] call BCT_assertEqual;

	call _quiet;
	_u setVariable ["bcombat_suppression_time", time - 5];
	3 call _round;
	[_u getVariable ["bcombat_contact_look", []], [], "L9 a round 5 s before: no second look"] call BCT_assertEqual;
	[call _wanted, "Down", "L9 flat"] call BCT_assertEqual;

	call _quiet;
	3 call _round;
	_u setCaptive true;
	[call _wanted, "", "L10 a captive gets no stance"] call BCT_assertEqual;
	_u setCaptive false;
	private _task = [] spawn { sleep 5 };
	_u setVariable ["bcombat_task", [_task, "bcombat_fnc_task_throw", bcombat_task_prio_cover, []]];
	[call _wanted, "", "L10 a throw keeps the body"] call BCT_assertEqual;
	_u setVariable ["bcombat_task", nil];
	terminate _task;

	call _quiet;
	3 call _round;
	[_u] call bcombat_fnc_suppression_end;
	[isNil { _u getVariable "bcombat_contact_look" }, "L11 the end of suppression clears the record"] call BCT_assertTrue;
	call _quiet;
};

// L7: he learns the shooter by looking at him, then a wall goes up in front.
call _stand;
_u doWatch _e;
_u reveal [_e, 4];
private _knows = [{ ([_u, _u targetKnowledge _e] call bcombat_fnc_opening_age) >= 0 }, 8] call BCT_waitUntil;
[_knows, "L7 the soldier should have seen the shooter himself"] call BCT_assertTrue;
if (_knows) then {
	isNil {
		call _quiet;
		3 call _round;
		[call _wanted, "Middle", "L7 one knee shows him the shooter"] call BCT_assertEqual;
	};
	private _wall = createVehicle ["Land_CncWall4_F", _base vectorAdd [0, 2, 0], [], 0, "CAN_COLLIDE"];
	_wall setPosATL (_base vectorAdd [0, 2, 0]);
	_objects pushBack _wall;
	sleep 0.3;
	isNil {
		// Straight from the rule: behind a wall this near the prone muzzle is blocked too, and that keeps him on one
		// knee as it always has.
		[[_u, _e] call bcombat_fnc_contact_look_holds, "L7 a wall in the way ends the look"] call BCT_assertFalse;
		[[_u, objNull] call bcombat_fnc_contact_look_holds, "L7 an unknown shooter keeps it"] call BCT_assertTrue;
	};
	deleteVehicle _wall;
};
_u doWatch objNull;

// L10: an enemy he knows of at close range keeps the crouch the setting always gave.
call _stand;
isNil {
	call _quiet;
	bcombat_stance_prone_min_distance = 200;
	bcombat_allow_contact_look = false;
	3 call _round;
	private _near = call _wanted;
	bcombat_allow_contact_look = true;
	[call _wanted, _near, "L10 the close-range rule decides alike with the setting on"] call BCT_assertEqual;
	bcombat_stance_prone_min_distance = 50;
	call _quiet;
};

// The body. Returns the seconds until he is prone, or -1. _posture takes the first changes for the log.
private _posture = [];
private _underFire = {
	params ["_on"];
	call _stand;
	bcombat_allow_contact_look = _on;
	private _t0 = time;
	private _next = 0;
	private _prone = -1;
	private _last = [];
	while { time < _t0 + 11 } do {
		if (time >= _next) then { 3 call _round; _next = time + 1; };
		private _is = [stance _u, unitPos _u];
		if (_is isNotEqualTo _last && { count _posture < 12 }) then { _posture pushBack ([(time - _t0) toFixed 2] + _is); _last = _is; };
		if (_prone < 0 && { stance _u == "PRONE" }) then { _prone = time - _t0; };
		sleep 0.05;
	};
	call _quiet;
	_prone
};
private _off = [false] call _underFire;
_posture = [];
private _on = [true] call _underFire;
diag_log format ["[BCOMBAT_TEST] INFO contact look: prone after %1 s with the setting off, %2 s on %3", _off, _on, _posture];
[_off >= 0 && { _off < 4 }, format ["L12 setting off: prone within 4 s (%1)", _off]] call BCT_assertTrue;
[_on < 0 || { _on >= bcombat_contact_look_seconds }, format ["L13 setting on: not prone during the look (%1)", _on]] call BCT_assertTrue;
[(_posture findIf { _x select 1 == "CROUCH" }) >= 0, "L13 setting on: on one knee first"] call BCT_assertTrue;
[_on >= 0, format ["L13 setting on: prone once it is over (%1)", _on]] call BCT_assertTrue;

// L8: a soldier who is already flat stays flat.
_u setUnitPos "DOWN";
[{ stance _u == "PRONE" }, 6] call BCT_waitUntil;
_u setUnitPos "AUTO";
isNil {
	call _quiet;
	3 call _round;
	[_u getVariable ["bcombat_contact_look", []], [], format ["L8 no look for a soldier who is %1", stance _u]] call BCT_assertEqual;
	call _quiet;
};

_saved params ["_distance", "_lookOn", "_cover", "_fireBack", "_smoke", "_suppressive", "_rolls", "_proneMin"];
bcombat_stance_prone_min_distance = _proneMin;
bcombat_allow_prone_rolls = _rolls;
bcombat_allow_suppressive_fire = _suppressive;
bcombat_allow_smoke_grenades = _smoke;
bcombat_allow_fire_back = _fireBack;
bcombat_allow_cover = _cover;
bcombat_allow_contact_look = _lookOn;
bcombat_degradation_distance = _distance;
bcombat_player_positions_until = -1;
[_objects + [_u, _e]] call BCT_cleanup;
