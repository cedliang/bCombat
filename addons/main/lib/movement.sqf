// ----------------------------------------
// bCombat Library: movement.sqf
// ----------------------------------------

bcombat_stop_seq = 0;

bcombat_fnc_stance_get = {
	params [["_unit", objNull, [objNull]]];

	private _ret = "Up";
	switch (stance _unit) do {
		case "CROUCH": { _ret = "Middle"; };
		case "PRONE": { _ret = "Down"; };
	};

	_ret
};

bcombat_fnc_is_stopped = {
	params ["_unit"];

	if (isNull _unit) exitWith { false };

	if (_unit getVariable ["bcombat_fire_stopped", false] && { [_unit] call bcombat_fnc_has_task }) exitWith { true };

	private _handle = _unit getVariable "bcombat_stop_handle";
	!isNil "_handle" && { _handle isEqualType scriptNull } && { !scriptDone _handle }
};

bcombat_fnc_fall_into_formation = {
	params [["_unit", objNull, [objNull]]];

	if !([_unit] call bcombat_fnc_is_ai_unit) exitWith {};

	private _leader = formLeader _unit;

	if (
		[_unit] call bcombat_fnc_can_reposition
		&& { _unit != _leader }
		&& { [_unit] call bcombat_fnc_in_formation }
		&& { !([_unit] call bcombat_fnc_is_stopped) }
		&& { !([_unit] call bcombat_fnc_has_task) }
		&& { time >= (_unit getVariable ["bcombat_investigate_until", 0]) }
	) then {
		private _dest = expectedDestination _unit;
		if (_dest isNotEqualTo []) then {
			private _pos = _dest select 0;
			if (_unit distance _pos > bcombat_tightened_formation_max_distance) then {
				_unit doWatch objNull;
				_unit doFollow _leader;
			};
		};
	};
};

bcombat_fnc_fast_move = {
	params [["_unit", objNull, [objNull]]];

	if !([_unit] call bcombat_fnc_is_ai_unit) exitWith {};
	if !([_unit] call bcombat_fnc_can_reposition) exitWith {};

	if (
		behaviour _unit == "COMBAT"
		&& { currentCommand _unit == "MOVE" }
		&& { !([_unit] call bcombat_fnc_has_task) }
		&& { !([_unit] call bcombat_fnc_is_stopped) }
		&& { (_unit getVariable ["bcombat_suppression_level", 0]) <= 25 }
	) then {
		private _dest = expectedDestination _unit;
		if (_dest isNotEqualTo []) then {
			private _destDist = _unit distance (_dest select 0);
			if (_destDist > 50 && { _destDist < 1000 }) then {
				if (getForcedSpeed _unit == 0) then {
					_unit forceSpeed -1;
				};
				if (unitPos _unit == "DOWN" && { time > (_unit getVariable ["bcombat_suppression_timeout_min", 0]) }) then {
					_unit setUnitPosWeak "AUTO";
				};
			};
		};
	};
};

bcombat_fnc_lookat = {
	params ["_unit1", "_unit2", "_minang", "_force"];

	if (isNull _unit2 || { !([_unit1] call bcombat_fnc_is_ai_unit) }) exitWith {};

	_unit1 doWatch _unit2;

	if (
		_force
		&& { isNil { _unit1 getVariable "bcombat_rotating" } }
		&& { !(isPlayer _unit1) }
	) then {
		_unit1 setVariable ["bcombat_rotating", true];

		private _ang = [_unit1, _unit2] call bcombat_fnc_relativeDirTo_signed;
		private _dir = direction _unit1;
		private _step = 12;
		private _dt = 0.03;

		if (stance _unit1 == "PRONE") then {
			_step = 6;
		};

		if (abs _ang > _minang) then {
			private _steps = ceil ((abs _ang) / _step);
			_step = round (_ang * 10 / _steps) / 10;

			for "_n" from 1 to _steps do {
				if (isNull _unit2 || { !([_unit1] call bcombat_fnc_is_ai_unit) }) exitWith {};
				_unit1 setDir (_dir + _n * _step);
				sleep _dt;
			};
		};

		if (!isNull _unit1) then {
			_unit1 setVariable ["bcombat_rotating", nil];
		};
	} else {
		if (vectorMagnitude (velocity _unit1) == 0) then {
			_unit1 lookAt _unit2;
		};
	};
};

bcombat_fnc_move_team = {
	params [["_unit", objNull, [objNull]], ["_pos", [], [[]]]];

	if (isNull _unit || { !local _unit } || { !alive _unit } || { !([_unit] call bcombat_fnc_can_reposition) } || { count _pos < 2 }) exitWith {};

	private _members = [];

	if (count units _unit > 1) then {
		{
			if (
				_x != _unit
				&& { alive _x }
				&& { local _x }
				&& { !isPlayer _x }
				&& { _unit == formLeader _x }
				&& { [_x] call bcombat_fnc_can_reposition }
			) then {
				_members pushBack _x;
			};
		} forEach units _unit;
	};

	_unit doMove _pos;

	{
		_x doFollow _unit;
	} forEach _members;
};

