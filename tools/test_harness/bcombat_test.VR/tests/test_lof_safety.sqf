// Friendly Line-of-Fire (LOF) Ray Gate & Experimental Micro-Sidestep Test Suite

private _savedDegrade = bcombat_degradation_distance;
private _savedLofSafety = bcombat_allow_lof_safety;
private _savedLofSidestep = bcombat_allow_lof_sidestep;
private _savedSupFire = bcombat_allow_suppressive_fire;
private _savedSupDist = +bcombat_suppressive_fire_distance;
private _savedSupDur = +bcombat_suppressive_fire_duration;
private _savedFireBack = bcombat_allow_fire_back;
private _savedFireBackGrp = bcombat_allow_fire_back_group;
private _savedCqb = bcombat_allow_cqb_radar;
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

// Near-muzzle side rays (+/-0.25m, <=15m): 0.35m lateral at 3m blocks (catches right-shoulder offset/crossers)
_mate setPosATL [4200.35, 4203, 0];
([_shooter, _enemy, false, _enemy] call bcombat_fnc_lof_eval) params ["_nearClear", "", "_nearReason"];
[_nearClear, "0.35m near-muzzle ally at 3m should block via side ray"] call BCT_assertFalse;
[_nearReason, "near_ray_hit", "0.35m near-muzzle ally at 3m should report near_ray_hit"] call BCT_assertEqual;
_mate setPosATL [4199.65, 4203, 0];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "-0.35m near-muzzle ally at 3m should block via left side ray"] call BCT_assertFalse;

// Same 0.35m lateral offset beyond 15m (at 25m): off centerline & past near-muzzle side rays -> clears (no distance expansion!)
_mate setPosATL [4200.35, 4225, 0];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "0.35m off-axis ally at 25m should clear (no expanding corridor)"] call BCT_assertTrue;
[[_shooter, _enemy, true, _enemy] call bcombat_fnc_is_lof_clear, "0.35m off-axis ally at 25m should clear suppressive LOF (no expanding corridor)"] call BCT_assertTrue;

// Off-axis 0.9m and 1.6m at 20m clear both direct and suppressive LOF even when heavily suppressed
_mate setPosATL [4200.9, 4220, 0];
_shooter setVariable ["bcombat_suppression_level", 90];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "0.9m off-axis ally at 20m should clear direct LOF even under heavy suppression"] call BCT_assertTrue;
[[_shooter, _enemy, true, _enemy] call bcombat_fnc_is_lof_clear, "0.9m off-axis ally at 20m should clear suppressive LOF even under heavy suppression"] call BCT_assertTrue;
_shooter setVariable ["bcombat_suppression_level", 0];

// Abreast squadmates (1.5m and tight 0.8m lateral, 0.25m forward): must NOT false-block either side ray
_mate setPosATL [4201.5, 4200.25, 0];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "abreast squadmate 1.5m to side should clear direct LOF"] call BCT_assertTrue;
[[_shooter, _enemy, true, _enemy] call bcombat_fnc_is_lof_clear, "abreast squadmate 1.5m to side should clear suppressive LOF"] call BCT_assertTrue;
_mate setPosATL [4200.8, 4200.25, 0];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "tight abreast squadmate 0.8m to side should clear +/-0.25m near-muzzle rays"] call BCT_assertTrue;

// Behind shooter (-5m) and past target (+1.5m, +6m) should clear (ray ends at target)
_mate setPosATL [4200, 4195, 0];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "ally behind shooter should not block LOF"] call BCT_assertTrue;
_mate setPosATL [4200, 4251.5, 0];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "ally 1.5m past target should not block ray-based LOF"] call BCT_assertTrue;
_mate setPosATL [4200, 4256, 0];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "ally 6m past target should not block LOF"] call BCT_assertTrue;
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
_mate setPosASL [4200, 4225, _baseGroundZ + 4.0];
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "ally intersecting elevated 2nd-floor ray should block LOF"] call BCT_assertFalse;
deleteVehicle _floorA;
deleteVehicle _floorB;
_shooter setPosATL [4200, 4200, 0];
_enemy setPosATL [4200, 4250, 0];
_mate setPosATL [4215, 4220, 0];
sleep 0.1;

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
_enemy switchMove "";
_enemy setPosATL [4200, 4250, 0];
moveOut _allyOtherGrp;
_allyOtherGrp switchMove "";
_allyOtherGrp setPosATL [4225, 4220, 0];
deleteVehicle _mrap;
sleep 0.1;

// Long-range (>150m) rotated rays (East 90 deg and NE 45 deg) using non-group ally & occupied vehicle
_enemy setPosATL [4400, 4200, 0]; // 200m due East (90 deg)
_allyOtherGrp setPosATL [4350, 4200, 0]; // 150m East on-axis
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "200m East (90 deg) ray should catch on-axis non-group ally at 150m"] call BCT_assertFalse;
_allyOtherGrp setPosATL [4350, 4201.5, 0]; // 1.5m off-axis at 150m -> clear (no expanding corridor!)
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "200m East (90 deg) ray should clear 1.5m off-axis ally at 150m"] call BCT_assertTrue;

