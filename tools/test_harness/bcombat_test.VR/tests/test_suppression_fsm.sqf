// Baseline & R3 contract test: suppression FSM trigger, elevation, recovery tick,
// composed spotDistance consistency, and exit-safe baseline restoration across
// captive, vehicle mount, and bcombat_enable = false exits.

private _unit = [west, [2300, 2000, 0]] call BCT_spawnUnit;
private _initialized = [_unit, 8] call BCT_waitUnitInit;

[_initialized, "unit should initialize before triggering suppression FSM"] call BCT_assertTrue;
[_unit getVariable ["bcombat_suppression_level", 0], 0, "fresh unit should start at suppression level 0"] call BCT_assertEqual;

private _baseAc = _unit getVariable "bcombat_skill_ac";
private _baseSd = _unit getVariable "bcombat_skill_sd";
private _baseCourage = _unit skill "courage";
private _vis = _unit call bcombat_fnc_visibility_multiplier;
private _expectedBaseSd = _baseSd * _vis;

// Mission-configured allowFleeing must not be overridden by bCombat (R7).
_unit allowFleeing 0.5;
[isNil { _unit getVariable "bcombat_skill_cr" }, "bcombat_skill_cr should no longer be written"] call BCT_assertTrue;

private _fsm = [_unit, 1, 40, time + 1, time + 3, time + 6, objNull] call bcombat_fnc_fsm_trigger;

[!isNil "_fsm", "bcombat_fnc_fsm_trigger should return an FSM handle"] call BCT_assertTrue;
if (!isNil "_fsm") then {
	[!completedFSM _fsm, "newly triggered suppression.fsm should be active"] call BCT_assertTrue;
	[_unit getVariable ["bcombat_fsm", -1], _fsm, "bcombat_fsm variable should match returned handle"] call BCT_assertEqual;
};

private _initialLevel = _unit getVariable ["bcombat_suppression_level", 0];
[_initialLevel == 40, format ["suppression level should elevate to 40 (got %1)", _initialLevel]] call BCT_assertTrue;

// Wait for suppression.fsm to apply skills, then confirm spotDistance matches composed formula (no oscillation)
// and that suppression does NOT lower skill "courage" (R7).
private _skillsApplied = [{ (_unit skill "aimingAccuracy") < _baseAc }, 3, 0.05] call BCT_waitUntil;
[_skillsApplied, "suppression.fsm should lower aimingAccuracy under suppression"] call BCT_assertTrue;
[_unit skill "courage", _baseCourage, 0.001, "suppression should leave skill courage untouched"] call BCT_assertNear;

private _curLevel = _unit getVariable ["bcombat_suppression_level", 0];
private _sdAfterFsm = _unit skill "spotDistance";
[_unit, _curLevel] call bcombat_fnc_suppression_apply_skills;
[_unit skill "spotDistance", _sdAfterFsm, 0.005, "spotDistance should be consistent between suppression tick and apply_skills"] call BCT_assertNear;

// Wait for suppression.fsm 1 Hz recovery tick to lower suppression level.
private _recovered = [{ (_unit getVariable ["bcombat_suppression_level", 40]) < 40 }, 6, 0.2] call BCT_waitUntil;
[_recovered, "suppression.fsm should actively recover suppression level over time"] call BCT_assertTrue;

// --- Early exit 1: setCaptive true ---
_fsm = [_unit, 1, 80, time + 20, time + 25, time + 30, objNull] call bcombat_fnc_fsm_trigger;
private _suppressed1 = [{ (_unit skill "aimingAccuracy") < (_baseAc - 0.05) }, 3, 0.05] call BCT_waitUntil;
[_suppressed1, "unit should become heavily suppressed before captive exit test"] call BCT_assertTrue;

_unit setCaptive true;
private _captiveEnded = [{ completedFSM _fsm }, 4, 0.05] call BCT_waitUntil;
[_captiveEnded, "suppression.fsm should exit promptly when unit becomes captive"] call BCT_assertTrue;
[_unit getVariable ["bcombat_suppression_level", -1], 0, "captive exit should reset bcombat_suppression_level to 0"] call BCT_assertEqual;
[_unit skill "aimingAccuracy", _baseAc, 0.005, "captive exit should restore baseline aimingAccuracy"] call BCT_assertNear;
[_unit skill "spotDistance", _expectedBaseSd, 0.005, "captive exit should restore baseline spotDistance"] call BCT_assertNear;

private _captiveTrigger = [_unit, 1, 50, time + 5, time + 8, time + 10, objNull] call bcombat_fnc_fsm_trigger;
[isNil "_captiveTrigger", "bcombat_fnc_fsm_trigger should not start FSM on captive unit"] call BCT_assertTrue;
_unit setCaptive false;

// --- Early exit 2: vehicle mount ---
private _veh = createVehicle ["C_Offroad_01_F", [2315, 2000, 0], [], 0, "NONE"];
_fsm = [_unit, 1, 80, time + 20, time + 25, time + 30, objNull] call bcombat_fnc_fsm_trigger;
private _suppressed2 = [{ (_unit skill "aimingAccuracy") < (_baseAc - 0.05) }, 3, 0.05] call BCT_waitUntil;
[_suppressed2, "unit should become heavily suppressed before vehicle mount exit test"] call BCT_assertTrue;

_unit moveInCargo _veh;
private _vehEnded = [{ completedFSM _fsm }, 4, 0.05] call BCT_waitUntil;
[_vehEnded, "suppression.fsm should exit promptly on vehicle mount"] call BCT_assertTrue;
[_unit getVariable ["bcombat_suppression_level", -1], 0, "vehicle mount exit should reset bcombat_suppression_level to 0"] call BCT_assertEqual;
[_unit skill "aimingAccuracy", _baseAc, 0.005, "vehicle mount exit should restore baseline aimingAccuracy"] call BCT_assertNear;
[_unit skill "spotDistance", _expectedBaseSd, 0.005, "vehicle mount exit should restore baseline spotDistance"] call BCT_assertNear;

moveOut _unit;
_unit setPosATL [2300, 2000, 0];

// --- Early exit 3: bcombat_enable = false ---
_fsm = [_unit, 1, 80, time + 20, time + 25, time + 30, objNull] call bcombat_fnc_fsm_trigger;
private _suppressed3 = [{ (_unit skill "aimingAccuracy") < (_baseAc - 0.05) }, 3, 0.05] call BCT_waitUntil;
[_suppressed3, "unit should become heavily suppressed before bcombat_enable=false exit test"] call BCT_assertTrue;

bcombat_enable = false;
private _disableEnded = [{ completedFSM _fsm }, 4, 0.05] call BCT_waitUntil;
[_disableEnded, "suppression.fsm should exit promptly when bcombat_enable becomes false"] call BCT_assertTrue;
[_unit getVariable ["bcombat_suppression_level", -1], 0, "bcombat_enable=false exit should reset bcombat_suppression_level to 0"] call BCT_assertEqual;
[_unit skill "aimingAccuracy", _baseAc, 0.005, "bcombat_enable=false exit should restore baseline aimingAccuracy"] call BCT_assertNear;
[_unit skill "spotDistance", _expectedBaseSd, 0.005, "bcombat_enable=false exit should restore baseline spotDistance"] call BCT_assertNear;
bcombat_enable = true;

deleteVehicle _veh;
[[_unit]] call BCT_cleanup;
