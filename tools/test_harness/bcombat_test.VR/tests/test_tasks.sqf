// Baseline contract test: task dispatch, priority gating, preemption, and cleanup.

BCT_fnc_dummy_task = {
	params ["_unit", "_task", "_priority", "_args"];
	sleep 30;
};

private _unit = [west, [2400, 2000, 0]] call BCT_spawnUnit;
private _initialized = [_unit, 8] call BCT_waitUnitInit;

[_initialized, "unit should initialize before task tests"] call BCT_assertTrue;
[[_unit] call bcombat_fnc_has_task, "fresh unit should have no active task"] call BCT_assertFalse;
[[_unit, 5] call bcombat_fnc_task_check_priority, "idle unit should allow priority 5 task"] call BCT_assertTrue;

// Set priority 5 task.
[_unit, "BCT_fnc_dummy_task", 5, ["arg1"]] call bcombat_fnc_task_set;
[[_unit] call bcombat_fnc_has_task, "unit should report active task after bcombat_fnc_task_set"] call BCT_assertTrue;

// Lower and equal priorities must be rejected; higher priority must be allowed.
[[_unit, 3] call bcombat_fnc_task_check_priority, "lower priority 3 should be blocked by priority 5"] call BCT_assertFalse;
[[_unit, 5] call bcombat_fnc_task_check_priority, "equal priority 5 should be blocked by priority 5"] call BCT_assertFalse;
[[_unit, 10] call bcombat_fnc_task_check_priority, "higher priority 10 should preempt priority 5"] call BCT_assertTrue;

// Preempt with priority 10 task.
[_unit, "BCT_fnc_dummy_task", 10, ["arg2"]] call bcombat_fnc_task_set;
private _taskData = _unit getVariable "bcombat_task";
[!isNil "_taskData", "bcombat_task variable should be set after preemption"] call BCT_assertTrue;
if (!isNil "_taskData") then {
	[_taskData select 1, "BCT_fnc_dummy_task", "task name should match dispatched function"] call BCT_assertEqual;
	[_taskData select 2, 10, "task priority should update to 10 after preemption"] call BCT_assertEqual;
};

// Clear task and confirm cleanup.
[_unit] call bcombat_fnc_task_clear;
[[_unit] call bcombat_fnc_has_task, "unit should report no active task after bcombat_fnc_task_clear"] call BCT_assertFalse;
[isNil { _unit getVariable "bcombat_task" }, "bcombat_task variable should be nil after clear"] call BCT_assertTrue;

BCT_fnc_dummy_task = nil;
[[_unit]] call BCT_cleanup;