// Diagonal NE 45 deg (~212m) with non-group ally and occupied vehicle at ~155m
_enemy setPosATL [4350, 4350, 0];
_allyOtherGrp setPosATL [4310, 4310, 0]; // ~155m along 45 deg diagonal
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "212m NE (45 deg) diagonal ray should catch non-group ally at ~155m"] call BCT_assertFalse;
private _rotMrap = createVehicle ["B_MRAP_01_F", [4310, 4310, 0], [], 0, "CAN_COLLIDE"];
_rotMrap allowDamage false;
_cleanupObjs pushBack _rotMrap;
_allyOtherGrp moveInDriver _rotMrap;
private _rotMounted = [{ vehicle _allyOtherGrp == _rotMrap }, 2, 0.05] call BCT_waitUntil;
[_rotMounted, "friendly driver should mount MRAP for long-range ray test"] call BCT_assertTrue;
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "212m NE (45 deg) diagonal ray should catch occupied friendly vehicle at ~155m"] call BCT_assertFalse;
moveOut _allyOtherGrp;
_allyOtherGrp setPosATL [4225, 4220, 0];
deleteVehicle _rotMrap;
[[_shooter, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear, "212m NE (45 deg) diagonal ray should clear once occupied vehicle removed"] call BCT_assertTrue;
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
_mate setPosATL [4200.35, 4203, 0];
[call _runDangerDispatch, "danger_handle_queue Cause 8 should hold fire with close-in 0.35m near-muzzle friendly"] call BCT_assertFalse;
_mate setPosATL [4200.9, 4220, 0];
[call _runDangerDispatch, "danger_handle_queue Cause 8 should dispatch when friendly is 0.9m off-axis at 20m"] call BCT_assertTrue;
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
bcombat_allow_cqb_radar = true;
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
private _cqbHandle = [_shooter, [0.1, 0.1], 75] spawn bcombat_fnc_cqb;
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
_cqbHandle = [_shooter, [0.1, 0.1], 75] spawn bcombat_fnc_cqb;
sleep 0.45;
if (!scriptDone _cqbHandle) then { terminate _cqbHandle; };
_geoGrp setCombatMode "BLUE";
bcombat_fnc_task_set = _origTaskCqb;
[isNull BCT_cqbSelected, "CQB must hold fire when only visible enemy is LOF-blocked"] call BCT_assertTrue;
BCT_cqbShooter = nil;
BCT_cqbSelected = nil;
bcombat_allow_cqb_radar = false;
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
[[0.1] call _trySup, "bcombat_fnc_suppress should allow 1.6m off-axis ally at 20m (no expanding corridor)"] call BCT_assertTrue;
_mate setPosATL [4200, 4220, 0];
[[0.1] call _trySup, "bcombat_fnc_suppress should reject on-axis ally on visible firing line"] call BCT_assertFalse;

// Behind wall with fresh remembered position
private _supWall = createVehicle ["Land_CncWall4_F", [4200, 4235, 0], [], 0, "CAN_COLLIDE"];
_supWall setDir 0;
_cleanupObjs pushBack _supWall;
_mate setPosATL [4215, 4220, 0];
[[_shooter, _enemy] call bcombat_fnc_is_visible, "wall should block visibility for remembered suppression test"] call BCT_assertFalse;
[[0.1] call _trySup, "bcombat_fnc_suppress should allow fresh remembered suppression when ray is clear"] call BCT_assertTrue;
_mate setPosATL [4200, 4215, 0];
[[0.1] call _trySup, "bcombat_fnc_suppress should reject remembered suppression when friendly is on remembered ray"] call BCT_assertFalse;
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
[_shooter checkAIFeature "FIREWEAPON", "task_clear while LOF-blocked must retain FIREWEAPON inhibit via post-task hold"] call BCT_assertFalse;
_mate setPosATL [4215, 4220, 0];
private _holdReleased = [{ _shooter checkAIFeature "FIREWEAPON" && { !(_shooter getVariable ["bcombat_lof_blocked", false]) } }, 2, 0.05] call BCT_waitUntil;
[_holdReleased, "post-task LOF hold must restore FIREWEAPON once blocker clears"] call BCT_assertTrue;
_geoGrp setCombatMode "BLUE";
deleteVehicle _altEnemy;

// =========================================================================
// 3. Live Mid-Action Crossing, Resume, Mission Lock & Standalone Suppress Watcher
// =========================================================================
// FIREWEAPON inhibit does not cut a burst the engine has already started: an MX SW AI burst is 8 rounds at
// ~0.2s spacing (up to ~1.6s). Wait until the shot counter _var on _u has been quiet for 0.6s (max 3s).
private _waitQuiet = {
	params ["_u", "_var"];
	private _n = _u getVariable [_var, 0];
	private _since = time;
	[{
		private _now = _u getVariable [_var, 0];
		if (_now != _n) then { _n = _now; _since = time; };
		(time - _since) >= 0.6
	}, 3, 0.05] call BCT_waitUntil
};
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

private _firedInitial = [{ (_liveState getOrDefault ["directActive", false]) && { (_liveShooter getVariable ["BCT_shots", 0]) > 0 } }, 5, 0.05] call BCT_waitUntil;
[_firedInitial, "positive control: clear-lane task_fire should emit actual FiredMan shots"] call BCT_assertTrue;

// Cross friendly into the near-muzzle side ray while enemy stays visible on centerline!
_liveFriend setPosATL [4400.35, 4203, 0];
private _midBlocked = [{
	(_liveState getOrDefault ["lofBlocked", false])
		&& { !(_liveShooter checkAIFeature "FIREWEAPON") }
}, 2, 0.05] call BCT_waitUntil;
[_midBlocked, "mid-burst friendly crossing should inhibit active task_fire while enemy stays visible"] call BCT_assertTrue;
[[_liveShooter, _liveEnemy] call bcombat_fnc_is_visible, "enemy should remain visible during mid-burst near-muzzle crossing"] call BCT_assertTrue;

// Verify zero shots in the settled blocked window, once the in-flight burst has finished.
[_liveShooter, "BCT_shots"] call _waitQuiet;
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

// LOF-01a: Hold-fire mid-inhibit must retain LOF inhibit while blocked, cancel buffered doFire, and emit zero shots
_liveFriend setPosATL [4400.35, 4203, 0];
private _reBlocked = [{ _liveState getOrDefault ["lofBlocked", false] && { !(_liveShooter checkAIFeature "FIREWEAPON") } }, 2, 0.05] call BCT_waitUntil;
[_reBlocked, "second crossing should re-inhibit task_fire"] call BCT_assertTrue;
// Let any pre-inhibit MX SW burst tail finish before the BLUE switch, as for the first crossing.
// A fixed 1.2 s sleep once counted one extra shot under parallel-shard load (9 vs 8), most likely a late tail round.
[_liveShooter, "BCT_shots"] call _waitQuiet;
private _shotsBeforeBlue = _liveShooter getVariable ["BCT_shots", 0];
_liveGrp setCombatMode "BLUE";
_liveShooter setUnitCombatMode "BLUE";
private _hfExit = [{ !([_liveShooter] call bcombat_fnc_has_task) }, 2, 0.05] call BCT_waitUntil;
[_hfExit, "hold-fire while LOF-inhibited should exit task_fire cleanly"] call BCT_assertTrue;
[_liveShooter checkAIFeature "FIREWEAPON", "hold-fire exit while blocker remains must keep FIREWEAPON inhibited"] call BCT_assertFalse;
private _shotsAtHfExit = _liveShooter getVariable ["BCT_shots", 0];
[_shotsAtHfExit, _shotsBeforeBlue, "hold-fire switch while settled-inhibited must emit zero shots during exit"] call BCT_assertEqual;
sleep 2.5;
[_liveShooter getVariable ["BCT_shots", 0], _shotsAtHfExit, "hold-fire while blocked must emit zero shots after task exit"] call BCT_assertEqual;
[_liveShooter checkAIFeature "FIREWEAPON", "FIREWEAPON must stay inhibited across hold-fire window while blocker remains"] call BCT_assertFalse;

// Clearing the blocker while still in BLUE keeps direct-fire hold active (zero residual buffered doFire shots);
// returning to YELLOW with a clear corridor then releases FIREWEAPON and resumes firing cleanly.
_liveFriend setPosATL [4420, 4220, 0];
sleep 1.5;
[_liveShooter getVariable ["BCT_shots", 0], _shotsAtHfExit, "clearing blocker in BLUE must emit zero residual doFire shots"] call BCT_assertEqual;
[_liveShooter checkAIFeature "FIREWEAPON", "direct-fire LOF hold must keep FIREWEAPON inhibited while unit remains BLUE"] call BCT_assertFalse;

// LOF-01b: YELLOW 4s continuous-block timeout must keep FIREWEAPON inhibited while blocked, then resume when clear
_liveGrp setCombatMode "YELLOW";
_liveShooter setUnitCombatMode "YELLOW";
private _blueBackToYellow = [{ _liveShooter checkAIFeature "FIREWEAPON" }, 3, 0.05] call BCT_waitUntil;
[_blueBackToYellow, "returning to YELLOW on clear lane should release post-task LOF hold"] call BCT_assertTrue;
[_liveShooter] call bcombat_fnc_task_clear;
_liveShooter doWatch (ASLToAGL (eyePos _liveEnemy));
// In one failing run the autorifleman had switched to its pistol and fired nothing in the window (most likely
// an empty belt after the earlier cases; not confirmed), so refill. Start only once it sees the enemy clearly. Straight after the earlier bursts the
// VIEW score to the enemy reads 0.1-0.5 and climbs back to 0.9 over about 6-7 s, as if a cloud (most likely
// impact dust, not confirmed) were clearing. A task started inside that window opened without a direct
// engagement (directActive stayed false), which this case needs.
_liveShooter setVehicleAmmo 1;
private _toSeeT0 = time;
private _toView0 = [_liveShooter, _liveEnemy] call bcombat_fnc_visibility;
private _toSees = [{ ([_liveShooter, _liveEnemy] call bcombat_fnc_visibility) >= 0.9 }, 20, 0.05] call BCT_waitUntil;
diag_log format ["[BCOMBAT_TEST] INFO test_lof_safety: YELLOW timeout view %1 -> %2 after %3 s", _toView0 toFixed 2, ([_liveShooter, _liveEnemy] call bcombat_fnc_visibility) toFixed 2, (time - _toSeeT0) toFixed 1];
[_toSees, format ["YELLOW timeout shooter should see the enemy clearly before the task starts (view=%1)", [_liveShooter, _liveEnemy] call bcombat_fnc_visibility]] call BCT_assertTrue;
private _toStarted = [_liveShooter, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_liveEnemy, 2]] call bcombat_fnc_task_set;
[_toStarted, "YELLOW timeout test task_fire should start"] call BCT_assertTrue;
private _toState = _liveShooter getVariable ["bcombat_fire_state", createHashMap];
_toState set ["engageUntil", time + 12];
private _toShotsStart = _liveShooter getVariable ["BCT_shots", 0];
private _toFired = [{ (_toState getOrDefault ["directActive", false]) && { (_liveShooter getVariable ["BCT_shots", 0]) > _toShotsStart } }, 6, 0.05] call BCT_waitUntil;
[_toFired, "YELLOW timeout test should emit initial shots on clear lane"] call BCT_assertTrue;
_liveFriend setPosATL [4400.35, 4203, 0];
private _toInhibited = [{ (_toState getOrDefault ["lofBlocked", false]) && { !(_liveShooter checkAIFeature "FIREWEAPON") } }, 3, 0.05] call BCT_waitUntil;
[_toInhibited, "YELLOW timeout test should inhibit when blocker enters"] call BCT_assertTrue;
private _toExited = [{ !([_liveShooter] call bcombat_fnc_has_task) }, 6, 0.05] call BCT_waitUntil;
[_toExited, "4s continuous block bound should exit task_fire cleanly"] call BCT_assertTrue;
sleep 1.0;
private _shotsAtToExit = _liveShooter getVariable ["BCT_shots", 0];
sleep 2.5;
[_liveShooter getVariable ["BCT_shots", 0], _shotsAtToExit, "4s block timeout must emit zero shots after task exit while blocker remains"] call BCT_assertEqual;
[_liveShooter checkAIFeature "FIREWEAPON", "4s block timeout must keep FIREWEAPON inhibited while blocker remains"] call BCT_assertFalse;

