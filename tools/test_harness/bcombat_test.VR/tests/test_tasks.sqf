// Contract test: task registry, priority gating, zombie detection, cleanup guarantees, and stop coordination.

BCT_test_cleanup_count = 0;

BCT_fnc_dummy_task = {
	params ["_unit", "_task", "_priority", "_args"];
	sleep 30;
	[_unit, _thisScript] call bcombat_fnc_task_self_clear;
};

BCT_fnc_dummy_cleanup = {
	params ["_unit", ["_taskData", []], ["_isPreempt", true]];
	BCT_test_cleanup_count = BCT_test_cleanup_count + 1;
};

BCT_fnc_zombie_task = {
	params ["_unit", "_task", "_priority", "_args"];
	// Intentionally exit immediately without clearing bcombat_task to simulate a finished script handle.
};

bcombat_task_registry set ["BCT_fnc_dummy_task", [BCT_fnc_dummy_task, BCT_fnc_dummy_cleanup]];
bcombat_task_registry set ["BCT_fnc_zombie_task", [BCT_fnc_zombie_task, BCT_fnc_dummy_cleanup]];

private _unit = [west, [2400, 2000, 0]] call BCT_spawnUnit;
_unit allowDamage false;
_unit setDir 0;
private _initialized = [_unit, 8] call BCT_waitUnitInit;

[_initialized, "unit should initialize before task tests"] call BCT_assertTrue;

// 1. Registry, constants, and API surface.
[!isNil "bcombat_task_registry", "bcombat_task_registry should be defined"] call BCT_assertTrue;
{
	[_x in bcombat_task_registry, format ["bcombat_task_registry should contain %1", _x]] call BCT_assertTrue;
} forEach [
	"bcombat_fnc_task_fire",
	"bcombat_fnc_task_move_to_cover",
	"bcombat_fnc_task_throw"
];
["bcombat_fnc_task_throw_grenade" in bcombat_task_registry, "legacy throw_grenade should be unified into task_throw"] call BCT_assertFalse;
["bcombat_fnc_task_throw_smoke_grenade" in bcombat_task_registry, "legacy throw_smoke_grenade should be unified into task_throw"] call BCT_assertFalse;
[!isNil "BCOMBAT_TASK_PRIO_FIRE_NORMAL", "BCOMBAT_TASK_PRIO_FIRE_NORMAL should be defined"] call BCT_assertTrue;
[!isNil "BCOMBAT_TASK_PRIO_WATCH_SIX", "BCOMBAT_TASK_PRIO_WATCH_SIX should be defined"] call BCT_assertTrue;
[!isNil "BCOMBAT_TASK_PRIO_RETURN_FIRE", "BCOMBAT_TASK_PRIO_RETURN_FIRE should be defined"] call BCT_assertTrue;
[!isNil "BCOMBAT_TASK_PRIO_HIT_RETURN_FIRE", "BCOMBAT_TASK_PRIO_HIT_RETURN_FIRE should be defined"] call BCT_assertTrue;
[!isNil "BCOMBAT_TASK_PRIO_COVER", "BCOMBAT_TASK_PRIO_COVER should be defined"] call BCT_assertTrue;
[!isNil "BCOMBAT_TASK_PRIO_THROW", "BCOMBAT_TASK_PRIO_THROW should be defined"] call BCT_assertTrue;
[!isNil "bcombat_fnc_task_get_name", "bcombat_fnc_task_get_name should be defined"] call BCT_assertTrue;
[!isNil "bcombat_fnc_stop_clear", "bcombat_fnc_stop_clear should be defined"] call BCT_assertTrue;

[[_unit] call bcombat_fnc_has_task, "fresh unit should have no active task"] call BCT_assertFalse;
[[_unit] call bcombat_fnc_task_get_name, "", "fresh unit task_get_name should be empty string"] call BCT_assertEqual;
[[_unit, 5] call bcombat_fnc_task_check_priority, "idle unit should allow priority 5 task"] call BCT_assertTrue;

