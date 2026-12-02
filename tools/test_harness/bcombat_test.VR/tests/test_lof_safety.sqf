// T7 Friendly Line-of-Fire (LOF) Corridor Gate & Experimental Micro-Sidestep Test Suite

private _savedDegrade = bcombat_degradation_distance;
private _savedLofSafety = bcombat_allow_lof_safety;
private _savedLofSidestep = bcombat_allow_lof_sidestep;
private _savedSupFire = bcombat_allow_suppressive_fire;
private _savedSupDist = +bcombat_suppressive_fire_distance;
private _savedSupDur = +bcombat_suppressive_fire_duration;
private _savedFireBack = bcombat_allow_fire_back;
private _savedFireBackGrp = bcombat_allow_fire_back_group;
private _savedCqb = bcombat_cqb_radar;
private _savedAllowCover = bcombat_allow_cover;
private _savedAllowSmoke = bcombat_allow_smoke_grenades;
private _savedWestInd = west getFriend independent;
private _savedIndWest = independent getFriend west;

bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_lof_safety = true;
bcombat_allow_lof_sidestep = false;
bcombat_allow_cover = false;
bcombat_allow_smoke_grenades = false;

private _cleanupObjs = [];
private _cleanupUnits = [];

// =========================================================================
// 1. Geometry, Radius Scaling, Vertical Separation & Entity Classification
// =========================================================================
private _geoGrp = createGroup [west, true];
private _shooter = _geoGrp createUnit ["B_Soldier_AR_F", [4200, 4200, 0], [], 0, "NONE"];
private _mate = _geoGrp createUnit ["B_Soldier_F", [4215, 4220, 0], [], 0, "NONE"];
private _enemy = [east, [4200, 4250, 0]] call BCT_spawnUnit;
private _allyOtherGrp = [west, [4225, 4220, 0]] call BCT_spawnUnit;
private _civ = [civilian, [4235, 4220, 0]] call BCT_spawnUnit;
private _ind = [independent, [4245, 4220, 0]] call BCT_spawnUnit;
_cleanupUnits append [_shooter, _mate, _enemy, _allyOtherGrp, _civ, _ind];

{
	_x allowDamage false;
	_x allowFleeing 0;
	_x setUnitPos "UP";
	(group _x) setCombatMode "BLUE";
} forEach [_shooter, _mate, _enemy, _allyOtherGrp, _civ, _ind];
{ removeAllWeapons _x; _x disableAI "ALL"; } forEach [_mate, _enemy, _allyOtherGrp, _civ, _ind];
{ _shooter disableAI _x; } forEach ["MOVE", "PATH", "AUTOCOMBAT", "FSM"];
_shooter setDir 0;
_shooter doWatch (ASLToAGL (eyePos _enemy));
[_shooter, 8] call BCT_waitUnitInit;
[_mate, 8] call BCT_waitUnitInit;
_shooter reveal [_enemy, 4];
_shooter setVariable ["bcombat_suppression_level", 0];
_shooter setSkill ["aimingAccuracy", 0.6];

// Clear baseline
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "clear direct corridor should pass"] call BCT_assertTrue;
[[_shooter, _enemy, true, _enemy] call bcombat_fnc_is_lof_clear, "clear suppressive corridor should pass"] call BCT_assertTrue;

// On-axis standing squadmate at 20m
_mate setPosATL [4200, 4220, 0];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "on-axis squadmate at 20m should block direct LOF"] call BCT_assertFalse;
[[_shooter, _enemy, true, _enemy] call bcombat_fnc_is_lof_clear, "on-axis squadmate at 20m should block suppressive LOF"] call BCT_assertFalse;

// Master toggle disabled fast-path
bcombat_allow_lof_safety = false;
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "bcombat_allow_lof_safety=false should bypass LOF check"] call BCT_assertTrue;
bcombat_allow_lof_safety = true;

// Near-line 0.9m lateral offset at 20m (exact FIRE ray misses, direct corridor r_safe=1.15m catches!)
_mate setPosATL [4200.9, 4220, 0];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "0.9m near-line ally at 20m should block direct corridor (r=1.15m)"] call BCT_assertFalse;
[[_shooter, _enemy, true, _enemy] call bcombat_fnc_is_lof_clear, "0.9m near-line ally at 20m should block suppressive corridor"] call BCT_assertFalse;

// 1.6m lateral offset at 20m: clears direct (1.15m) but blocks suppressive (2.70m)
_mate setPosATL [4201.6, 4220, 0];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "1.6m offset at 20m should clear direct corridor (r=1.15m)"] call BCT_assertTrue;
[[_shooter, _enemy, true, _enemy] call bcombat_fnc_is_lof_clear, "1.6m offset at 20m should block wider suppressive corridor (r=2.70m)"] call BCT_assertFalse;

// Near-muzzle abreast squadmate (1.5m lateral, 0.25m forward): must NOT false-block either direct or suppressive
_mate setPosATL [4201.5, 4200.25, 0];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "abreast squadmate 1.5m to side should clear direct LOF"] call BCT_assertTrue;
[[_shooter, _enemy, true, _enemy] call bcombat_fnc_is_lof_clear, "abreast squadmate 1.5m to side should clear near-muzzle suppressive cone"] call BCT_assertTrue;

