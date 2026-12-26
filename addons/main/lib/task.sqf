// Initiative actions sit below every reactive trigger, so any of them preempts or refreshes one.
bcombat_task_prio_initiative = 0;
bcombat_task_prio_fire_normal = 1;
bcombat_task_prio_watch_six = 2;
bcombat_task_prio_return_fire = 10;
bcombat_task_prio_hit_return_fire = 11;
bcombat_task_prio_cover = 100;
bcombat_task_prio_throw = 100;

// Side systems outside the registry ask the owner (bcombat_fnc_owner_may_act) at these priorities. Background
// activities yield to every task. Reactions that run alongside an initiative action, ending it first, yield only
// to reactive tasks: priorities are whole numbers, so one above initiative is has_reactive_task's threshold.
bcombat_owner_prio_background = bcombat_task_prio_initiative;
bcombat_owner_prio_reaction = bcombat_task_prio_initiative + 1;

// The cover hold's threat-driven end (bcombat_fnc_cover_exit_reason).
// Quiet window of a hold recorded without one, in seconds.
bcombat_cover_quiet_default = 5;
// Longest hold for a soldier returning to its formation leader, and for one returning to a prior move order (a
// leader's STOP halts its whole squad).
bcombat_cover_hold_max_anchor = 30;
bcombat_cover_hold_max_prior = 15;
bcombat_cover_reassessment_window = 10;
// The first look at an expired hold comes one maintenance interval after the last visit, plus the length of the sweep in
// between. That took 0.4 s as a rule and 1.5 s at the most over 48 soldiers at 30 frames a second (VR, December 2026).
// The extra time ends with the window above all the same, so this lends nobody more of it.
bcombat_cover_reassessment_sweep = 1.5;
// The threat counts as lost after this many seconds without a sighting or being endangered by it.
bcombat_cover_threat_lost_age = 10;
// A groupmate within this range who fired this recently, and knows the threat, covers the soldier's exit.
bcombat_cover_covering_range = 100;
bcombat_cover_covering_window = 3;
// Longest wait for covering fire before an exposed rejoin.
bcombat_cover_wait_for_cover = 4;

// Fire pauses for a soldier on the move (bcombat_fnc_fire_pause_kind). A target closer than this stops
// a rifleman in the open for one burst: the pause and its hard end, in seconds. After a burst it fires on the move
// for at least the gap, so a close fight does not chain bursts into a standing halt.
bcombat_fire_pause_close = 50;
bcombat_fire_pause_short = 1.5;
bcombat_fire_pause_short_end = 2.5;
bcombat_fire_pause_short_gap = 6;

bcombat_fnc_has_task = {
	params ["_unit"];

	if (isNull _unit) exitWith { false };

	private _task = _unit getVariable "bcombat_task";
	if (isNil "_task" || { !(_task isEqualType []) } || { count _task < 2 }) exitWith { false };

	private _handle = _task select 0;
	_handle isEqualType scriptNull && { !scriptDone _handle }
};

// True when the unit runs a task above initiative priority. Reactions gate on this, not on has_task, so an
// initiative action never blocks one: a reaction that starts a task preempts it through task_set, and one
// that issues its own commands first calls bcombat_fnc_task_yield_initiative.
bcombat_fnc_has_reactive_task = {
	params ["_unit"];

	[_unit] call bcombat_fnc_has_task
		&& { ((_unit getVariable ["bcombat_task", []]) param [2, bcombat_task_prio_initiative]) > bcombat_task_prio_initiative }
};