// 2. Unknown task name returns false and leaves unit idle.
private _unknownOk = [_unit, "BCT_fnc_nonexistent_task", 5, []] call bcombat_fnc_task_set;
[_unknownOk, "unknown task should return false from bcombat_fnc_task_set"] call BCT_assertFalse;
[[_unit] call bcombat_fnc_has_task, "unknown task should not mark unit as having a task"] call BCT_assertFalse;
[[_unit] call bcombat_fnc_task_get_name, "", "unknown task should leave task_get_name empty"] call BCT_assertEqual;

// 3. Registered dummy task: boolean returns, priority gating, preemption cleanup, unscheduled clear.
private _setOk = [_unit, "BCT_fnc_dummy_task", 5, ["arg1"]] call bcombat_fnc_task_set;
[_setOk, "registered task_set should return true"] call BCT_assertTrue;
[[_unit] call bcombat_fnc_has_task, "unit should report active task after bcombat_fnc_task_set"] call BCT_assertTrue;
[[_unit] call bcombat_fnc_task_get_name, "BCT_fnc_dummy_task", "task_get_name should report active task name"] call BCT_assertEqual;

[[_unit, 3] call bcombat_fnc_task_check_priority, "lower priority 3 should be blocked by priority 5"] call BCT_assertFalse;
[[_unit, 5] call bcombat_fnc_task_check_priority, "equal priority 5 should be blocked by priority 5"] call BCT_assertFalse;
[[_unit, "BCT_fnc_dummy_task", 3, []] call bcombat_fnc_task_set, "rejected lower-priority task_set should return false"] call BCT_assertFalse;
[[_unit, "BCT_fnc_dummy_task", 5, []] call bcombat_fnc_task_set, "rejected equal-priority task_set should return false"] call BCT_assertFalse;
[BCT_test_cleanup_count, 0, "rejected task_set must not trigger cleanup"] call BCT_assertEqual;
[[_unit, 10] call bcombat_fnc_task_check_priority, "higher priority 10 should preempt priority 5"] call BCT_assertTrue;

private _preemptOk = [_unit, "BCT_fnc_dummy_task", 10, ["arg2"]] call bcombat_fnc_task_set;
[_preemptOk, "preempting task_set should return true"] call BCT_assertTrue;
[BCT_test_cleanup_count, 1, "preemption should invoke previous task cleanup once"] call BCT_assertEqual;
private _taskData = _unit getVariable "bcombat_task";
[!isNil "_taskData", "bcombat_task variable should be set after preemption"] call BCT_assertTrue;
if (!isNil "_taskData") then {
	[_taskData select 1, "BCT_fnc_dummy_task", "task name should match dispatched function"] call BCT_assertEqual;
	[_taskData select 2, 10, "task priority should update to 10 after preemption"] call BCT_assertEqual;
};

// Clear from unscheduled context to ensure _thisScript is nil-safe.
isNil {
	[_unit] call bcombat_fnc_task_clear;
};
[BCT_test_cleanup_count, 2, "unscheduled task_clear should invoke cleanup"] call BCT_assertEqual;
[[_unit] call bcombat_fnc_has_task, "unit should report no active task after bcombat_fnc_task_clear"] call BCT_assertFalse;
[[_unit] call bcombat_fnc_task_get_name, "", "task_get_name should be empty after task_clear"] call BCT_assertEqual;
[isNil { _unit getVariable "bcombat_task" }, "bcombat_task variable should be nil after clear"] call BCT_assertTrue;

