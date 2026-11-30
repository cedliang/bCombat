// ----------------------------------------
// bCombat Library: fsm.sqf
// ----------------------------------------
// Suppression FSM trigger, danger queue processing, and thin danger.fsm handlers.

bcombat_fnc_suppression_event_priority = {
	params [["_event", 0, [0]]];

	switch (_event) do {
		case 11: { 50 }; // wounded (eh_hit)
		case 1: { 40 };  // incoming bullet (bullet_incoming)
		case 15: { 30 }; // SAFE/CARELESS ambush
		case 9: { 20 };  // danger queue
		case 10: { 10 }; // sound / danger alert
		case 0: { 0 };
		default { [0, 5] select (_event > 0) };
	}
};

// _thisFSM (to get handle from within FSM)
bcombat_fnc_fsm_trigger = {
	params [
		["_unit", objNull, [objNull]],
		["_event", 0, [0]],
		["_penalty", 0, [0]],
		["_timeout_min", 0, [0]],
		["_timeout_mid", 0, [0]],
		["_timeout_max", 0, [0]],
		["_enemy", objNull, [objNull]]
	];

	if !([_unit] call bcombat_fnc_is_ai_unit && { !(captive _unit) } && { !(fleeing _unit) }) exitWith {};

	if (_penalty > 5) then {
		[_unit, _enemy] call bcombat_fnc_danger;
	};

	private _fsm = nil;
	private _isNewFsm = false;

	if !(isNil { _unit getVariable "bcombat_fsm" }) then {
		_fsm = _unit getVariable "bcombat_fsm";

		if (completedFSM _fsm) then {
			_unit setVariable ["bcombat_fsm", nil];
			_fsm = nil;
		};
	};

	if (isNil "_fsm") then {
		_fsm = _unit execFSM "\x\bcombat\addons\main\fsm\suppression.fsm";
		_unit setVariable ["bcombat_fsm", _fsm];
		_isNewFsm = true;

		if (bcombat_debug_enable && { 5 in bcombat_debug_levels }) then {
			private _msg = format ["FSM unit=%1 - started", _unit];
			[_msg, 5] call bcombat_fnc_debug;
		};
	};

	// Deterministic diminishing-returns accumulation across rapid back-to-back events.
	if (_penalty > 0) then {
		private _prevPenalty = _unit getVariable ["bcombat_suppression_penalty", 0];
		if (_penalty > _prevPenalty) then {
			_unit setVariable ["bcombat_suppression_penalty", _penalty];
		};

		private _curLevel = _unit getVariable ["bcombat_suppression_level", 0];
		private _penaltyHit = (100 - _curLevel) * _penalty / 100;
		_unit setVariable ["bcombat_suppression_level", ((ceil (_curLevel + _penaltyHit)) max 0) min 100];
	};

	if (_timeout_min > (_unit getVariable ["bcombat_suppression_timeout_min", 0])) then {
		_unit setVariable ["bcombat_suppression_timeout_min", _timeout_min];
	};

	if (_timeout_mid > (_unit getVariable ["bcombat_suppression_timeout_mid", 0])) then {
		_unit setVariable ["bcombat_suppression_timeout_mid", _timeout_mid];
	};

	if (_timeout_max > (_unit getVariable ["bcombat_suppression_timeout_max", 0])) then {
		_unit setVariable ["bcombat_suppression_timeout_max", _timeout_max];
	};

	// Preserve higher-priority pending events (e.g. bullet/hit over danger-queue) until consumed.
	private _curEvent = _unit getVariable ["bcombat_suppression_event", 0];
	private _newPrio = [_event] call bcombat_fnc_suppression_event_priority;
	private _curPrio = [_curEvent] call bcombat_fnc_suppression_event_priority;

	if (_isNewFsm || { _newPrio >= _curPrio }) then {
		_unit setVariable ["bcombat_suppression_event", _event];
		if (!isNull _enemy || { _isNewFsm } || { _newPrio > _curPrio }) then {
			_unit setVariable ["bcombat_suppression_enemy", _enemy];
		};
		_fsm setFSMVariable ["_event", _event];
	};

	if (bcombat_debug_enable && { 5 in bcombat_debug_levels }) then {
		private _msg = format ["FSM event=%2, unit=%1, penalty=%3, timeout=%4", _unit, _event, _penalty, _timeout_max];
		[_msg, 5] call bcombat_fnc_debug;
	};

	_fsm
};