bcombat_fnc_stop_clear = {
	if (canSuspend) exitWith { [bcombat_fnc_stop_clear, _this] call CBA_fnc_directCall };
	params ["_unit", ["_callerScript", scriptNull]];

	if (isNull _unit) exitWith {};

	private _handle = _unit getVariable "bcombat_stop_handle";
	private _wasOverwatch = _unit getVariable ["bcombat_stop_overwatch", false];

	_unit setVariable ["bcombat_stop_handle", nil];
	_unit setVariable ["bcombat_stop_token", nil];
	_unit setVariable ["bcombat_stop_dt", nil];
	_unit setVariable ["bcombat_stop_t1", nil];
	_unit setVariable ["bcombat_stop_t2", nil];
	_unit setVariable ["bcombat_stop_overwatch", nil];

	private _isSelf = !isNull _callerScript && { !isNil "_handle" } && { _handle isEqualTo _callerScript };
	if (!isNil "_handle" && { _handle isEqualType scriptNull } && { !scriptDone _handle } && { !_isSelf }) then {
		terminate _handle;
	};

	[_unit, "bcombat_stop_ai_state"] call bcombat_fnc_restore_ai_state;
	if (_wasOverwatch && { [_unit] call bcombat_fnc_is_ai_unit }) then {
		_unit doFollow ([leader _unit, formationLeader _unit] select (formationLeader _unit != _unit));
	};
};

bcombat_fnc_stop_loop = {
	params ["_unit", "_enemydist", "_overwatch", ["_token", -1]];
	private _levelUnstop = ((_unit getVariable ["bcombat_suppression_level", 0]) + 10) max 30;

	sleep 0.25;
	waitUntil {
		if (
			!([_unit] call bcombat_fnc_is_ai_unit)
			|| { _overwatch && (((leader _unit) distance _unit) > (bcombat_stop_overwatch_max_distance select 1) || leader _unit == _unit) }
			|| { time > _unit getVariable ["bcombat_stop_t2", 0] }
			|| { time > _unit getVariable ["bcombat_stop_t1", 0] && { time - (_unit getVariable ["bcombat_fire_time", 0]) > _unit getVariable ["bcombat_stop_dt", 0] } }
			|| { (_enemydist == 0 || _enemydist > 25) && { time > _unit getVariable ["bcombat_stop_t1", 0] } && { _unit getVariable ["bcombat_suppression_level", 0] > _levelUnstop } }
		) exitWith { true };
		sleep 0.25;
		false
	};

	if (!isNull _unit && { (_unit getVariable ["bcombat_stop_token", -1]) == _token }) then {
		if (bcombat_debug_enable && { 20 in bcombat_debug_levels } && { alive _unit } && { local _unit }) then {
			private _msg = format [
				"bcombat_fnc_stop() - END, unit=%1, timeout=%2, timeout_max=%3, Deltafiretime=%4 [%5], level=%6",
				_unit,
				_unit getVariable ["bcombat_stop_t1", 0],
				_unit getVariable ["bcombat_stop_t2", 0],
				time - (_unit getVariable ["bcombat_fire_time", 0]),
				_unit getVariable ["bcombat_fire_time", 0],
				_unit getVariable ["bcombat_suppression_level", 0]
			];
			[_msg, 20] call bcombat_fnc_debug;
		};
		[_unit, _unit getVariable ["bcombat_stop_handle", scriptNull]] call bcombat_fnc_stop_clear;
	};
};