// 4. Zombie (scriptDone) detection.
private _zombieOk = [_unit, "BCT_fnc_zombie_task", 50, []] call bcombat_fnc_task_set;
[_zombieOk, "zombie task_set should return true"] call BCT_assertTrue;
private _zombieData = _unit getVariable "bcombat_task";
private _zombieDone = [{ !isNil "_zombieData" && { scriptDone (_zombieData select 0) } }, 3, 0.02] call BCT_waitUntil;
[_zombieDone, "zombie task handle should reach scriptDone"] call BCT_assertTrue;
[[_unit] call bcombat_fnc_has_task, "has_task should return false for scriptDone zombie handle"] call BCT_assertFalse;
[[_unit] call bcombat_fnc_task_get_name, "", "task_get_name should return empty string for scriptDone zombie handle"] call BCT_assertEqual;
[[_unit, 1] call bcombat_fnc_task_check_priority, "priority check should allow low priority when existing handle is scriptDone"] call BCT_assertTrue;
private _replaceZombieOk = [_unit, "BCT_fnc_dummy_task", 1, []] call bcombat_fnc_task_set;
[_replaceZombieOk, "task_set should allow replacing a scriptDone zombie task at priority 1"] call BCT_assertTrue;
[BCT_test_cleanup_count, 3, "replacing zombie task should run its cleanup"] call BCT_assertEqual;
[_unit] call bcombat_fnc_task_clear;
[BCT_test_cleanup_count, 4, "clearing replacement task should run its cleanup"] call BCT_assertEqual;

// 5. Built-in task cleanup guarantees: move_to_cover.
private _coverSet = [_unit, "bcombat_fnc_task_move_to_cover", BCOMBAT_TASK_PRIO_COVER, [[[2445, 2000, 0], objNull, 2]]] call bcombat_fnc_task_set;
[_coverSet, "move_to_cover task_set should return true"] call BCT_assertTrue;
private _coverStarted = [{ getForcedSpeed _unit > 0 }, 3, 0.02] call BCT_waitUntil;
[_coverStarted, "move_to_cover should apply forceSpeed > 0"] call BCT_assertTrue;
[_unit] call bcombat_fnc_task_clear;
[getForcedSpeed _unit, -1, "task_clear after move_to_cover should restore forceSpeed -1"] call BCT_assertEqual;
[_unit checkAIFeature "AUTOTARGET", "task_clear after move_to_cover should restore AUTOTARGET"] call BCT_assertTrue;
[_unit checkAIFeature "TARGET", "task_clear after move_to_cover should restore TARGET"] call BCT_assertTrue;
[_unit checkAIFeature "MOVE", "task_clear after move_to_cover should restore MOVE"] call BCT_assertTrue;
[_unit checkAIFeature "FSM", "task_clear after move_to_cover should restore FSM"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_formleader" }, "task_clear after move_to_cover should clear bcombat_formleader"] call BCT_assertTrue;
[[_unit] call bcombat_fnc_has_task, "unit should have no task after move_to_cover clear"] call BCT_assertFalse;

// 6. Built-in task cleanup guarantees: throw_grenade and throw_smoke_grenade.
private _enemy = [east, [2400, 1970, 0]] call BCT_spawnUnit;
_enemy allowDamage false;
_enemy disableAI "ALL";
private _enemyInit = [_enemy, 8] call BCT_waitUnitInit;
[_enemyInit, "enemy fixture should initialize"] call BCT_assertTrue;

if !("HandGrenade" in magazines _unit) then {
	_unit addMagazine "HandGrenade";
};
if !("SmokeShell" in magazines _unit) then {
	_unit addMagazine "SmokeShell";
};

private _origWeapon = primaryWeapon _unit;
_unit selectWeapon _origWeapon;
_unit setDir 0;

private _grenadeSet = [_unit, "bcombat_fnc_task_throw", BCOMBAT_TASK_PRIO_THROW, [_enemy, "frag"]] call bcombat_fnc_task_set;
[_grenadeSet, "task_throw (frag) task_set should return true"] call BCT_assertTrue;
private _grenadeLocked = [{ !isNil { _unit getVariable "bcombat_throw_override" } }, 3, 0.02] call BCT_waitUntil;
[_grenadeLocked, "task_throw (frag) should set bcombat_throw_override"] call BCT_assertTrue;
private _fragOverride = _unit getVariable ["bcombat_throw_override", []];
[_fragOverride param [0, ""], "frag", "frag bcombat_throw_override type should be frag"] call BCT_assertEqual;
[(_fragOverride param [1, ""]) != "", "frag bcombat_throw_override should resolve a non-empty muzzle"] call BCT_assertTrue;
[_unit] call bcombat_fnc_task_clear;
[isNil { _unit getVariable "bcombat_throw_override" }, "task_clear should clear bcombat_throw_override after frag"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_rotating" }, "task_clear should clear bcombat_rotating"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_task_saved_weapon" }, "task_clear should clear bcombat_task_saved_weapon"] call BCT_assertTrue;
[getForcedSpeed _unit, -1, "task_clear after task_throw (frag) should restore forceSpeed -1"] call BCT_assertEqual;
[_unit checkAIFeature "AUTOTARGET", "task_clear after task_throw (frag) should restore AUTOTARGET"] call BCT_assertTrue;
[_unit checkAIFeature "TARGET", "task_clear after task_throw (frag) should restore TARGET"] call BCT_assertTrue;
[_unit checkAIFeature "FSM", "task_clear after task_throw (frag) should restore FSM"] call BCT_assertTrue;
private _weaponRestoredGrenade = [{ currentWeapon _unit == _origWeapon }, 2, 0.05] call BCT_waitUntil;
[_weaponRestoredGrenade, "task_clear after task_throw (frag) should restore original weapon"] call BCT_assertTrue;

