// T9 Contract Tests (V01-V07):
// Proximity suppression (Suppressed + Cause-9 coalescing), three-tier cover classification,
// cover-sensitive recovery & zero-rate honor, native getSuppression calibration,
// open rifleman return fire (<= 35), and suppressive burst targeting & lifetime.

private _savedDegradeDist = bcombat_degradation_distance;
private _savedPenaltyBullet = bcombat_penalty_bullet;
private _savedPenaltyRecovery = bcombat_penalty_recovery;
private _savedAllowCover = bcombat_allow_cover;
private _savedAllowSmoke = bcombat_allow_smoke_grenades;
private _savedAllowFireBack = bcombat_allow_fire_back;
private _savedAllowSuppress = bcombat_allow_suppressive_fire;
private _savedAllowLof = bcombat_allow_lof_safety;
private _savedSupDur = +bcombat_suppressive_fire_duration;
private _savedSupDist = +bcombat_suppressive_fire_distance;
private _savedDevMode = bcombat_dev_mode;

bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;

private _cleanupItems = [];

// ============================================================================
// V01: Dual-source proximity, callback ordering, multi-shooter, ammo filter, detail range
// ============================================================================
private _v1Unit = [west, [5200, 2000, 0]] call BCT_spawnUnit;
private _v1Enemy1 = [east, [5200, 2040, 0]] call BCT_spawnUnit;
private _v1Enemy2 = [east, [5230, 2040, 0]] call BCT_spawnUnit;
_cleanupItems append [_v1Unit, _v1Enemy1, _v1Enemy2];

{
	_x allowDamage false;
	_x allowFleeing 0;
	_x disableAI "MOVE";
	_x disableAI "TARGET";
	_x disableAI "AUTOTARGET";
	_x disableAI "AUTOCOMBAT";
	_x setUnitPos "UP";
	(group _x) setCombatMode "BLUE";
} forEach [_v1Unit, _v1Enemy1, _v1Enemy2];
{ removeAllWeapons _x; _x disableAI "ALL"; } forEach [_v1Enemy1, _v1Enemy2];

_v1Unit setDir (_v1Unit getDir _v1Enemy1);
_v1Unit doWatch (ASLToAGL (eyePos _v1Enemy1));
[_v1Unit, 8] call BCT_waitUnitInit;
[_v1Enemy1, 8] call BCT_waitUnitInit;
[_v1Enemy2, 8] call BCT_waitUnitInit;
[{ ((_v1Unit targetKnowledge _v1Enemy1) select 2) >= 0 }, 6, 0.1] call BCT_waitUntil;

bcombat_allow_cover = false;
bcombat_allow_smoke_grenades = false;
bcombat_allow_fire_back = false;
bcombat_dev_mode = true;

// Order A: Cause 9 arrives first (-1), then Suppressed arrives (0.5m).
private _lvlOrderA = -1;
private _bullets2DeltaA = -1;
isNil {
	[_v1Unit] call bcombat_fnc_suppression_end;
	_v1Unit setVariable ["bcombat_suppression_time", -999];
	_v1Unit setVariable ["bcombat_bullet_last_window", nil];
	private _beforeStat = bcombat_stats getOrDefault ["bcombat_stats_incoming_bullets2", 0];
	[_v1Unit, _v1Enemy1, getPosATL _v1Enemy1] call bcombat_fnc_bullet_incoming;
	[_v1Unit, 0.5, _v1Enemy1, _v1Enemy1, objNull, "B_65x39_Caseless"] call bcombat_fnc_eh_suppressed;
	_lvlOrderA = _v1Unit getVariable ["bcombat_suppression_level", -1];
	_bullets2DeltaA = (bcombat_stats getOrDefault ["bcombat_stats_incoming_bullets2", 0]) - _beforeStat;
};

// Order B: Suppressed arrives first (0.5m), then Cause 9 arrives (-1).
private _lvlOrderB = -1;
private _bullets2DeltaB = -1;
isNil {
	[_v1Unit] call bcombat_fnc_suppression_end;
	_v1Unit setVariable ["bcombat_suppression_time", -999];
	_v1Unit setVariable ["bcombat_bullet_last_window", nil];
	private _beforeStat = bcombat_stats getOrDefault ["bcombat_stats_incoming_bullets2", 0];
	[_v1Unit, 0.5, _v1Enemy1, _v1Enemy1, objNull, "B_65x39_Caseless"] call bcombat_fnc_eh_suppressed;
	[_v1Unit, _v1Enemy1, getPosATL _v1Enemy1] call bcombat_fnc_bullet_incoming;
	_lvlOrderB = _v1Unit getVariable ["bcombat_suppression_level", -1];
	_bullets2DeltaB = (bcombat_stats getOrDefault ["bcombat_stats_incoming_bullets2", 0]) - _beforeStat;
};

[_bullets2DeltaA, 1, "V01 Cause9->Suppressed should run full window reaction exactly once"] call BCT_assertEqual;
[_bullets2DeltaB, 1, "V01 Suppressed->Cause9 should run full window reaction exactly once"] call BCT_assertEqual;
[_lvlOrderA, _lvlOrderB, "V01 both callback orders should produce identical suppression level"] call BCT_assertEqual;
[_lvlOrderA > 1, format ["V01 0.5m pass should elevate suppression > 1 (got %1)", _lvlOrderA]] call BCT_assertTrue;

