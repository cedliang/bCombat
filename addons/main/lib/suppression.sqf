// ----------------------------------------
// bCombat Library: suppression.sqf
// ----------------------------------------
// Incoming-bullet reactions, suppression FSM step/recovery/stance helpers, and skill modulation.

bcombat_fnc_calc_bullet_penalty = {
	params [
		["_unit", objNull, [objNull]],
		["_shooter", objNull, [objNull]],
		["_visible", false, [false]],
		["_dist", 0, [0]],
		["_ang", 0, [0]],
		["_hdiff", 0, [0]]
	];

	private _penalty = 0;

	if (_visible) then {
		_penalty = bcombat_penalty_bullet + ((_ang / 180) * bcombat_penalty_flanking);

		if ([_unit, _shooter] call bcombat_fnc_knprec > 10) then {
			_penalty = _penalty + bcombat_penalty_enemy_unknown;
		};

		if (bcombat_allow_lowerground_penalty && { _dist > 0 }) then {
			_penalty = _penalty * (1 + (((_hdiff / _dist) min 1) max -0.5));
		};
	};

	(round (_penalty * (1 - (_unit getVariable ["bcombat_skill", skill _unit]))) min 100) max 1
};

bcombat_fnc_react_safe_ambush = {
	params [["_unit", objNull, [objNull]], ["_shooter", objNull, [objNull]]];

	private _grp = group _unit;
	private _leader = leader _grp;
	if !(behaviour _leader in ["SAFE", "CARELESS"]) exitWith {};

	if (local _grp && { !isPlayer _leader }) then {
		_leader setBehaviour "COMBAT";
	};

	{
		if (local _x) then {
			[_x, 15, bcombat_penalty_safe_mode, time, time + 15 + random 15, time + 30 + random 30, _shooter] call bcombat_fnc_fsm_trigger;
		};
	} forEach units _grp;
};

bcombat_fnc_react_smoke = {
	params [["_unit", objNull, [objNull]], ["_shooter", objNull, [objNull]], ["_dist", 0, [0]]];

	if !(
		bcombat_allow_smoke_grenades
		&& { sunOrMoon != 0 }
		&& { time - (_unit getVariable ["bcombat_smoke_grenades_checktime", 0]) > 1 }
	) exitWith { false };

	_unit setVariable ["bcombat_smoke_grenades_checktime", time];

	private _throwSmoke = false;

	if (
		!([_unit] call bcombat_fnc_has_task)
		&& { random 1 <= ((_unit skill "general") ^ 0.5) }
		&& { random 100 > (_unit getVariable ["bcombat_suppression_level", 0]) }
		&& { _dist > 50 }
		&& { ([_unit, "smoke"] call bcombat_fnc_find_throwable_muzzle) != "" }
		&& { _unit == leader _unit || { _unit == formLeader _unit } || { vectorMagnitude (velocity _unit) < 3 } }
		&& { [_unit, _shooter] call bcombat_fnc_knprec < 25 }
		&& { vectorMagnitude (velocity _shooter) < 3 }
	) then {
		_throwSmoke = [_unit, _shooter] call bcombat_fnc_handle_smoke_grenade;

		if (_throwSmoke) then {
			"bcombat_stats_throw_smoke" call bcombat_fnc_increment_player_stat;
		};

		_unit setVariable ["bcombat_smoke_grenades_checktime", time + 10];
	};

	_throwSmoke
};

