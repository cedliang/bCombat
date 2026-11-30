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

// A new alert after an early exit should expire on its own deadline.
_fsm = [_unit, 10, 0, 0, 0, time + 0.25, objNull] call bcombat_fnc_fsm_trigger;
private _shortAlertEnded = [{ completedFSM _fsm }, 1.5, 0.05] call BCT_waitUntil;
[_shortAlertEnded, "new alert should not inherit suppression deadlines from the previous FSM"] call BCT_assertTrue;
if (!_shortAlertEnded) then {
	_unit setCaptive true;
	[{ completedFSM _fsm }, 4, 0.05] call BCT_waitUntil;
	_unit setCaptive false;
};

// --- R10: Deterministic multi-event accumulation & event priority preservation ---
_unit allowFleeing 0;
private _enemy = [east, [2340, 2000, 0]] call BCT_spawnUnit;
removeAllWeapons _enemy;
_enemy disableAI "TARGET";
_enemy disableAI "AUTOTARGET";
_enemy disableAI "AUTOCOMBAT";
(group _enemy) setCombatMode "BLUE";
private _enemyInit = [_enemy, 8] call BCT_waitUnitInit;
[_enemyInit, "dummy enemy unit should initialize for R10 suppression tests"] call BCT_assertTrue;

// 1. Multi-event accumulation: smaller second penalty arriving before FSM clears penalty must still accumulate.
private _accumLevel = -1;
isNil {
	_unit setVariable ["bcombat_suppression_level", 0];
	_unit setVariable ["bcombat_suppression_penalty", 0];
	_unit setVariable ["bcombat_suppression_event", 0];
	_unit setVariable ["bcombat_suppression_enemy", objNull];

	[_unit, 1, 30, time + 1, time + 3, time + 10, _enemy] call bcombat_fnc_fsm_trigger;
	_fsm = [_unit, 1, 20, time + 1, time + 3, time + 10, _enemy] call bcombat_fnc_fsm_trigger;
	_accumLevel = _unit getVariable ["bcombat_suppression_level", -1];
};
private _expectedAccum = ceil (30 + (100 - 30) * 20 / 100);
[_accumLevel, _expectedAccum, "smaller second suppression penalty should accumulate deterministically"] call BCT_assertEqual;

// 2. Event priority: lower-priority event 9 (danger queue) must not clobber pending event 1 (bullet) or its enemy,
// while still accumulating its penalty.
private _prioEvent = -1;
private _prioEnemy = objNull;
private _prioLevel = -1;
isNil {
	_unit setVariable ["bcombat_suppression_level", 0];
	_unit setVariable ["bcombat_suppression_penalty", 0];
	_unit setVariable ["bcombat_suppression_event", 0];
	_unit setVariable ["bcombat_suppression_enemy", objNull];

	[_unit, 1, 20, time + 1, time + 3, time + 10, _enemy] call bcombat_fnc_fsm_trigger;
	_fsm = [_unit, 9, 10, time + 1, time + 3, time + 10, objNull] call bcombat_fnc_fsm_trigger;
	_prioEvent = _unit getVariable ["bcombat_suppression_event", -1];
	_prioEnemy = _unit getVariable ["bcombat_suppression_enemy", objNull];
	_prioLevel = _unit getVariable ["bcombat_suppression_level", -1];
};
private _expectedPrioLevel = ceil (20 + (100 - 20) * 10 / 100);
[_prioEvent, 1, "lower-priority event 9 should not clobber pending bullet event 1"] call BCT_assertEqual;
[_prioEnemy, _enemy, "lower-priority event 9 should not clobber pending bullet enemy"] call BCT_assertEqual;
[_prioLevel, _expectedPrioLevel, "lower-priority event 9 should still accumulate suppression penalty"] call BCT_assertEqual;

// 3. Idle cooldown stability: once level decays to 0 while time < timeout_max,
// suppression.fsm should sit in IDLE without invoking recover or is_visible_head raycasts.
isNil {
	_unit setVariable ["bcombat_suppression_level", 0];
	_unit setVariable ["bcombat_suppression_penalty", 0];
	_unit setVariable ["bcombat_suppression_event", 0];
	_unit setVariable ["bcombat_suppression_enemy", objNull];
	_fsm = [_unit, 1, 5, time + 1, time + 2, time + 12, _enemy] call bcombat_fnc_fsm_trigger;
};

private _decayedToZero = [{ (_unit getVariable ["bcombat_suppression_level", 1]) == 0 }, 8, 0.1] call BCT_waitUntil;
[_decayedToZero, "small suppression penalty should decay to 0 before idle cooldown check"] call BCT_assertTrue;

// Allow MAIN -> IDLE transition.
sleep 0.25;

BCT_sf_origRecover = bcombat_fnc_suppression_recover;
BCT_sf_origVisHead = bcombat_fnc_is_visible_head;
BCT_sf_recoverCalls = 0;
BCT_sf_visCalls = 0;
BCT_sf_unit = _unit;

bcombat_fnc_suppression_recover = {
	params [["_u", objNull]];
	if (_u == BCT_sf_unit) then {
		BCT_sf_recoverCalls = BCT_sf_recoverCalls + 1;
	};
	_this call BCT_sf_origRecover
};
bcombat_fnc_is_visible_head = {
	params [["_u", objNull]];
	if (_u == BCT_sf_unit) then {
		BCT_sf_visCalls = BCT_sf_visCalls + 1;
	};
	_this call BCT_sf_origVisHead
};

