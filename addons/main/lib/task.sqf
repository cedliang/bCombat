bcombat_task_prio_fire_normal = 1;
bcombat_task_prio_watch_six = 2;
bcombat_task_prio_return_fire = 10;
bcombat_task_prio_hit_return_fire = 11;
bcombat_task_prio_cover = 100;
bcombat_task_prio_throw = 100;

bcombat_fnc_has_task = {
	params ["_unit"];

	if (isNull _unit) exitWith { false };

	private _task = _unit getVariable "bcombat_task";
	if (isNil "_task" || { !(_task isEqualType []) } || { count _task < 2 }) exitWith { false };

	private _handle = _task select 0;
	_handle isEqualType scriptNull && { !scriptDone _handle }
};

bcombat_fnc_task_get_name = {
	params ["_unit"];

	if (isNull _unit) exitWith { "" };

	private _task = _unit getVariable "bcombat_task";
	if (isNil "_task" || { !(_task isEqualType []) } || { count _task < 2 }) exitWith { "" };

	private _handle = _task select 0;
	if (!(_handle isEqualType scriptNull) || { scriptDone _handle }) exitWith { "" };

	_task select 1
};

bcombat_fnc_task_check_priority = {
	params ["_unit", "_priority"];

	if !([_unit] call bcombat_fnc_is_ai_unit) exitWith { false };

	private _task = _unit getVariable "bcombat_task";
	if (isNil "_task" || { !(_task isEqualType []) } || { count _task < 3 }) exitWith { true };

	private _handle = _task select 0;
	if (!(_handle isEqualType scriptNull) || { scriptDone _handle }) exitWith { true };

	if (_priority <= (_task select 2)) exitWith {
		if (bcombat_debug_enable && { 6 in bcombat_debug_levels }) then {
			private _msg = format ["bcombat_fnc_task_check_priority() - BLOCKED, unit=%1, priority=%2", _unit, _priority];
			[_msg, 6] call bcombat_fnc_debug;
		};
		false
	};

	true
};

bcombat_fnc_task_self_clear = {
	if (canSuspend) exitWith { [bcombat_fnc_task_self_clear, _this] call CBA_fnc_directCall };
	params ["_unit", "_scriptHandle", ["_runCleanup", true]];

	if (isNull _unit || { isNil "_scriptHandle" }) exitWith {};

	private _task = _unit getVariable "bcombat_task";
	if (isNil "_task" || { !(_task isEqualType []) } || { count _task < 2 }) exitWith {};
	if ((_task select 0) isNotEqualTo _scriptHandle) exitWith {};

	_unit setVariable ["bcombat_task", nil];

	if (_runCleanup) then {
		private _entry = bcombat_task_registry get (_task select 1);
		if (!isNil "_entry" && { _entry isEqualType [] } && { count _entry >= 2 }) then {
			[_unit, _task, false] call (_entry select 1);
		};
	};
};

bcombat_fnc_task_clear = {
	if (canSuspend) exitWith { [bcombat_fnc_task_clear, _this] call CBA_fnc_directCall };
	params ["_unit", ["_callerScript", scriptNull]];

	if (isNull _unit) exitWith {};

	private _task = _unit getVariable "bcombat_task";
	_unit setVariable ["bcombat_task", nil];

	if (bcombat_debug_enable && { 6 in bcombat_debug_levels }) then {
		private _taskLog = "<nil>";
		if (!isNil "_task") then { _taskLog = _task; };
		private _msg = format ["bcombat_fnc_task_clear() - unit=%1, task=%2", _unit, _taskLog];
		[_msg, 6] call bcombat_fnc_debug;
	};

	if (!isNil "_task" && { _task isEqualType [] } && { count _task >= 2 }) then {
		_task params ["_handle", "_taskId"];
		private _isSelf = !isNull _callerScript && { _handle isEqualTo _callerScript };
		if (_handle isEqualType scriptNull && { !scriptDone _handle } && { !_isSelf }) then {
			terminate _handle;
		};

		private _entry = bcombat_task_registry get _taskId;
		if (!isNil "_entry" && { _entry isEqualType [] } && { count _entry >= 2 }) then {
			[_unit, _task, true] call (_entry select 1);
		} else {
			_unit setVariable ["bcombat_rotating", nil];
			[_unit, "bcombat_task_ai_state"] call bcombat_fnc_restore_ai_state;
		};
	};

	[_unit] call bcombat_fnc_stop_clear;
};

