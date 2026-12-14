// Contract test: mission boundary respect, AI feature guards,
// speedMode/enableAttack/subskill preservation, waypoint-guarded chase/investigate,
// and non-disruptive fast_move.

private _savedDegrade = bcombat_degradation_distance;
private _savedDangerMax = bcombat_danger_max_distance;
private _savedCoverRadius = bcombat_cover_radius;

bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;

// --- 1. can_reposition gates PATH, MOVE, and bcombat_garrisoned ---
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
[[_garUnit, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[[4015, 2000, 0], _garHouse, 1], _garEnemy]] call bcombat_fnc_task_set, "task_move_to_cover should reject a PATH lock at dispatch"] call BCT_assertFalse;
_garEnemy setPosATL [4000, 2030, 0];
(group _garUnit) setCombatMode "YELLOW";
[[_garUnit, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_garEnemy, 2]] call bcombat_fnc_task_set, "PATH-disabled unit should accept in-place fire"] call BCT_assertTrue;
sleep 0.2;
[[_garUnit] call bcombat_fnc_has_task, "the in-place fire task should still be active while checking the locks"] call BCT_assertTrue;
[_garUnit checkAIFeature "AUTOTARGET", "PATH-disabled unit must keep AUTOTARGET enabled"] call BCT_assertTrue;
[_garUnit checkAIFeature "TARGET", "PATH-disabled unit must keep TARGET enabled"] call BCT_assertTrue;
[_garUnit] call bcombat_fnc_task_clear;
(group _garUnit) setCombatMode "BLUE";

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
_garUnit disableAI "COVER";
[[_garUnit, [4015, 2000, 0]] call bcombat_fnc_can_move_to_cover, "engine COVER lock should block scripted cover on a waypoint that otherwise permits it"] call BCT_assertFalse;
_garUnit enableAI "COVER";
[[_garUnit, [4015, 2000, 0]] call bcombat_fnc_can_move_to_cover, "waypoint should permit cover after COVER is enabled"] call BCT_assertTrue;

bcombat_cover_radius = _savedCoverRadius;
deleteVehicle _garHouse;

// --- 2. can_escalate gates AUTOCOMBAT and CARELESS ---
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

// Group behaviour follows the leader even when a subordinate has its own AUTOCOMBAT lock.
private _escMember = (group _escUnit) createUnit ["B_Soldier_F", [4095, 2000, 0], [], 0, "NONE"];
[_escMember] call BCT_waitUnitInit;
_escMember disableAI "AUTOCOMBAT";
(group _escUnit) setBehaviour "SAFE";
[_escUnit, _escShooter] call bcombat_fnc_danger;
[behaviour _escUnit, "COMBAT", "an eligible leader should escalate a mixed group"] call BCT_assertEqual;
[_escMember checkAIFeature "AUTOCOMBAT", "group escalation should preserve the subordinate's feature lock"] call BCT_assertFalse;
_escUnit disableAI "AUTOCOMBAT";
(group _escUnit) setBehaviour "SAFE";
(group _escUnit) setVariable ["bcombat_ambush_until", nil];
_escMember setVariable ["bcombat_alert", nil];
[_escUnit, _escShooter] call bcombat_fnc_react_safe_ambush;
private _ambushLevel = _escUnit getVariable ["bcombat_suppression_level", 0];
private _ambushAlert = (_escMember getVariable ["bcombat_alert", []]) param [0, 0];
[_escUnit, _escShooter] call bcombat_fnc_react_safe_ambush;
[_ambushLevel > 0, "the SAFE soldier under fire should be suppressed by the ambush"] call BCT_assertTrue;
// A squadmate nobody shot at is surprised (alertness + stance window), not suppressed.
[_escMember getVariable ["bcombat_suppression_level", 0], 0, "a SAFE squadmate not under fire must not be suppressed by the ambush"] call BCT_assertEqual;
[_ambushAlert > 0, format ["a SAFE squadmate should be alerted by the ambush (alert=%1)", _ambushAlert]] call BCT_assertTrue;
[[_escMember] call bcombat_fnc_suppression_is_active, "the ambush should open the squadmate's stance window"] call BCT_assertTrue;
[(_escMember getVariable ["bcombat_alert", []]) param [0, 0], _ambushAlert, "same SAFE ambush should alert a squadmate once"] call BCT_assertEqual;
[_escUnit getVariable ["bcombat_suppression_level", 0], _ambushLevel, "same SAFE ambush should suppress the soldier once"] call BCT_assertEqual;
_escUnit disableAI "SUPPRESSION";
[_escUnit] call bcombat_fnc_suppression_end;
[[_escUnit, 1, 40, time + 1, time + 3, time + 6, _escShooter] call bcombat_fnc_fsm_trigger, "engine SUPPRESSION lock should block scripted suppression"] call BCT_assertFalse;
[_escUnit getVariable ["bcombat_suppression_level", 0], 0, "engine SUPPRESSION lock should leave level unchanged"] call BCT_assertEqual;