// Missing Suppressed fallback: Cause 9 alone still applies suppression synchronously.
private _lvlFallback = -1;
isNil {
	[_v1Unit] call bcombat_fnc_suppression_end;
	_v1Unit setVariable ["bcombat_suppression_time", -999];
	_v1Unit setVariable ["bcombat_bullet_last_window", nil];
	[_v1Unit, _v1Enemy1, getPosATL _v1Enemy1] call bcombat_fnc_bullet_incoming;
	_lvlFallback = _v1Unit getVariable ["bcombat_suppression_level", -1];
};
[_lvlFallback > 0, format ["V01 Cause-9 alone fallback should elevate suppression (got %1)", _lvlFallback]] call BCT_assertTrue;

// Multi-shooter window: far pass (4.5m) followed by closer pass (0.5m) in same window upgrades monotonically.
private _lvlFirst = -1;
private _lvlSecond = -1;
private _multiDelta = -1;
isNil {
	[_v1Unit] call bcombat_fnc_suppression_end;
	_v1Unit setVariable ["bcombat_suppression_time", -999];
	_v1Unit setVariable ["bcombat_bullet_last_window", nil];
	private _beforeStat = bcombat_stats getOrDefault ["bcombat_stats_incoming_bullets2", 0];
	[_v1Unit, 4.5, _v1Enemy1, _v1Enemy1, objNull, "B_65x39_Caseless"] call bcombat_fnc_eh_suppressed;
	_lvlFirst = _v1Unit getVariable ["bcombat_suppression_level", -1];
	[_v1Unit, 0.5, _v1Enemy2, _v1Enemy2, objNull, "B_65x39_Caseless"] call bcombat_fnc_eh_suppressed;
	_lvlSecond = _v1Unit getVariable ["bcombat_suppression_level", -1];
	_multiDelta = (bcombat_stats getOrDefault ["bcombat_stats_incoming_bullets2", 0]) - _beforeStat;
};
[_multiDelta, 1, "V01 second shooter inside throttle window should refine rather than re-dispatch reactions"] call BCT_assertEqual;
[_lvlSecond > _lvlFirst, format ["V01 closer second pass should upgrade level (%1 > %2)", _lvlSecond, _lvlFirst]] call BCT_assertTrue;

// Ammo filtering & detail-range gating on Suppressed EH.
[["B_65x39_Caseless"] call bcombat_fnc_is_bullet_ammo, "V01 bullet ammo should pass filter"] call BCT_assertTrue;
[["GrenadeHand"] call bcombat_fnc_is_bullet_ammo, "V01 GrenadeHand should be filtered"] call BCT_assertFalse;
[["G_40mm_HE"] call bcombat_fnc_is_bullet_ammo, "V01 40mm grenade should be filtered"] call BCT_assertFalse;
[["SmokeShell"] call bcombat_fnc_is_bullet_ammo, "V01 SmokeShell should be filtered"] call BCT_assertFalse;

[_v1Unit] call bcombat_fnc_suppression_end;
_v1Unit setVariable ["bcombat_suppression_time", -999];
[_v1Unit, 0.5, _v1Enemy1, _v1Enemy1, objNull, "GrenadeHand"] call bcombat_fnc_eh_suppressed;
[_v1Unit getVariable ["bcombat_suppression_level", -1], 0, "V01 grenade Suppressed EH should not elevate suppression"] call BCT_assertEqual;

bcombat_degradation_distance = 50;
bcombat_player_positions_until = -1;
_v1Unit setVariable ["bcombat_degradation_cache", nil];
[_v1Unit, 0.5, _v1Enemy1, _v1Enemy1, objNull, "B_65x39_Caseless"] call bcombat_fnc_eh_suppressed;
[_v1Unit getVariable ["bcombat_suppression_level", -1], 0, "V01 out-of-detail-range Suppressed EH should not elevate suppression"] call BCT_assertEqual;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
_v1Unit setVariable ["bcombat_degradation_cache", nil];

// ============================================================================
// V02: Three-tier cover classification, proximity curve & live wall-edge fixture
// ============================================================================
private _v2Unit = [west, [5300, 2000, 0]] call BCT_spawnUnit;
private _v2Shooter = [east, [5300, 2035, 0]] call BCT_spawnUnit;
_cleanupItems append [_v2Unit, _v2Shooter];

_v2Unit allowDamage false;
_v2Unit allowFleeing 0;
removeAllWeapons _v2Unit;
_v2Unit disableAI "MOVE";
_v2Unit disableAI "TARGET";
_v2Unit disableAI "AUTOTARGET";
_v2Unit setUnitPos "UP";
(group _v2Unit) setCombatMode "BLUE";

_v2Shooter allowDamage false;
_v2Shooter allowFleeing 0;
_v2Shooter disableAI "MOVE";
_v2Shooter disableAI "TARGET";
_v2Shooter disableAI "AUTOTARGET";
_v2Shooter setUnitPos "UP";
(group _v2Shooter) setCombatMode "BLUE";
_v2Shooter setBehaviour "COMBAT";

_v2Unit setDir (_v2Unit getDir _v2Shooter);
_v2Unit doWatch (ASLToAGL (eyePos _v2Shooter));
[_v2Unit, 8] call BCT_waitUnitInit;
[_v2Shooter, 8] call BCT_waitUnitInit;
[{ ((_v2Unit targetKnowledge _v2Shooter) select 2) >= 0 }, 6, 0.1] call BCT_waitUntil;

