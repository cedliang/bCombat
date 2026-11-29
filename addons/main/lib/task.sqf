BCOMBAT_TASK_PRIO_FIRE_NORMAL = 1;
BCOMBAT_TASK_PRIO_WATCH_SIX = 2;
BCOMBAT_TASK_PRIO_RETURN_FIRE = 10;
BCOMBAT_TASK_PRIO_HIT_RETURN_FIRE = 11;
BCOMBAT_TASK_PRIO_COVER = 100;
BCOMBAT_TASK_PRIO_THROW = 100;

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

	if !([_unit] call bcombat_fnc_is_active) exitWith { false };

	private _task = _unit getVariable "bcombat_task";
	if (isNil "_task" || { !(_task isEqualType []) } || { count _task < 3 }) exitWith { true };

	private _handle = _task select 0;
	if (!(_handle isEqualType scriptNull) || { scriptDone _handle }) exitWith { true };

	if (_priority <= (_task select 2)) exitWith {
		if (bcombat_debug_enable) then {
			private _msg = format ["bcombat_fnc_task_check_priority() - BLOCKED, unit=%1, priority=%2", _unit, _priority];
			[_msg, 6] call bcombat_fnc_debug;
		};
		false
	};

	true
};

bcombat_fnc_task_self_clear = {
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
	params ["_unit"];

	if (isNull _unit) exitWith {};

	if (bcombat_debug_enable) then {
		private _msg = format ["bcombat_fnc_task_clear() - unit=%1", _unit];
		[_msg, 6] call bcombat_fnc_debug;
	};

	private _task = _unit getVariable "bcombat_task";
	_unit setVariable ["bcombat_task", nil];

	if (bcombat_debug_enable) then {
		private _msg = format ["bcombat_fnc_task_clear() - unit=%1, task=%2", _unit, _task];
		[_msg, 6] call bcombat_fnc_debug;
	};

	if (!isNil "_task" && { _task isEqualType [] } && { count _task >= 2 }) then {
		_task params ["_handle", "_taskId"];
		private _isSelf = !isNil "_thisScript" && { _handle isEqualTo _thisScript };
		if (_handle isEqualType scriptNull && { !scriptDone _handle } && { !_isSelf }) then {
			terminate _handle;
		};

		private _entry = bcombat_task_registry get _taskId;
		if (!isNil "_entry" && { _entry isEqualType [] } && { count _entry >= 2 }) then {
			[_unit, _task, true] call (_entry select 1);
		} else {
			_unit setVariable ["bcombat_rotating", nil];
			if (alive _unit && { local _unit }) then {
				_unit enableAI "AUTOTARGET";
				_unit enableAI "TARGET";
				_unit enableAI "MOVE";
				_unit enableAI "FSM";
				_unit forceSpeed -1;
			};
		};
	};

	[_unit] call bcombat_fnc_stop_clear;
};

bcombat_fnc_task_set = {
	params ["_unit", "_task", "_priority", ["_args", []]];

	if !([_unit] call bcombat_fnc_is_active) exitWith { false };

	private _entry = bcombat_task_registry get _task;
	if (isNil "_entry" || { !(_entry isEqualType []) } || { count _entry < 2 }) exitWith {
		if (bcombat_debug_enable) then {
			private _msg = format ["bcombat_fnc_task_set() - UNKNOWN TASK, unit=%1, task=%2", _unit, _task];
			[_msg, 6] call bcombat_fnc_debug;
		};
		false
	};

	if !([_unit, _priority] call bcombat_fnc_task_check_priority) exitWith { false };

	if (!isNil { _unit getVariable "bcombat_task" }) then {
		[_unit] call bcombat_fnc_task_clear;
	};

	private _runCode = _entry select 0;
	private _handle = scriptNull;
	isNil {
		_handle = [_unit, _task, _priority, _args] spawn _runCode;
		_unit setVariable ["bcombat_task", [_handle, _task, _priority, _args]];
	};

	if (bcombat_debug_enable) then {
		private _msg = format ["bcombat_fnc_task_set() - unit=%1, task=%2, priority=%3, args=%4, handle=%5", _unit, _task, _priority, _args, _handle];
		[_msg, 6] call bcombat_fnc_debug;
	};

	true
};

bcombat_fnc_task_fire_cleanup = {
	params ["_unit", ["_taskData", []], ["_isPreempt", true]];

	if (alive _unit && { local _unit }) then {
		_unit enableAI "AUTOTARGET";
		if (_isPreempt) then {
			_unit enableAI "TARGET";
			_unit enableAI "MOVE";
			_unit enableAI "FSM";
			_unit forceSpeed -1;
		} else {
			_unit doFollow (formationLeader _unit);
		};
	};
};

