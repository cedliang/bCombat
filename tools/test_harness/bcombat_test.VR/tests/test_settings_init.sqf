// Contract test: PreInit determinism, CBA Settings defaults/callbacks, role detection,
// and InitPost availability before unit initialization runs.

// 1. bcombat_init_done must already be true at mission start (no 1s post-init blind spot).
[BCT_bootInitDoneImmediate, "bcombat_init_done should already be true on frame 0 of initServer.sqf"] call BCT_assertTrue;
[bcombat_version, "1.29.1", "bcombat_version should be 1.29.1"] call BCT_assertEqual;
[getText (configFile >> "CfgPatches" >> "bcombat" >> "versionStr"), "1.29.1", "CfgPatches versionStr should be 1.29.1"] call BCT_assertEqual;
[getArray (configFile >> "CfgPatches" >> "bcombat" >> "versionAr"), [1, 29, 1], "CfgPatches versionAr should be [1, 29, 1]"] call BCT_assertEqual;
[getText (configFile >> "CfgPatches" >> "bcombat" >> "author"), "fabrizio_T", "CfgPatches author should be string fabrizio_T"] call BCT_assertEqual;
[getNumber (configFile >> "CfgPatches" >> "bcombat" >> "requiredVersion"), 2.22, 0.001, "CfgPatches requiredVersion should be 2.22"] call BCT_assertNear;
[isNil "bcombat_has_fireweapon_ai", "removed pre-2.22 bcombat_has_fireweapon_ai flag should be nil"] call BCT_assertTrue;

// 2. Role detection & headless-safe debug defaults on Dedicated Server.
if (isDedicated) then {
	[call bcombat_fnc_get_role, "DEDICATED", "dedicated server role should be DEDICATED"] call BCT_assertEqual;
	[bcombat_debug_enable, "bcombat_debug_enable should default to true on Dedicated"] call BCT_assertTrue;
	[bcombat_debug_chat, "bcombat_debug_chat should default to false on Dedicated"] call BCT_assertFalse;
};
[bcombat_debug_levels, [0], "bcombat_debug_levels should default to [0]"] call BCT_assertEqual;

// 3. Smoke grenade and hand grenade defaults (previously broken by copy-paste isNil checks in bcombat.sqf).
[isNil "bcombat_smoke_grenades_additional_number", "removed bcombat_smoke_grenades_additional_number setting should be nil"] call BCT_assertTrue;
[bcombat_smoke_grenades_distance, [75, 250, 0], "bcombat_smoke_grenades_distance default should be [75, 250, 0]"] call BCT_assertEqual;
[bcombat_smoke_grenades_timeout, [30, 10], "bcombat_smoke_grenades_timeout default should be [30, 10]"] call BCT_assertEqual;
[isNil "bcombat_grenades_additional_number", "removed bcombat_grenades_additional_number setting should be nil"] call BCT_assertTrue;
[bcombat_grenades_distance, [6, 45, 6], "bcombat_grenades_distance default should be [6, 45, 6]"] call BCT_assertEqual;
[bcombat_grenades_timeout, [15, 10], "bcombat_grenades_timeout default should be [15, 10]"] call BCT_assertEqual;
[isNil "bcombat_remove_nvgoggles", "removed bcombat_remove_nvgoggles setting should be nil"] call BCT_assertTrue;
[isNil "bcombat_fnc_remove_nvg", "removed bcombat_fnc_remove_nvg should be nil"] call BCT_assertTrue;