_v2Unit setVariable ["bcombat_skill", 0.5];
bcombat_penalty_bullet = 3;

// Exposed tier
private _tierExposed = ([_v2Unit, _v2Shooter] call bcombat_fnc_classify_cover) select 0;
[_tierExposed, "exposed", "V02 open lane should classify as exposed"] call BCT_assertEqual;
private _penExp05 = [_v2Unit, _v2Shooter, "exposed", 35, 0, 0, 0.5] call bcombat_fnc_calc_bullet_penalty;
private _penExp55 = [_v2Unit, _v2Shooter, "exposed", 35, 0, 0, 5.5] call bcombat_fnc_calc_bullet_penalty;
[_penExp05 > _penExp55, format ["V02 near pass (0.5m -> %1) should exceed far pass (5.5m -> %2)", _penExp05, _penExp55]] call BCT_assertTrue;

// Soft tier (live smoke)
private _v2Smoke = "SmokeShell" createVehicle [5300, 2017, 0];
private _v2Bloomed = [{ !([_v2Unit, _v2Shooter] call bcombat_fnc_is_visible) }, 16, 0.05] call BCT_waitUntil;
[_v2Bloomed, "V02 smoke shell should block VIEW"] call BCT_assertTrue;
private _tierSoft = ([_v2Unit, _v2Shooter] call bcombat_fnc_classify_cover) select 0;
[_tierSoft, "soft", "V02 smoke screen should classify as soft cover"] call BCT_assertEqual;
deleteVehicle _v2Smoke;
private _penSoft05 = [_v2Unit, _v2Shooter, "soft", 35, 0, 0, 0.5] call bcombat_fnc_calc_bullet_penalty;

// Hard tier (solid concrete wall)
private _v2CenterWall = createVehicle ["Land_CncWall4_F", [5300, 2002, 0], [], 0, "CAN_COLLIDE"];
_v2CenterWall setDir 0;
private _tierHard = ([_v2Unit, _v2Shooter] call bcombat_fnc_classify_cover) select 0;
[_tierHard, "hard", "V02 concrete wall should classify as hard cover"] call BCT_assertEqual;

private _penHard05 = -1;
isNil {
	[_v2Unit] call bcombat_fnc_suppression_end;
	_v2Unit setVariable ["bcombat_suppression_time", -999];
	_v2Unit setVariable ["bcombat_bullet_last_window", nil];
	[_v2Unit, _v2Shooter, getPosATL _v2Shooter, 0.5] call bcombat_fnc_bullet_incoming;
	_penHard05 = _v2Unit getVariable ["bcombat_suppression_level", -1];
};
[_penHard05 > 1, format ["V02 0.5m pass behind proved hard cover should produce penalty > 1 (got %1)", _penHard05]] call BCT_assertTrue;
[_penHard05 < _penSoft05 && { _penSoft05 < _penExp05 }, format ["V02 cover ordering hard (%1) < soft (%2) < exposed (%3) should hold", _penHard05, _penSoft05, _penExp05]] call BCT_assertTrue;

// Intercepted-shot control against centered wall: zero Suppressed deliveries.
BCT_t9_v2SupCount = 0;
BCT_t9_v2HitCount = 0;
private _v2SupEh = _v2Unit addEventHandler ["Suppressed", {
	params ["_u", "_d", "_s", "_i", "_ao", "_ac"];
	if ([_ac] call bcombat_fnc_is_bullet_ammo) then { BCT_t9_v2SupCount = BCT_t9_v2SupCount + 1; };
}];
private _v2HitEh = _v2Unit addEventHandler ["Hit", { BCT_t9_v2HitCount = BCT_t9_v2HitCount + 1; }];

private _ctrlAim = [5300, 1995, 1.3];
_v2Shooter setDir (_v2Shooter getDir _ctrlAim);
_v2Shooter doWatch _ctrlAim;
sleep 0.8;
private _v2Wep = primaryWeapon _v2Shooter;
private _v2Mode = (getArray (configFile >> "CfgWeapons" >> _v2Wep >> "modes")) param [0, "Single"];
if (_v2Mode == "this") then { _v2Mode = _v2Wep; };
for "_i" from 1 to 4 do {
	_v2Shooter forceWeaponFire [_v2Wep, _v2Mode];
	sleep 0.2;
};
sleep 0.3;
[BCT_t9_v2SupCount, 0, "V02 wall-intercepted rounds should produce 0 Suppressed events"] call BCT_assertEqual;
[BCT_t9_v2HitCount, 0, "V02 wall-intercepted rounds should produce 0 hits"] call BCT_assertEqual;

// Live wall-edge fixture: move wall aside to [5297.7, 2002, 0] preserving blocked VIEW & FIRE while exposing edge lane.
_v2CenterWall setPosATL [5297.7, 2002, 0];
_v2CenterWall setDir 0;
[[_v2Unit, _v2Shooter] call bcombat_fnc_is_visible, "V02 wall-edge fixture should block VIEW"] call BCT_assertFalse;
[[_v2Unit, _v2Shooter] call bcombat_fnc_is_visible_simple, "V02 wall-edge fixture should block FIRE"] call BCT_assertFalse;

[_v2Unit] call bcombat_fnc_suppression_end;
_v2Unit setVariable ["bcombat_suppression_time", -999];
_v2Unit setVariable ["bcombat_bullet_last_window", nil];
BCT_t9_v2SupCount = 0;
BCT_t9_v2HitCount = 0;