bcombat_fnc_react_cover = {
	params [
		["_unit", objNull, [objNull]],
		["_shooter", objNull, [objNull]],
		["_visible", false, [false]],
		["_dist", 0, [0]],
		["_speed", 0, [0]]
	];
	private _priority = BCOMBAT_TASK_PRIO_COVER;

	if (
		isPlayer (leader _unit)
		|| { !bcombat_allow_cover }
		|| { time - (_unit getVariable ["bcombat_move_to_cover_checktime", 0]) <= 1 }
		|| { !([_unit, _priority] call bcombat_fnc_task_check_priority) }
	) exitWith { false };

	private _moveToCover = false;
	private _nenemy = _unit findNearestEnemy _unit;

	// Unknown enemy: seek cover if exposed or on a road
	if (
		(isNull _nenemy || { [_unit, _nenemy] call bcombat_fnc_knprec > 5 })
		&& { !(isHidden _unit) || { (_unit nearRoads 5) isNotEqualTo [] } }
		&& { _dist > 25 }
	) then {
		_moveToCover = true;
	} else {
		if (
			_dist > 25
			&& { _visible }
			&& { !(isHidden _unit) || { (_unit nearRoads 10) isNotEqualTo [] } }
			&& {
				(_unit getVariable ["bcombat_suppression_level", 0]) > 5
				|| { (_unit nearRoads 5) isNotEqualTo [] }
				|| { random 50 < (_unit getVariable ["bcombat_suppression_level", 0]) }
			}
			&& { _speed < 3 }
			&& { _unit == leader _unit || { bcombat_cover_mode == 1 } }
		) then {
			_moveToCover = true;
		};
	};

	private _cover = nil;
	if (_moveToCover) then {
		_cover = [_unit, _shooter, bcombat_cover_radius] call bcombat_fnc_find_cover_pos;
	};

	if (isNil "_cover") exitWith {
		_unit setVariable ["bcombat_move_to_cover_checktime", time];
		false
	};

	if !([_unit, "bcombat_fnc_task_move_to_cover", _priority, [_cover]] call bcombat_fnc_task_set) exitWith { false };

	[_unit, _cover select 0, 15] call bcombat_fnc_cover_blacklist_add;
	_unit setVariable ["bcombat_move_to_cover_checktime", time + 10];
	"bcombat_stats_move_cover" call bcombat_fnc_increment_player_stat;
	true
};

bcombat_fnc_react_return_fire = {
	params [
		["_unit", objNull, [objNull]],
		["_shooter", objNull, [objNull]],
		["_visible", false, [false]],
		["_dist", 0, [0]],
		["_speed", 0, [0]],
		["_ang", 0, [0]],
		["_isSilenced", false, [false]]
	];

	if !(
		bcombat_allow_fire_back
		&& { !_isSilenced }
		&& { random 1 <= (_unit skill "general") }
		&& { !(fleeing _unit) }
		&& { !(captive _unit) }
		&& { canFire _unit }
		&& { _unit ammo (currentWeapon _unit) > 0 }
		&& { !(combatMode _unit in ["BLUE", "GREEN"]) }
		&& { _dist < ([_unit] call bcombat_weapon_max_range) }
		&& { time - (_unit getVariable ["bcombat_return_fire_checktime", 0]) > 1 }
		&& { !([_unit] call bcombat_fnc_is_command_busy) }
	) exitWith {};

	"bcombat_stats_incoming_bullets3" call bcombat_fnc_increment_player_stat;

	if (
		_visible
		&& { _speed < 3.5 || { _dist < 50 } }
		&& { [_unit, _shooter] call bcombat_fnc_knprec < 2 }
		&& { isHidden _unit || { [currentWeapon _unit] call bcombat_fnc_is_mgun } }
		&& { _ang < 104 || { _speed == 0 } }
		&& { random 100 > (_unit getVariable ["bcombat_suppression_level", 0]) }
	) then {
		"bcombat_stats_return_fire" call bcombat_fnc_increment_player_stat;
		[_unit, "bcombat_fnc_task_fire", BCOMBAT_TASK_PRIO_RETURN_FIRE, [_shooter, 2]] call bcombat_fnc_task_set;
		_unit setVariable ["bcombat_return_fire_checktime", time];

		if (bcombat_debug_enable && { 8 in bcombat_debug_levels }) then {
			private _msg = format ["bcombat_fnc_bullet_incoming() - RETURN FIRE: unit=%1, enemy=%2, distance=%3, angle=%4", _unit, _shooter, _dist, _ang];
			[_msg, 8] call bcombat_fnc_debug;
		};
	} else {
		if (
			bcombat_allow_suppressive_fire
			&& { !([_unit] call bcombat_fnc_has_task) }
			&& { _ang < 75 || { _speed == 0 } }
			&& { [_unit, _shooter] call bcombat_fnc_knprec < 10 }
			&& { (_unit getVariable ["bcombat_suppression_level", 0]) <= 50 }
			&& { _dist > (bcombat_suppressive_fire_distance select 0) }
			&& { _dist < (bcombat_suppressive_fire_distance select 1) }
		) then {
			"bcombat_stats_suppress" call bcombat_fnc_increment_player_stat;

			private _duration = if ([currentWeapon _unit] call bcombat_fnc_is_mgun) then {
				bcombat_suppressive_fire_duration select 1
			} else {
				bcombat_suppressive_fire_duration select 0
			};
			[_unit, _shooter, _duration] call bcombat_fnc_suppress;
			_unit setVariable ["bcombat_return_fire_checktime", time];
		};
	};
};