// 4. Key gameplay defaults previously duplicated with conflicting values in bcombat.sqf.
[bcombat_allow_reveal, "bcombat_allow_reveal default should be true"] call BCT_assertTrue;
[bcombat_alert_scream, 0, "bcombat_alert_scream default should be 0"] call BCT_assertEqual;
[bcombat_alert_enemy_close, 0, "bcombat_alert_enemy_close default should be 0"] call BCT_assertEqual;
// Perception events moved from suppression penalties to alertness.
[bcombat_alert_contact, 25, "bcombat_alert_contact default should be 25"] call BCT_assertEqual;
[bcombat_alert_casualty, 25, "bcombat_alert_casualty default should be 25"] call BCT_assertEqual;
[bcombat_alert_noise, 10, "Leader noise default"] call BCT_assertEqual;
[bcombat_alert_gunfire, 8, "bcombat_alert_gunfire default should be 8"] call BCT_assertEqual;
{
	[isNil _x, format ["removed %1 setting should be nil", _x]] call BCT_assertTrue;
} forEach ["bcombat_penalty_enemy_contact", "bcombat_penalty_enemy_close", "bcombat_penalty_casualty", "bcombat_penalty_scream"];
[isNil "bcombat_damage_multiplier", "bcombat_damage_multiplier should be removed (nil)"] call BCT_assertTrue;
[isNil "bcombat_allow_friendly_capped_damage", "bcombat_allow_friendly_capped_damage should be removed (nil)"] call BCT_assertTrue;
[isNil "bcombat_friendly_fire_max_damage", "bcombat_friendly_fire_max_damage should be removed (nil)"] call BCT_assertTrue;
[isNil "bcombat_fnc_eh_handledamage", "bcombat_fnc_eh_handledamage should be removed (nil)"] call BCT_assertTrue;
[isNil "bcombat_fnc_eh_killed", "bcombat_fnc_eh_killed should be removed (nil)"] call BCT_assertTrue;
[isNil "bcombat_fnc_set_firemode", "bcombat_fnc_set_firemode should be removed (nil)"] call BCT_assertTrue;
[isNil "bcombat_skill_multiplier", "removed bcombat_skill_multiplier setting should be nil"] call BCT_assertTrue;
[isNil "bcombat_skill_linearity", "removed bcombat_skill_linearity setting should be nil"] call BCT_assertTrue;
[isNil "bcombat_skill_min_player_group", "removed bcombat_skill_min_player_group setting should be nil"] call BCT_assertTrue;
[isNil "bcombat_allow_fleeing", "bcombat_allow_fleeing should be removed (nil)"] call BCT_assertTrue;
[isNil "bcombat_allow_surrender", "bcombat_allow_surrender should be removed (nil)"] call BCT_assertTrue;
[isNil "bcombat_surrender", "bcombat_surrender should be removed (nil)"] call BCT_assertTrue;
[isNil "bcombat_fnc_unit_handle_fleeing", "bcombat_fnc_unit_handle_fleeing should be removed (nil)"] call BCT_assertTrue;
[isNil "bcombat_allow_fatigue", "bcombat_allow_fatigue should be removed (nil)"] call BCT_assertTrue;
[bcombat_allow_cover, "bcombat_allow_cover default should be true"] call BCT_assertTrue;
[bcombat_cover_mode, 1, "bcombat_cover_mode default should be 1"] call BCT_assertEqual;
[bcombat_cover_radius, [40, 25], "bcombat_cover_radius default should be [40, 25]"] call BCT_assertEqual;
[bcombat_allow_player_group_cover, "bcombat_allow_player_group_cover default should be true"] call BCT_assertTrue;
[bcombat_allow_halt_cover, "Halt Cover should be on by default"] call BCT_assertTrue;
[bcombat_allow_player_group_halt_cover, "Halt Cover for Player Squads should be off by default"] call BCT_assertFalse;
[bcombat_allow_targeting, "bcombat_allow_targeting default should be true"] call BCT_assertTrue;
[bcombat_allow_player_group_targeting, "bcombat_allow_player_group_targeting default should be true"] call BCT_assertTrue;
[bcombat_allow_pursuit, "bcombat_allow_pursuit default should be true"] call BCT_assertTrue;
[bcombat_allow_lof_safety, "bcombat_allow_lof_safety default should be false"] call BCT_assertFalse;
[bcombat_allow_lof_sidestep, "bcombat_allow_lof_sidestep default should be false"] call BCT_assertFalse;
[bcombat_allow_driven_movement, "Driven Movement should be on by default"] call BCT_assertTrue;
[bcombat_allow_long_strides, "Long Strides should be on by default"] call BCT_assertTrue;
[bcombat_allow_combat_handback, "Give COMBAT Back After Contact should be on by default"] call BCT_assertTrue;
[bcombat_stride_leader_pause, 20, "Long Strides Leader Pause default should be 20"] call BCT_assertEqual;
[bcombat_suppressive_fire_duration_mg, 4, "bcombat_suppressive_fire_duration_mg default should be 4"] call BCT_assertEqual;
[bcombat_suppressive_fire_duration select 1, 4, "bcombat_suppressive_fire_duration MG slot should default to 4"] call BCT_assertEqual;
private _infDefault = (cba_settings_default getVariable ["bcombat_suppressive_fire_duration_infantry", []]) param [0, -1];
[_infDefault, 1.5, 0.001, "shipped bcombat_suppressive_fire_duration_infantry default should be 1.5"] call BCT_assertNear;
[isNil "bcombat_fnc_lof_safe_radius", "removed bcombat_fnc_lof_safe_radius corridor helper should be nil"] call BCT_assertTrue;
[isNil "bcombat_allow_urban_attack_control", "removed bcombat_allow_urban_attack_control setting should be nil"] call BCT_assertTrue;
[isNil "bcombat_fnc_update_leader_attack", "removed bcombat_fnc_update_leader_attack should be nil"] call BCT_assertTrue;
[isNil "bcombat_fnc_release_urban_attack", "removed bcombat_fnc_release_urban_attack should be nil"] call BCT_assertTrue;
[isNil "bcombat_allow_fast_rotate", "deprecated bcombat_allow_fast_rotate should be removed (nil)"] call BCT_assertTrue;
[isNil "bcombat_allow_fast_move", "removed bcombat_allow_fast_move setting should be nil"] call BCT_assertTrue;
[isNil "bcombat_allow_release_prone", "removed bcombat_allow_release_prone setting should be nil"] call BCT_assertTrue;
[isNil "bcombat_allow_tightened_formation", "removed bcombat_allow_tightened_formation setting should be nil"] call BCT_assertTrue;
[isNil "bcombat_tightened_formation_max_distance", "removed bcombat_tightened_formation_max_distance setting should be nil"] call BCT_assertTrue;
[isNil "bcombat_fnc_fall_into_formation", "removed bcombat_fnc_fall_into_formation should be nil"] call BCT_assertTrue;
[isNil "bcombat_slow_leaders", "deprecated bcombat_slow_leaders should be removed (nil)"] call BCT_assertTrue;

