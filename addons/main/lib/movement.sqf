// ----------------------------------------
// bCombat Library: movement.sqf
// ----------------------------------------

bcombat_fnc_stance_get = {

	private ["_ret"];
	
	_ret = "Up";
	
	switch ( stance (_this select 0) ) do
	{
		case "CROUCH": { _ret = "Middle"; };
		case "PRONE": { _ret = "Down"; };
	};

	_ret
};

bcombat_fnc_is_stopped = {
	params ["_unit"];

	if (isNull _unit) exitWith { false };

	private _handle = _unit getVariable "bcombat_stop_handle";
	!isNil "_handle" && { _handle isEqualType scriptNull } && { !scriptDone _handle }
};

bcombat_fnc_fall_into_formation = {

	private [ "_unit", "_leader", "_pos"];
	
	// AI led: formation planned + no order = reached destination
	// Player led: doNotPlan + no order = reached destination
	
	_unit = _this select 0;
	_leader = formLeader _unit;
	
	if(
		[_unit] call bcombat_fnc_is_active
		&& { !(isPlayer _unit) }
		&& { !(fleeing _unit) }
		&& { !(captive _unit) }
		&& { canmove _unit }
		//&& [_leader] call bcombat_fnc_is_active
		//&& _formleader == _leader
		&& { _unit != _leader }
		//&& _unit distance _leader > (( count (units _grp) * 6 ) max 25)
		&& { [_unit] call bcombat_fnc_in_formation }
		&& { !([_unit] call bcombat_fnc_is_stopped) }
		&& { !([_unit] call bcombat_fnc_has_task) }
	) then
	{
		_dest = expecteddestination _unit;
		
		if( count _dest > 0) then { 
		
			_pos = _dest select 0; 

			if( _unit distance _pos > bcombat_tightened_formation_max_distance ) then
			{
				//player globalchat format["---> %1 fall into formation", _unit];
				_unit dowatch objNull;
				_unit dofollow _leader;
			};
		};
	};
};

bcombat_fnc_fast_move = {
	params [["_unit", objNull, [objNull]]];

	if !([_unit] call bcombat_fnc_is_ai_unit) exitWith {};

	private _grp = group _unit;
	private _leader = leader _grp;
	private _formleader = formationLeader _unit;

	if (
		behaviour _unit == "COMBAT"
		&& { currentCommand _unit == "MOVE" }
		&& { !(fleeing _unit) }
		&& { !(captive _unit) }
		&& { [_leader] call bcombat_fnc_is_active }
		&& { !(fleeing _leader) }
		&& { !(captive _leader) }
		&& { [_formleader] call bcombat_fnc_is_active }
		&& { !(fleeing _formleader) }
		&& { !(captive _formleader) }
		&& { _formleader != _unit }
		&& { !([_unit] call bcombat_fnc_has_task) }
		&& { !([_unit] call bcombat_fnc_is_stopped) }
	) then {
		private _speed = vectorMagnitude (velocity _unit);
		private _expos = getPosATL _formleader;
		private _dest = expectedDestination _formleader;
		private _enemy = _unit findNearestEnemy _unit;

		if (count _dest > 0) then {
			_expos = _dest select 0;
		};

		if (_unit != _formleader && { _unit != _leader }) then {
			_expos = [_expos, 15] call bcombat_fnc_random_pos;
		};

		if (
			count _expos > 0
			&& { !(isNull _enemy) && { _enemy distance _formleader < 250 } }
			&& { _unit distance _expos > 100 }
			&& { _unit distance _expos < 1000 }
			&& { (_unit distance _expos) > (_formleader distance _expos) }
			&& { _speed < 3.5 }
		) then {
			if (_unit != _formleader && { _unit != _leader }) then {
				doStop _unit;
			};

			_unit doWatch objNull;
			_unit forceSpeed -1;
			_unit doMove _expos;
		};
	};
};

