// Baseline contract test: suppression FSM trigger, suppression elevation, and recovery tick.

private _unit = [west, [2300, 2000, 0]] call BCT_spawnUnit;
private _initialized = [_unit, 8] call BCT_waitUnitInit;

[_initialized, "unit should initialize before triggering suppression FSM"] call BCT_assertTrue;
[_unit getVariable ["bcombat_suppression_level", 0], 0, "fresh unit should start at suppression level 0"] call BCT_assertEqual;

private _fsm = [_unit, 1, 40, time + 1, time + 3, time + 6, objNull] call bcombat_fnc_fsm_trigger;

[!isNil "_fsm", "bcombat_fnc_fsm_trigger should return an FSM handle"] call BCT_assertTrue;
if (!isNil "_fsm") then {
	[!completedFSM _fsm, "newly triggered suppression.fsm should be active"] call BCT_assertTrue;
	[_unit getVariable ["bcombat_fsm", -1], _fsm, "bcombat_fsm variable should match returned handle"] call BCT_assertEqual;
};

private _initialLevel = _unit getVariable ["bcombat_suppression_level", 0];
[_initialLevel == 40, format ["suppression level should elevate to 40 (got %1)", _initialLevel]] call BCT_assertTrue;

// Wait for suppression.fsm 1 Hz recovery tick to lower suppression level.
private _recovered = [{ (_unit getVariable ["bcombat_suppression_level", 40]) < 40 }, 6, 0.2] call BCT_waitUntil;
[_recovered, "suppression.fsm should actively recover suppression level over time"] call BCT_assertTrue;

[[_unit]] call BCT_cleanup;