// Once blocker leaves, hold releases and a fresh clear engagement can fire
_liveFriend setPosATL [4420, 4220, 0];
private _toReleased = [{ _liveShooter checkAIFeature "FIREWEAPON" }, 2, 0.05] call BCT_waitUntil;
[_toReleased, "post-timeout hold must restore FIREWEAPON once blocker clears"] call BCT_assertTrue;
private _shotsBeforeFresh = _liveShooter getVariable ["BCT_shots", 0];
[_liveShooter, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_liveEnemy, 2]] call bcombat_fnc_task_set;
private _resumedAfterHold = [{ (_liveShooter getVariable ["BCT_shots", 0]) > _shotsBeforeFresh }, 5, 0.05] call BCT_waitUntil;
[_resumedAfterHold, "fresh task_fire after post-timeout release should fire cleanly"] call BCT_assertTrue;
[_liveShooter] call bcombat_fnc_task_clear;

// Pre-existing mission FIREWEAPON lock preservation
_liveShooter disableAI "FIREWEAPON";
[_liveShooter, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_liveEnemy, 1]] call bcombat_fnc_task_set;
sleep 0.35;
_liveFriend setPosATL [4420, 4220, 0];
sleep 0.55;
[_liveShooter] call bcombat_fnc_task_clear;
[_liveShooter checkAIFeature "FIREWEAPON", "LOF safety must preserve a pre-existing mission FIREWEAPON lock after block/clear/cleanup"] call BCT_assertFalse;
_liveShooter enableAI "FIREWEAPON";

// LOF-05: Standalone bcombat_fnc_suppress 6s watcher: blocked crossing, renewal while blocked,
// and renewal after lane clears must preserve blocked state and recover FIREWEAPON before expiry.
_liveGrp setCombatMode "YELLOW";
_liveShooter setUnitCombatMode "YELLOW";
_liveFriend setPosATL [4420, 4220, 0];
private _supWatchStarted = [_liveShooter, _liveEnemy, 6.0] call bcombat_fnc_suppress;
[_supWatchStarted, "standalone 6s bcombat_fnc_suppress should start on clear lane"] call BCT_assertTrue;
[!isNil { _liveShooter getVariable "bcombat_lof_watch" }, "standalone 6s suppress should attach LOF watcher"] call BCT_assertTrue;
_liveFriend setPosATL [4400, 4220, 0];
private _supBlocked = [{
	(_liveShooter getVariable ["bcombat_lof_blocked", false])
		&& { !(_liveShooter checkAIFeature "FIREWEAPON") }
}, 2, 0.05] call BCT_waitUntil;
[_supBlocked, "standalone suppress watcher should inhibit when friendly enters firing ray"] call BCT_assertTrue;

// Renewal while still blocked must fail and keep FIREWEAPON inhibited
private _renewWhileBlocked = [_liveShooter, _liveEnemy, 4.0] call bcombat_fnc_suppress;
[_renewWhileBlocked, "renewing standalone suppression while lane is still blocked must return false"] call BCT_assertFalse;
[_liveShooter checkAIFeature "FIREWEAPON", "blocked renewal must keep FIREWEAPON inhibited"] call BCT_assertFalse;

// Move ally clear and renew inside the same unscheduled block before PFH ticks
private _renewOk = false;
isNil {
	_liveFriend setPosATL [4420, 4220, 0];
	_renewOk = [_liveShooter, _liveEnemy, 4.0] call bcombat_fnc_suppress;
};
[_renewOk, "renewing standalone suppression once lane clears should succeed"] call BCT_assertTrue;
[!isNil { _liveShooter getVariable "bcombat_lof_watch" } && { _liveShooter getVariable ["bcombat_lof_blocked", false] }, "renewed watcher must retain blocked state while inhibit is active"] call BCT_assertTrue;
private _renewRecovered = [{
	!(_liveShooter getVariable ["bcombat_lof_blocked", false])
		&& { _liveShooter checkAIFeature "FIREWEAPON" }
}, 2.5, 0.05] call BCT_waitUntil;
[_renewRecovered, "renewed standalone suppression must release FIREWEAPON after hysteresis well before 4s expiry"] call BCT_assertTrue;

[_liveShooter, true] call bcombat_fnc_lof_watch_stop;
[_liveShooter checkAIFeature "FIREWEAPON", "stopping standalone suppress watcher must restore FIREWEAPON"] call BCT_assertTrue;