bcombat_fnc_stop = {
	if (canSuspend) exitWith { [bcombat_fnc_stop, _this] call CBA_fnc_directCall };
	params ["_unit", "_timeout", "_timeout_max", "_timeout_fire", ["_enemydist", 0]];

	if !([_unit] call bcombat_fnc_is_ai_unit) exitWith {};

	_unit setVariable ["bcombat_stop_dt", _timeout_fire];
	_unit setVariable ["bcombat_stop_t1", time + _timeout];
	_unit setVariable ["bcombat_stop_t2", time + _timeout_max];

	if !([_unit] call bcombat_fnc_is_stopped) then {
		if (bcombat_debug_enable && { 20 in bcombat_debug_levels }) then {
			private _msg = format [
				"bcombat_fnc_stop() - BEGIN, unit=%1, timeout=%2, timeout_max=%3, firetime=%4",
				_unit,
				_unit getVariable ["bcombat_stop_t1", 0],
				_unit getVariable ["bcombat_stop_t2", 0],
				_unit getVariable ["bcombat_fire_time", 0]
			];
			[_msg, 20] call bcombat_fnc_debug;
		};

		private _overwatch = bcombat_stop_overwatch
			&& { bcombat_stop_overwatch_mode == 1 || [currentWeapon _unit] call bcombat_fnc_is_mgun }
			&& { !(isPlayer (leader _unit)) }
			&& { _unit != formationLeader _unit }
			&& { _unit != leader _unit }
			&& { leader _unit distance _unit < (bcombat_stop_overwatch_max_distance select 0) }
			&& { random 100 > _unit getVariable ["bcombat_suppression_level", 0] };

		[_unit, "bcombat_stop_ai_state", [[], ["TARGET"]] select _overwatch, true] call bcombat_fnc_save_ai_state;
		_unit forceSpeed 0;
		if (_overwatch) then {
			_unit setVariable ["bcombat_stop_overwatch", true];
			doStop _unit;
		};

		bcombat_stop_seq = bcombat_stop_seq + 1;
		private _token = bcombat_stop_seq;
		_unit setVariable ["bcombat_stop_token", _token];
		private _handle = [_unit, _enemydist, _overwatch, _token] spawn bcombat_fnc_stop_loop;
		_unit setVariable ["bcombat_stop_handle", _handle];
	} else {
		if (bcombat_debug_enable && { 20 in bcombat_debug_levels }) then {
			private _msg = format [
				"bcombat_fnc_stop() - CONTINUE, unit=%1, timeout=%2, timeout_max=%3, firetime=%4",
				_unit,
				_unit getVariable ["bcombat_stop_t1", 0],
				_unit getVariable ["bcombat_stop_t2", 0],
				_unit getVariable ["bcombat_fire_time", 0]
			];
			[_msg, 20] call bcombat_fnc_debug;
		};
	};
};

bcombat_fnc_unit_get_destination = {
	private _unit = if (_this isEqualType []) then { _this param [0, objNull, [objNull]] } else { _this };
	if (isNull _unit) exitWith { [[], 0] };

	private _expDest = expectedDestination _unit;
	if (_expDest isEqualTo []) exitWith { [[], 0] };

	private _pos = _expDest select 0;
	private _distance = _unit distance _pos;
	if (_distance > 99999) then { _distance = 0; };

	[_pos, _distance]
};

bcombat_fnc_unit_can_inspect_pos = {
	params [
		["_unit", objNull, [objNull]],
		["_pos", [], [[]]],
		["_wpdata", [], [[]]],
		["_dstdata", [], [[]]]
	];

	if (isNull _unit || { count _pos < 2 }) exitWith { false };

	if (_wpdata isEqualTo []) then {
		_wpdata = (group _unit) call bcombat_fnc_group_get_waypoint;
	};
	if (_dstdata isEqualTo []) then {
		_dstdata = _unit call bcombat_fnc_unit_get_destination;
	};

	private _wpPos = _wpdata param [0, []];
	private _wpRadius = _wpdata param [1, 0];
	private _dstPos = _dstdata param [0, []];
	if (_wpRadius <= 0 || { _wpPos isEqualTo [] } || { _dstPos isEqualTo [] }) exitWith { false };

	_pos distance _wpPos < _wpRadius && { _pos distance _dstPos < _wpRadius }
};

bcombat_fnc_group_get_waypoint = {
	private _grp = if (_this isEqualType []) then { _this param [0, grpNull, [grpNull]] } else { _this };
	if (isNull _grp) exitWith { [[0, 0, 0], 0, "", true] };

	private _wps = waypoints _grp;
	private _n = currentWaypoint _grp;
	private _hasActive = _n >= 0 && { _n < count _wps };
	private _wtype = if (_hasActive) then { waypointType [_grp, _n] } else { "" };
	private _radius = if (_hasActive) then { waypointCompletionRadius [_grp, _n] } else { 0 };
	private _done = !_hasActive || { _wtype == "" };

	if (_done) then {
		_n = (_n - 1) max 0;
		if (_n < count _wps) then {
			_wtype = waypointType [_grp, _n];
			_radius = waypointCompletionRadius [_grp, _n];
		} else {
			_wtype = "";
			_radius = 0;
		};
	};

	if (combatMode _grp in ["GREEN", "BLUE"]) then {
		_radius = 0;
	} else {
		if (!_done && { _radius == 0 }) then {
			if (_wtype == "MOVE") then { _radius = 250; };
			if (_wtype in ["SAD", "DESTROY"]) then { _radius = 500; };
		};

		if (!_done && { _wtype in ["MOVE", "SAD", "DESTROY"] } && { combatMode _grp in ["RED", "WHITE"] }) then {
			_radius = _radius * 2;
		};
	};

	private _wpPos = if (_n < count _wps) then { waypointPosition [_grp, _n] } else { getPosATL (leader _grp) };
	[_wpPos, _radius, _wtype, _done]
};