_unit setDir 0;
private _smokeSet = [_unit, "bcombat_fnc_task_throw", BCOMBAT_TASK_PRIO_THROW, [_enemy, "smoke"]] call bcombat_fnc_task_set;
[_smokeSet, "task_throw (smoke) task_set should return true"] call BCT_assertTrue;
private _smokeLocked = [{ !isNil { _unit getVariable "bcombat_throw_override" } }, 3, 0.02] call BCT_waitUntil;
[_smokeLocked, "task_throw (smoke) should set bcombat_throw_override"] call BCT_assertTrue;
private _smokeOverride = _unit getVariable ["bcombat_throw_override", []];
[_smokeOverride param [0, ""], "smoke", "smoke bcombat_throw_override type should be smoke"] call BCT_assertEqual;
[(_smokeOverride param [1, ""]) != "", "smoke bcombat_throw_override should resolve a non-empty muzzle"] call BCT_assertTrue;
[_unit] call bcombat_fnc_task_clear;
[isNil { _unit getVariable "bcombat_throw_override" }, "task_clear should clear bcombat_throw_override after smoke"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_rotating" }, "task_clear after smoke should clear bcombat_rotating"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_task_saved_weapon" }, "task_clear after smoke should clear bcombat_task_saved_weapon"] call BCT_assertTrue;
[getForcedSpeed _unit, -1, "task_clear after task_throw (smoke) should restore forceSpeed -1"] call BCT_assertEqual;
private _weaponRestoredSmoke = [{ currentWeapon _unit == _origWeapon }, 2, 0.05] call BCT_waitUntil;
[_weaponRestoredSmoke, "task_clear after task_throw (smoke) should restore original weapon"] call BCT_assertTrue;

// 7. Throw cooldown must not be burned when task_set rejects dispatch.
private _savedSmokeDist = bcombat_smoke_grenades_distance;
bcombat_smoke_grenades_distance = [5, 100, 2];
[_unit, "BCT_fnc_dummy_task", 100, []] call bcombat_fnc_task_set;
private _smokeRejected = [_unit, _enemy] call bcombat_fnc_handle_smoke_grenade;
[_smokeRejected, "handle_smoke_grenade should return false when priority 100 task is already active"] call BCT_assertFalse;
[isNil { _unit getVariable "bcombat_smoke_grenade_time" }, "rejected smoke throw must not burn unit cooldown"] call BCT_assertTrue;
[isNil { (group _unit) getVariable "bcombat_smoke_grenade_time" }, "rejected smoke throw must not burn group cooldown"] call BCT_assertTrue;
bcombat_smoke_grenades_distance = _savedSmokeDist;
[_unit] call bcombat_fnc_task_clear;