bcombat_fnc_task_move_to_cover_cleanup = {
	params ["_unit"];

	_unit setVariable ["bcombat_formleader", nil];

	if (alive _unit && { local _unit }) then {
		_unit enableAI "AUTOTARGET";
		_unit enableAI "TARGET";
		_unit enableAI "MOVE";
		_unit enableAI "FSM";
		_unit forceSpeed -1;
	};
};

bcombat_fnc_task_throw_grenade_cleanup = {
	params ["_unit"];

	private _savedWeapon = _unit getVariable ["bcombat_task_saved_weapon", ""];
	_unit setVariable ["bcombat_task_saved_weapon", nil];
	_unit setVariable ["bcombat_grenade_lock", nil];
	_unit setVariable ["bcombat_grenade_distance", nil];
	_unit setVariable ["bcombat_grenade_h", nil];
	_unit setVariable ["bcombat_rotating", nil];

	if (alive _unit && { local _unit }) then {
		if (_savedWeapon == "" || { _savedWeapon == "Throw" }) then {
			_savedWeapon = primaryWeapon _unit;
		};
		if (_savedWeapon != "" && { currentWeapon _unit != _savedWeapon }) then {
			_unit selectWeapon _savedWeapon;
		};

		_unit enableAI "TARGET";
		_unit enableAI "AUTOTARGET";
		_unit enableAI "MOVE";
		_unit enableAI "FSM";
		_unit forceSpeed -1;
	};
};

bcombat_fnc_task_throw_smoke_grenade_cleanup = {
	params ["_unit"];

	private _savedWeapon = _unit getVariable ["bcombat_task_saved_weapon", ""];
	_unit setVariable ["bcombat_task_saved_weapon", nil];
	_unit setVariable ["bcombat_smoke_grenade_lock", nil];
	_unit setVariable ["bcombat_smoke_grenade_distance", nil];
	_unit setVariable ["bcombat_rotating", nil];

	if (alive _unit && { local _unit }) then {
		if (_savedWeapon == "" || { _savedWeapon == "Throw" }) then {
			_savedWeapon = primaryWeapon _unit;
		};
		if (_savedWeapon != "" && { currentWeapon _unit != _savedWeapon }) then {
			_unit selectWeapon _savedWeapon;
		};

		_unit enableAI "TARGET";
		_unit enableAI "AUTOTARGET";
		_unit enableAI "MOVE";
		_unit enableAI "FSM";
		_unit forceSpeed -1;
	};
};

