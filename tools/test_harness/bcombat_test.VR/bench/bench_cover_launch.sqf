// Trial 0 is ordinary travel, 1 a whole hop, 2 a launch, 3 a speed-capped
// fallback. A stale first stride can be followed by the intended Move, so
// compare the travel log, peak eastward displacement and final position.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
// Full detail: with nobody connected every soldier is beyond the shipped detail distance, and bCombat's reactions
// to fire, its cover search and its hearing would not run. A benchmark shows the soldier a player meets nearby.
private _savedDetail = bcombat_degradation_distance;
bcombat_degradation_distance = -1;
private _scenarios = [
	["launch_move", 8, 4, "Move"],
	["launch_stop", 8, 4, "Stop"],
	["launch_clear", 8, 4, "control"]
];
{
	_x params ["_name", "_window", "_trials", "_order"];
	if !([_name] call BCB_runScenario) then { continue };
	call BCB_beginIsolationCheck;
	private _runs = [];
	{
		private _base = [1100 + 3000 * (_forEachIndex mod 2), 1800 + 3000 * floor (_forEachIndex / 2), 0];
		private _u = [west, _base] call BCT_spawnUnit;
		_u setDir 90;
		[_u, _forEachIndex] call BCB_watchTrialUnit;
		_runs pushBack [_u, _x, _base select 0, 0];
	} forEach ["ordinary", "whole", "partial", "fallback"];
	private _units = _runs apply { _x select 0 };
	{ [[_x] call BCT_waitUnitInit, _name + " actor initialized"] call BCT_assertTrue; } forEach _units;
	call BCT_beginCoverLaunch;
	{
		_x params ["_u", "_path"];
		[[_u, _path, _order] call BCT_submitCoverLaunch, _name + " request accepted"] call BCT_assertTrue;
	} forEach _runs;
	private _until = time + _window;
	waitUntil {
		sleep 0.05;
		_units call BCB_sampleTrialTargets;
		{
			_x params ["_u", "", "_x0", "_peak"];
			_x set [3, _peak max ((getPosATL _u select 0) - _x0)];
		} forEach _runs;
		time >= _until
	};
	call BCT_endCoverLaunch;
	{
		_x params ["_u", "_path", "_x0", "_peak"];
		private _cmd = switch (_order) do { case "Move": { "MOVE" }; case "Stop": { "STOP" }; default { "" }; };
		[_u getVariable ["BCT_launchSeen", []], [true, ["", "too far"] select (_path == "ordinary"), _cmd], _name + " scheduled intervention"] call BCT_assertEqual;
		private _travel = [_u, "moving"] call BCT_ownerEntries;
		private _dx = (getPosATL _u select 0) - _x0;
		private _ok = switch (_order) do {
			case "Move": { _peak < 1 && { _dx < -3 } };
			case "Stop": { _peak < 1 && { abs _dx < 1 } && { currentCommand _u == "STOP" } };
			default { _dx > 3 };
		};
		private _delay = if (_travel isEqualTo []) then { "na" } else {
			(_travel select 0 select 0) - (([_u, "requested"] call BCT_ownerLastEntry) select 0)
		};
		[_name, _forEachIndex, [
			["started", parseNumber (_travel isNotEqualTo [])], ["delay", _delay], ["eastPeak", _peak],
			["finalEast", _dx], ["physical", parseNumber _ok]
		]] call BCB_emit;
		[_u] call bcombat_fnc_task_clear;
	} forEach _runs;
	[_name] call BCB_endIsolationCheck;
	[_units] call BCT_cleanup;
} forEach _scenarios;
bcombat_degradation_distance = _savedDetail;