bcombat_fnc_process_danger_queue = {
	params [["_unit", objNull, [objNull]], ["_queue", [], [[]]]];

	if (isNull _unit || { !local _unit } || { !alive _unit } || { _queue isEqualTo [] }) exitWith { [] };

	private _penalty = 0;
	private _timeout_min = 0;
	private _timeout_mid = 0;
	private _timeout_max = 0;
	private _processed = [];
	private _ret = [];
	private _targets = nil;

	private _dictionary = [
		[bcombat_penalty_enemy_contact, 0, (15 + random 15), (60 + random 30)],	// 0 DCEnemyDetected
		[0, 0, 0, 0],															// 1 DCFire
		[bcombat_penalty_wounded, 10, 15 + random 15, 60 + random 30],			// 2 DCHit
		[bcombat_penalty_enemy_close, 0, 15 + random 15, 60 + random 30],		// 3 DCEnemyNear
		[bcombat_penalty_explosion, 10, 15 + random 15, 60 + random 30],		// 4 DCExplosion
		[bcombat_penalty_casualty, 0, 15 + random 15, 60 + random 30],			// 5 DCDeadBodyGroup
		[0, 0, 0, 0],															// 6 DCDeadBody
		[bcombat_penalty_scream, 0, 0, 60 + random 30],							// 7 DCScream
		[0, 0, 0, 0],															// 8 DCCanFire
		[0, 0, 0, 0],															// 9 DCBulletClose (handled via bullet_incoming)
		[bcombat_penalty_enemy_close, 0, 15 + random 15, 60 + random 30]		// 10 DCVehicleThreat
	];

	// Priority order across danger causes 0..10 (Cause 9 is handled separately and excluded from _ret).
	private _priors = [20, 4, 8, 3, 5, 12, 1, 0, 15, -1, 6];
	private _selectedPriority = -1;

	{
		_x params [["_cause", -1, [0]], ["_dangerPos", [0, 0, 0], [[]]], ["_dangerUntil", 0, [0]], ["_enemy", objNull, [objNull]]];

		private _hash = format ["%1-%2", _enemy, _cause];

		// Native close-bullet suppression (danger cause 9 / DCBulletClose).
		// Policy: intentionally dispatched before bcombat_danger_max_distance because a bullet
		// passing within meters of _unit is inherently local regardless of shooter distance.
		// Deduplicated per (enemy, cause), invoked synchronously to prevent scheduler races,
		// and excluded from open-fire _ret. Player-proximity LOD is enforced in bullet_incoming.
		if (_cause == 9) then {
			if (!isNull _enemy && { _processed find _hash == -1 }) then {
				_processed pushBack _hash;

				if (bcombat_debug_enable && { 1 in bcombat_debug_levels }) then {
					private _msg = format [
						"bcombat_fnc_process_danger_queue() - Unit=%1, Enemy=%2, Cause=9, distance1=%3, distance2=%4",
						_unit,
						_enemy,
						_unit distance _enemy,
						_unit distance _dangerPos
					];
					[_msg, 1] call bcombat_fnc_debug;
				};

				[_unit, _enemy, _dangerPos] call bcombat_fnc_bullet_incoming;
			};
			continue;
		};

		private _priority = if (_cause >= 0) then { _priors param [_cause, -1] } else { -1 };

		// Filter out non-suppressing / problematic events ("fired near", "dead enemy")
		// and require a valid enemy object for enemy-targeted causes (0, 3, 8).
		if (
			_priority >= 0
			&& { !(_cause in [1, 6]) }
			&& { isNull _enemy || { vehicle _unit != vehicle _enemy } }
			&& { _cause != 0 || { if (isNil "_targets") then { _targets = _unit nearTargets 500; }; _targets isEqualTo [] } }
			&& { !(_cause in [0, 3, 8]) || { !isNull _enemy } }
			&& { bcombat_danger_max_distance < 0 || { _unit distance _dangerPos < bcombat_danger_max_distance } }
			&& { _processed find _hash == -1 }
		) then {
			_processed pushBack _hash;
			private _c = _dictionary select _cause;
			private _p = _c select 0;

			if (_cause == 4) then {
				_penalty = _penalty + _p * (1 - (((_unit distance _dangerPos) min 100) / 100));
			} else {
				_penalty = _penalty + _p;
			};

			private _v = time + (_c select 1);
			if (_v > _timeout_min) then { _timeout_min = _v; };

			_v = time + (_c select 2);
			if (_v > _timeout_mid) then { _timeout_mid = _v; };

			_v = time + (_c select 3);
			if (_v > _timeout_max) then { _timeout_max = _v; };

			if (_cause in [0, 3, 8, 10] && { !isNull _enemy }) then {
				[_unit, _enemy] call bcombat_fnc_reveal;
			};

			if (_priority > _selectedPriority) then {
				_selectedPriority = _priority;
				_ret = _x;
			};

			if (bcombat_debug_enable && { 1 in bcombat_debug_levels }) then {
				private _enemyDist = if (isNull _enemy) then { -1 } else { _unit distance _enemy };
				private _msg = format [
					"bcombat_fnc_process_danger_queue() - Unit=%1, Enemy=%2, Cause=%3, Penalty=%4, Penalty sum=%5, distance1=%6, distance2=%7",
					_unit,
					_enemy,
					_cause,
					_p,
					_penalty,
					_enemyDist,
					_unit distance _dangerPos
				];
				[_msg, 1] call bcombat_fnc_debug;
			};
		};
	} forEach _queue;

	if (_penalty > 0) then {
		_penalty = ((_penalty * (1 - (_unit getVariable ["bcombat_skill", 1]))) min 100) max 1;
		[_unit, 9, _penalty, _timeout_min, _timeout_mid, _timeout_max, objNull] call bcombat_fnc_fsm_trigger;
	};

	_ret
};