private _edgeAim = [5301.2, 1995, 1.3];
_v2Shooter setDir (_v2Shooter getDir _edgeAim);
_v2Shooter doWatch _edgeAim;
sleep 0.8;
[{
	private _dirToAim = vectorNormalized ((ATLToASL _edgeAim) vectorDiff (eyePos _v2Shooter));
	(_dirToAim vectorCos (_v2Shooter weaponDirection _v2Wep)) > 0.99
}, 2.0, 0.1] call BCT_waitUntil;
for "_i" from 1 to 10 do {
	_v2Shooter forceWeaponFire [_v2Wep, _v2Mode];
	sleep 0.2;
	if (BCT_t9_v2SupCount > 0 && { (_v2Unit getVariable ["bcombat_suppression_level", 0]) > 0 }) exitWith {};
};
[{ BCT_t9_v2SupCount > 0 && { (_v2Unit getVariable ["bcombat_suppression_level", 0]) > 0 } }, 1.5, 0.05] call BCT_waitUntil;

[BCT_t9_v2HitCount, 0, "V02 wall-edge near-misses should produce 0 hits"] call BCT_assertEqual;
[BCT_t9_v2SupCount > 0, format ["V02 wall-edge live fixture should deliver Suppressed event (got %1)", BCT_t9_v2SupCount]] call BCT_assertTrue;
[(_v2Unit getVariable ["bcombat_suppression_level", 0]) > 0, format ["V02 wall-edge live passes should elevate suppression (lvl=%1)", _v2Unit getVariable ["bcombat_suppression_level", 0]]] call BCT_assertTrue;

_v2Unit removeEventHandler ["Suppressed", _v2SupEh];
_v2Unit removeEventHandler ["Hit", _v2HitEh];
BCT_t9_v2SupCount = nil;
BCT_t9_v2HitCount = nil;
deleteVehicle _v2CenterWall;

// ============================================================================
// V04: Cover-sensitive recovery, zero-rate honor & stale threat checks
// ============================================================================
private _v4Cov = [west, [5400, 2000, 0]] call BCT_spawnUnit;
private _v4Open = [west, [5420, 2000, 0]] call BCT_spawnUnit;
private _v4Enemy = [east, [5410, 2040, 0]] call BCT_spawnUnit;
_cleanupItems append [_v4Cov, _v4Open, _v4Enemy];

{
	_x allowDamage false;
	_x allowFleeing 0;
	removeAllWeapons _x;
	_x disableAI "MOVE";
	_x disableAI "TARGET";
	_x disableAI "AUTOTARGET";
	_x disableAI "AUTOCOMBAT";
	_x setUnitPos "UP";
	(group _x) setCombatMode "BLUE";
} forEach [_v4Cov, _v4Open, _v4Enemy];
_v4Enemy disableAI "ALL";

_v4Cov setDir (_v4Cov getDir _v4Enemy);
_v4Cov doWatch (ASLToAGL (eyePos _v4Enemy));
_v4Open setDir (_v4Open getDir _v4Enemy);
_v4Open doWatch (ASLToAGL (eyePos _v4Enemy));
[_v4Cov, 8] call BCT_waitUnitInit;
[_v4Open, 8] call BCT_waitUnitInit;
[_v4Enemy, 8] call BCT_waitUnitInit;
[{ ((_v4Cov targetKnowledge _v4Enemy) select 2) >= 0 && { ((_v4Open targetKnowledge _v4Enemy) select 2) >= 0 } }, 6, 0.1] call BCT_waitUntil;
_v4Cov reveal [_v4Enemy, 4];
_v4Open reveal [_v4Enemy, 4];
private _v4Anchors = [{
	(([_v4Cov, _v4Enemy] call bcombat_fnc_get_threat_anchor) select 0)
		&& { ([_v4Open, _v4Enemy] call bcombat_fnc_get_threat_anchor) select 0 }
}, 3, 0.05] call BCT_waitUntil;
[_v4Anchors, "V04 both test units should acquire valid threat anchor"] call BCT_assertTrue;

private _v4Wall = createVehicle ["Land_CncWall4_F", [5400.7, 2002.5, 0], [], 0, "CAN_COLLIDE"];
_v4Wall setDir (_v4Cov getDir _v4Enemy);

_v4Cov setVariable ["bcombat_skill", 0.5];
_v4Open setVariable ["bcombat_skill", 0.5];
bcombat_penalty_recovery = 2;

[_v4Cov] call bcombat_fnc_suppression_end;
[_v4Open] call bcombat_fnc_suppression_end;

[_v4Cov, 1, 40, time + 1, time + 2, time + 30, _v4Enemy] call bcombat_fnc_fsm_trigger;
[_v4Open, 1, 40, time + 1, time + 2, time + 30, _v4Enemy] call bcombat_fnc_fsm_trigger;
private _fCov = [_v4Cov] call bcombat_fnc_suppression_recovery_factor;
private _fOpen = [_v4Open] call bcombat_fnc_suppression_recovery_factor;
[_fCov, 1.35, 0.01, "V04 hard-covered unit should select 1.35x recovery factor"] call BCT_assertNear;
[_fOpen, 0.75, 0.01, "V04 open-ground unit should select 0.75x recovery factor"] call BCT_assertNear;
sleep 3.6;