// --- 3. Group speedMode preservation ---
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
[_spdUnit, _escShooter, getPosATL _spdUnit, 4] call bcombat_fnc_bullet_incoming;
[speedMode _spdGrp, "LIMITED", "bullet_incoming must preserve group speedMode LIMITED"] call BCT_assertEqual;
[_spdUnit] call bcombat_fnc_suppression_end;

_spdGrp setSpeedMode "NORMAL";
call bcombat_fnc_maintenance_tick;
[speedMode _spdGrp, "NORMAL", "maintenance_tick must preserve group speedMode NORMAL"] call BCT_assertEqual;

// --- 4. Mission enableAttack must never be overridden (open terrain or dense urban) ---
private _atkUnitNo = [west, [4300, 2000, 0]] call BCT_spawnUnit;
private _atkGrpNo = group _atkUnitNo;
_atkGrpNo enableAttack false;
[_atkUnitNo, 8] call BCT_waitUnitInit;
_atkGrpNo setBehaviour "COMBAT";

private _atkUnitYes = [west, [4350, 2000, 0]] call BCT_spawnUnit;
private _atkGrpYes = group _atkUnitYes;
_atkGrpYes enableAttack true;
[_atkUnitYes, 8] call BCT_waitUnitInit;
_atkGrpYes setBehaviour "COMBAT";

private _uHouses = [
	createVehicle ["Land_Cargo_House_V1_F", [4335, 2000, 0], [], 0, "CAN_COLLIDE"],
	createVehicle ["Land_Cargo_House_V1_F", [4365, 2000, 0], [], 0, "CAN_COLLIDE"],
	createVehicle ["Land_Cargo_House_V1_F", [4350, 2015, 0], [], 0, "CAN_COLLIDE"],
	createVehicle ["Land_Cargo_House_V1_F", [4350, 1985, 0], [], 0, "CAN_COLLIDE"]
];
private _uHousesReady = [{ count (_atkUnitYes nearObjects ["House", 75]) >= 4 }, 2, 0.05] call BCT_waitUntil;
[_uHousesReady, "4 houses should be visible within 75m for urban enableAttack preservation check"] call BCT_assertTrue;

call bcombat_fnc_maintenance_tick;
[attackEnabled _atkGrpNo, "mission enableAttack false must never be turned true in open terrain"] call BCT_assertFalse;
[attackEnabled _atkGrpYes, "dense urban buildings (>= 4 houses within 75m) must no longer disable group enableAttack"] call BCT_assertTrue;

{ deleteVehicle _x; } forEach _uHouses;

// --- 5. Custom subskills preserved at initialization and during local setup ---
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
private _customScalar = skill _skUnit;

bcombat_enable = true;
[_skUnit] call bcombat_fnc_on_unit_init_post;
[_skArUnit] call bcombat_fnc_on_unit_init_post;

private _origArr = _skUnit getVariable ["bcombat_skill_orig", []];
[count _origArr, 9, "bcombat_skill_orig should snapshot all 9 subskills"] call BCT_assertEqual;
{
	[_skUnit skill _x, _customProfile select _forEachIndex, 0.001, format ["rifleman subskill %1 should be preserved at initialization", _x]] call BCT_assertNear;
	[_skArUnit skill _x, _customProfile select _forEachIndex, 0.001, format ["AR subskill %1 should be preserved at initialization", _x]] call BCT_assertNear;
} forEach bcombat_skill_subskills;

_skUnit setSkill ["reloadSpeed", 0.48];
[_skUnit] call bcombat_fnc_unit_setup_local;
call bcombat_fnc_maintenance_tick;
[_skUnit skill "reloadSpeed", 0.48, 0.001, "local setup and maintenance should preserve mission changes to reloadSpeed"] call BCT_assertNear;
[_skUnit getVariable "bcombat_skill", _customScalar, 0.001, "local setup should cache mission scalar skill for suppression"] call BCT_assertNear;
[_skUnit getVariable "bcombat_skill_ac", 0.77, 0.001, "local setup should cache mission aimingAccuracy for suppression"] call BCT_assertNear;
[_skUnit getVariable "bcombat_skill_sd", 0.72, 0.001, "local setup should cache mission spotDistance for suppression"] call BCT_assertNear;

