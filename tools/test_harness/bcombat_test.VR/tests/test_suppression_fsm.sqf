// Contract test: pure-SQF suppression trigger, synchronous step, PFH recovery tick,
// composed spotDistance consistency, and exit-safe baseline restoration across
// captive, vehicle mount, and bcombat_enable = false exits.

[!(fileExists "\x\bcombat\addons\main\fsm\suppression.fsm"), "legacy suppression.fsm should be removed"] call BCT_assertTrue;

private _unit = [west, [2300, 2000, 0]] call BCT_spawnUnit;
// This soldier tests scripted suppression and recovery. Keep live fire and grenades out of the fixture.
(group _unit) setCombatMode "BLUE";
private _initialized = [_unit, 8] call BCT_waitUnitInit;

[_initialized, "unit should initialize before triggering suppression"] call BCT_assertTrue;
[_unit getVariable ["bcombat_suppression_level", 0], 0, "fresh unit should start at suppression level 0"] call BCT_assertEqual;
[[_unit] call bcombat_fnc_suppression_is_active, "fresh unit should not be suppression-active"] call BCT_assertFalse;

private _baseAc = _unit getVariable "bcombat_skill_ac";
private _baseSd = _unit getVariable "bcombat_skill_sd";
private _baseCourage = _unit skill "courage";
private _vis = _unit call bcombat_fnc_visibility_multiplier;
private _expectedBaseSd = _baseSd * _vis;
// Dedicated servers can publish the active flag before the next skill readback.
private _restored = {
	!([_unit] call bcombat_fnc_suppression_is_active)
		&& { abs ((_unit skill "aimingAccuracy") - _baseAc) < 0.005 }
		&& { abs ((_unit skill "spotDistance") - _expectedBaseSd) < 0.005 }
};

// Mission-configured allowFleeing must not be overridden by bCombat.
_unit allowFleeing 0.5;
[isNil { _unit getVariable "bcombat_skill_cr" }, "bcombat_skill_cr should no longer be written"] call BCT_assertTrue;

private _triggered = [_unit, 1, 40, time + 1, time + 3, time + 6, objNull] call bcombat_fnc_fsm_trigger;

