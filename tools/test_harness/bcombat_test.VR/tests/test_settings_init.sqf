// R2 contract test: PreInit determinism, CBA Settings defaults/callbacks, role detection,
// and InitPost availability before unit initialization runs.

// 1. bcombat_init_done must already be true at mission start (no 1s post-init blind spot).
[BCT_bootInitDoneImmediate, "bcombat_init_done should already be true on frame 0 of initServer.sqf"] call BCT_assertTrue;

// 2. Role detection & headless-safe debug defaults on Dedicated Server.
if (isDedicated) then {
	[call bcombat_fnc_get_role, "DEDICATED", "dedicated server role should be DEDICATED"] call BCT_assertEqual;
	[bcombat_debug_enable, "bcombat_debug_enable should default to true on Dedicated"] call BCT_assertTrue;
	[bcombat_debug_chat, "bcombat_debug_chat should default to false on Dedicated"] call BCT_assertFalse;
};
[bcombat_debug_levels, [0], "bcombat_debug_levels should default to [0]"] call BCT_assertEqual;

// 3. Smoke grenade and hand grenade defaults (previously broken by copy-paste isNil checks in bcombat.sqf).
[bcombat_smoke_grenades_additional_number, 0, "bcombat_smoke_grenades_additional_number default should be 0"] call BCT_assertEqual;
[bcombat_smoke_grenades_distance, [75, 250, 0], "bcombat_smoke_grenades_distance default should be [75, 250, 0]"] call BCT_assertEqual;
[bcombat_smoke_grenades_timeout, [30, 10], "bcombat_smoke_grenades_timeout default should be [30, 10]"] call BCT_assertEqual;
[bcombat_grenades_additional_number, 0, "bcombat_grenades_additional_number default should be 0"] call BCT_assertEqual;
[bcombat_grenades_distance, [6, 45, 6], "bcombat_grenades_distance default should be [6, 45, 6]"] call BCT_assertEqual;
[bcombat_grenades_timeout, [15, 10], "bcombat_grenades_timeout default should be [15, 10]"] call BCT_assertEqual;

// 4. Key gameplay defaults previously duplicated with conflicting values in bcombat.sqf.
[bcombat_allow_reveal, "bcombat_allow_reveal default should be true"] call BCT_assertTrue;
[bcombat_penalty_scream, 0, "bcombat_penalty_scream default should be 0"] call BCT_assertEqual;
[bcombat_penalty_enemy_close, 0, "bcombat_penalty_enemy_close default should be 0"] call BCT_assertEqual;
[bcombat_damage_multiplier, 1, "bcombat_damage_multiplier default should be 1"] call BCT_assertEqual;
[bcombat_allow_fatigue, "bcombat_allow_fatigue default should be true"] call BCT_assertTrue;
[isNil "bcombat_allow_fleeing", "bcombat_allow_fleeing should be removed (nil)"] call BCT_assertTrue;
[isNil "bcombat_allow_surrender", "bcombat_allow_surrender should be removed (nil)"] call BCT_assertTrue;
[isNil "bcombat_surrender", "bcombat_surrender should be removed (nil)"] call BCT_assertTrue;
[isNil "bcombat_fnc_unit_handle_fleeing", "bcombat_fnc_unit_handle_fleeing should be removed (nil)"] call BCT_assertTrue;
[bcombat_allow_cover, "bcombat_allow_cover default should be true"] call BCT_assertTrue;
[bcombat_cover_mode, 1, "bcombat_cover_mode default should be 1"] call BCT_assertEqual;
[bcombat_cover_radius, [40, 0], "bcombat_cover_radius default should be [40, 0]"] call BCT_assertEqual;

// 5. Mission-placed entity InitPost (runs BEFORE PostInit) must already see PreInit + CBA Settings.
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

[[_unit]] call BCT_cleanup;