bcombat_fnc_task_set = {
	if (canSuspend) exitWith { [bcombat_fnc_task_set, _this] call CBA_fnc_directCall };
	params ["_unit", "_task", "_priority", ["_args", []]];

	private _entry = bcombat_task_registry get _task;
	if (isNil "_entry" || { !(_entry isEqualType []) } || { count _entry < 2 }) exitWith {
		if (bcombat_debug_enable && { 6 in bcombat_debug_levels }) then {
			private _msg = format ["bcombat_fnc_task_set() - UNKNOWN TASK, unit=%1, task=%2", _unit, _task];
			[_msg, 6] call bcombat_fnc_debug;
		};
		false
	};

	if !([_unit, _priority] call bcombat_fnc_task_check_priority) exitWith { false };

	private _curTask = _unit getVariable "bcombat_task";
	if (
		_task == "bcombat_fnc_task_fire"
		&& { !isNil "_curTask" }
		&& { _curTask isEqualType [] }
		&& { count _curTask >= 2 }
		&& { (_curTask select 1) == "bcombat_fnc_task_fire" }
		&& { (_curTask select 0) isEqualType scriptNull }
		&& { !scriptDone (_curTask select 0) }
		&& {
			private _newEnemy = _args param [0, objNull];
			!isNull _newEnemy && { _unit != _newEnemy }
		}
	) exitWith {
		_args params [["_newEnemy", objNull], ["_newMode", 1]];
		[_unit, _curTask, _priority, _newEnemy, _newMode] call bcombat_fnc_task_fire_refresh;
		if (bcombat_debug_enable && { 6 in bcombat_debug_levels }) then {
			private _msg = format ["bcombat_fnc_task_set() - REFRESH, unit=%1, task=%2, priority=%3, args=%4", _unit, _task, _priority, _args];
			[_msg, 6] call bcombat_fnc_debug;
		};
		true
	};

	if (!isNil "_curTask") then {
		[_unit] call bcombat_fnc_task_clear;
	};

	if (_task == "bcombat_fnc_task_fire") then {
		_args params [["_enemy", objNull], ["_mode", 1]];
		if (!isNull _enemy && { _unit != _enemy }) then {
			private _wasInFormation = [_unit] call bcombat_fnc_in_formation;
			_unit setVariable ["bcombat_fire_state", [_enemy, _mode, time + 2, 0, 0, 0, 30, false, _wasInFormation, false, false, _unit distance _enemy]];
		};
	};

	if (_task == "bcombat_fnc_task_move_to_cover") then {
		private _coverPos = (_args param [0, []]) param [0, []];
		if (_coverPos isNotEqualTo []) then {
			_unit setVariable ["bcombat_cover_pos", _coverPos];
		};
		_unit setVariable ["bcombat_suppression_stance_wait", 0];
	};

	private _runCode = _entry select 0;
	private _handle = [_unit, _task, _priority, _args] spawn _runCode;
	_unit setVariable ["bcombat_task", [_handle, _task, _priority, _args]];

	if (bcombat_debug_enable && { 6 in bcombat_debug_levels }) then {
		private _msg = format ["bcombat_fnc_task_set() - unit=%1, task=%2, priority=%3, args=%4, handle=%5", _unit, _task, _priority, _args, _handle];
		[_msg, 6] call bcombat_fnc_debug;
	};

	true
};