[_triggered, "bcombat_fnc_fsm_trigger should return true"] call BCT_assertTrue;
[[_unit] call bcombat_fnc_suppression_is_active, "newly triggered unit should be active in pure-SQF suppression"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_fsm" }, "legacy bcombat_fsm handle should not be set"] call BCT_assertTrue;

private _initialLevel = _unit getVariable ["bcombat_suppression_level", 0];
[_initialLevel == 40, format ["suppression level should elevate to 40 (got %1)", _initialLevel]] call BCT_assertTrue;

// Skills should be applied synchronously on trigger without frame delay.
[(_unit skill "aimingAccuracy") < _baseAc, "bcombat_fnc_fsm_trigger should synchronously lower aimingAccuracy under suppression"] call BCT_assertTrue;
[_unit skill "courage", _baseCourage, 0.001, "suppression should leave skill courage untouched"] call BCT_assertNear;

private _curLevel = _unit getVariable ["bcombat_suppression_level", 0];
private _sdAfterStep = _unit skill "spotDistance";
[_unit, _curLevel] call bcombat_fnc_suppression_apply_skills;
[_unit skill "spotDistance", _sdAfterStep, 0.005, "spotDistance should be consistent between suppression step and apply_skills"] call BCT_assertNear;

// Wait for PFH 1 Hz recovery tick to lower suppression level.
private _recovered = [{ (_unit getVariable ["bcombat_suppression_level", 40]) < 40 }, 6, 0.2] call BCT_waitUntil;
[_recovered, "pure-SQF suppression PFH should actively recover suppression level over time"] call BCT_assertTrue;

// --- Early exit 1: setCaptive true ---
[_unit, 1, 80, time + 20, time + 25, time + 30, objNull] call bcombat_fnc_fsm_trigger;
[(_unit skill "aimingAccuracy") < (_baseAc - 0.05), "unit should become heavily suppressed before captive exit test"] call BCT_assertTrue;

_unit setCaptive true;
private _captiveEnded = [_restored, 4, 0.05] call BCT_waitUntil;
[_captiveEnded, "suppression should exit promptly when unit becomes captive"] call BCT_assertTrue;
[_unit getVariable ["bcombat_suppression_level", -1], 0, "captive exit should reset bcombat_suppression_level to 0"] call BCT_assertEqual;
[_unit skill "aimingAccuracy", _baseAc, 0.005, "captive exit should restore baseline aimingAccuracy"] call BCT_assertNear;
[_unit skill "spotDistance", _expectedBaseSd, 0.005, "captive exit should restore baseline spotDistance"] call BCT_assertNear;

private _captiveTrigger = [_unit, 1, 50, time + 5, time + 8, time + 10, objNull] call bcombat_fnc_fsm_trigger;
[_captiveTrigger, "bcombat_fnc_fsm_trigger should return false on captive unit"] call BCT_assertFalse;
[[_unit] call bcombat_fnc_suppression_is_active, "captive unit should not become suppression-active"] call BCT_assertFalse;
_unit setCaptive false;

// --- Early exit 2: vehicle mount ---
private _veh = createVehicle ["C_Offroad_01_F", [2315, 2000, 0], [], 0, "NONE"];
[_unit, 1, 80, time + 20, time + 25, time + 30, objNull] call bcombat_fnc_fsm_trigger;
[(_unit skill "aimingAccuracy") < (_baseAc - 0.05), "unit should become heavily suppressed before vehicle mount exit test"] call BCT_assertTrue;

_unit moveInCargo _veh;
private _vehEnded = [_restored, 4, 0.05] call BCT_waitUntil;
[_vehEnded, "suppression should exit promptly on vehicle mount"] call BCT_assertTrue;
[_unit getVariable ["bcombat_suppression_level", -1], 0, "vehicle mount exit should reset bcombat_suppression_level to 0"] call BCT_assertEqual;
[_unit skill "aimingAccuracy", _baseAc, 0.005, "vehicle mount exit should restore baseline aimingAccuracy"] call BCT_assertNear;
[_unit skill "spotDistance", _expectedBaseSd, 0.005, "vehicle mount exit should restore baseline spotDistance"] call BCT_assertNear;

moveOut _unit;
// moveOut leaves a vehicle assignment that can give the AI a new GET IN order.
unassignVehicle _unit;
deleteVehicle _veh;
_unit setPosATL [2300, 2000, 0];
[isNull (objectParent _unit) && { isNull (assignedVehicle _unit) }, "vehicle fixture should leave the soldier on foot and unassigned"] call BCT_assertTrue;

// --- Early exit 3: bcombat_enable = false ---
[_unit, 1, 80, time + 20, time + 25, time + 30, objNull] call bcombat_fnc_fsm_trigger;
[(_unit skill "aimingAccuracy") < (_baseAc - 0.05), "unit should become heavily suppressed before bcombat_enable=false exit test"] call BCT_assertTrue;

bcombat_enable = false;
private _disableEnded = [_restored, 4, 0.05] call BCT_waitUntil;
[_disableEnded, "suppression should exit promptly when bcombat_enable becomes false"] call BCT_assertTrue;
[_unit getVariable ["bcombat_suppression_level", -1], 0, "bcombat_enable=false exit should reset bcombat_suppression_level to 0"] call BCT_assertEqual;
[_unit skill "aimingAccuracy", _baseAc, 0.005, "bcombat_enable=false exit should restore baseline aimingAccuracy"] call BCT_assertNear;
[_unit skill "spotDistance", _expectedBaseSd, 0.005, "bcombat_enable=false exit should restore baseline spotDistance"] call BCT_assertNear;
bcombat_enable = true;

// A new alert after an early exit should expire on its own deadline.
[_unit, 10, 0, 0, 0, time + 0.25, objNull] call bcombat_fnc_fsm_trigger;
private _shortAlertEnded = [{ !([_unit] call bcombat_fnc_suppression_is_active) }, 1.5, 0.05] call BCT_waitUntil;
[_shortAlertEnded, "new alert should not inherit suppression deadlines from previous suppression tracking"] call BCT_assertTrue;
if (!_shortAlertEnded) then {
	[_unit] call bcombat_fnc_suppression_end;
};

// --- Deterministic multi-event accumulation & stance wait preservation ---
_unit allowFleeing 0;
private _enemy = [east, [2340, 2000, 0]] call BCT_spawnUnit;
_enemy allowDamage false;
removeAllWeapons _enemy;
_enemy disableAI "TARGET";
_enemy disableAI "AUTOTARGET";
_enemy disableAI "AUTOCOMBAT";
(group _enemy) setCombatMode "BLUE";
private _enemyInit = [_enemy, 8] call BCT_waitUnitInit;
[_enemyInit, "dummy enemy unit should initialize for suppression tests"] call BCT_assertTrue;

// 1. Multi-event accumulation: smaller second penalty must accumulate deterministically.
private _accumLevel = -1;
isNil {
	[_unit] call bcombat_fnc_suppression_end;
	[_unit, 1, 30, time + 1, time + 3, time + 10, _enemy] call bcombat_fnc_fsm_trigger;
	[_unit, 1, 20, time + 1, time + 3, time + 10, _enemy] call bcombat_fnc_fsm_trigger;
	_accumLevel = _unit getVariable ["bcombat_suppression_level", -1];
};
private _expectedAccum = ceil (30 + (100 - 30) * 20 / 100);
[_accumLevel, _expectedAccum, "smaller second suppression penalty should accumulate deterministically"] call BCT_assertEqual;

// 2. Following lower-priority event 9 accumulates penalty without clobbering event 1's stance wait.
private _stanceWait1 = -1;
private _stanceWait9 = -1;
private _prioLevel = -1;
_unit setUnitPos "UP";
isNil {
	[_unit] call bcombat_fnc_suppression_end;
	[_unit, 1, 20, time + 1, time + 3, time + 10, _enemy] call bcombat_fnc_fsm_trigger;
	_stanceWait1 = _unit getVariable ["bcombat_suppression_stance_wait", -1];
	[_unit, 9, 10, time + 1, time + 3, time + 10, objNull] call bcombat_fnc_fsm_trigger;
	_stanceWait9 = _unit getVariable ["bcombat_suppression_stance_wait", -1];
	_prioLevel = _unit getVariable ["bcombat_suppression_level", -1];
};
private _expectedPrioLevel = ceil (20 + (100 - 20) * 10 / 100);
[_stanceWait1 > time, format ["event 1 should set stance wait ahead of current time (%1 > %2)", _stanceWait1, time]] call BCT_assertTrue;
[_stanceWait9, _stanceWait1, "following lower-priority event 9 should not clobber event 1 stance wait"] call BCT_assertEqual;
[_prioLevel, _expectedPrioLevel, "lower-priority event 9 should still accumulate suppression penalty"] call BCT_assertEqual;

// A bullet may add suppression immediately but must honor the wound's stance priority.
isNil {
	[_unit] call bcombat_fnc_suppression_end;
	[_unit, 11, 20, time + 1, time + 3, time + 10, _enemy] call bcombat_fnc_fsm_trigger;
	_stanceWait1 = _unit getVariable ["bcombat_suppression_stance_wait", -1];
	[_unit, 1, 10, time + 2, time + 4, time + 11, _enemy] call bcombat_fnc_fsm_trigger;
	_stanceWait9 = _unit getVariable ["bcombat_suppression_stance_wait", -1];
};
[_unit getVariable ["bcombat_suppression_stance_priority", -1], [11] call bcombat_fnc_suppression_event_priority, "incoming bullet should preserve wound stance priority"] call BCT_assertEqual;
[_stanceWait9, _stanceWait1, "incoming bullet should preserve an active wound stance lock"] call BCT_assertEqual;
[_unit getVariable ["bcombat_suppression_level", 0], _expectedPrioLevel, "incoming bullet should still add its penalty during a wound stance lock"] call BCT_assertEqual;

// 3. Idle cooldown stability: once level decays to 0 while time < timeout_max,
// suppression tracking stays active in idle cooldown without invoking recover or is_visible_head raycasts.
isNil {
	[_unit] call bcombat_fnc_suppression_end;
	[_unit, 1, 5, time + 1, time + 2, time + 20, _enemy] call bcombat_fnc_fsm_trigger;
};

private _decayedToZero = [{ (_unit getVariable ["bcombat_suppression_level", 1]) == 0 }, 12, 0.1] call BCT_waitUntil;
[_decayedToZero, "small suppression penalty should decay to 0 before idle cooldown check"] call BCT_assertTrue;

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

[[_unit] call bcombat_fnc_suppression_is_active, format [
	"suppression should stay active in idle cooldown while time < timeout_max (alive=%1, vehicle=%2, deadline=%3, time=%4)",
	alive _unit, objectParent _unit, _unit getVariable ["bcombat_suppression_timeout_max", -1], time
]] call BCT_assertTrue;
[BCT_sf_recoverCalls, 0, "IDLE cooldown should not invoke bcombat_fnc_suppression_recover"] call BCT_assertEqual;
[BCT_sf_visCalls, 0, "IDLE cooldown should not invoke bcombat_fnc_is_visible_head raycasts"] call BCT_assertEqual;

BCT_sf_origRecover = nil;
BCT_sf_origVisHead = nil;
BCT_sf_recoverCalls = nil;
BCT_sf_visCalls = nil;
BCT_sf_unit = nil;
[_unit] call bcombat_fnc_suppression_end;

// 4. Unit-level helper checks: bcombat_fnc_is_command_busy and bcombat_fnc_calc_bullet_penalty.
[!([objNull] call bcombat_fnc_is_command_busy), "bcombat_fnc_is_command_busy should return false for objNull"] call BCT_assertTrue;
[!([_enemy] call bcombat_fnc_is_command_busy), format ["idle pacified unit should not be command-busy (cmd=%1)", currentCommand _enemy]] call BCT_assertTrue;

private _penHidden = [_unit, _enemy, false, 50, 0, 0] call bcombat_fnc_calc_bullet_penalty;
private _penVisible = [_unit, _enemy, true, 50, 45, 0] call bcombat_fnc_calc_bullet_penalty;
[_penHidden, 1, "non-visible bullet penalty should clamp to minimum 1"] call BCT_assertEqual;
[_penVisible > 1 && { _penVisible <= 100 }, format ["visible bullet penalty should be in (1, 100] (got %1)", _penVisible]] call BCT_assertTrue;

// --- bcombat_fnc_suppress (per-unit combatMode + safe doTarget + suppressFor) ---
private _supGrp = createGroup [west, true];
private _supLeader = _supGrp createUnit ["B_Soldier_F", [2500, 1995, 0], [], 0, "NONE"];
private _supUnit = _supGrp createUnit ["B_Soldier_F", [2500, 2000, 0], [], 0, "NONE"];
_supLeader allowDamage false;
_supLeader disableAI "ALL";
_supUnit allowDamage false;
_supUnit setUnitPos "UP";
_supUnit disableAI "MOVE";
_supUnit disableAI "AUTOTARGET";
_supUnit disableAI "AUTOCOMBAT";
_supUnit disableAI "FSM";
_supUnit setDir 180; // facing away from _enemy so danger.fsm / visual cone cannot auto-target

_enemy disableAI "MOVE";
_enemy setUnitPos "UP";
_enemy setPosATL [2500, 2030, 0];

private _supInit = [_supUnit, 8] call BCT_waitUnitInit;
[_supInit, "suppress test subordinate should initialize"] call BCT_assertTrue;

_supGrp setCombatMode "YELLOW";
_supUnit setUnitCombatMode "BLUE";
_supUnit reveal [_enemy, 4];
sleep 0.1;

[unitCombatMode _supUnit, "BLUE", "suppress test unit should be BLUE"] call BCT_assertEqual;
[isNull (assignedTarget _supUnit), format ["subordinate should start with no assignedTarget (target=%1)", assignedTarget _supUnit]] call BCT_assertTrue;

// BLUE unit must NOT target/suppress.
[_supUnit, _enemy, 0.1] call bcombat_fnc_suppress;
sleep 0.15;
[isNull (assignedTarget _supUnit), format ["BLUE unit must not assign suppress target (target=%1)", assignedTarget _supUnit]] call BCT_assertTrue;

// objNull enemy must NOT suppress even in YELLOW.
_supUnit setUnitCombatMode "YELLOW";
[_supUnit, objNull, 0.1] call bcombat_fnc_suppress;
sleep 0.15;
[isNull (assignedTarget _supUnit), format ["objNull enemy must not assign suppress target (target=%1)", assignedTarget _supUnit]] call BCT_assertTrue;

// A script reveal alone has no personal sighting time. Let the subordinate see the enemy.
_supUnit setUnitCombatMode "BLUE";
_supUnit setDir (_supUnit getDir _enemy);
_supUnit doWatch (ASLToAGL (eyePos _enemy));
private _seen = [{ ((_supUnit targetKnowledge _enemy) select 2) >= 0 }, 8, 0.1] call BCT_waitUntil;
[_seen, format ["subordinate should acquire a personal sighting before suppressing (targetAlive=%1 stance=%2 view=%3)", alive _enemy, stance _enemy, [_supUnit, _enemy] call bcombat_fnc_visibility]] call BCT_assertTrue;
_supUnit setDir 180;
_supUnit setUnitCombatMode "YELLOW";

// Valid YELLOW unit + enemy assigns target when empty and preserves currentCommand (no SUPPRESS clobber).
private _issued = [_supUnit, _enemy, 0.5] call bcombat_fnc_suppress;
[_issued, format ["fresh sighting should allow suppressFor (knowledge=%1, groupMode=%2, unitMode=%3, canFire=%4, assigned=%5, ai=%6)", [_supUnit, _enemy] call bcombat_fnc_get_target_knowledge, combatMode _supGrp, unitCombatMode _supUnit, canFire _supUnit, assignedTarget _supUnit, [_supUnit] call bcombat_fnc_is_ai_unit]] call BCT_assertTrue;
private _supTargeted = [{ assignedTarget _supUnit == _enemy }, 2, 0.05] call BCT_waitUntil;
[_supTargeted, format ["bcombat_fnc_suppress should assign _enemy when assignedTarget is null (target=%1)", assignedTarget _supUnit]] call BCT_assertTrue;
[currentCommand _supUnit != "SUPPRESS", format ["suppressFor must not overwrite currentCommand with SUPPRESS (cmd=%1)", currentCommand _supUnit]] call BCT_assertTrue;

// Existing assignedTarget must not be hijacked by another enemy.
private _enemy2 = [east, [2510, 2060, 0]] call BCT_spawnUnit;
removeAllWeapons _enemy2;
_enemy2 disableAI "ALL";
_enemy2 allowDamage false;
[_enemy2, 8] call BCT_waitUnitInit;
_supUnit reveal [_enemy2, 4];
[_supUnit, _enemy2, 0.5] call bcombat_fnc_suppress;
sleep 0.15;
[assignedTarget _supUnit == _enemy, format ["bcombat_fnc_suppress must preserve existing assignedTarget (expected=%1 got=%2)", _enemy, assignedTarget _supUnit]] call BCT_assertTrue;

[[_unit, _enemy, _enemy2, _supUnit, _supLeader, _supGrp]] call BCT_cleanup;
