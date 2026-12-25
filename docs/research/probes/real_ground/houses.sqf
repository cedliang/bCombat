// At which height over level ground can a soldier get into and out of a house set up by a script? One soldier is sent in, one out, at each of
// eight houses, turned by quarters, the places taken in turn. Nobody fights. --world VR, or Altis with RG_corner=[23000,18300]; (the salt lake).
// Ways: "z0.1" is 0.1 m over the ground. Also "doors" (opened beforehand), "tilt", "none" (createVehicle "NONE"), "late" (ordered 25 s
// later), "nodamage". RG_classes=[...]; and RG_ways=[...]; choose. One class for each run: 288 groups a side is Arma's limit.
//   G class way | height over ground | lowest place over ground | exits, in the house's axes | ground | model
//   W class way out|in seconds ("-1" not in 90 s) place | left | moved | where he stood at the end, in the house's axes | stance, command
private _classes = missionNamespace getVariable ["RG_classes", ["Land_i_House_Small_01_V1_F"]];
private _ways = missionNamespace getVariable ["RG_ways", ["z-0.3", "z-0.2", "z-0.1", "z-0.05", "z0", "z0.03", "z0.05", "z0.1", "z0.15", "z0.2", "z0.3", "z0.4"]];
private _corner = missionNamespace getVariable ["RG_corner", [500, 500]];
private _reps = missionNamespace getVariable ["RG_reps", 8];
private _rows = [];
private _houses = [];
private _i = 0;
{
	private _class = _x;
	{
		private _way = _x;
		for "_r" from 0 to (_reps - 1) do {
			private _o = [(_corner select 0) + 70 * (_i mod 12) + 0.37 * _i, (_corner select 1) + 70 * floor (_i / 12), 0];
			_i = _i + 1;
			private _h = createVehicle [_class, _o, [], 0, ["CAN_COLLIDE", "NONE"] select (_way == "none")];
			_h setDir ([0, 90, 180, 270] select (_r mod 4));
			private _z = 0;
			if (_way select [0, 1] == "z") then { _z = parseNumber (_way select [1]) };
			if (_way != "none") then { _h setPosATL [_o select 0, _o select 1, _z] };
			if (_way == "tilt") then { _h setVectorUp [0.03, 0.02, 1] };
			if (_way == "nodamage") then { _h allowDamage false };
			if (_way == "doors") then { { if ("door" in toLower _x && { "rot" in toLower _x }) then { _h animate [_x, 1, true] } } forEach animationNames _h };
			private _places = _h buildingPos -1;
			private _p = _r mod count _places;
			private _at = _places select _p;
			private _far = _o getPos [22, 77 * _i]; _far set [2, 0];
			_houses pushBack [_h, _class, _way, _o];
			if (_r == 0) then {
				private _exits = []; private _e = 0;
				while { private _x1 = _h buildingExit _e; _x1 isNotEqualTo [0,0,0] && _e < 9 } do { _exits pushBack ((_h worldToModel (_h buildingExit _e)) apply { parseNumber (_x toFixed 2) }); _e = _e + 1 };
				(format ["G %1 %2 | %3 | %4 | %5 | %6 | %7", _class, _way, (getPosATL _h select 2) toFixed 3, (selectMin (_places apply { _x select 2 })) toFixed 2, _exits, (getTerrainHeightASL _o) toFixed 2, getModelInfo _h select 1]) call RG_log;
			};
			{ _rows pushBack [objNull, _class, _way, _p, _x, [_far, _at] select _x, -1, [_at, _far] select _x, _h] } forEach [0, 1];
		};
	} forEach _ways;
} forEach _classes;
{ private _a = _x; { _a setFriend [_x, 1] } forEach [west, east, resistance] } forEach [west, east, resistance];
sleep 10;
{ private _u = [[west, east, resistance] select (_forEachIndex mod 3), [100,100,0]] call BCT_spawnUnit; _u setPosASL (AGLToASL (_x select 7)); (group _u) setBehaviour "AWARE"; _u setSpeedMode "FULL"; _x set [0, _u] } forEach _rows;
sleep 4;
{ if ((_x select 2) != "late") then { (_x select 0) doMove (_x select 5) } } forEach _rows;
private _t = time;
private _late = false;
while { time < _t + 90 } do {
	sleep 0.2;
	if (!_late && { time > _t + 25 }) then { _late = true; { if ((_x select 2) == "late") then { (_x select 0) doMove (_x select 5) } } forEach _rows };
	{ if ((_x select 6) < 0 && { (_x select 0) distance2D (_x select 5) < 1.5 && { abs ((ASLToAGL getPosASL (_x select 0) select 2) - (_x select 5 select 2)) < 1 } }) then { _x set [6, time - _t] } } forEach _rows;
};
{
	_x params ["_u", "_class", "_way", "_p", "_in", "_goal", "_took", "_from", "_h"];
	(format ["W %1 %2 %3 %4 p%5 | %6 | %7 | %8 | %9 %10 %11", _class, _way, ["out", "in"] select _in, _took toFixed 0, _p, (_u distance _goal) toFixed 1, (_u distance _from) toFixed 1,
		(_h worldToModel (ASLToAGL getPosASL _u)) apply { parseNumber (_x toFixed 1) }, stance _u, currentCommand _u, expectedDestination _u select 1]) call RG_log;
} forEach _rows;
true
