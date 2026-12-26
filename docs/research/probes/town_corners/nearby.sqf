TC_log = { diag_log text ("[TC] " + str _this); };
// Separate map without soldiers. Walk the lattice in order of distance to
// the original feet. Test only against the originally perceived point.
private _grid = [];
for "_i" from -20 to 20 do {
	for "_j" from -20 to 20 do {
		private _d = sqrt (_i * _i + _j * _j);
		if (_d > 0 && { _d <= 20 }) then { _grid pushBack [_d,_i,_j]; };
	};
};
_grid sort true;
[count _grid == 1256 && { (_grid select 0 select 0) == 1 } && { (_grid select 1255 select 0) == 20 }, "wrong ground grid"] call BCT_assertTrue;
private _room = {
	params ["_p"];
	private _a = _p vectorAdd [0,0,0.10];
	private _b = _p vectorAdd [0,0,1.35];
	if (lineIntersects [_a,_b] || { lineIntersects [_b,_a] }) exitWith { false };
	private _chest = _p vectorAdd [0,0,0.80];
	([[0.3,0,0],[0,0.3,0]] findIf {
		private _left = _chest vectorDiff _x;
		private _right = _chest vectorAdd _x;
		lineIntersects [_left,_right] || { lineIntersects [_right,_left] }
	}) < 0
};
{
	_x params ["_slot","_sec","_uid","_key","_origin","_point"];
	// A bare map can return a free ray through the very cover the live soldier
	// faced. Load nearby FireGeometry first. Repeat the original forward query
	// as an independent check before trying a different spot.
	private _near = nearestTerrainObjects [ASLToAGL _origin,[],50,false,true];
	{ private _bb = boundingBoxReal [_x,"FireGeometry"]; } forEach _near;
	private _repeat = 99;
	{
		private _a = _origin vectorAdd [0,0,0.60];
		private _b = _a vectorAdd ((_point vectorDiff _a) vectorMultiply (1 min (_x / ((_point distance2D _a) max 0.01))));
		if ([_b,_a] call bcombat_fnc_is_hard_occluded) exitWith { _repeat = _x; };
	} forEach [2,5,10,20];
	private _first = 99;
	private _cross = 99;
	private _distance = 99;
	{
		_x params ["_d","_i","_j"];
		private _p = _origin vectorAdd [_i,_j,0];
		_p set [2,getTerrainHeightASL _p];
		if (surfaceIsWater _p) then { continue };
		private _a = _p vectorAdd [0,0,0.60];
		private _b = _a vectorAdd ((_point vectorDiff _a) vectorMultiply (1 min (2 / ((_point distance2D _a) max 0.01))));
		if ([_b,_a] call bcombat_fnc_is_hard_occluded) then {
			_first = _first min _d;
			if (_cross == 99 && { [_p] call bcombat_fnc_cover_pos_clear }) then { _cross = _d; };
			if (_distance == 99 && { [_p] call _room }) then { _distance = _d; };
		};
		if (_distance < 99 && { _cross < 99 }) exitWith {};
	} forEach _grid;
	["near",_slot,_sec,_uid,_key,_distance,_first,_cross,_repeat] call TC_log;
} forEach TC_sample;
true
