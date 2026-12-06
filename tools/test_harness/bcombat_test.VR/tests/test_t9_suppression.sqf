// T9 Contract Tests (V01-V08):
// Proximity suppression (Suppressed + Cause-9 coalescing), three-tier cover classification,
// callback-order-independent reaction choice, cover-sensitive recovery pacing & zero-rate honor,
// native getSuppression calibration, open rifleman return fire (<= 35), and suppressive burst
// targeting, direction & lifetime with and without opt-in T7 LOF safety.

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
// V03: Callback order cannot change the chosen reaction (smoke/cover/return fire enabled)
// ============================================================================
// Live 2.22 probes deliver Cause 9 (unknown proximity) one frame BEFORE Suppressed for the same round.
// Levels straddle the open-rifleman threshold: neutral Cause-9 pressure lands on 35 (direct fire allowed),
// the measured 0.5m pass on 42 (direct fire refused, suppressive fire instead). Both orders must make one
// reaction from the measured level, synchronously once the measured callback has arrived.
private _v3Unit = [west, [5750, 2000, 0], "B_Soldier_F"] call BCT_spawnUnit;
private _v3Enemy = [east, [5750, 2040, 0], "O_Soldier_F"] call BCT_spawnUnit;
_cleanupItems append [_v3Unit, _v3Enemy];

{
    _x allowDamage false;
    _x allowFleeing 0;
    _x disableAI "TARGET";
    _x disableAI "AUTOTARGET";
    _x disableAI "AUTOCOMBAT";
    _x setUnitPos "UP";
} forEach [_v3Unit, _v3Enemy];
removeAllWeapons _v3Enemy;
_v3Enemy disableAI "ALL";
(group _v3Enemy) setCombatMode "BLUE";
(group _v3Unit) setCombatMode "BLUE";
(group _v3Unit) setBehaviour "COMBAT";

_v3Unit setDir (_v3Unit getDir _v3Enemy);
_v3Unit doWatch (ASLToAGL (eyePos _v3Enemy));
[_v3Unit, 8] call BCT_waitUnitInit;
[_v3Enemy, 8] call BCT_waitUnitInit;
[{ ((_v3Unit targetKnowledge _v3Enemy) select 2) >= 0 && { [_v3Unit, _v3Enemy] call bcombat_fnc_is_visible } }, 6, 0.1] call BCT_waitUntil;
_v3Unit reveal [_v3Enemy, 4];
_v3Unit setUnitCombatMode "YELLOW";
_v3Unit setSkill ["general", 1];

bcombat_allow_cover = true;
bcombat_allow_smoke_grenades = true;
bcombat_allow_fire_back = true;
bcombat_allow_suppressive_fire = true;
bcombat_allow_lof_safety = false;
bcombat_suppressive_fire_distance = [20, 300];
bcombat_penalty_bullet = 6;

// Runs _trials bullet windows in one atomic block; _order 0 = Cause 9 first, 1 = Suppressed first.
// Returns [mode-2 return fire, suppressive fire, cover moves, levels seen after both callbacks].
private _v3Run = {
    params ["_order", "_trials"];
    // Counter names must not collide with locals of the reaction chain (dynamic scoping; react_cover has _cover).
    private _v3CntM2 = 0;
    private _v3CntSup = 0;
    private _v3CntCov = 0;
    private _v3Levels = [];
    isNil {
        private _origTaskSet = bcombat_fnc_task_set;
        private _origSup = bcombat_fnc_suppress;
        bcombat_fnc_task_set = {
            params ["", "_name", "", "_args"];
            if (_name == "bcombat_fnc_task_fire" && { (_args param [1, 0]) == 2 }) then { _v3CntM2 = _v3CntM2 + 1; };
            if (_name == "bcombat_fnc_task_move_to_cover") then { _v3CntCov = _v3CntCov + 1; };
            true
        };
        bcombat_fnc_suppress = { _v3CntSup = _v3CntSup + 1; true };
        (group _v3Unit) setCombatMode "YELLOW";
        for "_t" from 1 to _trials do {
            [_v3Unit] call bcombat_fnc_suppression_end;
            _v3Unit setVariable ["bcombat_skill", 0];
            _v3Unit setVariable ["bcombat_suppression_level", 30];
            _v3Unit setVariable ["bcombat_suppression_time", -999];
            _v3Unit setVariable ["bcombat_return_fire_checktime", -100];
            _v3Unit setVariable ["bcombat_move_to_cover_checktime", -999];
            _v3Unit setVariable ["bcombat_smoke_grenades_checktime", -999];
            if (_order == 0) then {
                [_v3Unit, _v3Enemy, getPosATL _v3Enemy] call bcombat_fnc_bullet_incoming;
                [_v3Unit, 0.5, _v3Enemy, _v3Enemy, objNull, "B_65x39_Caseless"] call bcombat_fnc_eh_suppressed;
            } else {
                [_v3Unit, 0.5, _v3Enemy, _v3Enemy, objNull, "B_65x39_Caseless"] call bcombat_fnc_eh_suppressed;
                [_v3Unit, _v3Enemy, getPosATL _v3Enemy] call bcombat_fnc_bullet_incoming;
            };
            _v3Levels pushBackUnique (_v3Unit getVariable ["bcombat_suppression_level", -1]);
        };
        (group _v3Unit) setCombatMode "BLUE";
        bcombat_fnc_task_set = _origTaskSet;
        bcombat_fnc_suppress = _origSup;
    };
    [_v3CntM2, _v3CntSup, _v3CntCov, _v3Levels]
};

