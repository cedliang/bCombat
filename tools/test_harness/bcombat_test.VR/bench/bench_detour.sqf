// Paired command probes. Even trials use doMove, odd trials use moveTo under ATTACK.
// Compare the same geometry with early give-up disabled (observe) and enabled (normal).
// A detour is confirmed only by a completed move after +5 m, not simply by placing a wall.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _scenarios = [
	["detour_observe", 52, 6, true],
	["detour_normal", 52, 6, false]
];
private _saved = [bcombat_allow_driven_movement, bcombat_allow_halt_cover, bcombat_allow_initiative, bcombat_degradation_distance, bcombat_danger_max_distance];
private _hasLimit = !isNil "bcombat_cover_attack_drag";
private _limit = missionNamespace getVariable ["bcombat_cover_attack_drag", 5];
bcombat_allow_driven_movement = false;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;

{
	_x params ["_name", "_window", "_trials", "_observe"];
	if !([_name] call BCB_runScenario) then { continue };
	bcombat_cover_attack_drag = [_limit, 1e5] select _observe;
	call BCB_beginIsolationCheck;
	private _cases = [];
	private _cleanup = [];
	private _all = [];
	for "_i" from 0 to (_trials - 1) do {
		private _base = [1200 + (_i mod 3) * 3000, 2000 + floor (_i / 3) * 3000, 0];
		private _attack = _i mod 2 == 1;
		private _g = createGroup [west, true];
		private _leader = _g createUnit ["B_Soldier_F", _base vectorAdd [-7, 0, 0], [], 0, "NONE"];
		_leader disableAI "PATH";
		private _u = _g createUnit ["B_Soldier_F", _base, [], 0, "NONE"];
		_g setCombatMode (["BLUE", "RED"] select _attack);
		_g setBehaviour "COMBAT";
		private _e = objNull;
		if (_attack) then {
			_e = [east, _base vectorAdd [0, 90, 0]] call BCT_spawnUnit;
			_e disableAI "MOVE";
			_e disableAI "FIREWEAPON";
			_cleanup append [_e, group _e];
		};
		{
			if (isNull _x) then { continue };
			_x allowDamage false;
			_x allowFleeing 0;
			[_x, _i] call BCB_watchTrialUnit;
			_all pushBack _x;
		} forEach [_u, _leader, _e];
		_cleanup append [_u, _leader, _g];
		private _target = _base vectorAdd [14, 0, 0];
		private _house = objNull;
		if (_i >= 2) then {
			{
				private _wall = createVehicle ["Land_CncWall4_F", _base vectorAdd [3, _x, 0], [], 0, "CAN_COLLIDE"];
				_wall setDir 90;
				_cleanup pushBack _wall;
			} forEach [-12, -8, -4, 0, 4, 8, 12];
			_target = _base vectorAdd [6, 0, 0];
		};
		if (_i >= 4) then {
			_house = createVehicle ["Land_Cargo_House_V1_F", _base vectorAdd [9, 0, 0], [], 0, "CAN_COLLIDE"];
			_cleanup pushBack _house;
			private _slots = _house buildingPos -1;
			[_slots isNotEqualTo [], "detour house needs a slot"] call BCT_assertTrue;
			_target = _slots param [0, _target];
		};
		_cases pushBack [_u, _e, _target, _house];
	};
	{ [_x, 8] call BCT_waitUnitInit; } forEach _all;
	{
		_x params ["_u", "_e"];
		if (!isNull _e) then { { _x reveal [_e, 4]; } forEach units group _u; };
	} forEach _cases;
	BCB_traceStop = false;
	BCB_traceStats = createHashMap;
	private _subjects = _cases apply { _x select 0 };
	private _tracer = [_subjects, _name, true] spawn BCB_traceMoves;
	private _start = time;
	private _pending = +_cases;
	while { time - _start < _window } do {
		sleep 0.2;
		_all call BCB_sampleTrialTargets;
		_pending = _pending select {
			_x params ["_u", "_e", "_target", "_house"];
			if (!isNull _e && { !([_u] call bcombat_fnc_in_engine_attack) }) then {
				true
			} else {
				if (!isNull _e) then {
					(expectedDestination _u) params [["_ep", []]];
					_u setVariable ["BCB_lastAtk", [_ep, time]];
				};
				private _cover = [_target, _house, [1, 2] select isNull _house, createHashMap];
				_u setVariable ["bcombat_owner_log", []];
				!([_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [_cover, _e, "request"]] call bcombat_fnc_task_set)
			}
		};
	};
	BCB_traceStop = true;
	waitUntil { sleep 0.1; scriptDone _tracer };
	{
		_x params ["_u"];
		private _id = _forEachIndex;
		private _kind = ["open", "wall", "building"] select floor (_id / 2);
		private _prefix = _kind + (["Move", "Attack"] select (_id mod 2 == 1));
		private _stats = BCB_traceStats getOrDefault [netId _u, [0, 0, 0, 0]];
		private _probe = _u getVariable ["BCB_detour", [0, 0, 0]];
		[_name, _id, [
			[_prefix + "Started", [1, 0] select (_x in _pending)],
			[_prefix + "Arrived", _stats select 0],
			[_prefix + "Crossed", _probe select 0],
			[_prefix + "Detoured", _probe select 1],
			[_prefix + "StillPlanned", _probe select 2]
		]] call BCB_emit;
	} forEach _cases;
	[_name] call BCB_endIsolationCheck;
	[_cleanup] call BCT_cleanup;
	BCB_traceStats = nil;
} forEach _scenarios;
if (_hasLimit) then { bcombat_cover_attack_drag = _limit; } else { bcombat_cover_attack_drag = nil; };
bcombat_allow_driven_movement = _saved select 0;
bcombat_allow_halt_cover = _saved select 1;
bcombat_allow_initiative = _saved select 2;
bcombat_degradation_distance = _saved select 3;
bcombat_danger_max_distance = _saved select 4;
