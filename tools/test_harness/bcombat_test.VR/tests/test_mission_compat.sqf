// Contract test: Phase 1 (T1 + T2) mission boundary respect, AI feature guards,
// speedMode/enableAttack/subskill preservation, waypoint-guarded chase/investigate,
// and non-disruptive fast_move.

private _savedDegrade = bcombat_degradation_distance;
private _savedDangerMax = bcombat_danger_max_distance;
private _savedCoverRadius = bcombat_cover_radius;
private _savedSkillMult = bcombat_skill_multiplier;
private _savedSkillLin = bcombat_skill_linearity;

bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;

// --- 1. T1: can_reposition gates PATH, MOVE, and bcombat_garrisoned ---
private _garUnit = [west, [4000, 2000, 0]] call BCT_spawnUnit;
private _garEnemy = [east, [4080, 2000, 0]] call BCT_spawnUnit;
private _garHouse = createVehicle ["Land_Cargo_House_V1_F", [4015, 2000, 0], [], 0, "CAN_COLLIDE"];
_garEnemy disableAI "ALL";
_garUnit allowDamage false;
_garEnemy allowDamage false;
[_garUnit, 8] call BCT_waitUnitInit;
[_garEnemy, 8] call BCT_waitUnitInit;

bcombat_cover_radius = [40, 30];
_garUnit disableAI "AUTOCOMBAT";
(group _garUnit) setBehaviour "COMBAT";
(group _garUnit) setCombatMode "BLUE";

// 1a. disableAI "PATH"
_garUnit disableAI "PATH";
[[_garUnit] call bcombat_fnc_can_reposition, "disableAI PATH should fail bcombat_fnc_can_reposition"] call BCT_assertFalse;
_garUnit setVariable ["bcombat_move_to_cover_checktime", -10];
[[_garUnit, _garEnemy, true, 80, 0, 30] call bcombat_fnc_react_cover, "react_cover must return false when PATH is disabled"] call BCT_assertFalse;
[_garUnit, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[[4015, 2000, 0], _garHouse, 1], _garEnemy]] call bcombat_fnc_task_set;
private _pathExited = [{ !([_garUnit] call bcombat_fnc_has_task) }, 2, 0.05] call BCT_waitUntil;
[_pathExited, "task_move_to_cover should exit immediately when PATH is disabled"] call BCT_assertTrue;
[_garUnit checkAIFeature "AUTOTARGET", "PATH-disabled unit must keep AUTOTARGET enabled"] call BCT_assertTrue;
[_garUnit checkAIFeature "TARGET", "PATH-disabled unit must keep TARGET enabled"] call BCT_assertTrue;

// 1b. disableAI "MOVE"
_garUnit enableAI "PATH";
_garUnit disableAI "MOVE";
[[_garUnit] call bcombat_fnc_can_reposition, "disableAI MOVE should fail bcombat_fnc_can_reposition"] call BCT_assertFalse;

// 1c. bcombat_garrisoned hook
_garUnit enableAI "MOVE";
[[_garUnit] call bcombat_fnc_can_reposition, "enabled unit without garrison flag should pass can_reposition"] call BCT_assertTrue;
_garUnit setVariable ["bcombat_garrisoned", true];
[[_garUnit] call bcombat_fnc_can_reposition, "bcombat_garrisoned=true should fail can_reposition"] call BCT_assertFalse;
_garUnit setVariable ["bcombat_move_to_cover_checktime", -10];
[[_garUnit, _garEnemy, true, 80, 0, 30] call bcombat_fnc_react_cover, "react_cover must return false when bcombat_garrisoned is true"] call BCT_assertFalse;
_garUnit setVariable ["bcombat_garrisoned", nil];

bcombat_cover_radius = _savedCoverRadius;
deleteVehicle _garHouse;

