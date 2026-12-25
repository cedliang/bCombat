// ----------------------------------------
// bCombat Library: grenades.sqf
// ----------------------------------------

bcombat_fnc_grenade_throwable = {
	params [
		["_unit", objNull, [objNull]],
		["_enemy", objNull, [objNull]],
		["_distParams", [0, 0, 0], [[]]],
		["_maxhdiff", 0, [0]]
	];

	if (isNull _unit || { isNull _enemy } || { count _distParams < 3 }) exitWith { false };

	[_unit, _enemy, _distParams, _maxhdiff, _unit distance _enemy, getPosASL _enemy, getPosATL _enemy, eyePos _enemy] call bcombat_fnc_throw_envelope
};

// Keep the measured endpoint separate from the range used for the arc and distance limits.
bcombat_fnc_throw_envelope = {
	params ["_unit", "_enemy", "_distParams", "_maxhdiff", "_distance", "_feetASL", "_feetATL", "_eyeASL"];
	_distParams params ["_mindist", "_maxdist", "_safedist"];

	private _hdiff = abs (((getPosASL _unit) select 2) - (_feetASL select 2));
	private _ret = false;
	private _h = _feetATL select 2;

	if (
		_distance > _mindist
		&& { _distance < _maxdist }
		&& { _hdiff < _maxhdiff }
		&& { _h < 0.5 }
	) then {
		private _p = getPosASL _unit;
		_p set [2, (eyePos _unit) select 2];

		private _p1 = [_p select 0, _p select 1, _p select 2];
		private _p2 = _eyeASL;
		private _pm = [
			((_p1 select 0) + (_p2 select 0)) / 2,
			((_p1 select 1) + (_p2 select 1)) / 2,
			((_p1 select 2) + (_p2 select 2)) / 2 + _distance / 2
		];

		private _list = nearestObjects [_feetATL, ["CAManBase", "Car"], _safedist] - [_unit];
		private _fn = _unit countFriendly _list;

		if (_fn == 0) then {
			if (!(terrainIntersectASL [_p1, _pm]) && { !(terrainIntersectASL [_p2, _pm]) }) then {
				if (!(lineIntersects [_p1, _pm, _unit, _enemy]) && { !(lineIntersects [_p2, _pm, _unit, _enemy]) }) then {
					// The lines above leave from the eye at 45 degrees. The grenade flies on an arc that starts lower: the hand
					// throws along a line up to 0.37 m under the eye of a standing or kneeling man, and the grenade falls away
					// from it. A wall whose top lies between sends it back at him, so ask the first four metres again there.
					private _drop = [0.45, 0] select (stance _unit == "PRONE");
					private _ahead = 4 min (_distance / 2);
					private _low = _p1 vectorAdd ((_p1 vectorFromTo [_p2 select 0, _p2 select 1, _p1 select 2]) vectorMultiply _ahead);
					_low set [2, (_p1 select 2) - _drop + _ahead - _ahead ^ 2 / _distance];
					_ret = !(lineIntersects [_p1 vectorAdd [0, 0, -_drop / 4], _low, _unit, _enemy]);
				};
			};
		};
	};

	_ret
};

bcombat_fnc_throw_loaded = {
	params ["_unit", "_magazine", "_muzzle"];
	private _state = _unit weaponState _muzzle;
	(_state select 3) == _magazine && { (_state select 4) > 0 } && { (_state select 5) == 0 } && { (_state select 6) == 0 }
};

bcombat_fnc_throw_is_ready = {
	params ["_unit", "_type"];

	if !([_unit] call bcombat_fnc_is_ai_unit && { [_unit, bcombat_task_prio_throw] call bcombat_fnc_owner_may_act }) exitWith { false };
	[_unit, _type] call bcombat_fnc_throw_slot_free
};