// 4b. Addon Options menu: feature switches in "bCombat", tuning in "bCombat Advanced", and work in progress between
// releases in "bCombat Dev". CBA keeps one entry per setting name, so each setting shows up exactly once, under
// its category (index 4) and subcategory (index 9) of the cba_settings_default entry.
private _mainExpected = [
	"bcombat_enable", "bcombat_allow_combat_handback", "bcombat_allow_fire_back", "bcombat_allow_fire_back_group", "bcombat_allow_suppressive_fire",
	"bcombat_allow_overwatch", "bcombat_overwatch_mode", "bcombat_allow_lof_safety", "bcombat_allow_lof_sidestep",
	"bcombat_allow_targeting", "bcombat_allow_player_group_targeting", "bcombat_allow_pursuit",
	"bcombat_allow_waypointless_pursuit", "bcombat_allow_initiative", "bcombat_allow_cover", "bcombat_cover_mode",
	"bcombat_allow_player_group_cover", "bcombat_allow_halt_cover", "bcombat_allow_contact_cover", "bcombat_allow_lean", "bcombat_allow_player_group_halt_cover",
	"bcombat_allow_long_strides", "bcombat_allow_driven_movement", "bcombat_allow_steady_travel", "bcombat_allow_prone_rolls", "bcombat_allow_grenades", "bcombat_grenades_no_los_only",
	"bcombat_allow_smoke_grenades", "bcombat_allow_hearing", "bcombat_allow_investigate", "bcombat_allow_reveal"
];
private _ours = cba_settings_allSettings select { (_x select [0, 8]) == "bcombat_" };
private _main = [];
private _advanced = [];
private _dev = [];
private _other = [];
{
	private _entry = cba_settings_default getVariable [_x, []];
	switch (_entry param [4, ""]) do {
		case "bCombat": { _main pushBack _x };
		case "bCombat Advanced": { _advanced pushBack _x };
		case "bCombat Dev": { _dev pushBack _x };
		default { _other pushBack _x };
	};
	[(_entry param [9, ""]) != "", format ["%1 should have a subcategory", _x]] call BCT_assertTrue;
} forEach _ours;
[count _ours, count (_ours arrayIntersect _ours), "every bCombat setting should be registered once"] call BCT_assertEqual;
[bcombat_allow_contact_cover, false, "Contact cover defaults off"] call BCT_assertEqual;
[bcombat_allow_lean, false, "Native lean defaults off"] call BCT_assertEqual;
[bcombat_allow_steady_travel, true, "Keep Moving Under Fire defaults on"] call BCT_assertEqual;
[count _ours, 89, "bCombat should register 89 settings"] call BCT_assertEqual;
[_other, [], "every bCombat setting should be in bCombat, bCombat Advanced or bCombat Dev"] call BCT_assertEqual;
[_main - _mainExpected, [], "only feature switches should be in the bCombat category"] call BCT_assertEqual;
[_mainExpected - _main, [], "every feature switch should be in the bCombat category"] call BCT_assertEqual;
[count _advanced, 89 - count _mainExpected - count _dev, "the rest should be in bCombat Advanced"] call BCT_assertEqual;