bcombat_fnc_task_fire_engage = {
	params ["_unit", "_state"];

	private _enemy = _state select 0;
	private _mode = _state select 1;
	if (isNull _enemy || { !([_unit] call bcombat_fnc_is_ai_unit) }) exitWith {};

	private _dist = _unit distance _enemy;
	_state set [11, _dist];

	if !(combatMode (group _unit) in ["RED", "YELLOW"]) exitWith {};

	private _mgun = [currentWeapon _unit] call bcombat_fnc_is_mgun;
	private _speed = vectorMagnitude (velocity _unit);
	private _visible = [_unit, _enemy] call bcombat_fnc_is_visible;

	if (
		bcombat_allow_targeting
		&& { _dist < (bcombat_targeting_max_distance select 0) || { combatMode _unit == "RED" && { _dist < (bcombat_targeting_max_distance select 1) } } }
		&& { !(isPlayer (leader _unit)) }
		&& { damage _unit < 0.25 }
		&& { (_unit getVariable ["bcombat_suppression_level", 0]) <= 25 }
		&& { random 100 > (_unit getVariable ["bcombat_suppression_level", 0]) }
	) then {
		_unit doWatch _enemy;
		_unit doTarget _enemy;
	};

	if (_visible) then {
		private _maxSpeed = [3, 3.5] select (_mode == 2);
		if (
			_speed < _maxSpeed
			|| { (assignedTarget _unit) == _enemy }
			|| { _dist < 25 }
			|| { isHidden _unit }
			|| { [_unit, _enemy] call bcombat_fnc_relativeDirTo < 75 }
			|| {
				_dist < 250
				&& { !([_unit] call bcombat_fnc_in_formation) || { _unit distance (formationLeader _unit) < 50 } }
			}
		) then {
			private _timeout = [3, 10 + random 10] select _mgun;
			private _timeoutMax = [5 + random 5, 20 + random 30] select _mgun;
			private _timeoutFire = [3, 5] select _mgun;

			_state set [3, (_state select 3) max (time + _timeout)];
			_state set [4, (_state select 4) max (time + _timeoutMax)];
			_state set [5, (_state select 5) max _timeoutFire];
			_state set [6, ((_unit getVariable ["bcombat_suppression_level", 0]) + 10) max 30];

			if !(_state select 9) then {
				private _wasInFormation = _state select 8;
				private _overwatch = bcombat_stop_overwatch
					&& { _wasInFormation }
					&& {
						!(unitReady _unit)
						|| { ((expectedDestination _unit) param [1, ""]) == "FORMATION PLANNED" }
						|| { vectorMagnitude (velocity (leader _unit)) > 0.1 }
					}
					&& { bcombat_stop_overwatch_mode == 1 || { _mgun } }
					&& { !(isPlayer (leader _unit)) }
					&& { _unit != formationLeader _unit }
					&& { _unit != leader _unit }
					&& { leader _unit distance _unit < (bcombat_stop_overwatch_max_distance select 0) }
					&& { random 100 > (_unit getVariable ["bcombat_suppression_level", 0]) };

				[_unit] call bcombat_fnc_stop_clear;
				[_unit, "bcombat_stop_ai_state", [[], ["TARGET"]] select _overwatch, true] call bcombat_fnc_save_ai_state;
				_unit forceSpeed 0;
				_unit setVariable ["bcombat_fire_stopped", true];
				if (_overwatch) then {
					_unit setVariable ["bcombat_stop_overwatch", true];
					if ([_unit] call bcombat_fnc_can_reposition) then {
						doStop _unit;
					};
				};
				_state set [7, _overwatch];
				_state set [9, true];
			};
		};

		_unit suppressFor 0;
		_unit doFire _enemy;
	} else {
		if (
			bcombat_allow_suppressive_fire
			&& { _mode == 1 }
			&& { currentWeapon _unit == primaryWeapon _unit }
			&& { _unit ammo (currentWeapon _unit) > 10 }
			&& { _dist < (bcombat_suppressive_fire_distance select 1) }
			&& { _dist > (bcombat_suppressive_fire_distance select 0) }
		) then {
			_unit suppressFor 0;
			if (_mgun) then {
				[_unit, _enemy, (bcombat_suppressive_fire_duration select 1)] call bcombat_fnc_suppress;
			} else {
				[_unit, _enemy, (bcombat_suppressive_fire_duration select 0)] call bcombat_fnc_suppress;
			};
		};
	};
};