// 8. task_fire precondition guard must not leave AUTOTARGET disabled on invalid args.
private _fireInvalidSet = [_unit, "bcombat_fnc_task_fire", BCOMBAT_TASK_PRIO_FIRE_NORMAL, [objNull, 1]] call bcombat_fnc_task_set;
[_fireInvalidSet, "task_fire dispatch with objNull should return true from task_set"] call BCT_assertTrue;
private _fireExited = [{ !([_unit] call bcombat_fnc_has_task) }, 3, 0.02] call BCT_waitUntil;
[_fireExited, "task_fire with objNull enemy should exit and self-clear"] call BCT_assertTrue;
[_unit checkAIFeature "AUTOTARGET", "task_fire precondition exit must leave AUTOTARGET enabled"] call BCT_assertTrue;

// 9. Stop / task coordination and zombie stop detection.
[_unit, 10, 20, 5, 50] call bcombat_fnc_stop;
[[_unit] call bcombat_fnc_is_stopped, "unit should be stopped after bcombat_fnc_stop"] call BCT_assertTrue;
[getForcedSpeed _unit, 0, "bcombat_fnc_stop should set forceSpeed 0"] call BCT_assertEqual;

[_unit] call bcombat_fnc_stop_clear;
[[_unit] call bcombat_fnc_is_stopped, "unit should not be stopped after bcombat_fnc_stop_clear"] call BCT_assertFalse;
[isNil { _unit getVariable "bcombat_stop_handle" }, "bcombat_fnc_stop_clear should clear bcombat_stop_handle"] call BCT_assertTrue;
[getForcedSpeed _unit, -1, "bcombat_fnc_stop_clear should restore forceSpeed -1"] call BCT_assertEqual;

_unit forceSpeed 2;
[_unit, 0.25, 0.75, 5, 50] call bcombat_fnc_stop;
private _stopExpired = [{ !([_unit] call bcombat_fnc_is_stopped) }, 3, 0.05] call BCT_waitUntil;
[_stopExpired, "stop should clear itself at its deadline"] call BCT_assertTrue;
[getForcedSpeed _unit, 2, "expired stop should restore the mission's previous speed cap"] call BCT_assertEqual;
[_unit] call bcombat_fnc_stop_clear;
_unit forceSpeed -1;

// Starting move_to_cover while stopped (and with no prior task) must clear the lingering stop.
[_unit, 10, 20, 5, 50] call bcombat_fnc_stop;
[[_unit] call bcombat_fnc_is_stopped, "unit should be stopped before move_to_cover"] call BCT_assertTrue;
[_unit, "bcombat_fnc_task_move_to_cover", BCOMBAT_TASK_PRIO_COVER, [[[2445, 2000, 0], objNull, 2]]] call bcombat_fnc_task_set;
private _stopClearedByCover = [{ !([_unit] call bcombat_fnc_is_stopped) }, 3, 0.02] call BCT_waitUntil;
[_stopClearedByCover, "move_to_cover should clear lingering bcombat_fnc_stop"] call BCT_assertTrue;
[_unit] call bcombat_fnc_task_clear;
[getForcedSpeed _unit, -1, "task_clear should leave forceSpeed -1 after stop+cover preemption"] call BCT_assertEqual;

// Completed stop handle should not be reported as stopped.
private _doneStopHandle = [] spawn {};
[{ scriptDone _doneStopHandle }, 2, 0.02] call BCT_waitUntil;
_unit setVariable ["bcombat_stop_handle", _doneStopHandle];
[[_unit] call bcombat_fnc_is_stopped, "is_stopped should return false for scriptDone stop handle"] call BCT_assertFalse;
_unit setVariable ["bcombat_stop_handle", nil];

// 10. R11: Cached weapon queries, dynamic optic/suppressor/throwable resolution, and HMD NVG detection.
private _origOptic = (_unit weaponAccessories (primaryWeapon _unit)) param [2, ""];
if (_origOptic != "") then { _unit removePrimaryWeaponItem _origOptic; };
private _range1 = [_unit] call bcombat_fnc_weapon_max_range;
private _range2 = [_unit] call bcombat_weapon_max_range;
[_range1, _range2, "bcombat_fnc_weapon_max_range and legacy bcombat_weapon_max_range alias should match"] call BCT_assertEqual;
[_range1 >= 50 && { _range1 <= 1500 }, format ["iron-sight weapon max range should be realistic (got %1)", _range1]] call BCT_assertTrue;
[(primaryWeapon _unit) in bcombat_cache_weapon_range, "primaryWeapon should be cached in bcombat_cache_weapon_range"] call BCT_assertTrue;

