// Two checks of place.sqf before it is used in fights. No soldier is created.
//   L, G, R  On the VR map: places built to a known shape, measured with HP_measure and HP_ring toward a threat point
//            60 m to the north. read_places.py --lanes names each and the report compares that with what was built.
//   N        On any map: is the normal a ray returns usable? Rays from eight sides at two heights at objects of each
//            kind (placed ones on VR, the map's own near HP_centre elsewhere). Beside every normal the direction of
//            the face is worked out from two more hits 0.15 m and 0.5 m to the side.
//            N object|kind|side the ray came from|height|metres|normal x/y/z|its length|ray . normal|
//              degrees between the normal and the face through the hit 0.15 m aside|the same for 0.5 m|
//              degrees between the normals of the two hits 0.15 m apart   (-1 where the second ray met something else)
private _north = 60;

// The hit of a level ray on one object, or [].
private _on = {
	params ["_from", "_to", "_o"];
	private _h = [_from, _to, objNull, objNull] call HP_hit;
	if (_h isEqualTo [] || { (_h select 2) != _o }) then { [] } else { _h }
};
private _angle = { params ["_a", "_b"]; acos (((_a vectorDotProduct _b) / ((vectorMagnitude _a) * (vectorMagnitude _b) max 1e-6)) max -1 min 1) };
private _normals = {
	params ["_o", "_kind"];
	private _c = getPosASL _o;
	private _lines = 0;
	for "_k" from 0 to 7 do {
		private _az = 45 * _k;
		private _dir = [-(sin _az), -(cos _az), 0];
		private _side = [_dir select 1, -(_dir select 0), 0];
		{
			private _from = [(_c select 0) + 12 * sin _az, (_c select 1) + 12 * cos _az, (getTerrainHeightASL _c) + _x];
			private _h = [_from, _from vectorAdd (_dir vectorMultiply 24), _o] call _on;
			if (_h isNotEqualTo []) then {
				_h params ["_pos", "_n"];
				private _flat = [_n select 0, _n select 1, 0];
				private _errs = [0.15, 0.5] apply {
					private _f2 = _from vectorAdd (_side vectorMultiply _x);
					private _h2 = [_f2, _f2 vectorAdd (_dir vectorMultiply 24), _o] call _on;
					if (_h2 isEqualTo []) then { [-1, -1] } else {
						private _along = (_h2 select 0) vectorDiff _pos;
						private _face = [_along select 1, -(_along select 0), 0];
						if ((_face vectorDotProduct _dir) > 0) then { _face = _face vectorMultiply -1; };
						private _n2 = _h2 select 1;
						[round ([_flat, _face] call _angle), round ([_n, _n2] call _angle)]
					}
				};
				(format ["N %1|%2|%3|%4|%5|%6|%7|%8|%9|%10|%11", _o call HP_object, _kind, _az, _x, (_from distance _pos) call HP_r,
					(_n apply { _x call HP_r }) joinString "/", (vectorMagnitude _n) call HP_r, (_dir vectorDotProduct _n) call HP_r,
					(_errs select 0) select 0, (_errs select 1) select 0, (_errs select 0) select 1]) call HP_log;
				_lines = _lines + 1;
			};
		} forEach [0.5, 1.2];
	};
	_lines
};

if (toLower worldName != "vr") exitWith {
	private _total = 0;
	{
		_x params ["_kind", "_reach"];
		private _found = nearestTerrainObjects [HP_centre, [_kind], _reach, true, true];
		(format ["K %1|%2 within %3 m of %4", _kind, count _found, _reach, HP_centre]) call HP_log;
		{ _total = _total + ([_x, _kind] call _normals); } forEach (_found select [0, 10]);
	} forEach [["HOUSE", 250], ["WALL", 250], ["FENCE", 250], ["ROCK", 1500], ["ROCKS", 1500], ["TREE", 250], ["HIDE", 250], ["BUSH", 250]];
	[_total > 50, "rays met too few objects of the map"] call BCT_assertTrue;
	true
};

private _put = {
	params ["_class", "_pos", "_dir"];
	private _o = createVehicle [_class, _pos, [], 0, "CAN_COLLIDE"];
	if (isNull _o) exitWith { objNull };
	_o setDir _dir;
	_o setPosATL _pos;
	_o enableSimulationGlobal false;
	_o
};
// The south face of an object on the line x = _x0, and the east end of that face: rays to the north at 0.6 m, moved
// east 0.05 m at a time until one misses.
private _scan = {
	params ["_o", "_x0", "_y0", "_z"];
	private _h = [];
	// A narrow object need not stand on the line itself: look up to a metre to either side.
	{
		_h = [[_x0 + _x, _y0 - 12, _z + 0.6], [_x0 + _x, _y0 + 12, _z + 0.6], _o] call _on;
		if (_h isNotEqualTo []) exitWith { _x0 = _x0 + _x; };
	} forEach [0, 0.1, -0.1, 0.2, -0.2, 0.3, -0.3, 0.45, -0.45, 0.6, -0.6, 0.8, -0.8, 1, -1];
	if (_h isEqualTo []) exitWith { [] };
	private _face = (_h select 0) select 1;
	private _end = _x0;
	for "_i" from 1 to 400 do {
		private _east = _x0 + 0.05 * _i;
		if (([[_east, _face - 2, _z + 0.6], [_east, _face + 0.5, _z + 0.6], _o] call _on) isEqualTo []) exitWith {};
		_end = _east;
	};
	[_face, _end, _x0]
};