bcombat_fnc_task_fire_refresh = {
	params ["_unit", "_curTask", "_priority", "_newEnemy", "_newMode"];

	_curTask set [2, _priority];
	_curTask set [3, [_newEnemy, _newMode]];

	private _state = _unit getVariable ["bcombat_fire_state", []];
	if (_state isEqualTo []) exitWith {};

	private _curEnemy = _state param [0, objNull];
	private _curMode = _state param [1, 1];
	private _engaged = _state param [10, false];

	_state set [1, _curMode max _newMode];
	_state set [2, (_state param [2, 0]) max (time + 2)];

	if (_newEnemy != _curEnemy) then {
		_state set [0, _newEnemy];
		_state set [11, _unit distance _newEnemy];
	};

	_unit glanceAt _newEnemy;
	_unit doWatch _newEnemy;

	if (_engaged) then {
		[_unit, _state] call bcombat_fnc_task_fire_engage;
	};
};

bcombat_fnc_task_fire_cleanup = {
	params ["_unit", ["_taskData", []], ["_isPreempt", true]];

	private _wasFireStopped = _unit getVariable ["bcombat_fire_stopped", false];
	private _wasOverwatch = _unit getVariable ["bcombat_stop_overwatch", false];
	private _wasInFormation = (_unit getVariable ["bcombat_fire_state", []]) param [8, false];

	_unit setVariable ["bcombat_fire_state", nil];
	_unit setVariable ["bcombat_fire_stopped", nil];

	if (_wasFireStopped) then {
		_unit setVariable ["bcombat_stop_overwatch", nil];
		[_unit, "bcombat_stop_ai_state"] call bcombat_fnc_restore_ai_state;
	};

	[_unit, "bcombat_task_ai_state"] call bcombat_fnc_restore_ai_state;

	if (
		!_isPreempt
		&& { _wasOverwatch }
		&& { [_unit] call bcombat_fnc_is_ai_unit }
		&& { [_unit] call bcombat_fnc_can_reposition }
	) then {
		_unit doFollow ([leader _unit, formationLeader _unit] select (formationLeader _unit != _unit));
	};
};

bcombat_fnc_task_move_to_cover_cleanup = {
	params ["_unit", ["_taskData", []], ["_isPreempt", true]];

	private _wasInFormation = _unit getVariable ["bcombat_cover_was_in_formation", false];
	private _didStop = _unit getVariable ["bcombat_cover_did_stop", false];
	private _threat = _unit getVariable ["bcombat_cover_threat", objNull];
	_unit setVariable ["bcombat_cover_pos", nil];
	_unit setVariable ["bcombat_cover_was_in_formation", nil];
	_unit setVariable ["bcombat_cover_did_stop", nil];
	_unit setVariable ["bcombat_cover_threat", nil];

	[_unit, "bcombat_task_ai_state"] call bcombat_fnc_restore_ai_state;

	if (!_isPreempt && { [_unit] call bcombat_fnc_is_ai_unit }) then {
		private _watchTarget = _threat;
		if (isNull _watchTarget || { !alive _watchTarget }) then {
			_watchTarget = _unit findNearestEnemy _unit;
		};
		if (!isNull _watchTarget && { alive _watchTarget }) then {
			private _perceivedPos = _unit getHideFrom _watchTarget;
			if (_perceivedPos isNotEqualTo [0, 0, 0]) then {
				_unit doWatch _perceivedPos;
			};
		};

		if (_wasInFormation && { _didStop } && { [_unit] call bcombat_fnc_can_reposition }) then {
			private _token = (_unit getVariable ["bcombat_cover_rejoin_token", 0]) + 1;
			_unit setVariable ["bcombat_cover_rejoin_token", _token];
			_unit setVariable ["bcombat_cover_rejoin", true];
			private _holdUntil = time + 3 + random 3;
			private _maxWait = time + 12;

			[{
				params ["_u", "_tok", "_hold", "_maxT"];
				if (
					isNull _u
					|| { !([_u] call bcombat_fnc_is_ai_unit) }
					|| { !([_u] call bcombat_fnc_can_reposition) }
					|| { (_u getVariable ["bcombat_cover_rejoin_token", -1]) != _tok }
				) exitWith { true };

				if (time < _hold) exitWith { false };
				if ([_u] call bcombat_fnc_has_task || { [_u] call bcombat_fnc_is_stopped }) exitWith { false };

				private _anchor = [leader _u, formationLeader _u] select (formationLeader _u != _u);
				_anchor == _u
					|| { _u distance _anchor > 15 }
					|| { (_u getVariable ["bcombat_suppression_level", 0]) <= 25 }
					|| { time >= _maxT }
			}, {
				params ["_u", "_tok"];
				if (isNull _u || { (_u getVariable ["bcombat_cover_rejoin_token", -1]) != _tok }) exitWith {};
				_u setVariable ["bcombat_cover_rejoin", nil];

				if (
					[_u] call bcombat_fnc_is_ai_unit
					&& { [_u] call bcombat_fnc_can_reposition }
					&& { !([_u] call bcombat_fnc_has_task) }
					&& { !([_u] call bcombat_fnc_is_stopped) }
					&& { currentCommand _u in ["", "STOP"] }
				) then {
					private _anchor = [leader _u, formationLeader _u] select (formationLeader _u != _u);
					if (_anchor != _u) then {
						_u doFollow _anchor;
					};
				};
			}, [_unit, _token, _holdUntil, _maxWait]] call CBA_fnc_waitUntilAndExecute;
		};
	};
};