// --- 2. T1: can_escalate gates AUTOCOMBAT and CARELESS ---
private _escUnit = [west, [4100, 2000, 0]] call BCT_spawnUnit;
private _escShooter = [east, [4150, 2000, 0]] call BCT_spawnUnit;
_escShooter disableAI "ALL";
_escUnit allowDamage false;
_escShooter allowDamage false;
[_escUnit, 8] call BCT_waitUnitInit;
[_escShooter, 8] call BCT_waitUnitInit;

// 2a. disableAI "AUTOCOMBAT"
_escUnit disableAI "AUTOCOMBAT";
_escUnit disableAI "PATH";
(group _escUnit) setBehaviour "SAFE";
(group _escUnit) setCombatMode "BLUE";
[[_escUnit] call bcombat_fnc_can_escalate, "disableAI AUTOCOMBAT should fail can_escalate"] call BCT_assertFalse;

[_escUnit, _escShooter] call bcombat_fnc_danger;
[behaviour _escUnit, "SAFE", "danger must not escalate AUTOCOMBAT-disabled SAFE group"] call BCT_assertEqual;

[_escUnit, _escShooter] call bcombat_fnc_react_safe_ambush;
[behaviour _escUnit, "SAFE", "react_safe_ambush must not escalate AUTOCOMBAT-disabled SAFE group"] call BCT_assertEqual;
[_escUnit] call bcombat_fnc_suppression_end;

_escUnit setDir 180;
[_escShooter, objNull, getPosATL _escShooter, 200] call bcombat_fnc_soundalert;
[behaviour _escUnit, "SAFE", "soundalert must not escalate AUTOCOMBAT-disabled SAFE group"] call BCT_assertEqual;
[_escUnit] call bcombat_fnc_suppression_end;

// 2b. CARELESS
_escUnit enableAI "AUTOCOMBAT";
(group _escUnit) setBehaviour "CARELESS";
[[_escUnit] call bcombat_fnc_can_escalate, "CARELESS unit should fail can_escalate"] call BCT_assertFalse;
[_escUnit, _escShooter] call bcombat_fnc_danger;
[behaviour _escUnit, "CARELESS", "danger must not escalate CARELESS group"] call BCT_assertEqual;
[_escUnit, _escShooter] call bcombat_fnc_react_safe_ambush;
[behaviour _escUnit, "CARELESS", "react_safe_ambush must not escalate CARELESS group"] call BCT_assertEqual;
[_escUnit getVariable ["bcombat_suppression_level", 0], 0, "react_safe_ambush must not suppress CARELESS group"] call BCT_assertEqual;
[_escShooter, objNull, getPosATL _escShooter, 200] call bcombat_fnc_soundalert;
[behaviour _escUnit, "CARELESS", "soundalert must not escalate CARELESS group"] call BCT_assertEqual;

// --- 3. T1: group speedMode preservation ---
private _spdUnit = [west, [4200, 2000, 0]] call BCT_spawnUnit;
_spdUnit allowDamage false;
_spdUnit disableAI "PATH";
[_spdUnit, 8] call BCT_waitUnitInit;

private _spdGrp = group _spdUnit;
_spdGrp setBehaviour "COMBAT";
_spdGrp setCombatMode "BLUE";
_spdGrp setSpeedMode "LIMITED";
call bcombat_fnc_maintenance_tick;
[speedMode _spdGrp, "LIMITED", "maintenance_tick must preserve group speedMode LIMITED"] call BCT_assertEqual;

_spdUnit setVariable ["bcombat_suppression_time", -999];
[_spdUnit, _escShooter, getPosATL _spdUnit] call bcombat_fnc_bullet_incoming;
[speedMode _spdGrp, "LIMITED", "bullet_incoming must preserve group speedMode LIMITED"] call BCT_assertEqual;
[_spdUnit] call bcombat_fnc_suppression_end;