// A skill the mission changes later becomes the new baseline instead of being overwritten.
[_skUnit, 50] call bcombat_fnc_suppression_apply_skills;
_skUnit setSkill ["aimingAccuracy", 0.55];
[_skUnit, 0] call bcombat_fnc_suppression_apply_skills;
[_skUnit getVariable "bcombat_skill_ac", 0.55, 0.001, "a mission aimingAccuracy change during suppression should become the baseline"] call BCT_assertNear;
[_skUnit skill "aimingAccuracy", 0.55, 0.001, "an unsuppressed soldier should keep the mission's new aimingAccuracy"] call BCT_assertNear;
[_skUnit getVariable "bcombat_skill_sd", 0.72, 0.001, "an unchanged spotDistance baseline should stay"] call BCT_assertNear;
[(_skUnit getVariable "bcombat_skill_orig") select (bcombat_skill_subskills find "aimingAccuracy"), 0.55, 0.001, "the published baseline should carry the mission's change"] call BCT_assertNear;
[_skUnit, 0] call bcombat_fnc_suppression_apply_skills;
[_skUnit getVariable "bcombat_skill_ac", 0.55, 0.001, "bCombat's own writes should not move the baseline"] call BCT_assertNear;

// --- 6. Waypoint-guarded group_get_waypoint, investigate, and try_chase_target ---
private _wpUnit = [west, [4450, 2000, 0]] call BCT_spawnUnit;
private _wpEnemy = [east, [4490, 2000, 0]] call BCT_spawnUnit;
_wpUnit allowDamage false;
_wpEnemy allowDamage false;
_wpEnemy disableAI "ALL";
[_wpUnit, 8] call BCT_waitUnitInit;
[_wpEnemy, 8] call BCT_waitUnitInit;

private _wpGrp = group _wpUnit;
_wpGrp setCombatMode "RED";

// 6a. One waypointless toggle, independent investigation and pursuit distances.
private _wpNo = _wpGrp call bcombat_fnc_group_get_waypoint;
[_wpNo select 1, 0, "waypointless movement must not invent a waypoint radius"] call BCT_assertEqual;
private _sound = _wpUnit getPos [100, 90];
[[_wpUnit, _sound] call bcombat_fnc_unit_can_inspect_pos, "a waypointless squad may investigate a sound 100m away"] call BCT_assertTrue;
private _within = _wpUnit getPos [450, 90];
[[_wpUnit, _within] call bcombat_fnc_can_chase_pos, "default waypointless chase should allow 450m"] call BCT_assertTrue;
[[_wpUnit, _wpUnit getPos [550, 90]] call bcombat_fnc_can_chase_pos, "default waypointless chase should reject 550m"] call BCT_assertFalse;
[[_wpUnit, _within] call bcombat_fnc_unit_can_inspect_pos, "450m exceeds the investigation range"] call BCT_assertFalse;
private _radius = bcombat_waypointless_pursuit_radius;
bcombat_waypointless_pursuit_radius = 300;
[[_wpUnit, _within] call bcombat_fnc_can_chase_pos, "configured 300m radius should reject 450m"] call BCT_assertFalse;
bcombat_waypointless_pursuit_radius = _radius;
bcombat_allow_waypointless_pursuit = false;
[_wpUnit, _sound, 3, _wpEnemy] call bcombat_fnc_investigate;
[isNil { _wpUnit getVariable "bcombat_investigate_time" }, "disabled waypointless movement should block nearby scouts"] call BCT_assertTrue;
[[_wpUnit, _within] call bcombat_fnc_can_chase_pos, "disabled waypointless chase should reject an in-range target"] call BCT_assertFalse;
bcombat_allow_waypointless_pursuit = true;

