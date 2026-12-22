// Contract test: danger queue priority selection, empty [] return,
// Cause-0 objNull filtering, Cause-9 sync dedup & _ret exclusion, Cause-10 mapping,
// deduplication, and distance filtering.

private _origDangerMaxDist = bcombat_danger_max_distance;
private _origDegradeDist = bcombat_degradation_distance;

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

// 1. Empty queue must return [] (no sentinel object).
[[_unit, []] call bcombat_fnc_process_danger_queue, [], "empty danger queue should return []"] call BCT_assertEqual;

// 2. Priority selection: cause 8 (prio 15) must beat cause 4 (prio 5) and cause 3 (prio 3).
private _queuePriority = [
	[4, [2220, 2000, 0], time + 5, objNull],
	[3, getPosATL _enemy, time + 5, _enemy],
	[8, getPosATL _enemy, time + 5, _enemy]
];
private _selected = [_unit, _queuePriority] call bcombat_fnc_process_danger_queue;
[_selected select 0, 8, "danger queue should select highest-priority cause 8"] call BCT_assertEqual;
[_selected select 3, _enemy, "selected event should retain matching enemy object"] call BCT_assertEqual;

// 3. Filtered causes (1 = DCFire, 6 = DCDeadBody) must be ignored -> [].
private _queueFiltered = [
	[1, [2210, 2000, 0], time + 5, _enemy],
	[6, [2215, 2000, 0], time + 5, _enemy]
];
private _selectedFiltered = [_unit, _queueFiltered] call bcombat_fnc_process_danger_queue;
[_selectedFiltered, [], "filtered causes 1 and 6 should return []"] call BCT_assertEqual;

// 4. Cause-0 (DCEnemyDetected) with objNull enemy must be filtered out -> [].
private _selectedCause0Null = [_unit, [[0, [2220, 2000, 0], time + 5, objNull]]] call bcombat_fnc_process_danger_queue;
[_selectedCause0Null, [], "Cause 0 with objNull enemy should be filtered out and return []"] call BCT_assertEqual;

// 5. Cause-10 (DCVehicleThreat) mapping: accepted, beats Cause 3 (prio 3) and Cause 4 (prio 5), loses to Cause 8 (prio 15).
private _selectedCause10 = [_unit, [
	[3, getPosATL _enemy, time + 5, _enemy],
	[10, getPosATL _enemy, time + 5, _enemy]
]] call bcombat_fnc_process_danger_queue;
[_selectedCause10 select 0, 10, "Cause 10 (DCVehicleThreat) should be mapped and beat Cause 3"] call BCT_assertEqual;

// 6. Cause 9 is ignored (the Suppressed EH is the bullet sensor): no bullet_incoming call, and excluded from
// open-fire _ret.
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
private _origBulletIncoming = bcombat_fnc_bullet_incoming;
BCT_dq_cause9Calls = 0;
bcombat_fnc_bullet_incoming = {
	BCT_dq_cause9Calls = BCT_dq_cause9Calls + 1;
};
private _selectedCause9 = [_unit, [
	[9, getPosATL _unit, time + 5, _enemy],
	[9, getPosATL _unit, time + 5, _enemy],
	[9, getPosATL _unit, time + 5, objNull]
]] call bcombat_fnc_process_danger_queue;
bcombat_fnc_bullet_incoming = _origBulletIncoming;

[BCT_dq_cause9Calls, 0, "Cause 9 should never invoke bullet_incoming"] call BCT_assertEqual;
[_selectedCause9, [], "Cause 9 should be excluded from open-fire _ret and return []"] call BCT_assertEqual;
BCT_dq_cause9Calls = nil;

// 7. Deduplication: two identical (enemy, cause) pairs must only apply the casualty once. A casualty raises
// alertness, not suppression.
// Execute reset + queue processing + read atomically (unscheduled) so the suppression PFH cannot interleave.
private _skill = 0.5;
private _selectedDup = [];
private _actualLevel = -1;
private _actualAlert = -1;
isNil {
	_unit setVariable ["bcombat_skill", _skill];
	_unit setVariable ["bcombat_suppression_level", 0];
	_unit setVariable ["bcombat_alert", nil];

	private _queueDup = [
		[5, getPosATL _unit, time + 5, objNull],
		[5, getPosATL _unit, time + 5, objNull]
	];
	_selectedDup = [_unit, _queueDup] call bcombat_fnc_process_danger_queue;
	_actualLevel = _unit getVariable ["bcombat_suppression_level", 0];
	_actualAlert = [_unit] call bcombat_fnc_alertness;
};
[_selectedDup select 0, 5, "deduplicated queue should still return cause 5"] call BCT_assertEqual;
[_actualAlert, bcombat_alert_casualty, 0.5, "duplicate (enemy, cause) entries should be deduplicated and applied once"] call BCT_assertNear;
[_actualLevel, 0, "a casualty must not add suppression"] call BCT_assertEqual;

