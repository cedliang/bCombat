// Close fights among walls, to see how often a hand grenade meets the wall in front of its thrower when soldiers fight at the
// distance for grenades, from where bCombat's own cover choice puts them. The stored fights hardly ever come under 45 m.
// Eight fields side by side, each 60 by 70 m with 24 walls, fences and small houses, six soldiers against six, 52 m apart, both
// told to search and destroy the other's place. TW_mission from the runner turns the fields. observe.sqf writes the throws down.
//   TC field | alive at the end, west and east
private _saved = [bcombat_degradation_distance, bcombat_danger_max_distance];
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
private _things = ["Land_City_8m_F", "Land_Wall_IndCnc_4_F", "Land_Wall_IndCnc_4_F", "Land_CncWall4_F", "Land_Stone_8m_F", "Land_HBarrier_5_F",
	"Land_BagFence_Long_F", "Land_CncBarrier_F", "Land_Cargo20_grey_F", "Land_i_House_Small_01_V2_F"];
private _fields = [];
for "_f" from 0 to 7 do {
	private _at = [900 + 900 * (_f mod 4), 900 + 900 * floor (_f / 4), 0];
	private _made = [];
	private _seed = 1000 * TW_mission + 100 * _f;
	for "_i" from 0 to 23 do {
		private _class = _things select floor ((count _things) * ((_seed + _i) random 1));
		private _w = createVehicle [_class, _at vectorAdd [-30 + 60 * ((_seed + _i + 30) random 1), -35 + 70 * ((_seed + _i + 60) random 1), 0], [], 0, "CAN_COLLIDE"];
		_w setDir (90 * floor (4 * ((_seed + _i + 90) random 1)));
		_w setPosATL [getPosATL _w select 0, getPosATL _w select 1, 0];
		_made pushBack _w;
	};
	private _sides = [];
	{
		_x params ["_side", "_y", "_class"];
		private _g = createGroup [_side, true];
		for "_i" from 0 to 5 do {
			private _u = _g createUnit [_class, _at vectorAdd [-15 + 6 * _i, _y, 0], [], 2, "NONE"];
			_u allowFleeing 0;
		};
		_g setBehaviourStrong "COMBAT";
		_g setCombatMode "RED";
		private _wp = _g addWaypoint [_at vectorAdd [0, -_y, 0], 0];
		_wp setWaypointType "SAD";
		_sides pushBack _g;
	} forEach [[west, -26, "B_Soldier_F"], [east, 26, "O_Soldier_F"]];
	_fields pushBack [_made, _sides, _sides apply { units _x }];
};
sleep 150;
{
	_x params ["_made", "_sides", "_men"];
	diag_log text format ["[TC] %1 | %2 %3", _forEachIndex, { alive _x } count (_men select 0), { alive _x } count (_men select 1)];
	{ deleteVehicle _x; } forEach (_men select 0) + (_men select 1);
	{ deleteVehicle _x; } forEach _made;
	{ deleteGroup _x; } forEach _sides;
} forEach _fields;
bcombat_degradation_distance = _saved select 0;
bcombat_danger_max_distance = _saved select 1;
