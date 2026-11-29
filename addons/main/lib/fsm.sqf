// _thisFSM (to get handle from within FSM)
bcombat_fnc_fsm_trigger = 
{
	private [ "_unit", "_event", "_penalty", "_timeout_min", "_timeout_mid", "_timeout_max", "_enemy", "_fsm", "_msg" ];
	
	_unit = _this select 0;	
	_event = _this select 1;	
	_penalty = _this select 2;	
	_timeout_min = _this select 3;	
	_timeout_mid = _this select 4;	
	_timeout_max = _this select 5;	
	_enemy = _this select 6;	
	
	// if( isNil { _penalty } ) then { _penalty = 0; };

	if ([_unit] call bcombat_fnc_is_ai_unit && { !(captive _unit) } && { !(fleeing _unit) }) then //&& lifestate _unit == "HEALTHY"
	{
		if (_penalty > 5) then {
			[ _unit, _enemy] call bcombat_fnc_danger;
		};

		_fsm = nil;
		
		if( !( isNil { _unit getVariable "bcombat_fsm" } ) ) then
		{
			_fsm = ( _unit getVariable "bcombat_fsm" );
			
			if( completedFSM _fsm ) then
			{
				_unit setVariable [ "bcombat_fsm", nil ];
				_fsm = nil;
			};
		};
		
		if( isNil "_fsm" ) then
		{
			_fsm = _unit execFSM "\x\bcombat\addons\main\fsm\suppression.fsm";
			_unit setVariable [ "bcombat_fsm", _fsm ];
			
			if( bcombat_debug_enable && side _unit == WEST) then {
				_msg = format["FSM unit=%1 - started", _unit ];
				[ _msg, 5 ] call bcombat_fnc_debug;
			};
		};

		if(_penalty > _unit getVariable ["bcombat_suppression_penalty", 0 ]) then {
		
			_unit setVariable ["bcombat_suppression_penalty", _penalty ];
			
			_penalty_hit = (100 - (_unit getVariable ["bcombat_suppression_level", 0])) * _penalty / 100;
		
			_unit setVariable ["bcombat_suppression_level",  ceil((_unit getVariable ["bcombat_suppression_level", 0]) + _penalty_hit) max 0 min 100 ];
		};
		
		if( _timeout_min > _unit getVariable ["bcombat_suppression_timeout_min", 0 ]) then {
			_unit setVariable ["bcombat_suppression_timeout_min", _timeout_min ];
		};
		
		if( _timeout_mid > _unit getVariable ["bcombat_suppression_timeout_mid", 0 ]) then {
			_unit setVariable ["bcombat_suppression_timeout_mid", _timeout_mid ];
		};
		
		if( _timeout_max > _unit getVariable ["bcombat_suppression_timeout_max", 0 ]) then {
			_unit setVariable ["bcombat_suppression_timeout_max", _timeout_max ];
		};
		
		_unit setVariable ["bcombat_suppression_enemy", _enemy ];
		_unit setVariable ["bcombat_suppression_event", _event ];
		
		_fsm setFSMVariable [ "_event", _event ]; // instantly trigger fsm event

		if( bcombat_debug_enable ) then {
			_msg = format["FSM event=%2, unit=%1, penalty=%3, timeout=%4", _unit, _event, _penalty, _timeout_max];
			[ _msg, 5 ] call bcombat_fnc_debug;
		};
		
		_fsm
	};
};

