// What a brief AWARE on one soldier does to later orders for the squad's behaviour. No opponents and no bCombat change.
params ["_seed"];
call compile preprocessFileLineNumbers "observe.sqf";
private _routes = (call compile preprocessFileLineNumbers "routes.sqf") select { (_x select 1) == (_seed - 1) mod 2 };
{ [_forEachIndex, _x, "COMBAT", 1] call TF_spawnSquad } forEach _routes;
sleep 4;
TF_zero = time;
{
	(_x select 2) setVariable ["TF_index", _x select 0];
	(_x select 2) addEventHandler ["CombatModeChanged", {
		params ["_group", "_mode"];
		diag_log text format ["[TF] changed %1", [_group getVariable "TF_index", round (100 * (time - TF_zero)), _mode, units _group apply { behaviour _x }]];
	}];
} forEach TF_squads;
TF_say = {
	params ["_label"];
	{ diag_log text format ["[TF] mode %1", [_label, round (100 * (time - TF_zero)), _x select 0, (_x select 3) apply { behaviour _x }, combatBehaviour (_x select 2), currentWaypoint (_x select 2)]] } forEach TF_squads;
};
private _first = { params ["_i", "_n"]; ((TF_squads select _i) select 3) select [0, _n] };
{
	private _wp = (_x select 2) addWaypoint [(_x select 1) select 3, 0];
	_wp setWaypointType "MOVE";
} forEach TF_squads;
sleep 3;
["start"] call TF_say;
// Squads 0, 2, 4 and 5 have their leader and first follower changed for half a second. 1 and 3 are left alone.
private _touched = []; { _touched append ([_x, 2] call _first) } forEach [0, 2, 4, 5];
{ _x setCombatBehaviour "AWARE" } forEach _touched;
sleep 0.1;
["during"] call TF_say;
((TF_squads select 4) select 2) setBehaviour "STEALTH";
((TF_squads select 5) select 2) setBehaviour "AWARE";
sleep 0.4;
["ordered during"] call TF_say;
{ if (combatBehaviour _x == "AWARE") then { _x setCombatBehaviour "COMBAT" } } forEach _touched;
sleep 5;
["restored"] call TF_say;
// The squad's behaviour through a script in 0 and 1, through a new waypoint in 2 and 3.
{ ((TF_squads select _x) select 2) setBehaviour "AWARE" } forEach [0, 1];
{
	private _group = (TF_squads select _x) select 2;
	private _wp = _group addWaypoint [((TF_squads select _x) select 1) select 4, 0];
	_wp setWaypointType "MOVE";
	_wp setWaypointBehaviour "SAFE";
	_group setCurrentWaypoint _wp;
} forEach [2, 3];
sleep 5;
["new behaviour"] call TF_say;
{ ((TF_squads select _x) select 2) setBehaviour "COMBAT" } forEach [0, 1, 2, 3];
sleep 5;
["combat again"] call TF_say;
TF_done = true;