bcombat_fnc_lookat = {
	params ["_unit1", "_unit2", "_minang", "_force"];

	if (isNull _unit1 || { isNull _unit2 } || { !(alive _unit1) } || { !(local _unit1) }) exitWith {};

	_unit1 doWatch _unit2;

	if (
		(bcombat_allow_fast_rotate || _force)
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
				if (isNull _unit1 || { isNull _unit2 } || { !(alive _unit1) } || { !(local _unit1) }) exitWith {};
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

	if (isNull _unit || { !local _unit } || { !alive _unit } || { count _pos < 2 }) exitWith {};

	private _members = [];

	if (count units _unit > 1) then {
		{
			if (
				_x != _unit
				&& { alive _x }
				&& { local _x }
				&& { !isPlayer _x }
				&& { _unit == formLeader _x }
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
	params ["_unit"];

	if (isNull _unit) exitWith {};

	private _handle = _unit getVariable "bcombat_stop_handle";
	private _wasOverwatch = _unit getVariable ["bcombat_stop_overwatch", false];
	private _hadStop = (!isNil "_handle") || _wasOverwatch;

	_unit setVariable ["bcombat_stop_handle", nil];
	_unit setVariable ["bcombat_stop_dt", nil];
	_unit setVariable ["bcombat_stop_t1", nil];
	_unit setVariable ["bcombat_stop_t2", nil];
	_unit setVariable ["bcombat_stop_overwatch", nil];

	private _isSelf = !isNil "_thisScript" && { !isNil "_handle" } && { _handle isEqualTo _thisScript };
	if (!isNil "_handle" && { _handle isEqualType scriptNull } && { !scriptDone _handle } && { !_isSelf }) then {
		terminate _handle;
	};

	if (_hadStop && { alive _unit } && { local _unit }) then {
		_unit forceSpeed -1;
		if (_wasOverwatch) then {
			_unit enableAI "TARGET";
			_unit doFollow ([leader _unit, formationLeader _unit] select (formationLeader _unit != _unit));
		};
	};
};

bcombat_fnc_stop = {
	params ["_unit", "_timeout", "_timeout_max", "_timeout_fire", ["_enemydist", 0]];

	if !([_unit] call bcombat_fnc_is_ai_unit) exitWith {};

	_unit setVariable ["bcombat_stop_dt", _timeout_fire];
	_unit setVariable ["bcombat_stop_t1", time + _timeout];
	_unit setVariable ["bcombat_stop_t2", time + _timeout_max];

	if !([_unit] call bcombat_fnc_is_stopped) then {
		if (bcombat_debug_enable) then {
			private _msg = format [
				"bcombat_fnc_stop() - BEGIN, unit=%1, timeout=%2, timeout_max=%3, firetime=%4",
				_unit,
				_unit getVariable ["bcombat_stop_t1", 0],
				_unit getVariable ["bcombat_stop_t2", 0],
				_unit getVariable ["bcombat_fire_time", 0]
			];
			[_msg, 20] call bcombat_fnc_debug;
		};

		_unit forceSpeed 0;

		private _handle = scriptNull;
		isNil {
			_handle = [_unit, _enemydist] spawn {
				params ["_unit", "_enemydist"];

				private _stopow = false;

				if (
					bcombat_stop_overwatch
					&& { bcombat_stop_overwatch_mode == 1 || [currentWeapon _unit] call bcombat_fnc_is_mgun }
					&& { !(isPlayer (leader _unit)) }
					&& { _unit != (formationLeader _unit) }
					&& { _unit != (leader _unit) }
					&& { leader _unit distance _unit < (bcombat_stop_overwatch_max_distance select 0) }
					&& { random 100 > _unit getVariable ["bcombat_suppression_level", 0] }
				) then {
					_stopow = true;
					_unit setVariable ["bcombat_stop_overwatch", true];
					doStop _unit;
					_unit disableAI "TARGET";
				};

				private _level_unstop = ((_unit getVariable ["bcombat_suppression_level", 0]) + 10) max 30;

				sleep 0.5;

				waitUntil {
					if (
						isNull _unit
						|| { !(alive _unit) }
						|| { !(local _unit) }
						|| { !([_unit] call bcombat_fnc_is_ai_unit) }
						|| { _stopow && (((leader _unit) distance _unit) > (bcombat_stop_overwatch_max_distance select 1) || leader _unit == _unit) }
						|| { time > _unit getVariable ["bcombat_stop_t2", 0] }
						|| { time > _unit getVariable ["bcombat_stop_t1", 0] && { time - (_unit getVariable ["bcombat_fire_time", 0]) > _unit getVariable ["bcombat_stop_dt", 0] } }
						|| { (_enemydist == 0 || _enemydist > 25) && { time > _unit getVariable ["bcombat_stop_t1", 0] } && { _unit getVariable ["bcombat_suppression_level", 0] > _level_unstop } }
					) exitWith { true };
					sleep 0.25;
					false
				};

				if (!isNull _unit && { (_unit getVariable ["bcombat_stop_handle", scriptNull]) isEqualTo _thisScript }) then {
					if (alive _unit && { local _unit }) then {
						_unit forceSpeed -1;

						if (_stopow) then {
							_unit enableAI "TARGET";
							_unit doFollow ([leader _unit, formationLeader _unit] select (formationLeader _unit != _unit));
						};

						if (bcombat_debug_enable) then {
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
					};

					_unit setVariable ["bcombat_stop_handle", nil];
					_unit setVariable ["bcombat_stop_dt", nil];
					_unit setVariable ["bcombat_stop_t1", nil];
					_unit setVariable ["bcombat_stop_t2", nil];
					_unit setVariable ["bcombat_stop_overwatch", nil];
				};
			};

			_unit setVariable ["bcombat_stop_handle", _handle];
		};
	} else {
		if (bcombat_debug_enable) then {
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

	private [ "_pos", "_dist" ];
	_pos = (expecteddestination _this) select 0;
	_distance = _this distance _pos;
	if(_distance > 99999) then { _distance = 0; };
	
	[_pos, _distance]
};

bcombat_fnc_unit_can_inspect_pos = {
	
	private [ "_unit", "_pos", "_wpdata", "_dstdata", "_dist", "_ret" ];
	
	_unit = _this select 0;
	_pos = _this select 1;
	_ret = false;
	
	if( count _this < 3 ) then {
		_wpdata = (group _unit) call bcombat_fnc_group_get_waypoint;
	} else {
		_wpdata = _this select 2;
	};
	
	if( count _this < 4 ) then {
		_dstdata = _unit call bcombat_fnc_unit_get_destination;
	} else {
		_dstdata = _this select 3;
	};
	
	if (  _pos distance (_wpdata select 0) < (_wpdata select 1) 
		// && ( _pos distance _unit ) < (_dstdata select 1) / 2
		&&  _pos distance (_dstdata select 0) < (_wpdata select 1) 
	) then {
		_ret = true;
	};
	
	// player globalchat format["%6 - %1 <--- %2 < %3  - %4 < %5", _ret, _pos distance (_wpdata select 0), (_wpdata select 1) , (_dstdata select 1), (_pos distance _unit) / 2, _unit ];
	_ret
};

bcombat_fnc_group_get_waypoint = {

	private [  "_n", "_wtype", "_radius", "_done" ];
	
	_n = (currentWaypoint _this);
	_wtype = WaypointType [_this, _n];
	_radius =  waypointCompletionRadius [_this, _n];
	_done = false;

	// GUARD, CYCLE, DISMISS are not terminating WP typres
	
	if(  _wtype == "" ) then
	{
		_n = _n - 1;
		_wtype = WaypointType [_this, _n];
		_radius =  waypointCompletionRadius [_this, _n];
		_done = true;
	};
	
	if( combatMode _this in  ["GREEN", "BLUE"] ) then { 
		_radius = 0; 
	}
	else
	{
		if(_radius == 0 && _wtype in ["HOLD", "SENTRY"]) then { 
			_radius = 100; 
		};
		
		if(_radius == 0 && _wtype in ["MOVE"]) then { 
			_radius = 250; 
		};
		
		if(_radius == 0 && _wtype in ["SAD", "DESTROY", "GUARD", ""]) then { 
			_radius = 500; 
		};
	};
	
	if( combatMode _this in  ["RED", "WHITE"] ) then { _radius = _radius * 2; };

	[  waypointPosition [_this, _n], _radius, _wtype, _done ]
	
};
