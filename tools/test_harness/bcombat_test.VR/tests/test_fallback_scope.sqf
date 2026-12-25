// Whoever bCombat is not running gets Arma's own danger handling. Arma's infantry has no danger FSM, so bCombat's must do
// nothing to him: no stop of 4 to 8 s when he can fire (forced speed 0) and no freeze signal. It used to do both.
//
// Squads of four with an armed enemy in plain sight 150 m ahead who does nothing, and the real danger FSM. The first
// three kinds are in bCombat's scope and within the detail distance. On foot they walk towards the enemy.
//   F1 captives with their rifles
//   F2 soldiers of the civilian side, which the mission has made hostile to the enemy
//   F3 soldiers sitting in a car with seats they can fire from: no signal. The stop only ever took a man on foot
//   F4 left out of bCombat by group
//   F5 beyond the detail distance
//   F6 the setting is off
// Arma makes a squad flee only from something like a tank, some 6 to 12 s after it is seen. A probe covers that instead
// (docs/research/probes/danger_fallback).

private _saved = [bcombat_enable, bcombat_allowed_groups, bcombat_degradation_distance, civilian getFriend east, east getFriend civilian];
private _spawned = [];
bcombat_enable = true;
civilian setFriend [east, 0];
east setFriend [civilian, 0];

// Where this test stands matters to others. Its squads meet enemies who are deleted alive at the end, and Arma keeps
// such enemies in a side's memory and treats the ground for some 600 m around as dangerous for the rest of the mission
// (docs/research/used_ground.md). test_attack_codex needs fresh ground at y 600 right across the map, and failed every
// time this test had run before it at y 350 to 700. So it stands east of the map's edge, 2 km from the nearest such lane.
//
// No player is connected. This stands in for one some 200 to 700 m from every squad but F5's, which is 1.9 km away.
bcombat_degradation_distance = 1250;
bcombat_player_positions = [AGLToASL [9900, 2500, 0]];
bcombat_player_positions_until = 1e10;

private _squad = {
	params ["_x0", "_y0", ["_side", west], ["_seated", false]];
	private _g = createGroup [_side, true];
	private _men = [];
	for "_i" from 0 to 3 do {
		private _u = _g createUnit ["B_Soldier_F", [_x0 - 5 * _i, _y0, 0], [], 0, "NONE"];
		_u setPosATL [_x0 - 5 * _i, _y0 + 3 * (_i mod 2), 0];
		_u setDir 90;
		_u allowDamage false;
		_u allowFleeing 0;
		_u addEventHandler ["FiredMan", { params ["_who"]; _who setVariable ["BCT_shots", (_who getVariable ["BCT_shots", 0]) + 1]; }];
		_u addEventHandler ["GestureChanged", { params ["_who", "_gesture"]; if ("freeze" in toLower _gesture) then { _who setVariable ["BCT_signalled", true]; }; }];
		_men pushBack _u;
		_spawned pushBack _u;
	};
	// A soldier created into another side's group keeps his class's side until he joins it.
	if (_side != west) then { _men joinSilent _g; };
	_g setFormDir 90;
	_g setBehaviour "AWARE";
	_g setCombatMode "YELLOW";
	private _enemy = [east, [_x0 + 150, _y0, 0]] call BCT_spawnUnit;
	_enemy allowDamage false;
	_enemy setDir 270;
	{ _enemy disableAI _x } forEach ["TARGET", "AUTOTARGET", "FIREWEAPON", "MOVE", "PATH"];
	_enemy setUnitPos "UP";
	(group _enemy) setCombatMode "BLUE";
	_spawned pushBack _enemy;
	if (_seated) then {
		private _car = createVehicle ["C_Offroad_01_F", [_x0, _y0, 0], [], 0, "NONE"];
		_car setDir 90;
		_car allowDamage false;
		_car setFuel 0;
		_spawned pushBack _car;
		(_men select 0) moveInDriver _car;
		{ if (_forEachIndex > 0) then { _x moveInAny _car; }; } forEach _men;
	} else {
		(_g addWaypoint [[_x0 + 400, _y0, 0], 0]) setWaypointType "MOVE";
	};
	_men
};

