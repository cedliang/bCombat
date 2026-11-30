// Baseline & R3 contract test: bCombat bootstrap, InitPost initialization,
// public bcombat_initialized / bcombat_skill_orig, exact grenade count, NVG removal,
// VirtualMan_F exclusion, and Zeus remoteControlled guard.

[!isNil "bcombat_init_done" && { bcombat_init_done }, "bcombat_init_done should be true"] call BCT_assertTrue;
[!isNil "bcombat_enable" && { bcombat_enable }, "bcombat_enable should be true"] call BCT_assertTrue;

{
	[!isNil _x, format ["core function %1 should be defined", _x]] call BCT_assertTrue;
} forEach [
	"bcombat_fnc_is_active",
	"bcombat_fnc_is_ai_unit",
	"bcombat_fnc_is_in_detail_range",
	"bcombat_fnc_in_player_group",
	"bcombat_fnc_unit_initialize",
	"bcombat_fnc_on_unit_init_post",
	"bcombat_fnc_on_unit_local",
	"bcombat_fnc_unit_setup_local",
	"bcombat_fnc_suppression_apply_skills",
	"bcombat_fnc_suppression_end",
	"bcombat_fnc_process_danger_queue",
	"bcombat_fnc_fsm_trigger",
	"bcombat_fnc_task_set",
	"bcombat_fnc_has_task",
	"bcombat_fnc_task_check_priority",
	"bcombat_fnc_task_clear"
];

private _unit = [west, [2000, 2000, 0]] call BCT_spawnUnit;
private _initialized = [_unit, 4] call BCT_waitUnitInit;

[_initialized, "spawned AI infantryman should complete InitPost initialization"] call BCT_assertTrue;
[_unit getVariable ["bcombat_initialized", false], "bcombat_initialized should be true on initialized unit"] call BCT_assertTrue;
[!isNil { _unit getVariable "bcombat_skill_orig" }, "bcombat_skill_orig should be recorded on initialized unit"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_skill_sh" }, "unused bcombat_skill_sh should not be written"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_skill_st" }, "unused bcombat_skill_st should not be written"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_skill_cm" }, "unused bcombat_skill_cm should not be written"] call BCT_assertTrue;
[[_unit] call bcombat_fnc_is_active, "initialized local AI infantryman should be active"] call BCT_assertTrue;
[[_unit] call bcombat_fnc_is_ai_unit, "initialized local AI infantryman should pass bcombat_fnc_is_ai_unit"] call BCT_assertTrue;

// Zeus remote-control guard on bcombat_fnc_is_ai_unit.
_unit setVariable ["BIS_fnc_moduleRemoteControl_owner", _unit];
[[_unit] call bcombat_fnc_is_ai_unit, "bcombat_fnc_is_ai_unit should return false while Zeus remote-controlled"] call BCT_assertFalse;
_unit setVariable ["BIS_fnc_moduleRemoteControl_owner", nil];
[[_unit] call bcombat_fnc_is_ai_unit, "bcombat_fnc_is_ai_unit should return true once Zeus control clears"] call BCT_assertTrue;

// Record baseline grenade & smoke counts for B_Soldier_F before testing additional-grenade settings.
private _baseFrags = { _x == "HandGrenade" } count (magazines _unit);
private _baseSmokes = { _x == "SmokeShell" } count (magazines _unit);

// Exact additional grenade count (R3 off-by-one fix: from 1 to N) and hmd NVG removal.
private _origAddFrag = bcombat_grenades_additional_number;
private _origAddSmoke = bcombat_smoke_grenades_additional_number;
private _origRemoveNvg = bcombat_remove_nvgoggles;

["bcombat_grenades_additional_number", 2, 1, "mission"] call CBA_settings_fnc_set;
["bcombat_smoke_grenades_additional_number", 1, 1, "mission"] call CBA_settings_fnc_set;
["bcombat_remove_nvgoggles", true, 1, "mission"] call CBA_settings_fnc_set;