// Standalone suppress that stays blocked until duration expiry must release FIREWEAPON on expiry (no permanent hold)
_liveFriend setPosATL [4420, 4220, 0];
private _supExpStarted = [_liveShooter, _liveEnemy, 1.0] call bcombat_fnc_suppress;
[_supExpStarted, "short standalone suppress should start on clear lane"] call BCT_assertTrue;
_liveFriend setPosATL [4400, 4220, 0];
private _supExpBlocked = [{
	(_liveShooter getVariable ["bcombat_lof_blocked", false])
		&& { !(_liveShooter checkAIFeature "FIREWEAPON") }
}, 2, 0.05] call BCT_waitUntil;
[_supExpBlocked, "short standalone suppress should inhibit when ally enters corridor"] call BCT_assertTrue;
private _supExpReleased = [{
	!(_liveShooter getVariable ["bcombat_lof_blocked", false])
		&& { _liveShooter checkAIFeature "FIREWEAPON" }
		&& { isNil { _liveShooter getVariable "bcombat_lof_watch" } }
}, 3, 0.05] call BCT_waitUntil;
[_supExpReleased, "expired standalone suppress must release FIREWEAPON even while ally remains on lane"] call BCT_assertTrue;

// Late-entering ally after danger_handle_queue dispatch (sidestep off, no fire order issued):
// final gate must withhold doFire, exit cleanly, and NEVER disable/hold FIREWEAPON.
bcombat_allow_lof_sidestep = false;
_liveFriend setPosATL [4420, 4220, 0];
_liveShooter setVariable ["bcombat_suppression_level", 0];
_liveShooter setDir 0;
_liveShooter doWatch (ASLToAGL (eyePos _liveEnemy));
_liveShooter reveal [_liveEnemy, 4];
private _lateReady = [{ [_liveShooter, _liveEnemy] call bcombat_fnc_is_visible && { ([_liveShooter, _liveEnemy] call bcombat_fnc_knprec) < 2 } }, 5, 0.05] call BCT_waitUntil;
[_lateReady, "shooter should clearly perceive enemy before late-entry danger-queue check"] call BCT_assertTrue;
private _lateTaskName = "";
private _lateState = createHashMap;
isNil {
	[_liveShooter, [[8, getPosATL _liveEnemy, time + 5, _liveEnemy]]] call bcombat_fnc_danger_handle_queue;
	_lateTaskName = [_liveShooter] call bcombat_fnc_task_get_name;
	_lateState = _liveShooter getVariable ["bcombat_fire_state", createHashMap];
	_liveFriend setPosATL [4400, 4220, 0];
};
[_lateTaskName, "bcombat_fnc_task_fire", "clear danger_handle_queue dispatch should queue task_fire before ally steps in"] call BCT_assertEqual;
private _lateExited = [{ !([_liveShooter] call bcombat_fnc_has_task) }, 2, 0.05] call BCT_waitUntil;
[_lateExited, "rejected task_fire with no issued fire order should exit immediately"] call BCT_assertTrue;
[_lateState getOrDefault ["directActive", false], "late-entry final gate must withhold doFire"] call BCT_assertFalse;
[_lateState getOrDefault ["lofRejected", false], "late-entry rejected request should mark lofRejected=true"] call BCT_assertTrue;
[_liveShooter checkAIFeature "FIREWEAPON", "rejected shot with no fire order must NOT disable FIREWEAPON"] call BCT_assertTrue;
[_liveShooter getVariable ["bcombat_lof_blocked", false], "rejected shot with no fire order must NOT leave bcombat_lof_blocked set"] call BCT_assertFalse;
[isNil { _liveShooter getVariable "bcombat_lof_watch" }, "rejected shot with no fire order must NOT leave a persistent LOF watcher"] call BCT_assertTrue;
[_liveShooter checkAIFeature "AUTOTARGET", "rejected shot exit must restore AUTOTARGET"] call BCT_assertTrue;
sleep 1.0;
[_liveShooter checkAIFeature "FIREWEAPON", "FIREWEAPON must remain enabled after rejected shot exit while ally stays on lane"] call BCT_assertTrue;
_liveFriend setPosATL [4420, 4220, 0];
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

// 4a. Default false -> zero movement and no weapon inhibit
bcombat_allow_lof_sidestep = false;
private _ssStartPos = getPosATL _ssUnit;
_ssGrp setCombatMode "YELLOW";
[_ssUnit, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_ssEnemy, 1]] call bcombat_fnc_task_set;
private _ss4aDone = [{ !([_ssUnit] call bcombat_fnc_has_task) }, 2, 0.05] call BCT_waitUntil;
[_ss4aDone, "blocked task_fire with sidestep=false and no fire order should exit cleanly"] call BCT_assertTrue;
[_ssUnit distance2D _ssStartPos < 0.3, format ["default bcombat_allow_lof_sidestep=false must not move shooter (dist=%1)", _ssUnit distance2D _ssStartPos]] call BCT_assertTrue;
[_ssUnit checkAIFeature "FIREWEAPON", "blocked task_fire with sidestep=false must not leave FIREWEAPON disabled"] call BCT_assertTrue;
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

// Probe wall rejection away from the live path, since the engine can retain deleted obstacles.
_ssUnit setPosATL [4500, 4220, 0];
_ssBlocker setPosATL [4500, 4222, 0];
private _wallL = createVehicle ["Land_CncWall4_F", [4498.5, 4220, 0], [], 0, "CAN_COLLIDE"];
private _wallR = createVehicle ["Land_CncWall4_F", [4501.5, 4220, 0], [], 0, "CAN_COLLIDE"];
_wallL setDir 90;
_wallR setDir 90;
_cleanupObjs append [_wallL, _wallR];
[[_ssUnit, _ssEnemy, [_ssBlocker], false] call bcombat_fnc_lof_find_sidestep_pos, [], "sidestep must reject when both lateral sides are walled"] call BCT_assertEqual;
deleteVehicle _wallL;
deleteVehicle _wallR;
_ssUnit setPosATL [4500, 4200, 0];
_ssBlocker setPosATL [4500, 4202, 0];

// Protected HOLD waypoint with tight radius -> rejected
private _holdWp = _ssGrp addWaypoint [[4500, 4200, 0], -1];
_holdWp setWaypointType "HOLD";
_holdWp setWaypointCompletionRadius 1.0;
_ssGrp setCurrentWaypoint _holdWp;
[[_ssUnit, _ssEnemy, [_ssBlocker], false] call bcombat_fnc_lof_find_sidestep_pos, [], "sidestep must respect tight HOLD waypoint completion radius"] call BCT_assertEqual;
deleteWaypoint _holdWp;
doStop _ssUnit;
sleep 0.1;
_ssUnit doFollow _ssUnit;
private _ssIdle = [{ currentCommand _ssUnit == "" && { unitReady _ssUnit } }, 3, 0.05] call BCT_waitUntil;
[_ssIdle, "shooter should be idle after the HOLD waypoint is removed"] call BCT_assertTrue;

