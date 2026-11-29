// Baseline contract test: danger queue priority selection, deduplication, and distance filtering.

private _origDangerMaxDist = bcombat_danger_max_distance;

private _unit = [west, [2200, 2000, 0]] call BCT_spawnUnit;
private _enemy = [east, [2260, 2000, 0]] call BCT_spawnUnit;

// Pacify test units without using setCaptive (which changes side to civilian and fails bcombat_fnc_is_active).
{
	removeAllWeapons _x;
	_x disableAI "TARGET";
	_x disableAI "AUTOTARGET";
	_x disableAI "AUTOCOMBAT";
	(group _x) setCombatMode "BLUE";
} forEach [_unit, _enemy];

private _initUnit = [_unit, 8] call BCT_waitUnitInit;
private _initEnemy = [_enemy, 8] call BCT_waitUnitInit;
[_initUnit && _initEnemy, "both test units should initialize"] call BCT_assertTrue;
[[_unit] call bcombat_fnc_is_active, "test unit should be active before danger queue checks"] call BCT_assertTrue;

bcombat_danger_max_distance = 1250;

// 1. Priority selection: cause 8 (prio 15) must beat cause 4 (prio 5) and cause 3 (prio 3).
private _queuePriority = [
	[4, [2220, 2000, 0], time + 5, objNull],
	[3, getPosATL _enemy, time + 5, _enemy],
	[8, getPosATL _enemy, time + 5, _enemy]
];
private _selected = [_unit, _queuePriority] call bcombat_fnc_process_danger_queue;
[_selected select 0, 8, "danger queue should select highest-priority cause 8"] call BCT_assertEqual;
[_selected select 3, _enemy, "selected event should retain matching enemy object"] call BCT_assertEqual;

// 2. Filtered causes (1 = DCFire, 6 = DCDeadBody) must be ignored -> sentinel cause -1.
private _queueFiltered = [
	[1, [2210, 2000, 0], time + 5, _enemy],
	[6, [2215, 2000, 0], time + 5, _enemy]
];
private _selectedFiltered = [_unit, _queueFiltered] call bcombat_fnc_process_danger_queue;
[_selectedFiltered select 0, -1, "filtered causes 1 and 6 should return sentinel -1"] call BCT_assertEqual;

// 3. Deduplication: two identical (enemy, cause) pairs must only apply casualty penalty once.
// Execute reset + queue processing + read atomically (unscheduled) so suppression.fsm cannot interleave.
private _skill = 0.5;
private _selectedDup = [];
private _actualLevel = -1;
isNil {
	_unit setVariable ["bcombat_skill", _skill];
	_unit setVariable ["bcombat_suppression_level", 0];
	_unit setVariable ["bcombat_suppression_penalty", 0];
	_unit setVariable ["bcombat_suppression_event", 0];

	private _queueDup = [
		[5, getPosATL _unit, time + 5, objNull],
		[5, getPosATL _unit, time + 5, objNull]
	];
	_selectedDup = [_unit, _queueDup] call bcombat_fnc_process_danger_queue;
	_actualLevel = _unit getVariable ["bcombat_suppression_level", 0];
};
[_selectedDup select 0, 5, "deduplicated queue should still return cause 5"] call BCT_assertEqual;

private _expectedSinglePenalty = ceil (((bcombat_penalty_casualty * (1 - _skill)) min 100) max 1);
[_actualLevel, _expectedSinglePenalty, "duplicate (enemy, cause) entries should be deduplicated and applied once"] call BCT_assertEqual;

// 4. bcombat_danger_max_distance filtering: 300m event rejected at 100m cap, accepted when disabled (-1).
private _farPos = [2500, 2000, 0];
bcombat_danger_max_distance = 100;
private _selectedFarCapped = [_unit, [[4, _farPos, time + 5, objNull]]] call bcombat_fnc_process_danger_queue;
[_selectedFarCapped select 0, -1, "danger event beyond bcombat_danger_max_distance should be filtered out"] call BCT_assertEqual;

bcombat_danger_max_distance = -1;
private _selectedFarUncapped = [_unit, [[4, _farPos, time + 5, objNull]]] call bcombat_fnc_process_danger_queue;
[_selectedFarUncapped select 0, 4, "bcombat_danger_max_distance = -1 should disable distance cap"] call BCT_assertEqual;

// Restore global state and clean up.
bcombat_danger_max_distance = _origDangerMaxDist;
[[_unit, _enemy]] call BCT_cleanup;
