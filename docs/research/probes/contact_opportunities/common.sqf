// Shared read-only helpers and diagnostics for contact-opportunity research probes.
// Never mutates unit AI state, never calls reveal, and never draws random numbers.

CO_idByNet = createHashMap;
CO_unitById = createHashMap;
CO_fallbackSignal = 0;
CO_fallbackStop = 0;

CO_register = {
	params ["_id", "_unit"];
	if (isNull _unit) exitWith {};
	CO_idByNet set [netId _unit, _id];
	CO_unitById set [_id, _unit];
};

CO_nameOf = {
	params [["_obj", objNull, [objNull]]];
	if (isNull _obj) exitWith { "" };
	private _id = CO_idByNet get (netId _obj);
	if (!isNil "_id") exitWith { _id };
	format ["other:%1:%2", typeOf _obj, netId _obj]
};

// Wrap vanilla fallback handlers purely to verify full-detail AI never fall through.
CO_installFallbackCheck = {
	if (!isNil "CO_origFallbackSignal") exitWith {};
	CO_origFallbackSignal = bcombat_fnc_danger_signal_enemy;
	bcombat_fnc_danger_signal_enemy = {
		if ([_this param [0, objNull]] call bcombat_fnc_in_scope) then { CO_fallbackSignal = CO_fallbackSignal + 1; };
		_this call CO_origFallbackSignal
	};
	CO_origFallbackStop = bcombat_fnc_danger_fallback_may_stop;
	bcombat_fnc_danger_fallback_may_stop = {
		if ([_this param [0, objNull]] call bcombat_fnc_in_scope) then { CO_fallbackStop = CO_fallbackStop + 1; };
		_this call CO_origFallbackStop
	};
};

CO_removeFallbackCheck = {
	if (!isNil "CO_origFallbackSignal") then {
		bcombat_fnc_danger_signal_enemy = CO_origFallbackSignal;
		CO_origFallbackSignal = nil;
	};
	if (!isNil "CO_origFallbackStop") then {
		bcombat_fnc_danger_fallback_may_stop = CO_origFallbackStop;
		CO_origFallbackStop = nil;
	};
};

// Pure read-only snapshot of a unit's current state and active task/ownership.
CO_unitSnap = {
	params ["_u"];
	private _pos = getPosATL _u;
	private _taskName = [_u] call bcombat_fnc_task_get_name;
	private _task = _u getVariable ["bcombat_task", []];
	private _taskPrio = if (_taskName != "" && { count _task >= 3 }) then { _task select 2 } else { -1 };
	private _taskEnemy = "";
	if (_taskName == "bcombat_fnc_task_fire") then {
		private _st = _u getVariable "bcombat_fire_state";
		if (!isNil "_st") then { _taskEnemy = [_st getOrDefault ["enemy", objNull]] call CO_nameOf; };
	};
	private _alertArr = _u getVariable ["bcombat_alert", []];
	private _alertSrc = _alertArr param [2, ""];
	[
		[round ((_pos select 0) * 100) / 100, round ((_pos select 1) * 100) / 100],
		round ((vectorMagnitude (velocity _u)) * 100) / 100,
		round (getDir _u),
		alive _u,
		local _u,
		[_u] call bcombat_fnc_is_in_detail_range,
		behaviour _u,
		combatMode (group _u),
		unitCombatMode _u,
		currentCommand _u,
		_taskName,
		_taskPrio,
		_taskEnemy,
		[assignedTarget _u] call CO_nameOf,
		[getAttackTarget _u] call CO_nameOf,
		_u getVariable ["bcombat_suppression_level", 0],
		[_u] call bcombat_fnc_suppression_is_active,
		round (([_u] call bcombat_fnc_alert_raw) * 100) / 100,
		_alertSrc,
		[_u, "move"] call bcombat_fnc_owner_holds,
		[_u] call bcombat_fnc_cover_moving,
		[_u] call bcombat_fnc_grenade_evading,
		canFire _u,
		_u ammo (currentWeapon _u),
		[_u] call bcombat_fnc_is_ai_unit
	]
};