// 6a2. bcombat_allow_pursuit is independent of bcombat_allow_targeting.
private _savedAllowTargeting = bcombat_allow_targeting;
private _savedAllowChase = bcombat_allow_pursuit;
bcombat_allow_targeting = false;
bcombat_allow_pursuit = true;
[[_wpUnit, _within] call bcombat_fnc_can_chase_pos, "disabling bcombat_allow_targeting must not disable bcombat_allow_pursuit"] call BCT_assertTrue;
bcombat_allow_targeting = true;
bcombat_allow_pursuit = false;
[[_wpUnit, _within] call bcombat_fnc_can_chase_pos, "disabling bcombat_allow_pursuit must block pursuit even when bcombat_allow_targeting is true"] call BCT_assertFalse;
bcombat_allow_targeting = _savedAllowTargeting;
bcombat_allow_pursuit = _savedAllowChase;

// 6b. Defensive waypoints block pursuit even with explicit slack.
{
	while { (count waypoints _wpGrp) > 0 } do {
		deleteWaypoint [_wpGrp, 0];
	};
	private _wp = _wpGrp addWaypoint [[4450, 2000, 0], 0];
	_wp setWaypointType _x;
	_wp setWaypointCompletionRadius 0;
	_wpGrp setCurrentWaypoint _wp;
	[[_wpUnit, [4480, 2000, 0]] call bcombat_fnc_can_move_to_cover, format ["%1 should permit nearby cover at zero radius", _x]] call BCT_assertTrue;
	[[_wpUnit, [4520, 2000, 0]] call bcombat_fnc_can_move_to_cover, format ["%1 at zero radius should anchor cover near the post", _x]] call BCT_assertFalse;
	[[_wpUnit, [4480, 2000, 0]] call bcombat_fnc_unit_can_inspect_pos, format ["%1 should block sound investigation", _x]] call BCT_assertFalse;
	_wp setWaypointCompletionRadius 35;
	[[_wpUnit, getPosATL _wpUnit] call bcombat_fnc_can_chase_pos, format ["%1 must block pursuit even inside its radius", _x]] call BCT_assertFalse;
} forEach ["HOLD", "SENTRY", "GUARD"];

private _wpHold = _wpGrp addWaypoint [[4450, 2000, 0], 0];
_wpHold setWaypointType "HOLD";
_wpHold setWaypointCompletionRadius 35;
_wpGrp setCurrentWaypoint _wpHold;
private _wpHoldExplicit = _wpGrp call bcombat_fnc_group_get_waypoint;
[_wpHoldExplicit select 1, 35, "HOLD waypoint explicit completionRadius should be preserved without RED doubling"] call BCT_assertEqual;
[[_wpUnit, [4480, 2000, 0]] call bcombat_fnc_unit_can_inspect_pos, "HOLD slack should never permit chase or investigation"] call BCT_assertFalse;
[[_wpUnit, [4480, 2000, 0]] call bcombat_fnc_can_move_to_cover, "HOLD slack should permit nearby cover within its radius"] call BCT_assertTrue;
[[_wpUnit, [4490, 2000, 0]] call bcombat_fnc_can_move_to_cover, "HOLD slack should reject cover outside its radius"] call BCT_assertFalse;

// 6c. Active MOVE requires explicit chase or investigation slack in all combat modes.
while { (count waypoints _wpGrp) > 0 } do {
	deleteWaypoint [_wpGrp, 0];
};
private _wpMove = _wpGrp addWaypoint [[4485, 2000, 0], 0];
_wpMove setWaypointType "MOVE";
_wpGrp setCurrentWaypoint _wpMove;
_wpGrp setCombatMode "YELLOW";
[(_wpGrp call bcombat_fnc_group_get_waypoint) select 1, 0, "active MOVE should preserve a zero completion radius"] call BCT_assertEqual;
[[_wpUnit, [4480, 2000, 0]] call bcombat_fnc_unit_can_inspect_pos, "default MOVE should permit a nearby investigation"] call BCT_assertTrue;