// Watches the squads for _time s, and up to 45 s while a squad on foot has not fired: Arma now and then takes longer over the
// first shot, and until then the case has not begun. For each squad [soldiers seen held by a fire pause, soldiers who
// signalled, shots, soldiers who know of the enemy]. The signal shows only now and then, but whoever may give it has its cooldown written.
private _watch = {
	params ["_squads", "_time"];
	private _held = _squads apply { [] };
	private _end = time + _time;
	private _latest = time + 45;
	private _silent = {
		private _men = _x;
		isNull objectParent (_men select 0) && { _men findIf { (_x getVariable ["BCT_shots", 0]) > 0 } < 0 }
	};
	while { time < _end || { time < _latest && { _squads findIf _silent >= 0 } } } do {
		{
			private _seen = _held select _forEachIndex;
			{ if (getForcedSpeed _x == bcombat_fire_pause_speed) then { _seen pushBackUnique _x; }; } forEach _x;
		} forEach _squads;
		sleep 0.1;
	};
	private _out = [];
	{
		private _shots = 0;
		{ _shots = _shots + (_x getVariable ["BCT_shots", 0]); } forEach _x;
		_out pushBack [
			count (_held select _forEachIndex),
			{ !isNil { _x getVariable "lastGestFreezeT" } || { _x getVariable ["BCT_signalled", false] } } count _x,
			_shots,
			{ private _man = _x; (_man targets [true, 300]) isNotEqualTo [] } count _x
		];
	} forEach _squads;
	_out
};

private _captive = [9500, 2000] call _squad;
{ _x setCaptive true; } forEach _captive;
private _civil = [9500, 2350, civilian] call _squad;
private _seated = [9500, 2700, west, true] call _squad;
private _out = [10300, 2000] call _squad;
private _far = [11800, 2350] call _squad;
bcombat_allowed_groups = [_captive, _civil, _seated, _far] apply { group (_x select 0) };
[_captive + _civil + _seated + _far findIf { !([_x, 8] call BCT_waitUnitInit) } < 0, "the soldiers should initialize"] call BCT_assertTrue;

private _inScope = _captive + _civil + _seated;
[_inScope findIf { !([_x] call bcombat_fnc_in_scope && { [_x] call bcombat_fnc_is_in_detail_range }) } < 0, "F1 to F3 are in scope and within the detail distance"] call BCT_assertTrue;
[_inScope findIf { [_x] call bcombat_fnc_is_ai_unit } < 0, "bCombat runs none of F1 to F3"] call BCT_assertTrue;
[_civil findIf { side _x != civilian || { captive _x } } < 0, "F2 are on the civilian side and no captives"] call BCT_assertTrue;
[_seated findIf { isNull objectParent _x } < 0, "F3 are seated"] call BCT_assertTrue;
[_far findIf { [_x] call bcombat_fnc_is_in_detail_range } < 0, "F5 are beyond the detail distance"] call BCT_assertTrue;

([[_captive, _civil, _seated, _out, _far], 14] call _watch) params ["_captiveSaw", "_civilSaw", "_seatedSaw", "_outSaw", "_farSaw"];
{
	_x params ["_label", "_saw"];
	diag_log format ["[BCOMBAT_TEST] INFO danger handling [held, signalled, shots, know the enemy]: %1 %2", _label, _saw];
	[(_saw select 2) > 0, format ["%1 should open fire, or the case proves nothing (%2)", _label, _saw]] call BCT_assertTrue;
	[_saw select [0, 2], [0, 0], format ["%1: nobody is held or signals", _label]] call BCT_assertEqual;
} forEach [["F1 captives", _captiveSaw], ["F2 civilian side", _civilSaw], ["F4 left out", _outSaw], ["F5 beyond the detail distance", _farSaw]];
diag_log format ["[BCOMBAT_TEST] INFO danger handling [held, signalled, shots, know the enemy]: F3 seated %1", _seatedSaw];
[(_seatedSaw select 3) > 0, format ["F3 the seated soldiers should notice the enemy, or the case proves nothing (%1)", _seatedSaw]] call BCT_assertTrue;
[_seatedSaw select 1, 0, "F3 seated: nobody signals"] call BCT_assertEqual;
{ deleteVehicle _x } forEach (_captive + _civil + _seated + _out + _far);

bcombat_allowed_groups = [];
bcombat_enable = false;
private _off = [10300, 2350] call _squad;
private _offSaw = ([[_off], 14] call _watch) select 0;
diag_log format ["[BCOMBAT_TEST] INFO danger handling [held, signalled, shots, know the enemy]: F6 setting off %1", _offSaw];
[(_offSaw select 2) > 0, format ["F6 the squad should open fire, or the case proves nothing (%1)", _offSaw]] call BCT_assertTrue;
[_offSaw select [0, 2], [0, 0], "F6 setting off: nobody is held or signals"] call BCT_assertEqual;

_saved params ["_enable", "_groups", "_distance", "_civEast", "_eastCiv"];
bcombat_enable = _enable;
bcombat_allowed_groups = _groups;
bcombat_degradation_distance = _distance;
bcombat_player_positions_until = -1;
civilian setFriend [east, _civEast];
east setFriend [civilian, _eastCiv];
[_spawned select { !isNull _x }] call BCT_cleanup;
