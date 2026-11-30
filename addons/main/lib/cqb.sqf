// ----------------------------------------
// bCombat Library: cqb.sqf
// ----------------------------------------

bcombat_fnc_cqb = {
	params ["_unit", "_timeout", "_maxdist", "_params"];

	private _t = time + 30;

	while {
		time < _t
		&& { !(isNull _unit) }
		&& { alive _unit }
		&& { local _unit }
		&& { [_unit] call bcombat_fnc_is_in_detail_range }
		&& { !(fleeing _unit) }
		&& { !(captive _unit) }
	} do {
		private _nenemy = _unit findNearestEnemy _unit;
		private _sl = _timeout select 1;

		if (!(isNull _nenemy) && { _unit distance _nenemy < bcombat_cqb_radar_max_distance * 1.1 }) then {
			_t = time + 60;
			_sl = _timeout select 0;
		};

		if (
			random 1 <= (_unit skill "general")
			&& { !([_unit] call bcombat_fnc_has_task) }
			&& { random 100 > _unit getVariable ["bcombat_suppression_level", 0] }
		) then {
			private _targets = [_unit, _maxdist, _params] call bcombat_fnc_targets;
			private _target = objNull;
			private _targetDist = 1000;

			if (count _targets > 0) then {
				{
					if (
						[_unit, _x] call bcombat_fnc_is_visible
						&& { [_unit, _x] call bcombat_fnc_relativeDirTo < 104 }
					) then {
						_unit reveal [_x, 4];
						_unit glanceAt _x;

						if (
							(isNull (assignedTarget _unit) || _x == (assignedTarget _unit) || !([_unit, assignedTarget _unit] call bcombat_fnc_is_visible))
							&& { _unit distance _x < _targetDist }
						) then {
							_target = _x;
							_targetDist = _unit distance _x;
						};
					} else {
						_unit reveal [_x, (_unit knowsAbout _x) * 1.001];
					};
				} forEach _targets;
			};

			if (!(isNull _target) && { combatMode _unit in ["RED", "YELLOW"] }) then {
				_unit glanceAt _target;
				_unit doWatch _target;
			};

			if (
				combatMode _unit in ["RED", "YELLOW"]
				&& { !(isNull _target) }
				&& { [_unit, _target] call bcombat_fnc_is_visible }
				&& { canFire _unit }
				&& { _unit ammo (currentWeapon _unit) > 0 }
				&& { alive _target }
				&& { !([_unit] call bcombat_fnc_has_task) }
				&& { [_unit, _target] call bcombat_fnc_knprec < 2 }
				&& { [_unit, _target] call bcombat_fnc_relativeDirTo < 104 }
			) then {
				[_unit, "bcombat_fnc_task_fire", BCOMBAT_TASK_PRIO_FIRE_NORMAL, [_target, 1]] call bcombat_fnc_task_set;
			};
		};

		sleep _sl;
	};

	if (!isNull _unit) then {
		_unit setVariable ["bcombat_cqb_lock", nil];
	};
};

bcombat_fnc_targets = 
{
	private  ["_unit", "_maxdist", "_maxangle", "_minprec", "_minkn", "_maxspeed", "_targets", "_x", "_enemy", "_ret"];
	
	_unit = _this select 0;
	_maxdist = _this select 1;
	_maxangle = (_this select 2) select 0;
	_minprec = (_this select 2) select 1;
	_minkn = (_this select 2) select 2;
	_maxspeed = (_this select 2) select 3;
	_targets = _unit nearTargets _maxdist;
	_ret = [];
	
	{
		_enemy = (_x select 4);

		//diag_log format["%1 - %2 - %3 - %4 - %5", _enemy, _maxspeed, alive _enemy, damage _enemy, typeof _enemy];
		if(  !(isNull _enemy) 
			&& { [ _enemy ] call bcombat_is_targetable }
			&& { [ _enemy ] call bcombat_fnc_speed < _maxspeed }
			&& { [ _unit, _enemy ] call bcombat_fnc_is_enemy }
			&& { [ _unit, _enemy ] call bcombat_fnc_relativeDirTo < _maxangle }
			&& { [ _unit, _enemy ] call bcombat_fnc_knprec < _minprec }
			&& { _unit distance _enemy < ( 200 * ( _unit call bcombat_fnc_visibility_multiplier ) ) }
			&& { _unit distance _enemy < _maxdist }
		) then
		{
			_ret set[ count _ret, _enemy];
		};
		
	} foreach _targets;
	
	_ret
};