// Suppressed shooter widens direct corridor: 1.3m offset at 20m clears unsuppressed, blocks at sup=90
_mate setPosATL [4201.3, 4220, 0];
_shooter setVariable ["bcombat_suppression_level", 0];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "1.3m offset at 20m should clear unsuppressed direct corridor"] call BCT_assertTrue;
_shooter setVariable ["bcombat_suppression_level", 90];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "1.3m offset at 20m should block heavily suppressed direct corridor"] call BCT_assertFalse;
_shooter setVariable ["bcombat_suppression_level", 0];

// Behind shooter (-5m), post-target inside +3m margin (+1.5m), and beyond margin (+6m)
_mate setPosATL [4200, 4195, 0];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "ally behind shooter should not block LOF"] call BCT_assertTrue;
_mate setPosATL [4200, 4251.5, 0];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "ally 1.5m past target (within +3m margin) should block LOF"] call BCT_assertFalse;
_mate setPosATL [4200, 4256, 0];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "ally 6m past target (beyond +3m margin) should not block LOF"] call BCT_assertTrue;
_mate setPosATL [4215, 4220, 0];

// Vertical separation / stacked floors: shooter & enemy at +4.0m ASL (2nd floor), standing ally on ground floor at 0m
private _floorA = createVehicle ["Land_VR_Block_02_F", [4200, 4200, 0], [], 0, "CAN_COLLIDE"];
private _floorB = createVehicle ["Land_VR_Block_02_F", [4200, 4250, 0], [], 0, "CAN_COLLIDE"];
_cleanupObjs append [_floorA, _floorB];
private _baseGroundZ = getTerrainHeightASL [4200, 4200];
_shooter setPosASL [4200, 4200, _baseGroundZ + 4.0];
_enemy setPosASL [4200, 4250, _baseGroundZ + 4.0];
_mate setPosASL [4200, 4225, _baseGroundZ];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "ground-floor ally below 2nd-floor shot should clear direct LOF"] call BCT_assertTrue;
[[_shooter, _enemy, true, _enemy] call bcombat_fnc_is_lof_clear, "ground-floor ally below 2nd-floor shot should clear suppressive LOF (stacked-floor vertical cap)"] call BCT_assertTrue;
// Raise ally onto the 2nd-floor ray -> must block
_mate setPosASL [4200, 4225, _baseGroundZ + 3.5];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "ally intersecting elevated 2nd-floor ray should block LOF"] call BCT_assertFalse;
deleteVehicle _floorA;
deleteVehicle _floorB;
_shooter setPosATL [4200, 4200, 0];
_enemy setPosATL [4200, 4250, 0];
_mate setPosATL [4215, 4220, 0];

// Separate friendly group, civilian, captive, incapacitated, dynamic side relations
_allyOtherGrp setPosATL [4200, 4220, 0];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "allied soldier from another group should block LOF"] call BCT_assertFalse;
_allyOtherGrp setUnconscious true;
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "incapacitated allied soldier should still block LOF"] call BCT_assertFalse;
_allyOtherGrp setUnconscious false;
_allyOtherGrp setCaptive true;
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "captive allied soldier should still block LOF"] call BCT_assertFalse;
_allyOtherGrp setCaptive false;
_allyOtherGrp setPosATL [4225, 4220, 0];

_civ setPosATL [4200, 4220, 0];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "civilian on firing line should block LOF"] call BCT_assertFalse;
_civ setPosATL [4235, 4220, 0];

// Dynamic side friendship
_ind setPosATL [4200, 4220, 0];
west setFriend [independent, 1];
independent setFriend [west, 1];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "friendly independent should block LOF"] call BCT_assertFalse;
west setFriend [independent, 0];
independent setFriend [west, 0];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "hostile independent should not block LOF as friendly"] call BCT_assertTrue;
west setFriend [independent, _savedWestInd];
independent setFriend [west, _savedIndWest];
_ind setPosATL [4245, 4220, 0];

// Intended target turning captive/friendly must be protected!
_enemy setCaptive true;
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "captive intended target must be protected and block LOF"] call BCT_assertFalse;
_enemy setCaptive false;

// Vehicles: empty MRAP clears, friendly-occupied MRAP blocks (including broadside), enemy vehicle with friendly occupant blocks
private _mrap = createVehicle ["B_MRAP_01_F", [4202.5, 4225, 0], [], 0, "CAN_COLLIDE"];
_mrap allowDamage false;
_mrap setDir 90; // broadside across the lane
_cleanupObjs pushBack _mrap;
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "empty vehicle should not block as friendly"] call BCT_assertTrue;
_allyOtherGrp moveInDriver _mrap;
private _mounted = [{ vehicle _allyOtherGrp == _mrap }, 2, 0.05] call BCT_waitUntil;
[_mounted, "friendly driver should mount MRAP"] call BCT_assertTrue;
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "broadside occupied friendly MRAP should block LOF via oriented bounds"] call BCT_assertFalse;
// Enemy vehicle carrying a friendly passenger as intended target -> must protect!
[[_shooter, _mrap, false, _mrap] call bcombat_fnc_is_lof_clear, "target vehicle carrying a friendly occupant must block LOF"] call BCT_assertFalse;
// Enemy soldier riding inside a vehicle carrying a friendly passenger -> must protect in O(1)!
_enemy moveInCargo _mrap;
private _enemyMounted = [{ vehicle _enemy == _mrap }, 2, 0.05] call BCT_waitUntil;
[_enemyMounted, "enemy should mount MRAP cargo for mixed-crew test"] call BCT_assertTrue;
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "enemy soldier riding inside a vehicle with a friendly occupant must block LOF"] call BCT_assertFalse;
moveOut _enemy;
_enemy setPosATL [4200, 4250, 0];
moveOut _allyOtherGrp;
_allyOtherGrp setPosATL [4225, 4220, 0];
deleteVehicle _mrap;

