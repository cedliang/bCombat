// Baseline contract test: bCombat bootstrap and automatic unit initialization.

[!isNil "bcombat_init_done" && { bcombat_init_done }, "bcombat_init_done should be true"] call BCT_assertTrue;
[!isNil "bcombat_enable" && { bcombat_enable }, "bcombat_enable should be true"] call BCT_assertTrue;

{
	[!isNil _x, format ["core function %1 should be defined", _x]] call BCT_assertTrue;
} forEach [
	"bcombat_fnc_is_active",
	"bcombat_fnc_is_in_detail_range",
	"bcombat_fnc_in_player_group",
	"bcombat_fnc_unit_initialize",
	"bcombat_fnc_process_danger_queue",
	"bcombat_fnc_fsm_trigger",
	"bcombat_fnc_task_set",
	"bcombat_fnc_has_task",
	"bcombat_fnc_task_check_priority",
	"bcombat_fnc_task_clear"
];

private _unit = [west, [2000, 2000, 0]] call BCT_spawnUnit;
private _initialized = [_unit, 8] call BCT_waitUnitInit;

[_initialized, "spawned AI infantryman should complete bcombat_init_done"] call BCT_assertTrue;
[!isNil { _unit getVariable "bcombat_skill_orig" }, "bcombat_skill_orig should be recorded on initialized unit"] call BCT_assertTrue;
[[_unit] call bcombat_fnc_is_active, "initialized local AI infantryman should be active"] call BCT_assertTrue;

[[_unit]] call BCT_cleanup;
