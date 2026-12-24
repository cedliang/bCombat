// The danger FSM's fallback (a stop of 4 to 8 s to fire, and a freeze signal) belongs to bCombat: Arma's own infantry
// has neither. A soldier bCombat does not run must therefore get neither, so that switching bCombat off, or leaving a
// soldier out, means Arma alone.
//
// Questions put to the two handlers, on one conscious rifleman who meets every other condition:
//   F1 the setting is off
//   F2 left out by side: only another side is allowed
//   F3 left out by group: only another group is allowed
//   F4 left out by unit: only another soldier is allowed
//   F5 beyond the detail distance, with no lists and named in a list: he gets neither. Within it he keeps both: the FSM
//      then asks the handlers only for a soldier bCombat is not running, such as a captive or a fleeing one
// Squads that walk up to a visible enemy, with the real danger FSM:
//   F6 one left out beside one in scope beyond the detail distance: neither stops or signals, both open fire
//   F7 the setting is off: no stop and no signal

private _saved = [bcombat_enable, bcombat_allowed_sides, bcombat_allowed_groups, bcombat_allowed_units, bcombat_degradation_distance];
private _spawned = [];
bcombat_enable = true;
bcombat_allowed_sides = [];
bcombat_allowed_groups = [];
bcombat_allowed_units = [];
// F1 to F4 ask about scope alone, so the rifleman is within the detail distance for them.
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;

// Where this test stands matters to others. Its squads meet enemies who are deleted alive at the end, and Arma keeps
// such enemies in a side's memory and treats the ground for some 600 m around as dangerous for the rest of the mission
// (docs/research/used_ground.md). test_attack_codex needs fresh ground at y 600 right across the map, and failed every
// time this test had run before it at y 350 to 700. So it stands east of the map's edge, 2 km from the nearest such lane.
private _unit = [west, [9500, 2000, 0]] call BCT_spawnUnit;
private _other = [west, [9500, 2030, 0]] call BCT_spawnUnit;
_spawned append [_unit, _other];
[[_unit, 8] call BCT_waitUnitInit, "the rifleman should initialize"] call BCT_assertTrue;
{ (group _x) setCombatMode "YELLOW"; _x setUnitCombatMode "YELLOW"; _x forceSpeed -1; } forEach [_unit, _other];

// Both handlers for _unit now: [may he stop, does he signal]. The signal's cooldown is written whenever it runs.
private _ask = {
	_unit setVariable ["lastGestFreezeT", nil];
	[_unit] call bcombat_fnc_danger_signal_enemy;
	[[_unit] call bcombat_fnc_danger_fallback_may_stop, !isNil { _unit getVariable "lastGestFreezeT" }]
};

[[_unit] call bcombat_fnc_is_in_detail_range, "F5 the rifleman should be within the detail distance"] call BCT_assertTrue;
[call _ask, [true, true], "F5 within the detail distance, no lists: he may stop and signal"] call BCT_assertEqual;
bcombat_allowed_units = [_unit];
[call _ask, [true, true], "F5 within the detail distance, named in a list: he may stop and signal"] call BCT_assertEqual;
bcombat_allowed_units = [];

bcombat_enable = false;
[call _ask, [false, false], "F1 setting off: no stop, no signal"] call BCT_assertEqual;
bcombat_enable = true;

bcombat_allowed_sides = [independent];
[call _ask, [false, false], "F2 left out by side: no stop, no signal"] call BCT_assertEqual;
bcombat_allowed_sides = [];

bcombat_allowed_groups = [group _other];
[call _ask, [false, false], "F3 left out by group: no stop, no signal"] call BCT_assertEqual;
bcombat_allowed_groups = [];

bcombat_allowed_units = [_other];
[call _ask, [false, false], "F4 left out by unit: no stop, no signal"] call BCT_assertEqual;
bcombat_allowed_units = [];

[call _ask, [true, true], "F5 back in scope: he may stop and signal again"] call BCT_assertEqual;

// No player is near on a dedicated server, so from here on everyone is beyond the detail distance.
bcombat_degradation_distance = 1250;
bcombat_player_positions_until = -1;
_unit setVariable ["bcombat_degradation_cache", nil];
[[_unit] call bcombat_fnc_is_in_detail_range, "F5 the rifleman should be beyond the detail distance"] call BCT_assertFalse;
[call _ask, [false, false], "F5 beyond the detail distance, no lists: no stop, no signal"] call BCT_assertEqual;
bcombat_allowed_units = [_unit];
[call _ask, [false, false], "F5 beyond the detail distance, named in a list: no stop, no signal"] call BCT_assertEqual;
bcombat_allowed_units = [];