// 4c. Dev features: work in progress, one switch a line of work, in a section of its own. Each is named
// bcombat_dev_<line>, labelled "Dev:", a checkbox that is off by default and synchronised like any gameplay setting,
// and nothing outside that section carries the prefix or the label.
[_dev, ["bcombat_dev_body", "bcombat_dev_cover"], "the dev features of this build"] call BCT_assertEqual;
{
	private _entry = cba_settings_default getVariable [_x, []];
	private _isDev = _x in _dev;
	[(_x select [0, 12]) == "bcombat_dev_", _isDev, format ["%1: the bcombat_dev_ prefix and the bCombat Dev section go together", _x]] call BCT_assertEqual;
	[((_entry param [5, ""]) select [0, 4]) == "Dev:", _isDev, format ["%1: the Dev: label and the bCombat Dev section go together (%2)", _x, _entry param [5, ""]]] call BCT_assertEqual;
	if (_isDev) then {
		[[_entry param [0, 0], _entry param [2, ""], _entry param [7, -1]], [false, "CHECKBOX", 1], format ["%1 should be a global checkbox that is off by default", _x]] call BCT_assertEqual;
		[missionNamespace getVariable [_x, true], false, format ["%1 should be off", _x]] call BCT_assertEqual;
	};
} forEach _ours;

// 5. Mission-placed entity InitPost (runs BEFORE PostInit) must already see PreInit + CBA Settings.
// The probe in description.ext takes the value inside the first mission soldier's InitPost. About one mission in forty
// starts this script before that handler has run, so wait for the reading; the reading itself is not repeated.
[{ !isNil "BCT_initPostSuppressionDuration" }, 10, 0.05] call BCT_waitUntil;
[missionNamespace getVariable ["BCT_initPostSuppressionDuration", []], [0.2, 0.2], "mission force override should reach the scalar and backing array by InitPost"] call BCT_assertEqual;
if (!isNil "HC1" && { !isNull HC1 }) then {
	private _hcSnap = HC1 getVariable "BCT_initPostSnapshot";
	[!isNil "_hcSnap", "mission-placed HC1 should record BCT_initPostSnapshot during InitPost"] call BCT_assertTrue;
	if (!isNil "_hcSnap") then {
		[_hcSnap, [true, true, true, true, true], "PreInit + CBA settings should be ready before mission-placed InitPost"] call BCT_assertEqual;
	};
};

// 6. Dynamically spawned CAManBase InitPost must also see initialized CBA settings immediately.
private _unit = [west, [2050, 2000, 0]] call BCT_spawnUnit;
private _unitSnapReady = [{ !isNil { _unit getVariable "BCT_initPostSnapshot" } }, 5, 0.05] call BCT_waitUntil;
[_unitSnapReady, "spawned CAManBase should execute InitPost probe"] call BCT_assertTrue;
if (_unitSnapReady) then {
	private _unitSnap = _unit getVariable "BCT_initPostSnapshot";
	[_unitSnap, [true, true, true, true, true], "CBA settings should be initialized before spawned unit InitPost runs"] call BCT_assertEqual;
};

// 7. Live CBA Settings callbacks: degradation cache invalidation, scalar->array sync, and debug levels parsing.
private _initialized = [_unit, 8] call BCT_waitUnitInit;
[_initialized, "unit should initialize before CBA callback checks"] call BCT_assertTrue;