private _lvlCov = _v4Cov getVariable ["bcombat_suppression_level", 40];
private _lvlOpen = _v4Open getVariable ["bcombat_suppression_level", 40];
[_lvlCov < _lvlOpen, format ["V04 covered unit should recover faster than open unit (%1 < %2)", _lvlCov, _lvlOpen]] call BCT_assertTrue;

// Zero-rate honor & resumption
bcombat_penalty_recovery = 0;
[_v4Open] call bcombat_fnc_suppression_end;
[_v4Open, 1, 50, time + 1, time + 2, time + 30, _v4Enemy] call bcombat_fnc_fsm_trigger;
sleep 2.5;
[_v4Open getVariable ["bcombat_suppression_level", 0], 50, "V04 bcombat_penalty_recovery = 0 must freeze positive suppression level"] call BCT_assertEqual;

bcombat_penalty_recovery = 2;
private _resumedDecay = [{ (_v4Open getVariable ["bcombat_suppression_level", 50]) < 50 }, 4, 0.1] call BCT_waitUntil;
[_resumedDecay, "V04 restoring positive recovery rate should resume decay"] call BCT_assertTrue;

// Progression from level 100
[_v4Cov] call bcombat_fnc_suppression_end;
[_v4Cov, 1, 100, time + 1, time + 2, time + 30, _v4Enemy] call bcombat_fnc_fsm_trigger;
[_v4Cov getVariable ["bcombat_suppression_level", 0], 100, "V04 level should reach 100"] call BCT_assertEqual;
private _from100 = [{ (_v4Cov getVariable ["bcombat_suppression_level", 100]) < 100 }, 4, 0.1] call BCT_waitUntil;
[_from100, "V04 level 100 should still progress downward over due ticks"] call BCT_assertTrue;

// Leaving cover drops recovery factor from 1.35 to 0.75
_v4Cov setPosATL [5406, 2000, 0];
[[_v4Cov] call bcombat_fnc_suppression_recovery_factor, 0.75, 0.01, "V04 stepping out of cover should immediately drop recovery factor to 0.75"] call BCT_assertNear;
deleteVehicle _v4Wall;

// ============================================================================
// V05: Native getSuppression calibration
// ============================================================================
private _v5Unit = [west, [5500, 2000, 0]] call BCT_spawnUnit;
_cleanupItems pushBack _v5Unit;
_v5Unit allowDamage false;
_v5Unit allowFleeing 0;
{ _v5Unit disableAI _x; } forEach ["MOVE", "TARGET", "AUTOTARGET", "AUTOCOMBAT", "FSM"];
[_v5Unit, 8] call BCT_waitUnitInit;

private _baseAc = _v5Unit getVariable "bcombat_skill_ac";
private _baseSd = _v5Unit getVariable "bcombat_skill_sd";

_v5Unit setSuppression 0;
[_v5Unit, 50] call bcombat_fnc_suppression_apply_skills;
private _ac0 = _v5Unit skill "aimingAccuracy";
private _sd0 = _v5Unit skill "spotDistance";

_v5Unit setSuppression 0.5;
[_v5Unit, 50] call bcombat_fnc_suppression_apply_skills;
private _ac05 = _v5Unit skill "aimingAccuracy";
private _sd05 = _v5Unit skill "spotDistance";

_v5Unit setSuppression 0.85;
[_v5Unit, 50] call bcombat_fnc_suppression_apply_skills;
private _ac085 = _v5Unit skill "aimingAccuracy";

[_ac0 < _ac05 && { _ac05 < _ac085 } && { _ac085 < _baseAc }, format ["V05 native suppression should calibrate scripted accuracy overlay (%1 < %2 < %3 < %4)", _ac0, _ac05, _ac085, _baseAc]] call BCT_assertTrue;
[_sd0, _sd05, 0.001, "V05 spotDistance policy should remain unchanged across native suppression"] call BCT_assertNear;

_v5Unit disableAI "SUPPRESSION";
[getSuppression _v5Unit, -1, "V05 disableAI SUPPRESSION should report -1"] call BCT_assertEqual;
[_v5Unit, 50] call bcombat_fnc_suppression_apply_skills;
[_v5Unit skill "aimingAccuracy", _ac0, 0.001, "V05 unavailable native suppression (-1) should behave as neutral 0"] call BCT_assertNear;
_v5Unit enableAI "SUPPRESSION";

_v5Unit setSuppression 0.8;
[_v5Unit, 0] call bcombat_fnc_suppression_apply_skills;
[_v5Unit skill "aimingAccuracy", _baseAc, 0.001, "V05 level 0 should restore exact mission aimingAccuracy baseline"] call BCT_assertNear;

// ============================================================================
// V06: Return-fire order & open rifleman (<= 35) eligibility
// ============================================================================
private _v6Grp = createGroup [west, true];
private _v6Friend = _v6Grp createUnit ["B_Soldier_F", [5565, 2020, 0], [], 0, "NONE"];
private _v6Unit = _v6Grp createUnit ["B_Soldier_F", [5550, 2000, 0], [], 0, "NONE"];
private _v6Enemy = [east, [5550, 2040, 0], "O_Soldier_F"] call BCT_spawnUnit;
_cleanupItems append [_v6Unit, _v6Enemy, _v6Friend, _v6Grp];

