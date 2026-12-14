// Physical corner and mission interruptions. Four separated fields, no shots.
// Use the same scheduled sweep opportunities, with no unrelated volunteer activity.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "bench\search.sqf";
private _scenarios = [
	["assigned", 49, 4, true, true, 3],
	["natural", 49, 4, false, true, 3],
	["disabled", 49, 4, true, false, 3],
	["replace", 49, 4, true, true, 3],
	["slow", 49, 4, true, true, 10],
	["sound", 40, 4, false, false, 3]
];
private _keys = ["bcombat_allow_pursuit","bcombat_allow_grenades","bcombat_allow_initiative","bcombat_allow_halt_cover",
	"bcombat_allow_cqb_radar","bcombat_allow_investigate","bcombat_degradation_distance","bcombat_danger_max_distance"];
private _saved = _keys apply {missionNamespace getVariable [_x,false]};
private _sweep = bcombat_fnc_maintenance_tick;
bcombat_fnc_maintenance_tick = {};
call BCB_startSearch;
{
	_x params ["_name","_window","_trials","_assign","_pursue","_cadence"];
	if !([_name] call BCB_runScenario) then { continue };
	private _settings = [_pursue,false,false,false,false,true,-1,-1];
	{ if (!isNil _x) then { missionNamespace setVariable [_x,_settings select _forEachIndex] } } forEach _keys;
	call BCB_beginIsolationCheck;
	call compile preprocessFileLineNumbers "bench\corner.sqf";
	[_name] call BCB_endIsolationCheck;
} forEach _scenarios;
call BCB_stopSearch;
{ if (!isNil _x) then { missionNamespace setVariable [_x,_saved select _forEachIndex] } } forEach _keys;
bcombat_fnc_maintenance_tick = _sweep;