sleep 2.5;

bcombat_fnc_suppression_recover = BCT_sf_origRecover;
bcombat_fnc_is_visible_head = BCT_sf_origVisHead;

[!completedFSM _fsm, "suppression.fsm should stay active in IDLE while time < timeout_max"] call BCT_assertTrue;
[BCT_sf_recoverCalls, 0, "IDLE cooldown should not invoke bcombat_fnc_suppression_recover"] call BCT_assertEqual;
[BCT_sf_visCalls, 0, "IDLE cooldown should not invoke bcombat_fnc_is_visible_head raycasts"] call BCT_assertEqual;

BCT_sf_origRecover = nil;
BCT_sf_origVisHead = nil;
BCT_sf_recoverCalls = nil;
BCT_sf_visCalls = nil;
BCT_sf_unit = nil;

// 4. Unit-level helper checks: bcombat_fnc_is_command_busy and bcombat_fnc_calc_bullet_penalty.
[!([objNull] call bcombat_fnc_is_command_busy), "bcombat_fnc_is_command_busy should return false for objNull"] call BCT_assertTrue;
[!([_enemy] call bcombat_fnc_is_command_busy), format ["idle pacified unit should not be command-busy (cmd=%1)", currentCommand _enemy]] call BCT_assertTrue;

private _penHidden = [_unit, _enemy, false, 50, 0, 0] call bcombat_fnc_calc_bullet_penalty;
private _penVisible = [_unit, _enemy, true, 50, 45, 0] call bcombat_fnc_calc_bullet_penalty;
[_penHidden, 1, "non-visible bullet penalty should clamp to minimum 1"] call BCT_assertEqual;
[_penVisible > 1 && { _penVisible <= 100 }, format ["visible bullet penalty should be in (1, 100] (got %1)", _penVisible]] call BCT_assertTrue;

// --- R14: bcombat_fnc_suppress (per-unit combatMode + safe doTarget + suppressFor) ---
unassignVehicle _unit;
deleteVehicle _veh;

private _supGrp = createGroup [west, true];
private _supLeader = _supGrp createUnit ["B_Soldier_F", [2300, 1995, 0], [], 0, "NONE"];
private _supUnit = _supGrp createUnit ["B_Soldier_F", [2300, 2000, 0], [], 0, "NONE"];
_supLeader allowDamage false;
_supLeader disableAI "ALL";
_supUnit allowDamage false;
_supUnit disableAI "MOVE";
_supUnit disableAI "AUTOTARGET";
_supUnit disableAI "AUTOCOMBAT";
_supUnit setDir 180; // facing away from _enemy so danger.fsm / visual cone cannot auto-target

_enemy allowDamage false;
_enemy setPosATL [2300, 2060, 0];

private _supInit = [_supUnit, 8] call BCT_waitUnitInit;
[_supInit, "suppress test subordinate should initialize"] call BCT_assertTrue;

_supUnit setCombatMode "BLUE";
_supUnit reveal [_enemy, 4];
sleep 0.1;

[combatMode _supUnit, "BLUE", "suppress test unit should be BLUE"] call BCT_assertEqual;
[isNull (assignedTarget _supUnit), format ["subordinate should start with no assignedTarget (target=%1)", assignedTarget _supUnit]] call BCT_assertTrue;

// BLUE unit must NOT target/suppress.
[_supUnit, _enemy, 0.1] call bcombat_fnc_suppress;
sleep 0.15;
[isNull (assignedTarget _supUnit), format ["BLUE unit must not assign suppress target (target=%1)", assignedTarget _supUnit]] call BCT_assertTrue;

// objNull enemy must NOT suppress even in YELLOW.
_supUnit setCombatMode "YELLOW";
[_supUnit, objNull, 0.1] call bcombat_fnc_suppress;
sleep 0.15;
[isNull (assignedTarget _supUnit), format ["objNull enemy must not assign suppress target (target=%1)", assignedTarget _supUnit]] call BCT_assertTrue;

// Valid YELLOW unit + enemy assigns target when empty and preserves currentCommand (no SUPPRESS clobber).
[_supUnit, _enemy, 0.5] call bcombat_fnc_suppress;
private _supTargeted = [{ assignedTarget _supUnit == _enemy }, 2, 0.05] call BCT_waitUntil;
[_supTargeted, format ["bcombat_fnc_suppress should assign _enemy when assignedTarget is null (target=%1)", assignedTarget _supUnit]] call BCT_assertTrue;
[currentCommand _supUnit != "SUPPRESS", format ["suppressFor must not overwrite currentCommand with SUPPRESS (cmd=%1)", currentCommand _supUnit]] call BCT_assertTrue;

// Existing assignedTarget must not be hijacked by another enemy.
private _enemy2 = [east, [2310, 2060, 0]] call BCT_spawnUnit;
removeAllWeapons _enemy2;
_enemy2 disableAI "ALL";
_enemy2 allowDamage false;
[_enemy2, 8] call BCT_waitUnitInit;
_supUnit reveal [_enemy2, 4];
[_supUnit, _enemy2, 0.5] call bcombat_fnc_suppress;
sleep 0.15;
[assignedTarget _supUnit == _enemy, format ["bcombat_fnc_suppress must preserve existing assignedTarget (expected=%1 got=%2)", _enemy, assignedTarget _supUnit]] call BCT_assertTrue;

[[_unit, _enemy, _enemy2, _supUnit, _supLeader, _supGrp]] call BCT_cleanup;