bcombat_fnc_task_throw_cleanup = {
	params ["_unit"];

	private _savedWeapon = _unit getVariable ["bcombat_task_saved_weapon", ""];
	_unit setVariable ["bcombat_task_saved_weapon", nil];
	_unit setVariable ["bcombat_throw_override", nil];
	_unit setVariable ["bcombat_rotating", nil];

	if (_savedWeapon != "" && { local _unit } && { alive _unit } && { currentWeapon _unit == "Throw" }) then {
		_unit selectWeapon _savedWeapon;
	};
	[_unit, "bcombat_task_ai_state"] call bcombat_fnc_restore_ai_state;
};

bcombat_fnc_task_fire = {
	params ["_unit", "_task", "_priority", "_args"];
	_args params [["_enemy", objNull], ["_mode", 1]];

	if (
		!([_unit] call bcombat_fnc_is_ai_unit)
		|| { isNull _enemy }
		|| { _unit == _enemy }
	) exitWith {
		[_unit, _thisScript, false] call bcombat_fnc_task_self_clear;
	};

	private _state = _unit getVariable ["bcombat_fire_state", []];
	if (_state isEqualTo []) then {
		private _wasInFormation = [_unit] call bcombat_fnc_in_formation;
		_state = [_enemy, _mode, time + 2, 0, 0, 0, 30, false, _wasInFormation, false, false, _unit distance _enemy];
		_unit setVariable ["bcombat_fire_state", _state];
	};

	[_unit, "bcombat_task_ai_state", ["AUTOTARGET"]] call bcombat_fnc_save_ai_state;

	_enemy = _state select 0;
	_mode = _state select 1;

	// Keep currently assigned target, if in LOS
	private _atarget = assignedTarget _unit;
	if (
		!(isNull _atarget)
		&& { _unit != _atarget }
		&& { _atarget != _enemy }
		&& { alive _atarget }
		&& { _mode == 1 }
	) then {
		if ([_unit, _atarget] call bcombat_fnc_is_visible) then {
			_enemy = _atarget;
			_state set [0, _atarget];
			_state set [11, _unit distance _atarget];
			_unit doWatch _atarget;
		};
	};

	private _dist = _unit distance _enemy;
	private _visible = [_unit, _enemy] call bcombat_fnc_is_visible;

	if (bcombat_debug_enable && { 6 in bcombat_debug_levels }) then {
		private _msg = format ["bcombat_fnc_task_fire() - BEGIN, unit=%1, enemy=%2, distance=%3, mode=%4, vis=%5, firetime=%6", _unit, _enemy, _dist, _mode, _visible, _unit getVariable ["bcombat_fire_time", 0]];
		[_msg, 6] call bcombat_fnc_debug;
	};

	_unit glanceAt _enemy;
	_unit doWatch _enemy;
	sleep 0.01;

	if (
		[_unit] call bcombat_fnc_is_ai_unit
		&& { !(isNull (_state select 0)) }
	) then {
		[_unit, _state] call bcombat_fnc_task_fire_engage;
		_state set [10, true];

		private _stopCheckDelay = time + 0.25;
		waitUntil {
			sleep 0.1;
			if !([_unit] call bcombat_fnc_is_ai_unit) exitWith { true };

			private _curEnemy = _state select 0;
			private _minEnd = _state select 2;
			private _stopped = _state select 9;

			if (!_stopped) exitWith {
				time >= _minEnd
			};

			if (time < _minEnd || { time < _stopCheckDelay }) exitWith { false };

			private _t1 = _state select 3;
			private _t2 = _state select 4;
			private _dt = _state select 5;
			private _levelUnstop = _state select 6;
			private _overwatch = _state select 7;
			private _enemyDist = _state select 11;

			(_overwatch && { ((leader _unit) distance _unit) > (bcombat_stop_overwatch_max_distance select 1) || { leader _unit == _unit } })
				|| { isNull _curEnemy }
				|| { !alive _curEnemy }
				|| { time > _t2 }
				|| { time > _t1 && { time - (_unit getVariable ["bcombat_fire_time", 0]) > _dt } }
				|| { (_enemyDist == 0 || { _enemyDist > 25 }) && { time > _t1 } && { (_unit getVariable ["bcombat_suppression_level", 0]) > _levelUnstop } }
		};
	};

	if (bcombat_debug_enable && { 6 in bcombat_debug_levels } && { alive _unit } && { local _unit }) then {
		private _curEnemy = _state select 0;
		private _visAfter = if (isNull _curEnemy) then { false } else { [_unit, _curEnemy] call bcombat_fnc_is_visible };
		private _msg = format ["bcombat_fnc_task_fire() - END, unit=%1, enemy=%2, distance=%3, mode=%4, vis=%5, firetime=%6", _unit, _curEnemy, _unit distance _curEnemy, _state select 1, _visAfter, _unit getVariable ["bcombat_fire_time", 0]];
		[_msg, 6] call bcombat_fnc_debug;
	};

	[_unit, _thisScript] call bcombat_fnc_task_self_clear;
};