// name, class, heading, metres from the east end of the south face (negative: the middle of the object), metres
// behind the face, metres the threat stands east of that end, extra objects as [class, metres east of the end,
// metres north of his spot, heading]
private _cases = [
	["corner", "Land_Cargo20_military_green_F", 90, 1, 0.7, 3, []],
	["corner, 1.5 m behind", "Land_Cargo20_military_green_F", 90, 1, 1.5, 3, []],
	["corner, 2 m from the end", "Land_Cargo20_military_green_F", 90, 2, 0.7, 3, []],
	["corner, threat straight ahead", "Land_Cargo20_military_green_F", 90, 1, 0.7, 0, []],
	["corner, threat on the far side", "Land_Cargo20_military_green_F", 90, 1, 0.7, -8, []],
	["corner with a crate where he would come out", "Land_Cargo20_military_green_F", 90, 1, 0.7, 3, [["Land_CncBarrier_F", 0.35, 0, 90]]],
	["corner, turned 25 degrees", "Land_Cargo20_military_green_F", 115, 1, 0.7, 3, []],
	["house corner", "Land_i_House_Small_02_V1_F", 0, 1, 0.7, 3, []],
	["stone house corner", "Land_i_Stone_HouseSmall_V1_F", 0, 1, 0.7, 3, []],
	["end of a tall wall", "Land_CncWall4_F", 0, 1, 0.7, 3, []],
	["middle of a tall wall", "Land_CncWall4_F", 0, -1, 0.7, 0, []],
	["wall segment end-on, narrower than a man", "Land_CncWall1_F", 90, -1, 0.7, 0, []],
	["wooden pole", "Land_PowerPoleWooden_L_F", 0, -1, 0.7, 0, []],
	["tree trunk", "Land_Ficus_F", 0, -1, 0.7, 0, []],
	["middle of a sandbag wall", "Land_BagFence_Long_F", 0, -1, 0.7, 0, []],
	["end of a sandbag wall", "Land_BagFence_Long_F", 0, 0.5, 0.7, 3, []],
	["middle of a concrete barrier", "Land_CncBarrier_F", 0, -1, 0.7, 0, []],
	["middle of an earth barrier", "Land_HBarrier_3_F", 0, -1, 0.7, 0, []],
	["end of an earth barrier", "Land_HBarrier_3_F", 0, 0.75, 0.7, 3, []],
	["side of a car", "C_Offroad_01_F", 90, -1, 0.7, 0, []],
	["end of a car", "C_Offroad_01_F", 90, 0.75, 0.7, 3, []],
	["rock", "Land_BluntStone_01", 0, -1, 0.7, 0, []],
	["sharp rock", "Land_SharpStone_02", 0, -1, 0.7, 0, []],
	["end of a rock", "Land_BluntRock_apart", 0, 1, 0.7, 3, []],
	["stone wall", "Land_Stone_8m_F", 0, 1, 0.7, 3, []],
	["open ground", "", 0, -1, 0.7, 0, []]
];
private _built = [];
{
	_x params ["_name", "_class", "_dir", "_fromEnd", "_behind", "_east", "_extra"];
	private _at = [1000 + 40 * (_forEachIndex mod 8), 1000 + 150 * floor (_forEachIndex / 8), 0];
	private _o = if (_class == "") then { objNull } else { [_class, _at, _dir] call _put };
	_built pushBack [_x, _at, _o];
} forEach _cases;
sleep 2;
private _measured = 0;
{
	_x params ["_case", "_at", "_o"];
	_case params ["_name", "_class", "_dir", "_fromEnd", "_behind", "_east", "_extra"];
	private _z = getTerrainHeightASL _at;
	private _face = [];
	if (_class == "") then { _face = [(_at select 1), (_at select 0)]; } else {
		if (!isNull _o) then { _face = [_o, _at select 0, _at select 1, _z] call _scan; };
	};
	if (_face isEqualTo []) then {
		(format ["L %1|%2|%3", _name, _class, ["not met by the rays", "no such class"] select (isNull _o)]) call HP_log;
	} else {
		_face params ["_y", "_end", ["_mid", _at select 0]];
		// A narrow object: stand behind the middle of what the rays met.
		if (_fromEnd < 0 && { _end - _mid < 0.5 }) then {
			private _west = _mid;
			for "_i" from 1 to 40 do {
				if (([[_mid - 0.05 * _i, _y - 2, _z + 0.6], [_mid - 0.05 * _i, _y + 0.5, _z + 0.6], _o] call _on) isEqualTo []) exitWith {};
				_west = _mid - 0.05 * _i;
			};
			_mid = (_west + _end) / 2;
		};
		private _px = if (_fromEnd < 0) then { _mid } else { _end - _fromEnd };
		private _p = [_px, _y - _behind, _z];
		private _edge = if (_fromEnd < 0) then { _mid } else { _end };
		private _t = [_edge + _east, _y + _north, _z + 1.5];
		{
			_x params ["_c2", "_dx", "_dy", "_d2"];
			[_c2, [_end + _dx, (_p select 1) + _dy, 0], _d2] call _put;
		} forEach _extra;
		if (_extra isNotEqualTo []) then { sleep 1; };
		(format ["L %1|%2|%3|%4|%5|%6|%7", _name, _class, if (isNull _o) then { -1 } else { _o call HP_object }, _fromEnd, _behind, _east, (_end - (_at select 0)) call HP_r]) call HP_log;
		(format ["G %1|%2", _name, [_p, _t, objNull, objNull] call HP_measure]) call HP_log;
		(format ["R %1|%2", _name, [_p, _t, objNull, objNull] call HP_ring]) call HP_log;
		_measured = _measured + 1;
		if (!isNull _o) then { [_o, _name] call _normals; };
	};
} forEach _built;
[_measured >= 18, format ["only %1 places were measured", _measured]] call BCT_assertTrue;
{ deleteVehicle (_x select 2); } forEach _built;
true