private _unit2 = [west, [2015, 2000, 0]] call BCT_spawnUnit;
private _init2 = [_unit2, 4] call BCT_waitUnitInit;
[_init2, "second unit should initialize via InitPost"] call BCT_assertTrue;

private _actualFrags = { _x == "HandGrenade" } count (magazines _unit2);
private _actualSmokes = { _x == "SmokeShell" } count (magazines _unit2);
[_actualFrags, _baseFrags + 2, "bcombat_grenades_additional_number=2 should add exactly 2 HandGrenades"] call BCT_assertEqual;
[_actualSmokes, _baseSmokes + 1, "bcombat_smoke_grenades_additional_number=1 should add exactly 1 SmokeShell"] call BCT_assertEqual;
[hmd _unit2, "", "bcombat_remove_nvgoggles=true should remove unit HMD NVGs"] call BCT_assertEqual;

// Restore settings.
["bcombat_grenades_additional_number", _origAddFrag, 1, "mission"] call CBA_settings_fnc_set;
["bcombat_smoke_grenades_additional_number", _origAddSmoke, 1, "mission"] call CBA_settings_fnc_set;
["bcombat_remove_nvgoggles", _origRemoveNvg, 1, "mission"] call CBA_settings_fnc_set;

// VirtualMan_F must never be initialized or controlled by bCombat.
private _vGrp = createGroup [sideLogic, true];
private _vMan = _vGrp createUnit ["VirtualMan_F", [2030, 2000, 0], [], 0, "NONE"];
sleep 0.5;
[isNil { _vMan getVariable "bcombat_initialized" }, "VirtualMan_F should not have bcombat_initialized set"] call BCT_assertTrue;
[isNil { _vMan getVariable "bcombat_init_done" }, "VirtualMan_F should not have bcombat_init_done set"] call BCT_assertTrue;
[[_vMan] call bcombat_fnc_is_ai_unit, "VirtualMan_F should never pass bcombat_fnc_is_ai_unit"] call BCT_assertFalse;

// R7 contract checks: objNull safety on is_enemy / is_friendly / grenade_throwable / reveal / move_team / fast_move / stance_set.
private _opfor = [east, [2040, 2000, 0]] call BCT_spawnUnit;
private _opforInit = [_opfor, 4] call BCT_waitUnitInit;
[_opforInit, "OPFOR unit should initialize via InitPost"] call BCT_assertTrue;

[[_unit, objNull] call bcombat_fnc_is_enemy, "is_enemy should return false for objNull target"] call BCT_assertFalse;
[[objNull, _unit] call bcombat_fnc_is_enemy, "is_enemy should return false for objNull source"] call BCT_assertFalse;
[[_unit, _opfor] call bcombat_fnc_is_enemy, "is_enemy should return true for WEST vs EAST"] call BCT_assertTrue;
[[_unit, _unit2] call bcombat_fnc_is_enemy, "is_enemy should return false for WEST vs WEST"] call BCT_assertFalse;
[[_unit, objNull] call bcombat_fnc_is_friendly, "is_friendly should return false for objNull"] call BCT_assertFalse;
[[_unit, _unit2] call bcombat_fnc_is_friendly, "is_friendly should return true for WEST vs WEST"] call BCT_assertTrue;
[[_unit, objNull, [6, 45, 6], 6] call bcombat_fnc_grenade_throwable, "grenade_throwable should return false for objNull"] call BCT_assertFalse;

// Smoke-check null/edge guards (must incur zero script errors).
[_unit, objNull] call bcombat_fnc_reveal;
[_unit, _unit] call bcombat_fnc_reveal;
[objNull, [2000, 2000, 0]] call bcombat_fnc_move_team;
[_unit, []] call bcombat_fnc_move_team;
[objNull] call bcombat_fnc_fast_move;
[[objNull, 0, 0, 0] call bcombat_fnc_stance_set, "", "stance_set on objNull should return empty string"] call BCT_assertEqual;

[[_unit, _unit2, _opfor, _vMan, _vGrp]] call BCT_cleanup;