// 4c. Give the native move room to turn. At 2 m on the centreline it could
// stall partway, with the squadmate still blocking the shot at task timeout.
private _ssLiveBlockerPos = [4500, 4202.8, 0];
_ssUnit setPosATL [4500, 4200, 0];
_ssBlocker setPosATL _ssLiveBlockerPos;
_ssUnit setDir 0;
_ssUnit setVariable ["bcombat_lof_sidestep_until", -100];
_ssUnit setVariable ["BCT_ssShots", 0];
// Raise the rifle first. An AWARE soldier starts the step with the rifle lowered and raises it on the way.
// In about one run in four that raise turned the soldier back to face the enemy, and it stood there with the
// move still pending, about 0.85 m along, until the step timed out (traced with per-frame animationState).
_ssUnit playMoveNow "AmovPercMstpSrasWrflDnon";
private _ssRaised = [{ animationState _ssUnit == "amovpercmstpsraswrfldnon" }, 3, 0.05] call BCT_waitUntil;
[_ssRaised, format ["live sidestep shooter should start with the rifle raised (anim=%1)", animationState _ssUnit]] call BCT_assertTrue;
private _ssInitialLof = [_ssUnit, _ssEnemy, false, _ssEnemy, true] call bcombat_fnc_lof_eval;
[_ssInitialLof select 1, [_ssBlocker], "live sidestep must start with exactly one squadmate blocking the shot"] call BCT_assertEqual;
private _ssStarted = [_ssUnit, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_ssEnemy, 1]] call bcombat_fnc_task_set;
[_ssStarted, "opt-in sidestep task_fire should start"] call BCT_assertTrue;
private _ssLiveState = _ssUnit getVariable ["bcombat_fire_state", createHashMap];
private _ssMoved = [{ (_ssUnit distance2D [4500, 4200, 0]) > 1.2 }, 5, 0.05] call BCT_waitUntil;
[_ssMoved, format ["opt-in sidestep should move shooter laterally to clear squadmate (dist=%1)", _ssUnit distance2D [4500, 4200, 0]]] call BCT_assertTrue;
private _ssClearedAndFired = [{
	([_ssUnit, _ssEnemy, false, _ssEnemy] call bcombat_fnc_is_lof_clear)
		&& { (_ssUnit getVariable ["BCT_ssShots", 0]) > 0 }
}, 6, 0.05] call BCT_waitUntil;
[_ssClearedAndFired, format ["after sidestepping clear of squadmate, shooter should verify clear LOF and fire (pos=%1 goal=%2 command=%3 LOF=%4 shots=%5)",
	getPosATL _ssUnit, _ssLiveState getOrDefault ["sidestepLastPos", []], currentCommand _ssUnit,
	[_ssUnit, _ssEnemy, false, _ssEnemy, true] call bcombat_fnc_lof_eval, _ssUnit getVariable ["BCT_ssShots", 0]
]] call BCT_assertTrue;
[_ssUnit] call bcombat_fnc_task_clear;

// 4d. Mid-step cancellation via setting toggle inhibits during the step and restores FIREWEAPON on exit when no fire order was issued
_ssUnit setPosATL [4500, 4200, 0];
_ssUnit setDir 0;
_ssUnit setVariable ["bcombat_lof_sidestep_until", -100];
[_ssUnit, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_ssEnemy, 1]] call bcombat_fnc_task_set;
private _ssEntered = [{ _ssUnit getVariable ["bcombat_lof_sidestep_active", false] }, 2, 0.02] call BCT_waitUntil;
[_ssEntered, "sidestep should enter active state before mid-step cancel check"] call BCT_assertTrue;
[_ssUnit checkAIFeature "FIREWEAPON", "active sidestep must inhibit FIREWEAPON while stepping"] call BCT_assertFalse;
bcombat_allow_lof_sidestep = false;
private _ssCancelled = [{ !(_ssUnit getVariable ["bcombat_lof_sidestep_active", false]) && { !([_ssUnit] call bcombat_fnc_has_task) } }, 2, 0.05] call BCT_waitUntil;
[_ssCancelled, "toggling bcombat_allow_lof_sidestep=false mid-step should cancel sidestep and exit task_fire cleanly"] call BCT_assertTrue;
[_ssUnit checkAIFeature "FIREWEAPON", "cancelled sidestep with no issued bCombat fire order must restore FIREWEAPON on exit"] call BCT_assertTrue;
[_ssUnit getVariable ["bcombat_lof_blocked", false], "cancelled sidestep with no fire order must not leave bcombat_lof_blocked set"] call BCT_assertFalse;
_ssGrp setCombatMode "BLUE";

// 4e. LOF-07: Same-target task_fire refresh during active sidestep must NOT stall move or re-enable FIREWEAPON
bcombat_allow_lof_sidestep = true;
_ssUnit setPosATL [4500, 4200, 0];
_ssBlocker setPosATL _ssLiveBlockerPos;
_ssUnit setDir 0;
_ssUnit doWatch (ASLToAGL (eyePos _ssEnemy));
_ssUnit setVariable ["bcombat_lof_sidestep_until", -100];
_ssUnit setVariable ["BCT_ssShots", 0];
_ssGrp setCombatMode "YELLOW";
[_ssUnit, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_ssEnemy, 1]] call bcombat_fnc_task_set;
private _ssEntered2 = [{ _ssUnit getVariable ["bcombat_lof_sidestep_active", false] }, 2, 0.02] call BCT_waitUntil;
[_ssEntered2, "sidestep should enter active state before same-target refresh test"] call BCT_assertTrue;
private _ssState2 = _ssUnit getVariable ["bcombat_fire_state", createHashMap];
private _ssRefreshOk = false;
private _ssActiveAfterRefresh = false;
private _ssFireAfterRefresh = true;
private _ssSpeedAfterRefresh = 0;
isNil {
	_ssBlocker setPosATL [4520, 4202, 0];
	_ssRefreshOk = [_ssUnit, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_ssEnemy, 1]] call bcombat_fnc_task_set;
	_ssActiveAfterRefresh = _ssState2 getOrDefault ["sidestepActive", false];
	_ssFireAfterRefresh = _ssUnit checkAIFeature "FIREWEAPON";
	_ssSpeedAfterRefresh = getForcedSpeed _ssUnit;
};
[_ssRefreshOk, "same-target refresh during active sidestep should succeed"] call BCT_assertTrue;
[_ssActiveAfterRefresh, "same-target refresh must leave sidestepActive intact"] call BCT_assertTrue;
[_ssFireAfterRefresh, "same-target refresh during active sidestep must keep FIREWEAPON inhibited until completion"] call BCT_assertFalse;
[_ssSpeedAfterRefresh < 0, format ["same-target refresh must not apply forceSpeed 0 during sidestep (got %1)", _ssSpeedAfterRefresh]] call BCT_assertTrue;
private _ssDoneAfterRefresh = [{
	!(_ssUnit getVariable ["bcombat_lof_sidestep_active", false])
		&& { _ssUnit checkAIFeature "FIREWEAPON" }
		&& { (_ssUnit getVariable ["BCT_ssShots", 0]) > 0 }
}, 6, 0.05] call BCT_waitUntil;
[_ssDoneAfterRefresh, "sidestep should complete and resume firing after same-target refresh"] call BCT_assertTrue;
[_ssUnit] call bcombat_fnc_task_clear;
_ssGrp setCombatMode "BLUE";

