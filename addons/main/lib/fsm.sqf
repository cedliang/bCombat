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

// Time and level arithmetic is pure. State and the one-second schedule stay with the callers.
bcombat_fnc_suppression_gain = {
	params ["_level", "_penalty"];
	((ceil (_level + (100 - _level) * _penalty / 100)) max 0) min 100
};

bcombat_fnc_suppression_accumulate = {
	params [
		["_unit", objNull, [objNull]],
		["_penalty", 0, [0]],
		["_timeout_min", 0, [0]],
		["_timeout_mid", 0, [0]],
		["_timeout_max", 0, [0]]
	];

	if !([_unit] call bcombat_fnc_suppression_can_run) exitWith { false };

	private _isNew = !(_unit getVariable ["bcombat_suppression_active", false]);
	if (_isNew) then {
		_unit setVariable ["bcombat_suppression_active", true];
		_unit setVariable ["bcombat_suppression_stance_anim", -3];
		_unit setVariable ["bcombat_suppression_stance_wait", 0];
		bcombat_suppression_units pushBackUnique _unit;
		call bcombat_fnc_suppression_ensure_pfh;

		if (bcombat_debug_enable && { 5 in bcombat_debug_levels }) then {
			private _msg = format ["Suppression tracking unit=%1 - started", _unit];
			[_msg, 5] call bcombat_fnc_debug;
		};
	};

	// Deterministic diminishing-returns accumulation across rapid back-to-back events.
	if (_penalty > 0) then {
		private _curLevel = _unit getVariable ["bcombat_suppression_level", 0];
		_unit setVariable ["bcombat_suppression_level", [_curLevel, _penalty] call bcombat_fnc_suppression_gain];
		_unit setVariable ["bcombat_suppression_recover_rem", 0];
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

	true
};

// Alertness: the second morale channel. Perception events (contact, a casualty, a scream, gunfire or
// a distant explosion heard) raise it; incoming fire raises suppression instead. Alertness never touches accuracy
// or spot distance. Its posture effect is the stance window those events open (bcombat_fnc_suppression_accumulate
// with no penalty); the level itself is a 0-100 input for later consumers (pre-emptive
// cover on contact, the cover decision's score).
// Stored as [level, time, source, anchorASL, errorM] and decayed on read, so it costs nothing per frame.
bcombat_alert_half_life = 30;
// An explosion this close (m) suppresses; one farther off only alerts.
bcombat_alert_explosion_near = 30;

bcombat_fnc_alert_decay = {
	params ["_level", "_elapsed", "_halfLife"];
	_level * (0.5 ^ (_elapsed / _halfLife))
};

bcombat_fnc_alert_gain = {
	params ["_cur", "_intensity"];
	((_cur + (100 - _cur) * (_intensity min 100) / 100) max 0) min 100
};

bcombat_fnc_alert_raw = {
	params [["_unit", objNull, [objNull]]];

	(_unit getVariable ["bcombat_alert", []]) params [["_level", 0], ["_time", 0]];
	if (_level <= 0) exitWith { 0 };
	[_level, time - _time, bcombat_alert_half_life] call bcombat_fnc_alert_decay
};

// Overlay only. The engine's timestamped knowledge expires independently of event accumulation.
// Even when maintenance stops, a read cannot refresh that knowledge or write the minimum back.
bcombat_alert_watch_minimum = 20;
bcombat_alert_watch_range = 150;
bcombat_fnc_alertness = {
	params [["_unit", objNull, [objNull]]];
	private _raw = [_unit] call bcombat_fnc_alert_raw;
	if (_raw >= bcombat_alert_watch_minimum || { bcombat_alert_contact <= 0 }
		|| { isNull _unit || { !local _unit } || { !alive _unit } }) exitWith { _raw };
	private _enemy = _unit findNearestEnemy _unit;
	if ([_unit, _enemy, bcombat_alert_watch_range] call bcombat_fnc_fresh_contact) exitWith { bcombat_alert_watch_minimum };
	_raw
};

// [source, anchorASL, errorM] of the last event that raised alertness. The anchor is perceived only: the threat
// anchor of the enemy behind the event (with its error), or where a distant explosion went off, or [] when there is
// none (a casualty, a scream, an enemy the soldier cannot place).
bcombat_fnc_alert_source = {
	params [["_unit", objNull, [objNull]]];

	(_unit getVariable ["bcombat_alert", []]) params [["_level", 0], ["_time", 0], ["_source", ""], ["_anchorASL", []], ["_error", -1]];
	[_source, _anchorASL, _error]
};

bcombat_fnc_alert_raise = {
	params [
		["_unit", objNull, [objNull]],
		["_intensity", 0, [0]],
		["_source", "", [""]],
		["_anchorASL", [], [[]]],
		["_error", -1, [0]]
	];

	if (_intensity <= 0 || { !([_unit] call bcombat_fnc_is_ai_unit) }) exitWith { false };

	// Diminishing returns, as suppression accumulates.
	private _cur = [_unit] call bcombat_fnc_alert_raw;
	private _new = [_cur, _intensity] call bcombat_fnc_alert_gain;
	_unit setVariable ["bcombat_alert", [_new, time, _source, _anchorASL, _error]];

	[{ format ["alert unit=%1 source=%2 +%3 level %4 -> %5", _unit, _source, _intensity, round _cur, round _new] }, 5] call bcombat_fnc_debug;
	true
};

bcombat_fnc_suppression_react = {
	params ["_unit", "_event", "_enemy"];

	[_unit, _event, _enemy] call bcombat_fnc_suppression_step;
	private _stanceWait = _unit getVariable ["bcombat_suppression_stance_wait", 0];

	_unit setVariable ["bcombat_suppression_next_recover", time + 1];
	_unit setVariable ["bcombat_suppression_next_stance", _stanceWait max (time + 3)];
};

// Pure-SQF suppression trigger for callers that do not choose an action first.
bcombat_fnc_fsm_trigger = {
	if (canSuspend) exitWith { [bcombat_fnc_fsm_trigger, _this] call CBA_fnc_directCall };
	params [
		["_unit", objNull, [objNull]],
		["_event", 0, [0]],
		["_penalty", 0, [0]],
		["_timeoutMin", 0, [0]],
		["_timeoutMid", 0, [0]],
		["_timeoutMax", 0, [0]],
		["_enemy", objNull, [objNull]]
	];

	if !([_unit] call bcombat_fnc_is_ai_unit) exitWith { false };
	if (!isNull _enemy) then { _unit setVariable ["bcombat_suppression_threat", [_enemy, time]]; };
	if (_penalty > 5) then { [_unit, _enemy] call bcombat_fnc_danger; };
	if !([_unit, _penalty, _timeoutMin, _timeoutMid, _timeoutMax] call bcombat_fnc_suppression_accumulate) exitWith { false };
	[_unit, _event, _enemy] call bcombat_fnc_suppression_react;
	true
};

bcombat_fnc_process_danger_queue = {
	params [["_unit", objNull, [objNull]], ["_queue", [], [[]]]];

	if (isNull _unit || { !local _unit } || { !alive _unit } || { _queue isEqualTo [] }) exitWith { [] };

	private _penalty = 0;
	private _alert = 0;
	private _alertEscalate = 0;
	private _alertTop = 0;
	private _alertSource = [];
	private _timeout_min = 0;
	private _timeout_mid = 0;
	private _timeout_max = 0;
	private _processed = [];
	private _ret = [];
	private _hadContact = nil;

	// [value, timeout_min, timeout_mid, timeout_max, channel]. Channel "s" adds suppression (accuracy, spotting);
	// "a" raises alertness only. The timeouts open the same stance window either way.
	// Cause 4 is "s" within bcombat_alert_explosion_near and "a" (bcombat_alert_noise) beyond it.
	private _dictionary = [
		[bcombat_alert_contact, 0, (15 + random 15), (60 + random 30), "a"],		// 0 DCEnemyDetected
		[0, 0, 0, 0, "s"],															// 1 DCFire
		[bcombat_penalty_wounded, 10, 15 + random 15, 60 + random 30, "s"],		// 2 DCHit
		[bcombat_alert_enemy_close, 0, 15 + random 15, 60 + random 30, "a"],		// 3 DCEnemyNear
		[bcombat_penalty_explosion, 10, 15 + random 15, 60 + random 30, "s"],		// 4 DCExplosion
		[bcombat_alert_casualty, 0, 15 + random 15, 60 + random 30, "a"],			// 5 DCDeadBodyGroup
		[0, 0, 0, 0, "s"],															// 6 DCDeadBody
		[bcombat_alert_scream, 0, 0, 60 + random 30, "a"],							// 7 DCScream
		[0, 0, 0, 0, "s"],															// 8 DCCanFire
		[0, 0, 0, 0, "s"],															// 9 DCBulletClose (ignored: the Suppressed EH senses bullets)
		[bcombat_alert_enemy_close, 0, 15 + random 15, 60 + random 30, "a"]		// 10 DCVehicleThreat
	];

	// Priority order across danger causes 0..10 (Cause 9 is ignored and excluded from _ret).
	private _priors = [20, 4, 8, 3, 5, 12, 1, 0, 15, -1, 6];
	private _selectedPriority = -1;

	{
		_x params [["_cause", -1, [0]], ["_dangerPos", [0, 0, 0], [[]]], ["_dangerUntil", 0, [0]], ["_enemy", objNull, [objNull]]];

		// Cause 9 (DCBulletClose) is not a sensor: the Suppressed EH carries every close pass.
		if (_cause == 9) then { continue; };

		private _hash = format ["%1-%2", _enemy, _cause];

		private _priority = if (_cause >= 0) then { _priors param [_cause, -1] } else { -1 };

		// Filter out non-suppressing / problematic events ("fired near", "dead enemy")
		// and require a valid enemy object for enemy-targeted causes (0, 3, 8).
		if (
			_priority >= 0
			&& { !(_cause in [1, 6]) }
			&& { isNull _enemy || { vehicle _unit != vehicle _enemy } }
			&& { !(_cause in [0, 3, 8]) || { !isNull _enemy } }
			&& { bcombat_danger_max_distance < 0 || { _unit distance _dangerPos < bcombat_danger_max_distance } }
			&& { _processed find _hash == -1 }
		) then {
			if (_cause == 0) then {
				private _seen = ((_unit targetKnowledge _enemy) select 2) >= 0;
				if (!_seen) then {
					[{ format ["perception contact unit=%1 enemy=%2 first=false seen=false", _unit, _enemy] }, 3] call bcombat_fnc_debug;
					continue;
				};
				if (isNil "_hadContact") then {
					// Treat active suppression/contact cooldown or any prior live known enemy as already in contact.
					_hadContact = ([_unit] call bcombat_fnc_suppression_is_active) || {
						private _detected = (_queue select { (_x param [0, -1]) == 0 }) apply { _x param [3, objNull] };
						((_unit targets [true, 500]) - _detected) findIf { alive _x } >= 0
					};
				};
				[{ format ["perception contact unit=%1 enemy=%2 first=%3 seen=true", _unit, _enemy, !_hadContact] }, 3] call bcombat_fnc_debug;
				if (_hadContact) then { continue };
				_hadContact = true;
			};
			_processed pushBack _hash;
			private _c = _dictionary select _cause;
			_c params ["_p", "", "", "", "_channel"];

			if (_cause == 4) then {
				private _d = _unit distance _dangerPos;
				if (_d > bcombat_alert_explosion_near) then {
					_channel = "a";
					_p = [0, bcombat_alert_noise] select (_d < 100);
				} else {
					_p = _p * (1 - (_d / 100));
				};
			};

			if (_channel == "a") then {
				_alert = _alert + _p;
				// A distant explosion did not escalate the group before alertness was split from suppression
				// (its penalty was near 0); keep it so.
				if (_cause != 4) then { _alertEscalate = _alertEscalate + _p; };
			} else {
				_penalty = _penalty + _p;
			};

			private _v = time + (_c select 1);
			if (_v > _timeout_min) then { _timeout_min = _v; };

			_v = time + (_c select 2);
			if (_v > _timeout_mid) then { _timeout_mid = _v; };

			_v = time + (_c select 3);
			if (_v > _timeout_max) then { _timeout_max = _v; };

			if (_cause in [0, 3, 8] && { !isNull _enemy }) then {
				[_unit, _enemy] call bcombat_fnc_reveal;
			};

			// The strongest alertness event names the source; its anchor is perceived only.
			if (_channel == "a" && { _p > _alertTop }) then {
				_alertTop = _p;
				private _source = ["contact", "enemy close", "explosion", "casualty", "scream", "vehicle"] select ([0, 3, 4, 5, 7, 10] find _cause);
				_alertSource = switch (true) do {
					case (_cause in [0, 3, 10]): {
						([_unit, _enemy] call bcombat_fnc_get_threat_anchor) params ["_ok", "_anchorASL", "_error"];
						[_source, [[], _anchorASL] select _ok, [-1, _error] select _ok]
					};
					case (_cause == 4): { [_source, AGLToASL _dangerPos, -1] };
					default { [_source, [], -1] };
				};
			};

			if (_priority > _selectedPriority) then {
				_selectedPriority = _priority;
				_ret = _x;
			};

			if (bcombat_debug_enable && { 1 in bcombat_debug_levels }) then {
				private _enemyDist = if (isNull _enemy) then { -1 } else { _unit distance _enemy };
				private _msg = format [
					"bcombat_fnc_process_danger_queue() - Unit=%1, Enemy=%2, Cause=%3, Channel=%8, Value=%4, Penalty sum=%5, Alert sum=%9, distance1=%6, distance2=%7",
					_unit,
					_enemy,
					_cause,
					_p,
					_penalty,
					_enemyDist,
					_unit distance _dangerPos,
					_channel,
					_alert
				];
				[_msg, 1] call bcombat_fnc_debug;
			};
		};
	} forEach _queue;

	private _skillScale = 1 - (_unit getVariable ["bcombat_skill", 1]);
	if (_alert > 0) then {
		private _raised = ([_unit, _alert] + _alertSource) call bcombat_fnc_alert_raise;
		// Before alertness was split from suppression, contact and casualties escalated the group through the
		// skill-scaled suppression penalty they shared with this batch (fsm_trigger escalates above 5). Keep exactly
		// that: the same sum and scale, here only when the suppression part alone does not escalate, so skilled soldiers
		// (skill >= 0.8) still do not.
		if (_raised && { (_penalty + _alertEscalate) * _skillScale > 5 } && { _penalty * _skillScale <= 5 }) then {
			[_unit, objNull] call bcombat_fnc_danger;
		};
	};

	if (_penalty > 0 || { _alert > 0 }) then {
		if (_penalty > 0) then {
			_penalty = ((_penalty * _skillScale) min 100) max 1;
		};
		// With no suppression penalty this only opens the stance window: alertness's posture (crouch).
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

	private _view = [_unit, _topEnemy] call bcombat_fnc_visibility;
	if (_view <= bcombat_visibility_threshold) exitWith {
		[{ format ["perception danger unit=%1 enemy=%2 cause=%3 view=%4 direct=false", _unit, _topEnemy, _topCause, _view] }, 3] call bcombat_fnc_debug;
	};
	// A danger callback can be the last clear view before the next sweep.
	[_unit, _topEnemy, _unit targetKnowledge _topEnemy, _view] call bcombat_fnc_position_observe;
	private _dist = _unit distance _topEnemy;
	private _speed = vectorMagnitude (velocity _unit);
	private _expDest = expectedDestination _unit;

	if (
		canFire _unit
		&& { !(fleeing _unit) }
		&& { !(captive _unit) }
		&& { _speed <= 3.5 || { _dist < 50 } || { (assignedTarget _unit) == _topEnemy } }
		&& { [_unit] call bcombat_fnc_may_open_fire }
		&& { _dist < 50 || { [_unit, _topEnemy] call bcombat_fnc_knprec < 2 } }
		&& { _dist < 50 || { random 100 > (_unit getVariable ["bcombat_suppression_level", 0]) } }
		&& { _dist < ([_unit] call bcombat_fnc_weapon_max_range) }
		&& { _dist < 50 || { !([_unit, true] call bcombat_fnc_is_command_busy) } }
		&& {
			_dist < 150
			|| { combatMode _unit == "RED" }
			|| { _speed < 3.5 }
			|| { [currentWeapon _unit] call bcombat_fnc_is_mgun }
			|| { (assignedTarget _unit) == _topEnemy }
			|| {
				_ang < 60
				&& {
					(waypointPosition [group _unit, currentWaypoint (group _unit)]) distance _topEnemy < 150
					|| { _expDest isNotEqualTo [] && { (_expDest select 0) distance _topEnemy < 150 } }
				}
			}
		}
	) then {
		if !([_unit, _topEnemy, false] call bcombat_fnc_lof_can_dispatch) exitWith {
			"bcombat_stats_lof_blocked" call bcombat_fnc_increment_player_stat;
			[{ format ["lof danger-blocked unit=%1 enemy=%2 cause=%3 dist=%4", _unit, _topEnemy, _topCause, _dist] }, 8] call bcombat_fnc_debug;
		};

		if (bcombat_debug_enable && { 8 in bcombat_debug_levels }) then {
			private _msg = format ["danger.fsm - OPEN FIRE: unit=%1, enemy=%2, distance=%3, angle=%4", _unit, _topEnemy, _dist, _ang];
			[_msg, 8] call bcombat_fnc_debug;
		};

		[_unit, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_topEnemy, 1]] call bcombat_fnc_task_set;
		"bcombat_stats_fire" call bcombat_fnc_increment_player_stat;
	};
};

// Fallback gesture for danger.fsm Signal_enemy, for a soldier in bCombat's scope and within the detail distance that it
// is not handling now, such as a captive or a fleeing one. With bCombat off, for a soldier the mission left out and
// for one beyond the detail distance, Arma acts alone.
bcombat_fnc_danger_signal_enemy = {
	params [["_unit", objNull, [objNull]]];

	if (isNull _unit || { !alive _unit } || { !local _unit } || { isPlayer _unit } || { !([_unit] call bcombat_fnc_in_scope) } || { !([_unit] call bcombat_fnc_is_in_detail_range) }) exitWith {};

	private _last = _unit getVariable ["lastGestFreezeT", -1000];
	if (_last + 25 < time) then {
		if (random 10 < 3 && { count (units (group _unit)) > 1 }) then {
			_unit playAction "gestureFreeze";
		};

		_unit setVariable ["lastGestFreezeT", time];
	};
};

// Vanilla fallback for danger.fsm Cause 8 (CAN FIRE): may this soldier pause its movement to fire? An
// unconscious soldier cannot fire, and a pause taken while it is down outlives the revive (command_ownership.md
// §4.5), so it never pauses. Nor does a soldier with a bCombat task: a pause of 4 to 8 s between the order and the
// first step of a walk to cover read as a speed lock and called the walk off. Nor does a soldier outside bCombat's
// scope or beyond the detail distance: Arma's own infantry has no such stop, so switching bCombat off, leaving him out
// or standing far from every player must not add one.
bcombat_fnc_danger_fallback_may_stop = {
	params [["_unit", objNull, [objNull]]];

	local _unit
		&& { [_unit] call bcombat_fnc_in_scope }
		&& { [_unit] call bcombat_fnc_is_in_detail_range }
		&& { alive _unit }
		&& { lifeState _unit != "INCAPACITATED" }
		&& { isNull objectParent _unit }
		&& { combatMode (group _unit) in ["RED", "YELLOW"] }
		&& { unitCombatMode _unit in ["RED", "YELLOW"] }
		&& { getForcedSpeed _unit < 0 }
		&& { !([_unit] call bcombat_fnc_has_task) }
};
