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
					_ret = true;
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
			_x != _exclude && { ([_x] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_throw" }
			&& { ((_x getVariable ["bcombat_task", []]) param [3, []]) param [1, "frag"] == _type }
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

bcombat_fnc_handle_smoke_grenade = {
	params ["_unit", "_enemy"];

	if !([_unit, "smoke"] call bcombat_fnc_throw_is_ready) exitWith { false };
	private _muzzle = [_unit, "smoke"] call bcombat_fnc_find_throwable_muzzle;
	if (_muzzle == "") exitWith { false };

	if !([_unit, _enemy, bcombat_smoke_grenades_distance, 5] call bcombat_fnc_grenade_throwable) exitWith { false };

	[_unit, _enemy, "smoke", _muzzle] call bcombat_fnc_queue_throw
};
