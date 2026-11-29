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
	"bcombat_fnc_task_throw_grenade",
	"bcombat_fnc_task_throw_smoke_grenade"
];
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

private _grenadeSet = [_unit, "bcombat_fnc_task_throw_grenade", BCOMBAT_TASK_PRIO_THROW, [_enemy]] call bcombat_fnc_task_set;
[_grenadeSet, "throw_grenade task_set should return true"] call BCT_assertTrue;
private _grenadeLocked = [{ !isNil { _unit getVariable "bcombat_grenade_lock" } }, 3, 0.02] call BCT_waitUntil;
[_grenadeLocked, "throw_grenade should set bcombat_grenade_lock"] call BCT_assertTrue;
[_unit] call bcombat_fnc_task_clear;
[isNil { _unit getVariable "bcombat_grenade_lock" }, "task_clear should clear bcombat_grenade_lock"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_grenade_distance" }, "task_clear should clear bcombat_grenade_distance"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_grenade_h" }, "task_clear should clear bcombat_grenade_h"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_rotating" }, "task_clear should clear bcombat_rotating"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_task_saved_weapon" }, "task_clear should clear bcombat_task_saved_weapon"] call BCT_assertTrue;
[getForcedSpeed _unit, -1, "task_clear after throw_grenade should restore forceSpeed -1"] call BCT_assertEqual;
[_unit checkAIFeature "AUTOTARGET", "task_clear after throw_grenade should restore AUTOTARGET"] call BCT_assertTrue;
[_unit checkAIFeature "TARGET", "task_clear after throw_grenade should restore TARGET"] call BCT_assertTrue;
[_unit checkAIFeature "FSM", "task_clear after throw_grenade should restore FSM"] call BCT_assertTrue;
private _weaponRestoredGrenade = [{ currentWeapon _unit == _origWeapon }, 2, 0.05] call BCT_waitUntil;
[_weaponRestoredGrenade, "task_clear after throw_grenade should restore original weapon"] call BCT_assertTrue;

_unit setDir 0;
private _smokeSet = [_unit, "bcombat_fnc_task_throw_smoke_grenade", BCOMBAT_TASK_PRIO_THROW, [_enemy]] call bcombat_fnc_task_set;
[_smokeSet, "throw_smoke_grenade task_set should return true"] call BCT_assertTrue;
private _smokeLocked = [{ !isNil { _unit getVariable "bcombat_smoke_grenade_lock" } }, 3, 0.02] call BCT_waitUntil;
[_smokeLocked, "throw_smoke_grenade should set bcombat_smoke_grenade_lock"] call BCT_assertTrue;
[_unit] call bcombat_fnc_task_clear;
[isNil { _unit getVariable "bcombat_smoke_grenade_lock" }, "task_clear should clear bcombat_smoke_grenade_lock"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_smoke_grenade_distance" }, "task_clear should clear bcombat_smoke_grenade_distance"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_rotating" }, "task_clear after smoke should clear bcombat_rotating"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_task_saved_weapon" }, "task_clear after smoke should clear bcombat_task_saved_weapon"] call BCT_assertTrue;
[getForcedSpeed _unit, -1, "task_clear after throw_smoke_grenade should restore forceSpeed -1"] call BCT_assertEqual;
private _weaponRestoredSmoke = [{ currentWeapon _unit == _origWeapon }, 2, 0.05] call BCT_waitUntil;
[_weaponRestoredSmoke, "task_clear after throw_smoke_grenade should restore original weapon"] call BCT_assertTrue;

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

bcombat_task_registry deleteAt "BCT_fnc_dummy_task";
bcombat_task_registry deleteAt "BCT_fnc_zombie_task";
BCT_fnc_dummy_task = nil;
BCT_fnc_dummy_cleanup = nil;
BCT_fnc_zombie_task = nil;
BCT_test_cleanup_count = nil;

[[_unit, _enemy]] call BCT_cleanup;
