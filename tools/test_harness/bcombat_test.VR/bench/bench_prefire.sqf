// Same moving formation with and without reachable low cover. The subject is not fired on
// until the end of the observation window. Last five seconds test hand-back after opt-out.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _scenarios = [
	["wall_off", 20, 3, true, false],
	["wall_on", 20, 3, true, true],
	["open_off", 20, 3, false, false],
	["open_on", 20, 3, false, true],
	["crouch_off", 20, 3, true, false, true],
	["crouch_on", 20, 3, true, true, true]
];
private _supported = !isNil "bcombat_allow_contact_cover";
private _save = [missionNamespace getVariable ["bcombat_allow_contact_cover",false], bcombat_allow_halt_cover, bcombat_allow_initiative, bcombat_cover_mode, bcombat_degradation_distance, bcombat_danger_max_distance];
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
bcombat_cover_mode = 1;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
{
	_x params ["_name","_window","_trials","_wall","_optIn",["_crouch",false]];
	if !([_name] call BCB_runScenario) then { continue };
	call BCB_beginIsolationCheck;
	private _cases = [];
	private _cleanup = [];
	private _all = [];
	for "_i" from 0 to (_trials - 1) do {
		private _base = [1400 + _i * 3000, 3500 + _forEachIndex * 500, 0];
		private _g = createGroup [west,true];
		private _ldr = _g createUnit ["B_Soldier_F",_base,[],0,"NONE"];
		private _u = _g createUnit ["B_Soldier_F",_base vectorAdd [5,-5,0],[],0,"NONE"];
		private _e = [east,_base vectorAdd [0,120,0]] call BCT_spawnUnit;
		_e disableAI "ALL";
		removeAllWeapons _e;
		{
			_x allowDamage false;
			_x allowFleeing 0;
			[_x,_i] call BCB_watchTrialUnit;
			_all pushBack _x;
		} forEach [_ldr,_u,_e];
		_g setCombatMode "YELLOW";
		_g setBehaviour "COMBAT";
		_cleanup append [_u,_ldr,_e,_g,group _e];
		_cases pushBack [_u,_ldr,_e,_base,[-1,0,0,0,0,0]];
	};
	{ [_x,8] call BCT_waitUnitInit; } forEach _all;
	{
		_x params ["_u","_ldr","_e","_base"];
		_ldr forceSpeed 1.1;
		_ldr doMove (_base vectorAdd [0,70,0]);
		_u doFollow _ldr;
		// Controlled posture and raised barrier. The engine may still change stance.
		if (_crouch) then {
			_u setUnitPosWeak "Middle";
			_u setVariable ["bcombat_stance","Middle"];
		};
		_u reveal [_e,4];
		_ldr reveal [_e,4];
	} forEach _cases;
	[{ _cases findIf { vectorMagnitude velocity (_x select 1) < 0.5 } < 0 }, 6, 0.1] call BCT_waitUntil;
	{
		_x params ["_u","_ldr","_e","_base","_stats"];
		private _slot = formationPosition _u;
		[_slot isNotEqualTo [], "Prefire requires a formation slot"] call BCT_assertTrue;
		_u setPosATL _slot;
		_stats set [5, _slot select 1];
		if (_wall) then {
			{
				private _fence = createVehicle ["Land_BagFence_Long_F",_slot vectorAdd [_x,5,0],[],0,"CAN_COLLIDE"];
				_fence setDir 0;
				if (_crouch) then { _fence setPosATL (_slot vectorAdd [_x,5,0.23]); };
				_cleanup pushBack _fence;
			} forEach [2.5,5.2,7.9];
		};
		_u setVariable ["bcombat_owner_log",[]];
	} forEach _cases;
	if (_supported) then { bcombat_allow_contact_cover = _optIn; };
	private _start = time;
	private _last = _start;
	while { time - _start < _window } do {
		sleep 0.25;
		_all call BCB_sampleTrialTargets;
		private _dt = time - _last;
		_last = time;
		if (time - _start >= _window - 5) then {
			if (_supported) then { bcombat_allow_contact_cover = false; };
			continue
		};
		{
			_x params ["_u","_ldr","_e","_base","_stats"];
			if ([_u,_e] call BCB_isExposed) then {
				_stats set [1,(_stats select 1) + _dt];
			} else {
				if ((_stats select 0) < 0) then { _stats set [0,time - _start]; };
			};
			if (vectorMagnitude velocity _u < 0.5) then { _stats set [2,(_stats select 2) + _dt]; };
			private _slot = formationPosition _u;
			if (_slot isNotEqualTo []) then { _stats set [3,(_stats select 3) max (_slot distance2D _u)]; };
			_stats set [4,(getPosATL _u select 1) - (_stats select 5)];
		} forEach _cases;
	};
	{
		_x params ["_u","_ldr","_e","_base","_stats"];
		private _log = (_u getVariable ["bcombat_owner_log",[]]) select { (_x select 3) == "contact" };
		private _requested = { (_x select 2) == "requested" } count _log;
		private _free = !([_u,"move"] call bcombat_fnc_owner_holds) && { currentCommand _u != "STOP" };
		[_name,_forEachIndex,[
			["supported",[0,1] select _supported],["starts",_requested],
			["interrupted",{ (_x select 2) == "abandoned" } count _log],
			["held",{ (_x select 2) == "holding" } count _log],
			["firstProtection",["na",(_stats select 0) toFixed 2] select ((_stats select 0) >= 0)],
			["exposedS",(_stats select 1) toFixed 2],["idleS",(_stats select 2) toFixed 2],
			["maxGap",(_stats select 3) toFixed 2],["progress",(_stats select 4) toFixed 2],
			["released",[0,1] select _free],["rejoined",[0,1] select (_free && { [_u] call bcombat_fnc_in_formation })]
		]] call BCB_emit;
	} forEach _cases;
	[_name] call BCB_endIsolationCheck;
	[_cleanup] call BCT_cleanup;
} forEach _scenarios;
if (_supported) then { bcombat_allow_contact_cover = _save select 0; };
bcombat_allow_halt_cover = _save select 1;
bcombat_allow_initiative = _save select 2;
bcombat_cover_mode = _save select 3;
bcombat_degradation_distance = _save select 4;
bcombat_danger_max_distance = _save select 5;
