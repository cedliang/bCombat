// Short ordinary walks. Preserve every assignment, even if the actor never
// starts, the plan disappears early or the enemy remains out of sight.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _scenarios = [
	["screened", 9, 8, false],
	["visible", 9, 8, true],
	["replace", 9, 8, false]
];
{
	_x params ["_name","_window","_count","_show"];
	if !([_name] call BCB_runScenario) then { continue };
	call compile preprocessFileLineNumbers "tests\evidence_helpers.sqf";
	call BCB_beginIsolationCheck;
	BCB_walks = [];
	private _all = [];
	for "_i" from 0 to (_count - 1) do {
		private _base = [650 + 3000 * (_i mod 3),650 + 3000 * floor (_i / 3),0];
		private _pair = [_base] call BCT_screened;
		_pair params ["_u","_t"];
		_all append _pair;
		{ [_x,_i] call BCB_watchTrialUnit; } forEach [_u,_t];
		(group _u) enableAttack false;
		_u disableAI "AUTOTARGET";
		private _step = _base vectorAdd [([-1,1] select (_i >= 4)) * ([1.5,3] select (_i mod 2)),0,0];
		BCB_walks pushBack [_u,_t,_step,_show,_name == "replace"];
	};
	[[{ BCB_walks findIf { !unitReady (_x select 0) || { currentCommand (_x select 0) != "" } } < 0 },4]
		call BCT_waitUntil,"ready for short walks"] call BCT_assertTrue;
	private _start = time;
	private _observer = addMissionEventHandler ["EachFrame",{
		{
			_x params ["_u","_t","_step","_show","_replace"];
			if (currentCommand _u == "MOVE" && { (expectedDestination _u) select 1 == "LEADER PLANNED" }
				&& { ((expectedDestination _u) select 0) distance2D _step < 0.1 }) then { _u setVariable ["BCB_planned",true]; };
			if (_u distance2D _step <= 1.25 && { isNil { _u getVariable "BCB_close" } }) then {
				_u setVariable ["BCB_close",time];
				if (_show) then { _t setPosATL (getPosATL _u vectorAdd [6,7,0]); };
				if (_replace) then { _u doMove (_step vectorAdd [80,0,0]); };
			};
			private _watch = _u getVariable ["bcombat_peek_watch",false];
			private _fire = ([_u] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire";
			if (_watch) then { _u setVariable ["BCB_watch",true]; };
			if (_fire) then { _u setVariable ["BCB_fire",true]; };
			if ((_watch || _fire) && { isNil { _u getVariable "BCB_response" } }) then { _u setVariable ["BCB_response",time]; };
		} forEach BCB_walks;
	}];
	{
		_x params ["_u","_t","_step"];
		_u setVariable ["BCB_admit",[_u,"bcombat_fnc_task_peek",bcombat_task_prio_initiative,[_step,_t,"Middle",eyePos _t]] call bcombat_fnc_task_set];
	} forEach BCB_walks;
	while { time - _start < _window } do {
		{ [_x select 0,_x select 1] call BCB_sampleTrialTargets; } forEach BCB_walks;
		sleep 0.1;
	};
	removeMissionEventHandler ["EachFrame",_observer];
	{
		_x params ["_u","_t","_step"];
		private _close = _u getVariable ["BCB_close",-1];
		private _response = _u getVariable ["BCB_response",-1];
		[_name,_forEachIndex,[
			["admitted",parseNumber (_u getVariable "BCB_admit")],["planned",parseNumber (_u getVariable ["BCB_planned",false])],
			["approached",parseNumber (_close >= 0)],["watch",parseNumber (_u getVariable ["BCB_watch",false])],
			["fireTask",parseNumber (_u getVariable ["BCB_fire",false])],["responded",parseNumber (_response >= 0)],
			["delay",["na",_response - _close] select (_response >= 0 && _close >= 0)],
			["screened",parseNumber !([_u,_t] call BCB_isExposed)],["east",(getPosATL _u select 0) - (_step select 0)]
		]] call BCB_emit;
		[_u] call bcombat_fnc_task_clear;
	} forEach BCB_walks;
	BCB_walks = nil;
	[_all] call BCT_cleanup;
	[_name] call BCB_endIsolationCheck;
	call BCT_endEvidence;
} forEach _scenarios;