// =========================================================================
// 5. LOF-02 (Perception Loss & Memory Expiry), LOF-03 (Unresolved Attack Target), LOF-06 (Suppress Ownership)
// =========================================================================
private _advGrp = createGroup [west, true];
private _advShooter = _advGrp createUnit ["B_Soldier_AR_F", [4700, 4200, 0], [], 0, "NONE"];
private _advFriend = _advGrp createUnit ["B_Soldier_F", [4720, 4220, 0], [], 0, "NONE"];
private _advEnemyA = [east, [4700, 4265, 0]] call BCT_spawnUnit;
private _advEnemyB = [east, [4718, 4265, 0]] call BCT_spawnUnit;
_cleanupUnits append [_advShooter, _advFriend, _advEnemyA, _advEnemyB];
{
	_x allowDamage false;
	_x allowFleeing 0;
	_x setUnitPos "UP";
} forEach [_advShooter, _advFriend, _advEnemyA, _advEnemyB];
{ removeAllWeapons _x; _x disableAI "ALL"; } forEach [_advFriend, _advEnemyA, _advEnemyB];
{ _advShooter disableAI _x; } forEach ["MOVE", "PATH", "AUTOCOMBAT", "FSM"];
_advShooter setDir 0;
_advShooter doWatch (ASLToAGL (eyePos _advEnemyA));
[_advShooter, 8] call BCT_waitUnitInit;
[_advFriend, 8] call BCT_waitUnitInit;
_advShooter reveal [_advEnemyA, 4];
_advShooter reveal [_advEnemyB, 4];
_advShooter setVariable ["BCT_advShots", 0];
_advShooter addEventHandler ["FiredMan", {
	private _u = _this select 0;
	_u setVariable ["BCT_advShots", (_u getVariable ["BCT_advShots", 0]) + 1];
}];

// LOF-02a: VIEW loss via real SmokeShell while suppressive fire is off must continue monitoring active direct order
bcombat_allow_suppressive_fire = false;
_advGrp setCombatMode "YELLOW";
[_advShooter, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_advEnemyA, 2]] call bcombat_fnc_task_set;
private _advState = _advShooter getVariable ["bcombat_fire_state", createHashMap];
_advState set ["engageUntil", time + 18];
private _advInitFired = [{ (_advState getOrDefault ["directActive", false]) && { (_advShooter getVariable ["BCT_advShots", 0]) >= 2 } }, 5, 0.05] call BCT_waitUntil;
[_advInitFired, "LOF-02a positive control: clear direct task should emit >= 2 shots before smoke"] call BCT_assertTrue;

private _advSmoke = "SmokeShell" createVehicle [4700, 4230, 0];
_cleanupObjs pushBack _advSmoke;
private _advSmokeHidden = [{
	!([_advShooter, _advEnemyA] call bcombat_fnc_is_visible)
		&& { !(_advState getOrDefault ["visible", true]) }
}, 16, 0.1] call BCT_waitUntil;
[_advSmokeHidden, "LOF-02a SmokeShell should obscure enemy and flip task_fire visible=false"] call BCT_assertTrue;

_advFriend setPosATL [4700, 4225, 0];
private _advBlockedAfterSmoke = [{
	(_advState getOrDefault ["lofBlocked", false])
		&& { !(_advShooter checkAIFeature "FIREWEAPON") }
}, 3, 0.05] call BCT_waitUntil;
[_advBlockedAfterSmoke, "LOF-02a crossing after smoke VIEW loss must inhibit active direct order"] call BCT_assertTrue;
[_advShooter, "BCT_advShots"] call _waitQuiet;
private _advShotsBlocked = _advShooter getVariable ["BCT_advShots", 0];
sleep 1.5;
[_advShooter getVariable ["BCT_advShots", 0], _advShotsBlocked, "LOF-02a inhibited unit after smoke VIEW loss must emit zero shots"] call BCT_assertEqual;
[_advShooter] call bcombat_fnc_task_clear;
_advFriend setPosATL [4720, 4220, 0];
private _advHoldDone = [{ _advShooter checkAIFeature "FIREWEAPON" }, 2, 0.05] call BCT_waitUntil;
[_advHoldDone, "LOF-02a post-task hold should release once ally leaves after smoke"] call BCT_assertTrue;
deleteVehicle _advSmoke;
_advGrp setCombatMode "BLUE";

// LOF-02b: Remembered contact expiry during task-managed suppression must retire owned suppressFor
bcombat_allow_suppressive_fire = true;
bcombat_suppressive_fire_distance = [20, 300];
bcombat_suppressive_fire_duration = [6, 6];
BCT_t7OrigGetKnowledge = bcombat_fnc_get_target_knowledge;
private _origVis = bcombat_fnc_visibility;
BCT_t7KnowledgeAge = 11.8;
BCT_t7KnowledgePos = getPosASL _advEnemyA;
BCT_t7AdvEnemyA = _advEnemyA;
bcombat_fnc_visibility = { 0 };
bcombat_fnc_get_target_knowledge = {
	params ["_u", "_e"];
	if (_e == BCT_t7AdvEnemyA) exitWith { [true, BCT_t7KnowledgeAge, 2, BCT_t7KnowledgePos] };
	[_u, _e] call BCT_t7OrigGetKnowledge
};
// Ensure _advShooter's engine target is _advEnemyA (not _advEnemyB from smoke window)
_advShooter doTarget _advEnemyA;
_advGrp setCombatMode "YELLOW";
[_advShooter, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_advEnemyA, 1]] call bcombat_fnc_task_set;
private _advSupState = _advShooter getVariable ["bcombat_fire_state", createHashMap];
_advSupState set ["engageUntil", time + 8];
private _advSupStarted = [{
	(_advSupState getOrDefault ["suppressActiveUntil", 0]) > time
		&& { (_advShooter getVariable ["bcombat_lof_suppress_until", 0]) > time }
}, 3, 0.05] call BCT_waitUntil;
[_advSupStarted, "LOF-02b task_fire should start owned suppression while memory is fresh"] call BCT_assertTrue;

BCT_t7KnowledgeAge = 13.0;
private _advSupRetired = [{
	(_advSupState getOrDefault ["suppressActiveUntil", -1]) == 0
		&& { isNil { _advShooter getVariable "bcombat_lof_suppress_until" } }
}, 3, 0.05] call BCT_waitUntil;
[_advSupRetired, "LOF-02b expired target memory during task suppression must retire owned bcombat_lof_suppress_until"] call BCT_assertTrue;
[_advShooter] call bcombat_fnc_task_clear;
_advGrp setCombatMode "BLUE";
bcombat_fnc_get_target_knowledge = BCT_t7OrigGetKnowledge;
bcombat_fnc_visibility = _origVis;
BCT_t7OrigGetKnowledge = nil;
BCT_t7KnowledgeAge = nil;
BCT_t7KnowledgePos = nil;
BCT_t7AdvEnemyA = nil;

// LOF-03: Suppression checks resolved alternate getAttackTarget without failing closed on unresolved targets,
// and direct-fire watching never false-blocks on an alternate or unresolved getAttackTarget.
// (placed in an isolated smoke-free lane at X=4850)
private _t3Grp = createGroup [west, true];
private _t3Shooter = _t3Grp createUnit ["B_Soldier_AR_F", [4850, 4200, 0], [], 0, "NONE"];
private _t3Friend = _t3Grp createUnit ["B_Soldier_F", [4870, 4220, 0], [], 0, "NONE"];
private _t3EnemyA = [east, [4850, 4265, 0]] call BCT_spawnUnit;
private _t3EnemyB = [east, [4868, 4265, 0]] call BCT_spawnUnit;
_cleanupUnits append [_t3Shooter, _t3Friend, _t3EnemyA, _t3EnemyB];
{
	_x allowDamage false;
	_x allowFleeing 0;
	_x setUnitPos "UP";
} forEach [_t3Shooter, _t3Friend, _t3EnemyA, _t3EnemyB];
{ removeAllWeapons _x; _x disableAI "ALL"; } forEach [_t3Friend, _t3EnemyA, _t3EnemyB];
{ _t3Shooter disableAI _x; } forEach ["MOVE", "PATH", "AUTOCOMBAT", "FSM"];
_t3Shooter setDir 0;
_t3Shooter doWatch (ASLToAGL (eyePos _t3EnemyA));
[_t3Shooter, 8] call BCT_waitUnitInit;
[_t3Friend, 8] call BCT_waitUnitInit;
_t3Shooter reveal [_t3EnemyA, 4];
_t3Shooter reveal [_t3EnemyB, 4];

