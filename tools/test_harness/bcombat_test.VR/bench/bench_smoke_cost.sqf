// Compare debug-off batches of six identical opening passes. Hold geometry and
// clocks fixed. Stop at admission so task scheduling cannot change the next pass.
// Count probes in a separate untimed batch. No global hook outlives isNil.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _saved = [bcombat_degradation_distance,bcombat_cover_radius,bcombat_debug_enable];
bcombat_degradation_distance = -1;
bcombat_cover_radius = [40,25];
bcombat_debug_enable = false;
private _scenarios = [
	["open_cost", 6, 1, "open"],
	["town_cost", 6, 1, "town"],
	["held_cost", 6, 1, "held"]
];
{
	_x params ["_name","","","_kind"];
	if !([_name] call BCB_runScenario) then { continue };
	private _base = [3100,3700+300*_forEachIndex,0];
	private _u = [west,_base] call BCT_spawnUnit;
	private _v = [east,_base vectorAdd [0,120,0]] call BCT_spawnUnit;
	[_u] call BCB_prepPassive;
	[_v] call BCB_prepUnarmed;
	_v disableAI "ALL";
	_u setUnitPos "UP";
	_u setDir 0;
	_u addMagazine "SmokeShell";
	_u selectThrowable "SmokeShell";
	_u setSkill ["general",1];
	private _objects = [_u,_v];
	private _place = {
		params ["_class","_offset","_dir"];
		private _o = createVehicle [_class,_base vectorAdd _offset,[],0,"CAN_COLLIDE"];
		_o setDir _dir;
		_o setPosATL (_base vectorAdd _offset);
		_objects pushBack _o;
	};
	if (_kind == "held") then { ["Land_Stone_8m_F",[0,1,0],90] call _place; };
	if (_kind == "town") then {
		{
			private _side = _x;
			{ ["Land_Cargo_House_V1_F",[_side*17,_x,0],90] call _place; } forEach [-9,9];
			{ ["Land_Stone_8m_F",[_side*8,_x,0],90] call _place; } forEach [-14,-5,4,13];
		} forEach [-1,1];
	};
	[[_u] call BCT_waitUnitInit,"cost fixture ready"] call BCT_assertTrue;
	_u reveal [_v,4];
	sleep 4;
	private _batch = {
		for "_pass" from 1 to 6 do {
			_u setVariable ["bcombat_suppression_level",100];
			_u setVariable ["bcombat_smoke_grenades_checktime",-99];
			_u setVariable ["bcombat_move_to_cover_checktime",-99];
			if (_pass == 1) then { _u setVariable ["bcombat_evasive_cover",nil]; };
			[_u,_v] call BCB_closePass;
			[_u] call bcombat_fnc_cover_blacklist_release;
		};
	};
	private _times = [];
	for "_i" from 0 to 30 do {
		isNil {
			private _registry = bcombat_fnc_task_set;
			bcombat_fnc_task_set = { true };
			private _begin = diag_tickTime;
			call _batch;
			if (_i > 0) then { _times pushBack (1000*(diag_tickTime-_begin)); };
			bcombat_fnc_task_set = _registry;
		};
		sleep 0.01;
	};
	_times sort true;
	private _pairs = [["medianMs",(_times select 15)/6],["p95Ms",(_times select 28)/6],
		["busyMedianMs",_times select 15],["busyP95Ms",_times select 28]];
	isNil {
		private _registry = bcombat_fnc_task_set;
		bcombat_fnc_task_set = { true };
		private _probeTotals = createHashMap;
		private _originals = createHashMap;
		private _wrap = {
			_x params ["_key","_function"];
			if (isNil _function) exitWith { _pairs pushBack [_key,"na"]; };
			_originals set [_key,missionNamespace getVariable _function];
			_probeTotals set [_key,0];
			missionNamespace setVariable [_function,compile format [
				"_probeTotals set ['%1',1+(_probeTotals get '%1')]; _this call (_originals get '%1')",_key
			]];
		};
		private _hooks = [
			["solves","bcombat_fnc_cover_choose"],["collections","bcombat_fnc_cover_pool"],
			["routes","bcombat_fnc_cover_path_term"],["stances","bcombat_fnc_cover_spot_engage_stance"],
			["inventory","bcombat_fnc_find_throwable"],["rechecks","bcombat_fnc_smoke_check"],
			["groupChecks","bcombat_fnc_throw_slot_free"],
			["geometry","bcombat_fnc_grenade_throwable"],["envelopes","bcombat_fnc_throw_envelope"],
			["heldChecks","bcombat_fnc_cover_held"],["clearance","bcombat_fnc_cover_pos_clear"]
		];
		{ call _wrap; } forEach _hooks;
		private _rankFn = bcombat_fnc_cover_evaluate;
		private _finalists = 0;
		bcombat_fnc_cover_evaluate = { _finalists = _finalists + count ((_this select 3) select 4); _this call _rankFn };
		call _batch;
		bcombat_fnc_cover_evaluate = _rankFn;
		_pairs pushBack ["finalists",_finalists];
		{
			_x params ["_key","_function"];
			if (_key in _originals) then {
				missionNamespace setVariable [_function,_originals get _key];
				_pairs pushBack [_key,_probeTotals get _key];
			};
		} forEach _hooks;
		bcombat_fnc_task_set = _registry;
	};
	[_name,0,_pairs] call BCB_emit;
	[_objects] call BCT_cleanup;
} forEach _scenarios;
bcombat_degradation_distance = _saved select 0;
bcombat_cover_radius = _saved select 1;
bcombat_debug_enable = _saved select 2;