_spdGrp setSpeedMode "NORMAL";
call bcombat_fnc_maintenance_tick;
[speedMode _spdGrp, "NORMAL", "maintenance_tick must preserve group speedMode NORMAL"] call BCT_assertEqual;

// --- 4. T1: enableAttack snapshot guard & bcombat_allow_urban_attack_control ---
private _atkUnitNo = [west, [4300, 2000, 0]] call BCT_spawnUnit;
private _atkGrpNo = group _atkUnitNo;
_atkGrpNo enableAttack false;
[_atkUnitNo, 8] call BCT_waitUnitInit;

[_atkUnitNo, _escShooter] call bcombat_fnc_update_leader_attack;
[attackEnabled _atkGrpNo, "mission enableAttack false must never be turned true in open terrain"] call BCT_assertFalse;

private _atkUnitYes = [west, [4350, 2000, 0]] call BCT_spawnUnit;
private _atkGrpYes = group _atkUnitYes;
_atkGrpYes enableAttack true;
[_atkUnitYes, 8] call BCT_waitUnitInit;

private _uHouses = [
	createVehicle ["Land_Cargo_House_V1_F", [4335, 2000, 0], [], 0, "CAN_COLLIDE"],
	createVehicle ["Land_Cargo_House_V1_F", [4365, 2000, 0], [], 0, "CAN_COLLIDE"],
	createVehicle ["Land_Cargo_House_V1_F", [4350, 2015, 0], [], 0, "CAN_COLLIDE"],
	createVehicle ["Land_Cargo_House_V1_F", [4350, 1985, 0], [], 0, "CAN_COLLIDE"]
];
private _uHousesReady = [{ count (_atkUnitYes nearObjects ["House", 75]) >= 4 }, 2, 0.05] call BCT_waitUntil;
[_uHousesReady, "4 houses should be visible within 75m for urban attack control check"] call BCT_assertTrue;

[_atkUnitYes, _escShooter] call bcombat_fnc_update_leader_attack;
[attackEnabled _atkGrpYes, "urban area should suppress enableAttack when bcombat_allow_urban_attack_control is true"] call BCT_assertFalse;
[_atkGrpYes getVariable ["bcombat_orig_attack_enabled", false], "bcombat_orig_attack_enabled should snapshot true"] call BCT_assertTrue;

["bcombat_allow_urban_attack_control", false, 1, "mission"] call CBA_settings_fnc_set;
[attackEnabled _atkGrpYes, "toggling bcombat_allow_urban_attack_control=false should live-restore original attackEnabled"] call BCT_assertTrue;
[isNil { _atkGrpYes getVariable "bcombat_orig_attack_enabled" }, "toggling bcombat_allow_urban_attack_control=false should clear snapshot"] call BCT_assertTrue;

[_atkUnitYes, _escShooter] call bcombat_fnc_update_leader_attack;
[attackEnabled _atkGrpYes, "update_leader_attack should leave attackEnabled untouched when toggle is false"] call BCT_assertTrue;

["bcombat_allow_urban_attack_control", true, 1, "mission"] call CBA_settings_fnc_set;
{ deleteVehicle _x; } forEach _uHouses;

// --- 5. T1: Custom Eden subskills preserved when multiplier/linearity == 1, scaled proportionally otherwise ---
bcombat_enable = false;
private _skUnit = [west, [4400, 2000, 0]] call BCT_spawnUnit;
private _skArUnit = [west, [4405, 2000, 0], "B_Soldier_AR_F"] call BCT_spawnUnit;
sleep 0.2;
private _customProfile = [0.77, 0.63, 0.81, 0.72, 0.68, 0.44, 0.91, 0.52, 0.66];
{
	private _target = _x;
	{
		_target setSkill [_x, _customProfile select _forEachIndex];
	} forEach bcombat_skill_subskills;
} forEach [_skUnit, _skArUnit];

bcombat_enable = true;
[_skUnit] call bcombat_fnc_on_unit_init_post;
[_skArUnit] call bcombat_fnc_on_unit_init_post;