private _t3VisReady = [{ [_t3Shooter, _t3EnemyA] call bcombat_fnc_is_visible && { [_t3Shooter, _t3EnemyB] call bcombat_fnc_is_visible } }, 6, 0.1] call BCT_waitUntil;
[_t3VisReady, "LOF-03 enemies A and B should be visible"] call BCT_assertTrue;
_t3Grp setCombatMode "YELLOW";
_t3Shooter setVariable ["BCT_t3Shots", 0];
_t3Shooter addEventHandler ["FiredMan", {
	private _u = _this select 0;
	_u setVariable ["BCT_t3Shots", (_u getVariable ["BCT_t3Shots", 0]) + 1];
}];
// Keep B out of play while the engine acquires A, or AUTOTARGET can settle on B instead.
_t3EnemyB setCaptive true;
_t3Shooter doFire _t3EnemyA;
private _gotAtkA = [{ (getAttackTarget _t3Shooter) == _t3EnemyA && { (_t3Shooter getVariable ["BCT_t3Shots", 0]) > 0 } }, 5, 0.05] call BCT_waitUntil;
_t3EnemyB setCaptive false;
[_gotAtkA, "LOF-03 setup should acquire engine getAttackTarget == _t3EnemyA"] call BCT_assertTrue;
_t3Shooter doWatch objNull;
[(getAttackTarget _t3Shooter) == _t3EnemyA, "LOF-03 pre-check should still have getAttackTarget == _t3EnemyA"] call BCT_assertTrue;
[isNull (assignedTarget _t3Shooter) || { (assignedTarget _t3Shooter) == _t3EnemyB }, "LOF-03 pre-check assignedTarget should be null or B"] call BCT_assertTrue;

private _savedAllowTargeting3 = bcombat_allow_targeting;
bcombat_allow_targeting = false;
private _origVis3 = bcombat_fnc_visibility;
private _origKnow3 = bcombat_fnc_get_target_knowledge;
BCT_t7EnemyAVis = 1;
BCT_t7EnemyAAge = 0.5;
BCT_t7EnemyA = _t3EnemyA;
BCT_t7EnemyB = _t3EnemyB;
bcombat_fnc_visibility = {
	params ["_u", "_e"];
	if (_e == BCT_t7EnemyA) exitWith { BCT_t7EnemyAVis };
	1
};
bcombat_fnc_get_target_knowledge = {
	params ["_u", "_e"];
	if (_e == BCT_t7EnemyA) exitWith { [BCT_t7EnemyAAge < 12, BCT_t7EnemyAAge, 2, getPosASL BCT_t7EnemyA] };
	[true, 0.5, 2, getPosASL BCT_t7EnemyB]
};

private _t703ClearCtrl = false;
private _t703VisBlocked = true;
private _t703StaleAllowed = false;
private _t703SafetyBypass = false;
isNil {
	// Block A's ray while B's ray stays clear and getAttackTarget == A
	_t3Friend setPosATL [4850, 4225, 0];
	BCT_t7EnemyAVis = 1;
	BCT_t7EnemyAAge = 0.5;
	_t703VisBlocked = [_t3Shooter, _t3EnemyB, 2.0] call bcombat_fnc_suppress;

	// Make A hidden & memory-stale (unresolved) while getAttackTarget remains A -> must NOT fail closed
	BCT_t7EnemyAVis = 0;
	BCT_t7EnemyAAge = 13.0;
	_t703StaleAllowed = [_t3Shooter, _t3EnemyB, 2.0] call bcombat_fnc_suppress;
	if (_t703StaleAllowed) then { [_t3Shooter, true] call bcombat_fnc_lof_watch_stop; };

	BCT_t7EnemyAVis = 1;
	BCT_t7EnemyAAge = 0.5;
	bcombat_allow_lof_safety = false;
	_t703SafetyBypass = [_t3Shooter, _t3EnemyB, true] call bcombat_fnc_lof_is_attack_target_clear;
	bcombat_allow_lof_safety = true;

	// Positive control: A clear, B clear -> allowed
	_t3Friend setPosATL [4870, 4220, 0];
	BCT_t7EnemyAVis = 1;
	BCT_t7EnemyAAge = 0.5;
	_t703ClearCtrl = [_t3Shooter, _t3EnemyB, 2.0] call bcombat_fnc_suppress;
	if (_t703ClearCtrl) then { [_t3Shooter, true] call bcombat_fnc_lof_watch_stop; };
};
// Direct-fire watcher must NOT false-block clear B when alternate getAttackTarget A is blocked or unresolved
_t3Friend setPosATL [4850, 4225, 0];
BCT_t7EnemyAVis = 0;
BCT_t7EnemyAAge = 13.0;
[_t3Shooter, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_t3EnemyB, 1]] call bcombat_fnc_task_set;
sleep 0.5;
private _t703DirectNoFalseBlock = !(_t3Shooter getVariable ["bcombat_lof_blocked", false]) && { _t3Shooter checkAIFeature "FIREWEAPON" };
[_t3Shooter] call bcombat_fnc_task_clear;
[_t3Shooter, true] call bcombat_fnc_lof_watch_stop;

bcombat_allow_targeting = _savedAllowTargeting3;
bcombat_fnc_visibility = _origVis3;
bcombat_fnc_get_target_knowledge = _origKnow3;
BCT_t7EnemyAVis = nil;
BCT_t7EnemyAAge = nil;
BCT_t7EnemyA = nil;
BCT_t7EnemyB = nil;
_t3Grp setCombatMode "BLUE";
_t3Friend setPosATL [4870, 4220, 0];
[_t703ClearCtrl, "LOF-03 positive control: bcombat_fnc_suppress for B should succeed when alternate attackTarget A is clear"] call BCT_assertTrue;
[_t703VisBlocked, "LOF-03 bcombat_fnc_suppress for B must refuse when alternate attackTarget A is visible & blocked"] call BCT_assertFalse;
[_t703StaleAllowed, "LOF-03 bcombat_fnc_suppress for B must not fail closed when alternate attackTarget A is unresolved"] call BCT_assertTrue;
[_t703DirectNoFalseBlock, "LOF-03 direct-fire watcher for clear B must not false-block on unresolved/blocked alternate attackTarget A"] call BCT_assertTrue;
[_t703SafetyBypass, "LOF-03 bcombat_allow_lof_safety=false must bypass alternate attackTarget gate"] call BCT_assertTrue;