// Distant zero-radius MOVE allows inspecting contacts ahead along the route, not far behind it.
_wpMove setWaypointPosition [[4950, 2000, 0], 0];
[[_wpUnit, [4530, 2000, 0]] call bcombat_fnc_unit_can_inspect_pos, "distant default MOVE should permit contact 80m ahead on route"] call BCT_assertTrue;
[[_wpUnit, [4370, 2000, 0]] call bcombat_fnc_unit_can_inspect_pos, "distant default MOVE should reject contact 80m behind unit"] call BCT_assertFalse;
_wpMove setWaypointPosition [[4485, 2000, 0], 0];
_wpMove setWaypointCompletionRadius 15;
_wpGrp setCombatMode "RED";
[(_wpGrp call bcombat_fnc_group_get_waypoint) select 1, 15, "explicit MOVE radius should remain exact in RED"] call BCT_assertEqual;
[[_wpUnit, [4480, 2000, 0]] call bcombat_fnc_unit_can_inspect_pos, "unit with active MOVE waypoint should allow inspecting pos within radius"] call BCT_assertTrue;
[[_wpUnit, [4467, 2000, 0]] call bcombat_fnc_unit_can_inspect_pos, "RED should not extend explicit MOVE slack"] call BCT_assertFalse;
_wpEnemy setCaptive true;
_wpUnit forgetTarget _wpEnemy;
[_wpUnit] call bcombat_fnc_task_clear;
private _eventSource = [east,[4450,2800,0]] call BCT_spawnUnit;
_eventSource disableAI "ALL";
// A valid waypoint area is not consent to replace a live Move.
_wpUnit doMove [4485,2000,0];
[[{currentCommand _wpUnit == "MOVE"},3] call BCT_waitUntil,"route order established"] call BCT_assertTrue;
[_wpUnit,[4475,2000,0],20,_eventSource] call bcombat_fnc_investigate;
[[_wpUnit] call bcombat_fnc_scout_active,"active waypoint travel takes precedence"] call BCT_assertFalse;

// Preserve the same 15 m area, event offset and out-of-bounds draw.
// Only the free formation member may investigate during route activation.
private _routeLeader = [west, [4455,3105,0]] call BCT_spawnUnit;
private _g = group _routeLeader;
private _freeScout = _g createUnit ["B_Soldier_F", [4450,3100,0], [], 0, "NONE"];
{ [[_x] call BCT_waitUnitInit, "route group initialized"] call BCT_assertTrue } forEach [_routeLeader, _freeScout];
_freeScout doFollow _routeLeader;
[[{ [_freeScout] call bcombat_fnc_in_formation }, 4] call BCT_waitUntil, "free scout in formation"] call BCT_assertTrue;
private _investigatePos = [4475,3100,0];
isNil {
	_g setCombatMode "RED";
	private _point = _g addWaypoint [[4485,3100,0],0];
	_point setWaypointType "MOVE";
	_point setWaypointCompletionRadius 15;
	_g setCurrentWaypoint _point;
	private _randomPos = bcombat_fnc_random_pos;
	bcombat_fnc_random_pos = { [4530,3100,0] };
	[[_freeScout,[4530,3100,0]] call bcombat_fnc_unit_can_inspect_pos,"scatter is outside radius"] call BCT_assertFalse;
	[[_freeScout,_investigatePos] call bcombat_fnc_unit_can_inspect_pos,"event inside radius"] call BCT_assertTrue;
	[_routeLeader, _investigatePos, 20, _eventSource] call bcombat_fnc_investigate;
	bcombat_fnc_random_pos = _randomPos;
};
[[_routeLeader] call bcombat_fnc_scout_active, "the route leader keeps the waypoint"] call BCT_assertFalse;
[[_freeScout] call bcombat_fnc_scout_active, "an eligible scout should start investigating an in-bounds sound"] call BCT_assertTrue;
private _insideDestination = [{
	((expectedDestination _freeScout) param [0, [0, 0, 0]]) distance2D _investigatePos < 2
}, 2, 0.05] call BCT_waitUntil;
[_insideDestination, format ["investigate should fall back to the valid sound position (command=%1 destination=%2)", currentCommand _freeScout, expectedDestination _freeScout]] call BCT_assertTrue;

[[_freeScout,_routeLeader,_eventSource]] call BCT_cleanup;

// --- 7. fast_move must not issue doStop or wipe doWatch ---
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
_fmUnit forceSpeed 0;
[_fmUnit] call bcombat_fnc_fast_move;
[getForcedSpeed _fmUnit, 0, "fast_move must preserve a mission forceSpeed 0 cap"] call BCT_assertEqual;

// --- 8. Player-led auto-targeting gate (bcombat_allow_player_group_targeting) ---
private _origIsPlayerLed = bcombat_fnc_is_player_led;
private _savedAllowPlTgt = bcombat_allow_player_group_targeting;
private _savedAllowTgt8 = bcombat_allow_targeting;

