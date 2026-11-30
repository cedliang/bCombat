// ----------------------------------------
// bCombat Library: cqb.sqf
// ----------------------------------------
// CQB radar loop and filtered target acquisition.

bcombat_fnc_cqb = {
	params ["_unit", "_timeout", "_maxdist", "_params"];

	private _t = time + 30;

	while {
		time < _t
		&& { bcombat_cqb_radar }
		&& { [_unit] call bcombat_fnc_is_ai_unit }
		&& { [_unit] call bcombat_fnc_is_in_detail_range }
	} do {
		private _nenemy = _unit findNearestEnemy _unit;
		private _sl = _timeout select 1;

		if (!(isNull _nenemy) && { _unit distance _nenemy < (bcombat_cqb_radar_max_distance * 1.1) }) then {
			_t = time + 60;
			_sl = _timeout select 0;
		};

		if (
			random 1 <= (_unit skill "general")
			&& { !([_unit] call bcombat_fnc_has_task) }
			&& { random 100 > (_unit getVariable ["bcombat_suppression_level", 0]) }
		) then {
			private _targets = [_unit, _maxdist, _params] call bcombat_fnc_targets;
			private _target = objNull;
			private _targetDistSqr = 1000000;

			if (_targets isNotEqualTo []) then {
				private _curAssigned = assignedTarget _unit;
				private _curAssignedVis = !isNull _curAssigned && { [_unit, _curAssigned] call bcombat_fnc_is_visible };

				{
					if (
						[_unit, _x] call bcombat_fnc_is_visible
						&& { [_unit, _x] call bcombat_fnc_relativeDirTo < 104 }
					) then {
						_unit reveal [_x, 4];
						_unit glanceAt _x;

						private _distSqr = _unit distanceSqr _x;
						if (
							(isNull _curAssigned || { _x == _curAssigned } || { !_curAssignedVis })
							&& { _distSqr < _targetDistSqr }
						) then {
							_target = _x;
							_targetDistSqr = _distSqr;
						};
					} else {
						_unit reveal [_x, (_unit knowsAbout _x) * 1.001];
					};
				} forEach _targets;
			};

			private _combatMode = combatMode _unit;
			if (!(isNull _target) && { _combatMode in ["RED", "YELLOW"] }) then {
				_unit glanceAt _target;
				_unit doWatch _target;
			};

			if (
				_combatMode in ["RED", "YELLOW"]
				&& { !(isNull _target) }
				&& { [_unit, _target] call bcombat_fnc_is_visible }
				&& { canFire _unit }
				&& { _unit ammo (currentWeapon _unit) > 0 }
				&& { alive _target }
				&& { !([_unit] call bcombat_fnc_has_task) }
				&& { [_unit, _target] call bcombat_fnc_knprec < 2 }
				&& { [_unit, _target] call bcombat_fnc_relativeDirTo < 104 }
			) then {
				[_unit, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_target, 1]] call bcombat_fnc_task_set;
			};
		};

		sleep _sl;
	};

	if (!isNull _unit && { (_unit getVariable ["bcombat_cqb_handle", _thisScript]) isEqualTo _thisScript }) then {
		_unit setVariable ["bcombat_cqb_handle", nil];
		_unit setVariable ["bcombat_cqb_lock", nil];
	};
};

bcombat_fnc_targets = {
	params [
		["_unit", objNull, [objNull]],
		["_maxdist", 50, [0]],
		["_params", [104, 5, 0, 5], [[]]]
	];

	if (isNull _unit) exitWith { [] };

	_params params [["_maxangle", 104, [0]], ["_minprec", 5, [0]], ["_minkn", 0, [0]], ["_maxspeed", 5, [0]]];

	private _effMaxDist = _maxdist min (200 * (_unit call bcombat_fnc_visibility_multiplier));
	private _candidates = _unit nearEntities [["CAManBase"], _effMaxDist];
	private _ret = [];

	{
		if (
			_x != _unit
			&& { isNull objectParent _x }
			&& { (_unit knowsAbout _x) > _minkn }
			&& { [_unit, _x] call bcombat_fnc_is_enemy }
			&& { vectorMagnitude (velocity _x) < _maxspeed }
			&& { [_unit, _x] call bcombat_fnc_relativeDirTo < _maxangle }
			&& { [_unit, _x] call bcombat_fnc_knprec < _minprec }
		) then {
			_ret pushBack _x;
		};
	} forEach _candidates;

	_ret
};