// Long-range (>150m) rotated corridors (East 90 deg and NE 45 deg) using non-group ally & occupied vehicle
// to verify Arma 3 2.22 oriented rectangular nearEntities area axes & angle directly.
_enemy setPosATL [4400, 4200, 0]; // 200m due East (90 deg)
_allyOtherGrp setPosATL [4350, 4201.5, 0]; // 150m East, 1.5m lateral (direct r_safe ~ 3.1m)
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "200m East (90 deg) rotated corridor should catch non-group ally at 150m"] call BCT_assertFalse;
_allyOtherGrp setPosATL [4350, 4215, 0]; // 15m off-axis -> clear
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "200m East (90 deg) rotated corridor should clear off-axis ally"] call BCT_assertTrue;

// Diagonal NE 45 deg (~212m) with non-group ally and occupied vehicle at ~155m
_enemy setPosATL [4350, 4350, 0];
_allyOtherGrp setPosATL [4310, 4310, 0]; // ~155m along 45 deg diagonal
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "212m NE (45 deg) diagonal corridor should catch non-group ally at ~155m"] call BCT_assertFalse;
private _rotMrap = createVehicle ["B_MRAP_01_F", [4310, 4313, 0], [], 0, "CAN_COLLIDE"];
_rotMrap allowDamage false;
_cleanupObjs pushBack _rotMrap;
_allyOtherGrp moveInDriver _rotMrap;
private _rotMounted = [{ vehicle _allyOtherGrp == _rotMrap }, 2, 0.05] call BCT_waitUntil;
[_rotMounted, "friendly driver should mount MRAP for rotated corridor test"] call BCT_assertTrue;
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "212m NE (45 deg) diagonal corridor should catch occupied friendly vehicle at ~155m"] call BCT_assertFalse;
moveOut _allyOtherGrp;
_allyOtherGrp setPosATL [4225, 4220, 0];
deleteVehicle _rotMrap;
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "212m NE (45 deg) diagonal corridor should clear once occupied vehicle removed"] call BCT_assertTrue;
_enemy setPosATL [4200, 4250, 0];

// =========================================================================
// 2. All Selectors & Sinks (Atomic Dispatch + Positive Controls)
// =========================================================================
private _waitSeen = [{ ((_shooter targetKnowledge _enemy) select 2) >= 0 && { [_shooter, _enemy] call bcombat_fnc_is_visible } }, 8, 0.1] call BCT_waitUntil;
[_waitSeen, "shooter should personally see enemy for selector checks"] call BCT_assertTrue;

private _runDangerDispatch = {
	private _dispatched = false;
	isNil {
		private _orig = bcombat_fnc_task_set;
		bcombat_fnc_task_set = {
			if ((_this select 1) == "bcombat_fnc_task_fire") then { _dispatched = true; };
			true
		};
		_geoGrp setCombatMode "YELLOW";
		[_shooter, [[8, getPosATL _enemy, time + 5, _enemy]]] call bcombat_fnc_danger_handle_queue;
		_geoGrp setCombatMode "BLUE";
		bcombat_fnc_task_set = _orig;
	};
	_dispatched
};

[call _runDangerDispatch, "danger_handle_queue Cause 8 should dispatch on clear lane"] call BCT_assertTrue;
_mate setPosATL [4200, 4220, 0];
[call _runDangerDispatch, "danger_handle_queue Cause 8 should hold fire with on-axis friendly"] call BCT_assertFalse;
_mate setPosATL [4200.9, 4220, 0];
[call _runDangerDispatch, "danger_handle_queue Cause 8 should hold fire with 0.9m near-line friendly"] call BCT_assertFalse;
_mate setPosATL [4215, 4220, 0];

// react_return_fire: MG shooter direct return fire must block AND must NOT slip into bcombat_fnc_suppress!
bcombat_allow_fire_back = true;
bcombat_allow_suppressive_fire = true;
bcombat_suppressive_fire_distance = [20, 300];
private _runReturnFire = {
	private _fireTask = false;
	private _supCalled = false;
	isNil {
		private _origTask = bcombat_fnc_task_set;
		private _origSup = bcombat_fnc_suppress;
		bcombat_fnc_task_set = {
			if ((_this select 1) == "bcombat_fnc_task_fire") then { _fireTask = true; };
			true
		};
		bcombat_fnc_suppress = {
			_supCalled = true;
			true
		};
		_shooter setVariable ["bcombat_return_fire_checktime", -100];
		_shooter setVariable ["bcombat_suppression_level", 0];
		_shooter setSkill ["general", 1];
		_geoGrp setCombatMode "YELLOW";
		[_shooter, _enemy, true, _shooter distance _enemy, 0, 0, false] call bcombat_fnc_react_return_fire;
		_geoGrp setCombatMode "BLUE";
		bcombat_fnc_task_set = _origTask;
		bcombat_fnc_suppress = _origSup;
	};
	[_fireTask, _supCalled]
};
[call _runReturnFire, [true, false], "react_return_fire MG on clear lane should dispatch direct return fire"] call BCT_assertEqual;
_mate setPosATL [4200, 4220, 0];
[call _runReturnFire, [false, false], "blocked direct return fire must hold fire AND must NOT slip into bcombat_fnc_suppress"] call BCT_assertEqual;
_mate setPosATL [4215, 4220, 0];

