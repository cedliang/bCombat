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
	[_unit] call bcombat_fnc_task_rejoin;
};

bcombat_fnc_task_clear = {
	if (canSuspend) exitWith { [bcombat_fnc_task_clear, _this] call CBA_fnc_directCall };
	params ["_unit", ["_callerScript", scriptNull], ["_handoff", false]];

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
	if (!_handoff) then {
		[_unit] call bcombat_fnc_task_rejoin;
	};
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

	if !([_unit] call bcombat_fnc_is_ai_unit) exitWith { false };

	private _isFragThrow = _task == "bcombat_fnc_task_throw" && { (_args param [1, "frag"]) == "frag" };
	if ((_task == "bcombat_fnc_task_fire" || _isFragThrow) && { !([_unit] call bcombat_fnc_may_open_fire) }) exitWith { false };

	if (_task == "bcombat_fnc_task_move_to_cover" && {
		private _pos = (_args param [0, []]) param [0, []];
		_pos isEqualTo [] || { !([_unit, _pos] call bcombat_fnc_can_move_to_cover) }
	}) exitWith { false };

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
			private _state = _unit getVariable "bcombat_fire_state";
			!isNil "_state" && { !isNull _newEnemy } && { _unit != _newEnemy }
				&& { _priority > (_curTask select 2) || { _newEnemy == (_state get "enemy") } }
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

	if !([_unit, _priority] call bcombat_fnc_task_check_priority) exitWith { false };

	if (!isNil "_curTask") then {
		[_unit, scriptNull, true] call bcombat_fnc_task_clear;
	};

	// Cleanly hand off any active standalone suppression watcher & LOF inhibit before spawning a new task.
	if (!isNil { _unit getVariable "bcombat_lof_suppress_watch" }) then {
		[_unit, true] call bcombat_fnc_lof_suppress_stop;
	};

	if (_task == "bcombat_fnc_task_fire") then {
		_args params [["_enemy", objNull], ["_mode", 1]];
		if (!isNull _enemy && { _unit != _enemy }) then {
			private _wasInFormation = [_unit] call bcombat_fnc_in_formation;
			_unit setVariable ["bcombat_fire_state", createHashMapFromArray [
				["enemy", _enemy],
				["mode", _mode],
				["engageUntil", time + 2],
				["pauseUntil", 0],
				["hardEnd", 0],
				["contactDelay", 0],
				["releaseLevel", 30],
				["overwatch", false],
				["wasInFormation", _wasInFormation],
				["paused", false],
				["engaged", false],
				["enemyDistance", _unit distance _enemy],
				["lofBlocked", false],
				["lofBlockedSince", -1],
				["lofClearSince", -1],
				["nextLofCheck", 0],
				["suppressActiveUntil", 0],
				["suppressEndpointASL", []],
				["sidestepActive", false],
				["sidestepAttempted", false],
				["sidestepPos", []],
				["sidestepLastPos", []],
				["sidestepUntil", 0],
				["sidestepIssuedAt", 0],
				["sidestepMoveObserved", false],
				["sidestepAnchor", objNull],
				["sidestepUsedMove", false]
			]];
		};
	};

	if (_task == "bcombat_fnc_task_move_to_cover") then {
		private _coverPos = (_args select 0) select 0;
		_unit setVariable ["bcombat_cover_pos", _coverPos];
		if (_unit distance _coverPos > 4 || { stance _unit == "PRONE" }) then {
			_unit setUnitPosWeak "Up";
			_unit setVariable ["bcombat_stance", "Up"];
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

// T6 active-fire peek controller: steps stance up one notch (Down->Middle or Middle->Up) when firing from
// behind low cover under moderate suppression (<= 60), dropping back on > 65, reload, sight loss, or hold-fire.
bcombat_fnc_task_fire_update_peek = {
	params ["_unit", "_state", ["_forceProbe", false]];

	private _curPeek = _unit getVariable ["bcombat_peek_stance", ""];
	private _level = _unit getVariable ["bcombat_suppression_level", 0];
	private _enemy = _state get "enemy";
	private _weapon = currentWeapon _unit;
	private _wState = weaponState _unit;
	private _reloading = _weapon == "" || { (_unit ammo _weapon) <= 0 } || { (_wState param [6, 0]) > 0 };
	private _movingToCover = (_unit getVariable ["bcombat_cover_pos", []]) isNotEqualTo [];
	private _woundLocked = (_unit getVariable ["bcombat_suppression_stance_priority", 0]) >= ([11] call bcombat_fnc_suppression_event_priority)
		&& { time < (_unit getVariable ["bcombat_suppression_stance_wait", 0]) };

	if (
		_movingToCover
		|| { _reloading }
		|| { _woundLocked }
		|| { _state getOrDefault ["lofBlocked", false] }
		|| { _state getOrDefault ["sidestepActive", false] }
		|| { isNull _enemy }
		|| { !alive _enemy }
		|| { !([_unit] call bcombat_fnc_may_open_fire) }
		|| { _curPeek != "" && { _level > 65 } }
		|| { _curPeek == "" && { _level > 60 } }
	) exitWith {
		if (_curPeek != "") then {
			[_unit] call bcombat_fnc_peek_clear;
		};
	};

	private _nextProbe = _state getOrDefault ["nextPeekProbe", 0];
	if (!_forceProbe && { time < _nextProbe }) exitWith {};
	_state set ["nextPeekProbe", time + 0.5];

	private _anchor = [_unit, _enemy] call bcombat_fnc_get_threat_anchor;
	_anchor params ["_hasAnchor", "_threatASL"];
	if (!_hasAnchor) exitWith {
		if (_curPeek != "") then { [_unit] call bcombat_fnc_peek_clear; };
	};

	if (_curPeek != "") exitWith {
		private _baseStance = _state getOrDefault ["peekBaseStance", "Middle"];
		private _peekEyeZ = [1.05, 1.55] select (_curPeek == "Up");
		private _baseASL = getPosASL _unit;
		private _peekEyeASL = [_baseASL select 0, _baseASL select 1, (_baseASL select 2) + _peekEyeZ];
		private _peekCanSee = ([_unit, "VIEW", _enemy] checkVisibility [_peekEyeASL, aimPos _enemy]) > bcombat_visibility_threshold;
		private _baseMuzzleZ = [0.22, 0.80] select (_baseStance == "Middle");
		private _baseBlocked = !([_unit, _threatASL, _baseMuzzleZ, _enemy, 2.5] call bcombat_fnc_muzzle_probe_clear);
		if (!_peekCanSee || { !_baseBlocked }) then {
			[_unit] call bcombat_fnc_peek_clear;
		};
	};

	private _stance = [_unit] call bcombat_fnc_stance_get;
	if (_stance == "Up") exitWith {};

	private _curMuzzleZ = [0.22, 0.80] select (_stance == "Middle");
	if ([_unit, _threatASL, _curMuzzleZ, _enemy, 2.5] call bcombat_fnc_muzzle_probe_clear) exitWith {};

	private _nextStance = ["Middle", "Up"] select (_stance == "Middle");
	private _nextMuzzleZ = [0.80, 1.50] select (_nextStance == "Up");
	private _nextEyeZ = [1.05, 1.55] select (_nextStance == "Up");
	if !([_unit, _threatASL, _nextMuzzleZ, _enemy, 2.5] call bcombat_fnc_muzzle_probe_clear) exitWith {};

	private _baseASL = getPosASL _unit;
	private _nextEyeASL = [_baseASL select 0, _baseASL select 1, (_baseASL select 2) + _nextEyeZ];
	if (([_unit, "VIEW", _enemy] checkVisibility [_nextEyeASL, aimPos _enemy]) <= bcombat_visibility_threshold) exitWith {};

	_state set ["peekBaseStance", _stance];
	_unit setVariable ["bcombat_peek_stance", _nextStance];
	_unit setUnitPosWeak _nextStance;
	_unit setVariable ["bcombat_stance", _nextStance];
	[{ format ["T6 peek enter unit=%1 from=%2 to=%3 level=%4", _unit, _stance, _nextStance, _level] }, 7] call bcombat_fnc_debug;
};

bcombat_fnc_task_fire_sidestep_cancel = {
	params ["_unit", "_state"];

	_state set ["sidestepActive", false];
	_state set ["sidestepPos", []];
	_unit setVariable ["bcombat_lof_sidestep_active", nil];
};

bcombat_fnc_task_fire_try_sidestep = {
	params ["_unit", "_state", "_blockers"];

	if (
		!bcombat_allow_lof_sidestep
		|| { _state getOrDefault ["sidestepAttempted", false] }
		|| { _state getOrDefault ["sidestepActive", false] }
	) exitWith { false };

	private _enemy = _state get "enemy";
	private _destAGL = [_unit, _enemy, _blockers, false] call bcombat_fnc_lof_find_sidestep_pos;
	if (_destAGL isEqualTo []) exitWith { false };

	_state set ["sidestepAttempted", true];
	_unit setVariable ["bcombat_lof_sidestep_until", time + 6];

	// Keep weapon inhibited throughout the step and drop any active peek posture.
	[_unit] call bcombat_fnc_lof_inhibit_set;
	[_unit] call bcombat_fnc_peek_clear;

	// Release only task_fire's own forceSpeed 0 firing pause so the soldier can step sideways.
	if (_state get "paused") then {
		_unit setVariable ["bcombat_fire_stopped", nil];
		_unit setVariable ["bcombat_stop_overwatch", nil];
		[_unit, "bcombat_stop_ai_state"] call bcombat_fnc_restore_ai_state;
		_state set ["paused", false];
		_state set ["overwatch", false];
	};

	private _anchor = objNull;
	if ((_state getOrDefault ["wasInFormation", false]) || { [_unit] call bcombat_fnc_in_formation }) then {
		private _fl = formationLeader _unit;
		_anchor = [leader _unit, _fl] select (!isNull _fl && { alive _fl } && { _fl != _unit });
	};

	_state set ["sidestepActive", true];
	_state set ["sidestepPos", _destAGL];
	_state set ["sidestepLastPos", _destAGL];
	_state set ["sidestepUntil", time + 2.5];
	_state set ["sidestepIssuedAt", time];
	_state set ["sidestepMoveObserved", false];
	_state set ["sidestepAnchor", _anchor];
	_state set ["sidestepUsedMove", true];
	_state set ["engageUntil", (_state get "engageUntil") max (time + 3.0)];
	_unit setVariable ["bcombat_lof_sidestep_active", true];
	_unit setVariable ["bcombat_debug_last_move", ["lof sidestep", time]];
	_unit doMove _destAGL;

	[{ format ["T7 lof sidestep-start unit=%1 enemy=%2 dest=%3", _unit, _enemy, _destAGL] }, 8] call bcombat_fnc_debug;
	true
};

bcombat_fnc_task_fire_step_sidestep = {
	params ["_unit", "_state"];

	private _destAGL = _state getOrDefault ["sidestepPos", []];
	if (_destAGL isEqualTo []) exitWith {
		[_unit, _state] call bcombat_fnc_task_fire_sidestep_cancel;
	};

	[_unit] call bcombat_fnc_lof_inhibit_set;

	if (currentCommand _unit == "MOVE") then {
		_state set ["sidestepMoveObserved", true];
	};

	private _cmd = currentCommand _unit;
	private _orderGraceDone = (_state getOrDefault ["sidestepMoveObserved", false]) || { (time - (_state getOrDefault ["sidestepIssuedAt", 0])) > 0.35 };
	private _orderBroken = _cmd == "STOP"
		|| { [_unit] call bcombat_fnc_is_command_busy }
		|| { _orderGraceDone && { !([_unit, _destAGL] call bcombat_fnc_task_cover_order_intact) } };

	if (
		!bcombat_allow_lof_sidestep
		|| { !bcombat_allow_lof_safety }
		|| { (_unit getVariable ["bcombat_suppression_level", 0]) > 15 }
		|| { _orderBroken }
	) exitWith {
		if (_orderBroken) then {
			_state set ["sidestepUsedMove", false];
		} else {
			if (
				(_state getOrDefault ["wasInFormation", false])
				&& { [_unit] call bcombat_fnc_is_ai_unit }
				&& { [_unit] call bcombat_fnc_can_reposition }
				&& { _cmd != "STOP" }
			) then {
				private _anchor = _state getOrDefault ["sidestepAnchor", objNull];
				if (!isNull _anchor && { alive _anchor } && { group _anchor == group _unit } && { _anchor != _unit }) then {
					_unit doFollow _anchor;
					_state set ["sidestepUsedMove", false];
				};
			};
		};
		[_unit, _state] call bcombat_fnc_task_fire_sidestep_cancel;
		[{ format ["T7 lof sidestep-abort unit=%1 orderBroken=%2 cmd=%3", _unit, _orderBroken, _cmd] }, 8] call bcombat_fnc_debug;
	};

	private _arrived = (_unit distance2D _destAGL <= 0.65) || { (_state getOrDefault ["sidestepMoveObserved", false]) && { unitReady _unit } };
	private _timedOut = time >= (_state getOrDefault ["sidestepUntil", 0]);
	if (_arrived || { _timedOut }) then {
		[_unit, _state] call bcombat_fnc_task_fire_sidestep_cancel;
		_state set ["nextLofCheck", 0];
		private _curEnemy = _state get "enemy";
		private _actualClear = !isNull _curEnemy
			&& { alive _curEnemy }
			&& { [_unit, _curEnemy] call bcombat_fnc_is_visible }
			&& { [_unit, _curEnemy, false, _curEnemy] call bcombat_fnc_is_lof_clear };

		[{ format ["T7 lof sidestep-end unit=%1 arrived=%2 actualClear=%3", _unit, _arrived, _actualClear] }, 8] call bcombat_fnc_debug;
		if (_actualClear) then {
			_state set ["lofBlocked", false];
			_state set ["lofBlockedSince", -1];
			_state set ["lofClearSince", -1];
			[_unit] call bcombat_fnc_lof_inhibit_clear;
			[_unit, _state] call bcombat_fnc_task_fire_engage;
		};
	};
};

bcombat_fnc_task_fire_engage = {
	params ["_unit", "_state", ["_view", -1]];

	private _enemy = _state get "enemy";
	private _mode = _state get "mode";
	if (isNull _enemy || { !alive _enemy } || { !([_unit] call bcombat_fnc_is_ai_unit) }) exitWith {};

	private _dist = _unit distance _enemy;
	_state set ["enemyDistance", _dist];

	if !([_unit] call bcombat_fnc_may_open_fire) exitWith {};

	private _mgun = [currentWeapon _unit] call bcombat_fnc_is_mgun;
	private _speed = vectorMagnitude (velocity _unit);
	if (_view < 0) then { _view = [_unit, _enemy] call bcombat_fnc_visibility; };
	private _visible = _view > bcombat_visibility_threshold;
	_state set ["visible", _visible];
	[{ format ["T8 fire-task unit=%1 enemy=%2 mode=%3 view=%4 direct=%5", _unit, _enemy, _mode, _view, _visible] }, 3] call bcombat_fnc_debug;

	if (_visible) then {
		_unit glanceAt _enemy;
		_unit doWatch _enemy;

		([_unit, _enemy, false, _enemy, bcombat_allow_lof_sidestep] call bcombat_fnc_lof_eval) params ["_lofClear", "_lofBlockers"];
		if (!_lofClear) exitWith {
			_state set ["lofBlocked", true];
			if ((_state getOrDefault ["lofBlockedSince", -1]) < 0) then {
				_state set ["lofBlockedSince", time];
			};
			_state set ["lofClearSince", -1];
			_state set ["suppressActiveUntil", 0];
			_state set ["suppressEndpointASL", []];
			[_unit] call bcombat_fnc_lof_inhibit_set;
			[_unit] call bcombat_fnc_peek_clear;
			if (bcombat_allow_lof_sidestep) then {
				[_unit, _state, _lofBlockers] call bcombat_fnc_task_fire_try_sidestep;
			};
			[{ format ["T7 lof engage-blocked unit=%1 enemy=%2 blockers=%3", _unit, _enemy, _lofBlockers] }, 8] call bcombat_fnc_debug;
		};

		_state set ["lofBlocked", false];
		_state set ["lofBlockedSince", -1];
		_state set ["lofClearSince", -1];
		_state set ["suppressActiveUntil", 0];
		_state set ["suppressEndpointASL", []];
		[_unit] call bcombat_fnc_lof_inhibit_clear;

		if (
			bcombat_allow_targeting
			&& { [_unit] call bcombat_fnc_can_reposition }
			&& { _dist < (bcombat_targeting_max_distance select 0) || { combatMode _unit == "RED" && { _dist < (bcombat_targeting_max_distance select 1) } } }
			&& { !(isPlayer (leader _unit)) }
			&& { damage _unit < 0.25 }
			&& { (_unit getVariable ["bcombat_suppression_level", 0]) <= 25 }
			&& { random 100 > (_unit getVariable ["bcombat_suppression_level", 0]) }
		) then {
			_unit doTarget _enemy;
		};

		private _maxSpeed = [3, 3.5] select (_mode == 2);
		if (
			[_unit] call bcombat_fnc_can_reposition
			&& {
				_speed < _maxSpeed
				|| { (assignedTarget _unit) == _enemy }
				|| { _dist < 25 }
				|| { isHidden _unit }
				|| { [_unit, _enemy] call bcombat_fnc_relativeDirTo < 75 }
				|| {
					_dist < 250
					&& { !([_unit] call bcombat_fnc_in_formation) || { _unit distance (formationLeader _unit) < 50 } }
				}
			}
		) then {
			private _timeout = [3, 10 + random 10] select _mgun;
			private _timeoutFire = [3, 5] select _mgun;

			_state set ["pauseUntil", (_state get "pauseUntil") max (time + _timeout)];
			_state set ["contactDelay", (_state get "contactDelay") max _timeoutFire];
			_state set ["releaseLevel", ((_unit getVariable ["bcombat_suppression_level", 0]) + 10) max 30];

			if !(_state get "paused") then {
				_state set ["hardEnd", time + ([5 + random 5, 20 + random 30] select _mgun)];
				private _wasInFormation = _state get "wasInFormation";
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
				// A speed cap pauses the engine's path without detaching from formation.
				[_unit, "bcombat_stop_ai_state", [[], ["TARGET"]] select _overwatch, true, 0] call bcombat_fnc_save_ai_state;
				_unit forceSpeed 0;
				_unit setVariable ["bcombat_fire_stopped", true];
				if (_overwatch) then {
					_unit setVariable ["bcombat_stop_overwatch", true];
				};
				_state set ["overwatch", _overwatch];
				_state set ["paused", true];
			};
		};

		_unit suppressFor 0;
		_unit setVariable ["bcombat_lof_suppress_until", nil];
		_unit setVariable ["bcombat_lof_suppress_target", nil];
		_unit doFire _enemy;
	} else {
		private _suppressed = false;
		private _peekTarget = _unit getVariable ["bcombat_peek_stance", ""];
		private _risingToPeek = _peekTarget != "" && { ([_unit] call bcombat_fnc_stance_get) != _peekTarget };
		if (
			!_risingToPeek
			&& { bcombat_allow_suppressive_fire }
			&& { _mode == 1 }
			&& { currentWeapon _unit == primaryWeapon _unit }
			&& { _unit ammo (currentWeapon _unit) > 10 }
			&& { _dist < (bcombat_suppressive_fire_distance select 1) }
			&& { _dist > (bcombat_suppressive_fire_distance select 0) }
		) then {
			private _duration = bcombat_suppressive_fire_duration select _mgun;
			_suppressed = [_unit, _enemy, _duration] call bcombat_fnc_suppress;
		};
		if (_suppressed) then {
			_state set ["lofBlocked", false];
			_state set ["lofBlockedSince", -1];
			_state set ["lofClearSince", -1];
			[_unit] call bcombat_fnc_lof_inhibit_clear;
			_state set ["suppressActiveUntil", _unit getVariable ["bcombat_lof_suppress_until", 0]];
			_state set ["suppressEndpointASL", (_unit getVariable ["bcombat_lof_suppress_target", [objNull, []]]) select 1];
		} else {
			_state set ["suppressActiveUntil", 0];
			_state set ["suppressEndpointASL", []];
			([_unit, _enemy] call bcombat_fnc_get_target_knowledge) params ["_known", "_age", "", "_posASL"];
			if (_known && { _age >= 0 } && { _age < bcombat_target_memory_seconds } && { _posASL isNotEqualTo [0, 0, 0] }) then {
				_unit doWatch (ASLToAGL _posASL);
			};
		};
	};
};

bcombat_fnc_task_fire_refresh = {
	params ["_unit", "_curTask", "_priority", "_newEnemy", "_newMode"];

	_curTask set [2, _priority max (_curTask select 2)];
	_curTask set [3, [_newEnemy, _newMode]];

	private _state = _unit getVariable "bcombat_fire_state";
	if (isNil "_state") exitWith {};

	private _curEnemy = _state get "enemy";
	private _curMode = _state get "mode";
	private _engaged = _state get "engaged";

	_state set ["mode", _curMode max _newMode];
	_state set ["engageUntil", (_state get "engageUntil") max (time + 2)];
	_state set ["nextLofCheck", 0];
	_state set ["lofClearSince", -1];

	if (_newEnemy != _curEnemy) then {
		if (_state getOrDefault ["sidestepActive", false]) then {
			[_unit, _state] call bcombat_fnc_task_fire_sidestep_cancel;
		};
		_state set ["sidestepAttempted", false];
		_state set ["suppressActiveUntil", 0];
		_state set ["suppressEndpointASL", []];
		_state set ["enemy", _newEnemy];
		_state set ["enemyDistance", _unit distance _newEnemy];
		_state set ["nextPeekProbe", 0];
	};

	if (_engaged) then {
		[_unit, _state, true] call bcombat_fnc_task_fire_update_peek;
		[_unit, _state] call bcombat_fnc_task_fire_engage;
	};
};

bcombat_fnc_task_fire_cleanup = {
	params ["_unit"];

	private _state = _unit getVariable "bcombat_fire_state";
	private _wasFireStopped = _unit getVariable ["bcombat_fire_stopped", false];

	_unit setVariable ["bcombat_fire_state", nil];
	_unit setVariable ["bcombat_fire_stopped", nil];
	_unit setVariable ["bcombat_lof_sidestep_active", nil];

	[_unit] call bcombat_fnc_lof_suppress_stop;
	if ((_unit getVariable ["bcombat_lof_suppress_until", 0]) > time && { local _unit } && { alive _unit }) then {
		_unit suppressFor 0;
	};
	_unit setVariable ["bcombat_lof_suppress_until", nil];
	_unit setVariable ["bcombat_lof_suppress_target", nil];
	[_unit] call bcombat_fnc_lof_inhibit_clear;

	[_unit] call bcombat_fnc_peek_clear;

	if (_wasFireStopped) then {
		_unit setVariable ["bcombat_stop_overwatch", nil];
		[_unit, "bcombat_stop_ai_state"] call bcombat_fnc_restore_ai_state;
	};

	[_unit, "bcombat_task_ai_state"] call bcombat_fnc_restore_ai_state;

	if (
		!isNil "_state"
		&& { _state getOrDefault ["sidestepUsedMove", false] }
		&& { _state getOrDefault ["wasInFormation", false] }
		&& { [_unit] call bcombat_fnc_is_ai_unit }
		&& { [_unit] call bcombat_fnc_can_reposition }
		&& { currentCommand _unit != "STOP" }
	) then {
		private _destAGL = _state getOrDefault ["sidestepLastPos", []];
		if (_destAGL isEqualTo [] || { [_unit, _destAGL] call bcombat_fnc_task_cover_order_intact }) then {
			private _anchor = _state getOrDefault ["sidestepAnchor", objNull];
			if (!isNull _anchor && { alive _anchor } && { group _anchor == group _unit } && { _anchor != _unit }) then {
				_unit doFollow _anchor;
			};
		};
	};
};

bcombat_fnc_task_rejoin = {
	params ["_unit"];

	private _handoff = _unit getVariable ["bcombat_cover_handoff", []];
	if (_handoff isEqualTo []) exitWith {};
	_handoff params ["_anchor", "_destination", "_priorMove", ["_holdUntil", -1], ["_maxHold", -1]];

	if (!local _unit || { !alive _unit }) exitWith {
		_unit setVariable ["bcombat_cover_handoff", nil];
		[_unit] call bcombat_fnc_cover_blacklist_release;
	};

	// If the recorded formation leader died or changed groups mid-cover, fall back to a surviving squadmate
	// (or _unit itself), even before Arma finishes promoting group leadership after a death report.
	if (!isNull _anchor && { !alive _anchor || { group _anchor != group _unit } }) then {
		private _fl = formationLeader _unit;
		if (!isNull _fl && { alive _fl } && { _fl != _unit } && { group _fl == group _unit }) then {
			_anchor = _fl;
		} else {
			private _ldr = leader _unit;
			if (!isNull _ldr && { alive _ldr } && { _ldr != _unit } && { group _ldr == group _unit }) then {
				_anchor = _ldr;
			} else {
				private _aliveMates = (units group _unit) select { alive _x && { _x != _unit } };
				_anchor = if (_aliveMates isNotEqualTo []) then { _aliveMates select 0 } else { _unit };
			};
		};
	};

	private _hasAnchor = !isNull _anchor && { alive _anchor } && { group _anchor == group _unit };
	private _cohesionLimit = bcombat_tightened_formation_max_distance min 25;
	private _withinAnchor = !_hasAnchor || { _unit distance2D _anchor <= _cohesionLimit };
	private _canHold = _holdUntil >= 0
		&& { currentCommand _unit == "STOP" }
		&& { time < _maxHold }
		&& { !([_unit] call bcombat_fnc_is_player_led) || { bcombat_allow_player_group_cover } }
		&& { _hasAnchor || { _priorMove isNotEqualTo [] } }
		&& { _withinAnchor }
		&& { [_unit] call bcombat_fnc_is_ai_unit }
		&& { [_unit] call bcombat_fnc_can_reposition }
		&& { [_unit, _destination] call bcombat_fnc_task_cover_order_intact }
		&& { time < _holdUntil || { (_unit getVariable ["bcombat_suppression_level", 0]) > 25 } };
	if (_canHold) exitWith {};

	// Retain bcombat_cover_handoff while we still own STOP but cannot issue a rejoin yet
	// (e.g., dead-leader radio promotion delay, temporary PATH/MOVE/speed lock, unconscious/revive,
	// captive/fleeing, Zeus takeover, vehicle mount, or bcombat_enable = false).
	// maintenance_tick -> task_rejoin will release STOP cleanly once the unit becomes eligible again.
	if (
		currentCommand _unit == "STOP"
		&& {
			!([_unit] call bcombat_fnc_is_ai_unit)
			|| { !([_unit] call bcombat_fnc_can_reposition) }
			|| { !isNull (leader _unit) && { !alive (leader _unit) } }
		}
	) exitWith {};

	if (
		(_holdUntil < 0 || { currentCommand _unit == "STOP" })
		&& { [_unit] call bcombat_fnc_is_ai_unit }
		&& { [_unit] call bcombat_fnc_can_reposition }
		&& { [_unit, _destination] call bcombat_fnc_task_cover_order_intact }
	) then {
		if (_hasAnchor) then {
			_unit doFollow _anchor;
		} else {
			if (_priorMove isNotEqualTo []) then {
				_unit doMove _priorMove;
			} else {
				if (currentCommand _unit == "STOP") then {
					private _rejoinTarget = if (_unit == leader _unit) then {
						_unit
					} else {
						private _fl = formationLeader _unit;
						private _ldr = leader _unit;
						if (!isNull _fl && { alive _fl } && { _fl != _unit }) then {
							_fl
						} else {
							if (!isNull _ldr && { alive _ldr } && { _ldr != _unit }) then {
								_ldr
							} else {
								private _aliveMates = (units group _unit) select { alive _x && { _x != _unit } };
								if (_aliveMates isNotEqualTo []) then { _aliveMates select 0 } else { _unit }
							}
						}
					};
					_unit doFollow _rejoinTarget;
				};
			};
		};
	};
	_unit setVariable ["bcombat_cover_handoff", nil];
	[_unit] call bcombat_fnc_cover_blacklist_release;
};

bcombat_fnc_task_cover_order_intact = {
	params ["_unit", "_destination"];

	if ([_unit] call bcombat_fnc_is_command_busy) exitWith { false };
	!(currentCommand _unit in ["MOVE", "ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"]) || {
		(expectedDestination _unit) params [["_planned", []], ["_mode", ""]];
		_mode == "DoNotPlan" || { _planned isNotEqualTo [] && { _planned distance2D _destination <= 2 } }
	}
};

bcombat_fnc_task_move_to_cover_cleanup = {
	params ["_unit", ["_task", []], ["_preempted", false]];

	private _moving = (_unit getVariable ["bcombat_cover_pos", []]) isNotEqualTo [];
	private _issuedMove = _unit getVariable ["bcombat_cover_move", []];
	_unit setVariable ["bcombat_cover_pos", nil];
	_unit setVariable ["bcombat_cover_move", nil];
	if (_preempted) then {
		[_unit] call bcombat_fnc_cover_blacklist_release;
	};
	if (
		_issuedMove isNotEqualTo []
		&& { [_unit] call bcombat_fnc_is_ai_unit }
		&& { [_unit] call bcombat_fnc_can_reposition }
		&& { currentCommand _unit == "MOVE" }
		&& { [_unit, _issuedMove] call bcombat_fnc_task_cover_order_intact }
	) then {
		doStop _unit;
		_unit setVariable ["bcombat_debug_cover_stop", time];
	};
	[_unit, "bcombat_task_ai_state"] call bcombat_fnc_restore_ai_state;
	if (_moving && { local _unit } && { alive _unit } && { (_unit getVariable ["bcombat_stance", ""]) == "Up" }) then {
		_unit setUnitPosWeak "AUTO";
		_unit setVariable ["bcombat_stance", nil];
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

	private _state = _unit getVariable "bcombat_fire_state";

	private _canReposition = [_unit] call bcombat_fnc_can_reposition;
	if (_canReposition) then {
		[_unit, "bcombat_task_ai_state", ["AUTOTARGET"]] call bcombat_fnc_save_ai_state;
	};

	_enemy = _state get "enemy";
	_mode = _state get "mode";

	// Keep currently assigned target, if hostile, unprotected, visible, and LOF-safe (or fallback if _enemy is also blocked)
	private _atarget = assignedTarget _unit;
	if (
		!(isNull _atarget)
		&& { _unit != _atarget }
		&& { _atarget != _enemy }
		&& { alive _atarget }
		&& { _mode == 1 }
		&& { [_unit, _atarget] call bcombat_fnc_is_enemy }
		&& { !([_unit, _atarget] call bcombat_fnc_lof_is_protected) }
		&& { isNull (objectParent _atarget) || { !([_unit, objectParent _atarget] call bcombat_fnc_lof_is_protected) } }
	) then {
		if (
			[_unit, _atarget] call bcombat_fnc_is_visible
			&& {
				([_unit, _atarget, false, _atarget] call bcombat_fnc_is_lof_clear)
				|| { !([_unit, _enemy, false, _enemy] call bcombat_fnc_is_lof_clear) }
			}
		) then {
			_enemy = _atarget;
			_state set ["enemy", _atarget];
			_state set ["enemyDistance", _unit distance _atarget];
		};
	};

	if (bcombat_debug_enable && { 6 in bcombat_debug_levels }) then {
		private _dist = _unit distance _enemy;
		private _visible = [_unit, _enemy] call bcombat_fnc_is_visible;
		private _msg = format ["bcombat_fnc_task_fire() - BEGIN, unit=%1, enemy=%2, distance=%3, mode=%4, vis=%5, firetime=%6", _unit, _enemy, _dist, _mode, _visible, _unit getVariable ["bcombat_fire_time", 0]];
		[_msg, 6] call bcombat_fnc_debug;
	};

	if (
		[_unit] call bcombat_fnc_is_ai_unit
		&& { !(isNull (_state get "enemy")) }
	) then {
		[_unit, _state, true] call bcombat_fnc_task_fire_update_peek;
		[_unit, _state] call bcombat_fnc_task_fire_engage;
		_state set ["engaged", true];
		_state set ["nextLofCheck", time + 0.2];

		private _stopCheckDelay = time + 0.25;
		private _nextContactCheck = time + 1;
		private _lastContact = time;
		private _contactEnemy = _state get "enemy";
		waitUntil {
			sleep 0.1;
			if !([_unit] call bcombat_fnc_is_ai_unit) exitWith { true };
			if !([_unit] call bcombat_fnc_may_open_fire) exitWith { true };
			if (_canReposition && { !([_unit] call bcombat_fnc_can_reposition) }) exitWith { true };

			private _curEnemy = _state get "enemy";
			if (isNull _curEnemy || { !alive _curEnemy }) exitWith { true };

			if (_state getOrDefault ["sidestepActive", false]) then {
				[_unit, _state] call bcombat_fnc_task_fire_step_sidestep;
			};

			if !(_state getOrDefault ["sidestepActive", false]) then {
				[_unit, _state, false] call bcombat_fnc_task_fire_update_peek;
				private _peekStance = _unit getVariable ["bcombat_peek_stance", ""];
				if (_peekStance != "" && { !(_state getOrDefault ["visible", false]) } && { ([_unit] call bcombat_fnc_stance_get) == _peekStance }) then {
					_nextContactCheck = time;
				};

				if (_curEnemy != _contactEnemy) then {
					_contactEnemy = _curEnemy;
					_lastContact = time;
				};
				if (time >= _nextContactCheck) then {
					_nextContactCheck = time + 1;
					private _view = [_unit, _curEnemy] call bcombat_fnc_visibility;
					if (_view > bcombat_visibility_threshold) then {
						_lastContact = time;
						if !(_state getOrDefault ["visible", false]) then {
							[_unit, _state, _view] call bcombat_fnc_task_fire_engage;
						};
					} else {
						// One suppression / watch-pin decision when a direct engagement loses sight.
						if (_state getOrDefault ["visible", false]) then {
							_state set ["visible", false];
							[_unit, _state, _view] call bcombat_fnc_task_fire_engage;
						};
					};
				};

				// T7: Continuous 0.2s friendly LOF corridor monitor (independent of visibility transitions).
				if (time >= (_state getOrDefault ["nextLofCheck", 0])) then {
					_state set ["nextLofCheck", time + 0.2];
					private _visNow = _state getOrDefault ["visible", false];
					private _supUntil = _state getOrDefault ["suppressActiveUntil", 0];
					private _supActive = !_visNow && { time < _supUntil };
					private _wasBlocked = _state getOrDefault ["lofBlocked", false];

					if (_visNow) then {
						private _wantAll = bcombat_allow_lof_sidestep && { !(_state getOrDefault ["sidestepAttempted", false]) };
						([_unit, _curEnemy, false, _curEnemy, _wantAll] call bcombat_fnc_lof_eval) params ["_clearNow", "_blockersNow"];
						if (!_clearNow) then {
							_state set ["lofBlocked", true];
							if ((_state getOrDefault ["lofBlockedSince", -1]) < 0) then {
								_state set ["lofBlockedSince", time];
							};
							_state set ["lofClearSince", -1];
							[_unit] call bcombat_fnc_lof_inhibit_set;
							[_unit] call bcombat_fnc_peek_clear;
							if (_wantAll) then {
								[_unit, _state, _blockersNow] call bcombat_fnc_task_fire_try_sidestep;
							};
						} else {
							if (_wasBlocked) then {
								private _cs = _state getOrDefault ["lofClearSince", -1];
								if (_cs < 0) then {
									_state set ["lofClearSince", time];
								} else {
									if ((time - _cs) >= 0.2) then {
										_state set ["lofBlocked", false];
										_state set ["lofBlockedSince", -1];
										_state set ["lofClearSince", -1];
										[_unit] call bcombat_fnc_lof_inhibit_clear;
										[_unit, _state] call bcombat_fnc_task_fire_engage;
									};
								};
							};
						};
					} else {
						if (_supActive || { _wasBlocked }) then {
							([_unit, _curEnemy, true, false] call bcombat_fnc_lof_resolve_endpoint) params ["_supValid", "_supASL"];
							if (!_supValid) then {
								_state set ["suppressActiveUntil", 0];
								_state set ["suppressEndpointASL", []];
								if (_wasBlocked) then {
									_state set ["lofBlocked", false];
									_state set ["lofBlockedSince", -1];
									_state set ["lofClearSince", -1];
									[_unit] call bcombat_fnc_lof_inhibit_clear;
								};
							} else {
								_state set ["suppressEndpointASL", _supASL];
								private _clearSup = [_unit, _supASL, true, _curEnemy] call bcombat_fnc_is_lof_clear;
								if (_clearSup) then {
									private _atk = getAttackTarget _unit;
									if (!isNull _atk && { _atk != _curEnemy } && { alive _atk }) then {
										([_unit, _atk, true] call bcombat_fnc_lof_resolve_endpoint) params ["_atkValid", "_atkASL"];
										if (_atkValid && { !([_unit, _atkASL, true, _atk] call bcombat_fnc_is_lof_clear) }) then {
											_clearSup = false;
										};
									};
								};
								if (!_clearSup) then {
									_state set ["lofBlocked", true];
									if ((_state getOrDefault ["lofBlockedSince", -1]) < 0) then {
										_state set ["lofBlockedSince", time];
									};
									_state set ["lofClearSince", -1];
									[_unit] call bcombat_fnc_lof_inhibit_set;
								} else {
									if (_wasBlocked) then {
										private _cs = _state getOrDefault ["lofClearSince", -1];
										if (_cs < 0) then {
											_state set ["lofClearSince", time];
										} else {
											if ((time - _cs) >= 0.2) then {
												_state set ["lofBlocked", false];
												_state set ["lofBlockedSince", -1];
												_state set ["lofClearSince", -1];
												[_unit] call bcombat_fnc_lof_inhibit_clear;
												private _rem = (_supUntil - time) max 0;
												if (_rem > 0.1) then {
													_unit suppressFor _rem;
													_unit setVariable ["bcombat_lof_suppress_until", _supUntil];
													_unit setVariable ["bcombat_lof_suppress_target", [_curEnemy, _supASL]];
												};
											};
										};
									};
								};
							};
						};
					};
				};
			};

			if (
				!(_state getOrDefault ["sidestepActive", false])
				&& { _state getOrDefault ["lofBlocked", false] }
				&& { (_state getOrDefault ["lofBlockedSince", -1]) >= 0 }
				&& { (time - (_state get "lofBlockedSince")) >= 4.0 }
			) exitWith { true };

			private _minEnd = _state get "engageUntil";
			private _stopped = _state get "paused";

			if (!_stopped) exitWith {
				!(_state getOrDefault ["sidestepActive", false]) && { time >= _minEnd }
			};

			private _t1 = _state get "pauseUntil";
			private _t2 = _state get "hardEnd";
			private _dt = _state get "contactDelay";
			private _levelUnstop = _state get "releaseLevel";
			private _overwatch = _state get "overwatch";
			private _enemyDist = _state get "enemyDistance";

			if (time >= _t2) exitWith { true };
			if (time < _stopCheckDelay) exitWith { false };

			(_overwatch && { ((leader _unit) distance _unit) > (bcombat_stop_overwatch_max_distance select 1) || { leader _unit == _unit } })
				|| { time - _lastContact > _dt }
				|| { time >= (_t1 max _minEnd) && { time - (_unit getVariable ["bcombat_fire_time", 0]) > _dt } }
				|| { (_enemyDist == 0 || { _enemyDist > 25 }) && { time >= (_t1 max _minEnd) } && { (_unit getVariable ["bcombat_suppression_level", 0]) > _levelUnstop } }
		};
	};

	if (bcombat_debug_enable && { 6 in bcombat_debug_levels } && { alive _unit } && { local _unit }) then {
		private _curEnemy = _state get "enemy";
		private _visAfter = if (isNull _curEnemy) then { false } else { [_unit, _curEnemy] call bcombat_fnc_is_visible };
		private _msg = format ["bcombat_fnc_task_fire() - END, unit=%1, enemy=%2, distance=%3, mode=%4, vis=%5, firetime=%6", _unit, _curEnemy, _unit distance _curEnemy, _state get "mode", _visAfter, _unit getVariable ["bcombat_fire_time", 0]];
		[_msg, 6] call bcombat_fnc_debug;
	};

	[_unit, _thisScript] call bcombat_fnc_task_self_clear;
};

bcombat_fnc_task_move_to_cover = {
	params ["_unit", "_task", "_priority", "_args"];
	_args params [["_cover", []], ["_threat", objNull]];

	private _pos = _cover param [0, []];
	if (
		_pos isEqualTo []
		|| { !([_unit] call bcombat_fnc_is_ai_unit) }
		|| { !([_unit, _pos] call bcombat_fnc_can_move_to_cover) }
	) exitWith {
		[_unit] call bcombat_fnc_cover_blacklist_release;
		[_unit, _thisScript] call bcombat_fnc_task_self_clear;
	};

	if (bcombat_debug_enable && { 30 in bcombat_debug_levels }) then {
		private _msg = format ["bcombat_fnc_task_move_to_cover() - unit = %1, cover = %2", _unit, _cover];
		[_msg, 30] call bcombat_fnc_debug;
	};

	sleep (random 0.1);

	if (
		!([_unit] call bcombat_fnc_is_ai_unit)
		|| { !([_unit, _pos] call bcombat_fnc_can_move_to_cover) }
		|| { _unit distance _pos <= 1.2 }
	) exitWith {
		[_unit] call bcombat_fnc_cover_blacklist_release;
		[_unit, _thisScript] call bcombat_fnc_task_self_clear;
	};

	private _coverMeta = _cover param [3, createHashMap];
	private _hasMetaMap = _coverMeta isEqualType createHashMap;
	private _threatASL = if (_hasMetaMap) then { _coverMeta getOrDefault ["threatASL", []] } else { [] };
	private _coverClass = if (_hasMetaMap) then { _coverMeta getOrDefault ["class", "hard"] } else { "hard" };
	private _coverHeight = if (_hasMetaMap) then { _coverMeta getOrDefault ["height", "full"] } else { "full" };

	private _isArrived = {
		private _d = _unit distance _pos;
		if (_threatASL isNotEqualTo []) then {
			_d <= 1.0 || { _d <= 2.2 && { ([_unit, _threatASL, _threat] call bcombat_fnc_unit_in_cover) select 0 } }
		} else {
			_d <= 2.0
		}
	};

	[_unit] call bcombat_fnc_stop_clear;
	(_unit getVariable ["bcombat_cover_handoff", [objNull, [], []]]) params ["_anchor", "_previousCover", "_priorMove"];
	if ([_unit] call bcombat_fnc_in_formation) then {
		_anchor = formationLeader _unit;
		_priorMove = [];
	} else {
		if (_previousCover isEqualTo [] && { currentCommand _unit == "MOVE" }) then {
			(expectedDestination _unit) params [["_planned", []], ["_planMode", ""]];
			if (
				!(_planMode in ["", "DoNotPlan", "DoNotPlanFormation"])
				&& { _planned isEqualType [] }
				&& { count _planned >= 2 }
				&& { (_planned select [0, 2]) isNotEqualTo [0, 0] }
			) then {
				_priorMove = _planned;
			};
		};
		// Free subordinates not in FORMATION PLANNED (e.g., executing leader ATTACK or idle in COMBAT)
		// must still capture their squad leader so cover cleanup never strands them in STOP.
		if (isNull _anchor && { _priorMove isEqualTo [] } && { _unit != leader _unit }) then {
			private _fl = formationLeader _unit;
			_anchor = [leader _unit, _fl] select (!isNull _fl && { alive _fl } && { _fl != _unit });
		};
	};
	_unit setVariable ["bcombat_cover_handoff", [_anchor, _pos, _priorMove]];
	private _speedCap = getForcedSpeed _unit;
	[_unit, "bcombat_task_ai_state", ["TARGET", "AUTOTARGET"], _speedCap < 0, 20] call bcombat_fnc_save_ai_state;
	_unit doWatch objNull;
	private _travelUntil = time + ([10, 20 + random 10] select ((_cover select 2) == 1));
	_unit setVariable ["bcombat_cover_move", _pos];
	private _travelStarted = currentCommand _unit != "STOP";
	private _moveObserved = false;
	_unit setVariable ["bcombat_debug_cover_stop", nil];
	_unit doMove _pos;
	if (_speedCap < 0 && { getForcedSpeed _unit == _speedCap }) then { _unit forceSpeed 20; };
	waitUntil {
		sleep 0.1;
		if (currentCommand _unit == "MOVE") then {
			_travelStarted = true;
			_moveObserved = true;
		};
		!([_unit] call bcombat_fnc_is_ai_unit)
			|| { !([_unit, _pos] call bcombat_fnc_can_move_to_cover) }
			|| { !([_unit, _pos] call bcombat_fnc_task_cover_order_intact) }
			|| { _travelStarted && { currentCommand _unit == "STOP" } }
			|| { _moveObserved && { currentCommand _unit == "" } }
			|| { time >= _travelUntil }
			|| { call _isArrived }
	};

	if (
		(_travelStarted && { currentCommand _unit == "STOP" })
		|| { _moveObserved && { currentCommand _unit == "" } && { !(call _isArrived) } }
	) exitWith {
		_unit setVariable ["bcombat_cover_handoff", nil];
		[_unit] call bcombat_fnc_cover_blacklist_release;
		[_unit, _thisScript] call bcombat_fnc_task_self_clear;
	};
	private _ownsMove = [_unit, _pos] call bcombat_fnc_task_cover_order_intact;
	private _canFinish = [_unit] call bcombat_fnc_is_ai_unit && { [_unit, _pos] call bcombat_fnc_can_move_to_cover };
	private _reached = call _isArrived;
	if (!_ownsMove && { _reached } && { ((expectedDestination _unit) param [1, ""]) == "FORMATION PLANNED" }) then {
		_ownsMove = true;
	};
	private _arrived = _ownsMove && { _canFinish } && { _reached };
	private _shouldHold = _arrived && { !isNull _anchor || { _priorMove isNotEqualTo [] } };
	if (!_arrived) then {
		[_unit] call bcombat_fnc_cover_blacklist_release;
	};
	if (
		_ownsMove && { [_unit] call bcombat_fnc_is_ai_unit }
		&& { [_unit] call bcombat_fnc_can_reposition }
		&& { _shouldHold || { !_canFinish } }
	) then {
		doStop _unit;
		if (!_arrived) then { _unit setVariable ["bcombat_debug_cover_stop", time]; };
	};
	[_unit] call bcombat_fnc_task_move_to_cover_cleanup;
	if (_arrived) then {
		_unit setVariable ["bcombat_cover_meta", [getPosASL _unit, _cover param [1, objNull], _coverClass, _coverHeight, _threatASL, time]];
		if ([_unit] call bcombat_fnc_suppression_is_active) then {
			_unit setVariable ["bcombat_suppression_stance_wait", 0];
			[_unit, 0] call bcombat_fnc_suppression_step;
		};
	};
	if (_ownsMove && { _canFinish } && { _arrived || { time >= _travelUntil } }) then {
		if (isNull _threat || { !alive _threat }) then { _threat = _unit findNearestEnemy _unit; };
		if (!isNull _threat) then {
			private _perceivedPos = _unit getHideFrom _threat;
			if (_perceivedPos isNotEqualTo [0, 0, 0]) then { _unit doWatch _perceivedPos; };
		};
		if (_shouldHold) then {
			private _handoff = _unit getVariable "bcombat_cover_handoff";
			_handoff set [3, time + 3 + random 3];
			_handoff set [4, time + 12];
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

	// Only mobile throwers need a scripted pause.
	if ([_unit] call bcombat_fnc_can_reposition) then {
		[_unit, "bcombat_task_ai_state", ["TARGET", "AUTOTARGET", "FSM"], true, 0] call bcombat_fnc_save_ai_state;
		_unit forceSpeed 0;
	};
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

		if (
			_ready
			&& { [_unit] call bcombat_fnc_is_ai_unit }
			&& { !isNull _enemy }
			&& { _type != "frag" || { [_unit] call bcombat_fnc_may_open_fire } }
		) then {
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
