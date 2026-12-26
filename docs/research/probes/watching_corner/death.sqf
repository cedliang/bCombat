// What does a soldier's knowledge say of an enemy who died where he could not see it? Plain Arma.
// Two riflemen of one squad, 60 m from any other pair of squads. "near" looks at an open place 40 m off where an enemy stands, "far" kneels behind a wall
// and sees nothing. After 6 s the enemy is moved behind a wall ("hidden") or stays ("open"). 6 s later he dies, or lives on ("alive").
// One line per man and moment, moments in seconds from the death or its place in time:
//   D <n> case man moment | known by group, by himself | age of the sight time | side in targetKnowledge | error | knowsAbout |
//     side and age in targetsQuery ("-" not listed) | in his list of targets, in his list of enemies
if (isNil "SC_reps") then { SC_reps = 4; };
private _cells = [];
{ for "_r" from 1 to SC_reps do { _cells pushBack _x; }; } forEach ["hidden", "open", "alive"];
["PANEL death cells=%1", count _cells] call SC_log;

private _make = {
	params ["_case", "_at", "_n"];
	private _wall = {
		params ["_p"];
		{
			private _w = createVehicle ["Land_CncWall4_F", [0, 0, 0], [], 0, "CAN_COLLIDE"];
			_w setPosATL (_p vectorAdd [_x, 0, 0]);
			SC_things pushBack _w;
		} forEach [-5, 0, 5];
	};
	private _near = [_at, 0, "kneel", "BLUE"] call SC_soldier;
	private _far = [_at vectorAdd [30, 0, 0], 0, "kneel", "BLUE"] call SC_soldier;
	[_far] joinSilent (group _near);
	{ _x disableAI "PATH"; _x allowDamage false; } forEach [_near, _far];
	[_at vectorAdd [30, 3, 0]] call _wall;
	[_at vectorAdd [15, 40, 0]] call _wall;
	private _e = [east, _at vectorAdd [0, 40, 0]] call BCT_spawnUnit;
	_e setPosATL (_at vectorAdd [0, 40, 0]);
	removeAllWeapons _e;
	(group _e) setCombatMode "BLUE";
	{ _e disableAI _x; } forEach ["PATH", "AUTOCOMBAT", "FSM"];
	SC_units append [_near, _far, _e];
	createHashMapFromArray [["n", _n], ["case", _case], ["near", _near], ["far", _far], ["e", _e], ["t0", time], ["at", _at], ["hideAt", _at vectorAdd [15, 43, 0]], ["rows", []],
		["moments", [-7, -1, 0.5, 2, 5, 10, 20, 40, 60, 90, 120]]]
};
private _tick = {
	params ["_rec"];
	private _e = _rec get "e";
	private _t = time - (_rec get "t0") - 12;
	if (_t > -6 && { !("moved" in _rec) }) then { _rec set ["moved", true]; if ((_rec get "case") != "open") then { _e setPosATL (_rec get "hideAt"); }; };
	if (_t > 0 && { !("dead" in _rec) }) then { _rec set ["dead", true]; if ((_rec get "case") != "alive") then { _e setDamage 1; }; };
	private _moments = _rec get "moments";
	if (_moments isEqualTo []) exitWith { _rec set ["done", true]; };
	if (_t < (_moments select 0)) exitWith {};
	private _m = _moments deleteAt 0;
	{
		private _u = _rec get _x;
		private _k = _u targetKnowledge _e;
		private _q = (_u targetsQuery [objNull, sideUnknown, "", [], 0]) select { (_x select 1) == _e };
		private _row = if (_q isEqualTo []) then { "-" } else { format ["%1 %2", (_q select 0) select 2, ((_q select 0) select 5) toFixed 1] };
		(_rec get "rows") pushBack format ["%1 %2 | %3 %4 | %5 | %6 | %7 | %8 | %9 | %10 %11", _x, _m, _k select 0, _k select 1, [(time - (_k select 2)) toFixed 1, "-"] select ((_k select 2) < 0),
			_k select 4, (_k select 5) toFixed 2, (_u knowsAbout _e) toFixed 2, _row, _e in (_u targets [false, 300]), _e in (_u targets [true, 300])];
	} forEach ["near", "far"];
};
private _report = {
	params ["_rec"];
	{ ["D %1 %2 %3", _rec get "n", _rec get "case", _x] call SC_log; } forEach (_rec get "rows");
};
[_cells, 12, 400, 4, _make, _tick, _report, 150, [400, 400, 0]] call SC_waves;
true