// Sanity: neutral Cause-9 pressure alone sits on the direct-fire side of the threshold.
private _v3Neutral = -1;
isNil {
    [_v3Unit] call bcombat_fnc_suppression_end;
    _v3Unit setVariable ["bcombat_skill", 0];
    _v3Unit setVariable ["bcombat_suppression_level", 30];
    _v3Unit setVariable ["bcombat_suppression_time", -999];
    [_v3Unit, _v3Enemy, getPosATL _v3Enemy] call bcombat_fnc_bullet_incoming;
    _v3Neutral = _v3Unit getVariable ["bcombat_suppression_level", -1];
    [_v3Unit] call bcombat_fnc_suppression_end;
};
[_v3Neutral <= 35, format ["V03 fixture: unknown-proximity Cause 9 should leave level <= 35 (got %1)", _v3Neutral]] call BCT_assertTrue;

private _v3Trials = 12;
([0, _v3Trials] call _v3Run) params ["_v3M2A", "_v3SupA", "_v3CovA", "_v3LvlA"];
([1, _v3Trials] call _v3Run) params ["_v3M2B", "_v3SupB", "_v3CovB", "_v3LvlB"];

[_v3LvlA, _v3LvlB, "V03 both callback orders should settle on the same measured level"] call BCT_assertEqual;
[(_v3LvlA param [0, -1]) > 35 && { (_v3LvlA param [0, -1]) <= 50 }, format ["V03 fixture: measured 0.5m pass should land in (35, 50] (got %1)", _v3LvlA]] call BCT_assertTrue;
[_v3M2A, 0, "V03 Cause9->Suppressed must not choose direct return fire from the unknown-proximity level"] call BCT_assertEqual;
[_v3M2B, 0, "V03 Suppressed->Cause9 must not choose direct return fire above the open-rifleman threshold"] call BCT_assertEqual;
[_v3SupA + _v3CovA, _v3Trials, format ["V03 Cause9->Suppressed should make exactly one reaction per window by the measured callback (sup=%1 cover=%2)", _v3SupA, _v3CovA]] call BCT_assertEqual;
[_v3SupB + _v3CovB, _v3Trials, format ["V03 Suppressed->Cause9 should make exactly one reaction per window (sup=%1 cover=%2)", _v3SupB, _v3CovB]] call BCT_assertEqual;

// Cause 9 with no Suppressed follow-up (e.g. a pass outside the Suppressed radius) still reacts once, promptly.
BCT_t9_v3Reacts = 0;
BCT_t9_v3Unit = _v3Unit;
BCT_t9_v3OrigTaskSet = bcombat_fnc_task_set;
BCT_t9_v3OrigSup = bcombat_fnc_suppress;
// Swallow every task for the V03 unit (so no real task blocks the reaction) and count reaction dispatches only.
bcombat_fnc_task_set = {
    params ["_bctU", "_bctName", "", "_bctArgs"];
    if (_bctU != BCT_t9_v3Unit) exitWith { _this call BCT_t9_v3OrigTaskSet };
    if ((_bctName == "bcombat_fnc_task_fire" && { (_bctArgs param [1, 0]) == 2 }) || { _bctName == "bcombat_fnc_task_move_to_cover" }) then {
        BCT_t9_v3Reacts = BCT_t9_v3Reacts + 1;
    };
    true
};
bcombat_fnc_suppress = {
    if ((_this param [0, objNull]) == BCT_t9_v3Unit) exitWith { BCT_t9_v3Reacts = BCT_t9_v3Reacts + 1; true };
    _this call BCT_t9_v3OrigSup
};
(group _v3Unit) setCombatMode "YELLOW";
private _v3FbStart = diag_tickTime;
isNil {
    [_v3Unit] call bcombat_fnc_suppression_end;
    _v3Unit setVariable ["bcombat_skill", 0];
    _v3Unit setVariable ["bcombat_suppression_level", 30];
    _v3Unit setVariable ["bcombat_suppression_time", -999];
    _v3Unit setVariable ["bcombat_return_fire_checktime", -100];
    _v3Unit setVariable ["bcombat_move_to_cover_checktime", -999];
    _v3Unit setVariable ["bcombat_smoke_grenades_checktime", -999];
    [_v3Unit, _v3Enemy, getPosATL _v3Enemy] call bcombat_fnc_bullet_incoming;
};
private _v3FbReacted = [{ BCT_t9_v3Reacts > 0 }, 1.5, 0.02] call BCT_waitUntil;
private _v3FbLatency = diag_tickTime - _v3FbStart;
sleep 0.4;
[_v3FbReacted && { _v3FbLatency <= 0.75 }, format ["V03 Cause 9 alone should still react within the proximity grace (latency=%1)", _v3FbLatency]] call BCT_assertTrue;
[BCT_t9_v3Reacts, 1, "V03 Cause 9 alone should react exactly once"] call BCT_assertEqual;

