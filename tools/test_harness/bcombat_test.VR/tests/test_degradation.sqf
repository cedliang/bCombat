// Baseline contract test: commit 8465095 degradation LOD policy, cache invalidation, and group check.

private _origDegradationDist = bcombat_degradation_distance;
private _unit = [west, [2100, 2000, 0]] call BCT_spawnUnit;
private _initialized = [_unit, 8] call BCT_waitUnitInit;

[_initialized, "unit should initialize before degradation checks"] call BCT_assertTrue;

// On a headless dedicated server (even with VirtualMan_F HC1), there are no human players in range.
bcombat_degradation_distance = 1250;
bcombat_player_positions_until = -1;
[[_unit] call bcombat_fnc_is_in_detail_range, "positive degradation distance with no human players should return false"] call BCT_assertFalse;

// Disabling degradation via -1 must bypass/invalidate the cache immediately.
bcombat_degradation_distance = -1;
[[_unit] call bcombat_fnc_is_in_detail_range, "bcombat_degradation_distance = -1 should disable degradation immediately"] call BCT_assertTrue;

// Changing distance back to a different positive value must invalidate the per-unit cache immediately.
bcombat_degradation_distance = 500;
[[_unit] call bcombat_fnc_is_in_detail_range, "changing degradation distance to 500 should invalidate cache and return false"] call BCT_assertFalse;

private _cache = _unit getVariable "bcombat_degradation_cache";
[!isNil "_cache", "bcombat_degradation_cache should be populated"] call BCT_assertTrue;
if (!isNil "_cache") then {
	[_cache select 0, false, "cached in-range value should be false"] call BCT_assertEqual;
	[_cache select 2, 500, "cached distance key should reflect updated 500m cutoff"] call BCT_assertEqual;
};

// Pure AI group must not be treated as a player group.
[[_unit] call bcombat_fnc_in_player_group, "pure AI group should return false for bcombat_fnc_in_player_group"] call BCT_assertFalse;

// Restore global state and clean up.
bcombat_degradation_distance = _origDegradationDist;
bcombat_player_positions_until = -1;
[[_unit]] call BCT_cleanup;