// react_watch_six: threatened squadmate directly in helper's corridor blocks helper; offset helper fires!
bcombat_allow_fire_back_group = true;
private _w6Grp = createGroup [west, true];
private _w6Threatened = _w6Grp createUnit ["B_Soldier_F", [4300, 4220, 0], [], 0, "NONE"];
private _w6HelperBlocked = _w6Grp createUnit ["B_Soldier_F", [4300, 4200, 0], [], 0, "NONE"];
private _w6HelperClear = _w6Grp createUnit ["B_Soldier_F", [4315, 4200, 0], [], 0, "NONE"];
private _w6Enemy = [east, [4300, 4260, 0]] call BCT_spawnUnit;
_cleanupUnits append [_w6Threatened, _w6HelperBlocked, _w6HelperClear, _w6Enemy];
{
	_x allowDamage false;
	_x setUnitPos "UP";
	_x disableAI "MOVE";
	_x disableAI "PATH";
	_x disableAI "AUTOCOMBAT";
	_x disableAI "FSM";
} forEach [_w6Threatened, _w6HelperBlocked, _w6HelperClear];
removeAllWeapons _w6Enemy;
_w6Enemy disableAI "ALL";
_w6Enemy allowDamage false;
_w6Grp setCombatMode "BLUE";
[_w6Threatened, 8] call BCT_waitUnitInit;
[_w6HelperBlocked, 8] call BCT_waitUnitInit;
[_w6HelperClear, 8] call BCT_waitUnitInit;
{
	_x setDir (_x getDir _w6Enemy);
	_x doWatch (ASLToAGL (eyePos _w6Enemy));
	_x setSkill ["general", 1];
	_x reveal [_w6Enemy, 4];
	_x setVariable ["bcombat_suppression_level", 0];
	_x setVariable ["bcombat_suppression_time", -100];
	_x setVariable ["bcombat_return_fire_checktime", -100];
} forEach [_w6Threatened, _w6HelperBlocked, _w6HelperClear];
private _w6Ready = [{
	((_w6Threatened targetKnowledge _w6Enemy) select 2) >= 0
		&& { ([_w6Threatened, _w6Enemy] call bcombat_fnc_knprec) < 2 }
		&& { [_w6HelperClear, _w6Enemy] call bcombat_fnc_is_visible }
}, 8, 0.1] call BCT_waitUntil;
[_w6Ready, "watch_six fixtures should perceive enemy with tight knprec"] call BCT_assertTrue;

private _w6Dispatched = [];
isNil {
	private _orig = bcombat_fnc_task_set;
	bcombat_fnc_task_set = {
		if ((_this select 1) == "bcombat_fnc_task_fire") then { _w6Dispatched pushBack (_this select 0); };
		true
	};
	_w6Grp setCombatMode "YELLOW";
	{ _x setUnitCombatMode "YELLOW"; } forEach [_w6Threatened, _w6HelperBlocked, _w6HelperClear];
	[_w6Threatened, _w6Enemy, false] call bcombat_fnc_react_watch_six;
	{ _x setUnitCombatMode "BLUE"; } forEach [_w6Threatened, _w6HelperBlocked, _w6HelperClear];
	_w6Grp setCombatMode "BLUE";
	bcombat_fnc_task_set = _orig;
};
[!(_w6HelperBlocked in _w6Dispatched), "watch_six helper with threatened squadmate on its firing line must hold fire"] call BCT_assertTrue;
[_w6HelperClear in _w6Dispatched, "watch_six helper with clear corridor should dispatch support fire"] call BCT_assertTrue;

// eh_hit: blocked lane must suppress/react but NOT dispatch task_fire
private _hitDispatched = false;
_mate setPosATL [4200, 4220, 0];
isNil {
	private _orig = bcombat_fnc_task_set;
	bcombat_fnc_task_set = {
		if ((_this select 1) == "bcombat_fnc_task_fire") then { _hitDispatched = true; };
		true
	};
	_shooter setVariable ["bcombat_suppression_level", 0];
	_geoGrp setCombatMode "YELLOW";
	[_shooter, _enemy, 0.2] call bcombat_fnc_eh_hit;
	_geoGrp setCombatMode "BLUE";
	bcombat_fnc_task_set = _orig;
};
[_hitDispatched, "eh_hit must not dispatch task_fire through a blocked friendly corridor"] call BCT_assertFalse;
[_shooter getVariable ["bcombat_suppression_level", 0] > 0, "eh_hit should still apply wounded suppression when LOF is blocked"] call BCT_assertTrue;
[_shooter] call bcombat_fnc_suppression_end;
_mate setPosATL [4215, 4220, 0];

// CQB radar: selects alternative clear enemy when closest enemy is LOF-blocked, and holds fire when only blocked enemy exists
private _cqbEnemyClear = [east, [4215, 4245, 0]] call BCT_spawnUnit;
_cleanupUnits pushBack _cqbEnemyClear;
removeAllWeapons _cqbEnemyClear;
_cqbEnemyClear disableAI "ALL";
_cqbEnemyClear allowDamage false;
_shooter reveal [_cqbEnemyClear, 4];
_shooter setSkill ["general", 1];
_shooter setVariable ["bcombat_suppression_level", 0];
_mate setPosATL [4200, 4220, 0]; // blocks _enemy, leaves _cqbEnemyClear clear!
bcombat_cqb_radar = true;
_geoGrp setCombatMode "YELLOW";
BCT_cqbShooter = _shooter;
BCT_cqbSelected = objNull;
private _origTaskCqb = bcombat_fnc_task_set;
bcombat_fnc_task_set = {
	if ((_this select 0) == BCT_cqbShooter && { (_this select 1) == "bcombat_fnc_task_fire" }) then {
		BCT_cqbSelected = (_this select 3) select 0;
	};
	true
};
private _cqbHandle = [_shooter, [0.1, 0.1], 75, bcombat_cqb_radar_params] spawn bcombat_fnc_cqb;
private _cqbPicked = [{ !isNull BCT_cqbSelected }, 3, 0.05] call BCT_waitUntil;
if (!scriptDone _cqbHandle) then { terminate _cqbHandle; };
_geoGrp setCombatMode "BLUE";
bcombat_fnc_task_set = _origTaskCqb;
[_cqbPicked && { BCT_cqbSelected == _cqbEnemyClear }, format ["CQB should skip LOF-blocked enemy and select clear alternative (got %1)", BCT_cqbSelected]] call BCT_assertTrue;