// Dynamic optic-aware range scaling: tier-1 (optic_Hamr) and tier-2 (optic_DMS) should extend range over iron sights.
_unit addPrimaryWeaponItem "optic_Hamr";
private _rangeOptic1 = [_unit] call bcombat_fnc_weapon_max_range;
[_rangeOptic1 > _range1, format ["tier-1 optic_Hamr range (%1) should exceed iron-sight range (%2)", _rangeOptic1, _range1]] call BCT_assertTrue;
["optic_Hamr" in bcombat_cache_optic_type, "optic_Hamr should be cached in bcombat_cache_optic_type"] call BCT_assertTrue;

_unit addPrimaryWeaponItem "optic_DMS";
private _rangeOptic2 = [_unit] call bcombat_fnc_weapon_max_range;
[_rangeOptic2 >= _rangeOptic1, format ["tier-2 optic_DMS range (%1) should be >= tier-1 range (%2)", _rangeOptic2, _rangeOptic1]] call BCT_assertTrue;
["optic_DMS" in bcombat_cache_optic_type, "optic_DMS should be cached in bcombat_cache_optic_type"] call BCT_assertTrue;

_unit removePrimaryWeaponItem "optic_DMS";
if (_origOptic != "") then { _unit addPrimaryWeaponItem _origOptic; };

[["LMG_Mk200_F"] call bcombat_fnc_is_mgun, "LMG_Mk200_F should be detected as MG"] call BCT_assertTrue;
[["arifle_MX_SW_F"] call bcombat_fnc_is_mgun, "arifle_MX_SW_F should be detected as MG via BIS_fnc_itemType"] call BCT_assertTrue;
[[primaryWeapon _unit] call bcombat_fnc_is_mgun, "standard rifle should not be detected as MG"] call BCT_assertFalse;
["LMG_Mk200_F" in bcombat_cache_mgun && { (primaryWeapon _unit) in bcombat_cache_mgun }, "checked weapons should be cached in bcombat_cache_mgun"] call BCT_assertTrue;

// Dynamic suppressor detection via weaponAccessories + soundTypeIndex/audibleFire (prefer Apex suppressor outside 2013 list).
[[_unit, primaryWeapon _unit] call bcombat_fnc_weapon_is_silenced, "unsuppressed rifle should report false"] call BCT_assertFalse;
private _supClass = if (isClass (configFile >> "CfgWeapons" >> "muzzle_snds_H_khk_F")) then { "muzzle_snds_H_khk_F" } else { "muzzle_snds_H" };
_unit addPrimaryWeaponItem _supClass;
[[_unit, primaryWeapon _unit] call bcombat_fnc_weapon_is_silenced, format ["suppressed rifle (%1) should report true", _supClass]] call BCT_assertTrue;
[_supClass in bcombat_cache_silencer, format ["%1 should be cached in bcombat_cache_silencer", _supClass]] call BCT_assertTrue;
_unit removePrimaryWeaponItem _supClass;
[[_unit, primaryWeapon _unit] call bcombat_fnc_weapon_is_silenced, "rifle should report false after removing suppressor"] call BCT_assertFalse;

// Dynamic throwable muzzle resolution (MiniGrenade, SmokeShellRed, Chemlight exclusion).
{ _unit removeMagazines _x; } forEach ["HandGrenade", "MiniGrenade", "SmokeShell", "SmokeShellRed", "SmokeShellGreen", "Chemlight_green"];
_unit addMagazine "MiniGrenade";
[[_unit, "frag"] call bcombat_fnc_find_throwable_muzzle, "MiniGrenadeMuzzle", "MiniGrenade should resolve MiniGrenadeMuzzle"] call BCT_assertEqual;
[[_unit, "smoke"] call bcombat_fnc_find_throwable_muzzle, "", "unit without smokes should resolve empty smoke muzzle"] call BCT_assertEqual;