bcombat_fnc_task_fire = {
	params ["_unit", "_task", "_priority", "_args"];
	_args params [["_enemy", objNull], ["_mode", 1]];

	if (
		!([_unit] call bcombat_fnc_is_active)
		|| { isNull _enemy }
		|| { _unit == _enemy }
		|| { fleeing _unit }
		|| { isPlayer _unit }
	) exitWith {
		[_unit, _thisScript, false] call bcombat_fnc_task_self_clear;
	};

	private _mgun = [currentWeapon _unit] call bcombat_fnc_is_mgun;
	_unit disableAI "AUTOTARGET";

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
			_unit doWatch _atarget;
		};
	};

	private _timeout = 2;
	private _dist = _unit distance _enemy;
	private _speed = [_unit] call bcombat_fnc_speed;
	private _visible = [_unit, _enemy] call bcombat_fnc_is_visible;

	if (bcombat_debug_enable) then {
		private _msg = format ["bcombat_fnc_task_fire() - BEGIN, unit=%1, enemy=%2, distance=%3, mode=%4, vis=%5, firetime=%6", _unit, _enemy, _dist, _mode, _visible, _unit getVariable ["bcombat_fire_time", 0]];
		[_msg, 6] call bcombat_fnc_debug;
	};

	_unit glanceAt _enemy;
	_unit doWatch _enemy;
	sleep 0.01;

	if (
		alive _unit
		&& { local _unit }
		&& { [_unit] call bcombat_fnc_is_active }
		&& { !(isNull _enemy) }
		&& { !(fleeing _unit) }
		&& { !(isPlayer _unit) }
	) then {
		if (combatMode (group _unit) in ["RED", "YELLOW"]) then {
			if (
				bcombat_allow_targeting
				&& { _dist < (bcombat_targeting_max_distance select 0) || (combatMode _unit == "RED" && _dist < (bcombat_targeting_max_distance select 1)) }
				&& { !(isPlayer (leader _unit)) }
				&& { damage _unit < 0.25 }
				&& { _unit getVariable ["bcombat_suppression_level", 0] <= 25 }
				&& { random 100 > _unit getVariable ["bcombat_suppression_level", 0] }
			) then {
				_unit doWatch _enemy;
				_unit doTarget _enemy;
			};

			if (_visible) then {
				if (_mode == 2) then {
					if (
						_speed < 3.5
						|| (assignedTarget _unit) == _enemy
						|| _dist < 25
						|| [_unit, _enemy] call bcombat_fnc_relativeDirTo < 75
						|| isHidden _unit
						|| {
							_dist < 250
							&& (!([_unit] call bcombat_fnc_in_formation) || _unit distance (formationLeader _unit) < 50)
						}
					) then {
						if (_mgun) then {
							[_unit, 10 + random 10, 20 + random 30, 5, _dist] call bcombat_fnc_stop;
						} else {
							[_unit, 3, 5 + random 5, 3, _dist] call bcombat_fnc_stop;
						};
					};
				} else {
					if (
						_speed < 3
						|| (assignedTarget _unit) == _enemy
						|| _dist < 25
						|| isHidden _unit
						|| [_unit, _enemy] call bcombat_fnc_relativeDirTo < 75
						|| {
							_dist < 250
							&& (!([_unit] call bcombat_fnc_in_formation) || _unit distance (formationLeader _unit) < 50)
						}
					) then {
						if (_mgun) then {
							[_unit, 10 + random 10, 20 + random 30, 5, _dist] call bcombat_fnc_stop;
						} else {
							[_unit, 3, 5 + random 5, 3, _dist] call bcombat_fnc_stop;
						};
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

		sleep _timeout;
	};

	if (bcombat_debug_enable && { alive _unit } && { local _unit }) then {
		private _visAfter = if (isNull _enemy) then { false } else { [_unit, _enemy] call bcombat_fnc_is_visible };
		private _msg = format ["bcombat_fnc_task_fire() - END, unit=%1, enemy=%2, distance=%3, mode=%4, vis=%5, firetime=%6", _unit, _enemy, _dist, _mode, _visAfter, _unit getVariable ["bcombat_fire_time", 0]];
		[_msg, 6] call bcombat_fnc_debug;
	};

	[_unit, _thisScript] call bcombat_fnc_task_self_clear;
};

bcombat_fnc_task_move_to_cover = {
	params ["_unit", "_task", "_priority", "_args"];
	private _cover = _args select 0;

	if (isNull _unit || { !(alive _unit) } || { !(local _unit) }) exitWith {
		[_unit, _thisScript] call bcombat_fnc_task_self_clear;
	};

	if (bcombat_debug_enable) then {
		private _msg = format ["bcombat_fnc_task_move_to_cover() - unit = %1, cover = %2", _unit, _cover];
		[_msg, 30] call bcombat_fnc_debug;
	};

	sleep (random 0.1);

	if (alive _unit && { local _unit }) then {
		private _pos = _cover select 0;
		private _type = _cover select 2;
		private _dist = _unit distance _pos;
		private _timeout1 = time + 10;

		if (_type == 1) then {
			_timeout1 = time + 15 + random 15;
		};

		if (bcombat_debug_enable) then {
			private _msg = format ["bcombat_fnc_task_move_to_cover() - BEGIN, unit=%1 distance=%2, args=%3", _unit, _dist, _args];
			[_msg, 6] call bcombat_fnc_debug;
		};

		if (_dist > 5) then {
			[_unit] call bcombat_fnc_stop_clear;

			if (_unit != formationLeader _unit) then {
				_unit setVariable ["bcombat_formleader", formationLeader _unit];
			};

			_unit disableAI "TARGET";
			_unit disableAI "AUTOTARGET";

			_unit doWatch objNull;
			doStop _unit;
			sleep 0.05;

			if (alive _unit && { local _unit }) then {
				_unit moveTo _pos;
				_unit forceSpeed 20;

				while {
					alive _unit
					&& { local _unit }
					&& { !(unitReady _unit) }
					&& { time < _timeout1 }
					&& { _unit distance _pos > 2 }
				} do {
					sleep 0.5;

					if (alive _unit && { local _unit }) then {
						_unit doWatch objNull;
						_unit forceSpeed 20;
					};
				};
			};
		};
	};

	[_unit, _thisScript] call bcombat_fnc_task_self_clear;
};

bcombat_fnc_task_throw_grenade = {
	params ["_unit", "_task", "_priority", "_args"];
	private _enemy = _args select 0;

	if (isNull _unit || { !(alive _unit) } || { !(local _unit) } || { isNull _enemy }) exitWith {
		[_unit, _thisScript] call bcombat_fnc_task_self_clear;
	};

	[_unit] call bcombat_fnc_stop_clear;

	private _w = currentWeapon _unit;
	if (_w == "" || { _w == "Throw" }) then {
		_w = primaryWeapon _unit;
	};
	_unit setVariable ["bcombat_task_saved_weapon", _w];

	sleep 0.01;

	if (alive _unit && { local _unit } && { !(isNull _enemy) }) then {
		if (_w == "" || { _w == "Throw" }) then {
			_w = primaryWeapon _unit;
			_unit setVariable ["bcombat_task_saved_weapon", _w];
		};

		private _distance = _unit distance _enemy;
		_distance = _distance + random ((_distance / 5) * (1 - (_unit skill "aimingAccuracy")));
		private _h = 0;

		_unit forceSpeed 0;
		_unit disableAI "TARGET";
		_unit disableAI "AUTOTARGET";
		_unit disableAI "FSM";

		_unit setVariable ["bcombat_grenade_lock", true];
		_unit setVariable ["bcombat_grenade_distance", _distance];
		_unit setVariable ["bcombat_grenade_h", _h];
		_unit selectWeapon "Throw";

		sleep 0.05;

		if (alive _unit && { local _unit } && { !(isNull _enemy) }) then {
			[_unit, _enemy, 0, true] call bcombat_fnc_lookat;

			if (alive _unit && { local _unit } && { !(isNull _enemy) }) then {
				private _ang = [_unit, _enemy] call bcombat_fnc_relativeDirTo_signed;
				_unit forceSpeed 0;
				_unit setDir ((direction _unit) + _ang);
				_unit forceWeaponFire ["HandGrenadeMuzzle", "HandGrenadeMuzzle"];

				sleep 2.5;
			};
		};
	};

	[_unit, _thisScript] call bcombat_fnc_task_self_clear;
};

bcombat_fnc_task_throw_smoke_grenade = {
	params ["_unit", "_task", "_priority", "_args"];
	private _enemy = _args select 0;

	if (isNull _unit || { !(alive _unit) } || { !(local _unit) } || { isNull _enemy }) exitWith {
		[_unit, _thisScript] call bcombat_fnc_task_self_clear;
	};

	[_unit] call bcombat_fnc_stop_clear;

	private _w = currentWeapon _unit;
	if (_w == "" || { _w == "Throw" }) then {
		_w = primaryWeapon _unit;
	};
	_unit setVariable ["bcombat_task_saved_weapon", _w];

	sleep 0.01;

	if (alive _unit && { local _unit } && { !(isNull _enemy) }) then {
		if (_w == "" || { _w == "Throw" }) then {
			_w = primaryWeapon _unit;
			_unit setVariable ["bcombat_task_saved_weapon", _w];
		};

		private _distance = _unit distance _enemy;

		_unit forceSpeed 0;
		_unit disableAI "FSM";
		_unit disableAI "TARGET";
		_unit disableAI "AUTOTARGET";

		_unit setVariable ["bcombat_smoke_grenade_lock", true];
		_unit setVariable ["bcombat_smoke_grenade_distance", _distance];
		_unit selectWeapon "Throw";

		sleep 0.05;

		if (alive _unit && { local _unit } && { !(isNull _enemy) }) then {
			[_unit, _enemy, 0, true] call bcombat_fnc_lookat;

			if (alive _unit && { local _unit } && { !(isNull _enemy) }) then {
				private _ang = [_unit, _enemy] call bcombat_fnc_relativeDirTo_signed;
				_unit forceSpeed 0;
				_unit setDir ((direction _unit) + _ang);
				_unit forceWeaponFire ["SmokeShellMuzzle", "SmokeShellMuzzle"];

				sleep 2.5;
			};
		};
	};

	[_unit, _thisScript] call bcombat_fnc_task_self_clear;
};

bcombat_task_registry = createHashMapFromArray [
	["bcombat_fnc_task_fire", [bcombat_fnc_task_fire, bcombat_fnc_task_fire_cleanup]],
	["bcombat_fnc_task_move_to_cover", [bcombat_fnc_task_move_to_cover, bcombat_fnc_task_move_to_cover_cleanup]],
	["bcombat_fnc_task_throw_grenade", [bcombat_fnc_task_throw_grenade, bcombat_fnc_task_throw_grenade_cleanup]],
	["bcombat_fnc_task_throw_smoke_grenade", [bcombat_fnc_task_throw_smoke_grenade, bcombat_fnc_task_throw_smoke_grenade_cleanup]]
];