// Thin danger.fsm bCombat queue handler (extracted from check_queue__bCo).
bcombat_fnc_danger_handle_queue = {
	params [["_unit", objNull, [objNull]], ["_queue", [], [[]]]];

	if !([_unit] call bcombat_fnc_is_ai_unit) exitWith {};

	private _data = [_unit, _queue] call bcombat_fnc_process_danger_queue;

	if (count _data < 4) exitWith {};

	private _topCause = _data select 0;
	private _topEnemy = _data select 3;

	if !(_topCause in [0, 3, 8] && { !isNull _topEnemy } && { alive _topEnemy }) exitWith {};

	private _ang = [_unit, _topEnemy] call bcombat_fnc_relativeDirTo;

	if !(
		(_topCause == 8 && { _ang < 104 })
		|| { _topCause in [0, 3] && { _ang < 75 } && { [_unit, _topEnemy] call bcombat_fnc_knprec < 2 } }
	) exitWith {};

	private _visible = [_unit, _topEnemy] call bcombat_fnc_is_visible;
	private _dist = _unit distance _topEnemy;
	private _speed = vectorMagnitude (velocity _unit);
	private _expDest = expectedDestination _unit;

	if (
		canFire _unit
		&& { _visible }
		&& { !(fleeing _unit) }
		&& { !(captive _unit) }
		&& { _speed <= 3.5 || { _dist < 50 } || { (assignedTarget _unit) == _topEnemy } }
		&& { combatMode _unit in ["RED", "YELLOW"] }
		&& { _dist < 50 || { [_unit, _topEnemy] call bcombat_fnc_knprec < 2 } }
		&& { _dist < 50 || { random 100 > (_unit getVariable ["bcombat_suppression_level", 0]) } }
		&& { _dist < ([_unit] call bcombat_weapon_max_range) }
		&& { _dist < 50 || { !([_unit, true] call bcombat_fnc_is_command_busy) } }
		&& {
			_dist < 150
			|| { combatMode _unit == "RED" }
			|| { _speed < 3.5 }
			|| { [currentWeapon _unit] call bcombat_fnc_is_mgun }
			|| { (assignedTarget _unit) == _topEnemy }
			|| { bcombat_slow_leaders && { _unit == formLeader _unit } }
			|| {
				_ang < 60
				&& {
					(waypointPosition [group _unit, currentWaypoint (group _unit)]) distance _topEnemy < 150
					|| { _expDest isNotEqualTo [] && { (_expDest select 0) distance _topEnemy < 150 } }
				}
			}
		}
	) then {
		if (bcombat_debug_enable && { 8 in bcombat_debug_levels }) then {
			private _msg = format ["danger.fsm - OPEN FIRE: unit=%1, enemy=%2, distance=%3, angle=%4", _unit, _topEnemy, _dist, _ang];
			[_msg, 8] call bcombat_fnc_debug;
		};

		[_unit, "bcombat_fnc_task_fire", BCOMBAT_TASK_PRIO_FIRE_NORMAL, [_topEnemy, 1]] call bcombat_fnc_task_set;
		"bcombat_stats_fire" call bcombat_fnc_increment_player_stat;
	};
};

// Vanilla fallback gesture handler for danger.fsm Signal_enemy (used when out of detail range or bcombat_enable = false).
bcombat_fnc_danger_signal_enemy = {
	params [["_unit", objNull, [objNull]]];

	if (isNull _unit || { !alive _unit } || { !local _unit } || { isPlayer _unit }) exitWith {};

	private _last = _unit getVariable ["lastGestFreezeT", -1000];
	if (_last + 25 < time) then {
		if (random 10 < 3 && { count (units (group _unit)) > 1 }) then {
			_unit playAction "gestureFreeze";
		};

		_unit setVariable ["lastGestFreezeT", time];
	};
};