_unit addMagazine "SmokeShellRed";
[[_unit, "smoke"] call bcombat_fnc_find_throwable_muzzle, "SmokeShellRedMuzzle", "SmokeShellRed should resolve SmokeShellRedMuzzle"] call BCT_assertEqual;

_unit removeMagazines "MiniGrenade";
_unit removeMagazines "SmokeShellRed";
_unit addMagazine "Chemlight_green";
[[_unit, "frag"] call bcombat_fnc_find_throwable_muzzle, "", "Chemlight must not be classified as frag"] call BCT_assertEqual;
[[_unit, "smoke"] call bcombat_fnc_find_throwable_muzzle, "", "Chemlight must not be classified as smoke"] call BCT_assertEqual;

// HMD NVG detection in bcombat_fnc_visibility_multiplier.
if (hmd _unit != "") then { _unit unlinkItem (hmd _unit); };
[hmd _unit == "", "hmd should be empty after unlinkItem"] call BCT_assertTrue;
private _visNoHmd = _unit call bcombat_fnc_visibility_multiplier;
[_visNoHmd >= 0.1 && { _visNoHmd <= 1 }, format ["visibility_multiplier without HMD should be in [0.1, 1] (got %1)", _visNoHmd]] call BCT_assertTrue;

private _nvgClass = if (isClass (configFile >> "CfgWeapons" >> "NVGoggles_tna_F")) then { "NVGoggles_tna_F" } else { "NVGoggles" };
_unit linkItem _nvgClass;
[hmd _unit != "", format ["hmd should be non-empty after linking %1", _nvgClass]] call BCT_assertTrue;
private _visWithHmd = _unit call bcombat_fnc_visibility_multiplier;
[_visWithHmd >= 0.1 && { _visWithHmd <= 1 }, format ["visibility_multiplier with HMD should be in [0.1, 1] (got %1)", _visWithHmd]] call BCT_assertTrue;

// 11. Behavioral test: optic-aware maxRange gates danger.fsm open-fire dispatch across iron sights / tier-1 / tier-2 optics.
diag_log format ["[BCOMBAT_TEST] INFO test_tasks optic_ranges iron=%1 hamr=%2 dms=%3", _range1, _rangeOptic1, _rangeOptic2];

private _savedDangerMaxDist = bcombat_danger_max_distance;
private _savedDegradeDist = bcombat_degradation_distance;
bcombat_danger_max_distance = -1;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;

[_unit] call bcombat_fnc_task_clear;
_unit allowFleeing 0;
_unit disableAI "MOVE";
_unit disableAI "AUTOTARGET";
_unit disableAI "AUTOCOMBAT";
_unit setUnitPos "UP";
(group _unit) setCombatMode "RED";
_unit selectWeapon (primaryWeapon _unit);
_unit setVariable ["bcombat_suppression_level", 0];

private _curOptic = (_unit weaponAccessories (primaryWeapon _unit)) param [2, ""];
if (_curOptic != "") then { _unit removePrimaryWeaponItem _curOptic; };

private _mid01 = (_range1 + _rangeOptic1) / 2;
private _unitPos = getPosATL _unit;
_enemy setPosATL [_unitPos select 0, (_unitPos select 1) + _mid01, 0];
_enemy setUnitPos "UP";
_unit setDir 0;
_unit doWatch _enemy;
_unit reveal [_enemy, 4];

[[_unit, _enemy] call bcombat_fnc_is_visible, format ["behavioral maxRange target at %1m should be visible", _mid01]] call BCT_assertTrue;
private _knOk01 = [{ [_unit, _enemy] call bcombat_fnc_knprec < 2 }, 2, 0.05] call BCT_waitUntil;
[_knOk01, format ["behavioral maxRange target at %1m should have knprec < 2", _mid01]] call BCT_assertTrue;