bcombat_fnc_task_move_to_cover = {
	params ["_unit", "_task", "_priority", "_args"];
	_args params [["_cover", []], ["_threat", objNull]];

	if (!([_unit] call bcombat_fnc_is_ai_unit) || { !([_unit] call bcombat_fnc_can_reposition) } || { _cover isEqualTo [] }) exitWith {
		[_unit, _thisScript, false] call bcombat_fnc_task_self_clear;
	};

	_unit setVariable ["bcombat_cover_rejoin", nil];
	_unit setVariable ["bcombat_cover_was_in_formation", [_unit] call bcombat_fnc_in_formation];
	_unit setVariable ["bcombat_cover_did_stop", false];
	_unit setVariable ["bcombat_cover_threat", _threat];
	_unit setVariable ["bcombat_cover_pos", _cover select 0];
	_unit setVariable ["bcombat_suppression_stance_wait", 0];

	if (bcombat_debug_enable && { 30 in bcombat_debug_levels }) then {
		private _msg = format ["bcombat_fnc_task_move_to_cover() - unit = %1, cover = %2", _unit, _cover];
		[_msg, 30] call bcombat_fnc_debug;
	};

	sleep (random 0.1);

	if ([_unit] call bcombat_fnc_is_ai_unit && { [_unit] call bcombat_fnc_can_reposition }) then {
		private _pos = _cover select 0;
		private _type = _cover select 2;
		private _dist = _unit distance _pos;
		private _timeout1 = time + 10;

		if (_type == 1) then {
			_timeout1 = time + 15 + random 15;
		};

		if (bcombat_debug_enable && { 6 in bcombat_debug_levels }) then {
			private _msg = format ["bcombat_fnc_task_move_to_cover() - BEGIN, unit=%1 distance=%2, args=%3", _unit, _dist, _args];
			[_msg, 6] call bcombat_fnc_debug;
		};

		if (_dist > 5) then {
			[_unit] call bcombat_fnc_stop_clear;

			[_unit, "bcombat_task_ai_state", ["TARGET", "AUTOTARGET"], true] call bcombat_fnc_save_ai_state;

			if (stance _unit == "PRONE") then {
				_unit setUnitPosWeak "Up";
				_unit setVariable ["bcombat_stance", "Up"];
			};

			_unit doWatch objNull;
			_unit setVariable ["bcombat_cover_did_stop", true];
			doStop _unit;
			sleep 0.05;

			if ([_unit] call bcombat_fnc_is_ai_unit && { [_unit] call bcombat_fnc_can_reposition }) then {
				_unit moveTo _pos;
				_unit forceSpeed 20;

				while {
					[_unit] call bcombat_fnc_is_ai_unit
					&& { [_unit] call bcombat_fnc_can_reposition }
					&& { !(unitReady _unit) }
					&& { time < _timeout1 }
					&& { _unit distance _pos > 2 }
				} do {
					sleep 0.5;

					if ([_unit] call bcombat_fnc_is_ai_unit && { [_unit] call bcombat_fnc_can_reposition }) then {
						_unit doWatch objNull;
						_unit forceSpeed 20;
					};
				};
			};
		};
	};

	[_unit, _thisScript] call bcombat_fnc_task_self_clear;
};