// Remove clear enemy -> CQB must NOT dispatch against the sole blocked enemy
deleteVehicle _cqbEnemyClear;
BCT_cqbSelected = objNull;
_geoGrp setCombatMode "YELLOW";
bcombat_fnc_task_set = {
	if ((_this select 0) == BCT_cqbShooter && { (_this select 1) == "bcombat_fnc_task_fire" }) then {
		BCT_cqbSelected = (_this select 3) select 0;
	};
	true
};
_cqbHandle = [_shooter, [0.1, 0.1], 75, bcombat_cqb_radar_params] spawn bcombat_fnc_cqb;
sleep 0.45;
if (!scriptDone _cqbHandle) then { terminate _cqbHandle; };
_geoGrp setCombatMode "BLUE";
bcombat_fnc_task_set = _origTaskCqb;
[isNull BCT_cqbSelected, "CQB must hold fire when only visible enemy is LOF-blocked"] call BCT_assertTrue;
BCT_cqbShooter = nil;
BCT_cqbSelected = nil;
_mate setPosATL [4215, 4220, 0];

// bcombat_fnc_suppress: visible clear, blocked visible, behind-wall fresh memory clear vs blocked
private _trySup = {
	params ["_dur"];
	private _ok = false;
	isNil {
		_geoGrp setCombatMode "YELLOW";
		_ok = [_shooter, _enemy, _dur] call bcombat_fnc_suppress;
		_geoGrp setCombatMode "BLUE";
	};
	_ok
};
[[0.1] call _trySup, "bcombat_fnc_suppress should allow clear visible target"] call BCT_assertTrue;
_mate setPosATL [4201.6, 4220, 0];
[[0.1] call _trySup, "bcombat_fnc_suppress should reject ally inside wider suppressive corridor (1.6m at 20m)"] call BCT_assertFalse;

// Behind wall with fresh T8 remembered position
private _supWall = createVehicle ["Land_CncWall4_F", [4200, 4235, 0], [], 0, "CAN_COLLIDE"];
_supWall setDir 0;
_cleanupObjs pushBack _supWall;
_mate setPosATL [4215, 4220, 0];
[[_shooter, _enemy] call bcombat_fnc_is_visible, "wall should block visibility for remembered suppression test"] call BCT_assertFalse;
[[0.1] call _trySup, "bcombat_fnc_suppress should allow fresh remembered suppression when corridor is clear"] call BCT_assertTrue;
_mate setPosATL [4201.5, 4215, 0];
[[0.1] call _trySup, "bcombat_fnc_suppress should reject remembered suppression when friendly is in remembered corridor"] call BCT_assertFalse;
deleteVehicle _supWall;
_mate setPosATL [4215, 4220, 0];

// task_fire mode-1 assignedTarget substitution & refresh to blocked target
private _altEnemy = [east, [4212, 4250, 0]] call BCT_spawnUnit;
_cleanupUnits pushBack _altEnemy;
removeAllWeapons _altEnemy;
_altEnemy disableAI "ALL";
_altEnemy allowDamage false;
_shooter reveal [_altEnemy, 4];
_mate setPosATL [4200, 4220, 0]; // blocks _enemy, _altEnemy is clear
_geoGrp setCombatMode "YELLOW";
_shooter doTarget _enemy;
private _subStarted = [_shooter, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_altEnemy, 1]] call bcombat_fnc_task_set;
[_subStarted, "task_fire mode-1 should start with clear _altEnemy"] call BCT_assertTrue;
sleep 0.25;
private _subState = _shooter getVariable ["bcombat_fire_state", createHashMap];
[_subState getOrDefault ["enemy", objNull], _altEnemy, "mode-1 assignedTarget substitution must NOT switch from clear target to LOF-blocked assignedTarget"] call BCT_assertEqual;
// Refresh in place to blocked _enemy -> must enter lofBlocked and inhibit FIREWEAPON
[_shooter, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_enemy, 2]] call bcombat_fnc_task_set;
private _refBlocked = [{
	(_subState getOrDefault ["lofBlocked", false])
		&& { !(_shooter checkAIFeature "FIREWEAPON") }
}, 2, 0.05] call BCT_waitUntil;
[_refBlocked, "in-place task_fire_refresh to a blocked target should immediately inhibit firing"] call BCT_assertTrue;
[_shooter] call bcombat_fnc_task_clear;
_geoGrp setCombatMode "BLUE";
[_shooter checkAIFeature "FIREWEAPON", "task_clear must restore FIREWEAPON after LOF-blocked refresh"] call BCT_assertTrue;
deleteVehicle _altEnemy;
_mate setPosATL [4215, 4220, 0];