// Sustained Cause-9-only stream (> 0.10 s timeout, < 0.25 s grace): new windows must flush the
// pending unreacted window rather than starving bullet_react until the burst stops.
BCT_t9_v3Reacts = 0;
isNil {
    [_v3Unit] call bcombat_fnc_suppression_end;
    _v3Unit setVariable ["bcombat_skill", 0];
    _v3Unit setVariable ["bcombat_suppression_level", 30];
    _v3Unit setVariable ["bcombat_suppression_time", -999];
    _v3Unit setVariable ["bcombat_return_fire_checktime", -100];
    _v3Unit setVariable ["bcombat_move_to_cover_checktime", -999];
    _v3Unit setVariable ["bcombat_smoke_grenades_checktime", -999];
};
for "_s" from 1 to 8 do {
    [_v3Unit, _v3Enemy, getPosATL _v3Enemy] call bcombat_fnc_bullet_incoming;
    sleep 0.12;
};
private _v3StreamReactsAtStop = BCT_t9_v3Reacts;
[_v3StreamReactsAtStop > 0, format ["V03 sustained Cause-9-only stream must react during burst (got %1)", _v3StreamReactsAtStop]] call BCT_assertTrue;
sleep 0.35;

// Cause 9 followed by a measured Suppressed event after the throttle timeout (> 0.10 s) must
// supersede the pending unmeasured window and react once, not twice.
BCT_t9_v3Reacts = 0;
isNil {
    [_v3Unit] call bcombat_fnc_suppression_end;
    _v3Unit setVariable ["bcombat_skill", 0];
    _v3Unit setVariable ["bcombat_suppression_level", 30];
    _v3Unit setVariable ["bcombat_suppression_time", -999];
    _v3Unit setVariable ["bcombat_return_fire_checktime", -100];
    _v3Unit setVariable ["bcombat_move_to_cover_checktime", -999];
    _v3Unit setVariable ["bcombat_smoke_grenades_checktime", -999];
    [_v3Unit, _v3Enemy, getPosATL _v3Enemy] call bcombat_fnc_bullet_incoming;
    _v3Unit setVariable ["bcombat_suppression_time", time - bcombat_incoming_bullet_timeout - 0.02];
    [_v3Unit, 0.5, _v3Enemy, _v3Enemy, objNull, "B_65x39_Caseless"] call bcombat_fnc_eh_suppressed;
};
sleep 0.35;
[BCT_t9_v3Reacts, 1, "V03 late Suppressed after Cause 9 should react once, not double-fire"] call BCT_assertEqual;

(group _v3Unit) setCombatMode "BLUE";
bcombat_fnc_task_set = BCT_t9_v3OrigTaskSet;
bcombat_fnc_suppress = BCT_t9_v3OrigSup;
BCT_t9_v3Reacts = nil;
BCT_t9_v3Unit = nil;
BCT_t9_v3OrigTaskSet = nil;
BCT_t9_v3OrigSup = nil;
bcombat_allow_cover = false;
bcombat_allow_smoke_grenades = false;
bcombat_allow_fire_back = false;
bcombat_penalty_bullet = 3;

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

