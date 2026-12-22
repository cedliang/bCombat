// The quiet crossing carried on for another 900 m past the far end of the street, to see whether a squad keeps stretching.
// The waypoint returns to the town at 400 s.
params ["_seed"];
call compile preprocessFileLineNumbers "observe.sqf";
private _routes = (call compile preprocessFileLineNumbers "routes.sqf") select { (_x select 1) == (_seed - 1) mod 2 };
{
	_x params ["", "", "_start", "_goal"];
	private _far = [];
	{
		private _dir = (_start getDir _goal) + _x;
		private _dry = true;
		for "_d" from 50 to 900 step 50 do { if (surfaceIsWater (_goal getPos [_d, _dir])) exitWith { _dry = false } };
		private _roads = (_goal getPos [900, _dir]) nearRoads 150;
		if (_dry && { _roads isNotEqualTo [] }) exitWith { _far = getPosATL (_roads select 0) };
	} forEach [0, 20, -20, 40, -40, 60, -60, 80, -80, 100, -100, 120, -120, 150, -150];
	[_far isNotEqualTo [], "somewhere dry to march to"] call BCT_assertTrue;
	if (_far isNotEqualTo []) then { _far set [2, 0]; _x set [3, _far] };
	[_forEachIndex, _x, "COMBAT", 1] call TF_spawnSquad;
} forEach _routes;
call compile preprocessFileLineNumbers "swap.sqf";
sleep 4;
{ if (TF_loaded) then { { [[_x, 8] call BCT_waitUnitInit, "actor initialised"] call BCT_assertTrue } forEach (_x select 3) } } forEach TF_squads;
call TF_startRecorder;
{
	private _wp = (_x select 2) addWaypoint [(_x select 1) select 3, 0];
	_wp setWaypointType "MOVE";
} forEach TF_squads;
waitUntil { sleep 0.05; time - TF_zero >= 400 };
[round ((time - TF_zero) * 100)] call TF_edit;
waitUntil { sleep 0.05; time - TF_zero >= 470 };
call TF_stopRecorder;
[{ { !alive _x } count (_x select 3) > 0 } count TF_squads, 0, "all original members alive"] call BCT_assertEqual;
TF_done = true;