// True when the unit's running task is a fire task on _enemy.
bcombat_fnc_task_fires_at = {
	params ["_unit", "_enemy"];

	([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire"
		&& { ((_unit getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["enemy", objNull]) == _enemy }
};

// Ends a running initiative task so that a reaction issuing its own commands owns the unit alone.
bcombat_fnc_task_yield_initiative = {
	params ["_unit"];

	if ([_unit] call bcombat_fnc_has_task && { !([_unit] call bcombat_fnc_has_reactive_task) }) then {
		[_unit] call bcombat_fnc_task_clear;
	};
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

bcombat_fnc_task_self_clear = {
	if (canSuspend) exitWith { [bcombat_fnc_task_self_clear, _this] call CBA_fnc_directCall };
	params ["_unit", "_scriptHandle", ["_runCleanup", true], ["_rejoin", true]];

	if (isNull _unit || { isNil "_scriptHandle" }) exitWith {};

	private _task = _unit getVariable "bcombat_task";
	if (isNil "_task" || { !(_task isEqualType []) } || { count _task < 2 }) exitWith {};
	if ((_task select 0) isNotEqualTo _scriptHandle) exitWith {};

	_unit setVariable ["bcombat_task", nil];
	// The initiative layer measures lulls from the end of the last task.
	_unit setVariable ["bcombat_task_end_time", time];

	if (_runCleanup) then {
		private _entry = bcombat_task_registry get (_task select 1);
		if (!isNil "_entry" && { _entry isEqualType [] } && { count _entry >= 2 }) then {
			[_unit, _task, false] call (_entry select 1);
		};
	};
	if (bcombat_action_record > 0) then { [_unit, _task select 1] call bcombat_fnc_action_backstop; };
	if (_rejoin) then { [_unit] call bcombat_fnc_task_rejoin; };
};

bcombat_fnc_task_clear = {
	if (canSuspend) exitWith { [bcombat_fnc_task_clear, _this] call CBA_fnc_directCall };
	params ["_unit", ["_callerScript", scriptNull], ["_handoff", false], ["_reason", "interrupted"]];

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
		_unit setVariable ["bcombat_task_end_time", time];
		_task params ["_handle", "_taskId"];
		private _isSelf = !isNull _callerScript && { _handle isEqualTo _callerScript };
		if (_handle isEqualType scriptNull && { !scriptDone _handle } && { !_isSelf }) then {
			terminate _handle;
		};

		private _entry = bcombat_task_registry get _taskId;
		if (!isNil "_entry" && { _entry isEqualType [] } && { count _entry >= 2 }) then {
			[_unit, _task, true, _reason] call (_entry select 1);
		} else {
			[_unit, "bcombat_task_ai_state"] call bcombat_fnc_restore_ai_state;
		};
		if (bcombat_action_record > 0) then { [_unit, _taskId] call bcombat_fnc_action_backstop; };
	};

	[_unit] call bcombat_fnc_stop_clear;
	if (!_handoff) then {
		[_unit] call bcombat_fnc_task_rejoin;
	};
};

// Called unscheduled by the cover decision for an intact voluntary walk.
// The running script reads the promoted arguments when it wakes. Keep its
// existing travel controls and deadline. There is no second launch.
bcombat_fnc_task_adopt_cover = {
	params ["_unit", "_trigger", "_enemy", "_point"];
	private _task = _unit getVariable "bcombat_task";
	private _args = _task select 3;
	_task set [2, bcombat_task_prio_cover];
	_args set [1, _enemy];
	_args set [2, _trigger];
	((_args select 0) select 3) set ["threatASL", _point];
	[_unit, _trigger] call bcombat_fnc_cover_adopt;
	if (bcombat_action_record > 0) then { [_unit, "taken over", _trigger] call bcombat_fnc_action_leg; };
	// Continue can win before the voluntary walk has issued anything.
	private _pending = _args select 7;
	if (_pending isEqualTo []) then {
		_unit setVariable ["bcombat_move_to_cover_checktime", time + 10];
	} else {
		_pending set [0, time + 10];
	};
};

// Cleanup may stop only our own walk. Turn that STOP into a bounded hold at
// the current spot instead of sending the soldier back to the open slot.
bcombat_fnc_task_hold_here = {
	params ["_unit", "_trigger", "_enemy"];
	[_unit, scriptNull, true, "stay here"] call bcombat_fnc_task_clear;
	if !([_unit] call bcombat_fnc_cover_owns_stop) exitWith {
		[_unit, "move"] call bcombat_fnc_owner_release;
	};
	[_unit, _trigger] call bcombat_fnc_cover_adopt;
	([_unit] call bcombat_fnc_cover_hold) set [1, getPosATL _unit];
	private _quiet = [_unit] call bcombat_fnc_cover_quiet_window;
	[_unit, time + _quiet, time + bcombat_cover_hold_max_anchor, _quiet, _enemy] call bcombat_fnc_cover_hold_begin;
	[_unit, "cover", "holding", "doStop", "stayed at current cover"] call bcombat_fnc_owner_log;
};

bcombat_fnc_task_set = {
	if (canSuspend) exitWith { [bcombat_fnc_task_set, _this] call CBA_fnc_directCall };
	params ["_unit", "_task", "_priority", ["_args", []], ["_stayOrder", []]];

	private _entry = bcombat_task_registry get _task;
	if (isNil "_entry" || { !(_entry isEqualType []) } || { count _entry < 2 }) exitWith {
		if (bcombat_debug_enable && { 6 in bcombat_debug_levels }) then {
			private _msg = format ["bcombat_fnc_task_set() - UNKNOWN TASK, unit=%1, task=%2", _unit, _task];
			[_msg, 6] call bcombat_fnc_debug;
		};
		false
	};

	if !([_unit] call bcombat_fnc_is_ai_unit) exitWith { false };

	// A pending smoke event still owns its override even after preemption.
	if (_task == "bcombat_fnc_task_throw" && {
		private _pending = _unit getVariable ["bcombat_throw_override", []];
		(_pending param [0,""]) == "smoke" || {
			(_args param [1,"frag"]) == "smoke" && { count (_args param [3, []]) < 6 || { _pending isNotEqualTo [] } }
		}
	}) exitWith { false };
	private _isFragThrow = _task == "bcombat_fnc_task_throw" && { (_args param [1, "frag"]) == "frag" };
	if ((_task == "bcombat_fnc_task_fire" || _isFragThrow) && { !([_unit] call bcombat_fnc_may_open_fire) }) exitWith { false };
	// Task admission and the first scheduled command can be several frames apart.
	if (_task == "bcombat_fnc_task_peek" && { [_unit, _args param [1, objNull]] call bcombat_fnc_is_target_ignored }) exitWith { false };
	if (_task in ["bcombat_fnc_task_fire", "bcombat_fnc_task_throw"] && { [_unit, _args param [0, objNull]] call bcombat_fnc_is_target_ignored }) exitWith { false };

	// Only a Stay brings the decision's order snapshot. It must still stand after preemption.
	private _here = _task == "bcombat_fnc_task_move_to_cover" && { _stayOrder isNotEqualTo [] };
	private _haltHere = _here && { (_args param [2, ""]) == "halt" };
	if (_here && { !([_unit, _stayOrder, _haltHere] call bcombat_fnc_cover_stay_free) }) exitWith { false };
	if (_task == "bcombat_fnc_task_move_to_cover" && {
		private _pos = (_args param [0, []]) param [0, []];
		_pos isEqualTo [] || { !local group _unit } || { !([_unit, _pos] call bcombat_fnc_can_move_to_cover) }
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
		// A repeat of the voluntary offer cannot promote observation to fire.
		if (_priority <= bcombat_task_prio_initiative && { "opening" in (_unit getVariable "bcombat_fire_state") }) exitWith { false };
		[_unit, _curTask, _priority, _newEnemy, _newMode] call bcombat_fnc_task_fire_refresh;
		if (bcombat_debug_enable && { 6 in bcombat_debug_levels }) then {
			private _msg = format ["bcombat_fnc_task_set() - REFRESH, unit=%1, task=%2, priority=%3, args=%4", _unit, _task, _priority, _args];
			[_msg, 6] call bcombat_fnc_debug;
		};
		true
	};

	if !([_unit, _priority] call bcombat_fnc_owner_may_act) exitWith {
		[{ format ["bcombat_fnc_task_set() - BLOCKED, unit=%1, task=%2, priority=%3", _unit, _task, _priority] }, 6] call bcombat_fnc_debug;
		false
	};

	if (!isNil "_curTask") then {
		[_unit, scriptNull, true, format ["preempted by %1", _task select [17, 40]]] call bcombat_fnc_task_clear;
	};
	[_unit, _task] call bcombat_fnc_corner_yield;

	// Retire standalone suppression before spawning a new task; keep blocked LOF holds active until clear.
	if (_task != "bcombat_fnc_task_fire") then {
		// The lock of a squad without a leader stands until its hold ends or the next walk claims him.
		if !([_unit] call bcombat_fnc_cover_locked) then { [_unit, "new task"] call bcombat_fnc_cover_unpause; };
		if (!isNil { _unit getVariable "bcombat_lof_watch" }) then {
			[_unit, false] call bcombat_fnc_lof_watch_stop;
		};
	} else {
		[_unit] call bcombat_fnc_lof_retire_suppress;
	};

	if (_task == "bcombat_fnc_task_fire") then {
		_args params [["_enemy", objNull], ["_mode", 1], ["_opening", [], [[]]]];
		if (!isNull _enemy && { _unit != _enemy }) then {
			[_unit] call bcombat_fnc_order_note;
			private _wasInFormation = [_unit] call bcombat_fnc_in_formation;
			_unit setVariable ["bcombat_fire_state", createHashMapFromArray [
				["enemy", _enemy],
				["mode", _mode],
				// A voluntary look stays voluntary for pause ownership even when promoted before startup.
				["initialPriority", _priority],
				["engageUntil", time + 2],
				["pauseUntil", 0],
				["hardEnd", 0],
				["contactDelay", 0],
				["releaseLevel", 30],
				["overwatch", false],
				["wasInFormation", _wasInFormation],
				["paused", false],
				["engaged", false],
				["directActive", false],
				["enemyDistance", if (_opening isNotEqualTo []) then { _unit distance2D (_opening select 2) } else { _unit distance _enemy }],
				["lofBlocked", _unit getVariable ["bcombat_lof_blocked", false]],
				["lofRejected", false],
				["suppressActiveUntil", 0],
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
			// Even ordinary initiative fire through a clear lane must yield
			// when the order that permitted it changes during a hold.
			if (_priority == bcombat_task_prio_initiative) then {
				private _state = _unit getVariable "bcombat_fire_state";
				// Only an explicit burst proposal grants one burst for this group and focus.
				_state set ["voluntaryBurst", if (_args param [3, false, [false]]) then { [group _unit, _enemy] } else { [] }];
				if (_opening isNotEqualTo [] || { [_unit] call bcombat_fnc_cover_owns_stop }) then {
					_state set ["holdOrder", [[_unit] call bcombat_fnc_order_snapshot, group _unit call bcombat_fnc_group_get_waypoint]];
				};
				if (_opening isNotEqualTo []) then {
					_state set ["opening", _opening];
					// Time of the choice, then of the raise, the pose and the sight of him: bcombat_fnc_opening_log.
					// The decision log is short, so nobody but its readers has it written.
					if (bcombat_action_record > 0) then {
						_state set ["look", [_opening select 0, _opening param [3, ""], time, -1, -1, -1]];
						[_unit, _state] call bcombat_fnc_action_look;
					};
					_state set ["lastIncoming", _unit getVariable ["bcombat_suppression_time", -1e6]];
				};
			};
		};
	};

	if (_task == "bcombat_fnc_task_peek") then {
		_args = +_args;
		_args set [4, [_unit] call bcombat_fnc_order_snapshot];
		// Attach the live hold after copying the task arguments.
		if (count _args > 6) then { (_args select 6) set ["hold", [_unit] call bcombat_fnc_cover_hold]; };
	};

	if (_task == "bcombat_fnc_task_move_to_cover") then {
		if (!_here) then { _args = [_unit, _args] call bcombat_fnc_corner_aim; };
		// Take the launch baseline after preemption cleanup. Slot 3 belongs to halt.
		private _cover = _args select 0;
		private _order = if (_here) then { _stayOrder } else { [_unit] call bcombat_fnc_order_snapshot };
		private _fromStop = [_unit] call bcombat_fnc_cover_owns_stop;
		private _alignment = if (!_fromStop && { (_order select 2) == "MOVE" }) then {
			[_unit, _order select 3] call bcombat_fnc_cover_waypoint_alignment
		} else { [] };
		// Pending [absolute deadline] becomes [] on first issue. Raw, halt and
		// voluntary walks start with -1 and incur no reactive commitment.
		_args = [_cover, _args param [1, objNull], _args param [2, "direct"], _args param [3, -1],
			_order, _fromStop, _alignment, [_args param [4, -1, [0]]]];
		private _duty = if (!_fromStop && { _args select 2 == "incoming fire" }) then {
			[_unit, _alignment param [1, false]] call bcombat_fnc_cover_duty
		} else { [] };
		_args pushBack _duty;
		if (_here) exitWith {};
		private _coverPos = _cover select 0;
		[_unit, _coverPos, _args select 2, _args select 3, _fromStop] call bcombat_fnc_cover_begin;
		private _meta = _cover param [3, createHashMap];
		private _kind = if (_meta isEqualType createHashMap) then {
			trim format [
				"%1 %2 %3 %4",
				_meta getOrDefault ["class", ""], _meta getOrDefault ["height", ""],
				_meta getOrDefault ["intent", ""], _meta getOrDefault ["engage", ""]
			]
		} else { "" };
		[_unit, "cover", "requested", "", trim format ["%1 m %2", round (_unit distance2D _coverPos), _kind]] call bcombat_fnc_owner_log;
		if (!((_args param [2, ""]) in ["contact", "position"])
			&& { !(_meta isEqualType createHashMap && { "sighting" in _meta }) }) then {
			if (_unit distance _coverPos > 4 || { stance _unit == "PRONE" }) then {
				_unit setUnitPosWeak "Up";
				_unit setVariable ["bcombat_stance", "Up"];
			};
			_unit setVariable ["bcombat_suppression_stance_wait", 0];
		};
	};

	// No scheduled gap or travel overrides for a soldier already at the spot.
	if (_here) exitWith {
		_args params ["_cover", "_threat", "_trigger", "", "_order", "", "", "_pending"];
		private _pos = _cover select 0;
		if !([_unit, _order, _haltHere] call bcombat_fnc_cover_stay_free && { [_unit, _pos] call bcombat_fnc_can_move_to_cover }
			&& { [_unit, _priority, "move"] call bcombat_fnc_owner_may_act }) exitWith { false };
		[_unit, _pos, _trigger, _args select 3] call bcombat_fnc_cover_begin;
		([_unit, _args, group _unit call bcombat_fnc_group_get_waypoint] call bcombat_fnc_cover_take_order) params ["_anchor", "_priorMove"];
		[_unit] call bcombat_fnc_cover_end_move;
		if (isNull _anchor && { _priorMove isEqualTo [] }) exitWith {
			[_unit, "cover", "arrived", "none", "nothing to return to"] call bcombat_fnc_owner_log;
			[_unit, "move"] call bcombat_fnc_owner_release;
			false
		};
		if (!_haltHere) then { _unit setVariable ["bcombat_move_to_cover_checktime", _pending select 0]; };
		_unit setVariable ["bcombat_cover_retry", nil];
		[_unit, _pos, "STOP"] call bcombat_fnc_owner_move_order;
		private _point = if (_haltHere) then { (_cover select 3) get "threatASL" } else { [] };
		[_unit, _anchor, _threat, "doStop", _point] call bcombat_fnc_cover_start_hold
	};

	if (_task == "bcombat_fnc_task_throw" && { (_args param [1,"frag"]) == "smoke" }) then {
		[_unit, "requested", "", "", (_args select 3) select 3] call bcombat_fnc_smoke_log;
	};
	private _runCode = _entry select 0;
	private _handle = [_unit, _task, _priority, _args] spawn _runCode;
	_unit setVariable ["bcombat_task", [_handle, _task, _priority, _args]];
	_unit setVariable ["bcombat_cover_retry", nil];

	if (bcombat_debug_enable && { 6 in bcombat_debug_levels }) then {
		private _msg = format ["bcombat_fnc_task_set() - unit=%1, task=%2, priority=%3, args=%4, handle=%5", _unit, _task, _priority, _args, _handle];
		[_msg, 6] call bcombat_fnc_debug;
	};

	true
};

// The current opening may disappear before the script starts. Recheck
// orders even for an ordinary initiative shot taken from a hold. Only
// a fresh posture proposal needs permission to expose more of the body.
bcombat_fnc_held_fire_intact = {
	params ["_unit", "_state"];
	(_state get "holdOrder") params ["_order", "_waypoint"];
	[_unit] call bcombat_fnc_cover_owns_stop
		&& { [_unit, _order] call bcombat_fnc_order_intact }
		&& { currentCommand _unit == (_order select 2) }
		&& { (group _unit call bcombat_fnc_group_get_waypoint) isEqualTo _waypoint }
		&& { !("opening" in _state) || {
			// A look on a squadmate's sighting ends with the part that chose it.
			(bcombat_blind_look && { call bcombat_fnc_blind_allowed } || { ((_state get "opening") param [4, -1]) < 0 })
			&& { (_unit getVariable ["bcombat_suppression_time", -1e6]) == (_state get "lastIncoming") }
				// The lean's own root motion is not a walk, nor is the way up of a blind look (from lying it carries him).
				&& { if (_state call bcombat_fnc_opening_recalls) exitWith {
					[_unit, true] call bcombat_fnc_raise_in_cover_free
						&& { [_unit, _state get "enemy", (_state get "opening") select 4] call bcombat_fnc_may_look_memory }
				}; [_unit, _state get "enemy", ((_state get "opening") param [4, -1]) >= 0
					|| { [_unit getVariable ["bcombat_peek_stance", ""]] call bcombat_fnc_lean_is_pose }] call bcombat_fnc_may_raise_in_cover }
		} }
};

// Is this a look at where an enemy was seen, and nobody in sight yet? Then the enemy it names is only a memory: he is asked nothing.
bcombat_fnc_opening_recalls = { ((_this getOrDefault ["opening", []]) param [5, -1]) >= 0 };

bcombat_fnc_opening_probe = {
	params ["_unit", "_state", "_curPeek"];
	(_state get "opening") params ["_pose", "_base", "_point"];
	private _enemy = _state get "enemy";
	if !([_unit, _state] call bcombat_fnc_held_fire_intact) exitWith { false };
	// The place of a memory stays where it was. Arma's estimate of the same enemy goes its own way.
	if (_state call bcombat_fnc_opening_recalls) exitWith {
		if (_curPeek != "") exitWith {
			([_unit, "VIEW", _enemy] checkVisibility [(getPosASL _unit) vectorAdd [0, 0, (bcombat_stance_heights get _pose) select 1], _point]) > bcombat_visibility_threshold
		};
		if (_state get "engaged" || { ([_unit] call bcombat_fnc_stance_get) != _base }) exitWith { false };
		private _age = time - ((_state get "opening") select 4);
		([_unit, _enemy, [], _point, _base, _age] call bcombat_fnc_cover_rises) params ["_view", "", "_rises"];
		_rises = [_unit, _enemy, _point, _base, _rises] call bcombat_fnc_blind_rises;
		(([_view, _unit getVariable ["bcombat_suppression_level", 0], [_unit] call bcombat_fnc_initiative_disposition, _age, _rises, false, false, (_state get "opening") select 5]
			call bcombat_fnc_opening_choice) select 0) == _pose
	};
	private _raw = _unit targetKnowledge _enemy;
	// A look on a squadmate's sighting is judged by that sighting's time, and by the view of a man who kneels.
	private _sighting = (_state get "opening") param [4, -1];
	if (_sighting >= 0) then { _raw = [_raw, _sighting] call bcombat_fnc_blind_dated; };
	([_unit, [_raw, time] call bcombat_fnc_knowledge_from_raw] call bcombat_fnc_anchor_from_knowledge) params ["_known", "_now"];
	if (!_known || { _now distance2D _point > ([2, bcombat_blind_look_drift] select (_sighting >= 0)) } || { ([_unit, _raw] call bcombat_fnc_opening_age) < 0 }) exitWith { false };
	if (_sighting >= 0) then {
		_now = _now vectorAdd [0, 0, -bcombat_blind_kneel_drop];
		// The squad's place moves with the enemy it sees. He looks where it is now.
		(_state get "opening") set [2, _now];
	};
	if (_curPeek == "") exitWith {
		if (_state get "engaged" || { ([_unit] call bcombat_fnc_stance_get) != _base }) exitWith { false };
		private _height = (bcombat_stance_heights get _base) select 0;
		if (_sighting < 0 && { [_unit, _now, _height, _enemy, bcombat_cover_opening_range] call bcombat_fnc_muzzle_probe_clear }) exitWith { false };
		([_unit, _enemy, _raw, _now, _base] call bcombat_fnc_cover_rises) params ["_view", "_age", "_rises"];
		if (_sighting >= 0) then { _rises = [_unit, _enemy, _now, _base, _rises] call bcombat_fnc_blind_rises; };
		private _level = _unit getVariable ["bcombat_suppression_level", 0];
		private _bold = [_unit] call bcombat_fnc_initiative_disposition;
		(([_view, _level, _bold, _age, _rises, false, [_unit,_enemy] call bcombat_fnc_position_check] call bcombat_fnc_opening_choice) select 0) == _pose
	};
	if ([_pose] call bcombat_fnc_lean_is_pose) exitWith {
		[_unit] call bcombat_fnc_lean_permitted && { [_unit, _pose, _now, _enemy] call bcombat_fnc_lean_opening_intact }
	};
	(bcombat_stance_heights get _pose) params ["_muzzle", "_eye"];
	// A man who only knelt to look need not be able to fire from there, until he has seen the enemy (bcombat_fnc_opening_to_fire).
	(_sighting >= 0 && { _pose == "Middle" } && { !("sawAt" in _state) } || { [_unit, _now, _muzzle, _enemy, bcombat_cover_opening_range] call bcombat_fnc_muzzle_probe_clear })
		&& { ([_unit, "VIEW", _enemy] checkVisibility [(getPosASL _unit) vectorAdd [0,0,_eye], _now]) > bcombat_visibility_threshold }
};

// A predicted opening never grants direct fire. Use the normal physical
// visibility check only after the actual eye reaches the remembered opening.
// A different bearing must get its own response, never redirect this task.
bcombat_fnc_opening_view = {
	params ["_unit", "_enemy", "_state"];
	if !([_unit] call bcombat_fnc_peek_reached) exitWith { 0 };
	// The times of the look are kept for the action records only (bcombat_fnc_task_set). Nothing he does may ask them.
	private _look = _state getOrDefault ["look", []];
	if ("lookRecord" in _state) then { [_unit, _state] call bcombat_fnc_action_look_watch; };
	if (_look isNotEqualTo [] && { _look select 4 < 0 }) then { _look set [4, time]; };
	if (_state call bcombat_fnc_opening_recalls && { !([_unit, _state] call bcombat_fnc_opening_found) }) exitWith { 0 };
	_enemy = _state get "enemy";
	(_state getOrDefault ["opening", []]) params ["", "", ["_point", []], "", ["_sighting", -1]];
	if (_point isEqualTo []) exitWith { 0 };
	if ([_unit, ASLToAGL _point] call bcombat_fnc_relativeDirTo >= 90) exitWith { 0 };
	if (([_unit, "VIEW", _enemy] checkVisibility [eyePos _unit, _point]) <= bcombat_visibility_threshold) exitWith { 0 };
	private _view = [_unit, _enemy] call bcombat_fnc_visibility;
	if (_view <= bcombat_visibility_threshold || { aimPos _enemy distance2D _point > ([2, bcombat_blind_look_drift] select (_sighting >= 0)) }) exitWith { 0 };
	if ("lookRecord" in _state) then { [_state, "line"] call bcombat_fnc_action_look_note; };
	// Once seen he stays his for some seconds, also while the soldier stands up to fire at him.
	if (_sighting >= 0 && { !([_unit, _enemy, "sawAt" in _state] call bcombat_fnc_blind_sighted) }) exitWith { 0 };
	if !("sawAt" in _state) then {
		_state set ["sawAt", time];
		if (_look isNotEqualTo []) then { _look set [5, time]; };
		// He rose for this: time to bring the weapon to bear and fire.
		if (_sighting >= 0) then {
			_state set ["engageUntil", (_state get "engageUntil") max (time + bcombat_blind_fire_seconds)];
			if !([_unit, _state] call bcombat_fnc_opening_to_fire) then { _view = 0; };
		};
	};
	_view
};

// Up, and looking at where an enemy was seen. Whoever he sees himself from there, that man or another, is no memory: from now on it is a
// look at him, dated by his own sight, and goes on by the rules of a look on a report.
bcombat_fnc_opening_found = {
	params ["_unit", "_state"];
	if (!("raisedAt" in _state) || { time < (_state getOrDefault ["seeAt", 0]) }) exitWith { false };
	_state set ["seeAt", time + 0.2];
	private _enemy = [_unit, _state get "raisedAt"] call bcombat_fnc_corner_watch_sees;
	if (isNull _enemy) exitWith { false };
	private _raw = _unit targetKnowledge _enemy;
	_state set ["enemy", _enemy];
	(_state get "opening") params ["_pose", "_base", "", "_trigger"];
	_state set ["opening", [_pose, _base, _raw select 6, _trigger, _raw select 2]];
	_state set ["enemyDistance", _unit distance2D (_raw select 6)];
	if ("lookRecord" in _state) then { (_state get "lookRecord") set ["enemy", _enemy]; };
	true
};

// He knelt to look at a place that a squadmate had reported, and has now seen the enemy himself. Asked once in a look, by its first
// sighting. True: he can fire from there. Else he stands up if that clears his weapon and nothing forbids it, or the look is over and
// he goes down. He never kneels again in the same look, and the next one has the pause of any other.
bcombat_fnc_opening_to_fire = {
	if (canSuspend) exitWith { [bcombat_fnc_opening_to_fire, _this] call CBA_fnc_directCall };
	params ["_unit", "_state"];
	private _enemy = _state get "enemy";
	private _opening = _state getOrDefault ["opening", []];
	_opening params [["_pose", ""], ["_base", ""], ["_point", []]];
	if (_pose != "Middle" || { (_unit getVariable ["bcombat_peek_stance", ""]) != _pose }) exitWith { true };
	private _clear = { [_unit, _point, _this, _enemy, bcombat_cover_opening_range] call bcombat_fnc_muzzle_probe_clear };
	if (((bcombat_stance_heights get _pose) select 0) call _clear) exitWith { true };
	// The kneel is bCombat's own weak one. A stance that a mission has set meanwhile refuses the stand here or in the raise.
	private _up = ([_unit] call bcombat_fnc_cover_peek_stances) select { _x select 0 == "Up" };
	if (_up isNotEqualTo [] && { [_unit, _state] call bcombat_fnc_held_fire_intact } && { (_up select 0 select 1) call _clear }
		&& { ([_unit, "VIEW", _enemy] checkVisibility [(getPosASL _unit) vectorAdd [0, 0, _up select 0 select 2], _point]) > bcombat_visibility_threshold }
		&& { [_unit, _state, _base, "Up"] call bcombat_fnc_task_fire_raise }) exitWith {
		_opening set [0, "Up"];
		_state deleteAt "knelt";
		false
	};
	[_unit] call bcombat_fnc_peek_clear;
	false
};

// One line of the decision log for a voluntary look, once it is over: seconds from the choice to the raise, to the pose and
// to the sight of the enemy, "na" where it never came to that, whether he fired, and why it is over.
bcombat_fnc_opening_log = {
	params ["_unit", "_state"];
	private _look = _state get "look";
	_look params ["_pose", "_trigger", "_chosen"];
	private _why = switch (true) do {
		case (!alive _unit): { "dead" };
		case !("opening" in _state): { "taken over" };
		case ((_unit getVariable ["bcombat_suppression_time", -1e6]) != (_state get "lastIncoming")): { "round close by" };
		case (!(_state call bcombat_fnc_opening_recalls) && { !alive (_state get "enemy") }): { "enemy gone" };
		case (_unit getVariable ["bcombat_lof_blocked", false]): { "friend in the line" };
		case (currentCommand _unit != "STOP" || { !([_unit] call bcombat_fnc_cover_owns_stop) }): { "order" };
		case (time >= (_state get "engageUntil")): { "time" };
		case !([_unit, true] call bcombat_fnc_raise_in_cover_free): { "not free" };
		default { "place" };
	};
	private _after = (_look select [3, 3]) apply { if (_x < 0) then { "na" } else { (_x - _chosen) toFixed 1 } };
	private _fired = (_unit getVariable ["bcombat_fire_time", -1e6]) >= _chosen;
	if ("lookRecord" in _state) then { [_unit, _state, _why] call bcombat_fnc_action_look_end; };
	[_unit, "look", "ended", _pose, format ["%1 raised %2 reached %3 saw %4 fired %5 %6", (time - _chosen) toFixed 1, _after select 0, _after select 1, _after select 2, parseNumber _fired, _why], _trigger] call bcombat_fnc_owner_log;
};

// Active-fire peek controller: rises just enough to fire from behind low cover under moderate suppression
// (<= 60): Down->Middle, Down->Up when crouching would still be blocked, or Middle->Up. Drops back on > 65,
// reload, sight loss, or hold-fire.
bcombat_fnc_task_fire_update_peek = {
	params ["_unit", "_state", ["_forceProbe", false]];
	if (canSuspend && { "holdOrder" in _state }) exitWith { [bcombat_fnc_task_fire_update_peek, _this] call CBA_fnc_directCall };
	// A voluntary shot admitted through a clear lane cannot silently
	// turn into a rise. It needs a new comparison if the lane closes.
	if ("holdOrder" in _state && { !("opening" in _state) }) exitWith {};

	private _curPeek = _unit getVariable ["bcombat_peek_stance", ""];
	private _level = _unit getVariable ["bcombat_suppression_level", 0];
	private _enemy = _state get "enemy";
	private _weapon = currentWeapon _unit;
	private _wState = weaponState _unit;
	private _reloading = _weapon == "" || { (_unit ammo _weapon) <= 0 } || { (_wState param [6, 0]) > 0 };
	private _movingToCover = [_unit] call bcombat_fnc_cover_moving;
	private _woundLocked = (_unit getVariable ["bcombat_suppression_stance_priority", 0]) >= ([11] call bcombat_fnc_suppression_event_priority)
		&& { time < (_unit getVariable ["bcombat_suppression_stance_wait", 0]) };

	if (
		_movingToCover
		|| { _reloading }
		|| { _woundLocked }
		|| { _unit getVariable ["bcombat_lof_blocked", false] }
		|| { _state getOrDefault ["sidestepActive", false] }
		|| { isNull _enemy }
		|| { !alive _enemy && { !(_state call bcombat_fnc_opening_recalls) } }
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

	if ("opening" in _state) exitWith {
		if !([_unit, _state, _curPeek] call bcombat_fnc_opening_probe) exitWith {
			[_unit] call bcombat_fnc_peek_clear;
		};
		if (_curPeek == "") then {
			(_state get "opening") params ["_pose", "_base"];
			// Leave the native gaze and assignment alone until actual sight.
			if ([_unit, _state, _base, _pose] call bcombat_fnc_task_fire_raise) then {
				[_unit, _enemy] call bcombat_fnc_cover_note_look;
				_state set ["raisedAt", time];
				if (_pose == "Middle" && { ((_state get "opening") param [4, -1]) >= 0 }) then { _state set ["knelt", true]; };
				if ("look" in _state) then { (_state get "look") set [3, time]; };
			};
		};
	};

	private _anchor = [_unit, _enemy] call bcombat_fnc_get_threat_anchor;
	_anchor params ["_hasAnchor", "_threatASL"];
	if (!_hasAnchor) exitWith {
		if (_curPeek != "") then { [_unit] call bcombat_fnc_peek_clear; };
	};

	// A normal fire refresh can take over a voluntary look. Keep all
	// hypothetical heights during a hold on the permitted point.
	private _held = [_unit] call bcombat_fnc_cover_owns_stop;
	if (_held && { !(_unit checkAIFeature "COVER")
		|| { !(toUpper unitPos _unit in ["AUTO", toUpper (_unit getVariable ["bcombat_stance", ""])]) } }) exitWith {
		[_unit] call bcombat_fnc_peek_clear;
	};
	// Outside its opening plan a lean is kept only while the hold
	// that allowed it stands and the lean still sees the threat.
	// Any movement duty restores it: the engine would walk him off in the lean.
	if ([_curPeek] call bcombat_fnc_lean_is_pose) exitWith {
		if !([_unit] call bcombat_fnc_lean_permitted
			&& { [_unit, _enemy, true] call bcombat_fnc_may_raise_in_cover }
			&& { [_unit, _curPeek, _threatASL, _enemy] call bcombat_fnc_lean_opening_intact }) then {
			if (currentCommand _unit != "STOP") then { _state set ["leanReplaced", true]; };
			[_unit] call bcombat_fnc_peek_clear;
		};
	};
	if (_curPeek != "") exitWith {
		private _baseStance = _state getOrDefault ["peekBaseStance", "Middle"];
		private _peekEyeZ = (bcombat_stance_heights get _curPeek) select 1;
		private _baseASL = getPosASL _unit;
		private _peekEyeASL = [_baseASL select 0, _baseASL select 1, (_baseASL select 2) + _peekEyeZ];
		private _peekCanSee = ([_unit, "VIEW", _enemy] checkVisibility [_peekEyeASL, if (_held) then { _threatASL } else { aimPos _enemy }]) > bcombat_visibility_threshold;
		private _baseMuzzleZ = (bcombat_stance_heights get _baseStance) select 0;
		private _baseBlocked = !([_unit, _threatASL, _baseMuzzleZ, _enemy, 2.5] call bcombat_fnc_muzzle_probe_clear);
		// A kneel that was taken only to look, before a fight took the look over: he does not stay where he cannot fire.
		private _useless = _state getOrDefault ["knelt", false]
			&& { !([_unit, _threatASL, (bcombat_stance_heights get _curPeek) select 0, _enemy, 2.5] call bcombat_fnc_muzzle_probe_clear) };
		if (!_peekCanSee || { !_baseBlocked } || { _useless }) then {
			_state deleteAt "knelt";
			[_unit] call bcombat_fnc_peek_clear;
		};
	};

	// A lean still being restored (or waiting out a mission animation lock) keeps the body: no new posture yet.
	if ((_unit getVariable ["bcombat_lean", []]) isNotEqualTo []) exitWith {};
	private _stance = [_unit] call bcombat_fnc_stance_get;
	if (_stance == "Up") exitWith {};

	private _curMuzzleZ = (bcombat_stance_heights get _stance) select 0;
	if ([_unit, _threatASL, _curMuzzleZ, _enemy, 2.5] call bcombat_fnc_muzzle_probe_clear) exitWith {};

	private _baseASL = getPosASL _unit;
	private _nextStance = "";
	{
		(bcombat_stance_heights get _x) params ["_nextMuzzleZ", "_nextEyeZ"];
		if (
			[_unit, _threatASL, _nextMuzzleZ, _enemy, 2.5] call bcombat_fnc_muzzle_probe_clear
			&& { ([_unit, "VIEW", _enemy] checkVisibility [_baseASL vectorAdd [0, 0, _nextEyeZ], if (_held) then { _threatASL } else { aimPos _enemy }]) > bcombat_visibility_threshold }
		) exitWith { _nextStance = _x; };
	} forEach ([["Middle", "Up"], ["Up"]] select (_stance == "Middle"));
	// No rise clears. A held kneel may lean round the side of his cover instead, when the comparison a voluntary
	// look uses prefers it. Only at a contact he still tracks (lib/lean.sqf): skip the rays otherwise.
	if (_nextStance == "") exitWith {
		if (!_held || { _stance != "Middle" } || { !([_unit] call bcombat_fnc_lean_permitted) }) exitWith {};
		private _raw = _unit targetKnowledge _enemy;
		private _age = [_unit, _raw] call bcombat_fnc_opening_age;
		if (_age < 0 || { _age > bcombat_lean_sight_age } || { !([_unit, _enemy, false] call bcombat_fnc_may_raise_in_cover) }) exitWith {};
		([_unit, _enemy, _raw, _threatASL, _stance] call bcombat_fnc_cover_rises) params ["_view", "_seenAge", "_options"];
		private _bold = [_unit] call bcombat_fnc_initiative_disposition;
		private _winner = ([_view, _level, _bold, _seenAge, _options] call bcombat_fnc_opening_choice) select 0;
		if ([_winner] call bcombat_fnc_lean_is_pose) then {
			[_unit, _state, _stance, _winner] call bcombat_fnc_task_fire_raise;
		};
	};

	[_unit, _state, _stance, _nextStance] call bcombat_fnc_task_fire_raise;
};

bcombat_fnc_task_fire_raise = {
	params ["_unit", "_state", "_stance", "_nextStance"];
	// A lean keeps the stance and its weak request; the pose itself is the peek (lib/lean.sqf).
	if ([_nextStance] call bcombat_fnc_lean_is_pose) exitWith {
		private _trigger = if ("opening" in _state) then { (_state get "opening") param [3, "initiative"] } else { "fire" };
		if !([_unit, _nextStance, _trigger] call bcombat_fnc_lean_enter) exitWith { false };
		_state set ["peekBaseStance", _stance];
		_unit setVariable ["bcombat_peek_stance", _nextStance];
		true
	};
	// A strong mission order can match our old tag. A rejected weak
	// request owns no stance, even if the nominal posture would work.
	_unit setUnitPosWeak _nextStance;
	if (toUpper unitPos _unit != toUpper _nextStance && { [_unit] call bcombat_fnc_cover_owns_stop }) exitWith {
		// Arma keeps a hidden weak request under a strong order. Withdraw
		// ours now so a later mission AUTO cannot resurrect this peek.
		_unit setUnitPosWeak "AUTO";
		_unit setVariable ["bcombat_stance", nil];
		[{ format ["peek refused unit=%1 wanted=%2 retained=%3", _unit, _nextStance, unitPos _unit] }, 7] call bcombat_fnc_debug;
		false
	};
	_state set ["peekBaseStance", _stance];
	_unit setVariable ["bcombat_peek_stance", _nextStance];
	_unit setVariable ["bcombat_stance", _nextStance];
	[{ format ["peek enter unit=%1 from=%2 to=%3 level=%4", _unit, _stance, _nextStance, _unit getVariable ["bcombat_suppression_level", 0]] }, 7] call bcombat_fnc_debug;
	true
};

// The fire task's pause is a speed limit of its own, too low to walk at. A mission's forceSpeed 0 given meanwhile then
// reads differently and stays (bcombat_fnc_restore_ai_state). Measured to hold a soldier as firmly as 0.
bcombat_fire_pause_speed = 0.01;

// Gives back the speed and TARGET the pause took and leaves his orders and the fire task alone.
bcombat_fnc_task_fire_unpause = {
	params ["_unit", "_state"];
	if !(_state get "paused") exitWith {};
	_unit setVariable ["bcombat_fire_stopped", nil];
	_unit setVariable ["bcombat_stop_overwatch", nil];
	[_unit, "bcombat_stop_ai_state"] call bcombat_fnc_restore_ai_state;
	_state set ["paused", false];
	_state set ["overwatch", false];
};

// Every look of a running fire task at his orders. A new one ends the pause; the engagement runs on with its clock and
// without a hold on him. Returns whether an order given in this fight stands, under which no pause is taken.
bcombat_fnc_task_fire_obey = {
	if (canSuspend) exitWith { [bcombat_fnc_task_fire_obey, _this] call CBA_fnc_directCall };
	params ["_unit", "_state"];
	([_unit] call bcombat_fnc_order_check) params ["_new", "_stands"];
	if (_new != "" && { _state get "paused" }) then {
		[_unit, _state] call bcombat_fnc_task_fire_unpause;
		_state set ["coverTiming", true];
		[{ format ["fire pause ended by an order unit=%1 order=%2", _unit, _new] }, 6] call bcombat_fnc_debug;
	};
	_stands
};

bcombat_fnc_task_fire_sidestep_release_move = {
	params ["_unit", "_state", ["_destAGL", []]];

	if (
		!([_unit] call bcombat_fnc_is_ai_unit)
		|| { !([_unit] call bcombat_fnc_can_reposition) }
		|| { currentCommand _unit == "STOP" }
	) exitWith {};

	if (_destAGL isNotEqualTo [] && { !([_unit, _destAGL] call bcombat_fnc_owner_move_intact) }) exitWith {};

	if (_state getOrDefault ["wasInFormation", false]) then {
		private _target = [_unit, _state getOrDefault ["sidestepAnchor", objNull]] call bcombat_fnc_cover_handback_target;
		if (!isNull _target && { _target != _unit }) exitWith {
			[_unit] call bcombat_fnc_order_own;
			_unit doFollow _target;
			_state set ["sidestepUsedMove", false];
		};
	};

	if (currentCommand _unit == "MOVE" && { _unit == leader _unit || { _unit == formLeader _unit } }) then {
		[_unit] call bcombat_fnc_order_own;
		_unit doFollow _unit;
		_state set ["sidestepUsedMove", false];
	};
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
		|| { "holdOrder" in _state }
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

	// Release only task_fire's own firing pause so the soldier can step sideways.
	[_unit, _state] call bcombat_fnc_task_fire_unpause;

	private _anchor = objNull;
	if ((_state getOrDefault ["wasInFormation", false]) || { [_unit] call bcombat_fnc_in_formation }) then {
		private _fl = formationLeader _unit;
		_anchor = [leader _unit, _fl] select (!isNull _fl && { alive _fl } && { _fl != _unit });
	};

	_state set ["sidestepActive", true];
	_state set ["sidestepPos", _destAGL];
	_state set ["sidestepLastPos", _destAGL];
	_state set ["sidestepUntil", time + 3.5];
	_state set ["sidestepIssuedAt", time];
	_state set ["sidestepMoveObserved", false];
	_state set ["sidestepProgressPos", []];
	_state set ["sidestepReissues", 0];
	_state set ["sidestepAnchor", _anchor];
	_state set ["sidestepUsedMove", true];
	_state set ["engageUntil", (_state get "engageUntil") max (time + 4.0)];
	_unit setVariable ["bcombat_lof_sidestep_active", true];
	_unit setVariable ["bcombat_debug_last_move", ["lof sidestep", time]];
	_state set ["sidestepOrders", _unit getVariable "bcombat_order_seen"];
	[_unit] call bcombat_fnc_order_own;
	_unit doMove _destAGL;

	[{ format ["lof sidestep-start unit=%1 enemy=%2 dest=%3", _unit, _enemy, _destAGL] }, 8] call bcombat_fnc_debug;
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
		|| { _orderGraceDone && { !([_unit, _destAGL] call bcombat_fnc_owner_move_intact) } };

	if (
		!bcombat_allow_lof_sidestep
		|| { !bcombat_allow_lof_safety }
		|| { (_unit getVariable ["bcombat_suppression_level", 0]) > 15 }
		|| { _orderBroken }
	) exitWith {
		if (_orderBroken) then {
			_state set ["sidestepUsedMove", false];
			// Compare with what stood before the step, or its own point would hide the order.
			_unit setVariable ["bcombat_order_seen", _state getOrDefault ["sidestepOrders", []]];
			_unit setVariable ["bcombat_order_settled", nil];
			[_unit] call bcombat_fnc_order_note;
		} else {
			[_unit, _state, _destAGL] call bcombat_fnc_task_fire_sidestep_release_move;
		};
		[_unit, _state] call bcombat_fnc_task_fire_sidestep_cancel;
		if !(_state getOrDefault ["directActive", false]) then {
			private _w = _unit getVariable "bcombat_lof_watch";
			private _hasDirect = !isNil "_w" && { _w isEqualType [] } && { count _w >= 5 } && { _w select 3 };
			if (!_hasDirect) then {
				_state set ["lofRejected", true];
			};
		};
		[{ format ["lof sidestep-abort unit=%1 orderBroken=%2 cmd=%3", _unit, _orderBroken, _cmd] }, 8] call bcombat_fnc_debug;
	};

	private _arrived = (_unit distance2D _destAGL <= 0.65) || { (_state getOrDefault ["sidestepMoveObserved", false]) && { unitReady _unit } };
	private _timedOut = time >= (_state getOrDefault ["sidestepUntil", 0]);

	// The engine's planned doMove for a ~2m step beside a squadmate sometimes stalls part-way (still MOVE, not
	// ready, no progress). Re-issuing the same order unsticks it; bounded by the step's own timeout.
	if (!_arrived && { !_timedOut } && { _orderGraceDone }) then {
		private _progressPos = _state getOrDefault ["sidestepProgressPos", []];
		if (_progressPos isEqualTo [] || { (_unit distance2D _progressPos) > 0.1 }) then {
			_state set ["sidestepProgressPos", getPosATL _unit];
			_state set ["sidestepProgressAt", time];
		} else {
			if (
				(time - (_state getOrDefault ["sidestepProgressAt", time])) > 0.6
				&& { (_state getOrDefault ["sidestepReissues", 0]) < 3 }
			) then {
				_state set ["sidestepReissues", (_state getOrDefault ["sidestepReissues", 0]) + 1];
				_state set ["sidestepProgressAt", time];
				_unit doMove _destAGL;
				[{ format ["lof sidestep-reissue unit=%1 dest=%2 n=%3", _unit, _destAGL, _state get "sidestepReissues"] }, 8] call bcombat_fnc_debug;
			};
		};
	};
	if (_arrived || { _timedOut }) then {
		[_unit, _state] call bcombat_fnc_task_fire_sidestep_cancel;
		private _curEnemy = _state get "enemy";
		private _actualClear = !isNull _curEnemy
			&& { alive _curEnemy }
			&& { [_unit, _curEnemy] call bcombat_fnc_is_visible }
			&& { [_unit, _curEnemy, false, _curEnemy] call bcombat_fnc_is_lof_clear };

		[{ format ["lof sidestep-end unit=%1 arrived=%2 actualClear=%3", _unit, _arrived, _actualClear] }, 8] call bcombat_fnc_debug;
		if (_actualClear) then {
			[_unit] call bcombat_fnc_lof_inhibit_clear;
			[_unit, _state] call bcombat_fnc_task_fire_engage;
		} else {
			if !(_state getOrDefault ["directActive", false]) then {
				private _w = _unit getVariable "bcombat_lof_watch";
				private _hasDirect = !isNil "_w" && { _w isEqualType [] } && { count _w >= 5 } && { _w select 3 };
				if (!_hasDirect) then {
					_state set ["lofRejected", true];
				};
			};
		};
	};
};

// How a direct engagement on a visible _enemy stops the soldier. "full" is the long-standing pause (3 s
// for a rifle, 10-20 s for an MG), "short" one burst (bcombat_fire_pause_short), "" none: the soldier fires on the
// move. A stationary soldier gets the full duration, which a cover STOP may already secure. On the move, decide
// from the group's speed mode, which the mission owns:
// - LIMITED, a deliberate advance: the full pause.
// - FULL, a hurried advance: none.
// - NORMAL: a support weapon (an MG, or anyone when every soldier may give overwatch) pauses in full, as the
//   squad's base of fire. A rifleman pauses in full only from cover against the target, for one burst at a target
//   closer than bcombat_fire_pause_close (then none for bcombat_fire_pause_short_gap), and otherwise keeps up with
//   the squad. In COMBAT the native Formation FSM moves formation members cover to cover, which a pause in the open
//   would freeze.
// The enemy is visible here, so its position is perceived, not omniscient.
bcombat_fnc_fire_pause_kind = {
	params ["_unit", "_enemy", "_dist", "_mgun"];

	if !([_unit] call bcombat_fnc_is_on_the_move) exitWith { "full" };
	switch (toUpper (speedMode (group _unit))) do {
		case "LIMITED": { "full" };
		case "FULL": { "" };
		default {
			if (_mgun || { bcombat_allow_overwatch && { bcombat_overwatch_mode == 1 } }) exitWith { "full" };
			if (([_unit, aimPos _enemy, _enemy] call bcombat_fnc_unit_in_cover) select 0) exitWith { "full" };
			["", "short"] select (
				_dist < bcombat_fire_pause_close
				&& { time - (_unit getVariable ["bcombat_fire_short_time", -1e6]) > bcombat_fire_pause_short_gap }
			)
		};
	}
};

bcombat_fnc_task_fire_engage = {
	if (canSuspend) exitWith { [bcombat_fnc_task_fire_engage, _this] call CBA_fnc_directCall };
	params ["_unit", "_state", ["_view", -1]];

	private _enemy = _state get "enemy";
	private _mode = _state get "mode";
	if ("holdOrder" in _state && { !([_unit, _state] call bcombat_fnc_held_fire_intact) }) exitWith {};
	if ([_unit, _enemy] call bcombat_fnc_is_target_ignored) exitWith {};
	if (isNull _enemy || { !alive _enemy } || { !([_unit] call bcombat_fnc_is_ai_unit) }) exitWith {};

	if ("opening" in _state && { _view <= bcombat_visibility_threshold }) exitWith {
		[_unit] call bcombat_fnc_peek_clear;
	};
	private _dist = _unit distance _enemy;
	_state set ["enemyDistance", _dist];
	_state set ["lofRejected", false];

	if !([_unit] call bcombat_fnc_may_open_fire) exitWith {};

	private _mgun = [currentWeapon _unit] call bcombat_fnc_is_mgun;
	private _speed = vectorMagnitude (velocity _unit);
	if (_view < 0) then { _view = [_unit, _enemy] call bcombat_fnc_visibility; };
	private _visible = _view > bcombat_visibility_threshold;
	_state set ["visible", _visible];
	[{ format ["perception fire-task unit=%1 enemy=%2 mode=%3 view=%4 direct=%5", _unit, _enemy, _mode, _view, _visible] }, 3] call bcombat_fnc_debug;

	if (_visible) then {
		if (bcombat_allow_pursuit) then { [_unit, _enemy, _view] call bcombat_fnc_observe_focus; };
		[_unit,_enemy,_unit targetKnowledge _enemy,_view] call bcombat_fnc_position_observe;
		([_unit, _enemy, false, _enemy, bcombat_allow_lof_sidestep] call bcombat_fnc_lof_eval) params ["_lofClear", "_lofBlockers", "_lofReason"];
		if (!_lofClear) exitWith {
			private _prevWatch = _unit getVariable "bcombat_lof_watch";
			private _hasPrevDirect = !isNil "_prevWatch" && { _prevWatch isEqualType [] } && { count _prevWatch >= 5 } && { _prevWatch select 3 } && { (_prevWatch select 0) == _enemy };
			private _hasDirect = (_state getOrDefault ["directActive", false]) || { _hasPrevDirect && { _unit getVariable ["bcombat_lof_blocked", false] } };
			private _hadSuppress = (_unit getVariable ["bcombat_lof_suppress_until", 0]) > time;

			_state set ["suppressActiveUntil", 0];
			[_unit] call bcombat_fnc_lof_retire_suppress;
			[_unit] call bcombat_fnc_peek_clear;

			private _sidestepped = false;
			if (bcombat_allow_lof_sidestep) then {
				_sidestepped = [_unit, _state, _lofBlockers] call bcombat_fnc_task_fire_try_sidestep;
			};

			if (_hasDirect || { _hadSuppress } || { _sidestepped }) then {
				_unit glanceAt _enemy;
				_unit doWatch _enemy;
				[_unit] call bcombat_fnc_lof_inhibit_set;
				[_unit, _enemy, false, -1, _hasDirect, true] call bcombat_fnc_lof_watch_set;
			} else {
				_state set ["lofRejected", true];
				if (_unit getVariable ["bcombat_lof_blocked", false]) then {
					[_unit] call bcombat_fnc_lof_inhibit_clear;
				};
				"bcombat_stats_lof_blocked" call bcombat_fnc_increment_player_stat;
			};
			[{ format ["lof engage-blocked unit=%1 enemy=%2 reason=%3 blockers=%4 direct=%5 sidestep=%6", _unit, _enemy, _lofReason, _lofBlockers, _hasDirect, _sidestepped] }, 8] call bcombat_fnc_debug;
		};

		_unit glanceAt _enemy;
		_unit doWatch _enemy;

		_state set ["suppressActiveUntil", 0];
		[_unit] call bcombat_fnc_lof_retire_suppress;
		[_unit] call bcombat_fnc_lof_inhibit_clear;

		if (
			(!("holdOrder" in _state) || { currentCommand _unit != "ATTACK" })
			&& { [_unit] call bcombat_fnc_can_auto_target }
			&& { [_unit] call bcombat_fnc_can_reposition }
			&& { _dist < (bcombat_targeting_max_distance select (unitCombatMode _unit == "RED")) }
			&& { damage _unit < 0.25 }
			&& { (_unit getVariable ["bcombat_suppression_level", 0]) <= 25 }
			&& { random 100 > (_unit getVariable ["bcombat_suppression_level", 0]) }
		) then {
			_unit doTarget _enemy;
		};

		// An ATTACK can move under a buried STOP. Volunteering a
		// look gives no authority to freeze that movement.
		private _maxSpeed = [3, 3.5] select (_mode == 2);
		if (
			!("holdOrder" in _state && { currentCommand _unit == "ATTACK" })
			&& { [_unit] call bcombat_fnc_can_reposition }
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
			// A refresh keeps the original timing even if a new order has released the cover STOP.
			private _ordered = [_unit, _state] call bcombat_fnc_task_fire_obey;
			private _timed = _state get "paused" || { _state getOrDefault ["coverTiming", false] };
			private _kind = if (_timed) then {
				_state getOrDefault ["pauseKind", "full"]
			} else {
				if (_ordered) exitWith { "" };
				[_unit, _enemy, _dist, _mgun] call bcombat_fnc_fire_pause_kind
			};
			if (_kind == "") exitWith {
				// For the dev overlay (bcombat_fnc_debug_unit_sample): the decision leaves no state of its own behind.
				_unit setVariable ["bcombat_fire_move", [time, round _dist]];
				[{ format ["fire on the move unit=%1 enemy=%2 dist=%3 speedMode=%4", _unit, _enemy, round _dist, speedMode (group _unit)] }, 6] call bcombat_fnc_debug;
			};
			private _short = _kind == "short";
			private _timeout = [[3, 10 + random 10] select _mgun, bcombat_fire_pause_short] select _short;
			private _timeoutFire = [[3, 5] select _mgun, bcombat_fire_pause_short] select _short;

			_state set ["pauseUntil", (_state get "pauseUntil") max (time + _timeout)];
			_state set ["contactDelay", (_state get "contactDelay") max _timeoutFire];
			_state set ["releaseLevel", ((_unit getVariable ["bcombat_suppression_level", 0]) + 10) max 30];

			if (!_timed) then {
				// Sight may arrive after startup. A sidestep releases a physical pause but leaves its kind.
				private _firstPause = !("pauseKind" in _state);
				_state set ["pauseKind", _kind];
				if (_short) then { _unit setVariable ["bcombat_fire_short_time", time]; };
				_state set ["hardEnd", time + ([[5 + random 5, 20 + random 30] select _mgun, bcombat_fire_pause_short_end] select _short)];
				private _wasInFormation = _state get "wasInFormation";
				private _overwatch = !_short
					&& { bcombat_allow_overwatch }
					&& { _wasInFormation }
					&& {
						!(unitReady _unit)
						|| { ((expectedDestination _unit) param [1, ""]) == "FORMATION PLANNED" }
						|| { vectorMagnitude (velocity (leader _unit)) > 0.1 }
					}
					&& { bcombat_overwatch_mode == 1 || { _mgun } }
					&& { !(isPlayer (leader _unit)) }
					&& { _unit != formationLeader _unit }
					&& { _unit != leader _unit }
					&& { leader _unit distance _unit < (bcombat_overwatch_max_distance select 0) }
					&& { random 100 > (_unit getVariable ["bcombat_suppression_level", 0]) };

				// Cover already holds this soldier. Let its STOP go with the next order
				// without a second speed lock or a snapshot to restore over a mission cap.
				if ([_unit] call bcombat_fnc_cover_locked || { _firstPause && { !_short && { !_overwatch } } && { _speed < 0.5 }
					&& { (_state getOrDefault ["initialPriority", bcombat_task_prio_initiative]) > bcombat_task_prio_initiative }
					&& { [_unit] call bcombat_fnc_cover_owns_stop }
					&& { currentCommand _unit == "STOP" || {
						!isNil { _unit getVariable "bcombat_cover_pause" } && { getForcedSpeed _unit == bcombat_cover_pause_speed }
					} }
					&& { (([_unit] call bcombat_fnc_cover_hold) param [3, -1]) >= 0 }
					&& { (_unit getVariable ["bcombat_lean", []]) isEqualTo [] }
					&& { isNil { _unit getVariable "bcombat_stop_ai_state" } }
					&& { !(_unit getVariable ["bcombat_fire_stopped", false]) }
					&& { !(_unit getVariable ["bcombat_stop_overwatch", false]) } }) exitWith {
					_state set ["coverTiming", true];
				};

				[_unit] call bcombat_fnc_stop_clear;
				[_unit, "fire pause"] call bcombat_fnc_cover_unpause;
				// A speed cap pauses the engine's path without detaching from formation.
				[_unit, "bcombat_stop_ai_state", [[], ["TARGET"]] select _overwatch, true, bcombat_fire_pause_speed] call bcombat_fnc_save_ai_state;
				_unit forceSpeed bcombat_fire_pause_speed;
				_unit setVariable ["bcombat_fire_stopped", true];
				if (_overwatch) then {
					_unit setVariable ["bcombat_stop_overwatch", true];
				};
				_state set ["overwatch", _overwatch];
				_state set ["paused", true];
			};
		};

		[_unit] call bcombat_fnc_lof_retire_suppress;
		_state set ["directActive", true];
		// Never doFire: the engine lets that order outrank hold fire until the target dies, and doTarget objNull does
		// not take it back. Under YELLOW and RED he opens fire on an assigned target just as soon and as often.
		_unit doTarget _enemy;
		if ("lookRecord" in _state) then { [_state, "order"] call bcombat_fnc_action_look_note; };
		if (bcombat_allow_lof_safety) then {
			[_unit, _enemy, false, -1, true, true] call bcombat_fnc_lof_watch_set;
		};
	} else {
		private _suppressed = false;
		private _peekTarget = _unit getVariable ["bcombat_peek_stance", ""];
		private _risingToPeek = _peekTarget != "" && { !([_unit] call bcombat_fnc_peek_reached) };
		private _burst = _state get "voluntaryBurst";
		if (
			!_risingToPeek
			&& { bcombat_allow_suppressive_fire }
			&& { _mode == 1 }
			&& { currentWeapon _unit == primaryWeapon _unit }
			&& { _unit ammo (currentWeapon _unit) > 10 }
			&& {
				if (isNil "_burst") exitWith {
					_dist < (bcombat_suppressive_fire_distance select 1) && { _dist > (bcombat_suppressive_fire_distance select 0) }
				};
				if (_burst isNotEqualTo [group _unit, _enemy]) exitWith { false };
				([_unit, _enemy] call bcombat_fnc_perceived_contact) params ["_valid", "", "_point", "_age"];
				_valid && { [_unit, _enemy, _point, _age] call bcombat_fnc_voluntary_burst_allowed }
			}
		) then {
			private _duration = bcombat_suppressive_fire_duration select _mgun;
			_suppressed = [_unit, _enemy, _duration] call bcombat_fnc_suppress;
		};
		if (_suppressed) then {
			if (!isNil "_burst") then {
				(_burst select 0) setVariable ["bcombat_initiative_burst_time", time];
				_state set ["voluntaryBurst", []];
			};
			[_unit] call bcombat_fnc_lof_inhibit_clear;
			// The task loop holds on the live burst record (not a copied deadline), so a burst retired early
			// for reassignment or withdrawn permission releases the task at once.
			_state set ["suppressActiveUntil", _unit getVariable ["bcombat_lof_suppress_until", 0]];
		} else {
			_state set ["suppressActiveUntil", 0];
			if (_state getOrDefault ["directActive", false]) then {
				[_unit, _enemy] call bcombat_fnc_lof_cancel_fire_order;
				if (bcombat_allow_lof_safety) then {
					[_unit, _enemy, false, -1, true, false] call bcombat_fnc_lof_watch_set;
				};
			};
			([_unit, _enemy] call bcombat_fnc_get_target_knowledge) params ["_known", "_age", "", "_posASL"];
			// Even a position watch of the same contact drops an assignment.
			if (isNull assignedTarget _unit && { _known } && { _age >= 0 } && { _age < bcombat_target_memory_seconds }
				&& { count _posASL == 3 } && { _posASL isNotEqualTo [0, 0, 0] }) then {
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

	// A reactive refresh takes over the same task and its normal permissions.
	if (_priority > bcombat_task_prio_initiative) then { _state deleteAt "voluntaryBurst"; };
	if ("holdOrder" in _state && { _priority > bcombat_task_prio_initiative }) then {
		_state deleteAt "holdOrder";
		_state deleteAt "opening";
		_state deleteAt "lastIncoming";
		if (_newEnemy != _curEnemy) then { [_unit] call bcombat_fnc_peek_clear; };
	};
	_state set ["mode", _curMode max _newMode];
	_state set ["engageUntil", (_state get "engageUntil") max (time + 2)];

	if (_newEnemy != _curEnemy) then {
		if (_state getOrDefault ["sidestepActive", false]) then {
			[_unit, _state, _state getOrDefault ["sidestepPos", []]] call bcombat_fnc_task_fire_sidestep_release_move;
			[_unit, _state] call bcombat_fnc_task_fire_sidestep_cancel;
		};
		_state set ["sidestepAttempted", false];
		_state set ["suppressActiveUntil", 0];
		[_unit] call bcombat_fnc_lof_retire_suppress;
		_state set ["enemy", _newEnemy];
		_state set ["enemyDistance", _unit distance _newEnemy];
		_state set ["nextPeekProbe", 0];
	};

	if (_engaged && { !(_state getOrDefault ["sidestepActive", false]) }) then {
		[_unit, _state, true] call bcombat_fnc_task_fire_update_peek;
		[_unit, _state] call bcombat_fnc_task_fire_engage;
	};
};

bcombat_fnc_task_fire_cleanup = {
	params ["_unit"];

	private _state = _unit getVariable "bcombat_fire_state";
	private _wasFireStopped = _unit getVariable ["bcombat_fire_stopped", false];
	private _curEnemy = if (!isNil "_state") then { _state getOrDefault ["enemy", objNull] } else { objNull };
	private _wasDirect = if (!isNil "_state") then { _state getOrDefault ["directActive", false] } else { false };
	private _wasBlocked = _unit getVariable ["bcombat_lof_blocked", false];

	if (!isNil "_state" && { "look" in _state }) then { [_unit, _state] call bcombat_fnc_opening_log; };
	// A look that a reaction took over says nothing about the place.
	if (!isNil "_state" && { "raisedAt" in _state } && { "sawAt" in _state || { "opening" in _state } }) then { [_unit, "sawAt" in _state] call bcombat_fnc_cover_note_seen; };
	_unit setVariable ["bcombat_fire_state", nil];
	_unit setVariable ["bcombat_fire_stopped", nil];
	_unit setVariable ["bcombat_lof_sidestep_active", nil];

	if (_wasDirect && { local _unit } && { alive _unit } && { _wasBlocked || { !([_unit] call bcombat_fnc_may_open_fire) } }) then {
		[_unit, _curEnemy] call bcombat_fnc_lof_cancel_fire_order;
	};
	[_unit, false] call bcombat_fnc_lof_watch_stop;

	[_unit] call bcombat_fnc_peek_clear;

	if (_wasFireStopped) then {
		_unit setVariable ["bcombat_stop_overwatch", nil];
		[_unit, "bcombat_stop_ai_state"] call bcombat_fnc_restore_ai_state;
	};

	[_unit, "bcombat_task_ai_state"] call bcombat_fnc_restore_ai_state;

	if (!isNil "_state" && { _state getOrDefault ["sidestepUsedMove", false] }) then {
		[_unit, _state, _state getOrDefault ["sidestepLastPos", []]] call bcombat_fnc_task_fire_sidestep_release_move;
	};
};

// The soldier's quiet window: seconds without incoming fire before it leaves cover. 4 s for the
// boldest, 6 s for the most cautious (the initiative disposition).
bcombat_fnc_cover_quiet_window = {
	params ["_unit"];
	4 + 2 * (1 - ([_unit] call bcombat_fnc_initiative_disposition))
};

bcombat_fnc_cover_start_hold = {
	params ["_unit", "_anchor", "_threat", "_stopOutcome", ["_point", []]];
	// The hold ends on the threat, not a timer (bcombat_fnc_cover_exit_reason). The quiet window is
	// also the minimum hold.
	private _quiet = [_unit] call bcombat_fnc_cover_quiet_window;
	private _maxHold = [bcombat_cover_hold_max_prior, bcombat_cover_hold_max_anchor] select (!isNull _anchor);
	// The squad is halted anyway, so a halt hold may last longer than a cover hold.
	if (([_unit] call bcombat_fnc_cover_halt_epoch) >= 0) then { _maxHold = bcombat_halt_hold_max select (_unit == leader _unit); };
	if !([_unit, time + _quiet, time + _maxHold, _quiet, _threat, _point] call bcombat_fnc_cover_hold_begin) exitWith { false };
	[_unit, "cover", "holding", _stopOutcome, format ["quiet %1 s", _quiet toFixed 1]] call bcombat_fnc_owner_log;
	true
};

// True when a groupmate other than _unit is firing on the threat: it fired within the covering window and knows
// about the threat. bcombat_fire_time is set where the shooter is local, which is the group's machine in practice,
// and on every AI shot or throw, so a smoke grenade counts too.
bcombat_fnc_cover_is_covered = {
	params ["_unit", "_threat"];

	private _rangeSqr = bcombat_cover_covering_range ^ 2;
	((units group _unit) findIf {
		_x != _unit
			&& { alive _x }
			&& { time - (_x getVariable ["bcombat_fire_time", -1e6]) <= bcombat_cover_covering_window }
			&& { _x distanceSqr _unit <= _rangeSqr }
			&& { _x knowsAbout _threat >= 1 }
	}) >= 0
};

// True when the straight way from _unit to _anchor is in view of the threat's perceived position: the midpoint or
// the end, at standing eye height. Perceived knowledge only (get_threat_anchor). A threat the soldier cannot place
// well enough, the usual case under fire from an unseen shooter, counts as exposed: nothing says the way is hidden.
// A fire bearing does not count either: it gives a direction, not a place to look from.
bcombat_fnc_cover_rejoin_exposed = {
	params ["_unit", "_anchor", "_threat"];

	([_unit, _threat] call bcombat_fnc_get_threat_anchor) params ["_hasAnchor", "_threatASL"];
	if (!_hasAnchor) exitWith { true };
	private _from = getPosASL _unit;
	private _to = getPosASL _anchor;
	private _mid = (_from vectorAdd _to) vectorMultiply 0.5;
	_mid set [2, getTerrainHeightASL _mid];
	([_mid, _to] findIf {
		([_anchor, "VIEW", _threat] checkVisibility [_threatASL, _x vectorAdd [0, 0, 1.6]]) > bcombat_visibility_threshold
	}) >= 0
};

// The threat-driven end of a cover hold, asked by task_rejoin once every hard release has passed, so
// the soldier is eligible and bCombat still owns its STOP. Returns what lets the soldier go, or "" to hold on.
// Nothing lets it go before its minimum hold, or while its suppression is above 25. Then:
// - after a quiet window without incoming fire: once it perceives no fresh threat ("threat lost"), or, with no
//   formation leader to return to, to resume its ordered move ("order resumed");
// - when its formation leader has moved off: 5 m farther than at arrival after the quiet window, 10 m even under
//   fire, so a squad that advances does not leave it to the 80 m leash. With the way back in the threat's view it
//   first waits up to bcombat_cover_wait_for_cover for a groupmate's covering fire ("covered").
// Covering fire alone does not send it back: with the leader in place, its slot is the open ground it fled.
// A halt hold (the halt posture asked for the move) also ends once its squad has moved on ("squad moving",
// at once unless suppressed above 25) or the soldier left COMBAT ("combat over"), and its threat stays fresh for
// bcombat_halt_threat_memory: behind full cover the soldier stops seeing the enemy, and walking back to its open slot
// would only show it the enemy again.
bcombat_fnc_cover_exit_reason = {
	params ["_unit", "_hold", "_anchor"];
	_hold params [
		"_holdAnchor", "", ["_priorMove", []], ["_holdUntil", -1], "",
		["_quiet", bcombat_cover_quiet_default], ["_threat", objNull], ["_anchorDist0", -1], ["_waitUntil", -1]
	];

	private _contactHold = ([_unit, "trigger", ""] call bcombat_fnc_cover_field) == "contact";
	if (_contactHold && { !([_unit, _threat, _hold select 1, _holdAnchor] call bcombat_fnc_contact_keep) }) exitWith { "contact or slot lost" };
	if (_contactHold && { bcombat_allow_halt_cover }) then {
		([group _unit] call bcombat_fnc_group_halt_state) params ["_halted", "_epoch"];
		if (_halted) then {
			[_unit, "halt", _epoch] call bcombat_fnc_cover_adopt;
			private _point = (_unit getVariable ["bcombat_cover_meta", []]) param [4, []];
			[_unit, _holdUntil, time + (bcombat_halt_hold_max select 0), _quiet, _threat, _point] call bcombat_fnc_cover_hold_begin;
		};
	};

	// A wait for covering fire belongs to one stretch of "leader moved off"; any other answer ends it.
	private _holdOn = {
		if (_waitUntil >= 0) then { [_unit, -1] call bcombat_fnc_cover_hold_wait; };
		""
	};

	private _haltEpoch = [_unit] call bcombat_fnc_cover_halt_epoch;
	private _halt = _haltEpoch >= 0;
	if (_halt && { bcombat_dev_cover && { bcombat_halt_combat } } && { !([_unit] call bcombat_fnc_cover_at_hold) }) exitWith { "left halt cover" };
	if (
		_halt
		&& { (_unit getVariable ["bcombat_suppression_level", 0]) <= 25 }
		&& { (([group _unit] call bcombat_fnc_group_halt_state) select 1) != _haltEpoch }
	) exitWith { "squad moving" };
	if (time < _holdUntil) exitWith { call _holdOn };
	if ((_unit getVariable ["bcombat_suppression_level", 0]) > 25) exitWith { call _holdOn };
	if (_halt && { behaviour _unit != "COMBAT" }) exitWith { "combat over" };
	private _quietNow = time - (_unit getVariable ["bcombat_suppression_time", -1e6]) >= _quiet;
	private _leaderGap = if (
		!isNull _anchor && { _anchor == _holdAnchor } && { _anchorDist0 >= 0 }
	) then { (_unit distance2D _anchor) - _anchorDist0 } else { -1 };

	// The threat the move fled, or else the nearest enemy the soldier perceives (one that showed up during the
	// hold), as long as it is still hostile (not captive) and the soldier itself saw it or was endangered by it
	// recently. A dead threat counts as gone at once: at worst 10 s sooner than its knowledge would age.
	private _memory = [bcombat_cover_threat_lost_age, bcombat_halt_threat_memory] select _halt;
	private _isFresh = {
		params ["_enemy"];
		if (isNull _enemy || { !alive _enemy } || { !([_unit, _enemy] call bcombat_fnc_is_enemy) }) exitWith { false };
		([_unit, _enemy] call bcombat_fnc_get_target_knowledge) params ["_known", "_age"];
		_known && { _age >= 0 } && { _age < _memory }
	};
	if !([_threat] call _isFresh) then { _threat = _unit findNearestEnemy _unit; };
	private _fresh = [_threat] call _isFresh;
	// The threat is not lost while a living member of his own squad has contact.
	if (_quietNow && { !_fresh }) then {
		private _known = [_unit, _hold param [6, objNull]] call bcombat_fnc_squad_contact;
		if (!isNull _known) then { _threat = _known; _fresh = true; };
	};

	if (_quietNow && { !_fresh } && { !(_halt && { _leaderGap < 5 } && { [_unit] call bcombat_fnc_halt_combat_allowed }) }) exitWith { "threat lost" };
	// The order is the leash of a soldier with no formation leader to return to (orders before initiative).
	if (_quietNow && { isNull _holdAnchor } && { _priorMove isNotEqualTo [] }) exitWith { "order resumed" };

	// The leader moved off. Distance, not speed: a leader advancing in COMBAT stops and goes, and the soldier's slot
	// has moved either way.
	if (_leaderGap < ([10, 5] select _quietNow)) exitWith { call _holdOn };
	if ([_unit, _threat] call bcombat_fnc_cover_is_covered) exitWith { "covered" };
	if (_waitUntil >= 0) exitWith { ["", "leader moved off"] select (time >= _waitUntil) };
	if !([_unit, _anchor, _threat] call bcombat_fnc_cover_rejoin_exposed) exitWith { "leader moved off" };
	[_unit, time + bcombat_cover_wait_for_cover] call bcombat_fnc_cover_hold_wait;
	[_unit, "waiting for cover"] call bcombat_fnc_cover_log_retained;
	""
};

// Whom a soldier leaving cover follows (doFollow), or objNull while there is nobody safe to follow. doFollow puts a
// soldier under the followed soldier's own command. Following a squadmate in STOP leaves it in STOP, and once that
// squadmate moves on the follower stays behind, stopped and out of formation, with nothing left to release it (VR
// probes, December 2026: 17 soldiers in 32 squad fights). So: the anchor while it is free (not in STOP, not holding or
// walking to cover of its own), else the group leader while it is not stopped. A leader follows itself.
bcombat_fnc_cover_handback_target = {
	params ["_unit", ["_anchor", objNull]];

	private _ldr = leader _unit;
	if (_unit == _ldr) exitWith { _unit };
	if (
		!isNull _anchor && { alive _anchor } && { _anchor != _unit } && { group _anchor == group _unit }
		&& { currentCommand _anchor != "STOP" }
		&& { ([_anchor] call bcombat_fnc_cover_hold) isEqualTo [] }
		&& { !([_anchor] call bcombat_fnc_cover_moving) }
	) exitWith { _anchor };
	// A leader on its own cover walk is still safe to follow: when it stops there, its squad marches on.
	if (
		!isNull _ldr && { alive _ldr } && { group _ldr == group _unit }
		&& { currentCommand _ldr != "STOP" }
		&& { ([_ldr] call bcombat_fnc_cover_hold) isEqualTo [] }
	) exitWith { _ldr };
	objNull
};

// A very low positive cap leaves native aiming and the ATTACK objective
// intact. A later mission forceSpeed 0 is distinguishable on restoration.
bcombat_cover_pause_speed = 0.01;

// Cover for a soldier whose leader has just died, until Arma names the next one (lib/owner.sqf, "Cover without a leader").
// A script variable, no setting of its own. It rests on driven movement: with that off it is off too. 0 off, 1 the hold goes on
// as any other once a leader is named, 2 he rejoins him at once.
bcombat_leaderless_cover = 1;
// How often such a hold looks for a leader, a new order and a mission's locks, in seconds.
bcombat_cover_lock_interval = 0.2;
// How many hops may follow one another on the way to one cover.
bcombat_leaderless_hops = 3;

// One focus, actual animated screening, no projected pose. A soldier who
// can recover under immediate fire need not have an open shot. Only the
// actual engagement owner decides to raise, aim or fire.
bcombat_fnc_cover_attack_choice = {
	params ["_unit", "_hold"];
	private _raw = [];
	private _target = [_unit, assignedTarget _unit, _raw] call bcombat_fnc_initiative_target;
	if (isNull _target || { captive _target } || { !([_unit, _target] call bcombat_fnc_is_enemy) }
		|| { !([_unit, _target] call bcombat_fnc_initiative_burst_allowed_at) }
		|| { [_unit] call bcombat_fnc_has_task && { !([_unit, _target] call bcombat_fnc_task_fires_at) } }) exitWith { ["resume", objNull] };
	private _level = _unit getVariable ["bcombat_suppression_level", 0];
	private _sinceFire = time - (_unit getVariable ["bcombat_suppression_time", -1e6]);
	private _recover = _level > 25 && { _target == (_hold select 6) }
		&& { _sinceFire < (_hold select 5) }
		&& { bcombat_penalty_recovery > 0 && { [_unit] call bcombat_fnc_suppression_is_active } };
	private _sight = ([_unit, _raw, time] call bcombat_fnc_sight_fix) isNotEqualTo [];
	if (!_sight && { !_recover }) exitWith { ["resume", _target] };
	private _knowledge = [_raw, time] call bcombat_fnc_knowledge_from_raw;
	([_unit, _knowledge] call bcombat_fnc_anchor_from_knowledge) params ["_known", "_point", "_error"];
	if (!_known || { !([_knowledge select 1, _error, _unit distance2D _point] call bcombat_fnc_precise_fix) }) exitWith { ["resume", _target] };
	private _hits = [_unit, _target, _point] call bcombat_fnc_torso_screen_hits;
	if (count _hits != 3) exitWith { ["resume", _target] };
	private _screen = { _x > 0 && { _x <= bcombat_cover_opening_range } } count _hits;
	// A low barrier can support a working firing position. A single
	// screened pelvis without a useful shot never earns a blind pause.
	_recover = _recover && { _screen >= 2 };
	private _opening = _sight && { _screen >= 2 || {
		_screen == 1 && { (_hits select 0) > 0 && { (_hits select 0) <= bcombat_cover_opening_range } }
		&& { ([getPosASL _unit, 0.60, _point, _unit, _target] call bcombat_fnc_close_cover_probe) select 0 }
	} } && { canFire _unit && { currentWeapon _unit == primaryWeapon _unit && { _unit ammo currentWeapon _unit > 0 } } }
		&& { !(_unit getVariable ["bcombat_lof_blocked", false]) && { time >= (_unit getVariable ["bcombat_lof_suppress_until", 0]) } }
		&& { _unit distance2D _point <= ([_unit] call bcombat_fnc_weapon_max_range) }
		&& { ([_unit, "VIEW", _target] checkVisibility [eyePos _unit, _point]) > bcombat_visibility_threshold }
		&& { [_unit, _point, _target] call bcombat_fnc_initiative_burst_line_open }
		&& { [_unit, _point, false, _target] call bcombat_fnc_is_lof_clear };
	private _gap = if ((_hold select 7) < 0) then { 0 } else { (_unit distance2D (_hold select 0)) - (_hold select 7) };
	([_level, _unit getVariable ["bcombat_disposition", 0.5], _gap, _recover, _opening, _sinceFire] call bcombat_fnc_cover_expiry_choice) params ["_plan", "_scores"];
	[{ format ["cover attack unit=%1 target=%2 screen=%3 scores=%4 choice=%5", _unit, _target, _hits, _scores, _plan] }, 30] call bcombat_fnc_debug;
	[_plan, _target]
};

// One callback chain on the original local hold. The four-second choice
// and single speed pause can be spent while a Halt still needs its watch.
// Renewal changes the cap on this same array, never starts another watch.
bcombat_fnc_cover_attack_check = {
	params ["_unit", "_hold", "_position", "_duty", "_checkUntil", "_until", "_focus", ["_spent", false], ["_pulseAt", -1]];
	if (!local _unit || { !(([_unit] call bcombat_fnc_cover_hold) isEqualRef _hold) }) exitWith {};
	private _active = _until >= 0;
	private _epoch = if (bcombat_dev_cover && { bcombat_halt_combat }) then { [_unit] call bcombat_fnc_cover_halt_epoch } else { -1 };
	if !([_unit] call bcombat_fnc_cover_at_hold) exitWith {
		[_unit] call bcombat_fnc_cover_note_departure;
		if (_epoch >= 0 && { !([_unit] call bcombat_fnc_cover_moving) }) then { [_unit] call bcombat_fnc_task_rejoin; };
	};
	private _watch = {
		[bcombat_fnc_cover_attack_check, [_unit, _hold, _position, _duty, -1, -1, objNull, _spent, _pulseAt], 0.5] call CBA_fnc_waitAndExecute;
	};
	// The corner routine has its own answer to an ATTACK. The watch goes on, for when it lets go of him.
	if ([_unit] call bcombat_fnc_corner_seated) exitWith {
		[_unit, "corner"] call bcombat_fnc_cover_unpause;
		call _watch;
	};
	if (_epoch >= 0 && { !_active && { [_unit] call bcombat_fnc_in_engine_attack } }
		&& { [_unit, _hold, _duty, _epoch] call bcombat_fnc_halt_may_keep }) exitWith {
		if (time - _pulseAt < 0.5) exitWith { call _watch; };
		_pulseAt = time;
		[_unit, "cover", "pulsed", "setUnitCombatMode", "quiet halt"] call bcombat_fnc_owner_log;
		private _below = [_unit] call bcombat_fnc_attack_pulse;
		// CommandChanged can release the claim inside the pulse.
		if (!local _unit || { !(([_unit] call bcombat_fnc_cover_hold) isEqualRef _hold) }) exitWith {};
		if !(_below in (call bcombat_fnc_corner_commands)) exitWith {
			[_unit, "cover", "released", "none", "order under attack"] call bcombat_fnc_owner_log;
			[_unit, "move"] call bcombat_fnc_owner_release;
			[_unit] call bcombat_fnc_cover_blacklist_release;
		};
		call _watch;
	};
	private _done = {
		if (_epoch >= 0) then { _spent = true; call _watch; };
	};
	if (_spent) exitWith { call _done; };
	if (time >= (_hold select 4) || { (_hold select 8) >= 0 } || { _unit distance2D _position > 1.5 }
		|| { _active && { time >= _until || { getForcedSpeed _unit != bcombat_cover_pause_speed }
			|| { isNil { _unit getVariable "bcombat_cover_pause" } } } }
		|| { !_active && { getForcedSpeed _unit >= 0 } }
		|| { !([_unit, _duty] call bcombat_fnc_can_pause_attack) }) exitWith {
		[_unit, "ended or interrupted"] call bcombat_fnc_cover_unpause;
		call _done;
	};
	private _attack = [_unit] call bcombat_fnc_in_engine_attack;
	if (!_attack && { _active || { _checkUntil >= 0 } }) exitWith { [_unit, "attack ended"] call bcombat_fnc_cover_unpause; call _done; };
	if (_attack && { _checkUntil < 0 }) then { _checkUntil = time + 4; };
	if (!_active && { _checkUntil >= 0 && { time >= _checkUntil } }) exitWith { call _done; };
	private _still = vectorMagnitude velocity _unit < 0.5;
	private _choice = if (_attack && { _still }) then { [_unit, _hold] call bcombat_fnc_cover_attack_choice } else { ["resume", objNull] };
	_choice params ["_plan", "_target"];
	if (_active && { _target != _focus || { _plan == "resume" } }) exitWith { [_unit, "opportunity lost"] call bcombat_fnc_cover_unpause; call _done; };
	if (!_active && { _plan != "resume" }) then {
		_focus = _target;
		_until = (time + 3) min (_hold select 4);
		[_unit] call bcombat_fnc_cover_spend_review;
		[_unit, "bcombat_cover_pause", [], true, bcombat_cover_pause_speed] call bcombat_fnc_save_ai_state;
		_unit forceSpeed bcombat_cover_pause_speed;
		[_unit, "attack", "paused", "forceSpeed", _plan] call bcombat_fnc_owner_log;
	};
	private _delay = [0.5, 0.2] select _attack;
	if (_until >= 0) then { _delay = _delay min (_until - time); };
	[bcombat_fnc_cover_attack_check, [_unit, _hold, _position, _duty, _checkUntil, _until, _focus, false, _pulseAt], _delay] call CBA_fnc_waitAndExecute;
};

// Check one perceived bearing. A fresh danger clock can support shelter.
// Only personal sight and an open lane can support firing from that shelter.
bcombat_fnc_cover_reassess = {
	params ["_unit", "_hold", "_anchor", "_review"];
	_hold params ["_original", "", "_prior", "", "_cap", "_quiet", "", "_distance", "_wait"];
	private _first = (_review select 1) == "";
	if (time >= _cap + bcombat_cover_reassessment_window) exitWith { ["resume", "spent"] };
	if (_first && { time - _cap > (3 min bcombat_features_clock) + bcombat_cover_reassessment_sweep
		|| { (_unit getVariable ["bcombat_task_end_time", -1]) >= _cap } }) exitWith { ["resume", "late"] };
	if (_wait >= 0 || { _anchor isNotEqualTo _original } || { !([_unit] call bcombat_fnc_can_extend_cover) }) exitWith { ["resume", "guard"] };
	private _shared = (_review select 0) select 3;
	if (_shared) then {
		_shared = ([_unit, "routeGroup", grpNull] call bcombat_fnc_cover_field) == group _unit
			&& { _prior isNotEqualTo [] && { _prior distance2D (((_review select 0) select 6) select 0) < 0.1 } };
	};
	if (!_shared && { _prior isNotEqualTo [] || { isNull _anchor || { _unit distance2D _anchor > 80 } }
		|| { isNull ([_unit, _anchor] call bcombat_fnc_cover_handback_target) } }) exitWith { ["resume", "no hand-back"] };

	private _level = _unit getVariable ["bcombat_suppression_level", 0];
	private _gap = if (_shared) then { 0 } else { (_unit distance2D _anchor) - _distance };
	// Below the ordinary suppression threshold, preserve even the start of a
	// covered rejoin. With a smaller gap exit_reason cannot start a new wait.
	if (_level <= 25 && { _gap >= ([10,5] select (time - (_unit getVariable ["bcombat_suppression_time", -1e6]) >= _quiet))
		|| { ([_unit, _hold, _anchor] call bcombat_fnc_cover_exit_reason) != "" } }) exitWith { ["resume", "already leaving"] };

	private _raw = [];
	private _target = [_unit, _unit findNearestEnemy _unit, _raw] call bcombat_fnc_initiative_target;
	if (isNull _target || { captive _target } || { !([_unit, _target] call bcombat_fnc_is_enemy) }) exitWith { ["resume", "no focus"] };
	private _knowledge = [_raw, time] call bcombat_fnc_knowledge_from_raw;
	([_unit, _knowledge] call bcombat_fnc_anchor_from_knowledge) params ["_known", "_point", "_error"];
	if (!_known || { !([_knowledge select 1, _error, _unit distance2D _point] call bcombat_fnc_precise_fix) }) exitWith { ["resume", "uncertain"] };
	private _hits = [_unit, _target, _point] call bcombat_fnc_torso_screen_hits;
	if (count _hits != 3 || { _hits findIf { _x <= 0 || { _x > bcombat_cover_opening_range } } >= 0 }) exitWith { ["resume", "unscreened"] };
	private _recover = _level > 25 && { bcombat_penalty_recovery > 0 && { [_unit] call bcombat_fnc_suppression_is_active } };
	private _opening = ([_unit, _raw, time] call bcombat_fnc_sight_fix) isNotEqualTo []
		&& { canFire _unit && { currentWeapon _unit == primaryWeapon _unit && { _unit ammo currentWeapon _unit > 0 } } }
		&& { isNull assignedTarget _unit || { assignedTarget _unit == _target } }
		&& { _unit distance2D _point <= ([_unit] call bcombat_fnc_weapon_max_range) }
		&& { ([_unit, "VIEW", _target] checkVisibility [eyePos _unit, _point]) > bcombat_visibility_threshold }
		// Like Halt this values a working view. A central muzzle estimate
		// can miss a real edge. Fire and initiative keep their own checks.
		&& { [_unit, _point, false, _target] call bcombat_fnc_is_lof_clear };
	([_level, _unit getVariable ["bcombat_disposition", 0.5], _gap, _recover, _opening] call bcombat_fnc_cover_expiry_choice) params ["_plan", "_options"];
	[{ format ["cover expiry unit=%1 focus=%2 level=%3 gap=%4 hits=%5 scores=%6 choice=%7", _unit, _target, _level, _gap, _hits, _options, _plan] }, 30] call bcombat_fnc_debug;
	[_plan, "scored"]
};

// Wake the existing owner once at the absolute cutoff. An order, deferral,
// replacement claim or locality loss makes this callback permanently inert.
bcombat_fnc_cover_expire = {
	params ["_unit", "_review"];
	if (!local _unit || { !(([_unit, "review", []] call bcombat_fnc_cover_field) isEqualRef _review) }) exitWith {};
	[_unit] call bcombat_fnc_cover_spend_review;
	if (!([_unit] call bcombat_fnc_has_task) || { ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire" }) then {
		[_unit] call bcombat_fnc_task_rejoin;
	};
};

// Runs unscheduled, so a decision to release cannot interleave with the release of a hold by a new order
// (lib/owner.sqf).
bcombat_fnc_task_rejoin = {
	if (canSuspend) exitWith { [bcombat_fnc_task_rejoin, _this] call CBA_fnc_directCall };
	params ["_unit", ["_resume", false], ["_defer",false]];

	private _handoff = [_unit] call bcombat_fnc_cover_hold;
	private _left = _handoff isEqualTo [];
	if (_left) then { _handoff = [_unit, "handback", []] call bcombat_fnc_cover_field; };
	if (_handoff isEqualTo []) exitWith {};
	_handoff params ["_anchor", "_destination", "_priorMove", ["_holdUntil", -1], ["_maxHold", -1]];

	if (!local _unit || { !alive _unit }) exitWith {
		[_unit, "cover", "released", "none", ["remote", "dead"] select (local _unit)] call bcombat_fnc_owner_log;
		[_unit, "move"] call bcombat_fnc_owner_release;
		[_unit] call bcombat_fnc_cover_blacklist_release;
	};

	// A leaderless hold can still be under a speed lock with no real
	// STOP. Let the lock's own review release it without a hand-back.
	if (bcombat_dev_cover && { bcombat_halt_combat } && { _holdUntil >= 0 }
		&& { [_unit] call bcombat_fnc_cover_locked } && { ([_unit] call bcombat_fnc_cover_halt_epoch) >= 0 }
		&& { !([_unit] call bcombat_fnc_cover_at_hold) }) exitWith { [_unit] call bcombat_fnc_cover_lock_review; };
	if (_holdUntil >= 0 && { !([_unit] call bcombat_fnc_cover_at_hold) }) then {
		[_unit] call bcombat_fnc_cover_note_departure;
		if (bcombat_dev_cover && { bcombat_halt_combat } && { ([_unit] call bcombat_fnc_cover_halt_epoch) >= 0 }
			&& { !([_unit] call bcombat_fnc_cover_moving) }) then {
			[_unit, _handoff] call bcombat_fnc_cover_leave_halt;
			_left = true;
		};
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
	private _cohesionLimit = 80;
	private _withinAnchor = !_hasAnchor || { _unit distance2D _anchor <= _cohesionLimit };
	// Under the lock of a squad without a leader there is no STOP yet. The review ends that hold or passes it on.
	private _locked = _holdUntil >= 0 && { [_unit] call bcombat_fnc_cover_locked };
	if (_locked && { !([_unit] call bcombat_fnc_cover_lock_review) }) exitWith {};
	// bCombat switched off, or the unit dropped from the mission's allowed lists: release now (invariant 3).
	private _inScope = [_unit] call bcombat_fnc_in_scope;
	private _aiUnit = [_unit, !_inScope] call bcombat_fnc_is_ai_unit;
	// An engine ATTACK stacks on top of bCombat's doStop without clearing it (VR probe, December 2026: when the
	// target dies the soldier drops straight back into STOP, while doFollow clears the buried STOP without breaking
	// ATTACK). Treat ATTACK as still carrying bCombat's STOP so the claim is never abandoned before doFollow runs.
	private _hasBuriedStop = _locked || { currentCommand _unit in ["STOP", "ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"] };
	private _origin = _unit getVariable "bcombat_search_move";
	if (!isNil "_origin" && { currentCommand _unit != "STOP"
		|| { !([_unit] call bcombat_fnc_cover_owns_stop) }
		|| { ([_unit, "search", -1] call bcombat_fnc_cover_field) != (_origin get "generation") }
		|| { !([_unit, _origin] call bcombat_fnc_owner_origin_local) } }) then {
		_unit setVariable ["bcombat_search_move", nil];
		_origin = nil;
	};
	// The hold stands while every condition below is false. The first one that is true names the release in
	// the decision log.
	private _episode = [_unit, "episode", createHashMap] call bcombat_fnc_cover_field;
	private _renew = time >= _maxHold && { ([_unit] call bcombat_fnc_cover_halt_epoch) >= 0 }
		&& { [_unit] call bcombat_fnc_halt_combat_allowed };
	private _releaseWhy = switch (true) do {
		// An enemy grenade is near: hand back now, never hold the soldier in bCombat's STOP beside it.
		// First, so that a cover move the grenade cut short logs the grenade, not "move ended".
		case ([_unit] call bcombat_fnc_grenade_evading): { "grenade" };
		case (_left): { "left halt cover" };
		case (_holdUntil < 0): { "move ended" };
		case (!_inScope): { "out of scope" };
		case (!_hasBuriedStop): {
			format ["STOP replaced by %1", [currentCommand _unit, "no command"] select (currentCommand _unit == "")]
		};
		case (time >= _maxHold && { !_renew }): { "max hold reached" };
		case ([_unit] call bcombat_fnc_is_player_led && { !bcombat_allow_player_group_cover }): { "player-led" };
		case (bcombat_dev_cover && { bcombat_halt_combat && { !bcombat_allow_player_group_halt_cover } }
			&& { ([_unit] call bcombat_fnc_cover_halt_epoch) >= 0 && { [_unit] call bcombat_fnc_is_player_led } }): { "player-led" };
		case (!_hasAnchor && { _priorMove isEqualTo [] }): { "nothing to return to" };
		case (!_withinAnchor): { "anchor too far" };
		case (!_aiUnit): { "not eligible" };
		case (!([_unit] call bcombat_fnc_can_reposition)): { "cannot reposition" };
		case (!_hasBuriedStop && { !([_unit, _destination] call bcombat_fnc_owner_move_intact) }): { "order replaced" };
		case (_resume): { "resume duty" };
		case ((_episode getOrDefault ["legs", 0]) > 0 && { !([_unit, _episode, false, _renew] call bcombat_fnc_position_intact) }): { "duty changed" };
		default { [_unit, _handoff, _anchor] call bcombat_fnc_cover_exit_reason };
	};
	if (_renew && { _releaseWhy == "" } && { !([_unit, _handoff] call bcombat_fnc_halt_renew) }) then {
		_releaseWhy = "max hold reached";
	};
	private _review = [_unit, "review", []] call bcombat_fnc_cover_field;
	if (_review isNotEqualTo []) then {
		if !([_unit, _review select 0] call bcombat_fnc_cover_duty_intact) then {
			[_unit] call bcombat_fnc_cover_spend_review;
		} else {
			if (_releaseWhy == "max hold reached") then {
				private _plan = ([_unit, _handoff, _anchor, _review] call bcombat_fnc_cover_reassess) select 0;
				if (_plan == "resume") then {
					[_unit] call bcombat_fnc_cover_spend_review;
				} else {
					if (_review select 1 == "") then {
						[bcombat_fnc_cover_expire, [_unit, _review], _maxHold + bcombat_cover_reassessment_window - time] call CBA_fnc_waitAndExecute;
					};
					[_unit, _review, _plan] call bcombat_fnc_cover_extend;
					_releaseWhy = "";
				};
			};
		};
	};
	if (bcombat_action_record > 1 && { _holdUntil >= 0 }) then { [_unit, _handoff, _releaseWhy, _anchor, _episode] call bcombat_fnc_blind_trace; };
	if (_releaseWhy == "") exitWith {
		if (bcombat_dev_cover && { bcombat_halt_combat } && { ([_unit] call bcombat_fnc_cover_halt_epoch) >= 0 }) then {
			[_unit] call bcombat_fnc_cover_review_stance;
		};
	};
	// Only the quiet loss of an old threat can wait for this very
	// sweep. Never defer orders, ATTACK, deadlines or cohesion exits.
	if (_defer isEqualType [] && { _releaseWhy == "threat lost" && { currentCommand _unit == "STOP" } }
		&& { bcombat_allow_initiative && { count _episode > 0 } }
		&& { !isNull (_unit findNearestEnemy _unit) }
		&& { behaviour _unit == "COMBAT" && { !([_unit] call bcombat_fnc_has_task) } }
		&& { [_unit,_episode] call bcombat_fnc_position_intact }
		&& { ((_episode get "duty") select 6) select 3 }) exitWith { _defer pushBack _releaseWhy; };

	// After departure an ATTACK cannot be pulsed to inspect the order under
	// it. A blind doFollow would erase a mission Move. Wait for it to show.
	if (_left && { _inScope && { _releaseWhy != "grenade" } } && { [_unit] call bcombat_fnc_in_engine_attack }) exitWith {
		[_unit, "order hidden"] call bcombat_fnc_cover_log_retained;
	};

	// Retain the cover hold while we still own STOP but cannot issue a rejoin yet
	// (e.g., dead-leader radio promotion delay, temporary PATH/MOVE/speed lock, unconscious/revive,
	// captive/fleeing, Zeus takeover or vehicle mount). maintenance_tick -> task_rejoin releases STOP
	// cleanly once the unit becomes eligible again. Leaving bCombat's scope is not one of these cases.
	if (
		_hasBuriedStop
		&& {
			!_aiUnit
			|| { !([_unit] call bcombat_fnc_can_reposition) }
			|| { [_unit] call bcombat_fnc_is_leaderless }
		}
	) exitWith {
		private _blocker = [_unit, !_inScope] call bcombat_fnc_describe_ineligibility;
		if (_blocker == "") then { _blocker = "dead leader"; };
		[_unit, _blocker] call bcombat_fnc_cover_log_retained;
	};

	// Choose the hand-back while the claim still stands, but issue it only after the release: the command fires
	// CommandChanged inside itself, and the handler must not find bCombat's STOP still claimed (lib/owner.sqf).
	private _issued = "none";
	private _follow = objNull;
	private _moveTo = [];
	private _nobodyToFollow = false;
	if (
		(_holdUntil < 0 && { !_left } || { _hasBuriedStop })
		&& { _aiUnit }
		&& { [_unit] call bcombat_fnc_can_reposition }
		&& { _hasBuriedStop || { [_unit, _destination] call bcombat_fnc_owner_move_intact } }
	) then {
		// Replaying even an unchanged waypoint as a personal Move detaches its
		// leader from later edits. After regrouping use the normal safe leader
		// fallback. Never send this soldier back to the old group's point.
		private _route = [_unit, "routeGroup", false] call bcombat_fnc_cover_field;
		private _shared = _route isEqualType grpNull;
		if (!isNil "_origin" && { !([_unit] call bcombat_fnc_cover_stop_pending) }) then {
			_follow = [_unit, _origin] call bcombat_fnc_search_successor;
		};
		if (!isNull _follow || { _shared } || { _hasAnchor } || { _priorMove isEqualTo [] && { _hasBuriedStop } }) then {
			if (!isNull _follow) then {
				[_unit, "search", "released", "none", "new waypoint", _origin get "issuer"] call bcombat_fnc_owner_log;
			} else {
				if (_shared && { _route == group _unit } && { !([_unit] call bcombat_fnc_is_player_led) }) then {
					_follow = _unit;
				} else {
					_follow = [_unit, [objNull, _anchor] select _hasAnchor] call bcombat_fnc_cover_handback_target;
				};
			};
			_issued = switch (true) do {
				case (isNull _follow && { !_shared } && { _priorMove isNotEqualTo [] }): { _moveTo = _priorMove; "doMove prior move" };
				case (isNull _follow): { _nobodyToFollow = true; "none" };
				case (_follow == _unit): { "doFollow self" };
				case (_follow == _anchor): { "doFollow anchor" };
				default { "doFollow leader" };
			};
		} else {
			if (_priorMove isNotEqualTo []) then {
				_moveTo = _priorMove;
				_issued = "doMove prior move";
			};
		};
	};
	// Beside a grenade, never keep the STOP: follow the leader even if it is stopped, or the soldier's own lead.
	if (_nobodyToFollow && { _releaseWhy == "grenade" }) then {
		_follow = [_unit] call bcombat_fnc_grenade_follow_target;
		_issued = ["doFollow leader", "doFollow self"] select (_follow == _unit);
		_nobodyToFollow = false;
	};
	// Nobody free to follow: everyone it could follow is stopped. Keep bCombat's STOP and the hold, and hand back on
	// a later tick, when the squad moves again, rather than leave the soldier in a STOP nobody releases.
	if (_nobodyToFollow && { _inScope }) exitWith {
		[_unit, "squad stopped"] call bcombat_fnc_cover_log_retained;
	};
	[_unit, "cover", "released", _issued, _releaseWhy] call bcombat_fnc_owner_log;
	[_unit, "move"] call bcombat_fnc_owner_release;
	[_unit] call bcombat_fnc_cover_blacklist_release;
	if (!isNull _follow) then { [_unit] call bcombat_fnc_order_own; _unit doFollow _follow; };
	if (_moveTo isNotEqualTo []) then {
		// A valid replay continues the original search, with its original evidence.
		if (!isNil "_origin") then { _unit setVariable ["bcombat_search_move", _origin]; };
		[_unit, _moveTo] call bcombat_fnc_owner_move_order;
	};
};

// Returns true when it stopped the walk. _reason names what preempted the task, for the decision log.
// _keepCrouch leaves a crouched hop's "Middle" stance in place when the soldier arrived under active suppression,
// so suppression_step does not see unitPos "AUTO" + already crouched and skip holding crouch (causing transient prone).
bcombat_fnc_task_move_to_cover_cleanup = {
	params ["_unit", ["_task", []], ["_preempted", false], ["_reason", "interrupted"], ["_keepCrouch", false], ["_stoppedAlready", false]];

	private _moving = [_unit] call bcombat_fnc_cover_moving;
	private _contact = ([_unit, "trigger", ""] call bcombat_fnc_cover_field) == "contact";
	private _issuedMove = [_unit] call bcombat_fnc_cover_issued_move;
	private _travelStances = if (_keepCrouch) then { ["Up"] } else { ["Up", [_unit, "hopStance", "Up"] call bcombat_fnc_cover_field, [_unit, "moveStance", "Up"] call bcombat_fnc_cover_field] };
	if (_preempted) then {
		private _pending = ([_unit, "trigger", ""] call bcombat_fnc_cover_field) == "position"
			&& { count ([_unit, "heldPolicy", createHashMap] call bcombat_fnc_cover_field) > 0 };
		if (_pending) then {
			[_unit, AGLToASL ([_unit] call bcombat_fnc_cover_target)] call bcombat_fnc_cover_blacklist_release;
		} else {
			[_unit] call bcombat_fnc_cover_blacklist_release;
		};
	};
	// He brakes for an order already. That end lets go of him, and nothing below puts a STOP over the order.
	// If his own plan is back it was no order, and the STOP below comes first, as for any other run.
	private _run = _unit getVariable "bcombat_hop";
	if (!isNil "_run" && { (_run get "braking") == "order" }) then {
		if ([_unit, _run] call bcombat_fnc_hop_plan_back) then { _run set ["braking", "plan back"]; } else { [_unit, "cover ended"] call bcombat_fnc_hop_stop; };
	};
	// Stop an active cover doMove BEFORE hop_stop restores MOVE, so preempting a snap mid-run never
	// exposes the stale doMove spline to Arma's path-follower (VR probe, December 2026).
	private _stopped = false;
	private _yield = false;
	if (
		!_stoppedAlready
		&& { _issuedMove isNotEqualTo [] }
		&& { [_unit, "move"] call bcombat_fnc_owner_holds }
		&& { [_unit] call bcombat_fnc_is_ai_unit }
		&& { [_unit] call bcombat_fnc_can_reposition }
		&& {
			(currentCommand _unit == "MOVE" && { [_unit, _issuedMove] call bcombat_fnc_owner_move_intact })
			// A moveTo runs on until a doStop ends it (VR probe, December 2026), whether or not the ATTACK
			// still shows; under one the STOP stays buried for task_rejoin's hand-back to clear. Only under the ATTACK or
			// no command: any other command is a new order (a player's Move), which the doStop would cancel.
			|| {
				([_unit, "via", ""] call bcombat_fnc_cover_field) == "moveTo" && { !(moveToCompleted _unit) }
				&& { currentCommand _unit == "" || { [_unit] call bcombat_fnc_in_engine_attack } }
			}
		}
	) then {
		// Atomic, as on arrival: an order given between the doStop and its note would be taken for bCombat's STOP.
		isNil {
			if (_preempted && { [_unit, _issuedMove] call bcombat_fnc_cover_end_leg }) exitWith { _yield = true; };
			[_unit, _issuedMove, "STOP"] call bcombat_fnc_owner_move_order;
			_stopped = true;
		};
	};
	// Whoever gave the order the ATTACK covered has the soldier now.
	if (_yield) then {
		[_unit, "move"] call bcombat_fnc_owner_release;
		_reason = "order under attack";
	};
	_unit setVariable ["bcombat_route", nil];
	[_unit, "cover ended"] call bcombat_fnc_hop_stop;
	// A lock that has not become a hold ends with the move. One of an older hold stays with it.
	if (([_unit, "lock", ""] call bcombat_fnc_cover_field) == "brake"
		|| { _preempted && { [_unit] call bcombat_fnc_cover_locked } && { count ([_unit] call bcombat_fnc_cover_hold) < 5 } }) then {
		[_unit, "move ended"] call bcombat_fnc_cover_unpause;
	};
	// A moveTo's travel watched the cover spot (bcombat_fnc_cover_travel); stop staring at it.
	if (([_unit, "via", ""] call bcombat_fnc_cover_field) == "moveTo") then { [_unit] call bcombat_fnc_watch_release; };
	// The task logs its own ending; a preempted one cannot.
	if (_preempted && { _moving }) then {
		[_unit, "cover", "abandoned", ["none", "doStop"] select _stopped, _reason] call bcombat_fnc_owner_log;
	};
	// A cancelled launch cannot lend its handoff to a later request.
	[_unit] call bcombat_fnc_owner_forget_peek;
	[_unit] call bcombat_fnc_cover_end_move;
	[_unit, "bcombat_task_ai_state"] call bcombat_fnc_restore_ai_state;
	if (!_contact && { _moving } && { (_unit getVariable ["bcombat_stance", ""]) in _travelStances }) then {
		if (local _unit && { alive _unit }) then { _unit setUnitPosWeak "AUTO"; };
		_unit setVariable ["bcombat_stance", nil];
	};
	_stopped
};

bcombat_fnc_task_throw_cleanup = {
	params ["_unit", ["_task", []], ["_preempted",false], ["_reason",""]];
	private _args = _task param [3, []];
	if ((_args param [1,"frag"]) == "smoke") then {
		[_unit, ["released","interrupted"] select _preempted, "none", _reason, (_args select 3) select 3] call bcombat_fnc_smoke_log;
	};

	// Once forceWeaponFire is issued the grenade may still be in the hand. Keep the override for FiredMan (the
	// distance and the cooldown) until a short deadline, so a throw cut at that moment still lands and counts.
	private _override = _unit getVariable ["bcombat_throw_override", []];
	private _firedAt = _override param [3, -1];
	if (_firedAt >= 0 && { time - _firedAt < 2 } && { alive _unit }) then {
		[{
			params ["_unit", "_override"];
			if (local _unit && { (_unit getVariable ["bcombat_throw_override", []]) isEqualTo _override }) then {
				if ((_override select 0) == "smoke") then { [_unit,"expired","none","late event timeout",_override select 4] call bcombat_fnc_smoke_log; };
				_unit setVariable ["bcombat_throw_override", nil];
			};
		}, [_unit, _override], 2 - (time - _firedAt)] call CBA_fnc_waitAndExecute;
	} else {
		if (_firedAt >= 0 && { (_override select 0) == "smoke" }) then {
			[_unit,"expired","none","no event",_override select 4] call bcombat_fnc_smoke_log;
		};
		_unit setVariable ["bcombat_throw_override", nil];
	};

	// The throw never selects the Throw weapon, but a canceled forceWeaponFire can leave it selected.
	if (local _unit && { alive _unit } && { currentWeapon _unit == "Throw" } && { primaryWeapon _unit != "" }) then {
		_unit selectWeapon primaryWeapon _unit;
	};
	[_unit, "bcombat_task_ai_state"] call bcombat_fnc_restore_ai_state;
};

bcombat_fnc_task_fire = {
	params ["_unit", "_task", "_priority", "_args"];
	_args params [["_enemy", objNull], ["_mode", 1], ["_opening", [], [[]]]];
	private _state = _unit getVariable "bcombat_fire_state";
	// A refresh can replace the original focus before the script starts.
	if (isNil "_state") exitWith { [_unit, _thisScript, false] call bcombat_fnc_task_self_clear; };
	if (_opening isNotEqualTo []) then { _enemy = _state get "enemy"; };

	if (
		!([_unit] call bcombat_fnc_is_ai_unit)
		|| { isNull _enemy }
		|| { _unit == _enemy }
	) exitWith {
		// Even before its first command, a look has a live plan. A stale
		// plan would let maintenance review a hold during an unrelated task.
		[_unit, _thisScript, "holdOrder" in _state || { _opening isNotEqualTo [] }] call bcombat_fnc_task_self_clear;
	};

	if ("holdOrder" in _state && { !([_unit, _state] call bcombat_fnc_held_fire_intact) }) exitWith {
		[_unit, _thisScript] call bcombat_fnc_task_self_clear;
	};
	private _canReposition = [_unit] call bcombat_fnc_can_reposition;
	if (_canReposition && { !("holdOrder" in _state) || { currentCommand _unit != "ATTACK" } }) then {
		[_unit, "bcombat_task_ai_state", ["AUTOTARGET"]] call bcombat_fnc_save_ai_state;
	};

	_enemy = _state get "enemy";
	_mode = _state get "mode";

	// Keep currently assigned target, if hostile, unprotected, visible, and LOF-safe (or fallback if _enemy is also blocked)
	private _atarget = assignedTarget _unit;
	if (
		!("opening" in _state)
		&& { !(isNull _atarget) }
		&& { _unit != _atarget }
		&& { _atarget != _enemy }
		&& { alive _atarget }
		&& { _mode == 1 }
		&& { [_unit, _atarget] call bcombat_fnc_is_enemy }
		&& { !([_unit, _atarget] call bcombat_fnc_is_target_ignored) }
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
		&& { _state call bcombat_fnc_opening_recalls || { !([_unit, _state get "enemy"] call bcombat_fnc_is_target_ignored) } }
	) then {
		[_unit, _state, true] call bcombat_fnc_task_fire_update_peek;
		// A remembered opening authorises only a look. Wait for the
		// existing contact check before giving the fire executor a target.
		if !("opening" in _state) then { [_unit, _state] call bcombat_fnc_task_fire_engage; };
		_state set ["engaged", true];

		if !(_state getOrDefault ["lofRejected", false]) then {
			private _stopCheckDelay = time + 0.25;
			private _nextContactCheck = time + 1;
			private _lastContact = time;
			private _contactEnemy = _state get "enemy";
			waitUntil {
				sleep 0.1;
				if !([_unit] call bcombat_fnc_is_ai_unit) exitWith { true };
				if !([_unit] call bcombat_fnc_may_open_fire) exitWith { true };
				if !(_state getOrDefault ["sidestepActive", false]) then { [_unit, _state] call bcombat_fnc_task_fire_obey; };
				if (_canReposition && { !([_unit] call bcombat_fnc_can_reposition) }) exitWith { true };
				if ("holdOrder" in _state && { !([_unit, _state] call bcombat_fnc_held_fire_intact) }) exitWith { true };
				if (_state getOrDefault ["lofRejected", false]) exitWith { true };
				// An order or an engine ATTACK replaced the STOP a lean was held under. The lean cannot see from
				// the kneel its restore leaves, so the look and its fire pause end now rather than after the contact
				// delay.
				if (_state getOrDefault ["leanReplaced", false]
					|| { [_unit getVariable ["bcombat_peek_stance", ""]] call bcombat_fnc_lean_is_pose && { currentCommand _unit != "STOP" } }) exitWith { true };

				private _curEnemy = _state get "enemy";
				if (
					isNull _curEnemy
					|| { !(_state call bcombat_fnc_opening_recalls) && {
						!alive _curEnemy
							|| { !([_unit, _curEnemy] call bcombat_fnc_is_enemy) }
							|| { [_unit, _curEnemy] call bcombat_fnc_is_target_ignored }
							|| { [_unit, _curEnemy] call bcombat_fnc_lof_is_protected }
					} }
				) exitWith { true };

				if (_state getOrDefault ["sidestepActive", false]) then {
					[_unit, _state] call bcombat_fnc_task_fire_step_sidestep;
				};
				if (_state getOrDefault ["lofRejected", false]) exitWith { true };

				if !(_state getOrDefault ["sidestepActive", false]) then {
					[_unit, _state, false] call bcombat_fnc_task_fire_update_peek;
					if (!(_state getOrDefault ["visible", false]) && { [_unit] call bcombat_fnc_peek_reached }) then {
						_nextContactCheck = time;
					};

					if (_curEnemy != _contactEnemy) then {
						_contactEnemy = _curEnemy;
						_lastContact = time;
					};
					if (time >= _nextContactCheck) then {
						_nextContactCheck = time + 1;
						private _view = if ("opening" in _state) then {
							[_unit, _curEnemy, _state] call bcombat_fnc_opening_view
						} else { [_unit, _curEnemy] call bcombat_fnc_visibility };
						if (_view > bcombat_visibility_threshold) then {
							_lastContact = time;
							if !(_state getOrDefault ["visible", false]) then {
								[_unit, _state, _view] call bcombat_fnc_task_fire_engage;
							} else {
								if (bcombat_allow_pursuit) then { [_unit, _curEnemy, _view] call bcombat_fnc_observe_focus; };
								[_unit,_curEnemy,_unit targetKnowledge _curEnemy,_view] call bcombat_fnc_position_observe;
							};
						} else {
							// One suppression / watch-pin decision when a direct engagement loses sight.
							if (_state getOrDefault ["visible", false]) then {
								_state set ["visible", false];
								[_unit, _state, _view] call bcombat_fnc_task_fire_engage;
							};
						};
					};
				};
				if (_state getOrDefault ["lofRejected", false]) exitWith { true };

				if (
					!(_state getOrDefault ["sidestepActive", false])
					&& { _unit getVariable ["bcombat_lof_blocked", false] }
					&& { (time - (_unit getVariable ["bcombat_lof_blocked_since", time])) >= 4.0 }
				) exitWith { true };

				if ("opening" in _state && { (_unit getVariable ["bcombat_peek_stance", ""]) == "" }) exitWith { true };
				private _minEnd = _state get "engageUntil";
				private _timed = _state get "paused" || { _state getOrDefault ["coverTiming", false] };
				// Burst record survives a temporary LOF inhibit (so the hold covers the re-arm) but not ownership loss.
				private _supActive = time < (_state getOrDefault ["suppressActiveUntil", 0])
					&& { ((_unit getVariable ["bcombat_suppress_burst", []]) param [1, 0]) > time };

				if (_state getOrDefault ["sidestepActive", false]) exitWith { false };
				if (!_timed) exitWith {
					!_supActive && { time >= _minEnd }
				};

				private _t1 = _state get "pauseUntil";
				private _t2 = _state get "hardEnd";
				private _dt = _state get "contactDelay";
				private _levelUnstop = _state get "releaseLevel";
				private _overwatch = _state get "overwatch";
				private _enemyDist = _state get "enemyDistance";

				if (time >= _t2 && { !_supActive }) exitWith { true };
				if (time < _stopCheckDelay) exitWith { false };

				// A soldier who stands up to fire has seen his enemy before the check above has.
				_lastContact = _lastContact max (_state getOrDefault ["sawAt", 0]);
				(_overwatch && { ((leader _unit) distance _unit) > (bcombat_overwatch_max_distance select 1) || { leader _unit == _unit } })
					|| { !_supActive && { time - _lastContact > _dt } }
					|| { !_supActive && { time >= (_t1 max _minEnd) } && { time - (_unit getVariable ["bcombat_fire_time", 0]) > _dt } }
					|| { !_supActive && { _enemyDist == 0 || { _enemyDist > 25 } } && { time >= (_t1 max _minEnd) } && { (_unit getVariable ["bcombat_suppression_level", 0]) > _levelUnstop } }
			};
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

// Extra travel time for a cover move carried by moveTo, whose start lags a doMove's (up to ~9 s in VR under load).
bcombat_cover_attack_extra_time = 8;
// How many times a cover moveTo is given again after the engine ATTACK's planning replaced it.
bcombat_cover_attack_reasserts = 8;
// The ATTACK's own plan often replaces a cover moveTo 0.2 to 0.8 s after it went out, with a point beyond the enemy (VR,
// December 2026). Give the moveTo again as soon as that shows, not after the classifier's grace. The limits above hold.
bcombat_cover_attack_prompt = true;
bcombat_fnc_cover_plan_left = {
	params ["_unit", "_pos"];
	(expectedDestination _unit) params [["_plan", [0, 0, 0]], ["_kind", ""]];
	bcombat_cover_attack_prompt && { _kind != "DoNotPlan" } && { _plan distance2D _pos > 2.5 }
};
// A real detour round a wall or into a building can cross this threshold while the plan
// still points to the cover. A divergent engine plan needs independent movement evidence.
bcombat_cover_attack_drag = 5;

// Pure transition. A fresh issue gets its own startup grace but never changes the travel deadline.
// The third result tells the caller whether to wait or reissue. Only the
// classifier can recommend restarting a suspect leg. Avoid erasing evidence
// just before the soldier crosses the displacement threshold.
bcombat_fnc_cover_leg_sample = {
	params ["_leg", "_now", "_distance", "_pos", "_attack", "_expected", "_active", "_threshold", "_position"];
	_leg params ["_start", "_issued", "_closest", "_matched", "_since", "_progress", "",
		["_reference", _leg select 6], ["_origin", _leg select 6], ["_away", -1], ["_knownSince", -1], ["_originPos", []]];
	private _valid = _expected isEqualType [] && { count _expected >= 2 } && { _expected select [0, 2] isNotEqualTo [0, 0] };
	private _error = if (_valid) then { _expected distance2D _pos } else { -1 };
	private _same = _valid && { _error <= 2.5 };
	_matched = _matched || { _same };
	// Compare cumulative movement against a reference, not consecutive frames.
	if (abs (_distance - _reference) >= 0.4) then {
		if (_distance < _reference) then { _progress = _now; } else { _away = _now; };
		_reference = _distance;
	};
	_closest = _closest min _distance;
	private _different = _active && { _valid } && { !_same } && { _now - _issued >= 2 };
	private _known = _different && { _matched } && { count _attack >= 2 } && { _attack select [0, 2] isNotEqualTo [0, 0] }
		&& { _attack distance2D _pos > 5 } && { _expected distance2D _attack <= 2.5 };
	if (!_known) then { _knownSince = -1; } else { if (_knownSince < 0) then { _knownSince = _now; }; };
	// If the attack replans or its previous point was unavailable at handoff,
	// demand two seconds of divergence AND five metres lost during that divergence.
	// No credit for a bend before the plan changed, or for an intermediate point.
	private _divergent = _different && { _matched } && { _error > 5 };
	if (!_divergent) then { _since = -1; } else {
		if (_since < 0) then { _since = _now; _origin = _distance; _originPos = _position; };
	};
	private _lost = _now - _progress >= 1 && {
		(_knownSince >= 0 && { _now - _knownSince >= 1 } && { _distance >= _closest + _threshold })
		|| {
			_since >= 0 && { _now - _since >= 2 } && { _distance >= _origin + _threshold }
			// The planner sometimes leaves a point on the bend behind the soldier.
			// Compare both positions to the latest plan, even if it moved while observed.
			&& { _originPos isNotEqualTo [] && { (_originPos distance2D _expected) - (_position distance2D _expected) >= _threshold * 0.5 } }
		}
	};
	// A stationary or recovering mismatch can be retried after one second.
	private _observing = (_since >= 0 && { _now - _since < 1 || { _now - _since < 2 && { _distance >= _origin + 0.4 } } })
		|| { _knownSince >= 0 && { _now - _knownSince < 1 } }
		|| { (_since >= 0 || { _knownSince >= 0 }) && { _now - _away < 1 } && { _away > _progress } };
	private _action = if (_lost || { _observing }) then { "wait" } else { ["normal", "reissue"] select _different };
	[[_start, _issued, _closest, _matched, _since, _progress, _distance, _reference, _origin, _away, _knownSince, _originPos], _lost, _action]
};

// The startup grace protects a stationary accepted moveTo from a duplicate
// order that could survive preemption. A changed plan follows the classifier's
// own grace and observation rules. The controller still caps and spaces retries.
bcombat_fnc_cover_reissue_due = {
	params ["_action", "_leg", "_now", "_progressAt", "_startDistance"];
	if (_action == "wait") exitWith { false };
	if (_action == "reissue") exitWith { true };
	_now - _progressAt >= 3 && { _now - (_leg select 1) >= 3 } && {
		!(_leg select 3) || { _startDistance - (_leg select 2) >= 1.5 }
		|| { (_leg select 6) - _startDistance >= 1.5 } || { _now - (_leg select 0) >= 9.5 }
	}
};

// Only the original reactive leg can schedule a follow-up. A delayed callback may consume only
// its own array, even if another leg failed in the same frame.
bcombat_fnc_cover_retry_schedule = {
	params ["_unit", "_enemy", "_trigger", "_oldPos", ["_wasAttack", false]];
	if !(_trigger in ["incoming fire", "hit"] && { [_unit] call bcombat_fnc_is_ai_unit } && { _wasAttack || { [_unit] call bcombat_fnc_in_engine_attack } }) exitWith {};
	[group _unit] call bcombat_fnc_owner_watch_group;
	private _token = [time + 2.1, group _unit, _enemy, _trigger, _oldPos];
	_unit setVariable ["bcombat_cover_retry", _token];
	// Wait on mission time itself. A CBA delay runs on real time, and a frame adds at most 0.1 s to mission time (VR
	// probe): after one long frame the delay ends too early for anything judged on "time".
	[{ time >= ((_this select 1) select 0) }, bcombat_fnc_cover_retry_check, [_unit, _token]] call CBA_fnc_waitUntilAndExecute;
};

bcombat_fnc_cover_retry_check = {
	params ["_unit", "_token"];
	if (isNull _unit || { !local _unit } || { !((_unit getVariable ["bcombat_cover_retry", []]) isEqualRef _token) }) exitWith {};
	_unit setVariable ["bcombat_cover_retry", nil];
	_token params ["", "_group", "_enemy", "_trigger", "_oldPos"];
	if !(
		group _unit == _group
		&& { time - (_unit getVariable ["bcombat_move_to_cover_checktime", 0]) > 1 }
		&& { [_unit] call bcombat_fnc_is_ai_unit } && { [_unit] call bcombat_fnc_in_engine_attack }
		&& { [_unit] call bcombat_fnc_can_move_to_cover } && { !([_unit] call bcombat_fnc_has_task) }
		&& { [_unit, bcombat_task_prio_cover, "move"] call bcombat_fnc_owner_may_act }
		&& { [_unit, _enemy] call bcombat_fnc_fresh_contact }
	) exitWith {};
	_unit setVariable ["bcombat_evasive_cover", nil];
	[_unit, _enemy, true, true, [], "reconsider", -1, _oldPos] call bcombat_fnc_evasive_cover;
};

// A wounded soldier on his way to cover. The ordinary 10 s fit a soldier who runs. One with wounded legs walks at about
// 1 m/s and is stopped in the open part way. With this on he goes on while he gets nearer (docs/plans/wounded_cover_time.md).
bcombat_cover_wounded_walk_on = true;
// But never longer than the spot is reserved for him (bcombat_fnc_cover_dispatch): 25 s from the start of the task.
bcombat_cover_wounded_max = 25;

// The new time limit once the ordinary one has come, or the same one when it stands. _gainedAt: when he last came half
// a metre nearer than ever before on this move.
bcombat_fnc_cover_wounded_until = {
	params ["_unit", "_until", "_max", "_gainedAt"];
	if (!bcombat_cover_wounded_walk_on || { damage _unit < 0.5 && { (_unit getHitPointDamage "hitLegs") < 0.5 } }) exitWith { _until };
	_until max ((_gainedAt + 2) min _max)
};

// Interrupts the engine's ATTACK: his combat mode to BLUE and back within this unscheduled call. Returns the command
// the ATTACK covered. The caller asks bcombat_fnc_can_interrupt_attack first.
bcombat_fnc_attack_pulse = {
	params ["_unit"];
	private _mode = unitCombatMode _unit;
	_unit setUnitCombatMode "BLUE";
	private _below = currentCommand _unit;
	if (local _unit && { alive _unit && { unitCombatMode _unit == "BLUE" } }) then {
		_unit setUnitCombatMode _mode;
	};
	_below
};

// A doStop alone does not end a moveTo given under the ATTACK. The soldier stands, but the plan stays on the spot, and
// 3 to 7 s later the ATTACK walks him there after all (VR probe, December 2026: 40 of 42 reached it within 20 s, none of 48
// after the pulse). Called before that doStop, so that the ATTACK plans afresh from where he stands. Returns true
// when the ATTACK had covered an order that is not bCombat's: the caller then gives no command.
bcombat_cover_end_leg = true;
bcombat_fnc_cover_end_leg = {
	params ["_unit", "_spot"];
	if (
		!bcombat_cover_end_leg
		|| { ([_unit, "via", ""] call bcombat_fnc_cover_field) != "moveTo" }
		|| { !([_unit] call bcombat_fnc_in_engine_attack) }
		|| { !(((expectedDestination _unit) param [0, []]) isEqualTypeParams [0, 0]) }
		|| { ((expectedDestination _unit) select 0) distance2D _spot > 2.5 }
		|| { !([_unit, _spot, true] call bcombat_fnc_can_interrupt_attack) }
	) exitWith { false };
	private _below = [_unit] call bcombat_fnc_attack_pulse;
	// The doStop that follows clears what may be bCombat's own: the STOP of the hold he was leaving, and the first
	// doMove of this same move. The plan does not tell whose MOVE it is, it reports where he stands.
	private _foreign = !(_below in (["", "STOP"] + bcombat_engine_attack_commands))
		&& { _below != "MOVE" || { !([_unit, "ownMove", false] call bcombat_fnc_cover_field) } };
	[_unit, "attack", ["interrupted", "yielded"] select _foreign, _below, "cover leg ended"] call bcombat_fnc_owner_log;
	_foreign
};

// Only the first planner leg of a fresh reaction can cancel ATTACK.
// After our doMove an uncovered MOVE may be ours or a new order.
// Keep the bounded moveTo fallback then, and for player Engage.
bcombat_fnc_cover_travel = {
	if (canSuspend) exitWith { [bcombat_fnc_cover_travel, _this] call CBA_fnc_directCall };
	params ["_unit", "_pos", ["_stance", "Up"], ["_observation", []], ["_fresh", false], ["_deadline", -1]];

	if ([_unit] call bcombat_fnc_cover_locked) then { [_unit, "walk"] call bcombat_fnc_cover_unpause; };
	private _trigger = [_unit, "trigger", ""] call bcombat_fnc_cover_field;
	private _attack = _trigger != "contact" && { [_unit] call bcombat_fnc_in_engine_attack };
	private _yield = false;
	// On short quiet legs the native attack can find another angle
	// after the trip. Pay its restart cost only for distance, pressure
	// or the existing one-shot reconsideration after confirmed drag.
	if (_attack && { _fresh } && {
		_trigger in ["hit", "reconsider"] || { _trigger == "incoming fire" && {
			(_unit getVariable ["bcombat_suppression_level", 0]) > 25 || { _unit distance2D _pos > bcombat_hop_max_dist }
		} }
	} && { ([_unit] call bcombat_fnc_cover_issued_move) isEqualTo [] }
		&& { [_unit, _pos] call bcombat_fnc_can_interrupt_attack }) then {
		// Restore before issuing anything, in this unscheduled call. No
		// pending write can follow the soldier across locality or a task.
		[_unit] call bcombat_fnc_cover_spend_review;
		private _mode = unitCombatMode _unit;
		private _below = [_unit] call bcombat_fnc_attack_pulse;
		_attack = [_unit] call bcombat_fnc_in_engine_attack;
		// A buried personal MOVE can still report DoNotPlan at the old
		// point. Only an empty command permits a new doMove.
		_yield = !(_below == "" || { _below in bcombat_engine_attack_commands })
			|| { !_attack && { currentCommand _unit != "" } }
			|| { unitCombatMode _unit != _mode || { !([_unit, _pos] call bcombat_fnc_can_interrupt_attack) } };
		[_unit, "attack", ["interrupted", "yielded"] select _yield, _below, "first cover leg"] call bcombat_fnc_owner_log;
	};
	if (_yield) exitWith {
		[_unit, "cover", "abandoned", "none", "order under attack"] call bcombat_fnc_owner_log;
		[_unit, "move"] call bcombat_fnc_owner_release;
		[_unit] call bcombat_fnc_cover_blacklist_release;
		"yield"
	};
	// Both native commands can invoke synchronous observers on issue.
	if (_deadline >= 0) then { _unit setVariable ["bcombat_move_to_cover_checktime", _deadline]; };
	if (_attack) exitWith {
		_unit setVariable ["bcombat_search_move", nil];
		_observation set [0, (expectedDestination _unit) param [0, []]];
		[_unit, _pos, _stance, "moveTo"] call bcombat_fnc_cover_issue_move;
		_unit doWatch (_pos vectorAdd [0, 0, 1.5]);
		_unit moveTo _pos;
		[_unit, "move", ["MOVE", _pos]] call bcombat_fnc_owner_note_issued;
		"moveTo"
	};
	private _past = [];
	((_unit getVariable ["bcombat_task", []]) param [3, []]) params [["_cover", []], ["_threat", objNull]];
	private _meta = _cover param [3, 0];
	// Not a voluntary walk to a position, which has its own arrival.
	if (_meta isEqualType createHashMap && { !(_trigger in ["contact", "position"]) } && { !("sighting" in _meta) }) then {
		_past = [_unit, _pos, _meta getOrDefault ["threatASL", []], _threat] call bcombat_fnc_cover_walk_goal;
	};
	[_unit, _pos, _stance, "doMove", _past] call bcombat_fnc_cover_issue_move;
	[_unit, [_past, _pos] select (_past isEqualTo []), "MOVE"] call bcombat_fnc_owner_move_order;
	"doMove"
};

// Take the movement order and remember how to give it back, just before the first command.
// A Stay has no travel leg. It borrows exactly the same order for its arrival STOP.
bcombat_fnc_cover_take_order = {
	params ["_unit", "_args", "_waypoint"];
	_args params ["_cover", "_threat", "_trigger"];
	private _pos = _cover select 0;
	[_unit] call bcombat_fnc_stop_clear;
	private _previousHold = [_unit] call bcombat_fnc_cover_hold;
	if (_previousHold isEqualTo []) then { _previousHold = [objNull, [], []]; };
	_previousHold params ["_anchor", "_previousCover", "_priorMove"];
	private _sharedRoute = false;
	private _spentPeek = [_unit] call bcombat_fnc_owner_take_peek;
	if (_trigger == "position") then {
		// STOP can still report a formation plan. Carry the recorded
		// return instead of rediscovering one from that transient plan.
		_sharedRoute = ([_unit, "routeGroup", grpNull] call bcombat_fnc_cover_field) == group _unit;
	} else {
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
					_sharedRoute = ([_unit, [_planned, _planMode], _waypoint] call bcombat_fnc_cover_waypoint_alignment) param [1, false];
					if (_spentPeek && { !_sharedRoute }) then {
						_priorMove = [];
						[_unit, "peek", "retired", "none", "cover took over", "initiative"] call bcombat_fnc_owner_log;
					};
				};
			};
			// Free subordinates not in FORMATION PLANNED (e.g., executing leader ATTACK or idle in COMBAT)
			// must still capture their squad leader so cover cleanup never strands them in STOP.
			if (isNull _anchor && { _priorMove isEqualTo [] } && { _unit != leader _unit }) then {
				private _fl = formationLeader _unit;
				_anchor = [leader _unit, _fl] select (!isNull _fl && { alive _fl } && { _fl != _unit });
			};
			// A leader that took cover where its squad halted holds there too, as its own slot; the hand-back
			// (doFollow itself) resumes its waypoint.
			if (isNull _anchor && { _priorMove isEqualTo [] } && { _trigger == "halt" } && { _unit == leader _unit }) then {
				_anchor = _unit;
			};
		};
	};
	private _duty = if (!_spentPeek && { _sharedRoute || { [_unit] call bcombat_fnc_in_formation } }) then {
		_args param [8, []]
	} else { [] };
	[_unit, _anchor, _pos, _priorMove, _sharedRoute, _duty] call bcombat_fnc_cover_claim_move;
	if (!isNull _threat && { bcombat_allow_initiative }) then {
		[_unit,_threat,_unit targetKnowledge _threat] call bcombat_fnc_position_observe;
	};
	[_anchor, _priorMove, _previousCover]
};

// Called unscheduled at startup, then within the first native move or hop. Until that last check passes,
// keep the existing STOP watcher and do not let a fresh movement claim excuse a new STOP or player order.
bcombat_fnc_cover_launch = {
	params ["_unit", "_taskHandle", "_args", "_claim", ["_hopStance", ""]];
	private _live = _unit getVariable "bcombat_task";
	if (!local _unit || { isNil "_live" } || { (_live select 0) isNotEqualTo _taskHandle }) exitWith { false };
	private _pending = (_live select 3) select 7;
	if (_pending isEqualTo []) exitWith { false };
	_args params ["_cover", "_threat", "_trigger", "", "_order", "_fromStop", "_atAdmission"];
	private _pos = _cover select 0;
	private _contact = _trigger == "contact";
	private _ownsStop = [_unit] call bcombat_fnc_cover_owns_stop;
	// Under the lock the claimed STOP was never given, and he still shows whatever command he had.
	private _locked = _ownsStop && { [_unit] call bcombat_fnc_cover_locked };
	private _cmd = currentCommand _unit;
	// Use one live objective for the area check and the return decision.
	private _localGroup = local group _unit;
	private _checkMove = !isNil "_claim" && { _cmd == "MOVE" };
	private _waypoint = if (_checkMove && _localGroup) then {
		group _unit call bcombat_fnc_group_get_waypoint
	} else { [] };
	private _reason = switch (true) do {
		case (!([_unit] call bcombat_fnc_is_ai_unit)): { "ineligible" };
		case (!_localGroup): { "group not local" };
		case (_fromStop && { !_ownsStop });
		case (_cmd == "STOP" && { !_ownsStop });
		case (_ownsStop && { _cmd == "MOVE" } && { !_locked });
		case (!([_unit, _order] call bcombat_fnc_order_intact)): { "new order before launch" };
		case (!([_unit, _pos, _waypoint] call bcombat_fnc_can_move_to_cover)): { "cannot move to cover" };
		case ([_unit] call bcombat_fnc_is_player_led && { _cmd != "STOP" } && { !([_unit] call bcombat_fnc_player_order_free) }): { "player orders" };
		case ((_trigger == "position" || { _trigger == "halt" && { "sighting" in (_cover param [3,createHashMap]) } })
			&& { !([_unit, _threat, _cover] call bcombat_fnc_position_launch) }): { "opening changed" };
		case (_contact && { !([_unit] call bcombat_fnc_in_formation)
			|| { !([_unit, _threat, _pos, formationLeader _unit] call bcombat_fnc_contact_keep) } }): { "contact or formation lost" };
		case (_unit distance _pos <= 1.2): { "already there" };
		// A waypoint edit can precede replanning at the same destination.
		case (_checkMove && { _atAdmission isNotEqualTo [] }): {
			_atAdmission params ["_xy", "_matched"];
			private _now = [_unit, expectedDestination _unit, _waypoint] call bcombat_fnc_cover_waypoint_alignment;
			if (_now isEqualTo [] || { (_now select 0) isNotEqualTo _xy }) exitWith { "" };
			["", "waypoint alignment changed"] select ((_now select 1) != _matched)
		};
		default { "" };
	};
	if (_reason != "") exitWith {
		private _detail = switch (_reason) do {
			case "ineligible": { [_unit] call bcombat_fnc_describe_ineligibility };
			case "cannot move to cover": { [_unit, _pos] call bcombat_fnc_describe_cover_block };
			default { "" };
		};
		if (_detail != "") then { _reason = _detail; };
		[_unit, "cover", "abandoned", "none", _reason] call bcombat_fnc_owner_log;
		if (_ownsStop && { !_locked } && { _cmd != "STOP" } && { !([_unit] call bcombat_fnc_in_engine_attack) }
			&& { !([_unit] call bcombat_fnc_cover_stop_pending) || { !([_unit, _order] call bcombat_fnc_order_intact) } }) then {
			[_unit, "move"] call bcombat_fnc_owner_release;
		};
		[_unit, AGLToASL _pos] call bcombat_fnc_cover_blacklist_release;
		// No walk to stop or rejoin. An older hold still in force follows its ordinary maintenance rules.
		[_unit, _taskHandle, true, false] call bcombat_fnc_task_self_clear;
		false
	};
	if (isNil "_claim") exitWith { true };

	([_unit, _args, _waypoint] call bcombat_fnc_cover_take_order) params ["_anchor", "_priorMove", "_previousCover"];
	private _meta = _cover param [3,createHashMap];
	if (_meta isEqualType createHashMap && { "sighting" in _meta }) then {
		[_unit,_threat,_pos,_meta] call bcombat_fnc_position_depart;
	};
	// A hop commits here. The first native leg can still uncover a
	// private order in this same call, before any travel was issued.
	private _deadline = _pending deleteAt 0;
	if (_hopStance != "" && { _deadline >= 0 }) then { _unit setVariable ["bcombat_move_to_cover_checktime", _deadline]; };
	private _speedCap = getForcedSpeed _unit;
	if (!_contact) then {
		[_unit, "bcombat_task_ai_state", ["TARGET", "AUTOTARGET"], _speedCap < 0, 20] call bcombat_fnc_save_ai_state;
		_unit doWatch objNull;
	};

	if (_hopStance != "") then { [_unit, _hopStance] call bcombat_fnc_cover_note_hop; };
	_claim append [_anchor, _priorMove, _speedCap, !_fromStop && { _previousCover isEqualTo [] }, _deadline];
	if (_trigger == "position" || { _trigger == "halt" && { "sighting" in _meta } }) then {
		_claim pushBack [_taskHandle, [_unit] call bcombat_fnc_cover_hold, _trigger == "halt", getPosATL _unit, (_cover select 2) == 1];
	};
	true
};

// May a follower whose leader runs to cover too make his first direct run at once (docs/plans/leader_rule.md)? false: he
// walks first. A script variable and no setting, so that a benchmark can leave it out.
bcombat_cover_behind_leader = true;
bcombat_fnc_cover_behind_leader_wanted = { bcombat_cover_behind_leader };

// The launch of such a run: with the claim he gets the doMove the walk would begin with. From then on his plan is his own,
// and his leader's leaving does not change it. _given then holds the spot. The task chose this start in scheduled code. If his
// leader has died since, Arma would lose the doMove, and if an ATTACK has begun, it would lie on top of that. Then he runs
// without it, like any other soldier in that state.
bcombat_fnc_cover_launch_ordered = {
	params ["_unit", "", "_args", "", "_stance", "_given"];
	if !(_this call bcombat_fnc_cover_launch) exitWith { false };
	if ([_unit] call bcombat_fnc_is_leaderless || { [_unit] call bcombat_fnc_in_engine_attack }) exitWith { true };
	private _pos = _args select 0 select 0;
	[_unit, _pos, _stance] call bcombat_fnc_cover_issue_move;
	[_unit, _pos, "MOVE"] call bcombat_fnc_owner_move_order;
	_given append _pos;
	true
};

// Leaving first can replace a direct follower's formation plan before it
// starts its own detour. Wait only on the tasks already admitted. Their
// pending arrays empty in place at first issue, even if travel continues.
bcombat_fnc_cover_wait_followers = {
	params ["_unit", "_handle"];
	if (formLeader _unit != _unit || { formationLeader _unit != _unit }
		|| { [_unit] call bcombat_fnc_is_player_led }) exitWith {};

	private _group = group _unit;
	private _direct = {
		params ["_member"];
		local _member && { alive _member } && { group _member == _group }
			&& { formLeader _member == _unit } && { formationLeader _member == _unit }
	};
	private _waiting = [];
	private _until = time + 0.25;
	isNil {
		if (!local _unit || { !alive _unit } || { !local _group }
			|| { ((_unit getVariable ["bcombat_task", []]) param [0, scriptNull]) isNotEqualTo _handle }) exitWith {};
		{
			if (_x == _unit || { !([_x] call _direct) }
				|| { ([_x] call bcombat_fnc_task_get_name) != "bcombat_fnc_task_move_to_cover" }) then { continue };
			private _task = _x getVariable "bcombat_task";
			private _pending = (_task select 3) select 7;
			if (_pending isNotEqualTo []) then { _waiting pushBack [_x, _task select 0, _pending]; };
		} forEach formationMembers _unit;
		if (_waiting isNotEqualTo []) then {
			[_unit, "cover", "waiting", "none", "pending follower"] call bcombat_fnc_owner_log;
		};
	};
	if (_waiting isEqualTo []) exitWith {};
	waitUntil {
		time >= _until || { !local _unit } || { !alive _unit } || { !local _group } || { group _unit != _group }
			|| { ((_unit getVariable ["bcombat_task", []]) param [0, scriptNull]) isNotEqualTo _handle }
			|| { _waiting findIf {
				_x params ["_member", "_original", "_pending"];
				_pending isNotEqualTo [] && { [_member] call _direct }
					&& { ((_member getVariable ["bcombat_task", []]) param [0, scriptNull]) isEqualTo _original }
			} < 0 }
	};
};

bcombat_fnc_task_move_to_cover = {
	params ["_unit", "_task", "_priority", "_args"];
	_args params [["_cover", []], ["_threat", objNull], ["_trigger", ""]];
	private _contact = _trigger == "contact";
	private _transfer = _trigger == "position";
	private _position = _transfer || { _trigger == "halt" && { "sighting" in (_cover param [3,createHashMap]) } };
	private _episode = if (_transfer) then { [_unit, "episode", createHashMap] call bcombat_fnc_cover_field } else { createHashMap };

	// Guards against Arma's asynchronous terminate: if task_clear preempted this script while sleeping,
	// bail immediately without issuing an orphan doMove/doStop or logging on a dead task.
	private _taskHandle = _thisScript;
	private _isCurrentTask = {
		((_unit getVariable ["bcombat_task", []]) param [0, scriptNull]) isEqualTo _taskHandle
	};

	private _pos = _cover select 0;
	private _woundedMax = time + bcombat_cover_wounded_max;
	if (!_contact && { _trigger != "halt" }) then { [_unit, _taskHandle] call bcombat_fnc_cover_wait_followers; };
	private _ready = false;
	isNil { _ready = [_unit, _taskHandle, _args] call bcombat_fnc_cover_launch; };
	if (!_ready) exitWith {};
	private _whyNot = {
		if !([_unit] call bcombat_fnc_is_ai_unit) exitWith { [_unit] call bcombat_fnc_describe_ineligibility };
		[_unit, _pos] call bcombat_fnc_describe_cover_block
	};

	if (bcombat_debug_enable && { 30 in bcombat_debug_levels }) then {
		private _msg = format ["bcombat_fnc_task_move_to_cover() - unit = %1, cover = %2", _unit, _cover];
		[_msg, 30] call bcombat_fnc_debug;
	};

	private _coverMeta = _cover param [3, createHashMap];
	private _hasMetaMap = _coverMeta isEqualType createHashMap;
	private _threatASL = if (_hasMetaMap) then { _coverMeta getOrDefault ["threatASL", []] } else { [] };
	private _coverClass = if (_hasMetaMap) then { _coverMeta getOrDefault ["class", "hard"] } else { "hard" };
	private _coverHeight = if (_hasMetaMap) then { _coverMeta getOrDefault ["height", "full"] } else { "full" };

	// Arrival: on the spot, or near it and already in cover from the threat. A moveTo (under an engine ATTACK)
	// completes or stops short of its point (VR, December 2026: mostly 1.3-2.7 m, once 3.7 m), and nothing can
	// carry the soldier the rest of the way, so completing or standing near the spot is an arrival.
	private _startDist = _unit distance _pos;
	// The last metre of a walk whose goal lies past the spot: empty until he comes within it and is open there, then [goal,
	// end, least distance from the goal, when].
	private _step = [];
	private _isArrived = {
		private _d = _unit distance _pos;
		if (_position) exitWith { _d <= 1.0 };
		if (_step isNotEqualTo [] && { _d <= 2 }) exitWith { true };
		if (
			([_unit, "via", ""] call bcombat_fnc_cover_field) == "moveTo"
			&& {
				(_d <= 2.8 && { moveToCompleted _unit || { vectorMagnitude (velocity _unit) < 0.3 && { _d <= _startDist - 1 } } })
				// It can also complete farther off (VR: 3.7 m): near enough when the cover already hides him there.
				|| { _d <= 4 && { moveToCompleted _unit } && { _threatASL isNotEqualTo [] } && { ([_unit, _threatASL, _threat] call bcombat_fnc_unit_in_cover) select 0 } }
			}
		) exitWith { true };
		if (_threatASL isNotEqualTo []) then {
			_d <= 1.0 || { _d <= 2.2 && { ([_unit, _threatASL, _threat] call bcombat_fnc_unit_in_cover) select 0 } }
		} else {
			_d <= 2.0
		}
	};
	// A direct hop stops near the spot once the cover hides him at his running height from a known enemy: the
	// protection the next close pass tests before it lets him stay (bcombat_fnc_evasive_cover). Without a placed
	// enemy (an uncertain fire bearing or no threat point) the hop runs on to the spot instead of braking early on
	// a noisy bearing's edge; hop_tick brakes one slide short of the spot when this test stays false (e.g. low cover).
	private _knownThreat = false;
	if (!isNull _threat && { _threatASL isNotEqualTo [] }) then {
		([_unit, _threat] call bcombat_fnc_get_threat_anchor) params ["_hasA", "_aASL", "_aErr"];
		_knownThreat = _hasA && { _aErr <= (2 max (0.2 * ((getPosASL _unit) distance2D _aASL))) };
	};
	private _hopArrival = {
		params ["_u", "_dest", "_tASL", "_t"];
		// The height he runs at now. His plan may have been made anew since the task chose it.
		private _height = [1.45, 1.0] select (((_u getVariable ["bcombat_hop", createHashMap]) getOrDefault ["stance", ""]) == "Middle");
		(_u distance _dest) <= 2.2 && { ([getPosASL _u, _height, _tASL, _u, _t] call bcombat_fnc_close_cover_probe) select 0 }
	};

	if !(call _isCurrentTask) exitWith {};
	// Populated once, on actual first issue. The hop handoff and task use the same anchor and return order.
	private _claim = [];
	private _carryOn = {
		!_position || { [_unit, _threat, _pos, _claim select 5] call bcombat_fnc_position_travel_intact }
	};

	// Direct hops (lib/hop.sqf), which the engine's movement planner cannot hold under fire. A short
	// clear move runs whole as a hop, straight or around a corner. A longer one under fire first launches out of the
	// fire zone with a hop along the line to the cover. The doMove after either hands its last metres to a hop if it
	// is held or under fire near the cover (the snap, below). Whatever a hop does not finish, doMove takes on from
	// where it stopped.
	// A hop into the cover ends where the doMove would, once in cover, not deeper at the spot: running on to the spot
	// itself left soldiers behind full cover seeing nothing to shoot (A/B 8928ca94).
	private _hopArriveArgs = {
		if (!_knownThreat || { _position }) exitWith { [] };
		[_hopArrival, [_pos, _threatASL, _threat]]
	};
	// Synchronous unscheduled handoff invoked inside hop_end right BEFORE MOVE is restored, eliminating
	// both the 0.05 s gap where an old formation/attack order can tug the unit back and Arma's stale-spline
	// teleport when MOVE wakes up over an unreplaced doMove (VR probe, December 2026).
	private _hopOnEnd = {
		params ["_u", "_res", "_p", "_tASL", "_t", "_claim", "_ho", "_position"];
		if (_position && { !([_u, _t, _p, _claim select 5] call bcombat_fnc_position_travel_intact)
			|| { !([_u, _p, true] call bcombat_fnc_owner_move_intact) } }) exitWith { false };
		_claim params ["_anc", "_pMove"];
		if (_res in ["order", "remote", "dead", "not eligible", "cannot reposition", "cover ended", "vehicle"]) exitWith { false };
		if !([_u] call bcombat_fnc_is_ai_unit && { [_u, _p] call bcombat_fnc_can_move_to_cover }) exitWith { false };
		private _d = _u distance _p;
		private _arr = if (_tASL isNotEqualTo []) then {
			_d <= 1.0 || { !_position && { _d <= 2.2 } && { ([_u, _tASL, _t] call bcombat_fnc_unit_in_cover) select 0 } }
		} else {
			_d <= 2.0
		};
		private _unled = [_u] call bcombat_fnc_cover_unled;
		if (_arr) exitWith {
			if (!isNull _anc || { _pMove isNotEqualTo [] }) exitWith {
				if (_unled) then { [_u, _p] call bcombat_fnc_cover_lock; } else { [_u, _p, "STOP"] call bcombat_fnc_owner_move_order; };
				_ho set [0, "stop"];
				true
			};
			false
		};
		// Nobody leads the squad, so no doMove takes him on from here. One given before the leader fell goes on by itself.
		// Otherwise he stands for the next hop.
		if (_unled && { !([_u] call bcombat_fnc_in_engine_attack) }) exitWith {
			private _own = ([_u] call bcombat_fnc_cover_issued_move) isNotEqualTo [] && { currentCommand _u == "MOVE" }
				&& { [_u, _p] call bcombat_fnc_owner_move_intact };
			if (!_own) then { [_u, _p, "brake"] call bcombat_fnc_cover_lock; };
			_ho set [0, ["again", "move"] select _own];
			true
		};
		// Keep crouched on a short post-launch/fallback leg (<= 12 m) to avoid a ~1.4 s stand-up freeze in the open.
		private _stance = ["Middle", "Up"] select (_d > 12 || { stance _u == "PRONE" });
		_u setUnitPosWeak _stance;
		_u setVariable ["bcombat_stance", _stance];
		private _via = [_u, _p, _stance, _ho select 1, _claim select 3] call bcombat_fnc_cover_travel;
		if (_via == "yield") exitWith { _ho set [0, "yield"]; false };
		_ho set [0, "move"];
		true
	};
	private _planBefore = [[]];
	private _hopHandoff = ["", _planBefore];
	// True while nobody leads the squad and only hops can bring him to his cover. Under an ATTACK a moveTo still can.
	private _unled = { [_unit] call bcombat_fnc_cover_unled && { !([_unit] call bcombat_fnc_in_engine_attack) } };
	// Runs a hop to its end. Returns [how it ended, or "" if it did not start; why it did not start].
	// _next marks a further hop of a soldier whose squad has no leader. He holds the claim and stands under the lock.
	private _runHop = {
		params ["_plan", "_arrive", "_kind", ["_ownMoveDest", []], ["_next", false]];
		// A first hop still carries the formation plan, and that changes when his leader leaves for cover too. So he needs a
		// destination of his own before it does. A later snap already has one. Without a squad leader Arma takes no order.
		private _behind = _ownMoveDest isEqualTo [] && { !_next } && { _trigger != "halt" } && { [_unit] call bcombat_fnc_in_formation }
			&& { !([_unit] call bcombat_fnc_is_player_led) } && {
				private _parent = formationLeader _unit;
				!isNull _parent && { local _parent } && { alive _parent }
					&& { _parent == formLeader _unit } && { group _parent == group _unit }
					&& { [_parent] call bcombat_fnc_cover_moving }
			};
		private _walkFirst = _behind && { !(call _unled) };
		// With a doMove to the spot as he starts he keeps his plan whatever his leader does, and runs. Otherwise the walk gives it.
		private _ownFirst = _walkFirst && { [_unit] call bcombat_fnc_cover_behind_leader_wanted };
		if (_walkFirst && { !_ownFirst }) exitWith { ["", "leader moving to cover"] };
		if (_behind) then { _kind = _kind + ([" past the man ahead", " behind the leader"] select _ownFirst); };
		_hopHandoff set [0, ""];
		private _onEnd = [_hopOnEnd, [_pos, _threatASL, _threat, _claim, _hopHandoff, _position]];
		private _given = [];
		private _onStart = if (_ownMoveDest isEqualTo []) then {
			if (_next) exitWith { [{ params ["_u"]; [_u, "next hop"] call bcombat_fnc_cover_unpause; true }, [_unit]] };
			private _launch = [_unit, _taskHandle, _args, _claim, _plan get "stance"];
			if (_ownFirst) then { [bcombat_fnc_cover_launch_ordered, _launch + [_given]] } else { [bcombat_fnc_cover_launch, _launch] }
		} else {
			if (_position) then {
				[{
					_this params ["_u", "", "_p"];
					_this call bcombat_fnc_position_travel_intact && { [_u, _p, true] call bcombat_fnc_owner_move_intact }
						&& { [_u, _p] call bcombat_fnc_can_move_to_cover }
				}, [_unit, _threat, _pos, _claim select 5]]
			} else { [] }
		};
		// What his last stride is chosen against. A launch does not end at the cover, and a voluntary position has its own arrival.
		if (_threatASL isNotEqualTo [] && {
			"kneel" in _plan || { "takeover" in _plan }
				|| { !_position && { !(_plan getOrDefault ["launch", false]) } && { [_unit] call bcombat_fnc_hop_screen_wanted } }
		}) then { _plan set ["screen", [_threatASL, _threat]]; };
		if (_ownFirst) then { _plan set ["ordered", _given]; };
		private _hop = [_unit, _plan, _arrive, _ownMoveDest, _onEnd, _onStart] call bcombat_fnc_hop_start;
		if ((_hop get "result") == "launch veto") exitWith { ["launch veto", ""] };
		// Only a hop without a start was refused. One that started can have ended before its caller resumes, and if that was for
		// an order, nobody may go on with the walk.
		if !("start" in _hop) exitWith { ["", _hop get "result"] };
		if !(call _isCurrentTask) exitWith { ["cover ended", ""] };
		private _legs = ["", ", corner"] select (count (_plan get "path") > 1);
		if ("takeover" in _hop) then { _legs = ", from motion"; };
		[_unit, "cover", "moving", "direct hop", format ["%1 m%2%3", round (_plan get "dist"), _kind, _legs]] call bcombat_fnc_owner_log;
		if ((_hop get "result") != "") exitWith { [_hop get "result", ""] };
		waitUntil {
			sleep 0.05;
			// Its handler is lost, and with it MOVE and his speed. Asked and ended in one step, so that no frame of a handler
			// that comes back falls in between. An order goes first, as at any end of a hop, also one the handler had
			// already seen: he may since have slid to where it no longer shows.
			isNil {
				if !([_hop] call bcombat_fnc_hop_silent) exitWith {};
				[_unit, "cover", "moving", "none", "direct hop fell silent, ended by the task"] call bcombat_fnc_owner_log;
				private _ordered = (_hop get "braking") == "order" || { [_unit, _hop] call bcombat_fnc_hop_order_replaced };
				[_unit, ["fell silent", "order"] select _ordered] call bcombat_fnc_hop_stop;
			};
			(_hop get "result") != "" || { !(call _carryOn) } || { !([_unit, _pos] call bcombat_fnc_can_move_to_cover) }
				|| { _contact && { !([_unit, _threat, _pos, _claim select 0] call bcombat_fnc_contact_keep) } }
		};
		if ((_hop get "result") == "") then { [_unit, "cannot reposition"] call bcombat_fnc_hop_stop; };
		[_hop get "result", ""]
	};
	// Keep the original slot, even when a leader has already moved towards cover.
	private _haltArea = if (_trigger == "halt" && { bcombat_dev_body && { bcombat_route_bypass } }) then {
		[_unit, "hold"] call bcombat_fnc_leash_area
	} else { [] };
	private _askRoute = {
		if (bcombat_dev_body && { bcombat_route_bypass && { bcombat_allow_driven_movement } } && { !_position && { !_contact } }
			&& { _cover select 2 == 2 } && { _trigger != "halt" || { _haltArea isNotEqualTo [] } }) exitWith {
			[_unit, _pos, [_threatASL, _threat, _haltArea]] call bcombat_fnc_route_request
		};
		[_unit, _pos] call bcombat_fnc_route_request
	};
	private _routePlan = {
		private _request = createHashMap;
		private _until = time + bcombat_route_answer_time;
		waitUntil {
			_request = call _askRoute;
			(_request get "points") isNotEqualTo [] || { (_request get "why") != "" } || { time >= _until }
		};
		private _plan = [_unit, _pos, "", -1, true, false, _request] call bcombat_fnc_hop_probe;
		if ((_request get "points") isEqualTo [] && { (_plan get "why") == "" }) then { _plan set ["why", "no route"]; };
		_plan
	};
	private _hopResult = "";
	private _hopWhy = ["indoor", "disabled"] select _contact;
	private _braked = "";
	private _launched = false;
	// Already in cover near the spot: the doMove path, which arrives at once, as before hops.
	if (call _isArrived) then { _hopWhy = "in cover"; };
	if (!_contact && { (_cover select 2) != 1 } && { _hopWhy != "in cover" }) then {
		// A clear screened stretch can be traversed as a single guarded
		// stride. No long corner search or change to reactive movement.
		private _plan = if (_position && { _startDist > bcombat_hop_max_dist } && { _startDist <= 40 }) then {
			private _gait = ["crouch","upright"] select (_coverMeta getOrDefault ["engage",""] == "Up");
			[_unit,_pos,_gait,40,false] call bcombat_fnc_hop_probe
		} else { [_unit, _pos, "", -1, true, false, createHashMap, true] call bcombat_fnc_hop_probe };
		_hopWhy = _plan get "why";
		// No order slows him down, and the hop neither joins his run nor takes him over (bcombat_fnc_hop_takeover_wanted): the
		// spot lies ahead of him, or his stride is none of those the stop was measured in. The cap brakes him first.
		// Only where a stand can help: his motion alone spoke against the hop, or a route may answer, which he can follow from
		// rest only. Whoever is refused for another reason keeps his pace.
		private _mended = _hopWhy == "no room to blend" || { bcombat_allow_steady_travel && { _hopWhy in ["too far", "obstacle", "low obstacle"] } };
		if (_mended && { vectorMagnitude velocity _unit >= bcombat_hop_moving_speed } && { call _unled }) then {
			isNil { if (call _isCurrentTask) then { [_unit, _pos, "brake"] call bcombat_fnc_cover_lock; }; };
			private _until = time + 1.5;
			waitUntil { sleep 0.05; time >= _until || { vectorMagnitude velocity _unit < 0.5 } || { !(call _isCurrentTask) } };
			_plan = [_unit, _pos] call bcombat_fnc_hop_probe;
			_hopWhy = _plan get "why";
			_braked = " braked";
		};
		if (_hopWhy == "") then {
			([_plan, call _hopArriveArgs, _braked] call _runHop) params ["_ended", "_notStarted"];
			_hopResult = _ended;
			if (_ended == "") then { _hopWhy = _notStarted; };
		};
	};
	// Under fire the whole way is one hop where a route is known. A launch followed by a doMove stops him in the open
	// between the two, and the engine may then take the long way round (VR probe).
	if !(call _isCurrentTask) exitWith {};
	if (
		_hopResult == "" && { _trigger == "incoming fire" || { call _unled } } && { bcombat_allow_steady_travel }
		&& { _hopWhy in ["too far", "obstacle", "low obstacle"] }
	) then {
		private _plan = call _routePlan;
		if ((_plan get "why") == "") then {
			([_plan, call _hopArriveArgs, _braked + " route"] call _runHop) params ["_ended"];
			_hopResult = _ended;
		};
	};
	// A clear launch also helps a voluntary walk leave STOP along
	// the shelter instead of taking a long detour out of its lee.
	if !(call _isCurrentTask) exitWith {};
	if (
		_hopResult == ""
		&& { _trigger == "incoming fire" || { _position && { _cover select 2 != 1 } } }
		&& { _hopWhy in ["too far", "obstacle", "low obstacle", "indoor", "destination", "destination occupied", "water", "slope", "height"] }
		&& { _unit distance2D _pos >= (bcombat_hop_launch_dists select -1) + bcombat_hop_launch_rest }
		// A launch counts on the doMove after it.
		&& { !(call _unled) }
	) then {
		private _plan = [_unit, _pos] call bcombat_fnc_hop_launch_probe;
		if ((_plan get "why") == "") then {
			([_plan, [], " launch"] call _runHop) params ["_ended", "_notStarted"];
			_hopResult = _ended;
			_launched = _ended != "";
		};
	};

	// Nobody leads the squad: a hop that fell short is followed by another, and nothing else can take him on.
	private _hops = 1;
	while {
		_hops < bcombat_leaderless_hops && { (_hopHandoff select 0) == "again" } && { _hopResult != "order" }
			&& { call _isCurrentTask } && { call _unled } && { [_unit, _pos] call bcombat_fnc_can_move_to_cover }
	} do {
		_hops = _hops + 1;
		private _plan = [_unit, _pos] call bcombat_fnc_hop_probe;
		if (bcombat_allow_steady_travel && { (_plan get "why") in ["too far", "obstacle", "low obstacle"] }) then { _plan = call _routePlan; };
		_hopWhy = _plan get "why";
		if (_hopWhy != "") exitWith {};
		([_plan, call _hopArriveArgs, " next", [], true] call _runHop) params ["_ended", "_notStarted"];
		if (_ended == "") exitWith { _hopWhy = _notStarted; };
		_hopResult = _ended;
	};
	if (
		call _isCurrentTask && { !(_hopResult in ["launch veto", "order"]) } && { !((_hopHandoff select 0) in ["stop", "move", "yield"]) }
			&& { call _unled }
	) then {
		isNil {
			if (call _isArrived) exitWith {
				// He stands in it already.
				if (_claim isEqualTo [] && { !([_unit, _taskHandle, _args, _claim] call bcombat_fnc_cover_launch) }) exitWith {};
				if (!isNull (_claim select 0) || { (_claim select 1) isNotEqualTo [] }) then {
					[_unit, _pos] call bcombat_fnc_cover_lock;
					_hopHandoff set [0, "stop"];
				};
				if (_hopResult == "") then { _hopResult = "in place"; };
			};
			[_unit, "cover", "abandoned", "none", format ["nobody leads, no hop (%1)", [_hopWhy, _hopResult] select (_hopWhy == "")]] call bcombat_fnc_owner_log;
			if (_claim isNotEqualTo []) then {
				[_unit, "move"] call bcombat_fnc_owner_release;
				[_unit] call bcombat_fnc_cover_blacklist_release;
			} else {
				// An older hold stays under its own rules.
				[_unit, AGLToASL _pos] call bcombat_fnc_cover_blacklist_release;
			};
			[_unit, _taskHandle, true, false] call bcombat_fnc_task_self_clear;
		};
	};
	if !(call _isCurrentTask) exitWith {};
	if (_hopResult == "launch veto") exitWith {};
	if ((_hopHandoff select 0) == "yield") exitWith {
		[_unit, _taskHandle, true, false] call bcombat_fnc_task_self_clear;
	};
	if (_hopResult == "order") exitWith {
		[_unit, "cover", "abandoned", "none", "order replaced"] call bcombat_fnc_owner_log;
		[_unit, "move"] call bcombat_fnc_owner_release;
		[_unit] call bcombat_fnc_cover_blacklist_release;
		[_unit, _thisScript] call bcombat_fnc_task_self_clear;
	};

	// A hop refusal still permits native travel. Validate the fallback at its own issue, including moveTo.
	private _travelStarted = false;
	private _canReissue = {
		!_position || { call _carryOn && { [_unit, _pos] call bcombat_fnc_can_move_to_cover }
			&& { [_unit, _pos, true] call bcombat_fnc_owner_move_intact }
			&& { !_travelStarted || { currentCommand _unit != "STOP" } } }
	};
	private _travelSpeed = {
		isNil {
			if (!_contact && { (_claim select 2) < 0 } && { getForcedSpeed _unit == (_claim select 2) }
				&& { call _canReissue }) then { _unit forceSpeed 20; };
		};
	};
	if (_hopResult == "") then {
		isNil {
			if !([_unit, _taskHandle, _args, _claim] call bcombat_fnc_cover_launch) exitWith {};
			_travelStarted = currentCommand _unit != "STOP";
			private _via = [_unit, _pos, "Up", _planBefore, _claim select 3, _claim select 4] call bcombat_fnc_cover_travel;
			if (_via == "yield") exitWith {
				[_unit, _taskHandle, true, false] call bcombat_fnc_task_self_clear;
			};
			call _travelSpeed;
		};
	};
	if (_claim isEqualTo [] || { !(call _isCurrentTask) }) exitWith {};
	_claim params ["_anchor", "_priorMove"];

	private _droppedMove = false;
	private _ownsMove = true;
	private _travelUntil = -1;
	// A hop may stop short of the spot yet in its cover; one that did not start leaves the soldier where he was.
	private _reached = _hopResult != "" && { (_hopHandoff select 0) == "stop" || { call _isArrived } };
	private _canFinish = call _carryOn && { _hopResult == "" || { [_unit] call bcombat_fnc_is_ai_unit && { [_unit, _pos] call bcombat_fnc_can_move_to_cover } } };
	// A positioning hop that ran must explicitly hand off. An absent
	// handoff is a veto, even if the original permission comes back.
	if (_position && { _hopResult != "" && { (_hopHandoff select 0) == "" } }) then { _canFinish = false; };
	private _snapOrder = false;
	private _attackTook = false;
	private _reasserts = 0;
	private _reassertNext = 0;
	private _moveToAt = time;
	private _moveToExtra = false;
	private _moveToShort = false;
	private _dragged = false;
	private _diverted = false;
	private _checkRoute = _position && { _startDist > 10 && { (_cover select 2) != 1 } };
	private _leg = [];
	private _startDistance = 0;
	// After a travel leg went out: a moveTo restarts its clocks, and the move gets its extra start-up time once.
	private _noteTravel = {
		if (([_unit, "via", ""] call bcombat_fnc_cover_field) == "moveTo") then {
			_moveToAt = time;
			private _distance = _unit distance2D _pos;
			_startDistance = _distance;
			_leg = [time, time, _distance, false, -1, time, _distance];
			if (!_moveToExtra) then {
				_moveToExtra = true;
				_travelUntil = _travelUntil + bcombat_cover_attack_extra_time;
			};
		};
	};
	// Within a metre of the spot he has arrived. But where Arma walks him past it and he is still open, he goes on until the
	// cover hides him, he comes no nearer to the goal, or the time is up. Then he stops where he is, as he always did.
	private _orderTook = false;
	private _walkOn = {
		private _goal = [_unit, "past", []] call bcombat_fnc_cover_field;
		if (_goal isEqualTo [] || { [_unit] call bcombat_fnc_in_engine_attack }) exitWith { false };
		private _left = _unit distance2D _goal;
		if (_step isEqualTo []) then {
			if (_unit distance2D _pos > 1 || { currentCommand _unit != "MOVE" }) exitWith {};
			if ([_unit, getPosASL _unit, _threatASL, _threat] call bcombat_fnc_cover_shoulders_hidden) exitWith {};
			_step = [_goal, time + bcombat_cover_step_time, _left, time];
			[_unit, "cover", "moving", "none", "last metre, still open"] call bcombat_fnc_owner_log;
		};
		if (_step isEqualTo []) exitWith { false };
		if (_left <= (_step select 2) - 0.2) then { _step set [2, _left]; _step set [3, time]; };
		// Arma ends its own move 1 m from the goal or nearer (VR probe, 156 moves), and beside an obstacle, on a slope, up to
		// 1.7 m from it. Gone before that, somebody took it, as a doFollow does. In the frame of an end of its own Arma still
		// names the goal, while a doFollow clears the plan at once (VR probe). So from here on it is looked at on every frame.
		if (currentCommand _unit == "") exitWith {
			(expectedDestination _unit) params [["_plan", []], ["_mode", ""]];
			_orderTook = _unit distance2D _goal > 1.05 && { _mode != "DoNotPlan" || { _plan isEqualTo [] } || { _plan distance2D _goal > 0.5 } };
			false
		};
		time < (_step select 1) && { time - (_step select 3) < bcombat_cover_step_stall }
			&& { !([_unit, getPosASL _unit, _threatASL, _threat] call bcombat_fnc_cover_shoulders_hidden) }
	};
	if (!_reached && { _canFinish }) then {
		_travelUntil = time + ([10, 20 + random 10] select ((_cover select 2) == 1));
		if (_position) then {
			_travelUntil = time + 6 + 0.5 * _startDist;
			if (_transfer) then { _travelUntil = _travelUntil min ((_episode get "limits") select 1); };
		};
		private _moveObserved = false;
		if (_hopResult != "") then {
			_travelStarted = currentCommand _unit != "STOP";
			if (!_position && { (_hopHandoff select 0) != "move" }) then {
				private _moveStance = ["Up", "Middle"] select (_unit distance _pos <= 12 && { stance _unit != "PRONE" });
				if (_moveStance == "Up") then {
					_unit setUnitPosWeak "Up";
					_unit setVariable ["bcombat_stance", "Up"];
				};
				[_unit, _pos, _moveStance, _planBefore] call bcombat_fnc_cover_travel;
			} else {
				_moveObserved = currentCommand _unit == "MOVE";
			};
		};
		// The decision log says why this move did not hop, or how the hop before it ended.
		private _moveReason = switch (true) do {
			case (_launched): { format ["%1 m after launch (%2)", round (_unit distance2D _pos), _hopResult] };
			case (_hopResult != ""): { format ["%1 m after hop (%2)", round (_unit distance2D _pos), _hopResult] };
			case (_hopWhy in ["disabled", "too far", "too short", "indoor", "in cover"]): { format ["%1 m", round (_unit distance2D _pos)] };
			default { format ["%1 m, no hop (%2)", round (_unit distance2D _pos), _hopWhy] };
		};
		[_unit, "cover", "moving", [_unit, "via", "doMove"] call bcombat_fnc_cover_field, _moveReason] call bcombat_fnc_owner_log;
		if (_hopResult != "") then { call _travelSpeed; };
		// A moveTo starts later than a doMove (bcombat_fnc_cover_travel): give it the extra start-up time.
		call _noteTravel;

		// The snap: near the cover, a doMove that makes no headway after its start-up, or that is under
		// fire (where the planner holds it), hands the rest to a hop into the cover. Once per move: a snap that does
		// not arrive leaves the doMove to finish. After a launch, give doMove longer to accelerate before snapping,
		// and never hijack a fast-moving sprint unless already facing toward the hop's first leg (avoids dead stops).
		private _snapUsed = _contact || !bcombat_allow_driven_movement || { (_cover select 2) == 1 };
		private _snapDelay = [1.5, 2.5] select _launched;
		private _snapNext = 0;
		private _snapTries = 0;
		private _snapPlan = createHashMap;
		private _issuedAt = time;
		private _progPos = getPosASL _unit;
		private _progT = time;
		// The engine can also hold him farther out, or behind a corner: a hop along a route it does not plan.
		private _routeTries = [0, bcombat_route_tries] select bcombat_allow_steady_travel;
		private _routeNext = 0;
		private _stepped = false;
		private _nearest = _unit distance2D _pos;
		private _gainedAt = time;
		private _travelling = true;
		while { _travelling } do {
			_travelling = false;
			waitUntil {
				if (_step isEqualTo []) then { sleep 0.1; };
				if (!(call _isCurrentTask) || { !local _unit } || { !alive _unit }) exitWith { true };
				if (_contact && { (_args select 2) != "contact" }) then {
					_contact = false;
					_trigger = _args select 2;
					_threat = _args select 1;
					_threatASL = _coverMeta get "threatASL";
				};
				if (currentCommand _unit == "MOVE") then {
					_travelStarted = true;
					_moveObserved = true;
				};
				if (_unit distance2D _progPos >= 0.4) then {
					// A soldier ordered while walking the other way first has to stop and turn round.
					if (_unit distance2D _pos < _progPos distance2D _pos) then { _stepped = true; };
					_progPos = getPosASL _unit;
					_progT = time;
				};
				private _left = _unit distance2D _pos;
				if (_left <= _nearest - 0.5) then { _nearest = _left; _gainedAt = time; };
				if (time >= _travelUntil && { !_position } && { !_contact } && { (_cover select 2) != 1 }) then {
					_travelUntil = [_unit, _travelUntil, _woundedMax, _gainedAt] call bcombat_fnc_cover_wounded_until;
				};
				private _done = !([_unit] call bcombat_fnc_is_ai_unit) || { !(call _carryOn) }
					|| { _contact && { !([_unit, _threat, _pos, _anchor] call bcombat_fnc_contact_keep) } }
					|| { !([_unit, _pos] call bcombat_fnc_can_move_to_cover) }
					|| { !([_unit, _pos, !_contact] call bcombat_fnc_owner_move_intact) }
					|| { _travelStarted && { currentCommand _unit == "STOP" } }
					|| { _moveObserved && { currentCommand _unit == "" } && { _step isEqualTo [] } }
					|| { time >= _travelUntil }
					|| { (_step isNotEqualTo [] || { call _isArrived }) && { !(call _walkOn) } };
				// A native path can go far sideways while still getting
				// closer to the goal. Stop paying for a different crossing.
				if (!_done && { _checkRoute } && { time - _issuedAt >= 1.5 }
					&& { [(_claim select 5) select 3, _pos, getPosATL _unit] call bcombat_fnc_position_diverted }) then {
					_diverted = true;
					_done = true;
				};
				// An engine ATTACK given during a doMove buries it and the soldier stands; the move goes on
				// as a moveTo.
				if (!_done && { !_contact } && { ([_unit, "via", ""] call bcombat_fnc_cover_field) == "doMove" } && { [_unit] call bcombat_fnc_in_engine_attack }) then {
					_attackTook = true;
					_done = true;
				};
				// A moveTo that failed, or that completed short with no re-issue left (none comes once the ATTACK is gone),
				// will not get him there: end the move rather than leave him standing in the open until the deadline.
				if (
					!_done && { ([_unit, "via", ""] call bcombat_fnc_cover_field) == "moveTo" } && { time - _moveToAt >= 1 }
					&& {
						moveToFailed _unit
						|| { moveToCompleted _unit && { _reasserts >= bcombat_cover_attack_reasserts || { !([_unit] call bcombat_fnc_in_engine_attack) } } }
					}
				) then {
					_moveToShort = true;
					_done = true;
				};
				// One observation drives both the bounded reissue and the terminal classification.
				private _active = !_done && { ([_unit, "via", ""] call bcombat_fnc_cover_field) == "moveTo" }
					&& { [_unit] call bcombat_fnc_in_engine_attack };
				private _action = "normal";
				if (!_done && { _leg isNotEqualTo [] }) then {
					([
						_leg, time, _unit distance2D _pos, _pos, _planBefore select 0, (expectedDestination _unit) param [0, []],
						_active, bcombat_cover_attack_drag, getPosATL _unit
					] call bcombat_fnc_cover_leg_sample) params ["_next", "_lost", "_recommendation"];
					_leg = _next;
					_action = _recommendation;
					if (_lost) then { _dragged = true; _done = true; };
				};
				if (
					!_done && { _active } && { time >= _reassertNext } && { _reasserts < bcombat_cover_attack_reasserts }
					&& {
						[_unit, _pos] call bcombat_fnc_cover_plan_left
						|| { [_action, _leg, time, _progT, _startDistance] call bcombat_fnc_cover_reissue_due }
					}
				) then {
					_reasserts = _reasserts + 1;
					_reassertNext = time + 1.5;
					_moveToAt = time;
					_leg set [1, time];
					_leg set [4, -1];
					_leg set [10, -1];
					isNil {
						if !(call _canReissue) exitWith { _done = true; };
						_unit doWatch (_pos vectorAdd [0, 0, 1.5]);
						_unit moveTo _pos;
						if (_reasserts == 1) then {
							[_unit, "cover", "moving", "moveTo", "given again"] call bcombat_fnc_owner_log;
						};
					};
				};
				if (
					!_done && { !_snapUsed } && { _step isEqualTo [] } && { time >= _snapNext }
					&& { time - _issuedAt >= _snapDelay }
					&& { _unit distance2D _pos <= bcombat_hop_snap_dist }
					&& {
						private _stalled = time - _progT >= 1.0;
						private _underFire = time - (_unit getVariable ["bcombat_suppression_time", -1e6]) <= 2;
						private _slow = vectorMagnitude (velocity _unit) < 2.2;
						_stalled || { (_underFire || { _position && { _startDist > 10 } }) && { _slow || { time - _progT >= 0.5 } || { abs ((((_unit getDir _pos) - (getDir _unit) + 540) mod 360) - 180) <= 35 } } }
					}
				) then {
					_snapNext = time + 0.5;
					_snapTries = _snapTries + 1;
					if (_snapTries >= 4) then { _snapUsed = true; };
					// A soldier already running fast only takes a straight snap (no mid-sprint corner search);
					// a slowed or stalled soldier may round a corner to get unstuck.
					private _slowOrStalled = time - _progT >= 0.5 || { vectorMagnitude (velocity _unit) < 2.2 };
					private _plan = [_unit, _pos, "", -1, _slowOrStalled] call bcombat_fnc_hop_probe;
					if ((_plan get "why") == "") then {
						private _leg0 = (_plan get "path") select 0;
						private _legDiff = abs ((((_unit getDir _leg0) - (getDir _unit) + 540) mod 360) - 180);
						if (_slowOrStalled || { _legDiff <= 35 }) then {
							_snapPlan = _plan;
							_done = true;
						};
					};
				};
				if (!_done && { _routeTries > 0 } && { _step isEqualTo [] } && { time >= _routeNext }) then {
					private _wait = [bcombat_route_first_wait, bcombat_route_wait] select _stepped;
					// "behaviour" also shows the alarm Arma itself raises for the squad. "combatBehaviour" on him shows only orders.
					if (behaviour _unit != "COMBAT") then { _wait = bcombat_route_quiet_wait; };
					private _held = time - _progT;
					// Ask a little ahead: the route takes a moment.
					if (_held < _wait - 0.4) exitWith {};
					private _request = call _askRoute;
					if (_held < _wait || { (_request get "points") isEqualTo [] }) exitWith {};
					if (_position && { ((_request get "points") findIf { [(_claim select 5) select 3, _pos, ASLToATL _x] call bcombat_fnc_position_diverted }) >= 0 }) exitWith { _routeTries = 0; };
					private _plan = [_unit, _pos, "", -1, true, false, _request] call bcombat_fnc_hop_probe;
					if ((_plan get "why") == "") then {
						_routeTries = _routeTries - 1;
						_snapPlan = _plan;
						_done = true;
					} else { _routeNext = time + 0.3; };
				};
				_done
			};
			if (_attackTook) then {
				_attackTook = false;
				isNil {
					if !(call _canReissue) exitWith {};
					[_unit, _pos, [_unit, "moveStance", "Up"] call bcombat_fnc_cover_field, _planBefore] call bcombat_fnc_cover_travel;
					_travelling = true;
				};
				if (!_travelling) exitWith {};
				[_unit, "cover", "moving", "moveTo", format ["%1 m, engine attack", round (_unit distance2D _pos)]] call bcombat_fnc_owner_log;
				call _noteTravel;
				_moveObserved = false;
				_progPos = getPosASL _unit;
				_progT = time;
			};
			if (count _snapPlan > 0) then {
				private _plan = _snapPlan;
				private _along = "route" in _plan;
				if (!_along) then { _snapUsed = true; };
				_routeNext = time + bcombat_route_retry;
				_snapPlan = createHashMap;
				([_plan, call _hopArriveArgs, [" snap", " route"] select _along, _pos] call _runHop) params ["_ended", "_notStarted"];
				if !(call _isCurrentTask) exitWith {};
				if (_ended == "order") exitWith { _snapOrder = true; };
				if (_ended == "") then {
					// It did not start after all: the doMove carries on.
					_travelling = true;
				} else {
					_hopResult = _ended;
					if ((_hopHandoff select 0) == "move") then {
						[_unit, "cover", "moving", [_unit, "via", "doMove"] call bcombat_fnc_cover_field, format ["%1 m after hop (%2)", round (_unit distance2D _pos), _ended]] call bcombat_fnc_owner_log;
						call _noteTravel;
						call _travelSpeed;
						_travelStarted = currentCommand _unit != "STOP";
						_moveObserved = currentCommand _unit == "MOVE";
						_issuedAt = time;
						_progPos = getPosASL _unit;
						_progT = time;
						_stepped = false;
						_travelling = true;
					} else {
						// A declined positioning handoff must never restart
						// the native move or reclaim the soldier's speed.
						if (!_position && { !(call _unled) } && { (_hopHandoff select 0) != "stop" } && { !(call _isArrived) } && { [_unit] call bcombat_fnc_is_ai_unit } && { [_unit, _pos] call bcombat_fnc_can_move_to_cover }) then {
							private _via = [_unit, _pos, "Up", _planBefore] call bcombat_fnc_cover_travel;
							[_unit, "cover", "moving", _via, format ["%1 m after hop (%2)", round (_unit distance2D _pos), _ended]] call bcombat_fnc_owner_log;
							call _noteTravel;
							call _travelSpeed;
							_travelStarted = currentCommand _unit != "STOP";
							_moveObserved = currentCommand _unit == "MOVE";
							_issuedAt = time;
							_progPos = getPosASL _unit;
							_progT = time;
							_travelling = true;
						};
					};
				};
			};
		};
		if !(call _isCurrentTask) exitWith {};
		if (_snapOrder) exitWith {};
		if (
			(_hopHandoff select 0) != "stop"
			&& {
				_orderTook
				|| { _travelStarted && { currentCommand _unit == "STOP" } }
				|| { _moveObserved && { currentCommand _unit == "" } && { !(call _isArrived) } }
			}
		) then {
			_droppedMove = true;
		} else {
			// When _hopOnEnd already arrived and issued doStop, an engine ATTACK stacked on top of that STOP
			// is not an external order replacing our cover move (doStop stays buried under ATTACK).
			// Under the lock of a squad without a leader a MOVE from before stays.
			_ownsMove = if ((_hopHandoff select 0) == "stop") then {
				!([_unit] call bcombat_fnc_is_command_busy)
					&& { currentCommand _unit != "MOVE" || { [_unit] call bcombat_fnc_cover_locked && { [_unit] call bcombat_fnc_cover_lock_free } } }
			} else {
				[_unit, _pos, !_contact] call bcombat_fnc_owner_move_intact
			};
			_canFinish = !_diverted && { call _carryOn } && { [_unit] call bcombat_fnc_is_ai_unit } && { [_unit, _pos] call bcombat_fnc_can_move_to_cover }
				&& { !_position || { _hopResult == "" || { (_hopHandoff select 0) != "" } } }
				&& { !_contact || { [_unit, _threat, _pos, _anchor] call bcombat_fnc_contact_keep } };
			_reached = (_hopHandoff select 0) == "stop" || { call _isArrived };
			if (!_contact && { !_position } && { !_ownsMove } && { _reached } && { ((expectedDestination _unit) param [1, ""]) == "FORMATION PLANNED" }) then {
				_ownsMove = true;
			};
		};
	};
	if !(call _isCurrentTask) exitWith {};
	if (_snapOrder) exitWith {
		[_unit, "cover", "abandoned", "none", "order replaced"] call bcombat_fnc_owner_log;
		[_unit, "move"] call bcombat_fnc_owner_release;
		[_unit] call bcombat_fnc_cover_blacklist_release;
		[_unit, _thisScript] call bcombat_fnc_task_self_clear;
	};
	if (_droppedMove) exitWith {
		private _why = ["move order dropped", "stopped by another order"] select (currentCommand _unit == "STOP");
		[_unit, "cover", "abandoned", "none", _why] call bcombat_fnc_owner_log;
		[_unit, "move"] call bcombat_fnc_owner_release;
		[_unit] call bcombat_fnc_cover_blacklist_release;
		[_unit, _thisScript] call bcombat_fnc_task_self_clear;
	};
	// A voluntary walk can change stance or stop short. Only hold a position
	// that protects the body actually there against the latest perceived fix.
	if (_contact && { _canFinish } && { _reached }) then {
		([_unit, _threat] call bcombat_fnc_perceived_contact) params ["_valid", "", "_point"];
		_canFinish = _valid && { ([getPosASL _unit, [stance _unit] call bcombat_fnc_cover_body_height, _point, _unit, _threat] call bcombat_fnc_close_cover_probe) select 0 };
	};
	if (_position) then {
		// A release or new movement order can arrive during braking.
		// Never treat a replacement plan as permission to stop it.
		_ownsMove = _ownsMove && { ([_unit] call bcombat_fnc_cover_hold) isEqualRef ((_claim select 5) select 1) }
			&& { [_unit, _pos, true] call bcombat_fnc_owner_move_intact };
		_canFinish = _canFinish && { call _carryOn };
	};
	if (_position && { _canFinish } && { _reached }) then {
		// The planner may have stopped at a different spot. No credit
		// for the intended opening. Check the landing and the new fix.
		([_unit, _threat] call bcombat_fnc_perceived_contact) params ["_valid", "", "_point"];
		_canFinish = _valid && { !_transfer || { _unit inArea (_episode get "area") } }
			&& {
				if ("inside" in _coverMeta) exitWith {
					private _back = _coverMeta get "inside";
					_unit distance2D _back < 3 && { ([_back,1.25,_point,_unit,_threat] call bcombat_fnc_close_cover_probe) select 0 }
						&& { ([_unit,"VIEW",_threat] checkVisibility [eyePos _unit,_point]) > bcombat_visibility_threshold }
				};
				([getPosASL _unit, 0.60, _point, _unit, _threat] call bcombat_fnc_close_cover_probe) select 0
			};
	};
	private _arrived = _ownsMove && { _canFinish } && { _reached };
	private _shouldHold = _arrived && { !isNull _anchor || { _priorMove isNotEqualTo [] } };
	if (!_arrived) then {
		[_unit] call bcombat_fnc_cover_blacklist_release;
		// A spot a moveTo could not reach (failed, short, or out of time) stays blacklisted for 15 s, held by the group
		// rather than the soldier so his hand-back does not clear it, and the quick retry under the ATTACK (below) looks
		// for another. A spot he was dragged off is not: the drag is the ATTACK's doing, about as likely for any spot
		// (bench_attack, December 2026), so the spot may still be the best one from where he now stands.
		if (([_unit, "via", ""] call bcombat_fnc_cover_field) == "moveTo" && { !_dragged } && { _moveToShort || { time >= _travelUntil } }) then {
			[group _unit, _pos, 15] call bcombat_fnc_cover_blacklist_add;
		};
	};
	private _stopIssued = (_hopHandoff select 0) == "stop";
	if (!_stopIssued) then {
		// Atomic, so that no order given between the doStop and its note is taken for bCombat's STOP (lib/owner.sqf).
		isNil {
			if (
				_ownsMove && { [_unit] call bcombat_fnc_is_ai_unit }
				&& { [_unit] call bcombat_fnc_can_reposition }
				&& { _shouldHold || { !_canFinish } }
			) then {
				if ([_unit] call bcombat_fnc_cover_unled) exitWith {
					// The leader fell while he was on his way.
					if (_shouldHold) then {
						[_unit, _pos] call bcombat_fnc_cover_lock;
						_stopIssued = true;
					};
				};
				[_unit, _pos, "STOP"] call bcombat_fnc_owner_move_order;
				_stopIssued = true;
			};
		};
	};
	// Capture active ATTACK before cleanup doStop, which can transiently report STOP on frame 0 before ATTACK resurfaces.
	private _hadAttack = [_unit] call bcombat_fnc_in_engine_attack;
	private _keepCrouch = _arrived && { [_unit] call bcombat_fnc_suppression_is_active };
	private _cleanupStopped = [_unit, [], false, "interrupted", _keepCrouch, _stopIssued] call bcombat_fnc_task_move_to_cover_cleanup;
	private _stopOutcome = ["none", "doStop"] select (_stopIssued || _cleanupStopped);
	if (_stopIssued && { [_unit] call bcombat_fnc_cover_locked }) then { _stopOutcome = "forceSpeed"; };
	if (!_arrived) then {
		private _why = switch (true) do {
			case (!_ownsMove): { "order replaced" };
			case (_diverted): { "route diverted" };
			case (!_canFinish && { _position }): { "opening or duty lost" };
			case (!_canFinish && { _contact }): { "contact or slot lost" };
			case (!_canFinish): { call _whyNot };
			case (_dragged): { "dragged off by the attack" };
			case (_moveToShort): { "moveTo fell short" };
			case (time >= _travelUntil): { "timed out" };
			default { "not reached" };
		};
		if (_why == "") then { _why = "cannot finish"; };
		private _outcome = if (_dragged) then {
			format ["%1 (closest %2 m, now %3 m, replaced %4 s)", _stopOutcome, (_leg select 2) toFixed 1, (_leg select 6) toFixed 1, (time - ((_leg select 4) max (_leg param [10,-1]))) toFixed 1]
		} else { _stopOutcome };
		[_unit, "cover", "abandoned", _outcome, _why] call bcombat_fnc_owner_log;
		// A move an engine ATTACK slowed down may try again after 2 s, not after evasive cover's 10 s.
		if (_why in ["timed out", "not reached", "moveTo fell short", "dragged off by the attack"]) then {
			isNil {
				if (local _unit && { local group _unit } && { call _isCurrentTask } && { _hadAttack || { [_unit] call bcombat_fnc_in_engine_attack } }) then {
					_unit setVariable ["bcombat_move_to_cover_checktime", time + 1];
				};
			};
		};
	};
	if (_arrived) then {
		_unit setVariable ["bcombat_cover_meta", [getPosASL _unit, _cover param [1, objNull], _coverClass, _coverHeight, _threatASL, time]];
		if ([_unit] call bcombat_fnc_suppression_is_active) then {
			_unit setVariable ["bcombat_suppression_stance_wait", 0];
			[_unit, 0] call bcombat_fnc_suppression_step;
		};
	};
	if (_ownsMove && { _canFinish } && { _arrived || { !_contact && { time >= _travelUntil } } }) then {
		if (isNull _threat || { !alive _threat }) then { _threat = _unit findNearestEnemy _unit; };
		if (isNull assignedTarget _unit && { !isNull _threat } && { !([_unit, _threat] call bcombat_fnc_is_target_ignored) }) then {
			private _perceivedPos = if (_position) then { ASLToAGL _threatASL } else { _unit getHideFrom _threat };
			if (_perceivedPos isNotEqualTo [0, 0, 0]) then { _unit doWatch _perceivedPos; };
		};
		if (_shouldHold) then {
			[_unit, _anchor, _threat, _stopOutcome, _threatASL] call bcombat_fnc_cover_start_hold;
		};
	};
	if (_arrived && { !_shouldHold }) then {
		[_unit, "cover", "arrived", _stopOutcome, "nothing to return to"] call bcombat_fnc_owner_log;
	};
	// An arrival whose hold a newer order had already released has no line in the decision log.
	if (bcombat_action_record > 0 && { _arrived }) then { [_unit, "arrived", "newer order holds him"] call bcombat_fnc_action_close; };
	isNil {
		if (call _isCurrentTask) then {
			[_unit, _thisScript] call bcombat_fnc_task_self_clear;
			if (_dragged && { _ownsMove } && { _canFinish } && { !_arrived }) then {
				[_unit, _args param [1, objNull], _trigger, _pos, _hadAttack] call bcombat_fnc_cover_retry_schedule;
			};
		};
	};
};

// Throws a frag or smoke grenade at _enemy with the rifle still in hand: the magazine is picked with
// selectThrowable and thrown with forceWeaponFire on the muzzle `throwables` reports, so there is no swap to the
// Throw weapon and back. A mobile thrower is held only from the turn until the grenade leaves the hand.
// Engine facts (VR probe, 2.22): a magazine that was not the current throwable loads into its muzzle for about
// 3 s after selectThrowable and forceWeaponFire does nothing meanwhile; the current one is ready at once.
// FiredMan comes about 0.5 s after forceWeaponFire standing (an upper-body gesture, no AnimStateChanged) and
// about 1.2 s prone (a full-body "...gthw..." animation that runs on about 0.6 s after the release).
bcombat_fnc_task_throw = {
	params ["_unit", "_task", "_priority", "_args"];
	_args params [["_enemy", objNull], ["_type", "frag"], ["_muzzle", ""], ["_proposal", []]];
	private _smoke = _type == "smoke";
	private _current = {
		((_unit getVariable ["bcombat_task", []]) param [0, scriptNull]) isEqualTo _thisScript
			&& { [_unit] call bcombat_fnc_is_ai_unit } && { !isNull _enemy }
	};
	private _throwable = if (_smoke) then { _proposal param [1, []] } else {
		[_unit, _type, _muzzle] call bcombat_fnc_find_throwable
	};
	if (_throwable isEqualTo []) exitWith { [_unit, _thisScript, false] call bcombat_fnc_task_self_clear; };
	_throwable params ["_magazine", "_throwMuzzle"];
	private _aim = _enemy;
	private _override = [];
	private _mobile = false;
	private _speed = -1;
	private _decision = _proposal param [3,-1];
	private _mode = (getArray (configFile >> "CfgWeapons" >> "Throw" >> _throwMuzzle >> "modes")) param [0, "this"];
	if (_mode == "this") then { _mode = _throwMuzzle; };

	// Keep the launch checks and first mutation in the same unscheduled block.
	private _reason = "";
	isNil {
		if !(call _current) exitWith { _reason = "ineligible"; };
		if (!_smoke && { [_unit, _enemy] call bcombat_fnc_is_target_ignored }) exitWith { _reason = "ignored"; };
		private _distance = 0;
		if (_smoke) then {
			_reason = [_unit, _enemy, _proposal, true] call bcombat_fnc_smoke_check;
			(_proposal select 0) params ["_point", "_range"];
			_aim = ASLToAGL _point;
			_distance = _range;
		} else {
			_distance = _unit distance _enemy;
			_distance = _distance + random ((_distance / 5) * (1 - (_unit skill "aimingAccuracy")));
		};
		if (_reason != "") exitWith {};
		[_unit] call bcombat_fnc_stop_clear;
		_mobile = [_unit] call bcombat_fnc_can_reposition && { !_smoke || { getForcedSpeed _unit < 0 } };
		if (_mobile) then {
			[_unit, "bcombat_task_ai_state", ["TARGET", "AUTOTARGET", "FSM"], true, 0] call bcombat_fnc_save_ai_state;
			_unit forceSpeed 0;
		};
		_speed = getForcedSpeed _unit;
		_override = [_type, _throwMuzzle, _distance, -1, _decision];
		_unit setVariable ["bcombat_throw_override", _override];
		if (((currentThrowable _unit) param [0, ""]) != _magazine) then { _unit selectThrowable _magazine; };
		// Position-form doWatch clears assignedTarget immediately. Preserve
		// an existing assignment and still turn to the fixed point at issue.
		private _watch = !_smoke || { isNull assignedTarget _unit };
		if (_watch) then { _unit doWatch _aim; };
		if (_smoke) then { [_unit, "windup", ["none","doWatch"] select _watch, "", _decision] call bcombat_fnc_smoke_log; };
	};
	if (_reason != "") exitWith {
		if (_smoke && { call _current }) then { [_unit, "canceled", "none", _reason, _decision] call bcombat_fnc_smoke_log; };
		[_unit, _thisScript, false] call bcombat_fnc_task_self_clear;
	};

	private _intact = {
		call _current && { !([_unit, _enemy] call bcombat_fnc_is_target_ignored) } && { !_smoke || {
			_unit checkAIFeature "FIREWEAPON" && { bcombat_allow_smoke_grenades }
			&& { getForcedSpeed _unit == _speed }
			&& { !_mobile || { _unit checkAIFeature "MOVE" && { _unit checkAIFeature "PATH" } } }
			&& { [_unit, _proposal select 2, true] call bcombat_fnc_order_intact }
			&& { (_unit getVariable ["bcombat_throw_override", []]) isEqualTo _override }
		} }
	};
	private _start = time;
	private _ready = false;
	waitUntil {
		if (time >= _start + 5 || { !(call _intact) }) exitWith { true };
		_ready = [_unit, _magazine, _throwMuzzle] call bcombat_fnc_throw_loaded
			&& { time >= _start + 0.6 || { abs ([_unit, _aim] call bcombat_fnc_relativeDirTo_signed) <= 25 } };
		if (_ready) exitWith { true };
		sleep 0.05;
		false
	};

	private _issued = false;
	isNil {
		if (!_ready || { !(call _intact) }) exitWith { _reason = ["interrupted", "load timeout"] select (time >= _start + 5); };
		if (_smoke) then {
			_reason = [_unit, _enemy, _proposal, true] call bcombat_fnc_smoke_check;
			if !([_unit, _magazine, _throwMuzzle] call bcombat_fnc_throw_loaded) then { _reason = "unloaded"; };
		} else {
			if !([_unit] call bcombat_fnc_may_open_fire) then { _reason = "hold fire"; };
		};
		if (_reason != "") exitWith {};
		_unit setDir (_unit getDir _aim);
		_override set [3, time];
		_issued = true;
		if (_smoke) then { [_unit, "command", "forceWeaponFire", "", _decision] call bcombat_fnc_smoke_log; };
		_unit forceWeaponFire [_throwMuzzle, _mode];
	};

	if (_issued) then {
		private _releaseBy = time + 2;
		waitUntil {
			sleep 0.05;
			isNil { _unit getVariable "bcombat_throw_override" } || { time >= _releaseBy } || { !(call _current) }
		};
		// A prone throw is a full-body animation; let it finish before the soldier may move.
		private _animBy = time + 1;
		waitUntil {
			((animationState _unit) find "gthw") < 0 || { time >= _animBy } || { !(call _current) }
		};
	} else {
		if (_smoke && { call _current }) then { [_unit, "canceled", "none", _reason, _decision] call bcombat_fnc_smoke_log; };
	};
	[_unit, _thisScript] call bcombat_fnc_task_self_clear;
};

// End only the actual local issue. A self-follow can leave the same
// leader plan visible, so the owner keeps watching through cover startup.
bcombat_fnc_task_peek_stop_walk = {
	if (canSuspend) exitWith { [bcombat_fnc_task_peek_stop_walk, _this] call CBA_fnc_directCall };
	params ["_unit", "_handle"];

	if !([_unit, _handle] call bcombat_fnc_owner_end_peek) exitWith { false };
	private _self = _unit == leader _unit || { _unit == formLeader _unit };
	[_unit, "peek", "released", ["doMove here", "doFollow self"] select _self, "walk ended", "initiative"] call bcombat_fnc_owner_log;
	[_unit] call bcombat_fnc_order_own;
	if (_self) then {
		_unit doFollow _unit;
	} else {
		_unit doMove (ASLToAGL (getPosASL _unit));
	};
	true
};

// A held walk uses the peek task's admission, clock and cleanup. It
// cannot borrow the free walk's doMove or its follow, watch and fire exits.
bcombat_fnc_task_edge_check = {
	params ["_unit", "_args", "_launch"];
	_args params ["_pos", "_enemy", "", "_point", "_order", "", "_edge"];
	private _hold = _edge get "hold";
	if (!([_unit, _order, true] call bcombat_fnc_order_intact)
		|| { (group _unit call bcombat_fnc_group_get_waypoint) isNotEqualTo (_edge get "waypoint") }) exitWith { "order changed" };
	if !([_unit, _enemy, !_launch] call bcombat_fnc_may_raise_in_cover) exitWith { "opening permission lost" };
	if !([_unit, _enemy, _hold] call bcombat_fnc_edge_permitted) exitWith { "movement permission lost" };
	if ((_unit getVariable ["bcombat_suppression_time", -1e6]) != (_edge get "incoming")
		|| { (_unit getVariable ["bcombat_suppression_level", 0]) > 25 }) exitWith { "renewed pressure" };
	private _raw = [];
	if (([_unit, _unit findNearestEnemy _unit, _raw] call bcombat_fnc_initiative_target) != _enemy) exitWith { "focus changed" };
	([_unit, [_raw, time] call bcombat_fnc_knowledge_from_raw] call bcombat_fnc_anchor_from_knowledge) params ["_valid", "_now"];
	if (!_valid || { _now distance2D _point > 2 } || { ([_unit, _raw] call bcombat_fnc_opening_age) < 0 }) exitWith { "lost estimate" };
	private _spots = [group _unit] call bcombat_fnc_cover_blacklist_purge;
	private _asl = AGLToASL _pos;
	if (_spots findIf { _x select 2 == _unit && { (_x select 0) distance _asl < 0.1 } } < 0) exitWith { "reservation lost" };
	if (_launch) exitWith {
		if (time - ([_unit] call bcombat_fnc_initiative_last_activity) < ([_unit] call bcombat_fnc_initiative_lull)
			|| { !([_unit] call bcombat_fnc_is_in_detail_range) }) exitWith { "lull ended" };
		if ([_unit, _now, (bcombat_stance_heights get "Middle") select 0, _enemy, bcombat_cover_opening_range] call bcombat_fnc_muzzle_probe_clear) exitWith { "lane opened" };
		([_unit, _enemy, _raw, _now, "Middle"] call bcombat_fnc_cover_rises) params ["_view", "_age", "_rises"];
		private _bold = [_unit] call bcombat_fnc_initiative_disposition;
		private _level = _unit getVariable ["bcombat_suppression_level", 0];
		if (([_view, _level, _bold, _age, _rises, true] call bcombat_fnc_opening_choice) select 0 != "edge") exitWith { "choice changed" };
		private _offer = [_unit, _enemy, _now, _hold] call bcombat_fnc_initiative_edge;
		if (_offer isEqualTo [] || { _pos distance (_offer select 0) >= 0.1 }) exitWith { "opening changed" };
		""
	};
	(expectedDestination _unit) params ["_plan", "_mode"];
	if (_mode != "LEADER PLANNED" || { _plan distance2D _pos >= 0.1 }) exitWith { "plan replaced" };
	if (moveToFailed _unit) exitWith { "walk failed" };
	if (moveToCompleted _unit) exitWith { "walk complete" };
	private _start = _edge get "start";
	if (_unit distance2D _pos > (_start distance2D _pos) + 0.2 || { _unit distance2D _start > 2 }) exitWith { "off course" };
	if ([_asl, _unit] call bcombat_fnc_cover_is_occupied
		|| { _spots findIf { _x select 2 != _unit && { (_x select 0) distanceSqr _asl < 3 } } >= 0 }) exitWith { "occupied" };
	if (time >= (_edge get "until")) exitWith { "walk timed out" };
	if (([_unit, "VIEW", _enemy] checkVisibility [eyePos _unit, _now]) > bcombat_visibility_threshold) exitWith { "view restored" };
	""
};

bcombat_fnc_task_peek_cleanup = {
	params ["_unit", ["_task", []], ["_preempted", false], ["_reason", "interrupted"]];
	private _args = _task param [3, []];
	if (count _args > 6) exitWith {
		_args params ["_pos", "", "", "", "_order", "", "_edge"];
		private _issued = "until" in _edge;
		private _stop = _issued && { [_unit, _pos, _edge get "hold", _order] call bcombat_fnc_owner_edge_stop };
		[_unit, AGLToASL _pos] call bcombat_fnc_cover_blacklist_release;
		[_unit, "edge", ["declined", "ended"] select _issued, ["none", "doStop"] select _stop,
			_edge getOrDefault ["reason", _reason], "initiative"] call bcombat_fnc_owner_log;
	};

	// The task's own destination, so a peek preempted before its script ran still releases its reservation.
	private _pos = (_task param [3, []]) param [0, []];
	if (_pos isNotEqualTo []) then {
		[_unit, _task select 0] call bcombat_fnc_task_peek_stop_walk;
		[_unit, AGLToASL _pos] call bcombat_fnc_cover_blacklist_release;
	};
	_unit setVariable ["bcombat_peek_move", nil];
	if (_unit getVariable ["bcombat_peek_watch", false]) then {
		_unit setVariable ["bcombat_peek_watch", nil];
		[_unit] call bcombat_fnc_watch_release;
	};
	// Hand the walking stance back unless something else (suppression, a peek, a cover move) took it over.
	private _stance = ((_task param [3, []]) param [2, ""]);
	if (
		((_task param [3, []]) param [5, false])
		&& { _stance != "" }
		&& { local _unit }
		&& { alive _unit }
		&& { (_unit getVariable ["bcombat_stance", ""]) == _stance }
		&& { (_unit getVariable ["bcombat_peek_stance", ""]) == "" }
		&& { !([_unit] call bcombat_fnc_suppression_is_active) }
	) then {
		_unit setUnitPosWeak "AUTO";
		_unit setVariable ["bcombat_stance", nil];
	};
};

// Initiative peek shift: a short walk along the soldier's cover to a spot that sees the perceived threat.
// It is deliberate, not an evasion, so TARGET and AUTOTARGET stay on: an enemy who shows on the way
// is engaged by the engine and the danger queue. The walk stops on arrival, when the enemy shows, or after
// 6 s. A visible enemy then gets a fire task; otherwise the soldier watches the perceived position for a few
// seconds and the cleanup releases the watch. Incoming fire hands the soldier back to evasive cover.
bcombat_fnc_task_peek = {
	params ["_unit", "_task", "_priority", "_args"];
	_args params [["_pos", []], ["_enemy", objNull], ["_stance", "Middle"], ["_threatASL", []], "_order"];
	private _handle = _thisScript;
	private _current = {
		((_unit getVariable ["bcombat_task", []]) param [0, scriptNull]) isEqualTo _handle
	};

	if (count _args > 6) exitWith {
		private _edge = _args select 6;
		private _check = {
			if (!call _current) exitWith { true };
			private _launch = !("until" in _edge);
			private _reason = [_unit, _args, _launch] call bcombat_fnc_task_edge_check;
			if (_reason != "") exitWith {
				_edge set ["reason", _reason];
				[_unit, _handle] call bcombat_fnc_task_self_clear;
				true
			};
			if (_launch) then {
				_edge set ["until", time + 4];
				[_unit, _pos] call bcombat_fnc_owner_edge_move;
			};
			false
		};
		private _done = false;
		isNil { _done = call _check; };
		if (!_done) then {
			waitUntil {
				sleep 0.1;
				isNil { _done = call _check; };
				_done
			};
		};
	};

	// A reservation precedes the scheduled script. It gives no right to
	// replace a Move or Stop that arrived since admission.
	private _issued = false;
	isNil {
		if (call _current && { _pos isNotEqualTo [] } && { alive _enemy }
			&& { [_unit] call bcombat_fnc_is_ai_unit } && { local group _unit }
			&& { !([_unit] call bcombat_fnc_is_player_led) }
			&& { [_unit, _order, true] call bcombat_fnc_order_intact }
			&& { currentCommand _unit == "" } && { [_unit] call bcombat_fnc_initiative_shift_free }
			&& { [_unit, _pos] call bcombat_fnc_can_move_to_cover }
			&& { !([_unit, _enemy] call bcombat_fnc_is_target_ignored) }) then {
			[_unit] call bcombat_fnc_stop_clear;
			_unit setVariable ["bcombat_peek_move", _pos];
			[_unit, _pos, 12] call bcombat_fnc_cover_blacklist_add;
			private _missionStance = toUpper (unitPos _unit);
			if (_missionStance == "AUTO" || { _missionStance == toUpper (_unit getVariable ["bcombat_stance", ""]) }) then {
				_unit setUnitPosWeak _stance;
				_unit setVariable ["bcombat_stance", _stance];
				_args set [5, true];
			};
			_unit setVariable ["bcombat_debug_last_move", ["initiative peek", time]];
			[_unit, _handle, _pos] call bcombat_fnc_owner_peek_move;
			_issued = true;
		};
	};
	if (!_issued) exitWith { [_unit, _handle] call bcombat_fnc_task_self_clear; };

	private _until = time + 6;
	private _seen = false;
	private _nextLook = time;
	private _arrived = false;
	// A member's own stop can still read MOVE. Accept it only inside
	// the verified stop itself, never on a later observation of MOVE.
	private _ended = false;
	private _free = {
		params ["_atStop"];
		call _current && { [_unit] call bcombat_fnc_is_ai_unit }
			&& { local group _unit && { group _unit == (_order select 0) } && { leader _unit == (_order select 1) } }
			&& { !([_unit] call bcombat_fnc_is_player_led) } && { [_unit] call bcombat_fnc_can_reposition }
			&& { bcombat_allow_cover && { _unit checkAIFeature "COVER" } }
			&& { _unit == leader _unit || { [leader _unit] call bcombat_fnc_is_ai_unit } }
			&& { alive _enemy } && { !([_unit, _enemy] call bcombat_fnc_is_target_ignored) }
			&& { switch (currentCommand _unit) do {
				case "": {
					_ended || { _arrived && { unitReady _unit } && { _unit distance2D _pos <= 0.8 }
						&& { [_unit, _handle] call bcombat_fnc_owner_peek_settle_until >= 0 }
						&& { [_unit, _order, true] call bcombat_fnc_order_intact } }
				};
				case "JOIN": { _ended };
				case "MOVE": {
					if (!_ended) exitWith { false };
					if (_unit == leader _unit) exitWith { [_unit] call bcombat_fnc_owner_has_peek };
					if (!_atStop) exitWith { false };
					// A callback inside cleanup can already have replaced the plan.
					(expectedDestination _unit) params ["_point", "_mode"];
					_mode == "DoNotPlan" || { _mode == "LEADER PLANNED" && {
						_point distance2D _unit < 0.1 || { _point distance2D _pos < 0.1 }
					} }
				};
				default { false };
			} }
	};
	private _finish = {
		params ["_fire"];
		[_unit, _handle] call bcombat_fnc_task_self_clear;
		if (_fire) then {
			[_unit, "bcombat_fnc_task_fire", bcombat_task_prio_initiative, [_enemy, 1]] call bcombat_fnc_task_set;
		};
	};
	private _watch = false;
	// Inspect the last stride and decide in one unscheduled call. Only an
	// intact plan can be stopped. A natural arrival must already be free.
	private _walk = {
		if (!call _current) exitWith { true };
		if (!alive _enemy || { [_unit, _enemy] call bcombat_fnc_is_target_ignored }) exitWith {
			[false] call _finish;
			true
		};
		private _planned = [_unit] call bcombat_fnc_owner_peek_intact;
		if (_planned && { time >= _nextLook }) then {
			_nextLook = time + 0.3;
			_seen = [_unit, _enemy] call bcombat_fnc_is_visible;
		};
		private _near = _unit distance2D _pos <= 0.8;
		if (_planned && { time < _until } && { !_seen } && { !_near } && { !unitReady _unit }) exitWith { false };
		// Pending before the first plan, or waiting for the command and the
		// soldier to settle after it. Neither state can stop a walk.
		private _settle = [_unit, _handle] call bcombat_fnc_owner_peek_settle_until;
		_arrived = _settle >= time && { _near } && { currentCommand _unit == "" } && { unitReady _unit };
		if (!_planned && { !_arrived } && { time < _until } && { [_unit] call bcombat_fnc_owner_has_peek }
			&& { _settle < 0 || { time < _settle } }) exitWith { false };
		if (_planned) then { _ended = [_unit, _handle] call bcombat_fnc_task_peek_stop_walk; };
		private _canAct = [true] call _free;
		private _fire = _canAct && { [_unit, _enemy] call bcombat_fnc_is_visible };
		if (_canAct && { !_fire } && { !_seen } && { _threatASL isNotEqualTo [] } && { isNull assignedTarget _unit }) then {
			_unit doWatch (ASLToAGL _threatASL);
			_unit setVariable ["bcombat_peek_watch", true];
			_watch = true;
		} else {
			[_fire] call _finish;
		};
		true
	};
	waitUntil {
		sleep 0.1;
		private _done = false;
		isNil { _done = call _walk; };
		_done
	};
	if (!_watch) exitWith {};
	private _lookUntil = time + 3;
	waitUntil {
		sleep 0.3;
		!([false] call _free) || { time >= _lookUntil } || { [_unit, _enemy] call bcombat_fnc_is_visible }
	};
	isNil {
		if (call _current) then {
			[[false] call _free && { [_unit, _enemy] call bcombat_fnc_is_visible }] call _finish;
		};
	};
};

bcombat_task_registry = createHashMapFromArray [
	["bcombat_fnc_task_fire", [bcombat_fnc_task_fire, bcombat_fnc_task_fire_cleanup]],
	["bcombat_fnc_task_move_to_cover", [bcombat_fnc_task_move_to_cover, bcombat_fnc_task_move_to_cover_cleanup]],
	["bcombat_fnc_task_throw", [bcombat_fnc_task_throw, bcombat_fnc_task_throw_cleanup]],
	["bcombat_fnc_task_peek", [bcombat_fnc_task_peek, bcombat_fnc_task_peek_cleanup]]
];
