// Log-only probe: which bCombat paths a benchmark's soldiers really enter. One line per scenario and function with the running
// totals: [scenario, function, calls, soldiers, counts by result (only for the functions whose result matters)].
BSP_n = createHashMap;
BSP_dirty = createHashMap;
BSP_key = { (missionNamespace getVariable ["BCT_currentTest", ""]) + "/" + (missionNamespace getVariable ["BCB_scenario", ""]) + " " + _this };
BSP_in = {
	params ["_name", "_args"];
	private _key = _name call BSP_key;
	private _row = BSP_n getOrDefaultCall [_key, { [0, createHashMap, createHashMap] }, true];
	private _first = if (_args isEqualType []) then { _args param [0, objNull] } else { _args };
	_row set [0, (_row select 0) + 1];
	if (_first isEqualType objNull && { !isNull _first }) then { (_row select 1) set [netId _first, true]; };
	BSP_dirty set [_key, true];
};
BSP_out = {
	params ["_name", "_result"];
	private _by = (BSP_n getOrDefaultCall [_name call BSP_key, { [0, createHashMap, createHashMap] }, true]) select 2;
	private _k = str _result;
	_by set [_k, 1 + (_by getOrDefault [_k, 0])];
};
{
	_x params ["_name", "_withResult"];
	private _f = missionNamespace getVariable _name;
	if (isNil "_f") then { diag_log text format ["[BSP] missing %1", _name]; continue; };
	missionNamespace setVariable [_name + "_bsp", _f];
	missionNamespace setVariable [_name, compile format [
		["[""%1"", _this] call BSP_in; _this call %1_bsp", "[""%1"", _this] call BSP_in; private _bspResult = _this call %1_bsp; [""%1"", _bspResult] call BSP_out; _bspResult"] select _withResult, _name]];
} forEach [
	["bcombat_fnc_process_danger_queue", false], ["bcombat_fnc_danger_handle_queue", false], ["bcombat_fnc_danger_fallback_may_stop", true], ["bcombat_fnc_danger_signal_enemy", false],
	["bcombat_fnc_fsm_trigger", false], ["bcombat_fnc_bullet_incoming", false], ["bcombat_fnc_bullet_react", false],
	["bcombat_fnc_suppression_accumulate", false], ["bcombat_fnc_alert_raise", false],
	["bcombat_fnc_evasive_cover", false], ["bcombat_fnc_cover_evaluate", false], ["bcombat_fnc_cover_collect", false],
	["bcombat_fnc_halt_try", false], ["bcombat_fnc_halt_block", true], ["bcombat_fnc_contact_try", false], ["bcombat_fnc_initiative_try", false],
	["bcombat_fnc_soundalert", false], ["bcombat_fnc_hearing_leader", false], ["bcombat_fnc_investigate", false],
	["bcombat_fnc_maintenance_tick", false], ["bcombat_fnc_try_combat_actions", false], ["bcombat_fnc_try_refresh_formation", false],
	["bcombat_fnc_try_chase_target", false], ["bcombat_fnc_suppress", false], ["bcombat_fnc_task_set", false]
];
[] spawn {
	while { true } do {
		sleep 2;
		isNil {
			{
				private _row = BSP_n get _x;
				diag_log text format ["[BSP] %1 calls=%2 soldiers=%3 results=%4", _x, _row select 0, count (_row select 1), _row select 2];
			} forEach BSP_dirty;
			BSP_dirty = createHashMap;
			{
				if (_x getVariable ["bcombat_init_done", false]) then {
					private _k = ("detail_" + str ([_x] call bcombat_fnc_is_in_detail_range)) call BSP_key;
					private _row = BSP_n getOrDefaultCall [_k, { [0, createHashMap, createHashMap] }, true];
					if !(netId _x in (_row select 1)) then { (_row select 1) set [netId _x, true]; BSP_dirty set [_k, true]; };
				};
			} forEach allUnits;
		};
	};
};
[] spawn {
	sleep 1;
	private _r = diag_codePerformance [{ call BCT_settingsDiffer }, 0, 1000];
	diag_log text format ["[BSP_COST] settings comparison ms=%1 cycles=%2", _r select 0, _r select 1];
};