bcombat_fnc_react_watch_six = {
	params [
		["_unit", objNull, [objNull]],
		["_shooter", objNull, [objNull]],
		["_isSilenced", false, [false]]
	];

	if (
		!bcombat_allow_fire_back_group
		|| { _isSilenced }
		|| { [_unit, _shooter] call bcombat_fnc_knprec >= 2 }
	) exitWith {};

	{
		if (
			local _x
			&& { !isPlayer _x }
			&& { _x != _unit }
			&& { _x != _shooter }
			&& { time - (_x getVariable ["bcombat_return_fire_checktime", 0]) > 1 }
			&& { !([_x] call bcombat_fnc_is_command_busy) }
			&& { !(captive _x) }
			&& { !(fleeing _x) }
			&& { canFire _x }
			&& { !(combatMode _x in ["BLUE", "GREEN"]) }
			&& { random 1 <= (_x skill "general") || { isPlayer (leader _x) } }
			&& { [_x] call bcombat_fnc_is_active }
			&& { _unit distance _x < bcombat_fire_back_group_max_friend_distance }
			&& { _x distance _shooter < bcombat_fire_back_group_max_enemy_distance }
			&& { _x distance _shooter < ([_x] call bcombat_weapon_max_range) }
			&& { (_x getVariable ["bcombat_suppression_level", 0]) <= 50 }
			&& { time - (_x getVariable ["bcombat_suppression_time", 1]) > bcombat_incoming_bullet_timeout }
			&& { !([_x] call bcombat_fnc_has_task) }
			&& { random 100 > (_x getVariable ["bcombat_suppression_level", 0]) }
			&& { _x ammo (currentWeapon _x) > 0 }
		) then {
			private _helperSpeed = vectorMagnitude (velocity _x);

			if (
				_helperSpeed < 3.5
				&& { [_x, _shooter] call bcombat_fnc_relativeDirTo < 60 || { _helperSpeed < 1 } }
				&& { [_x, _shooter] call bcombat_fnc_is_visible }
			) then {
				"bcombat_stats_watch_six" call bcombat_fnc_increment_player_stat;
				[_x, "bcombat_fnc_task_fire", BCOMBAT_TASK_PRIO_WATCH_SIX, [_shooter, 1]] call bcombat_fnc_task_set;
				_x setVariable ["bcombat_return_fire_checktime", time];

				if (bcombat_debug_enable && { 8 in bcombat_debug_levels }) then {
					private _msg = format [
						"bcombat_fnc_bullet_incoming() - HELP: helper unit=%1, suppressed unit=%2, enemy=%3, distance=%4, angle=%5",
						_x,
						_unit,
						_shooter,
						_x distance _shooter,
						[_x, _shooter] call bcombat_fnc_relativeDirTo
					];
					[_msg, 8] call bcombat_fnc_debug;
				};
			};
		};
	} forEach units (group _unit);
};