// Low wall: recovery must agree with incoming-fire classification for the soldier's current posture.
// Standing above a 0.91m bag fence is exposed for both; prone behind it is hard cover for both.
private _v4LowWall = createVehicle ["Land_BagFence_Long_F", _v4Open getPos [2.0, _v4Open getDir _v4Enemy], [], 0, "CAN_COLLIDE"];
_v4LowWall setDir (_v4Open getDir _v4Enemy);
_v4Open reveal [_v4Enemy, 4];
_v4Open setUnitPos "UP";
[{ stance _v4Open == "STAND" }, 4, 0.1] call BCT_waitUntil;
private _lowStandTier = ([_v4Open, _v4Enemy] call bcombat_fnc_classify_cover) select 0;
private _lowStandFactor = [_v4Open] call bcombat_fnc_suppression_recovery_factor;
[_lowStandTier, "exposed", "V04 standing behind a low wall should take incoming fire as exposed"] call BCT_assertEqual;
[_lowStandFactor < 1.35, format ["V04 standing behind a low wall must not earn the hard-cover recovery bonus (got %1)", _lowStandFactor]] call BCT_assertTrue;

_v4Open setUnitPos "DOWN";
// stance flips at the start of the transition; wait until the aim point has actually come down.
private _v4Prone = [{ stance _v4Open == "PRONE" && { (((aimPos _v4Open) select 2) - ((getPosASL _v4Open) select 2)) < 0.6 } }, 6, 0.1] call BCT_waitUntil;
[_v4Prone, "V04 open unit should reach PRONE behind the low wall"] call BCT_assertTrue;
private _lowProneTier = ([_v4Open, _v4Enemy] call bcombat_fnc_classify_cover) select 0;
private _lowProneFactor = [_v4Open] call bcombat_fnc_suppression_recovery_factor;
private _v4ProneDiag = format ["aimH=%1 aimToWall=%2 inCover=%3", ((aimPos _v4Open) select 2) - ((getPosASL _v4Open) select 2), (aimPos _v4Open) distance2D (getPosASL _v4LowWall), [_v4Open, ([_v4Open, _v4Enemy] call bcombat_fnc_get_threat_anchor) select 1, _v4Enemy] call bcombat_fnc_unit_in_cover];
[_lowProneTier, "hard", "V04 prone behind a low wall should take incoming fire as hard cover " + _v4ProneDiag] call BCT_assertEqual;
[_lowProneFactor, 1.35, 0.01, "V04 prone behind a low wall should earn the hard-cover recovery bonus"] call BCT_assertNear;
_v4Open setUnitPos "UP";
deleteVehicle _v4LowWall;

// Recovery pacing (default rate 2, skill 0.5, unhurt): neutral context keeps pre-T9 pacing of 1 point per
// 1s tick (100 -> 0 in 100 ticks); cover context only scales it (hard ~75, exposed ~134).
private _v4Ticks = {
    params ["_factor", "_from", "_to"];
    private _ticks = 0;
    isNil {
        private _origFactor = bcombat_fnc_suppression_recovery_factor;
        bcombat_fnc_suppression_recovery_factor = compile str _factor;
        _v4Open setVariable ["bcombat_skill", 0.5];
        _v4Open setVariable ["bcombat_suppression_level", _from];
        _v4Open setVariable ["bcombat_suppression_recover_rem", 0];
        while { (_v4Open getVariable ["bcombat_suppression_level", 0]) > _to && { _ticks < 1000 } } do {
            [_v4Open] call bcombat_fnc_suppression_recover;
            _ticks = _ticks + 1;
        };
        bcombat_fnc_suppression_recovery_factor = _origFactor;
    };
    _ticks
};
bcombat_penalty_recovery = 2;
private _clrHard = [1.35, 100, 0] call _v4Ticks;
private _clrNeutral = [1.0, 100, 0] call _v4Ticks;
private _clrExposed = [0.75, 100, 0] call _v4Ticks;
[_clrNeutral, 100, 1, "V04 neutral recovery from 100 should match pre-T9 pacing (~100 ticks)"] call BCT_assertNear;
[_clrHard < _clrNeutral && { _clrNeutral < _clrExposed }, format ["V04 recovery should order hard (%1) < neutral (%2) < exposed (%3)", _clrHard, _clrNeutral, _clrExposed]] call BCT_assertTrue;
[_clrHard <= 76 && { _clrExposed <= 135 }, format ["V04 cover should scale recovery time only by its factor (hard=%1 exposed=%2)", _clrHard, _clrExposed]] call BCT_assertTrue;
// Time to useful action: sustained pressure (100) to the open-rifleman return-fire threshold (35), and a short
// burst (20) to the cover-decision threshold (5), per cover context.
diag_log format [
    "[BCOMBAT_TEST] INFO T9 recovery ticks clear100 hard=%1 neutral=%2 exposed=%3 | 100->35 hard=%4 neutral=%5 exposed=%6 | 20->5 hard=%7 neutral=%8 exposed=%9",
    _clrHard, _clrNeutral, _clrExposed,
    [1.35, 100, 35] call _v4Ticks, [1.0, 100, 35] call _v4Ticks, [0.75, 100, 35] call _v4Ticks,
    [1.35, 20, 5] call _v4Ticks, [1.0, 20, 5] call _v4Ticks, [0.75, 20, 5] call _v4Ticks
];
[_v4Open] call bcombat_fnc_suppression_end;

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
	[_v6Unit, "move"] call bcombat_fnc_owner_release;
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
[_v6Unit, "move"] call bcombat_fnc_owner_release;
_v6Unit setPosATL [5550, 2000, 0];