bcombat_fnc_throw_slot_free = {
	params ["_unit", "_type", ["_exclude", objNull]];
	private _frag = _type == "frag";
	private _clock = ["bcombat_smoke_grenade_time", "bcombat_grenade_time"] select _frag;
	private _timeouts = [bcombat_smoke_grenades_timeout, bcombat_grenades_timeout] select _frag;
	private _grp = group _unit;

	if (
		time - (_unit getVariable [_clock, -1e9]) <= (_timeouts select 0)
		|| { time - (_grp getVariable [_clock, -1e9]) <= (_timeouts select 1) }
	) exitWith { false };

	// A pending throw reserves the group cooldown until it fires or is canceled.
	(_timeouts select 1) == 0 || {
		(units _grp findIf {
			// Cancellation after issue can leave smoke awaiting its event.
			_x != _exclude && {
				(!_frag && { ((_x getVariable ["bcombat_throw_override", []]) param [0,""]) == "smoke" })
				|| { ([_x] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_throw"
					&& { ((_x getVariable ["bcombat_task", []]) param [3, []]) param [1, "frag"] == _type } }
			}
		}) == -1
	}
};

bcombat_fnc_queue_throw = {
	if (canSuspend) exitWith { [bcombat_fnc_queue_throw, _this] call CBA_fnc_directCall };
	params ["_unit", "_enemy", "_type", "_muzzle"];

	[_unit, _type] call bcombat_fnc_throw_is_ready
		&& { [_unit, "bcombat_fnc_task_throw", bcombat_task_prio_throw, [_enemy, _type, _muzzle]] call bcombat_fnc_task_set }
};

bcombat_fnc_handle_grenade = {
	params ["_unit"];

	if !([_unit, "frag"] call bcombat_fnc_throw_is_ready) exitWith { false };
	private _muzzle = [_unit, "frag"] call bcombat_fnc_find_throwable_muzzle;
	if (_muzzle == "") exitWith { false };

	private _targets = _unit nearTargets (bcombat_grenades_distance select 1);
	private _ret = false;

	scopeName "grenadeTargetsLoop";

	{
		private _enemy = _x select 4;

		if (
			!(isNull _enemy)
			&& { [_unit, _enemy] call bcombat_fnc_is_enemy }
			&& {
				private _knowledge = [_unit, _enemy] call bcombat_fnc_get_target_knowledge;
				_knowledge params ["_known", "_age", "_error"];
				private _eligible = _known && { _age >= 0 && _age < bcombat_target_memory_seconds } && { _error < 5 };
				[{ format ["perception frag-memory unit=%1 enemy=%2 eligible=%3 age=%4 error=%5", _unit, _enemy, _eligible, _age, _error] }, 3] call bcombat_fnc_debug;
				_eligible
			}
			&& { [_enemy] call bcombat_fnc_is_on_foot }
			&& { vectorMagnitude (velocity _enemy) < 3 }
			&& { !(bcombat_grenades_no_los_only) || { !([_unit, _enemy] call bcombat_fnc_is_visible_simple) } }
			&& { [_unit, _enemy, bcombat_grenades_distance, 5] call bcombat_fnc_grenade_throwable }
		) then {
			if ([_unit, _enemy, "frag", _muzzle] call bcombat_fnc_queue_throw) then {
				_ret = true;
				breakTo "grenadeTargetsLoop";
			};
		};
	} forEach _targets;

	_ret
};

// Personal sight is stricter than cover knowledge. The timestamp of danger or a
// group report must never substitute for the soldier's own last sighting.
bcombat_fnc_smoke_fix = {
	params ["_unit", "_raw"];
	if (count _raw < 7) exitWith { [] };
	_raw params ["", "_personal", "_seen", "", "_side", "_error", "_pos", ["_ignored", false]];
	if (!_personal || { _ignored } || { _seen < 0 } || { time - _seen > 1 }
		|| { side _unit getFriend _side >= 0.6 } || { _side == sideUnknown }
		|| { _error >= 25 } || { count _pos != 3 } || { _pos isEqualTo [0,0,0] }) exitWith { [] };
	private _range = _unit distance2D _pos;
	if !([time - _seen, _error, _range] call bcombat_fnc_precise_fix) exitWith { [] };
	if (_range <= 50) exitWith { [] };
	private _point = +_pos;
	_point set [2, (_point select 2) max (getTerrainHeightASL _point + 1.5)];
	[_point, (getPosASL _unit) distance _point, _seen]
};

// Only use observed geometry to veto a personally identified, still visible contact.
// Range, aim and exposure are relative to the original perceived point throughout.
bcombat_fnc_smoke_exposure = {
	params ["_unit", "_enemy", "_fix", ["_visible", false]];
	_fix params ["_point", "_range"];
	private _now = [_unit, _unit targetKnowledge _enemy] call bcombat_fnc_smoke_fix;
	if (_now isEqualTo [] || { (_now select 0) distance _point >= 2 }) exitWith { 0 };
	if (!_visible && { !([_unit, _enemy] call bcombat_fnc_is_visible) }) exitWith { 0 };
	private _view = [_unit, "VIEW", _enemy] checkVisibility [eyePos _unit, _point];
	if (_view <= bcombat_visibility_threshold) exitWith { 0 };
	private _body = (getPosASL _unit) vectorAdd [0,0,[stance _unit] call bcombat_fnc_cover_body_height];
	if ([_point, _body, _unit, _enemy] call bcombat_fnc_is_hard_occluded) exitWith { 0 };
	bcombat_smoke_grenades_distance params ["_min", "_max"];
	private _observed = _unit distance _enemy;
	if (_observed <= (50 max _min) || { _observed >= _max }) exitWith { 0 };
	if !([_unit, _enemy, bcombat_smoke_grenades_distance, 5, _range, getPosASL _enemy,
		getPosATL _enemy, eyePos _enemy] call bcombat_fnc_throw_envelope) exitWith { 0 };
	[_view, bcombat_visibility_threshold, 1] call bcombat_fnc_utility_ramp
};

// No retained move or fire resource can be taken for a defensive interruption.
// After launch the caller checks the script handle. Ignore only our own registry slot.
bcombat_fnc_smoke_permitted = {
	params ["_unit", "_enemy", ["_running", false]];
	if (!bcombat_allow_smoke_grenades || { !([_unit] call bcombat_fnc_is_ai_unit) }
		|| { !([_unit] call bcombat_fnc_is_in_detail_range) } || { !alive _enemy }
		|| { !(_unit checkAIFeature "FIREWEAPON") } || { _unit getVariable ["bcombat_lof_blocked", false] }
		|| { [_unit] call bcombat_fnc_is_command_busy } || { [_unit, _enemy] call bcombat_fnc_is_target_ignored }) exitWith { false };
	if (!_running && { [_unit] call bcombat_fnc_has_reactive_task || { !isNil { _unit getVariable "bcombat_throw_override" } } }) exitWith { false };
	private _priority = bcombat_task_prio_throw + ([0,1] select _running);
	if !([_unit, _priority, "fire"] call bcombat_fnc_owner_may_act && { [_unit, _priority, "move"] call bcombat_fnc_owner_may_act }) exitWith { false };
	private _target = assignedTarget _unit;
	if (!isNull _target && { _target != _enemy }) exitWith { false };
	if ([_unit] call bcombat_fnc_is_player_led) exitWith {
		isNull _target && { [_unit] call bcombat_fnc_player_order_free } && { currentCommand _unit in ["","MOVE"] }
	};
	((group _unit) call bcombat_fnc_group_get_waypoint) params ["","","_type","_done"];
	_done || { _type in ["MOVE","SAD","DESTROY","HOLD","GUARD","SENTRY"] }
};

// Evidence is captured on the opening pass, before any scripted reveal.
// Payload [fix, magazine/muzzle, order, decision time, exposure, ready].
bcombat_fnc_smoke_proposal = {
	params ["_unit", "_enemy", "_evidence", "_order", "_status"];
	_evidence params [["_actor",objNull], ["_raw",[]], ["_visible",false]];
	if (_actor != _enemy || { !_visible } || { !([_unit, _enemy] call bcombat_fnc_is_enemy) }) exitWith { _status pushBack "no sight"; [] };
	private _fix = [_unit, _raw] call bcombat_fnc_smoke_fix;
	if (_fix isEqualTo []) exitWith { _status pushBack "no personal fix"; [] };
	if !([_unit, _enemy] call bcombat_fnc_smoke_permitted) exitWith { _status pushBack "permission"; [] };
	_status pushBack "probe";
	private _pair = [_unit, "smoke"] call bcombat_fnc_find_throwable;
	if (_pair isEqualTo []) exitWith { _status pushBack "inventory"; [] };
	if !([_unit, "smoke"] call bcombat_fnc_throw_slot_free) exitWith { _status pushBack "cooldown"; [] };
	private _exposure = [_unit, _enemy, _fix, true] call bcombat_fnc_smoke_exposure;
	if (_exposure <= 0) exitWith { _status pushBack "exposure or envelope"; [] };
	_status pushBack "offered";
	[_fix, _pair, _order, time, _exposure, [_unit, _pair select 0, _pair select 1] call bcombat_fnc_throw_loaded]
};

// Only the unscheduled decision can reuse its final observation and order
// check. No commands, callbacks or scheduler boundary intervene. Startup and
// issue always re-observe the contact and recheck the complete envelope.
bcombat_fnc_smoke_check = {
	params ["_unit", "_enemy", "_proposal", ["_running",false], ["_immediate",false]];
	_proposal params ["_fix", "_pair", "_order"];
	private _reuse = _immediate && { !_running } && { !canSuspend } && { time == (_proposal select 3) };
	if (!_reuse && { !([_unit, _order, true] call bcombat_fnc_order_intact) }) exitWith { "order" };
	if !([_unit, _enemy, _running] call bcombat_fnc_smoke_permitted) exitWith { "permission" };
	if (!_reuse && { [_unit, _enemy, _fix] call bcombat_fnc_smoke_exposure <= 0 }) exitWith { "observation" };
	// Recheck the precise pair even if the preferred inventory order changed.
	if ((throwables _unit) findIf { (_x select 0) == (_pair select 0) && { (_x select 1) == (_pair select 1) } } < 0) exitWith { "inventory" };
	if (!_reuse && { ([_pair select 0] call bcombat_fnc_throwable_class) != "smoke" }) exitWith { "inventory" };
	if !([_unit, "smoke", [objNull,_unit] select _running] call bcombat_fnc_throw_slot_free) exitWith { "cooldown" };
	""
};

bcombat_fnc_smoke_admit = {
	params ["_unit", "_enemy", "_proposal", ["_immediate",false]];
	private _reason = [_unit, _enemy, _proposal, false, _immediate] call bcombat_fnc_smoke_check;
	if (_reason != "") exitWith { _reason };
	private _args = [_enemy, "smoke", (_proposal select 1) select 1, _proposal];
	if !([_unit, "bcombat_fnc_task_throw", bcombat_task_prio_throw, _args] call bcombat_fnc_task_set) exitWith { "registry" };
	"bcombat_stats_throw_smoke" call bcombat_fnc_increment_player_stat;
	""
};

bcombat_fnc_smoke_log = {
	params ["_unit", "_phase", "_command", "_reason", "_decision"];
	[_unit, "smoke", _phase, _command, _reason, format ["incoming fire %1", _decision]] call bcombat_fnc_owner_log;
};