// Populate degradation cache, then change bcombat_degradation_distance via CBA_settings_fnc_set.
[_unit] call bcombat_fnc_is_in_detail_range;
[!isNil { _unit getVariable "bcombat_degradation_cache" }, "bcombat_degradation_cache should be populated before CBA update"] call BCT_assertTrue;

["bcombat_degradation_distance", 600, 1, "mission"] call CBA_settings_fnc_set;
[bcombat_degradation_distance, 600, "CBA_settings_fnc_set should update bcombat_degradation_distance to 600"] call BCT_assertEqual;
[isNil { _unit getVariable "bcombat_degradation_cache" }, "bcombat_degradation_distance CBA callback should clear bcombat_degradation_cache"] call BCT_assertTrue;

// Scalar-to-array CBA callback check.
["bcombat_smoke_grenades_distance_min", 90, 1, "mission"] call CBA_settings_fnc_set;
[bcombat_smoke_grenades_distance, [90, 250, 0], "bcombat_smoke_grenades_distance_min callback should update array index 0"] call BCT_assertEqual;

// Debug levels string parsing callback check.
["bcombat_debug_levels_str", "0, 6, 9", 1, "client"] call CBA_settings_fnc_set;
[bcombat_debug_levels, [0, 6, 9], "bcombat_debug_levels_str callback should parse comma-separated integers"] call BCT_assertEqual;

// Restore modified CBA settings to defaults.
["bcombat_degradation_distance", 1250, 1, "mission"] call CBA_settings_fnc_set;
["bcombat_smoke_grenades_distance_min", 75, 1, "mission"] call CBA_settings_fnc_set;
["bcombat_debug_levels_str", "0", 1, "client"] call CBA_settings_fnc_set;

[bcombat_degradation_distance, 1250, "bcombat_degradation_distance should restore to 1250"] call BCT_assertEqual;
[bcombat_smoke_grenades_distance, [75, 250, 0], "bcombat_smoke_grenades_distance should restore to [75, 250, 0]"] call BCT_assertEqual;
[bcombat_debug_levels, [0], "bcombat_debug_levels should restore to [0]"] call BCT_assertEqual;

// 8. MP-safe debug, telemetry HashMap, lazy gating, and headless overlay isolation.
[!isNil "bcombat_stats" && { bcombat_stats isEqualType createHashMap }, "bcombat_stats should be a missionNamespace HashMap"] call BCT_assertTrue;

private _origDevMode = bcombat_diagnostic_overlays;
bcombat_diagnostic_overlays = false;
bcombat_stats deleteAt "bcombat_stats_test";
"bcombat_stats_test" call bcombat_fnc_increment_player_stat;
[!("bcombat_stats_test" in bcombat_stats), "bcombat_fnc_increment_player_stat should no-op when bcombat_diagnostic_overlays is false"] call BCT_assertTrue;

bcombat_diagnostic_overlays = true;
"bcombat_stats_test" call bcombat_fnc_increment_player_stat;
"bcombat_stats_test" call bcombat_fnc_increment_player_stat;
[bcombat_stats getOrDefault ["bcombat_stats_test", 0], 2, "bcombat_stats should increment cleanly on Dedicated without player object"] call BCT_assertEqual;
bcombat_stats deleteAt "bcombat_stats_test";
bcombat_diagnostic_overlays = _origDevMode;

// Lazy level gating in bcombat_fnc_debug must skip code evaluation when level is disabled.
BCT_debugLazyEval = false;
[{ BCT_debugLazyEval = true; "lazy" }, 99] call bcombat_fnc_debug;
[BCT_debugLazyEval, "bcombat_fnc_debug should not evaluate lazy message code for disabled debug level"] call BCT_assertFalse;
BCT_debugLazyEval = nil;

// Headless overlay / FPS entrypoints must be safe no-ops and never clobber bcombat_fnc_is_active.
call bcombat_fnc_debug_balloons;
call bcombat_fnc_debug_text;
call bcombat_fnc_stats;
call bcombat_fnc_fps;
[isNil "bcombat_debug_draw3d_eh", "headless server must not attach Draw3D debug handler"] call BCT_assertTrue;
[[objNull] call bcombat_fnc_is_active, "bcombat_fnc_fps must not overwrite bcombat_fnc_is_active"] call BCT_assertFalse;

[[_unit]] call BCT_cleanup;