{
	_x allowDamage false;
	_x allowFleeing 0;
	_x disableAI "MOVE";
	_x disableAI "TARGET";
	_x disableAI "AUTOTARGET";
	_x disableAI "AUTOCOMBAT";
	_x setUnitPos "UP";
} forEach [_v6Unit, _v6Enemy, _v6Friend];
{ removeAllWeapons _x; _x disableAI "ALL"; } forEach [_v6Enemy, _v6Friend];
(group _v6Enemy) setCombatMode "BLUE";
(group _v6Unit) setCombatMode "BLUE";

_v6Unit setDir (_v6Unit getDir _v6Enemy);
_v6Unit doWatch (ASLToAGL (eyePos _v6Enemy));
[_v6Unit, 8] call BCT_waitUnitInit;
[_v6Enemy, 8] call BCT_waitUnitInit;
[_v6Friend, 8] call BCT_waitUnitInit;
[{ ((_v6Unit targetKnowledge _v6Enemy) select 2) >= 0 && { [_v6Unit, _v6Enemy] call bcombat_fnc_is_visible } }, 6, 0.1] call BCT_waitUntil;
_v6Unit reveal [_v6Enemy, 4];
_v6Unit setUnitCombatMode "YELLOW";

[isHidden _v6Unit, "V06 open VR rifleman should have isHidden == false"] call BCT_assertFalse;
[[currentWeapon _v6Unit] call bcombat_fnc_is_mgun, "V06 open rifleman should not be classified as MG"] call BCT_assertFalse;

bcombat_allow_fire_back = true;
bcombat_allow_suppressive_fire = true;
bcombat_suppressive_fire_distance = [20, 300];
bcombat_allow_lof_safety = true;
_v6Unit setSkill ["general", 1];

private _spyReturnFire = {
	params ["_level", ["_visibleArg", true], ["_trials", 1]];
	private _mode2Count = 0;
	private _supCount = 0;
	isNil {
		private _origTaskSet = bcombat_fnc_task_set;
		private _origSup = bcombat_fnc_suppress;
		bcombat_fnc_task_set = {
			params ["", "_name", "", "_args"];
			if (_name == "bcombat_fnc_task_fire" && { (_args param [1, 0]) == 2 }) then {
				_mode2Count = _mode2Count + 1;
			};
			true
		};
		bcombat_fnc_suppress = {
			_supCount = _supCount + 1;
			true
		};
		(group _v6Unit) setCombatMode "YELLOW";
		for "_t" from 1 to _trials do {
			_v6Unit setVariable ["bcombat_suppression_level", _level];
			_v6Unit setVariable ["bcombat_return_fire_checktime", -100];
			[_v6Unit, _v6Enemy, _visibleArg, _v6Unit distance _v6Enemy, 0, 0, false] call bcombat_fnc_react_return_fire;
		};
		(group _v6Unit) setCombatMode "BLUE";
		bcombat_fnc_task_set = _origTaskSet;
		bcombat_fnc_suppress = _origSup;
	};
	[_mode2Count, _supCount]
};

([0, true, 1] call _spyReturnFire) params ["_m0", "_s0"];
[_m0, 1, "V06 unsuppressed open rifleman should dispatch mode-2 return fire"] call BCT_assertEqual;
[_s0, 0, "V06 direct return fire must not fall back to suppress"] call BCT_assertEqual;

([35, true, 25] call _spyReturnFire) params ["_m35"];
[_m35 > 0, format ["V06 open rifleman at threshold level=35 should permit mode-2 return fire (hits=%1/25)", _m35]] call BCT_assertTrue;

([36, true, 25] call _spyReturnFire) params ["_m36"];
[_m36, 0, "V06 open rifleman above threshold (level=36) must not dispatch mode-2 direct return fire"] call BCT_assertEqual;

// Smoke / lost VIEW refuses mode-2
([0, false, 1] call _spyReturnFire) params ["_mSmoke"];
[_mSmoke, 0, "V06 smoke/non-visible contact must refuse mode-2 direct return fire"] call BCT_assertEqual;

// Individual hold-fire refuses mode-2
_v6Unit setUnitCombatMode "BLUE";
([0, true, 1] call _spyReturnFire) params ["_mHold"];
[_mHold, 0, "V06 individual BLUE hold-fire must refuse mode-2 direct return fire"] call BCT_assertEqual;
_v6Unit setUnitCombatMode "YELLOW";

// Blocked LOF lane refuses mode-2 AND does not slip into suppress
_v6Friend setPosATL [5550, 2020, 0];
([0, true, 1] call _spyReturnFire) params ["_mLof", "_sLof"];
[_mLof, 0, "V06 LOF-blocked open rifleman must refuse mode-2"] call BCT_assertEqual;
[_sLof, 0, "V06 LOF-blocked open rifleman must not fall back to suppress"] call BCT_assertEqual;
_v6Friend setPosATL [5565, 2020, 0];

// Accepted cover vs rejected cover inside bullet_incoming
private _v6Wall = createVehicle ["Land_CncWall4_F", [5558, 2000, 0], [], 0, "CAN_COLLIDE"];
_v6Wall setDir 90;
_v6Unit enableAI "MOVE";
(group _v6Unit) setBehaviour "COMBAT";
bcombat_allow_smoke_grenades = false;