bcombat_fnc_process_danger_queue = {
	params [["_unit", objNull, [objNull]], ["_queue", [], [[]]]];

	if (isNull _unit || { !local _unit } || { !alive _unit } || { count _queue == 0 }) exitWith { [] };

	private _penalty = 0;
	private _timeout_min = 0;
	private _timeout_mid = 0;
	private _timeout_max = 0;
	private _processed = [];
	private _ret = [];
	private _targets = _unit nearTargets 500;

	private _dictionary = [
		[bcombat_penalty_enemy_contact, 0, (15 + random 15), (60 + random 30)],	// 0 DCEnemyDetected
		[0, 0, 0, 0],															// 1 DCFire
		[bcombat_penalty_wounded, 10, 15 + random 15, 60 + random 30],			// 2 DCHit
		[bcombat_penalty_enemy_close, 0, 15 + random 15, 60 + random 30],		// 3 DCEnemyNear
		[bcombat_penalty_explosion, 10, 15 + random 15, 60 + random 30],		// 4 DCExplosion
		[bcombat_penalty_casualty, 0, 15 + random 15, 60 + random 30],			// 5 DCDeadBodyGroup
		[0, 0, 0, 0],															// 6 DCDeadBody
		[bcombat_penalty_scream, 0, 0, 60 + random 30],							// 7 DCScream
		[0, 0, 0, 0],															// 8 DCCanFire
		[0, 0, 0, 0],															// 9 DCBulletClose (handled via bullet_incoming)
		[bcombat_penalty_enemy_close, 0, 15 + random 15, 60 + random 30]		// 10 DCVehicleThreat
	];

	// Priority order across danger causes 0..10 (Cause 9 is handled separately and excluded from _ret).
	private _priors = [20, 4, 8, 3, 5, 12, 1, 0, 15, -1, 6];
	private _selectedPriority = -1;

	{
		_x params [["_cause", -1, [0]], ["_dangerPos", [0, 0, 0], [[]]], ["_dangerUntil", 0, [0]], ["_enemy", objNull, [objNull]]];

		private _hash = format ["%1-%2", _enemy, _cause];

		// Native close-bullet suppression (danger cause 9 / DCBulletClose).
		// Policy: intentionally dispatched before bcombat_danger_max_distance because a bullet
		// passing within meters of _unit is inherently local regardless of shooter distance.
		// Deduplicated per (enemy, cause), invoked synchronously to prevent scheduler races,
		// and excluded from open-fire _ret. Player-proximity LOD is enforced in bullet_incoming.
		if (_cause == 9) then {
			if (!isNull _enemy && { _processed find _hash == -1 }) then {
				_processed pushBack _hash;

				if (bcombat_debug_enable) then {
					private _msg = format [
						"bcombat_fnc_process_danger_queue() - Unit=%1, Enemy=%2, Cause=9, distance1=%3, distance2=%4",
						_unit,
						_enemy,
						_unit distance _enemy,
						_unit distance _dangerPos
					];
					[_msg, 1] call bcombat_fnc_debug;
				};

				[_unit, _enemy, _dangerPos] call bcombat_fnc_bullet_incoming;
			};
			continue;
		};

		private _priority = if (_cause >= 0) then { _priors param [_cause, -1] } else { -1 };

		// Filter out non-suppressing / problematic events ("fired near", "dead enemy")
		// and require a valid enemy object for enemy-targeted causes (0, 3, 8).
		if (
			_priority >= 0
			&& { !(_cause in [1, 6]) }
			&& { isNull _enemy || { vehicle _unit != vehicle _enemy } }
			&& { _cause != 0 || { count _targets == 0 } }
			&& { !(_cause in [0, 3, 8]) || { !isNull _enemy } }
			&& { bcombat_danger_max_distance < 0 || { _unit distance _dangerPos < bcombat_danger_max_distance } }
			&& { _processed find _hash == -1 }
		) then {
			_processed pushBack _hash;
			private _c = _dictionary select _cause;
			private _p = _c select 0;

			if (_cause == 4) then {
				_penalty = _penalty + _p * (1 - (((_unit distance _dangerPos) min 100) / 100));
			} else {
				_penalty = _penalty + _p;
			};

			private _v = time + (_c select 1);
			if (_v > _timeout_min) then { _timeout_min = _v; };

			_v = time + (_c select 2);
			if (_v > _timeout_mid) then { _timeout_mid = _v; };

			_v = time + (_c select 3);
			if (_v > _timeout_max) then { _timeout_max = _v; };

			if (_cause in [0, 3, 8, 10] && { !isNull _enemy }) then {
				[_unit, _enemy] call bcombat_fnc_reveal;
			};

			if (_priority > _selectedPriority) then {
				_selectedPriority = _priority;
				_ret = _x;
			};

			if (bcombat_debug_enable) then {
				private _enemyDist = if (isNull _enemy) then { -1 } else { _unit distance _enemy };
				private _msg = format [
					"bcombat_fnc_process_danger_queue() - Unit=%1, Enemy=%2, Cause=%3, Penalty=%4, Penalty sum=%5, distance1=%6, distance2=%7",
					_unit,
					_enemy,
					_cause,
					_p,
					_penalty,
					_enemyDist,
					_unit distance _dangerPos
				];
				[_msg, 1] call bcombat_fnc_debug;
			};
		};
	} forEach _queue;

	if (_penalty > 0) then {
		_penalty = ((_penalty * (1 - (_unit getVariable ["bcombat_skill", 1]))) min 100) max 1;

		if (_unit getVariable ["bcombat_suppression_event", 0] != 1) then {
			[_unit, 9, _penalty, _timeout_min, _timeout_mid, _timeout_max, objNull] call bcombat_fnc_fsm_trigger;
		};
	};

	_ret
};