// Four riflemen in file on a Move waypoint, with an armed enemy in plain sight 150 m ahead who does nothing.
private _squad = {
	params ["_x0", "_y0"];
	private _g = createGroup [west, true];
	for "_i" from 0 to 3 do {
		private _u = _g createUnit ["B_Soldier_F", [_x0 - 5 * _i, _y0, 0], [], 0, "NONE"];
		_u setPosATL [_x0 - 5 * _i, _y0 + 3 * (_i mod 2), 0];
		_u setDir 90;
		_u allowDamage false;
		_u allowFleeing 0;
		_u addEventHandler ["FiredMan", { params ["_who"]; _who setVariable ["BCT_shots", (_who getVariable ["BCT_shots", 0]) + 1]; }];
		_spawned pushBack _u;
	};
	_g setBehaviour "AWARE";
	_g setCombatMode "YELLOW";
	(_g addWaypoint [[_x0 + 400, _y0, 0], 0]) setWaypointType "MOVE";
	private _enemy = [east, [_x0 + 150, _y0, 0]] call BCT_spawnUnit;
	_enemy allowDamage false;
	_enemy setDir 270;
	{ _enemy disableAI _x } forEach ["TARGET", "AUTOTARGET", "FIREWEAPON", "MOVE", "PATH"];
	_enemy setUnitPos "UP";
	(group _enemy) setCombatMode "BLUE";
	_spawned pushBack _enemy;
	units _g
};

// Watches the squads for _time s: for each one [soldiers seen held at forced speed 0, soldiers who signalled, shots].
private _watch = {
	params ["_squads", "_time"];
	private _held = _squads apply { [] };
	private _end = time + _time;
	while { time < _end } do {
		{
			private _seen = _held select _forEachIndex;
			{ if (getForcedSpeed _x == 0) then { _seen pushBackUnique _x; }; } forEach _x;
		} forEach _squads;
		sleep 0.1;
	};
	private _out = [];
	{
		private _shots = 0;
		{ _shots = _shots + (_x getVariable ["BCT_shots", 0]); } forEach _x;
		_out pushBack [count (_held select _forEachIndex), { !isNil { _x getVariable "lastGestFreezeT" } } count _x, _shots];
	} forEach _squads;
	_out
};

private _far = [10300, 2000] call _squad;
bcombat_allowed_groups = [group (_far select 0)];
private _out = [9500, 2350] call _squad;
([[_out, _far], 14] call _watch) params ["_outSaw", "_farSaw"];
diag_log format ["[BCOMBAT_TEST] INFO fallback scope [held, signalled, shots]: left out %1, beyond the detail distance %2", _outSaw, _farSaw];
[(_outSaw select 2) > 0, format ["F6 the squad left out should open fire, or the case proves nothing (%1)", _outSaw]] call BCT_assertTrue;
[_outSaw select [0, 2], [0, 0], "F6 left out: nobody is held or signals"] call BCT_assertEqual;
[(_farSaw select 2) > 0, format ["F6 the squad beyond the detail distance should open fire, or the case proves nothing (%1)", _farSaw]] call BCT_assertTrue;
[_farSaw select [0, 2], [0, 0], "F6 beyond the detail distance: nobody is held or signals"] call BCT_assertEqual;
{ deleteVehicle _x } forEach (_out + _far);

bcombat_allowed_groups = [];
bcombat_enable = false;
private _off = [10300, 2350] call _squad;
private _offSaw = ([[_off], 14] call _watch) select 0;
diag_log format ["[BCOMBAT_TEST] INFO fallback scope [held, signalled, shots]: setting off %1", _offSaw];
[(_offSaw select 2) > 0, format ["F7 the squad should open fire, or the case proves nothing (%1)", _offSaw]] call BCT_assertTrue;
[_offSaw select [0, 2], [0, 0], "F7 setting off: nobody is held or signals"] call BCT_assertEqual;

_saved params ["_enable", "_sides", "_groups", "_units", "_distance"];
bcombat_enable = _enable;
bcombat_allowed_sides = _sides;
bcombat_allowed_groups = _groups;
bcombat_allowed_units = _units;
bcombat_degradation_distance = _distance;
bcombat_player_positions_until = -1;
[_spawned select { !isNull _x }] call BCT_cleanup;