bcombat_fnc_bullet_incoming = {
	params [
		["_unit", objNull, [objNull]],
		["_shooter", objNull, [objNull]],
		["_dangerPos", [0, 0, 0], [[]]]
	];

	if !(
		[_unit] call bcombat_fnc_is_ai_unit
		&& { [_unit] call bcombat_fnc_is_in_detail_range }
		&& { _unit != _shooter }
		&& { !(captive _unit) }
		&& { !(fleeing _unit) }
		&& { [_unit, _shooter] call bcombat_fnc_is_enemy }
	) exitWith {};

	"bcombat_stats_incoming_bullets1" call bcombat_fnc_increment_player_stat;

	private _proximity = _dangerPos distance _unit;
	private _grp = group _unit;
	private _dist = _unit distance _shooter;
	private _penalty = 0;

	if (local _grp) then {
		_grp setSpeedMode "FULL";
	};

	if (time - (_unit getVariable ["bcombat_suppression_time", 0]) > bcombat_incoming_bullet_timeout) then {
		"bcombat_stats_incoming_bullets2" call bcombat_fnc_increment_player_stat;
		_unit setVariable ["bcombat_suppression_time", time];

		private _visible = [_unit, _shooter] call bcombat_fnc_is_visible;
		private _speed = vectorMagnitude (velocity _unit);
		private _ang = [_unit, _shooter] call bcombat_fnc_relativeDirTo;
		private _hdiff = ((getPosASL _shooter) select 2) - ((getPosASL _unit) select 2);
		private _isSilenced = [_shooter, currentWeapon _shooter] call bcombat_fnc_weapon_is_silenced;

		_penalty = [_unit, _shooter, _visible, _dist, _ang, _hdiff] call bcombat_fnc_calc_bullet_penalty;

		if (_dist > bcombat_danger_distance && { (_unit getVariable ["bcombat_suppression_level", 0]) < 10 }) then {
			if (_speed > 3.5) then {
				[_unit, 1, _penalty, time, time + 10 + random 10, time + 15 + random 15, _shooter] call bcombat_fnc_fsm_trigger;
			} else {
				[_unit, 1, _penalty, time + 5, time + 10 + random 10, time + 15 + random 15, _shooter] call bcombat_fnc_fsm_trigger;
			};
		} else {
			[_unit, 1, _penalty, time + 5 + random 5, time + 10 + random 5, time + 15 + random 15, _shooter] call bcombat_fnc_fsm_trigger;
		};

		[_unit, _shooter] call bcombat_fnc_react_safe_ambush;

		if (!(fleeing _unit) && { !(captive _unit) } && { !_isSilenced }) then {
			[_unit, _shooter] call bcombat_fnc_reveal;
		};

		private _throwSmoke = [_unit, _shooter, _dist] call bcombat_fnc_react_smoke;
		private _moveToCover = if (!_throwSmoke) then {
			[_unit, _shooter, _visible, _dist, _speed] call bcombat_fnc_react_cover
		} else {
			false
		};

		if (!_throwSmoke && { !_moveToCover }) then {
			[_unit, _shooter, _visible, _dist, _speed, _ang, _isSilenced] call bcombat_fnc_react_return_fire;
		};

		[_unit, _shooter, _isSilenced] call bcombat_fnc_react_watch_six;
	};

	if (bcombat_debug_enable && { 9 in bcombat_debug_levels }) then {
		private _msg = format [
			"bcombat_fnc_bullet_incoming() - Unit=%1, shooter=%2, proximity=%3, distance=%4, penalty=%5, skill=%6",
			_unit,
			_shooter,
			_proximity,
			_dist,
			_penalty,
			_unit getVariable "bcombat_skill"
		];
		[_msg, 9] call bcombat_fnc_debug;
	};
};

// Shared exit guard for suppression.fsm INIT, MAIN, and IDLE states.
bcombat_fnc_suppression_can_run = {
	params [["_unit", objNull, [objNull]], ["_fsm", -1]];

	!isNull _unit
		&& { alive _unit }
		&& { !isNil "bcombat_init_done" }
		&& { _fsm == -1 || { _fsm == (_unit getVariable ["bcombat_fsm", -1]) } }
		&& { [_unit] call bcombat_fnc_is_ai_unit }
};

