// Whose sight dates the engine's own list. Three fields a mission, 2 km apart: a spotter in the open and a squadmate
// behind a wall, an enemy 40 m north. After 12 s the wall goes up before the spotter too and, by field,
//   0 nothing else happens   1 the spotter is killed   2 the spotter leaves the squad
// Lines, once a second: C field|seconds|spotter's sight age|mate's own|mate knows, group and unit|age in the mate's
// targetsQuery list|nearest enemy of the mate|danger age of the mate|age in the spotter's own list
// V field|the lines of sight once the spotter's wall is down, before anything is read
// and COST: microseconds of one targetsQuery with every known enemy, and of one targetKnowledge.
private _fields = [];
private _wall = {
	params ["_at"];
	private _w = createVehicle ["Land_CncWall4_F", _at getPos [1.5, 0], [], 0, "CAN_COLLIDE"];
	_w setDir 0;
	_w setPosATL (((_at getPos [1.5, 0]) select [0, 2]) + [0]);
	_w
};
{
	private _o = _x;
	private _walls = [[_o] call _wall, [_o vectorAdd [12, 0, 0]] call _wall];
	private _e = (createGroup [east, true]) createUnit ["O_Soldier_F", _o vectorAdd [0, 40, 0], [], 0, "NONE"];
	{ _e disableAI _x; } forEach ["PATH", "TARGET", "AUTOTARGET", "MOVE", "FSM"];
	private _g = createGroup [west, true];
	private _mate = _g createUnit ["B_Soldier_F", _o vectorAdd [12, 0, 0], [], 0, "NONE"];
	private _spotter = _g createUnit ["B_Soldier_F", _o, [], 0, "NONE"];
	{ _x disableAI "PATH"; _x setUnitPos "UP"; _x allowFleeing 0; _x allowDamage false; } forEach [_e, _mate, _spotter];
	{ _x setPosATL (_o vectorAdd [[0, 12] select (_x == _mate), 0, 0]); _x setDir 0; _x doWatch (_o vectorAdd [0, 40, 0]); } forEach [_mate, _spotter];
	_e setPosATL (_o vectorAdd [0, 40, 0]);
	_e setDir 180;
	_g setBehaviour "AWARE"; _g setCombatMode "BLUE";
	(group _e) setCombatMode "BLUE";
	_fields pushBack [_forEachIndex, _o, _e, _mate, _spotter, _walls];
} forEach [[1500, 1500, 0], [3500, 1500, 0], [5500, 1500, 0]];
sleep 3;
private _t0 = time;
{ deleteVehicle ((_x select 5) select 0); } forEach _fields;
sleep 0.2;
{
	_x params ["_i", "", "_e", "_mate", "_spotter"];
	(format ["V %1|spotter sees %2|mate sees %3|enemy at %4 m|alive %5", _i, [_spotter, "VIEW", _e] checkVisibility [eyePos _spotter, aimPos _e],
		[_mate, "VIEW", _e] checkVisibility [eyePos _mate, aimPos _e], _spotter distance _e, [_spotter, _mate, _e] apply { [alive _x, simulationEnabled _x, combatMode _x, behaviour _x] }]) call HP_log;
} forEach _fields;
private _age = { params ["_u", "_e"]; private _s = (_u targetKnowledge _e) select 2; if (_s > 0) then { (time - _s) toFixed 2 } else { "-1" } };
private _list = { params ["_u", "_e"]; private _q = (_u targetsQuery [objNull, sideUnknown, "", [], 0]) select { (_x select 1) isEqualTo _e }; if (_q isEqualTo []) then { "none" } else { ((_q select 0) select 5) toFixed 2 } };
private _done = false;
while { time - _t0 < 45 } do {
	if (!_done && { time - _t0 > 12 }) then {
		_done = true;
		{ (_x select 5) set [0, [_x select 1] call _wall]; } forEach _fields;
		((_fields select 1) select 4) setDamage 1;
		[(_fields select 2) select 4] joinSilent (createGroup [west, true]);
	};
	{
		_x params ["_i", "", "_e", "_mate", "_spotter"];
		(format ["C %1|%2|%3|%4|%5%6|%7|%8|%9|%10", _i, (time - _t0) toFixed 1, [_spotter, _e] call _age, [_mate, _e] call _age,
			parseNumber ((_mate targetKnowledge _e) select 0), parseNumber ((_mate targetKnowledge _e) select 1), [_mate, _e] call _list,
			parseNumber !(isNull (_mate findNearestEnemy _mate)), (_mate targetKnowledge _e) select 3, [_spotter, _e] call _list]) call HP_log;
	} forEach _fields;
	sleep 1;
};
private _u = (_fields select 0) select 3;
private _foe = (_fields select 0) select 2;
{
	_x params ["_name", "_code"];
	private _from = diag_tickTime;
	for "_i" from 1 to 2000 do { call _code; };
	(format ["COST %1 %2 us", _name, ((diag_tickTime - _from) * 500) toFixed 2]) call HP_log;
} forEach [["targetsQuery", { _u targetsQuery [objNull, sideUnknown, "", [], 0] }], ["targetKnowledge", { _u targetKnowledge _foe }], ["targets", { _u targets [true, 0] }]];
{ { deleteVehicle _x; } forEach ((_x select 5) + (_x select [2, 3])); } forEach _fields;
true
