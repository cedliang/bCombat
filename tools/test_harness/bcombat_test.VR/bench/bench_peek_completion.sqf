// Force one maintenance observation in the scheduled job after peek issue.
// The walk can already have a plan. Keep that fact in the measurements.
// Long screened steps expose a walk that outlives the task's six seconds.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _scenarios = [
	["ordinary", 11, 1, false],
	["early", 11, 1, true],
	["sight", 11, 1, true],
	["replacement", 11, 1, true]
];
{
	_x params ["_name","_window","","_sweep"];
	if !([_name] call BCB_runScenario) then { continue };
	call compile preprocessFileLineNumbers "tests\evidence_helpers.sqf";
	call BCB_beginIsolationCheck;
	private _base = [900 + 1500 * _forEachIndex,6000,0];
	private _pair = [_base] call BCT_screened;
	_pair params ["_u","_target"];
	{ [_x,0] call BCB_watchTrialUnit; } forEach [_u,_target];
	_u disableAI "AUTOTARGET";
	(group _u) enableAttack false;
	[[{ unitReady _u && { currentCommand _u == "" } },4] call BCT_waitUntil,"free to start"] call BCT_assertTrue;
	private _step = _base vectorAdd [0,-40,0];
	private _east = _base vectorAdd [120,0,0];
	private _start = time;
	private _admit = false;
	// Scheduled scripts can run in either order. Bracket dispatch with two
	// one-shot observers. Only the first to see MOVE may perform a sweep.
	private _sample = {
		params ["_actor","_observe"];
		isNil {
			if (currentCommand _actor == "MOVE" && { isNil { _actor getVariable "BCB_pending" } }) then {
				_actor setVariable ["BCB_pending",(expectedDestination _actor) select 1 == "DoNotPlan"];
				if (_observe) then { call (BCT_evidenceSaved select 0); };
			};
		};
	};
	isNil {
		[_u,_sweep] spawn _sample;
		_admit = [_u,"bcombat_fnc_task_peek",bcombat_task_prio_initiative,[_step,_target,"Middle",eyePos _target]] call bcombat_fnc_task_set;
		[_u,_sweep] spawn _sample;
	};
	private _observed = false;
	private _watch = false;
	private _fire = false;
	private _atTimeout = [];
	private _screen = 0;
	private _samples = 0;
	while {time - _start < _window} do {
		private _elapsed = time - _start;
		if (!_observed && { _elapsed >= 1 }) then {
			_observed = true;
			if (_name == "sight") then { _target setPosATL (getPosATL _u vectorAdd [8,6,0]); };
			if (_name == "replacement") then { _u doMove _east; };
		};
		if (_elapsed >= 6.5 && { _atTimeout isEqualTo [] }) then { _atTimeout = getPosATL _u; };
		if (_u getVariable ["bcombat_peek_watch",false]) then { _watch = true; };
		if (([_u] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire") then { _fire = true; };
		if !([_u,_target] call BCB_isExposed) then { _screen = _screen + 1; };
		_samples = _samples + 1;
		[_u,_target] call BCB_sampleTrialTargets;
		sleep 0.05;
	};
	[_name,0,[["admitted",parseNumber _admit],["noticed",parseNumber !isNil { _u getVariable "BCB_pending" }],
		["pending",parseNumber (_u getVariable ["BCB_pending",false])],["watched",parseNumber _watch],["fireTask",parseNumber _fire],
		["screened",_screen / (_samples max 1)],["drift",_u distance2D _atTimeout],["walked",_u distance2D _base],
		["east",(getPosATL _u select 0) - (_base select 0)],["moving",parseNumber (currentCommand _u == "MOVE")]]] call BCB_emit;
	[_u] call bcombat_fnc_task_clear;
	[_pair] call BCT_cleanup;
	[_name] call BCB_endIsolationCheck;
	call BCT_endEvidence;
} forEach _scenarios;