[isNil { _unit getVariable "bcombat_alert_gunfire_window" }, "Casualties do not consume a gunfire window"] call BCT_assertTrue;

// 8. bcombat_danger_max_distance filtering: 300m event rejected at 100m cap, accepted when disabled (-1).
private _farPos = [2500, 2000, 0];
bcombat_danger_max_distance = 100;
private _selectedFarCapped = [_unit, [[4, _farPos, time + 5, objNull]]] call bcombat_fnc_process_danger_queue;
[_selectedFarCapped, [], "danger event beyond bcombat_danger_max_distance should be filtered out and return []"] call BCT_assertEqual;

bcombat_danger_max_distance = -1;
private _selectedFarUncapped = [_unit, [[4, _farPos, time + 5, objNull]]] call bcombat_fnc_process_danger_queue;
[_selectedFarUncapped select 0, 4, "bcombat_danger_max_distance = -1 should disable distance cap"] call BCT_assertEqual;

// 9. Thin danger.fsm handlers: verify bcombat_fnc_danger_handle_queue and bcombat_fnc_danger_signal_enemy exist and run cleanly.
[!isNil "bcombat_fnc_danger_handle_queue", "bcombat_fnc_danger_handle_queue should be defined"] call BCT_assertTrue;
[!isNil "bcombat_fnc_danger_signal_enemy", "bcombat_fnc_danger_signal_enemy should be defined"] call BCT_assertTrue;
[_unit, []] call bcombat_fnc_danger_handle_queue;
[_unit] call bcombat_fnc_danger_signal_enemy;

// 10. The Cause-8 fallback (Stop_to_fire) never pauses an unconscious soldier: it cannot fire, and the pause
// would outlive a revive and keep a cover hold's STOP (command_ownership.md §4.5, test_task_invariants Lead2b).
(group _unit) setCombatMode "YELLOW";
_unit setUnitCombatMode "YELLOW";
_unit forceSpeed -1;
[[_unit] call bcombat_fnc_danger_fallback_may_stop, format ["Cause-8 fallback should accept a conscious soldier in YELLOW (cm=%1/%2 speed=%3)", combatMode group _unit, unitCombatMode _unit, getForcedSpeed _unit]] call BCT_assertTrue;
_unit setUnconscious true;
[{ lifeState _unit == "INCAPACITATED" }, 3, 0.05] call BCT_waitUntil;
[[_unit] call bcombat_fnc_danger_fallback_may_stop, format ["Cause-8 fallback must skip an unconscious soldier (lifeState=%1)", lifeState _unit]] call BCT_assertFalse;
_unit setUnconscious false;
[{ lifeState _unit != "INCAPACITATED" }, 3, 0.05] call BCT_waitUntil;
[[_unit] call bcombat_fnc_danger_fallback_may_stop, format ["Cause-8 fallback should accept the revived soldier (lifeState=%1)", lifeState _unit]] call BCT_assertTrue;
private _busy = [] spawn { sleep 10 };
_unit setVariable ["bcombat_task", [_busy, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, []]];
[[_unit] call bcombat_fnc_danger_fallback_may_stop, "Cause-8 fallback must not pause a soldier whose walk to cover is about to start"] call BCT_assertFalse;
_unit setVariable ["bcombat_task", nil];
terminate _busy;
_unit forceSpeed 0;
[[_unit] call bcombat_fnc_danger_fallback_may_stop, "Cause-8 fallback must leave a forced speed alone"] call BCT_assertFalse;
_unit forceSpeed -1;
_unit setUnitCombatMode "BLUE";
(group _unit) setCombatMode "BLUE";

// Restore global state and clean up.
bcombat_danger_max_distance = _origDangerMaxDist;
bcombat_degradation_distance = _origDegradeDist;
bcombat_player_positions_until = -1;
[[_unit, _enemy]] call BCT_cleanup;