isNil {
	[_v6Unit] call bcombat_fnc_task_clear;
	[_v6Unit] call bcombat_fnc_suppression_end;
	_v6Unit setVariable ["bcombat_cover_handoff", nil];
	_v6Unit setVariable ["bcombat_suppression_level", 10];
	_v6Unit setVariable ["bcombat_suppression_time", -999];
	_v6Unit setVariable ["bcombat_move_to_cover_checktime", -999];
	_v6Unit setVariable ["bcombat_return_fire_checktime", -100];
	bcombat_allow_cover = true;
	(group _v6Unit) setCombatMode "YELLOW";
	[_v6Unit, _v6Enemy, getPosATL _v6Enemy, 0.5] call bcombat_fnc_bullet_incoming;
	(group _v6Unit) setCombatMode "BLUE";
};
[[_v6Unit] call bcombat_fnc_task_get_name, "bcombat_fnc_task_move_to_cover", "V06 accepted cover move should take precedence over open rifleman return fire"] call BCT_assertEqual;

[_v6Unit] call bcombat_fnc_task_clear;
_v6Unit setVariable ["bcombat_cover_handoff", nil];
_v6Unit setPosATL [5550, 2000, 0];

isNil {
	[_v6Unit] call bcombat_fnc_suppression_end;
	_v6Unit setVariable ["bcombat_suppression_level", 10];
	_v6Unit setVariable ["bcombat_suppression_time", -999];
	_v6Unit setVariable ["bcombat_return_fire_checktime", -100];
	bcombat_allow_cover = false;
	(group _v6Unit) setCombatMode "YELLOW";
	[_v6Unit, _v6Enemy, getPosATL _v6Enemy, 0.5] call bcombat_fnc_bullet_incoming;
	(group _v6Unit) setCombatMode "BLUE";
};
[[_v6Unit] call bcombat_fnc_task_get_name, "bcombat_fnc_task_fire", "V06 rejected cover should allow open rifleman return fire"] call BCT_assertEqual;
[_v6Unit] call bcombat_fnc_task_clear;
deleteVehicle _v6Wall;

// ============================================================================
// V07: Suppressive burst targeting, currentCommand preservation, defaults & lifetime
// ============================================================================
private _v7Mg = [west, [5600, 2000, 0], "B_Soldier_AR_F"] call BCT_spawnUnit;
private _v7Rifle = [west, [5606, 2000, 0], "B_Soldier_F"] call BCT_spawnUnit;
private _v7Enemy = [east, [5600, 2065, 0], "O_Soldier_F"] call BCT_spawnUnit;
private _v7Enemy2 = [east, [5630, 2065, 0], "O_Soldier_F"] call BCT_spawnUnit;
_cleanupItems append [_v7Mg, _v7Rifle, _v7Enemy, _v7Enemy2];

{
	_x allowDamage false;
	_x allowFleeing 0;
	_x setUnitPos "UP";
	_x disableAI "AUTOCOMBAT";
	(group _x) setCombatMode "BLUE";
} forEach [_v7Mg, _v7Rifle, _v7Enemy, _v7Enemy2];
{ removeAllWeapons _x; _x disableAI "ALL"; } forEach [_v7Enemy, _v7Enemy2];
_v7Rifle disableAI "MOVE";
_v7Rifle disableAI "AUTOTARGET";
_v7Mg disableAI "AUTOTARGET";

_v7Mg setDir (_v7Mg getDir _v7Enemy);
_v7Mg doWatch (ASLToAGL (eyePos _v7Enemy));
_v7Rifle setDir (_v7Rifle getDir _v7Enemy);
_v7Rifle doWatch (ASLToAGL (eyePos _v7Enemy));
[_v7Mg, 8] call BCT_waitUnitInit;
[_v7Rifle, 8] call BCT_waitUnitInit;
[_v7Enemy, 8] call BCT_waitUnitInit;
[_v7Enemy2, 8] call BCT_waitUnitInit;
[{ ((_v7Mg targetKnowledge _v7Enemy) select 2) >= 0 && { ((_v7Rifle targetKnowledge _v7Enemy) select 2) >= 0 } }, 6, 0.1] call BCT_waitUntil;
_v7Mg reveal [_v7Enemy, 4];
_v7Rifle reveal [_v7Enemy, 4];
private _v7Known = [{
	private _kMg = [_v7Mg, _v7Enemy] call bcombat_fnc_get_target_knowledge;
	private _kRifle = [_v7Rifle, _v7Enemy] call bcombat_fnc_get_target_knowledge;
	(_kMg select 0) && { (_kMg select 1) >= 0 } && { (_kRifle select 0) } && { (_kRifle select 1) >= 0 }
}, 3, 0.05] call BCT_waitUntil;
[_v7Known, "V07 MG and rifleman should start with known fresh target knowledge"] call BCT_assertTrue;

bcombat_allow_lof_safety = true;
bcombat_allow_suppressive_fire = true;
bcombat_suppressive_fire_distance = [20, 300];
bcombat_suppressive_fire_duration = [1.5, 4];

// Stable MOVE command must remain MOVE before, during, and after bcombat_fnc_suppress
_v7Mg doMove [5640, 2000, 0];
private _moveActive = [{ currentCommand _v7Mg == "MOVE" }, 3, 0.05] call BCT_waitUntil;
[_moveActive, "V07 MG unit should establish stable MOVE command"] call BCT_assertTrue;

(group _v7Mg) setCombatMode "YELLOW";
(group _v7Rifle) setCombatMode "YELLOW";

[([_v7Mg, _v7Enemy, 0] call bcombat_fnc_suppress), "V07 explicit zero duration should return false"] call BCT_assertFalse;

