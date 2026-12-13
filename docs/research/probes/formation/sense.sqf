// Observers use the known test geometry. No observation is sent to an actor.
BCF_point = {
	params ["_pos", "_base"];
	if (count _pos < 2 || { (_pos select [0,2]) isEqualTo [0,0] }) exitWith { [] };
	[(_pos select 0) - (_base select 0), (_pos select 1) - (_base select 1)]
};

BCF_hit = {
	params ["_from", "_to", "_actor", "_source", "_walls"];
	private _hits = lineIntersectsSurfaces [_from,_to,_actor,_source,true,1,"FIRE","GEOM"];
	if (_hits isEqualTo []) exitWith { 0 };
	private _h = _hits select 0;
	[2,1] select ((_h select 2) in _walls || { (_h select 3) in _walls })
};

// Reference rays test the fixed scene. Record any intervening group members.
// Real actor rays above still stop on the first object, including another actor.
BCF_control = {
	params ["_from","_to","_source","_walls","_units"];
	private _hits = lineIntersectsSurfaces [_from,_to,objNull,_source,true,16,"FIRE","GEOM"];
	private _skipped = [];
	private _result = 0;
	{
		private _actor = _units find (_x select 2);
		if (_actor < 0) then { _actor = _units find (_x select 3) };
		if (_actor >= 0) then {
			_skipped pushBackUnique _actor;
		} else {
			_result = [2,1] select ((_x select 2) in _walls || { (_x select 3) in _walls });
			break;
		};
	} forEach _hits;
	[_result,_skipped,count _hits]
};

BCF_sample = {
	params ["_site","_now","_frame"];
	_site params ["_i","_base","_units","_enemy","_walls","_grp","_seen"];
	private _eye = if (isNull _enemy) then { AGLToASL (_base vectorAdd [0,100,1.6]) } else { eyePos _enemy };
	private _leader = leader _grp;
	private _waypoint = currentWaypoint _grp;
	private _epoch = (_grp getVariable ["bcombat_halt",[]]) param [1,-1];
	{
		private _u = _x;
		private _idx = _forEachIndex;
		private _destination = expectedDestination _u;
		private _position = getPosASL _u;
		private _torso = _position vectorAdd [0,0,[1,0.35] select (stance _u == "PRONE")];
		private _known = if (isNull _enemy) then { -1 } else { _u knowsAbout _enemy };
		private _foreign = if (isNull _enemy) then { false } else {
			private _target = _u findNearestEnemy _u;
			!isNull _target && { _target != _enemy }
		};
		private _owner = if (BCF_loaded) then {
			[[_u,"move"] call bcombat_fnc_owner_holds, [_u] call bcombat_fnc_cover_moving,
				([_u] call bcombat_fnc_cover_hold) param [3,-1], [_u,"trigger",""] call bcombat_fnc_cover_field,
				[_u] call bcombat_fnc_task_get_name, _u getVariable ["bcombat_halt_next",-1]]
		} else { [] };
		BCF_data pushBack ["sample", _i, _idx, _now, _frame, [_position,_base] call BCF_point, velocity _u,
			stance _u, behaviour _u, currentCommand _u, unitReady _u, _destination param [1,""],
			[_destination param [0,[]],_base] call BCF_point, [formationPosition _u,_base] call BCF_point,
			_units find (formationLeader _u), _units find (formLeader _u), formationTask _u, getUnitState _u,
			[_eye,_torso,_u,_enemy,_walls] call BCF_hit, [_eye,eyePos _u,_u,_enemy,_walls] call BCF_hit,
			_known, _foreign, _owner, _waypoint, _epoch, getForcedSpeed _u, stopped _u, _u distance2D _leader,
			getDir _u, formationDirection _u, _u == _leader, _u checkAIFeature "PATH", _u checkAIFeature "MOVE",
			if (isNull _enemy) then { [] } else { (_u targetKnowledge _enemy) select [0,4] }];
		if (BCF_loaded) then {
			{
				private _entry = [_idx,_x];
				if !(_entry in _seen) then {
					_seen pushBack _entry;
					BCF_data pushBack ["owner",_i,_idx,+_x];
				};
			} forEach (_u getVariable ["bcombat_owner_log",[]]);
		};
	} forEach _units;
};
