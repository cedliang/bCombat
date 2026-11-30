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

	_distParams params ["_mindist", "_maxdist", "_safedist"];

	private _hdiff = abs (((getPosASL _unit) select 2) - ((getPosASL _enemy) select 2));
	private _distance = _unit distance _enemy;
	private _ret = false;
	private _h = (getPosATL _enemy) select 2;

	if (
		_distance > _mindist
		&& { _distance < _maxdist }
		&& { _hdiff < _maxhdiff }
		&& { _h < 0.5 }
	) then {
		private _p = getPosASL _unit;
		_p set [2, (eyePos _unit) select 2];

		private _p1 = [_p select 0, _p select 1, _p select 2];
		private _p2 = eyePos _enemy;
		private _pm = [
			((_p1 select 0) + (_p2 select 0)) / 2,
			((_p1 select 1) + (_p2 select 1)) / 2,
			((_p1 select 2) + (_p2 select 2)) / 2 + _distance / 2
		];

		private _list = nearestObjects [getPosATL _enemy, ["CAManBase", "Car"], _safedist] - [_unit];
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

bcombat_fnc_handle_grenade = {
	params ["_unit"];

	private _targets = _unit nearTargets (bcombat_grenades_distance select 1);
	private _ret = false;

	scopeName "grenadeTargetsLoop";

	{
		private _enemy = _x select 4;

		if (
			!(isNull _enemy)
			&& { [_unit, _enemy] call bcombat_fnc_is_enemy }
			&& { [_unit, _enemy] call bcombat_fnc_knprec < 5 }
			&& { [_enemy] call bcombat_is_targetable }
			&& { [_enemy] call bcombat_fnc_speed < 3 }
			&& { !(bcombat_grenades_no_los_only) || !([_unit, _enemy] call bcombat_fnc_is_visible_simple) }
		) then {
			private _gtime = (group _unit) getVariable ["bcombat_grenade_time", -99];
			private _utime = _unit getVariable ["bcombat_grenade_time", -99];

			if (
				time - _utime > (bcombat_grenades_timeout select 0)
				&& { time - _gtime > (bcombat_grenades_timeout select 1) }
				&& { [_unit, _enemy, bcombat_grenades_distance, 5] call bcombat_fnc_grenade_throwable }
			) then {
				if ([_unit, "bcombat_fnc_task_throw_grenade", BCOMBAT_TASK_PRIO_THROW, [_enemy]] call bcombat_fnc_task_set) then {
					(group _unit) setVariable ["bcombat_grenade_time", time];
					_unit setVariable ["bcombat_grenade_time", time];
					_ret = true;
					breakTo "grenadeTargetsLoop";
				};
			};
		};
	} forEach _targets;

	_ret
};

bcombat_fnc_handle_smoke_grenade = {
	params ["_unit", "_enemy"];

	private _gtime = (group _unit) getVariable ["bcombat_smoke_grenade_time", -99];
	private _utime = _unit getVariable ["bcombat_smoke_grenade_time", -99];
	private _ret = false;

	if (
		time - _utime > (bcombat_smoke_grenades_timeout select 0)
		&& { time - _gtime > (bcombat_smoke_grenades_timeout select 1) }
		&& { [_unit, _enemy, bcombat_smoke_grenades_distance, 5] call bcombat_fnc_grenade_throwable }
	) then {
		if ([_unit, "bcombat_fnc_task_throw_smoke_grenade", BCOMBAT_TASK_PRIO_THROW, [_enemy]] call bcombat_fnc_task_set) then {
			(group _unit) setVariable ["bcombat_smoke_grenade_time", time];
			_unit setVariable ["bcombat_smoke_grenade_time", time];
			_ret = true;
		};
	};

	_ret
};