// Thin suppression.fsm MAIN step handler.
// Computes head visibility lazily ONLY on bullet/hit events (1, 11) so recovery ticks run zero raycasts.
bcombat_fnc_suppression_step = {
	params [
		["_unit", objNull, [objNull]],
		["_event", 0, [0]],
		["_timeoutStanceAnim", -3, [0]],
		["_timeoutStanceWait", 0, [0]]
	];

	private _level = _unit getVariable ["bcombat_suppression_level", 0];
	private _timeoutMin = _unit getVariable ["bcombat_suppression_timeout_min", 0];
	private _timeoutMid = _unit getVariable ["bcombat_suppression_timeout_mid", 0];
	private _timeoutMax = _unit getVariable ["bcombat_suppression_timeout_max", 0];
	private _enemy = _unit getVariable ["bcombat_suppression_enemy", objNull];

	_unit setVariable ["bcombat_suppression_penalty", 0];
	_unit setVariable ["bcombat_suppression_event", 0];
	_unit setVariable ["bcombat_suppression_enemy", objNull];

	if ([_unit] call bcombat_is_on_foot) then {
		private _st = [_unit, _timeoutMin, _timeoutMid, _timeoutMax] call bcombat_fnc_stance_set;
		private _isHighEvent = _event in [1, 11];

		if (_st != "") then {
			if (_isHighEvent || { time > _timeoutStanceWait }) then {
				if (
					_isHighEvent
					&& { _st == "Down" }
					&& { stance _unit != "PRONE" }
					&& { currentWeapon _unit == primaryWeapon _unit }
					&& { time - _timeoutStanceAnim > 5 }
					&& { !isNull _enemy }
					&& { [_unit, _enemy] call bcombat_fnc_is_visible_head }
				) then {
					_timeoutStanceAnim = time;
					_unit playMoveNow "AmovPpneMstpSrasWrflDnon";
				};

				_unit setUnitPosWeak _st;
				_unit setVariable ["bcombat_stance", _st];
				_timeoutStanceWait = time + 3;
			};
		} else {
			if (
				bcombat_fancy_moves
				&& { _isHighEvent }
				&& { !isPlayer _unit }
				&& { random 1 < bcombat_fancy_moves_frequency }
				&& { currentWeapon _unit == primaryWeapon _unit }
				&& { vectorMagnitude (velocity _unit) < 1 }
				&& { time - _timeoutStanceAnim > 3 }
				&& { stance _unit == "PRONE" }
				&& { !isNull _enemy }
				&& { [_unit, _enemy] call bcombat_fnc_is_visible_head }
			) then {
				_timeoutStanceAnim = time;

				if (random 1 > 0.5) then {
					_unit playMoveNow "amovppnemstpsraswrfldnon_amovppnemevaslowwrfldl";
					if (random 1 > 0.5) then {
						_unit playMove "amovppnemstpsraswrfldnon_amovppnemevaslowwrfldl";
					};
				} else {
					_unit playMoveNow "amovppnemstpsraswrfldnon_amovppnemevaslowwrfldr";
					if (random 1 > 0.5) then {
						_unit playMove "amovppnemstpsraswrfldnon_amovppnemevaslowwrfldr";
					};
				};
			};
		};

		if (bcombat_debug_enable && { 1 in bcombat_debug_levels }) then {
			private _msg = format [
				"[%1] suppression.fsm step - level=%2, event=%3, stance=%4, timeout=%5, enemy=%6, skill=%7",
				_unit,
				_level,
				_event,
				_st,
				_timeoutMax,
				_enemy,
				_unit getVariable "bcombat_skill"
			];
			[_msg, 1] call bcombat_fnc_debug;
		};

		[_unit, _level] call bcombat_fnc_suppression;
	};

	[_level, _timeoutMin, _timeoutMid, _timeoutMax, _timeoutStanceAnim, _timeoutStanceWait]
};