private _ptGrp = createGroup [west, true];
private _ptLdr = _ptGrp createUnit ["B_Soldier_F", [4620, 2000, 0], [], 0, "NONE"];
private _ptSub = _ptGrp createUnit ["B_Soldier_F", [4625, 2000, 0], [], 0, "NONE"];
private _ptEnemy = [east, [4625, 2090, 0]] call BCT_spawnUnit;
private _ptEnemy2 = [east, [4645, 2090, 0]] call BCT_spawnUnit;
{
	_x allowDamage false;
	_x allowFleeing 0;
	[_x, 8] call BCT_waitUnitInit;
} forEach [_ptLdr, _ptSub, _ptEnemy, _ptEnemy2];
_ptLdr disableAI "ALL";
_ptEnemy disableAI "ALL";
_ptEnemy2 disableAI "ALL";
_ptGrp setBehaviour "COMBAT";
_ptGrp setCombatMode "YELLOW";
[{ unitCombatMode _ptSub == "YELLOW" }, 3, 0.05] call BCT_waitUntil;
_ptSub reveal [_ptEnemy, 4];
_ptSub reveal [_ptEnemy2, 4];
_ptSub doTarget objNull;
[{ isNull (assignedTarget _ptSub) }, 2, 0.05] call BCT_waitUntil;

BCT_fakePlayerLeaderTgt = _ptLdr;
bcombat_fnc_is_player_led = {
	params [["_u", objNull, [objNull]]];
	!isNull _u && { leader _u == BCT_fakePlayerLeaderTgt }
};

bcombat_allow_targeting = true;
bcombat_allow_player_group_targeting = false;
[[_ptSub] call bcombat_fnc_can_auto_target, "player-led auto-target must be blocked when bcombat_allow_player_group_targeting is false"] call BCT_assertFalse;
// Suppress must not leak doTarget on player-led units when opted out.
[_ptSub, _ptEnemy, 0.5] call bcombat_fnc_suppress;
[isNull (assignedTarget _ptSub), "bcombat_fnc_suppress must not assign a target on player-led AI when bcombat_allow_player_group_targeting is false"] call BCT_assertTrue;
[_ptSub] call bcombat_fnc_lof_retire_suppress;

bcombat_allow_player_group_targeting = true;
[[_ptSub] call bcombat_fnc_can_auto_target, "player-led auto-target should be allowed when enabled and no target is assigned"] call BCT_assertTrue;

// Explicit player ~2 Target must not be overwritten while alive.
_ptSub doTarget _ptEnemy2;
[{ assignedTarget _ptSub == _ptEnemy2 }, 2, 0.05] call BCT_waitUntil;
[[_ptSub] call bcombat_fnc_can_auto_target, "player-led auto-target must not overwrite an alive assignedTarget"] call BCT_assertFalse;
_ptSub doTarget objNull;
[{ isNull (assignedTarget _ptSub) }, 2, 0.05] call BCT_waitUntil;

// Player-stopped subordinate must not auto-target.
doStop _ptSub;
[{ currentCommand _ptSub == "STOP" }, 2, 0.05] call BCT_waitUntil;
[[_ptSub] call bcombat_fnc_can_auto_target, "player-led auto-target must yield to a player STOP order"] call BCT_assertFalse;
_ptSub doFollow _ptLdr;
[{ currentCommand _ptSub != "STOP" }, 2, 0.05] call BCT_waitUntil;

// Master bcombat_allow_targeting=false blocks player-led auto-targeting too.
bcombat_allow_targeting = false;
[[_ptSub] call bcombat_fnc_can_auto_target, "master bcombat_allow_targeting=false must block player-led auto-targeting"] call BCT_assertFalse;

bcombat_fnc_is_player_led = _origIsPlayerLed;
BCT_fakePlayerLeaderTgt = nil;
bcombat_allow_player_group_targeting = _savedAllowPlTgt;
bcombat_allow_targeting = _savedAllowTgt8;

bcombat_degradation_distance = _savedDegrade;
bcombat_danger_max_distance = _savedDangerMax;
bcombat_cover_radius = _savedCoverRadius;
bcombat_player_positions_until = -1;

[[
	_garUnit, _garEnemy,
	_escUnit, _escMember, _escShooter,
	_spdUnit,
	_atkUnitNo, _atkGrpNo,
	_atkUnitYes, _atkGrpYes,
	_skUnit, _skArUnit,
	_wpUnit, _wpEnemy, _wpGrp,
	_fmLeader, _fmUnit, _fmGrp,
	_ptLdr, _ptSub, _ptEnemy, _ptEnemy2, _ptGrp
]] call BCT_cleanup;
