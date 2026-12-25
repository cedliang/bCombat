// Isolate execution from the setting change by enabling hops on both builds.
// turn and inStride are total degrees turned overall and since gaining speed, peak is the largest
// frame change, turnFrames counts changes > 0.05 degrees. gap is seconds below 1 m/s after moving
// but before braking. delay measures time to the first animation request, duration includes braking.
// miss measures metres to goal before the engine regains control. drift measures lateral movement
// off the direct line in metres (includes the detour on bends). sharp_turn and short_approach run
// the whole task. For those rows duration ends on entering the 2 m arrival area, miss is sampled one
// second after the task ends and native indicates an initial doMove. Compare arrived (task outcome)
// with inArea (still within 2 m then) to catch a late overrun. None measures client rendering.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _run = compile preprocessFileLineNumbers "tests\hop_motion_helpers.sqf";
private _saved = [bcombat_allow_driven_movement, bcombat_degradation_distance];
bcombat_allow_driven_movement = true;
bcombat_degradation_distance = -1;

// [id, window, trials, [travel angle relative to facing, metres, running, wall offset] per trial]
private _scenarios = [
	["straight", 10, 3, [[0, 11.5], [-1.3, 11.5], [1.3, 11.5]]],
	["diagonal", 10, 3, [[45, 11.5], [-45, 11.5], [60, 11.5]]],
	["short_shift", 10, 3, [[-90, 5.5], [135, 5.5], [180, 5.5]]],
	["long_turn", 10, 3, [[90, 11.5], [179, 10.5], [-179, 10.5]]],
	["bend", 10, 3, [[0, 8, false, 2], [0, 8, false, -2], [0, 8, false, 1.5]]],
	["takeover", 14, 3, [[0, 7.8, true], [0, 7.8, true], [0, 7.8, true]]],
	["moving_turn", 14, 3, [[-25, 7.8, true], [15, 7.8, true], [30, 7.8, true]]],
	["short_approach", 14, 3, [[0, 2.6, true, 0, true], [25, 3.1, true, 0, true], [0, 4.3, true, 0, true]]],
	["sharp_turn", 18, 3, [[60, 7.8, true, 0, true], [90, 7.8, true, 0, true], [120, 7.8, true, 0, true]]]
];
{
	_x params ["_name", "_window", "_trials", "_cases"];
	if !([_name] call BCB_runScenario) then { continue; };
	[count _cases, _trials, _name + " trial count"] call BCT_assertEqual;
	private _runs = [_cases, _name, _forEachIndex, _window] call _run;
	{
		private _s = _x;
		private _metrics = ["turn", "inStride", "peak", "turnFrames", "gap", "delay", "duration", "miss", "drift"] apply { [_x, _s get _x] };
		_metrics pushBack ["arrived", parseNumber ((_s get "result") == "arrived")];
		if (_s get "task") then {
			private _miss = _s get "miss";
			_metrics pushBack ["inArea", if (_miss isEqualType 0) then { parseNumber (_miss <= 2) } else { "na" }];
			_metrics pushBack ["native", parseNumber (_s get "native")];
		};
		[_name, _forEachIndex, _metrics] call BCB_emit;
	} forEach _runs;
} forEach _scenarios;
bcombat_allow_driven_movement = _saved select 0;
bcombat_degradation_distance = _saved select 1;
