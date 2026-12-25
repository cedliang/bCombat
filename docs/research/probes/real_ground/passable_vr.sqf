// The same question for houses set up on the VR map: five classes, four directions, places 0 to 2, a minute. Run with --world VR.
//   W class out|in direction seconds ("-1" not in a minute) place | left metres from the goal | moved metres from the start
private _rows = [];
private _i = 0;
{
	private _class = _x;
	{
		private _dir = _x;
		{
			private _p = _x;
			{
				private _way = _x;
				private _o = [500 + 120 * (_i mod 30) + 0.37 * _i, 500 + 120 * floor (_i / 30), 0];
				private _h = createVehicle [_class, _o, [], 0, "CAN_COLLIDE"];
				_h setDir _dir; _h setPosATL _o;
				private _at = _h buildingPos _p;
				if (_at isEqualTo [0,0,0]) then { deleteVehicle _h; continue };
				_i = _i + 1;
				private _far = _o getPos [22, 77 * _i]; _far set [2, 0];
				_rows pushBack [objNull, _class, _dir, _p, _way, [_far, _at] select _way, -1, [_at, _far] select _way];
			} forEach [0, 1];
		} forEach [0, 1, 2];
	} forEach [0, 90, 37, 200];
} forEach ["Land_i_House_Small_01_V1_F", "Land_i_House_Small_02_V1_F", "Land_i_House_Big_01_V1_F", "Land_i_Stone_HouseSmall_V1_F", "Land_i_Stone_Shed_V1_F"];
sleep 10;
{ private _u = [west, [100,100,0]] call BCT_spawnUnit; _u setPosASL (AGLToASL (_x select 7)); (group _u) setBehaviour "AWARE"; _u setSpeedMode "FULL"; _x set [0, _u] } forEach _rows;
sleep 4;
{ (_x select 0) doMove (_x select 5) } forEach _rows;
private _t = time;
while { time < _t + 60 } do { sleep 0.2; { if ((_x select 6) < 0 && { (_x select 0) distance2D (_x select 5) < 1.5 && { abs ((ASLToAGL getPosASL (_x select 0) select 2) - (_x select 5 select 2)) < 1 } }) then { _x set [6, time - _t] } } forEach _rows; };
{ _x params ["_u", "_class", "_dir", "_p", "_way", "_goal", "_took"]; (format ["W %1 %2 %3 %4 p%5 left=%6 moved=%7", _class, ["out", "in"] select _way, _dir, _took toFixed 0, _p, (_u distance _goal) toFixed 1, (_u distance (_x select 7)) toFixed 1]) call RG_log } forEach _rows;
true