private _origArr = _skUnit getVariable ["bcombat_skill_orig", []];
[count _origArr, 9, "bcombat_skill_orig should snapshot all 9 subskills"] call BCT_assertEqual;
{
	[_skUnit skill _x, _customProfile select _forEachIndex, 0.001, format ["rifleman subskill %1 should be preserved at multiplier=1", _x]] call BCT_assertNear;
	[_skArUnit skill _x, _customProfile select _forEachIndex, 0.001, format ["AR subskill %1 should be preserved at multiplier=1", _x]] call BCT_assertNear;
} forEach bcombat_skill_subskills;

bcombat_skill_multiplier = 0.5;
[_skUnit] call bcombat_fnc_unit_skill_set;
[_skUnit skill "aimingAccuracy", 0.77 * 0.5, 0.002, "multiplier=0.5 should scale aimingAccuracy proportionally"] call BCT_assertNear;
[_skUnit skill "reloadSpeed", 0.91 * 0.5, 0.002, "multiplier=0.5 should scale reloadSpeed proportionally"] call BCT_assertNear;
[_skUnit skill "courage", 0.44, 0.001, "multiplier=0.5 must preserve mission courage"] call BCT_assertNear;
bcombat_skill_multiplier = 1;

// --- 6. T2: Waypoint-guarded group_get_waypoint, investigate, and try_chase_target ---
private _wpUnit = [west, [4450, 2000, 0]] call BCT_spawnUnit;
private _wpEnemy = [east, [4490, 2000, 0]] call BCT_spawnUnit;
_wpUnit allowDamage false;
_wpEnemy allowDamage false;
_wpEnemy disableAI "ALL";
[_wpUnit, 8] call BCT_waitUnitInit;
[_wpEnemy, 8] call BCT_waitUnitInit;

private _wpGrp = group _wpUnit;
_wpGrp setCombatMode "RED";

// 6a. Waypointless group even in RED -> radius 0, blocks investigate and chase
private _wpNo = _wpGrp call bcombat_fnc_group_get_waypoint;
[_wpNo select 1, 0, "waypointless group in RED should have roam radius 0"] call BCT_assertEqual;
[[_wpUnit, [4480, 2000, 0]] call bcombat_fnc_unit_can_inspect_pos, "waypointless unit should not inspect outside radius"] call BCT_assertFalse;

_wpUnit setVariable ["bcombat_investigate_time", nil];
[_wpUnit, [4480, 2000, 0], 3] call bcombat_fnc_investigate;
[isNil { _wpUnit getVariable "bcombat_investigate_time" }, "investigate must not pull waypointless defenders"] call BCT_assertTrue;

_wpUnit reveal [_wpEnemy, 4];
_wpUnit doTarget _wpEnemy;
private _chaseBlockedPos = expectedDestination _wpUnit;
[_wpUnit, _wpEnemy] call bcombat_fnc_try_chase_target;
[expectedDestination _wpUnit, _chaseBlockedPos, "try_chase_target must not pull waypointless defenders"] call BCT_assertEqual;

// 6b. HOLD, SENTRY, GUARD with default radius 0 -> radius 0 even in RED; explicit radius preserved
{
	while { (count waypoints _wpGrp) > 0 } do {
		deleteWaypoint [_wpGrp, 0];
	};
	private _wp = _wpGrp addWaypoint [[4450, 2000, 0], 0];
	_wp setWaypointType _x;
	_wpGrp setCurrentWaypoint _wp;
	private _wpData = _wpGrp call bcombat_fnc_group_get_waypoint;
	[_wpData select 1, 0, format ["%1 waypoint with default radius should return 0 even in RED", _x]] call BCT_assertEqual;
} forEach ["HOLD", "SENTRY", "GUARD"];

