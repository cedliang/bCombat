// Can a soldier get into and out of a house at all? Plain moves at houses that stand on the map, eight of each class at the most, taken
// from the whole map. One soldier starts at a place inside and is sent to open ground 14 to 28 m from the house, one makes the way in.
// Nobody fights. The places of a house are taken in turn.
//   W class out|in seconds ("-1" not in a minute) | metres left at the end | place
private _classes = ["Land_i_House_Small_01_V1_F", "Land_i_House_Small_01_V2_F", "Land_i_House_Small_01_V3_F", "Land_u_House_Small_01_V1_F",
	"Land_i_House_Small_02_V1_F", "Land_u_House_Small_02_V1_F", "Land_i_House_Big_01_V1_F", "Land_u_House_Big_01_V1_F", "Land_i_House_Big_02_V1_F",
	"Land_i_Shop_01_V1_F", "Land_i_Shop_02_V1_F", "Land_i_Stone_HouseSmall_V1_F", "Land_i_Stone_HouseBig_V1_F", "Land_i_Stone_Shed_V1_F", "Land_i_Garage_V1_F"];
private _rows = [];
{
	private _class = _x;
	private _all = nearestObjects [[worldSize / 2, worldSize / 2], [_class], worldSize];
	private _step = (count _all / 8) max 1;
	for "_i" from 0 to ((count _all - 1) min 7) do {
		private _h = _all select floor (_i * _step);
		private _places = _h buildingPos -1;
		if (_places isEqualTo []) then { continue };
		private _far = (getPosATL _h) findEmptyPosition [14, 28, "B_Soldier_F"];
		if (_far isEqualTo []) then { continue };
		private _place = _i mod count _places;
		private _at = _places select _place;
		{
			private _u = [west, _far] call BCT_spawnUnit;
			_u setPosASL (AGLToASL ([_at, _far] select _x));
			(group _u) setBehaviour "AWARE";
			_u setSpeedMode "FULL";
			_rows pushBack [_u, _class, _x, [_far, _at] select _x, -1, _place];
		} forEach [0, 1];
	};
	sleep 0.1;
} forEach _classes;
sleep 4;
{ (_x select 0) doMove (_x select 3) } forEach _rows;
private _t = time;
while { time < _t + 60 } do {
	sleep 0.2;
	{
		_x params ["_u", "", "", "_goal", "_took"];
		if (_took < 0 && { _u distance2D _goal < 1.5 } && { abs (((ASLToAGL getPosASL _u) select 2) - (_goal select 2)) < 1 }) then { _x set [4, time - _t] };
	} forEach _rows;
};
{
	_x params ["_u", "_class", "_in", "_goal", "_took", "_place"];
	(format ["W %1 %2 %3 | %4 | %5", _class, ["out", "in"] select _in, _took toFixed 1, (_u distance _goal) toFixed 1, _place]) call RG_log;
} forEach _rows;
true
