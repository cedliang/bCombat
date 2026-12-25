// What stands where on the map: one line for each square kilometre of land and for each named town or village, with what
// lies within 150 m of its middle. Used once, to pick the places of survey.sqf.
//   Q kind name x y | houses, walls and fences, trees, bushes, rocks | height of the ground, steepest rise over 20 m
private _count = {
	params ["_kind", "_name", "_at"];
	if (surfaceIsWater _at) exitWith {};
	private _n = [["HOUSE", "BUILDING"], ["WALL", "FENCE"], ["TREE", "SMALL TREE"], ["BUSH"], ["ROCK", "ROCKS"]] apply { count (nearestTerrainObjects [_at, _x, 150, false, true]) };
	private _z = getTerrainHeightASL _at;
	private _rise = 0;
	for "_a" from 0 to 330 step 30 do { _rise = _rise max abs (getTerrainHeightASL (_at getPos [20, _a]) - _z); };
	(format ["Q %1|%2|%3|%4|%5|%6|%7", _kind, _name, round (_at select 0), round (_at select 1), _n joinString " ", round _z, _rise toFixed 1]) call RG_log;
};
{ ["town", text _x, locationPosition _x] call _count; } forEach (nearestLocations [[worldSize / 2, worldSize / 2], ["NameVillage", "NameCity", "NameCityCapital"], worldSize]);
sleep 0.1;
for "_x" from 500 to worldSize step 500 do {
	for "_y" from 500 to worldSize step 500 do { ["grid", "", [_x, _y, 0]] call _count; };
	sleep 0.01;
};
true