// =========================================================================
// 3. Live Mid-Action Crossing, Resume, Mission Lock & Standalone Suppress Watcher
// =========================================================================
private _liveGrp = createGroup [west, true];
private _liveShooter = _liveGrp createUnit ["B_Soldier_AR_F", [4400, 4200, 0], [], 0, "NONE"];
private _liveFriend = _liveGrp createUnit ["B_Soldier_F", [4420, 4220, 0], [], 0, "NONE"];
private _liveEnemy = [east, [4400, 4250, 0]] call BCT_spawnUnit;
_cleanupUnits append [_liveShooter, _liveFriend, _liveEnemy];
{
	_x allowDamage false;
	_x allowFleeing 0;
	_x setUnitPos "UP";
} forEach [_liveShooter, _liveFriend, _liveEnemy];
{ removeAllWeapons _x; _x disableAI "ALL"; } forEach [_liveFriend, _liveEnemy];
{ _liveShooter disableAI _x; } forEach ["MOVE", "PATH", "AUTOCOMBAT", "FSM"];
_liveShooter setDir 0;
_liveShooter doWatch (ASLToAGL (eyePos _liveEnemy));
[_liveShooter, 8] call BCT_waitUnitInit;
[_liveFriend, 8] call BCT_waitUnitInit;
_liveShooter reveal [_liveEnemy, 4];
_liveShooter setVariable ["BCT_shots", 0];
_liveShooter addEventHandler ["FiredMan", {
	private _u = _this select 0;
	_u setVariable ["BCT_shots", (_u getVariable ["BCT_shots", 0]) + 1];
}];

// Positive control + mid-burst crossing + resume
_liveGrp setCombatMode "YELLOW";
private _liveStart = [_liveShooter, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_liveEnemy, 1]] call bcombat_fnc_task_set;
[_liveStart, "live task_fire should start on clear lane"] call BCT_assertTrue;
private _liveState = _liveShooter getVariable ["bcombat_fire_state", createHashMap];
_liveState set ["engageUntil", time + 10];

private _firedInitial = [{ (_liveShooter getVariable ["BCT_shots", 0]) > 0 }, 5, 0.05] call BCT_waitUntil;
[_firedInitial, "positive control: clear-lane task_fire should emit actual FiredMan shots"] call BCT_assertTrue;

// Cross friendly into the corridor while enemy stays visible!
_liveFriend setPosATL [4400.8, 4220, 0];
private _midBlocked = [{
	(_liveState getOrDefault ["lofBlocked", false])
		&& { !(_liveShooter checkAIFeature "FIREWEAPON") }
}, 2, 0.05] call BCT_waitUntil;
[_midBlocked, "mid-burst friendly crossing should inhibit active task_fire while enemy stays visible"] call BCT_assertTrue;
[[_liveShooter, _liveEnemy] call bcombat_fnc_is_visible, "enemy should remain visible during mid-burst near-line crossing"] call BCT_assertTrue;

// Verify zero shots in settled blocked window (allow in-flight MX SW 8-round burst ~1.0s to complete)
sleep 1.0;
private _shotsAtBlock = _liveShooter getVariable ["BCT_shots", 0];
sleep 1.5;
[_liveShooter getVariable ["BCT_shots", 0], _shotsAtBlock, "FIREWEAPON inhibit should produce zero shots during settled mid-burst blocked window"] call BCT_assertEqual;

// Clear the corridor -> hysteresis resume -> FIREWEAPON restored & shooting resumes!
_liveFriend setPosATL [4420, 4220, 0];
private _shotsBeforeResume = _liveShooter getVariable ["BCT_shots", 0];
private _resumed = [{
	!(_liveState getOrDefault ["lofBlocked", true])
		&& { _liveShooter checkAIFeature "FIREWEAPON" }
}, 3, 0.05] call BCT_waitUntil;
[_resumed, "active task_fire should release LOF inhibit once friendly leaves corridor"] call BCT_assertTrue;
private _firedAfterResume = [{ (_liveShooter getVariable ["BCT_shots", 0]) > _shotsBeforeResume }, 5, 0.05] call BCT_waitUntil;
[_firedAfterResume, "shooter should resume firing after friendly clears corridor"] call BCT_assertTrue;

// Hold-fire mid-inhibit cleanup
_liveFriend setPosATL [4400, 4220, 0];
private _reBlocked = [{ _liveState getOrDefault ["lofBlocked", false] }, 2, 0.05] call BCT_waitUntil;
[_reBlocked, "second crossing should re-inhibit task_fire"] call BCT_assertTrue;
_liveShooter setUnitCombatMode "GREEN";
private _hfExit = [{ !([_liveShooter] call bcombat_fnc_has_task) }, 2, 0.05] call BCT_waitUntil;
[_hfExit, "hold-fire while LOF-inhibited should exit task_fire cleanly"] call BCT_assertTrue;
[_liveShooter checkAIFeature "FIREWEAPON", "exiting task_fire via hold-fire must restore FIREWEAPON"] call BCT_assertTrue;
_liveShooter setUnitCombatMode "YELLOW";

// Pre-existing mission FIREWEAPON lock preservation
_liveShooter disableAI "FIREWEAPON";
[_liveShooter, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_liveEnemy, 1]] call bcombat_fnc_task_set;
sleep 0.35;
_liveFriend setPosATL [4420, 4220, 0];
sleep 0.55;
[_liveShooter] call bcombat_fnc_task_clear;
[_liveShooter checkAIFeature "FIREWEAPON", "T7 must preserve a pre-existing mission FIREWEAPON lock after block/clear/cleanup"] call BCT_assertFalse;
_liveShooter enableAI "FIREWEAPON";

