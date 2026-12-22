// Quiet travel through town. COMBAT (AWARE as a control), YELLOW, NORMAL, WEDGE and nobody to fight.
// The live waypoint turns at 150 s.
params ["_seed"];
call compile preprocessFileLineNumbers "observe.sqf";
private _layout = (_seed - 1) mod 2;
private _flip = [1, -1] select ((floor ((_seed - 1) / 2)) mod 2);
private _routes = (call compile preprocessFileLineNumbers "routes.sqf") select { (_x select 1) == _layout };
{ [_forEachIndex, _x, ["COMBAT", "AWARE"] select (TF_scene == "aware"), _flip] call TF_spawnSquad } forEach _routes;
call compile preprocessFileLineNumbers "swap.sqf";
sleep 4;
{ if (TF_loaded) then { { [[_x, 8] call BCT_waitUnitInit, "actor initialised"] call BCT_assertTrue } forEach (_x select 3) } } forEach TF_squads;
call TF_startRecorder;
{
	private _wp = (_x select 2) addWaypoint [(_x select 1) select 3, 0];
	_wp setWaypointType "MOVE";
} forEach TF_squads;
waitUntil { sleep 0.05; time - TF_zero >= 150 };
[round ((time - TF_zero) * 100)] call TF_edit;
waitUntil { sleep 0.05; time - TF_zero >= 220 };
call TF_stopRecorder;
[{ { !alive _x } count (_x select 3) > 0 } count TF_squads, 0, "all original members alive"] call BCT_assertEqual;
TF_done = true;