// Tier 0 (iron sights): _mid01 > _range1 -> danger_handle_queue must NOT dispatch task_fire.
[_unit] call bcombat_fnc_task_clear;
_unit setVariable ["bcombat_suppression_level", 0];
[_unit, [[8, getPosATL _enemy, time + 5, _enemy]]] call bcombat_fnc_danger_handle_queue;
[[_unit] call bcombat_fnc_task_get_name, "", format ["iron-sight soldier should hold fire at %1m (maxRange=%2m)", _mid01, _range1]] call BCT_assertEqual;

// Tier 1 (optic_Hamr): _mid01 < _rangeOptic1 -> danger_handle_queue MUST dispatch task_fire.
_unit addPrimaryWeaponItem "optic_Hamr";
[_unit] call bcombat_fnc_task_clear;
_unit setVariable ["bcombat_suppression_level", 0];
[_unit, [[8, getPosATL _enemy, time + 5, _enemy]]] call bcombat_fnc_danger_handle_queue;
[[_unit] call bcombat_fnc_task_get_name, "bcombat_fnc_task_fire", format ["optic_Hamr soldier should open fire at %1m (maxRange=%2m)", _mid01, _rangeOptic1]] call BCT_assertEqual;
[_unit] call bcombat_fnc_task_clear;

// Tier 2 (optic_DMS): if range extends further beyond optic_Hamr, verify tier-1 holds fire while tier-2 opens fire.
if (_rangeOptic2 > (_rangeOptic1 + 20)) then {
	private _mid12 = (_rangeOptic1 + _rangeOptic2) / 2;
	_unit disableAI "MOVE";
	_unit disableAI "AUTOTARGET";
	_unit disableAI "AUTOCOMBAT";
	_unit forgetTarget _enemy;
	_enemy setPosATL [_unitPos select 0, (_unitPos select 1) + _mid12, 0];
	_unit setDir 0;
	_unit doWatch _enemy;
	_unit reveal [_enemy, 4];

	private _knOk12 = [{ [_unit, _enemy] call bcombat_fnc_knprec < 2 }, 2, 0.05] call BCT_waitUntil;
	[_knOk12, format ["behavioral maxRange target at %1m should have knprec < 2 (got %2)", _mid12, [_unit, _enemy] call bcombat_fnc_knprec]] call BCT_assertTrue;
	[[_unit, _enemy] call bcombat_fnc_is_visible, format ["behavioral maxRange target at %1m should be visible", _mid12]] call BCT_assertTrue;

	_unit setVariable ["bcombat_suppression_level", 0];
	[_unit, [[8, getPosATL _enemy, time + 5, _enemy]]] call bcombat_fnc_danger_handle_queue;
	[[_unit] call bcombat_fnc_task_get_name, "", format ["optic_Hamr soldier should hold fire at %1m (maxRange=%2m)", _mid12, _rangeOptic1]] call BCT_assertEqual;

	_unit addPrimaryWeaponItem "optic_DMS";
	[_unit] call bcombat_fnc_task_clear;
	_unit disableAI "MOVE";
	_unit disableAI "AUTOTARGET";
	_unit disableAI "AUTOCOMBAT";
	_unit setVariable ["bcombat_suppression_level", 0];
	[_unit, [[8, getPosATL _enemy, time + 5, _enemy]]] call bcombat_fnc_danger_handle_queue;
	[[_unit] call bcombat_fnc_task_get_name, "bcombat_fnc_task_fire", format ["optic_DMS soldier should open fire at %1m (maxRange=%2m)", _mid12, _rangeOptic2]] call BCT_assertEqual;
	[_unit] call bcombat_fnc_task_clear;
};

bcombat_danger_max_distance = _savedDangerMaxDist;
bcombat_degradation_distance = _savedDegradeDist;
bcombat_player_positions_until = -1;

bcombat_task_registry deleteAt "BCT_fnc_dummy_task";
bcombat_task_registry deleteAt "BCT_fnc_zombie_task";
BCT_fnc_dummy_task = nil;
BCT_fnc_dummy_cleanup = nil;
BCT_fnc_zombie_task = nil;
BCT_test_cleanup_count = nil;

[[_unit, _enemy]] call BCT_cleanup;