// Pure read-only evaluation of one raw queue entry against danger_handle_queue eligibility
// and task_set admission rules. Never calls reveal, random, or any mutating command.
CO_entryEval = {
	params ["_u", "_entry", "_queue"];
	_entry params [["_cause", -1, [0]], ["_dPos", [0, 0, 0], [[]]], ["_dUntil", 0, [0]], ["_enemy", objNull, [objNull]]];

	private _priors = [20, 4, 8, 3, 5, 12, 1, 0, 15, -1, 6];
	private _prio = if (_cause >= 0) then { _priors param [_cause, -1] } else { -1 };
	private _eId = [_enemy] call CO_nameOf;
	private _eNull = isNull _enemy;
	private _eAlive = !_eNull && { alive _enemy };
	private _eHostile = !_eNull && { [_u, _enemy] call bcombat_fnc_is_enemy };
	private _dPosDist = if (count _dPos >= 2) then { round ((_u distance _dPos) * 100) / 100 } else { -1 };

	// Filter check (mirrors process_danger_queue lines 218-233, minus dedup which is batch-level).
	private _filterReason = switch (true) do {
		case (_cause == 9): { "cause9_ignored" };
		case (_prio < 0): { "invalid_cause" };
		case (_cause in [1, 6]): { "filtered_cause_1_6" };
		case (!_eNull && { vehicle _u == vehicle _enemy }): { "same_vehicle" };
		case (_cause in [0, 3, 8] && { _eNull }): { "null_enemy" };
		case (bcombat_danger_max_distance >= 0 && { _u distance _dPos >= bcombat_danger_max_distance }): { "beyond_danger_max_dist" };
		default { "pass" };
	};

	// Personal knowledge and geometry (read-only).
	private _knows = -1;
	private _gKnows = false;
	private _uKnows = false;
	private _lastSeen = -1;
	private _lastEndang = -1;
	private _kSide = "";
	private _kErr = 1000;
	private _kIgn = false;
	private _knprec = 1000;
	private _dist = -1;
	private _ang = -1;
	private _vis = -1;
	private _lofClear = true;
	private _inTargets = false;

	if (!_eNull) then {
		_knows = round ((_u knowsAbout _enemy) * 1000) / 1000;
		private _raw = _u targetKnowledge _enemy;
		_gKnows = _raw select 0;
		_uKnows = _raw select 1;
		_lastSeen = _raw select 2;
		_lastEndang = _raw select 3;
		_kSide = str (_raw select 4);
		_kErr = if ((_raw select 5) > 999) then { 1000 } else { round ((_raw select 5) * 1000) / 1000 };
		_kIgn = _raw param [7, false];
		_knprec = if (_gKnows || { _uKnows }) then { _raw select 5 } else { 1000 };
		_dist = round ((_u distance _enemy) * 100) / 100;
		_ang = round (([_u, _enemy] call bcombat_fnc_relativeDirTo) * 100) / 100;
		_vis = round (([_u, _enemy] call bcombat_fnc_visibility) * 1000) / 1000;
		_lofClear = [_u, _enemy, false] call bcombat_fnc_lof_can_dispatch;
		_inTargets = _enemy in (_u targets [true, 500]);
	};

	// Evaluate danger_handle_queue eligibility gates in exact code order (lines 361-406).
	// Does NOT roll random 100 > supLevel; reports supLevel separately.
	private _speed = vectorMagnitude (velocity _u);
	private _sup = _u getVariable ["bcombat_suppression_level", 0];
	private _wRange = [_u] call bcombat_fnc_weapon_max_range;
	private _expDest = expectedDestination _u;
	private _eligReason = switch (true) do {
		case (!([_u] call bcombat_fnc_is_ai_unit)): { "not_ai_unit" };
		case !(_cause in [0, 3, 8]): { "non_fire_cause" };
		case (_eNull || { !_eAlive }): { "enemy_null_or_dead" };
		case (_cause == 8 && { _ang >= 104 }): { "angle_c8" };
		case (_cause in [0, 3] && { _ang >= 75 }): { "angle_c03" };
		case (_cause in [0, 3] && { _knprec >= 2 }): { "knprec_c03" };
		case (_vis <= bcombat_visibility_threshold): { "visibility" };
		case (!(canFire _u)): { "cannot_fire" };
		case (fleeing _u): { "fleeing" };
		case (captive _u): { "captive" };
		case !(_speed <= 3.5 || { _dist < 50 } || { (assignedTarget _u) == _enemy }): { "speed_gt_3_5" };
		case (!([_u] call bcombat_fnc_may_open_fire)): { "hold_fire" };
		case !(_dist < 50 || { _knprec < 2 }): { "knprec_far" };
		case !(_dist < _wRange): { "beyond_weapon_range" };
		case !(_dist < 50 || { !([_u, true] call bcombat_fnc_is_command_busy) }): { "command_busy" };
		case !(
			_dist < 150
			|| { combatMode _u == "RED" }
			|| { _speed < 3.5 }
			|| { [currentWeapon _u] call bcombat_fnc_is_mgun }
			|| { (assignedTarget _u) == _enemy }
			|| {
				_ang < 60
				&& {
					(waypointPosition [group _u, currentWaypoint (group _u)]) distance _enemy < 150
					|| { _expDest isNotEqualTo [] && { (_expDest select 0) distance _enemy < 150 } }
				}
			}
		): { "far_range_gate" };
		case (!_lofClear): { "lof_blocked" };
		default { "eligible" };
	};

	// Predict task_set admission for task_fire([_enemy, 1], prio=1) without mutating anything.
	private _curTask = _u getVariable "bcombat_task";
	private _hasLiveFire = !isNil "_curTask"
		&& { _curTask isEqualType [] }
		&& { count _curTask >= 3 }
		&& { (_curTask select 1) == "bcombat_fnc_task_fire" }
		&& { (_curTask select 0) isEqualType scriptNull }
		&& { !scriptDone (_curTask select 0) };
	private _curFireEnemy = if (_hasLiveFire) then {
		(_u getVariable ["bcombat_fire_state", createHashMap]) getOrDefault ["enemy", objNull]
	} else { objNull };
	private _admitPred = switch (true) do {
		case (_eNull || { _u == _enemy }): { "invalid_enemy" };
		case (!([_u] call bcombat_fnc_is_ai_unit)): { "refuse_not_ai" };
		case (!([_u] call bcombat_fnc_may_open_fire)): { "refuse_hold_fire" };
		case (_kIgn): { "refuse_ignored" };
		case (_hasLiveFire && { !isNull _curFireEnemy } && { _enemy == _curFireEnemy }): { "refresh_same" };
		case (_hasLiveFire && { bcombat_task_prio_fire_normal > (_curTask select 2) }): { "refresh_preempt_init" };
		case ([_u] call bcombat_fnc_grenade_evading): { "refuse_grenade" };
		case (!([_u, bcombat_task_prio_fire_normal] call bcombat_fnc_owner_may_act)): { "refuse_owner_busy" };
		default { "admit_new" };
	};

	private _seenLog = if (_lastSeen < 0) then { -1 } else { round (_lastSeen * 1000) / 1000 };
	private _seenAge = if (_lastSeen < 0) then { -1 } else { round (((time - _lastSeen) max 0) * 1000) / 1000 };
	[
		_cause,
		_prio,
		_eId,
		_eAlive,
		_eHostile,
		_dPosDist,
		_filterReason,
		_knows,
		[_gKnows, _uKnows, _lastSeen >= 0, _lastSeen > 0, _seenLog, _seenAge, _kSide, _kErr, _kIgn, _inTargets],
		_dist,
		_ang,
		_vis,
		_lofClear,
		_eligReason,
		_admitPred,
		(_dist >= 50 && { _sup > 0 })
	]
};