// Standalone bcombat_fnc_suppress 3s watcher: blocks on mid-suppression crossing and restores cleanly on expiry/stop
_liveFriend setPosATL [4420, 4220, 0];
private _supWatchStarted = [_liveShooter, _liveEnemy, 3.0] call bcombat_fnc_suppress;
[_supWatchStarted, "standalone 3s bcombat_fnc_suppress should start on clear lane"] call BCT_assertTrue;
[!isNil { _liveShooter getVariable "bcombat_lof_suppress_watch" }, "standalone 3s suppress should attach LOF watcher"] call BCT_assertTrue;
_liveFriend setPosATL [4401.5, 4220, 0];
private _supBlocked = [{
	(_liveShooter getVariable ["bcombat_lof_blocked", false])
		&& { !(_liveShooter checkAIFeature "FIREWEAPON") }
}, 2, 0.05] call BCT_waitUntil;
[_supBlocked, "standalone suppress watcher should inhibit when friendly enters suppressive corridor"] call BCT_assertTrue;
[_liveShooter, true] call bcombat_fnc_lof_suppress_stop;
[_liveShooter checkAIFeature "FIREWEAPON", "stopping standalone suppress watcher must restore FIREWEAPON"] call BCT_assertTrue;
_liveGrp setCombatMode "BLUE";

// =========================================================================
// 4. Experimental Micro-Sidestep (bcombat_allow_lof_sidestep)
// =========================================================================
private _ssGrp = createGroup [west, true];
private _ssUnit = _ssGrp createUnit ["B_Soldier_F", [4500, 4200, 0], [], 0, "NONE"];
private _ssBlocker = _ssGrp createUnit ["B_Soldier_F", [4500, 4202, 0], [], 0, "NONE"];
private _ssEnemy = [east, [4500, 4240, 0]] call BCT_spawnUnit;
_cleanupUnits append [_ssUnit, _ssBlocker, _ssEnemy];
{
	_x allowDamage false;
	_x allowFleeing 0;
	_x setUnitPos "UP";
} forEach [_ssUnit, _ssBlocker, _ssEnemy];
{ removeAllWeapons _x; _x disableAI "ALL"; } forEach [_ssBlocker, _ssEnemy];
_ssUnit disableAI "AUTOCOMBAT";
_ssUnit disableAI "FSM";
_ssUnit setDir 0;
_ssUnit doWatch (ASLToAGL (eyePos _ssEnemy));
[_ssUnit, 8] call BCT_waitUnitInit;
[_ssBlocker, 8] call BCT_waitUnitInit;
_ssUnit reveal [_ssEnemy, 4];
_ssUnit setVariable ["bcombat_suppression_level", 0];
_ssUnit setVariable ["BCT_ssShots", 0];
_ssUnit addEventHandler ["FiredMan", {
	private _u = _this select 0;
	_u setVariable ["BCT_ssShots", (_u getVariable ["BCT_ssShots", 0]) + 1];
}];

// 4a. Default false -> zero movement
bcombat_allow_lof_sidestep = false;
private _ssStartPos = getPosATL _ssUnit;
_ssGrp setCombatMode "YELLOW";
[_ssUnit, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_ssEnemy, 1]] call bcombat_fnc_task_set;
sleep 0.8;
[_ssUnit distance2D _ssStartPos < 0.3, format ["default bcombat_allow_lof_sidestep=false must not move shooter (dist=%1)", _ssUnit distance2D _ssStartPos]] call BCT_assertTrue;
[_ssUnit] call bcombat_fnc_task_clear;
_ssGrp setCombatMode "BLUE";

// 4b. Negative guards with opt-in enabled
bcombat_allow_lof_sidestep = true;
_ssGrp setCombatMode "YELLOW";
_ssUnit setVariable ["bcombat_lof_sidestep_until", -100];

// Positive helper check first
private _candOk = [_ssUnit, _ssEnemy, [_ssBlocker], false] call bcombat_fnc_lof_find_sidestep_pos;
[_candOk isNotEqualTo [], "eligible sole stationary squadmate <=3m should yield a valid sidestep candidate"] call BCT_assertTrue;

// Suppressed shooter (>= 20) -> rejected
_ssUnit setVariable ["bcombat_suppression_level", 25];
[[_ssUnit, _ssEnemy, [_ssBlocker], false] call bcombat_fnc_lof_find_sidestep_pos, [], "suppressed shooter must not sidestep"] call BCT_assertEqual;
_ssUnit setVariable ["bcombat_suppression_level", 0];

// Multiple blockers -> rejected
[[_ssUnit, _ssEnemy, [_ssBlocker, _allyOtherGrp], false] call bcombat_fnc_lof_find_sidestep_pos, [], "multiple blockers must not trigger sidestep"] call BCT_assertEqual;

// Blocker > 3m -> rejected
_ssBlocker setPosATL [4500, 4205, 0];
[[_ssUnit, _ssEnemy, [_ssBlocker], false] call bcombat_fnc_lof_find_sidestep_pos, [], "blocker beyond 3m must not trigger sidestep"] call BCT_assertEqual;
_ssBlocker setPosATL [4500, 4202, 0];