// Lightweight idle-cooldown stance refresh (runs in suppression.fsm IDLE state when _level == 0).
// Performs zero raycasts and zero skill updates.
bcombat_fnc_suppression_refresh_stance = {
	params [
		["_unit", objNull, [objNull]],
		["_timeoutMin", 0, [0]],
		["_timeoutMid", 0, [0]],
		["_timeoutMax", 0, [0]],
		["_timeoutStanceWait", 0, [0]]
	];

	if ([_unit] call bcombat_is_on_foot && { time > _timeoutStanceWait }) then {
		private _st = [_unit, _timeoutMin, _timeoutMid, _timeoutMax] call bcombat_fnc_stance_set;
		if (_st != "") then {
			_unit setUnitPosWeak _st;
			_unit setVariable ["bcombat_stance", _st];
			_timeoutStanceWait = time + 3;
		};
	};

	_timeoutStanceWait
};

// Active suppression decay step (called ONLY while _level > 0).
bcombat_fnc_suppression_recover = {
	params [["_unit", objNull, [objNull]]];

	private _level = _unit getVariable ["bcombat_suppression_level", 0];
	if (_level <= 0) exitWith { 0 };

	private _l = (round (bcombat_penalty_recovery * (100 - _level) / 100 * (_unit getVariable ["bcombat_skill", 0]) * (1 - damage _unit / 2))) max 1;
	private _newLevel = (_level - _l) max 0;
	_unit setVariable ["bcombat_suppression_level", _newLevel];

	if (bcombat_debug_enable && { 1 in bcombat_debug_levels }) then {
		private _msg = format ["[%1] FSM recovery state. Recovered %2, was %3, now=%4", _unit, _l, _level, _newLevel];
		[_msg, 1] call bcombat_fnc_debug;
	};

	_newLevel
};

// Applies composed aimingAccuracy and spotDistance for the given suppression level (0..100).
// Shared by bcombat_fnc_suppression (1s tick), maintenance.sqf (3s tick), locality setup, and suppression_end.
bcombat_fnc_suppression_apply_skills = {
	params [["_unit", objNull, [objNull]], ["_level", 0, [0]]];

	if (isNull _unit || { !local _unit } || { !alive _unit } || { isPlayer _unit }) exitWith {};

	private _baseAc = _unit getVariable "bcombat_skill_ac";
	private _baseSd = _unit getVariable "bcombat_skill_sd";
	if (isNil "_baseAc" || { isNil "_baseSd" }) exitWith {};

	_level = (_level max 0) min 100;
	private _k = ((100 - _level) / 100) ^ 1.33;
	private _vis = _unit call bcombat_fnc_visibility_multiplier;
	private _targetSd = _baseSd * _vis;

	_unit setSkill ["aimingAccuracy", (_baseAc * _k) max (0.1 min _baseAc)];
	_unit setSkill ["spotDistance", (_targetSd * _k) max (0.1 min _targetSd)];
};

bcombat_fnc_suppression_reset = {
	params ["_unit"];

	_unit setVariable ["bcombat_suppression_level", 0];
	_unit setVariable ["bcombat_suppression_penalty", 0];
	_unit setVariable ["bcombat_suppression_event", 0];
	_unit setVariable ["bcombat_suppression_enemy", objNull];
	_unit setVariable ["bcombat_suppression_timeout_min", nil];
	_unit setVariable ["bcombat_suppression_timeout_mid", nil];
	_unit setVariable ["bcombat_suppression_timeout_max", nil];
	_unit setVariable ["bcombat_fsm", nil];
};

// Exit-safe cleanup invoked by suppression.fsm END state.
// Intentionally NOT gated on bcombat_fnc_is_ai_unit so exits caused by bcombat_enable = false,
// vehicle mount, captive, fleeing, or Zeus takeover still restore baseline skills and weak stance.
bcombat_fnc_suppression_end = {
	params [["_unit", objNull, [objNull]], ["_fsm", -1]];

	if (isNull _unit || { _fsm != -1 && { _fsm != (_unit getVariable ["bcombat_fsm", -1]) } }) exitWith {};

	if (bcombat_debug_enable && { 1 in bcombat_debug_levels }) then {
		private _msg = format ["[%1] suppression.fsm end state", _unit];
		[_msg, 1] call bcombat_fnc_debug;
	};

	[_unit] call bcombat_fnc_suppression_reset;

	if (local _unit && { alive _unit } && { !isPlayer _unit }) then {
		[_unit, 0] call bcombat_fnc_suppression_apply_skills;
		_unit setUnitPosWeak "AUTO";
	};
};

