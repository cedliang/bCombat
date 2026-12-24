// Haze probe: does a fight leave something behind that blocks an AI's sight with no object in the way, and for how long?
//
// Register it right after test_lean. Every second for BCT_hazeSpan seconds, with the soldiers of that test gone:
//   lean   the visibility between each of test_lean's 25 lanes' soldier and enemy places
//   shots  the same over nine clean sites 60 m long, where first 30 rounds are put, ten a second, into one thing:
//          the ground, a concrete wall, an invulnerable man, or nothing (control). Two sites each, one for the control,
//          and two where an invulnerable rifleman fires them himself at the man.
// Where a line is blocked, the 5 m pieces of it that are, and what a ray meets there.
private _span = missionNamespace getVariable ["BCT_hazeSpan", 90];
private _lines = [];
for "_i" from 0 to 24 do {
	private _base = [1060 + 1725 * (_i mod 5), 1050 + 1725 * floor (_i / 5), getTerrainHeightASL [1060, 1050]];
	_lines pushBack ["lean", _i, _base vectorAdd [3.15, -2.4, 1.05], _base vectorAdd [0, 75, 1.5]];
};
private _items = [];
private _fire = [];
{
	private _from = [400 + 500 * _forEachIndex, 7900, 5];
	private _to = _from vectorAdd [0, 60, 0];
	_lines pushBack [_x, _forEachIndex, _from vectorAdd [0, 0, 1.5], _to vectorAdd [0, 0, 1.5]];
	private _aim = _to vectorAdd [0, 0, 1.2];
	switch (_x) do {
		case "ground": { _aim = _to vectorAdd [0, -8, 0]; };
		case "wall": {
			private _wall = createVehicle ["Land_CncWall4_F", ASLToATL (_to vectorAdd [0, 2, 0]), [], 0, "CAN_COLLIDE"];
			_wall setDir 0;
			_items pushBack _wall;
		};
		case "man";
		case "rifle": {
			private _e = [east, ASLToATL (_to vectorAdd [0, 1, 0])] call BCT_spawnUnit;
			_e allowDamage false;
			_e disableAI "ALL";
			_e setUnitPos "UP";
			_items append [_e, group _e];
		};
	};
	private _u = objNull;
	if (_x == "rifle") then {
		_u = [west, ASLToATL (_from vectorAdd [0, -2, 0])] call BCT_spawnUnit;
		_u allowDamage false;
		_u disableAI "ALL";
		_u setUnitPos "UP";
		_u setDir 0;
		_items append [_u, group _u];
	};
	_fire pushBack [_x, _from vectorAdd [0.3, 1, 1.4], _aim, _u];
} forEach ["ground", "ground", "wall", "wall", "man", "man", "rifle", "rifle", "none"];
private _see = { params ["_a", "_b"]; [objNull, "VIEW"] checkVisibility [_a, _b] };
private _read = {
	params ["_when"];
	{
		_x params ["_kind", "_i", "_a", "_b"];
		private _vis = [_a, _b] call _see;
		if (_vis < 0.9 || { _when in [0, _span] && { _kind != "lean" } }) then {
			private _n = ceil ((_a distance _b) / 5);
			private _at = { _a vectorAdd ((_b vectorDiff _a) vectorMultiply (_this / _n)) };
			private _bad = [];
			for "_k" from 0 to _n - 1 do {
				private _v = [_k call _at, (_k + 1) call _at] call _see;
				if (_v < 0.9) then { _bad pushBack [round ((_k call _at) distance _a), _v toFixed 2]; };
			};
			diag_log format ["[haze] %1", [_when toFixed 0, _kind, _i, _vis toFixed 2, _bad,
				(lineIntersectsSurfaces [_a, _b, objNull, objNull, true, 2, "VIEW", "FIRE"]) apply { str (_x select 2) }]];
		};
	} forEach _lines;
};
diag_log format ["[haze] start fps=%1", diag_fps toFixed 0];
// What lies about on the first two lanes: smoke shells, and who threw them. On the first lane they are deleted.
{
	private _centre = [1060 + 1725 * _x, 1080, 0];
	private _shells = (_centre nearObjects ["SmokeShell", 120]) + (_centre nearObjects ["GrenadeHand", 120]);
	diag_log format ["[haze] shells on lane %1 (deleted on lane 0): %2", _x, _shells apply {
		[typeOf _x, (getPosATL _x) apply { _x toFixed 1 }, (getShotParents _x) apply { [side group _x, _x] }] }];
	if (_x == 0) then { { deleteVehicle _x } forEach _shells; };
} forEach [0, 1];
[-10] call _read;
sleep 2;
for "_r" from 1 to 30 do {
	{
		_x params ["_kind", "_from", "_aim", "_u"];
		if (_kind == "none") then { continue };
		if (!isNull _u) then { _u forceWeaponFire [currentMuzzle _u, currentWeaponMode _u]; continue };
		private _b = createVehicle ["B_65x39_Caseless", [0, 0, 1000], [], 0, "CAN_COLLIDE"];
		_b setPosASL _from;
		private _dir = vectorNormalized (_aim vectorDiff _from);
		_b setVectorDirAndUp [_dir, [0, 0, 1]];
		_b setVelocity (_dir vectorMultiply 800);
	} forEach _fire;
	sleep 0.1;
};
private _t0 = time;
[0] call _read;
{ if (_x isEqualType grpNull) then { deleteGroup _x } else { deleteVehicle _x }; } forEach _items;
for "_s" from 1 to _span do {
	waitUntil { time >= _t0 + _s };
	[_s] call _read;
};
diag_log "[haze] end";
[true, "haze probe ran"] call BCT_assertTrue;