// Return fire keeps its random 100 > level roll (~14% refusal at this level), so allow a few windows.
for "_try" from 1 to 4 do {
	isNil {
		[_v6Unit] call bcombat_fnc_task_clear;
		[_v6Unit] call bcombat_fnc_suppression_end;
		_v6Unit setVariable ["bcombat_suppression_level", 10];
		_v6Unit setVariable ["bcombat_suppression_time", -999];
		_v6Unit setVariable ["bcombat_return_fire_checktime", -100];
		bcombat_allow_cover = false;
		(group _v6Unit) setCombatMode "YELLOW";
		[_v6Unit, _v6Enemy, getPosATL _v6Enemy, 0.5] call bcombat_fnc_bullet_incoming;
		(group _v6Unit) setCombatMode "BLUE";
	};
	if (([_v6Unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire") exitWith {};
};
[[_v6Unit] call bcombat_fnc_task_get_name, "bcombat_fnc_task_fire", "V06 rejected cover should allow open rifleman return fire"] call BCT_assertEqual;
[_v6Unit] call bcombat_fnc_task_clear;
deleteVehicle _v6Wall;

// Earlier fixtures' enemies are no longer needed. Remove them so the engine cannot assign them to the V07/V08
// shooters mid-burst (a different assigned target correctly retires an owned burst).
{ deleteVehicle _x; } forEach [_v1Enemy1, _v1Enemy2, _v2Shooter, _v3Enemy, _v4Enemy, _v6Enemy];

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

private _v7SupDiag = {
	params ["_u", "_e"];
	format [
		"ai=%1 canFire=%2 mayFire=%3 busy=%4 cmd=%5 asg=%6 atk=%7 knowledge=%8 visible=%9",
		[_u] call bcombat_fnc_is_ai_unit, canFire _u, [_u] call bcombat_fnc_may_open_fire, [_u] call bcombat_fnc_is_command_busy,
		currentCommand _u, assignedTarget _u, getAttackTarget _u, [_u, _e] call bcombat_fnc_get_target_knowledge, [_u, _e] call bcombat_fnc_is_visible
	]
};

// Keep the reassignment target out of play (captive = not engageable) until the reassignment step,
// so every round fired before it belongs to the bCombat burst rather than autonomous fire at a visible enemy.
_v7Enemy2 setCaptive true;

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

// Mode-1 task_fire MG burst on an enemy who was seen and then walked behind existing cover.
// The engine only fires at a target it judges engageable: cover spawned in front of a stationary enemy draws
// no fire at all, while an enemy who ducks behind cover keeps drawing fire at his last seen position.
// The shooter is in COMBAT as in a real firefight: in AWARE the engine lowers the weapon about half the
// time once the target disappears, and the burst then fires nothing.
(group _v7Mg) setBehaviour "COMBAT";
private _v7Wall = createVehicle ["Land_CncWall4_F", [5600, 2062.5, 0], [], 0, "CAN_COLLIDE"];
_v7Wall setDir 0;
_v7Enemy enableAI "ALL";
{ _v7Enemy disableAI _x; } forEach ["TARGET", "AUTOTARGET", "AUTOCOMBAT", "FSM", "SUPPRESSION", "COVER"];
(group _v7Enemy) setBehaviour "CARELESS";

// Puts _v7Enemy in the open beside the wall, waits until _shooter sees him, then walks him behind it.
// Returns true once he is both out of view and behind hard cover from _shooter.
private _v7Duck = {
	params ["_shooter"];
	_v7Enemy setPosATL [5607, 2065, 0];
	private _seen = [{ [_shooter, _v7Enemy] call bcombat_fnc_is_visible }, 4, 0.05] call BCT_waitUntil;
	_shooter reveal [_v7Enemy, 4];
	// Let the shooter start engaging before he moves: post-hide fire continues an engagement in progress.
	sleep 1.0;
	_v7Enemy doMove [5600, 2065.5, 0];
	_seen && {
		[{
			!([_shooter, _v7Enemy] call bcombat_fnc_is_visible)
				&& { [aimPos _shooter, aimPos _v7Enemy, _shooter, _v7Enemy] call bcombat_fnc_is_hard_occluded }
		}, 15, 0.05] call BCT_waitUntil
	}
};

private _v7Hid = [_v7Mg] call _v7Duck;
[_v7Hid, "V07 fixture: enemy should be seen in the open, then walk out of view behind the wall"] call BCT_assertTrue;

BCT_t9_v7Shots = 0;
private _v7FiredEh = _v7Mg addEventHandler ["FiredMan", { BCT_t9_v7Shots = BCT_t9_v7Shots + 1; }];
_v7Mg setVariable ["bcombat_lof_suppress_until", nil];
private _mgTaskStarted = [_v7Mg, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_v7Enemy, 1]] call bcombat_fnc_task_set;
[_mgTaskStarted, "V07 MG mode-1 task_fire should start"] call BCT_assertTrue;
private _mgState = _v7Mg getVariable ["bcombat_fire_state", createHashMap];
private _mgUntil = [{ _mgState getOrDefault ["suppressActiveUntil", 0] > time }, 2, 0.05] call BCT_waitUntil;
[_mgUntil, "V07 MG mode-1 task_fire should record active suppress deadline"] call BCT_assertTrue;
private _v7Burst = _v7Mg getVariable ["bcombat_suppress_burst", []];
private _v7End = _v7Burst param [1, 0];
[(_v7Burst param [0, objNull]) == _v7Enemy && { _v7End > (time + 2.5) }, format ["V07 MG should own a ~4s burst on the hidden enemy (burst=%1 now=%2)", _v7Burst, time]] call BCT_assertTrue;

sleep 2.3;
[[_v7Mg] call bcombat_fnc_task_get_name, "bcombat_fnc_task_fire", "V07 MG 4s suppressive burst should still hold task_fire past 2.0s"] call BCT_assertEqual;
// Engine fire after the target hides is not guaranteed (it ends some bursts early or skips them), so V07
// logs the count and V08 checks the burst's rounds with retries.
diag_log format ["[BCOMBAT_TEST] INFO T9 V07 T7-on hidden burst rounds=%1", BCT_t9_v7Shots];

// Mid-burst assignedTarget change retires owned suppression well before the burst's own deadline (T7 on).
_v7Enemy2 setCaptive false;
_v7Mg reveal [_v7Enemy2, 4];
_v7Mg doTarget _v7Enemy2;
[{ assignedTarget _v7Mg == _v7Enemy2 }, 2, 0.05] call BCT_waitUntil;
private _v7Reassigned = time;
private _retiredOnReassign = [{ isNil { _v7Mg getVariable "bcombat_lof_suppress_until" } && { isNil { _v7Mg getVariable "bcombat_suppress_burst" } } }, 1, 0.05] call BCT_waitUntil;
[_retiredOnReassign && { time < (_v7End - 0.5) }, format ["V07 mid-burst reassignment should retire the burst promptly (retired=%1 after=%2s left=%3s)", _retiredOnReassign, time - _v7Reassigned, _v7End - time]] call BCT_assertTrue;

[_v7Mg] call bcombat_fnc_task_clear;
_v7Mg removeEventHandler ["FiredMan", _v7FiredEh];
BCT_t9_v7Shots = nil;

// ============================================================================
// V08: Shipped defaults (T7 LOF safety OFF): burst direction, prompt retirement on reassignment & hold fire
// ============================================================================
bcombat_allow_lof_safety = false;
_v7Enemy2 setCaptive true;
_v7Mg forgetTarget _v7Enemy2;
private _v8AngDiff = { params ["_a", "_b"]; abs ((((_a - _b) + 540) mod 360) - 180) };

_v7Mg doTarget objNull;
_v7Mg doWatch objNull;
private _v8Cleared = [{ isNull (assignedTarget _v7Mg) }, 2, 0.05] call BCT_waitUntil;
[_v8Cleared, "V08 MG should start with no assigned target"] call BCT_assertTrue;

// suppressFor takes no target, so record the barrel bearing of every shot to observe where the burst goes.
BCT_t9_v8Shots = [];
private _v8FiredEh = _v7Mg addEventHandler ["FiredMan", {
	params ["_u", "_w"];
	private _wd = _u weaponDirection _w;
	BCT_t9_v8Shots pushBack [time, (_wd select 0) atan2 (_wd select 1)];
}];

// Mode-1 case: the target is assigned while visible in the open, then walks behind the wall. The engine
// sometimes ends or skips the post-hide burst on its own, so allow up to four ducks to observe one.
private _v8BrgOld = 0;
private _v8End = 0;
private _v8BurstShots = [];
private _v8Attempts = 0;
private _v8Owned = false;
for "_try" from 1 to 4 do {
	_v8Attempts = _try;
	[_v7Mg] call bcombat_fnc_task_clear;
	[_v7Mg] call bcombat_fnc_lof_retire_suppress;
	_v7Enemy setPosATL [5607, 2065, 0];
	_v7Mg reveal [_v7Enemy, 4];
	_v7Mg doTarget _v7Enemy;
	[{ assignedTarget _v7Mg == _v7Enemy }, 2, 0.05] call BCT_waitUntil;
	BCT_t9_v8Shots = [];
	private _hid = [_v7Mg] call _v7Duck;
	private _preHide = count BCT_t9_v8Shots;
	[_hid, "V08 fixture: enemy should be seen in the open, then walk out of view behind the wall"] call BCT_assertTrue;

	BCT_t9_v8Shots = [];
	_v8BrgOld = _v7Mg getDir _v7Enemy;
	_v7Mg setVariable ["bcombat_lof_suppress_until", nil];
	private _started = [_v7Mg, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_v7Enemy, 1]] call bcombat_fnc_task_set;
	[_started, "V08 MG mode-1 task_fire should start with T7 off"] call BCT_assertTrue;
	_v8Owned = [{ ((_v7Mg getVariable ["bcombat_suppress_burst", []]) param [0, objNull]) == _v7Enemy }, 2, 0.05] call BCT_waitUntil;
	_v8End = (_v7Mg getVariable ["bcombat_suppress_burst", []]) param [1, 0];
	sleep 1.6;
	_v8BurstShots = +BCT_t9_v8Shots;
	private _wd = _v7Mg weaponDirection (primaryWeapon _v7Mg);
	diag_log format ["[BCOMBAT_TEST] INFO T9 V08 try=%1 hid=%2 preHide=%3 rounds=%4 beh=%5 ammo=%6 pitch=%7 enemyPos=%8 asg=%9 atk=%10 task=%11",
		_try, _hid, _preHide, count _v8BurstShots, behaviour _v7Mg, _v7Mg ammo (primaryWeapon _v7Mg), round ((_wd select 2) atan2 (vectorMagnitude [_wd select 0, _wd select 1, 0])),
		getPosATL _v7Enemy apply { round _x }, assignedTarget _v7Mg, getAttackTarget _v7Mg, [_v7Mg] call bcombat_fnc_task_get_name];
	if (count _v8BurstShots >= 2) exitWith {};
};
private _v8BrgNew = _v7Mg getDir _v7Enemy2;
[([_v8BrgOld, _v8BrgNew] call _v8AngDiff) > 15, format ["V08 fixture: old and new targets should be angularly distinct (%1 vs %2)", _v8BrgOld, _v8BrgNew]] call BCT_assertTrue;
[_v8Owned, "V08 MG should own a suppressive burst on the hidden enemy with T7 off"] call BCT_assertTrue;
[isNil { _v7Mg getVariable "bcombat_lof_watch" }, "V08 T7-off burst should not register the LOF watcher"] call BCT_assertTrue;

// suppressFor has no target operand, so check where the burst's rounds actually go.
private _v8OnOld = { ([_x select 1, _v8BrgOld] call _v8AngDiff) <= 8 } count _v8BurstShots;
diag_log format ["[BCOMBAT_TEST] INFO T9 hidden mode-1 burst attempts=%1 rounds=%2 onBearing=%3 bearings=%4 target=%5", _v8Attempts, count _v8BurstShots, _v8OnOld, _v8BurstShots apply { round (_x select 1) }, round _v8BrgOld];
[count _v8BurstShots >= 2, format ["V08 burst should keep firing at the enemy who ducked behind cover (rounds=%1 after %2 attempts)", count _v8BurstShots, _v8Attempts]] call BCT_assertTrue;
[_v8OnOld, count _v8BurstShots, format ["V08 every burst round should go toward the hidden enemy (on-bearing %1 of %2, bearing %3)", _v8OnOld, count _v8BurstShots, _v8BrgOld]] call BCT_assertEqual;

// Reassignment mid-burst: retire the burst and release the task hold before the original deadline.
_v7Enemy2 setCaptive false;
_v7Mg reveal [_v7Enemy2, 4];
_v7Mg doTarget _v7Enemy2;
private _v8Asg = [{ assignedTarget _v7Mg == _v7Enemy2 }, 1.5, 0.02] call BCT_waitUntil;
[_v8Asg, "V08 engine should confirm the new assigned target"] call BCT_assertTrue;
private _v8Reassigned = time;
private _v8Retired = [{ isNil { _v7Mg getVariable "bcombat_suppress_burst" } && { isNil { _v7Mg getVariable "bcombat_lof_suppress_until" } } }, 1, 0.02] call BCT_waitUntil;
private _v8RetiredAt = time;
[_v8Retired && { (_v8RetiredAt - _v8Reassigned) <= 0.5 }, format ["V08 T7-off reassignment should retire the burst within 0.5s (retired=%1 after=%2s)", _v8Retired, _v8RetiredAt - _v8Reassigned]] call BCT_assertTrue;
[_v8RetiredAt < (_v8End - 1.0), format ["V08 retirement should land well before the original deadline (%1s left)", _v8End - _v8RetiredAt]] call BCT_assertTrue;
// A new task_fire on the newly assigned enemy may start within one frame of the release, so wait for the
// hold on the old enemy to end rather than for task_fire as a whole.
private _v8Released = [{
	([_v7Mg] call bcombat_fnc_task_get_name) != "bcombat_fnc_task_fire"
		|| { ((_v7Mg getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["enemy", objNull]) != _v7Enemy }
}, 2.5, 0.02] call BCT_waitUntil;
[_v8Released && { time < _v8End }, format ["V08 task_fire should stop holding on the old enemy for the retired burst before its deadline (released=%1 left=%2s)", _v8Released, _v8End - time]] call BCT_assertTrue;

sleep 1.0;
// The engine may keep engaging the hidden enemy on its own after bCombat's burst is retired, so rounds
// toward the old bearing are logged rather than asserted; the retirement contract is asserted above.
private _v8LateOld = { (_x select 0) > (_v8RetiredAt + 0.3) && { ([_x select 1, _v8BrgOld] call _v8AngDiff) <= 8 } } count BCT_t9_v8Shots;
diag_log format ["[BCOMBAT_TEST] INFO T9 V08 rounds toward old target after retirement=%1", _v8LateOld];

[_v7Mg] call bcombat_fnc_task_clear;
_v7Mg removeEventHandler ["FiredMan", _v8FiredEh];
BCT_t9_v8Shots = nil;
_v7Mg doTarget objNull;
_v7Mg doWatch objNull;

// Withdrawn firing permission mid-burst (standalone burst, no task) retires promptly with T7 off.
// Take the reassignment target back out of play so the rifleman is not engaging it when the burst starts.
_v7Enemy2 setCaptive true;
_v7Rifle forgetTarget _v7Enemy2;
_v7Rifle doTarget objNull;
[{ isNull (assignedTarget _v7Rifle) }, 2, 0.05] call BCT_waitUntil;
_v7Rifle reveal [_v7Enemy, 4];
(group _v7Rifle) setCombatMode "YELLOW";
private _v8RifleDiag = [_v7Rifle, _v7Enemy] call _v7SupDiag;
private _v8RifleOk = [_v7Rifle, _v7Enemy, 3] call bcombat_fnc_suppress;
[_v8RifleOk, "V08 rifleman standalone 3s burst should start with T7 off: " + _v8RifleDiag] call BCT_assertTrue;
private _v8RifleEnd = (_v7Rifle getVariable ["bcombat_suppress_burst", []]) param [1, 0];
sleep 0.4;
(group _v7Rifle) setCombatMode "BLUE";
private _v8Hold = time;
private _v8RifleRetired = [{ isNil { _v7Rifle getVariable "bcombat_suppress_burst" } && { isNil { _v7Rifle getVariable "bcombat_lof_suppress_until" } } }, 1, 0.02] call BCT_waitUntil;
[_v8RifleRetired && { (time - _v8Hold) <= 0.5 } && { time < (_v8RifleEnd - 1.5) }, format ["V08 hold-fire should retire a T7-off burst promptly (retired=%1 after=%2s left=%3s)", _v8RifleRetired, time - _v8Hold, _v8RifleEnd - time]] call BCT_assertTrue;
_v7Rifle doTarget objNull;
_v7Rifle doWatch objNull;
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
} forEach [_v1Unit, _v2Unit, _v3Unit, _v4Cov, _v4Open, _v5Unit, _v6Unit, _v7Mg, _v7Rifle];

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