private _wpHold = _wpGrp addWaypoint [[4450, 2000, 0], 0];
_wpHold setWaypointType "HOLD";
_wpHold setWaypointCompletionRadius 35;
_wpGrp setCurrentWaypoint _wpHold;
private _wpHoldExplicit = _wpGrp call bcombat_fnc_group_get_waypoint;
[_wpHoldExplicit select 1, 35, "HOLD waypoint explicit completionRadius should be preserved without RED doubling"] call BCT_assertEqual;

// 6c. Active MOVE waypoint with default radius 0 -> 250 (YELLOW) / 500 (RED)
while { (count waypoints _wpGrp) > 0 } do {
	deleteWaypoint [_wpGrp, 0];
};
private _wpMove = _wpGrp addWaypoint [[4485, 2000, 0], 0];
_wpMove setWaypointType "MOVE";
_wpGrp setCurrentWaypoint _wpMove;
_wpGrp setCombatMode "YELLOW";
[(_wpGrp call bcombat_fnc_group_get_waypoint) select 1, 250, "active MOVE waypoint in YELLOW should return 250"] call BCT_assertEqual;
_wpGrp setCombatMode "RED";
[(_wpGrp call bcombat_fnc_group_get_waypoint) select 1, 500, "active MOVE waypoint in RED should return 500"] call BCT_assertEqual;
private _wpDestReady = [{ ((_wpUnit call bcombat_fnc_unit_get_destination) select 0) distance [4485, 2000, 0] < 100 }, 2, 0.05] call BCT_waitUntil;
[_wpDestReady, "unit with active MOVE waypoint should populate expectedDestination"] call BCT_assertTrue;
[[_wpUnit, [4480, 2000, 0]] call bcombat_fnc_unit_can_inspect_pos, "unit with active MOVE waypoint should allow inspecting pos within radius"] call BCT_assertTrue;

// --- 7. T2: fast_move must not issue doStop or wipe doWatch ---
private _fmGrp = createGroup [west, true];
private _fmLeader = _fmGrp createUnit ["B_Soldier_F", [4550, 2000, 0], [], 0, "NONE"];
private _fmUnit = _fmGrp createUnit ["B_Soldier_F", [4545, 2000, 0], [], 0, "NONE"];
_fmLeader allowDamage false;
_fmUnit allowDamage false;
[_fmLeader, 8] call BCT_waitUnitInit;
[_fmUnit, 8] call BCT_waitUnitInit;

_fmGrp setBehaviour "COMBAT";
_fmGrp setCombatMode "BLUE";
_fmUnit forceSpeed 2;
_fmUnit doWatch _wpEnemy;
_fmUnit doMove [4700, 2000, 0];
private _fmMoving = [{ currentCommand _fmUnit == "MOVE" }, 2, 0.05] call BCT_waitUntil;
[_fmMoving, "fast_move test unit should enter MOVE command"] call BCT_assertTrue;

[_fmUnit] call bcombat_fnc_fast_move;
[currentCommand _fmUnit, "MOVE", "fast_move must not issue doStop on advancing subordinate"] call BCT_assertEqual;
[getForcedSpeed _fmUnit, 2, "fast_move must preserve mission forceSpeed cap > 0"] call BCT_assertEqual;

bcombat_degradation_distance = _savedDegrade;
bcombat_danger_max_distance = _savedDangerMax;
bcombat_cover_radius = _savedCoverRadius;
bcombat_skill_multiplier = _savedSkillMult;
bcombat_skill_linearity = _savedSkillLin;
bcombat_player_positions_until = -1;

[[
	_garUnit, _garEnemy,
	_escUnit, _escShooter,
	_spdUnit,
	_atkUnitNo, _atkGrpNo,
	_atkUnitYes, _atkGrpYes,
	_skUnit, _skArUnit,
	_wpUnit, _wpEnemy, _wpGrp,
	_fmLeader, _fmUnit, _fmGrp
]] call BCT_cleanup;