// LOF-06: Direct engagement cancels only bCombat-owned suppression (not mission-authored suppressFor)
private _t706State = createHashMapFromArray [
	["enemy", _t3EnemyA],
	["mode", 1],
	["engageUntil", time + 5],
	["pauseUntil", 0],
	["hardEnd", 0],
	["contactDelay", 0],
	["releaseLevel", 30],
	["overwatch", false],
	["wasInFormation", false],
	["paused", false],
	["engaged", false],
	["directActive", false],
	["enemyDistance", 65],
	["lofBlocked", false],
	["suppressActiveUntil", 0]
];
_t3Shooter setVariable ["bcombat_lof_suppress_until", nil];
_t3Grp setCombatMode "YELLOW";
[_t3Shooter, _t706State, 1] call bcombat_fnc_task_fire_engage;
[_t706State getOrDefault ["directActive", false], "LOF-06 direct engage should set directActive=true"] call BCT_assertTrue;
// Owned burst cleanup check
_t3Shooter setVariable ["bcombat_lof_suppress_until", time + 5];
[_t3Shooter, _t706State, 1] call bcombat_fnc_task_fire_engage;
[isNil { _t3Shooter getVariable "bcombat_lof_suppress_until" }, "LOF-06 direct engage should clear owned bcombat_lof_suppress_until"] call BCT_assertTrue;
[_t3Shooter, true] call bcombat_fnc_lof_watch_stop;
_t3Grp setCombatMode "BLUE";
_t3Shooter setVariable ["bcombat_fire_stopped", nil];
[_t3Shooter, "bcombat_stop_ai_state"] call bcombat_fnc_restore_ai_state;
_t3Shooter doTarget objNull;
_t3Shooter doWatch objNull;

// LOF-08: Stuck-LOF guards: protected target release, post-task target switch release,
// bounded post-task timeout, and maintenance self-heal of orphaned bcombat_lof_blocked.
_t3Grp setCombatMode "YELLOW";
_t3Friend setPosATL [4870, 4220, 0];
[_t3Shooter, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_t3EnemyA, 1]] call bcombat_fnc_task_set;
private _t708State = _t3Shooter getVariable ["bcombat_fire_state", createHashMap];
private _t708Direct = [{ _t708State getOrDefault ["directActive", false] }, 3, 0.05] call BCT_waitUntil;
[_t708Direct, "LOF-08 shooter should enter directActive on clear A before captive test"] call BCT_assertTrue;
_t3Friend setPosATL [4850, 4225, 0];
private _t708Blocked = [{ (_t3Shooter getVariable ["bcombat_lof_blocked", false]) && { !(_t3Shooter checkAIFeature "FIREWEAPON") } }, 2, 0.05] call BCT_waitUntil;
[_t708Blocked, "LOF-08 friendly on A's ray should inhibit shooter"] call BCT_assertTrue;

// 8a. Watched enemy turning captive/protected must exit task_fire and release LOF hold (never stick on target_protected)
_t3EnemyA setCaptive true;
private _t708CaptiveReleased = [{
	!([_t3Shooter] call bcombat_fnc_has_task)
		&& { !(_t3Shooter getVariable ["bcombat_lof_blocked", false]) }
		&& { _t3Shooter checkAIFeature "FIREWEAPON" }
}, 3, 0.05] call BCT_waitUntil;
[_t708CaptiveReleased, "LOF-08 watched enemy turning captive must exit task_fire and release FIREWEAPON"] call BCT_assertTrue;
_t3EnemyA setCaptive false;

// 8b. Post-task hold must release when unit switches assignedTarget to another live enemy
_t3Friend setPosATL [4870, 4220, 0];
[_t3Shooter, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_t3EnemyA, 1]] call bcombat_fnc_task_set;
private _t708State2 = _t3Shooter getVariable ["bcombat_fire_state", createHashMap];
[{ _t708State2 getOrDefault ["directActive", false] }, 3, 0.05] call BCT_waitUntil;
_t3Friend setPosATL [4850, 4225, 0];
[{ (_t3Shooter getVariable ["bcombat_lof_blocked", false]) && { !(_t3Shooter checkAIFeature "FIREWEAPON") } }, 2, 0.05] call BCT_waitUntil;
[_t3Shooter] call bcombat_fnc_task_clear;
[_t3Shooter checkAIFeature "FIREWEAPON", "LOF-08b task_clear while blocked should enter post-task hold"] call BCT_assertFalse;
_t3Shooter doTarget _t3EnemyB;
private _t708SwitchReleased = [{
	!(_t3Shooter getVariable ["bcombat_lof_blocked", false])
		&& { _t3Shooter checkAIFeature "FIREWEAPON" }
		&& { isNil { _t3Shooter getVariable "bcombat_lof_watch" } }
}, 2, 0.05] call BCT_waitUntil;
[_t708SwitchReleased, "LOF-08b post-task hold must release when unit switches assignedTarget to another enemy"] call BCT_assertTrue;
_t3Shooter doTarget objNull;

// 8c. Post-task hold must expire once its bounded deadline passes even if old blocker remains
_t3Friend setPosATL [4870, 4220, 0];
[_t3Shooter, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_t3EnemyA, 1]] call bcombat_fnc_task_set;
private _t708State3 = _t3Shooter getVariable ["bcombat_fire_state", createHashMap];
[{ _t708State3 getOrDefault ["directActive", false] }, 3, 0.05] call BCT_waitUntil;
_t3Friend setPosATL [4850, 4225, 0];
[{ (_t3Shooter getVariable ["bcombat_lof_blocked", false]) && { !(_t3Shooter checkAIFeature "FIREWEAPON") } }, 2, 0.05] call BCT_waitUntil;
[_t3Shooter] call bcombat_fnc_task_clear;
private _t708Watch = _t3Shooter getVariable ["bcombat_lof_watch", []];
[(_t708Watch param [5, -1]) > time, "LOF-08c post-task hold should stamp a bounded expiry deadline"] call BCT_assertTrue;
_t708Watch set [5, time - 0.1];
private _t708Expired = [{
	!(_t3Shooter getVariable ["bcombat_lof_blocked", false])
		&& { _t3Shooter checkAIFeature "FIREWEAPON" }
		&& { isNil { _t3Shooter getVariable "bcombat_lof_watch" } }
}, 2, 0.05] call BCT_waitUntil;
[_t708Expired, "LOF-08c expired post-task hold must release FIREWEAPON even while blocker remains"] call BCT_assertTrue;

// 8d. Maintenance tick must self-heal an orphaned bcombat_lof_blocked without an active watcher
[_t3Shooter] call bcombat_fnc_lof_inhibit_set;
[_t3Shooter getVariable ["bcombat_lof_blocked", false] && { !(_t3Shooter checkAIFeature "FIREWEAPON") }, "LOF-08d setup should inhibit shooter without watcher"] call BCT_assertTrue;
call bcombat_fnc_maintenance_tick;
[!(_t3Shooter getVariable ["bcombat_lof_blocked", false]) && { _t3Shooter checkAIFeature "FIREWEAPON" }, "LOF-08d maintenance_tick must heal orphaned bcombat_lof_blocked and restore FIREWEAPON"] call BCT_assertTrue;
_t3Friend setPosATL [4870, 4220, 0];
_t3Grp setCombatMode "BLUE";

// =========================================================================
// Cleanup & Setting Restoration
// =========================================================================
{ if (!isNull _x) then { [_x] call bcombat_fnc_task_clear; [_x, true] call bcombat_fnc_lof_watch_stop; }; } forEach _cleanupUnits;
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
bcombat_allow_cqb_radar = _savedCqb;
bcombat_allow_cover = _savedAllowCover;
bcombat_allow_smoke_grenades = _savedAllowSmoke;
west setFriend [independent, _savedWestInd];
independent setFriend [west, _savedIndWest];
bcombat_player_positions_until = -1;
