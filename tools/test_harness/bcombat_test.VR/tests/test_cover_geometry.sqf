// Contract test: editor/script-placed House cover & urban detection,
// native getRelDir bearings, cached raycasts, predicates, and CQB targets.

private _savedDangerMax = bcombat_danger_max_distance;
private _savedDegrade = bcombat_degradation_distance;
bcombat_danger_max_distance = -1;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;

private _unit = [west, [2800, 2000, 0]] call BCT_spawnUnit;
private _enemy = [east, [2840, 2000, 0]] call BCT_spawnUnit;
private _civ = [civilian, [2820, 2020, 0], "C_man_1"] call BCT_spawnUnit;

{
	removeAllWeapons _x;
	_x disableAI "MOVE";
	_x disableAI "TARGET";
	_x disableAI "AUTOTARGET";
	_x disableAI "AUTOCOMBAT";
	(group _x) setCombatMode "BLUE";
	_x allowFleeing 0;
} forEach [_unit, _enemy, _civ];

private _initUnit = [_unit, 8] call BCT_waitUnitInit;
private _initEnemy = [_enemy, 8] call BCT_waitUnitInit;
[_initUnit && _initEnemy, "test_cover_geometry units should initialize"] call BCT_assertTrue;

// 1. Predicates: is_active (civilian exclusion) and is_on_foot (objectParent).
[[_unit] call bcombat_fnc_is_active, "combat soldier should be active"] call BCT_assertTrue;
[[_civ] call bcombat_fnc_is_active, "civilian unit should not be active"] call BCT_assertFalse;
[[_unit] call bcombat_fnc_is_on_foot, "on-foot soldier should pass bcombat_fnc_is_on_foot"] call BCT_assertTrue;
[[objNull] call bcombat_fnc_is_on_foot, "objNull should fail bcombat_fnc_is_on_foot"] call BCT_assertFalse;
[[_unit] call bcombat_is_on_foot, "on-foot soldier should pass legacy bcombat_is_on_foot alias"] call BCT_assertTrue;
[[objNull] call bcombat_is_on_foot, "objNull should fail legacy bcombat_is_on_foot alias"] call BCT_assertFalse;

// 2. Editor/script-placed "House" objects register in cover search and 75m urban threshold.
private _house1 = createVehicle ["Land_Cargo_House_V1_F", [2815, 2000, 0], [], 0, "CAN_COLLIDE"];
private _housePositions = _house1 buildingPos -1;
[_housePositions isNotEqualTo [], "Land_Cargo_House_V1_F should expose buildingPos slots"] call BCT_assertTrue;

private _coverHouse = [_unit, _enemy, [40, 30]] call bcombat_fnc_find_cover_pos;
[!isNil "_coverHouse", "find_cover_pos with r2=30 should find script-placed House"] call BCT_assertTrue;
if (!isNil "_coverHouse") then {
	[_coverHouse select 1, _house1, "cover object should be script-placed house1"] call BCT_assertEqual;
	[_coverHouse select 2, 1, "cover type for House should be 1"] call BCT_assertEqual;
	[(_coverHouse select 0) in _housePositions, "cover position should match buildingPos slot"] call BCT_assertTrue;

	private _savedCoverRadius = bcombat_cover_radius;
	bcombat_cover_radius = [40, 30];
	private _dispatched = false;
	private _seeded = false;
	isNil {
		_unit enableAI "MOVE";
		_unit setVariable ["bcombat_move_to_cover_checktime", -2];
		_seeded = [_unit, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [_coverHouse]] call bcombat_fnc_task_set;
		_dispatched = [_unit, _enemy, true, 40, 0] call bcombat_fnc_react_cover;
		[_unit] call bcombat_fnc_task_clear;
		_unit disableAI "MOVE";
	};
	[_seeded, "cover test should queue the competing cover task"] call BCT_assertTrue;
	[_dispatched, "cover reaction should report rejection when an equal-priority task is queued"] call BCT_assertFalse;
	[(group _unit) getVariable ["bcombat_cover_blacklist", []], [], "rejected cover task must leave its position available"] call BCT_assertEqual;
	[_unit getVariable "bcombat_move_to_cover_checktime", -2, "rejected cover task must leave the cooldown alone"] call BCT_assertEqual;
	_unit setVariable ["bcombat_move_to_cover_checktime", nil];
	bcombat_cover_radius = _savedCoverRadius;

	[_unit, _coverHouse select 0, 15] call bcombat_fnc_cover_blacklist_add;

	private _coverAfterBlacklist = [_unit, _enemy, [40, 30]] call bcombat_fnc_find_cover_pos;
	[isNil "_coverAfterBlacklist", "blacklisted single House should not be returned again"] call BCT_assertTrue;
};

// Clear blacklist and verify r2=0 excludes House objects.
(group _unit) setVariable ["bcombat_cover_blacklist", []];
private _coverDisabledHouses = [_unit, _enemy, [40, 0]] call bcombat_fnc_find_cover_pos;
[isNil "_coverDisabledHouses", "find_cover_pos with r2=0 should exclude House objects"] call BCT_assertTrue;

// Urban threshold in maintenance.sqf: >= 4 houses within 75m disables leader enableAttack; < 4 enables it.
private _house2 = createVehicle ["Land_Cargo_House_V1_F", [2785, 2000, 0], [], 0, "CAN_COLLIDE"];
private _house3 = createVehicle ["Land_Cargo_House_V1_F", [2800, 2015, 0], [], 0, "CAN_COLLIDE"];
private _house4 = createVehicle ["Land_Cargo_House_V1_F", [2800, 1985, 0], [], 0, "CAN_COLLIDE"];

