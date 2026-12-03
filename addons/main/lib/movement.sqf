// ----------------------------------------
// bCombat Library: movement.sqf
// ----------------------------------------

bcombat_stop_seq = 0;

// [muzzle height, eye height] above the floor per bCombat stance, for "can this soldier fire over its cover"
// probes. Measured in VR for a rifleman (B_Soldier_F, MX): FiredMan projectiles spawn 0.27 / 0.92 / 1.40 m
// up and eyePos sits at 0.38 / 1.05 / 1.53 m. The muzzle values keep a 0.1 m margin, so a round that would
// graze the top of the cover does not count as a clear shot.
bcombat_stance_heights = createHashMapFromArray [
	["Down", [0.17, 0.38]],
	["Middle", [0.82, 1.05]],
	["Up", [1.30, 1.53]]
];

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
				if (
					(_unit getVariable ["bcombat_stance", ""]) == "Down"
					&& { time > (_unit getVariable ["bcombat_suppression_timeout_min", 0]) }
				) then {
					_unit setUnitPosWeak "AUTO";
					_unit setVariable ["bcombat_stance", nil];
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

	// Snapshot formation membership before doMove can change the engine's plan.
	private _followers = (units group _unit) select {
		_x != _unit && { formLeader _x == _unit }
			&& { [_x] call bcombat_fnc_is_ai_unit }
			&& { [_x] call bcombat_fnc_can_reposition }
			&& { currentCommand _x == "" || { [_x] call bcombat_fnc_in_formation } }
			&& { !([_x] call bcombat_fnc_has_task) }
			&& { !([_x] call bcombat_fnc_is_stopped) }
			&& { isNil { _x getVariable "bcombat_cover_handoff" } }
			&& { time >= (_x getVariable ["bcombat_investigate_until", 0]) }
	};

	_unit doMove _pos;
	_unit setVariable ["bcombat_debug_last_move", ["chase", time]];
	{
		_x doFollow _unit;
		_x setVariable ["bcombat_debug_last_move", ["follow chase", time]];
	} forEach _followers;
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
	if (_wasOverwatch && { [_unit] call bcombat_fnc_is_ai_unit } && { isNil { _unit getVariable "bcombat_cover_handoff" } }) then {
		private _ldr = leader _unit;
		if (!isNull _ldr && { alive _ldr }) then {
			private _fl = formationLeader _unit;
			private _target = [_ldr, _fl] select (!isNull _fl && { alive _fl } && { _fl != _unit });
			_unit doFollow _target;
		};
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

	if !([_unit] call bcombat_fnc_is_ai_unit && { [_unit] call bcombat_fnc_can_reposition }) exitWith {};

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

		// A speed cap pauses the engine's path without detaching from formation via doStop.
		[_unit, "bcombat_stop_ai_state", [[], ["TARGET"]] select _overwatch, true, 0] call bcombat_fnc_save_ai_state;
		_unit forceSpeed 0;
		if (_overwatch) then {
			_unit setVariable ["bcombat_stop_overwatch", true];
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
		["_waypointlessRadius", bcombat_investigate_max_distance, [0]]
	];

	if (isNull _unit || { count _pos < 2 }) exitWith { false };

	if (_wpdata isEqualTo []) then {
		_wpdata = (group _unit) call bcombat_fnc_group_get_waypoint;
	};
	_wpdata params ["_wpPos", "_wpRadius", "_wpType", "_done"];
	if (combatMode (group _unit) in ["GREEN", "BLUE"]) exitWith { false };
	if (_done) exitWith {
		bcombat_allow_waypointless_chase && { _unit distance2D _pos <= _waypointlessRadius }
	};

	if !(_wpType in ["MOVE", "SAD", "DESTROY"]) exitWith { false };
	if (_wpRadius > 0) exitWith { _pos distance2D _wpPos <= _wpRadius };

	private _range = bcombat_targeting_max_distance select (combatMode _unit == "RED");
	_pos distance2D _wpPos <= _range
		|| { _unit distance2D _pos <= _range && { (_pos distance2D _wpPos) <= ((_unit distance2D _wpPos) + 50) } }
};

bcombat_fnc_group_get_waypoint = {
	private _grp = if (_this isEqualType []) then { _this param [0, grpNull, [grpNull]] } else { _this };
	if (isNull _grp) exitWith { [[0, 0, 0], 0, "", true] };

	private _wps = waypoints _grp;
	private _n = currentWaypoint _grp;
	if (_n < 0 || { _n >= count _wps }) exitWith { [[0, 0, 0], 0, "", true] };
	private _wp = [_grp, _n];
	private _type = waypointType _wp;
	[waypointPosition _wp, waypointCompletionRadius _wp, _type, _type == ""]
};

bcombat_fnc_can_move_to_cover = {
	params ["_unit", ["_pos", []]];

	if !(
		bcombat_allow_cover
		&& { [_unit] call bcombat_fnc_can_reposition }
		&& { _unit checkAIFeature "COVER" }
		&& { !([_unit] call bcombat_fnc_is_command_busy) }
	) exitWith { false };

	if ([_unit] call bcombat_fnc_is_player_led) exitWith {
		if (!bcombat_allow_player_group_cover) exitWith { false };
		private _cmd = currentCommand _unit;
		(expectedDestination _unit) params [["_planned", []], ["_planMode", ""]];
		private _hasPlanPos = _planned isEqualType [] && { count _planned >= 2 } && { (_planned select [0, 2]) isNotEqualTo [0, 0] };
		private _playerOrderFree = _unit != leader _unit
			&& { !(stopped _unit) }
			&& {
				_cmd in ["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE", "FIRE"]
					|| {
						_unit != formLeader _unit
							&& {
								(_cmd == "" && { _planMode in ["DoNotPlanFormation", "FORMATION PLANNED"] || { _planMode == "DoNotPlan" && { _hasPlanPos } } })
									|| { _cmd == "MOVE" && { _planMode in ["DoNotPlanFormation", "FORMATION PLANNED"] } }
							}
					}
			};
		_playerOrderFree || { !isNil { _unit getVariable "bcombat_cover_handoff" } }
	};

	((group _unit) call bcombat_fnc_group_get_waypoint) params ["_wpPos", "_radius", "_type", "_done"];
	if (_done) exitWith { true };
	if (_type in ["MOVE", "SAD", "DESTROY"]) exitWith { true };

	if !(_type in ["HOLD", "SENTRY", "GUARD"]) exitWith { false };
	private _bound = if (_radius > 0) then { _radius } else { (bcombat_cover_radius select 0) max (bcombat_cover_radius select 1) };
	_pos isEqualTo [] || { _pos distance2D _wpPos <= _bound }
};
