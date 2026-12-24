// The same two classes where they stand on the map: houses set within 5 cm of the ground against the rest.
{ private _a = _x; { _a setFriend [_x, 1] } forEach [west, east, resistance] } forEach [west, east, resistance];
private _rows = [];
{
	private _class = _x;
	private _all = nearestObjects [[worldSize / 2, worldSize / 2], [_class], worldSize];
	{
		private _kind = _x;
		private _set = _all select { ((abs (getPosATL _x select 2)) < 0.05) isEqualTo (_kind == "level") };
		private _step = (count _set / 40) max 1; private _n = 0;
		for "_i" from 0 to (count _set - 1) step _step do {
			private _h = _set select floor _i;
			private _far = (getPosATL _h) findEmptyPosition [14, 28, "B_Soldier_F"];
			if (_far isEqualTo []) then { continue };
			private _places = _h buildingPos -1; private _p = _n mod count _places; _n = _n + 1;
			private _ground = [[-9,0],[9,0],[0,9],[0,-9]] apply { getTerrainHeightASL (_h modelToWorld [_x select 0, _x select 1, 0]) };
			{ _rows pushBack [objNull, _class, _kind, _p, _x, [_far, _places select _p] select _x, -1, [_places select _p, _far] select _x, (selectMax _ground) - (selectMin _ground), getPosATL _h select 2] } forEach [0, 1];
		};
	} forEach ["level", "other"];
} forEach ["Land_i_House_Small_01_V1_F", "Land_i_House_Big_01_V1_F"];
{ private _u = [[west, east, resistance] select (_forEachIndex mod 3), [100,100,0]] call BCT_spawnUnit; _u setPosASL (AGLToASL (_x select 7)); (group _u) setBehaviour "AWARE"; _u setSpeedMode "FULL"; _x set [0, _u] } forEach _rows;
sleep 6;
{ (_x select 0) doMove (_x select 5) } forEach _rows;
private _t = time;
while { time < _t + 90 } do { sleep 0.2; { if ((_x select 6) < 0 && { (_x select 0) distance2D (_x select 5) < 1.5 && { abs ((ASLToAGL getPosASL (_x select 0) select 2) - (_x select 5 select 2)) < 1 } }) then { _x set [6, time - _t] } } forEach _rows };
{ _x params ["_u", "_class", "_way", "_p", "_in", "_goal", "_took", "_from", "_slope", "_z"]; (format ["W %1 %2 %3 %4 p%5 | %6 | %7 | rise %8 z %9", _class, _way, ["out", "in"] select _in, _took toFixed 0, _p, (_u distance _goal) toFixed 1, (_u distance _from) toFixed 1, _slope toFixed 2, _z toFixed 2]) call RG_log } forEach _rows;
true