[count (_unit nearObjects ["House", 75]) >= 4, "4 placed houses within 75m should be counted by nearObjects House"] call BCT_assertTrue;
(group _unit) setBehaviour "COMBAT";
[_unit, _enemy] call bcombat_fnc_update_leader_attack;
[!(attackEnabled _unit), "urban area (>= 4 houses within 75m) should disable leader enableAttack"] call BCT_assertTrue;

deleteVehicle _house4;
private _urbanCleared = [{ count (_unit nearObjects ["House", 75]) < 4 }, 2, 0.05] call BCT_waitUntil;
[_urbanCleared, format ["3 placed houses within 75m should fall below urban threshold (got %1)", count (_unit nearObjects ["House", 75])]] call BCT_assertTrue;
[_unit, _enemy] call bcombat_fnc_update_leader_attack;
[attackEnabled _unit, "non-urban area (< 4 houses within 75m) should enable leader enableAttack"] call BCT_assertTrue;

{ deleteVehicle _x; } forEach [_house1, _house2, _house3];
private _allHousesCleared = [{ count (_unit nearObjects ["House", 75]) == 0 }, 2, 0.05] call BCT_waitUntil;
[_allHousesCleared, "all deleted houses should clear from nearObjects before visibility checks"] call BCT_assertTrue;

// 3. Geometry contracts: native getRelDir signed/unsigned bearings and visibility.
private _uPos = getPosATL _unit;
_unit setDir 0;

_enemy setPosATL [_uPos select 0, (_uPos select 1) + 50, 0]; // Due North
[[_unit, _enemy] call bcombat_fnc_relativeDirTo, 0, 1, "due North unsigned relativeDirTo should be ~0"] call BCT_assertNear;
[[_unit, _enemy] call bcombat_fnc_relativeDirTo_signed, 0, 1, "due North signed relativeDirTo should be ~0"] call BCT_assertNear;

_enemy setPosATL [(_uPos select 0) + 50, _uPos select 1, 0]; // Due East
[[_unit, _enemy] call bcombat_fnc_relativeDirTo, 90, 1, "due East unsigned relativeDirTo should be ~90"] call BCT_assertNear;
[[_unit, _enemy] call bcombat_fnc_relativeDirTo_signed, 90, 1, "due East signed relativeDirTo should be ~+90"] call BCT_assertNear;

_enemy setPosATL [(_uPos select 0) - 50, _uPos select 1, 0]; // Due West
[[_unit, _enemy] call bcombat_fnc_relativeDirTo, 90, 1, "due West unsigned relativeDirTo should be ~90"] call BCT_assertNear;
[[_unit, _enemy] call bcombat_fnc_relativeDirTo_signed, -90, 1, "due West signed relativeDirTo should be ~-90"] call BCT_assertNear;

_enemy setPosATL [_uPos select 0, (_uPos select 1) - 50, 0]; // Due South
[[_unit, _enemy] call bcombat_fnc_relativeDirTo, 180, 1, "due South unsigned relativeDirTo should be ~180"] call BCT_assertNear;
[abs ([_unit, _enemy] call bcombat_fnc_relativeDirTo_signed), 180, 1, "due South signed relativeDirTo magnitude should be ~180"] call BCT_assertNear;

[[_unit, _enemy] call bcombat_fnc_is_visible, "unobstructed VR line of sight should pass is_visible"] call BCT_assertTrue;
[[_unit, _enemy] call bcombat_fnc_is_visible_head, "unobstructed VR line of sight should pass is_visible_head"] call BCT_assertTrue;
[[_unit, _enemy] call bcombat_fnc_is_visible_simple, "unobstructed VR line of sight should pass is_visible_simple"] call BCT_assertTrue;

// 4. CQB bcombat_fnc_targets (nearEntities CAManBase + hoisted distance cap).
_enemy setPosATL [_uPos select 0, (_uPos select 1) + 30, 0];
_unit setDir 0;
_unit reveal [_enemy, 4];
private _knReady = [{ [_unit, _enemy] call bcombat_fnc_knprec < 5 }, 2, 0.05] call BCT_waitUntil;
[_knReady, "enemy at 30m should achieve knprec < 5 after reveal"] call BCT_assertTrue;

private _cqbTargets = [_unit, 50, [104, 5, 0, 5]] call bcombat_fnc_targets;
[_enemy in _cqbTargets, "revealed enemy at 30m ahead should be returned by bcombat_fnc_targets"] call BCT_assertTrue;
[!(_civ in _cqbTargets), "civilian should not be returned by bcombat_fnc_targets"] call BCT_assertTrue;

// A running CQB radar should release its lock when bCombat is disabled.
private _savedEnable = bcombat_enable;
_unit setSkill ["general", 1];
[_unit, _enemy] call bcombat_fnc_try_cqb_radar;
[(_unit getVariable ["bcombat_cqb_lock", false]), "nearby contact should start the CQB radar"] call BCT_assertTrue;
sleep 0.1;
bcombat_enable = false;
private _cqbEnded = [{ isNil { _unit getVariable "bcombat_cqb_lock" } }, 3, 0.05] call BCT_waitUntil;
[_cqbEnded, "running CQB radar should stop when bcombat_enable becomes false"] call BCT_assertTrue;
bcombat_enable = _savedEnable;

bcombat_danger_max_distance = _savedDangerMax;
bcombat_degradation_distance = _savedDegrade;
bcombat_player_positions_until = -1;

[[_unit, _enemy, _civ]] call BCT_cleanup;