private _supMoveOk = [_v7Mg, _v7Enemy, 0.6] call bcombat_fnc_suppress;
[_supMoveOk, "V07 bcombat_fnc_suppress during MOVE should succeed"] call BCT_assertTrue;
[currentCommand _v7Mg, "MOVE", "V07 bcombat_fnc_suppress must preserve currentCommand MOVE immediately"] call BCT_assertEqual;
sleep 0.25;
[currentCommand _v7Mg, "MOVE", "V07 bcombat_fnc_suppress must preserve currentCommand MOVE during burst"] call BCT_assertEqual;
sleep 0.45;
_v7Mg disableAI "MOVE";
doStop _v7Mg;

// Omitted duration resolves rifleman (1.5s) and MG (4.0s)
private _rifleOmitted = [_v7Rifle, _v7Enemy] call bcombat_fnc_suppress;
[_rifleOmitted, "V07 omitted duration should succeed for rifleman"] call BCT_assertTrue;
private _rifleDur = (_v7Rifle getVariable ["bcombat_lof_suppress_until", 0]) - time;
[_rifleDur > 1.0 && { _rifleDur <= 1.6 }, format ["V07 rifleman omitted duration should resolve ~1.5s (got %1)", _rifleDur]] call BCT_assertTrue;
[_v7Rifle, true] call bcombat_fnc_lof_watch_stop;

// Mode-1 task_fire MG burst: hide _v7Enemy behind wall so mode-1 enters suppressFor,
// verify task stays active past 2.0s and fires live FiredMan shots.
private _v7Wall = createVehicle ["Land_CncWall4_F", [5600, 2030, 0], [], 0, "CAN_COLLIDE"];
_v7Wall setDir 0;
[[_v7Mg, _v7Enemy] call bcombat_fnc_is_visible, "V07 wall should block direct VIEW for mode-1 suppressive burst"] call BCT_assertFalse;

BCT_t9_v7Shots = 0;
private _v7FiredEh = _v7Mg addEventHandler ["FiredMan", { BCT_t9_v7Shots = BCT_t9_v7Shots + 1; }];
_v7Mg setVariable ["bcombat_lof_suppress_until", nil];
private _mgTaskStarted = [_v7Mg, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_v7Enemy, 1]] call bcombat_fnc_task_set;
[_mgTaskStarted, "V07 MG mode-1 task_fire should start"] call BCT_assertTrue;
private _mgState = _v7Mg getVariable ["bcombat_fire_state", createHashMap];
private _mgUntil = [{ _mgState getOrDefault ["suppressActiveUntil", 0] > time }, 2, 0.05] call BCT_waitUntil;
[_mgUntil, "V07 MG mode-1 task_fire should record active suppress deadline"] call BCT_assertTrue;
[(_mgState getOrDefault ["engageUntil", 0]) > (time + 2.5), format ["V07 MG burst should extend engageUntil past 2s (delta=%1)", (_mgState getOrDefault ["engageUntil", 0]) - time]] call BCT_assertTrue;

sleep 2.3;
[[_v7Mg] call bcombat_fnc_task_get_name, "bcombat_fnc_task_fire", "V07 MG 4s suppressive burst should still hold task_fire past 2.0s"] call BCT_assertEqual;
[BCT_t9_v7Shots > 0, format ["V07 MG suppressive burst should emit FiredMan shots (got %1)", BCT_t9_v7Shots]] call BCT_assertTrue;

// Mid-burst assignedTarget change retires owned suppression cleanly
_v7Mg reveal [_v7Enemy2, 4];
_v7Mg doTarget _v7Enemy2;
[{ assignedTarget _v7Mg == _v7Enemy2 }, 2, 0.05] call BCT_waitUntil;
private _retiredOnReassign = [{ isNil { _v7Mg getVariable "bcombat_lof_suppress_until" } }, 2, 0.05] call BCT_waitUntil;
[_retiredOnReassign, "V07 mid-burst assignedTarget change should retire owned suppression"] call BCT_assertTrue;

[_v7Mg] call bcombat_fnc_task_clear;
_v7Mg removeEventHandler ["FiredMan", _v7FiredEh];
BCT_t9_v7Shots = nil;
deleteVehicle _v7Wall;

// ============================================================================
// Cleanup & global restoration
// ============================================================================
{
	if (!isNull _x) then {
		[_x] call bcombat_fnc_task_clear;
		[_x] call bcombat_fnc_suppression_end;
		[_x, true] call bcombat_fnc_lof_watch_stop;
	};
} forEach [_v1Unit, _v2Unit, _v4Cov, _v4Open, _v5Unit, _v6Unit, _v7Mg, _v7Rifle];

bcombat_degradation_distance = _savedDegradeDist;
bcombat_player_positions_until = -1;
bcombat_penalty_bullet = _savedPenaltyBullet;
bcombat_penalty_recovery = _savedPenaltyRecovery;
bcombat_allow_cover = _savedAllowCover;
bcombat_allow_smoke_grenades = _savedAllowSmoke;
bcombat_allow_fire_back = _savedAllowFireBack;
bcombat_allow_suppressive_fire = _savedAllowSuppress;
bcombat_allow_lof_safety = _savedAllowLof;
bcombat_suppressive_fire_duration = _savedSupDur;
bcombat_suppressive_fire_distance = _savedSupDist;
bcombat_dev_mode = _savedDevMode;

[_cleanupItems] call BCT_cleanup;