bcombat_fnc_task_throw = {
	params ["_unit", "_task", "_priority", "_args"];
	_args params [["_enemy", objNull], ["_type", "frag"], ["_muzzle", ""]];

	if (!([_unit] call bcombat_fnc_is_ai_unit) || { isNull _enemy }) exitWith {
		[_unit, _thisScript, false] call bcombat_fnc_task_self_clear;
	};

	if (_muzzle == "") then {
		_muzzle = [_unit, _type] call bcombat_fnc_find_throwable_muzzle;
	};
	if (_muzzle == "") exitWith {
		[_unit, _thisScript, false] call bcombat_fnc_task_self_clear;
	};

	[_unit] call bcombat_fnc_stop_clear;

	private _weapon = currentWeapon _unit;
	if (_weapon == "" || { _weapon == "Throw" }) then {
		_weapon = primaryWeapon _unit;
	};
	_unit setVariable ["bcombat_task_saved_weapon", _weapon];

	private _distance = _unit distance _enemy;
	if (_type == "frag") then {
		_distance = _distance + random ((_distance / 5) * (1 - (_unit skill "aimingAccuracy")));
	};

	[_unit, "bcombat_task_ai_state", ["TARGET", "AUTOTARGET", "FSM"], true] call bcombat_fnc_save_ai_state;
	_unit forceSpeed 0;
	_unit setVariable ["bcombat_throw_override", [_type, _muzzle, _distance]];

	private _muzzleConfig = configFile >> "CfgWeapons" >> "Throw" >> _muzzle;
	private _mode = (getArray (_muzzleConfig >> "modes")) param [0, "this"];
	if (_mode == "this") then { _mode = _muzzle; };

	if (_unit selectWeapon ["Throw", _muzzle, _mode]) then {
		// A newly selected muzzle can report phase zero before its reload starts.
		sleep 0.25;
		[_unit, _enemy, 0, true] call bcombat_fnc_lookat;

		// The engine can spend several seconds loading a newly selected throwable.
		private _deadline = time + (5 max (1 + getNumber (_muzzleConfig >> "magazineReloadTime")));
		private _ready = false;
		waitUntil {
			if (time >= _deadline || { !([_unit] call bcombat_fnc_is_ai_unit) } || { isNull _enemy }) exitWith { true };
			private _state = _unit weaponState _muzzle;
			_ready = (_state select 4) > 0 && { (_state select 5) == 0 } && { (_state select 6) == 0 };
			if (_ready) exitWith { true };
			sleep 0.05;
			false
		};

		if (_ready && { [_unit] call bcombat_fnc_is_ai_unit } && { !isNull _enemy }) then {
			_unit setDir (_unit getDir _enemy);
			_unit forceWeaponFire [_muzzle, _mode];

			private _releaseAt = time + 2.5;
			waitUntil {
				sleep 0.1;
				time >= _releaseAt || { !([_unit] call bcombat_fnc_is_ai_unit) }
			};
		};
	};

	[_unit, _thisScript] call bcombat_fnc_task_self_clear;
};

bcombat_task_registry = createHashMapFromArray [
	["bcombat_fnc_task_fire", [bcombat_fnc_task_fire, bcombat_fnc_task_fire_cleanup]],
	["bcombat_fnc_task_move_to_cover", [bcombat_fnc_task_move_to_cover, bcombat_fnc_task_move_to_cover_cleanup]],
	["bcombat_fnc_task_throw", [bcombat_fnc_task_throw, bcombat_fnc_task_throw_cleanup]]
];