// Called ONLY from within suppression.fsm
bcombat_fnc_suppression = {
	params [["_unit", objNull, [objNull]], ["_level", 0, [0]]];

	if ([_unit] call bcombat_fnc_is_ai_unit && { !(captive _unit) } && { !(fleeing _unit) }) then {
		[_unit, _level] call bcombat_fnc_suppression_apply_skills;

		if (bcombat_debug_enable && { 9 in bcombat_debug_levels }) then {
			private _msg = format [
				"bcombat_fnc_suppression() - Unit=%1, suppression=%2, aimingAccuracy=[%3/%4], fleeing=%5",
				_unit,
				_level,
				_unit skill "aimingAccuracy",
				_unit getVariable "bcombat_skill_ac",
				fleeing _unit
			];
			[_msg, 9] call bcombat_fnc_debug;
		};
	};
};

bcombat_fnc_suppress = {
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]], ["_duration", 0.1, [0]]];

	if (bcombat_debug_enable && { 40 in bcombat_debug_levels }) then {
		private _msg = format ["bcombat_fnc_suppress() - unit=%1, enemy=%2, duration=%3", _unit, _enemy, _duration];
		[_msg, 40] call bcombat_fnc_debug;
	};

	if (
		[_unit] call bcombat_fnc_is_ai_unit
		&& { !(fleeing _unit) }
		&& { !(captive _unit) }
		&& { canFire _unit }
		&& { combatMode (group _unit) in ["RED", "YELLOW"] }
	) then {
		_unit suppressFor _duration;
	};
};

bcombat_fnc_stance_set = {
	params [
		["_unit", objNull, [objNull]],
		["_timeout_min", 0, [0]],
		["_timeout_mid", 0, [0]],
		["_timeout_max", 0, [0]]
	];

	if !([_unit] call bcombat_fnc_is_ai_unit) exitWith { "" };

	private _stance = [_unit] call bcombat_fnc_stance_get;
	private _speed = vectorMagnitude (velocity _unit);
	private _st = "";
	private _time = time;
	private _task = [_unit] call bcombat_fnc_task_get_name;
	private _expDest = expectedDestination _unit;
	private _dest = if (_expDest isNotEqualTo []) then { _expDest select 0 } else { [] };

	switch (true) do {
		// move to cover stance override
		case (_task == "bcombat_fnc_task_move_to_cover" && { _dest isNotEqualTo [] } && { _unit distance _dest > 5 } && { _speed > 0 }): {
			_st = "Up";
		};

		case (_time > _timeout_mid && { _speed >= 2.75 }): { // sprint
			_st = "Up";
		};

		case (_time > _timeout_mid && { _stance in ["Middle", "Down", "Up"] && { unitPos _unit != "Auto" } }): {
			_st = "Middle";
		};

		case (_time > _timeout_min && { _speed >= 0.8 }): {
			_st = "Middle";
		};

		case (_time < _timeout_min): {
			if ((getPosATL _unit) select 2 > 0.25) then {
				_st = "Middle";
			} else {
				private _enemy = _unit findNearestEnemy _unit;

				if (!(isNull _enemy) && { _unit distance _enemy < bcombat_stance_prone_min_distance }) then {
					_st = "Middle";
				} else {
					_st = "Down";
				};
			};
		};

		case (_time < _timeout_max): {
			_st = "Middle";
		};

		case (_time > _timeout_max): {
			_st = "Auto";
		};
	};

	if (bcombat_debug_enable && { 7 in bcombat_debug_levels }) then {
		private _msg = format [
			"bcombat_fnc_stance_set() - unit=%1, stance=%2 (is=%5), current h=%3, speed=%4",
			_unit,
			_st,
			((aimPos _unit) select 2) - ((getPosASL _unit) select 2),
			_speed,
			_stance
		];
		[_msg, 7] call bcombat_fnc_debug;
	};

	if (_st == _stance) then {
		_st = "";
	};

	_st
};