// Wait until _unit acquires personal sight of _enemy with tight precision and clear view.
CO_waitPersonalSight = {
	params ["_unit", "_enemy", ["_timeout", 12]];
	[{
		private _k = _unit targetKnowledge _enemy;
		(_k select 2) > 0
			&& { (_k select 0) || { _k select 1 } }
			&& { (_k select 5) < 2 }
			&& { [_unit, _enemy] call bcombat_fnc_is_visible }
	}, _timeout, 0.05] call BCT_waitUntil
};

// Place a full-height concrete wall perpendicular to the line from _from to _to at fraction _frac.
CO_placeScreen = {
	params ["_from", "_to", ["_distFromObserver", 12]];
	private _p0 = getPosATL _from;
	private _p1 = getPosATL _to;
	private _dir = _from getDir _to;
	private _dx = (sin _dir) * _distFromObserver;
	private _dy = (cos _dir) * _distFromObserver;
	private _pos = [(_p0 select 0) + _dx, (_p0 select 1) + _dy, 0];
	private _w = createVehicle ["Land_CncWall4_F", _pos, [], 0, "CAN_COLLIDE"];
	_w setDir _dir;
	_w setPosATL _pos;
	_w
};

// Log all relevant bCombat gameplay settings to confirm defaults (plus degradation=-1).
CO_logSettings = {
	[
		"settings",
		bcombat_enable,
		bcombat_degradation_distance,
		bcombat_danger_max_distance,
		bcombat_danger_fsm_timeout,
		bcombat_allow_reveal,
		bcombat_allow_targeting,
		bcombat_allow_fire_back,
		bcombat_allow_fire_back_group,
		bcombat_allow_suppressive_fire,
		bcombat_allow_cover,
		bcombat_allow_halt_cover,
		bcombat_allow_contact_cover,
		bcombat_allow_initiative,
		bcombat_allow_pursuit,
		bcombat_allow_lof_safety,
		bcombat_allow_lof_sidestep,
		bcombat_alert_contact,
		bcombat_alert_casualty,
		bcombat_alert_enemy_close,
		bcombat_visibility_threshold
	] call BCR_log;
};