// Non-group ally within 3m -> rejected
_allyOtherGrp setPosATL [4500, 4202, 0];
[[_ssUnit, _ssEnemy, [_allyOtherGrp], false] call bcombat_fnc_lof_find_sidestep_pos, [], "non-group ally blocker must not trigger sidestep"] call BCT_assertEqual;
_allyOtherGrp setPosATL [4225, 4220, 0];

// PATH lock -> rejected
_ssUnit disableAI "PATH";
[[_ssUnit, _ssEnemy, [_ssBlocker], false] call bcombat_fnc_lof_find_sidestep_pos, [], "PATH-locked unit must not sidestep"] call BCT_assertEqual;
_ssUnit enableAI "PATH";

// Both lateral sides blocked by walls -> rejected
private _wallL = createVehicle ["Land_CncWall4_F", [4498.5, 4200, 0], [], 0, "CAN_COLLIDE"];
private _wallR = createVehicle ["Land_CncWall4_F", [4501.5, 4200, 0], [], 0, "CAN_COLLIDE"];
_wallL setDir 90;
_wallR setDir 90;
_cleanupObjs append [_wallL, _wallR];
[[_ssUnit, _ssEnemy, [_ssBlocker], false] call bcombat_fnc_lof_find_sidestep_pos, [], "sidestep must reject when both lateral sides are walled"] call BCT_assertEqual;
deleteVehicle _wallL;
deleteVehicle _wallR;

// Protected HOLD waypoint with tight radius -> rejected
private _holdWp = _ssGrp addWaypoint [[4500, 4200, 0], 0];
_holdWp setWaypointType "HOLD";
_holdWp setWaypointCompletionRadius 1.0;
_ssGrp setCurrentWaypoint _holdWp;
[[_ssUnit, _ssEnemy, [_ssBlocker], false] call bcombat_fnc_lof_find_sidestep_pos, [], "sidestep must respect tight HOLD waypoint completion radius"] call BCT_assertEqual;
deleteWaypoint _holdWp;

// 4c. Live opt-in sidestep execution -> steps ~2m laterally, clears corridor, and opens fire!
_ssUnit setPosATL [4500, 4200, 0];
_ssUnit setDir 0;
_ssUnit setVariable ["bcombat_lof_sidestep_until", -100];
_ssUnit setVariable ["BCT_ssShots", 0];
private _ssStarted = [_ssUnit, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_ssEnemy, 1]] call bcombat_fnc_task_set;
[_ssStarted, "opt-in sidestep task_fire should start"] call BCT_assertTrue;
private _ssMoved = [{ (_ssUnit distance2D [4500, 4200, 0]) > 1.2 }, 5, 0.05] call BCT_waitUntil;
[_ssMoved, format ["opt-in sidestep should move shooter laterally to clear squadmate (dist=%1)", _ssUnit distance2D [4500, 4200, 0]]] call BCT_assertTrue;
private _ssClearedAndFired = [{
	([_ssUnit, _ssEnemy, false, _ssEnemy] call bcombat_fnc_is_lof_clear)
		&& { (_ssUnit getVariable ["BCT_ssShots", 0]) > 0 }
}, 6, 0.05] call BCT_waitUntil;
[_ssClearedAndFired, "after sidestepping clear of squadmate, shooter should verify clear LOF and fire"] call BCT_assertTrue;
[_ssUnit] call bcombat_fnc_task_clear;

// 4d. Mid-step cancellation via setting toggle / mission doStop keeps weapon inhibited while still blocked
_ssUnit setPosATL [4500, 4200, 0];
_ssUnit setDir 0;
_ssUnit setVariable ["bcombat_lof_sidestep_until", -100];
[_ssUnit, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_ssEnemy, 1]] call bcombat_fnc_task_set;
private _ssEntered = [{ _ssUnit getVariable ["bcombat_lof_sidestep_active", false] }, 2, 0.02] call BCT_waitUntil;
[_ssEntered, "sidestep should enter active state before mid-step cancel check"] call BCT_assertTrue;
bcombat_allow_lof_sidestep = false;
private _ssCancelled = [{ !(_ssUnit getVariable ["bcombat_lof_sidestep_active", false]) }, 2, 0.05] call BCT_waitUntil;
[_ssCancelled, "toggling bcombat_allow_lof_sidestep=false mid-step should cancel sidestep cleanly"] call BCT_assertTrue;
[_ssUnit] call bcombat_fnc_task_clear;
_ssGrp setCombatMode "BLUE";

// =========================================================================
// Cleanup & Setting Restoration
// =========================================================================
{ if (!isNull _x) then { [_x] call bcombat_fnc_task_clear; [_x, true] call bcombat_fnc_lof_suppress_stop; }; } forEach _cleanupUnits;
{ if (!isNull _x) then { deleteVehicle _x; }; } forEach _cleanupObjs;
[_cleanupUnits] call BCT_cleanup;

bcombat_degradation_distance = _savedDegrade;
bcombat_allow_lof_safety = _savedLofSafety;
bcombat_allow_lof_sidestep = _savedLofSidestep;
bcombat_allow_suppressive_fire = _savedSupFire;
bcombat_suppressive_fire_distance = _savedSupDist;
bcombat_suppressive_fire_duration = _savedSupDur;
bcombat_allow_fire_back = _savedFireBack;
bcombat_allow_fire_back_group = _savedFireBackGrp;
bcombat_cqb_radar = _savedCqb;
bcombat_allow_cover = _savedAllowCover;
bcombat_allow_smoke_grenades = _savedAllowSmoke;
west setFriend [independent, _savedWestInd];
independent setFriend [west, _savedIndWest];
bcombat_player_positions_until = -1;
