// All positions are measured in the fixture's fixed coordinates. No commands here.
BMD_record = {
	params ["_u", "_event", "_fields"];
	if (!BMD_live) exitWith {};
	private _id = _u getVariable ["BMD_id",-1];
	if (_id >= 0) then {
		BMD_rows pushBack [_event, time - BMD_start, _id, diag_frameNo, BMD_sweep, _fields];
	};
};
BMD_xy = {
	params ["_u", ["_p",[]]];
	if (_p isEqualTo []) then { _p = getPosATL _u };
	(_p vectorDiff (_u getVariable ["BMD_origin",[0,0,0]])) select [0,2]
};
BMD_plan = {
	params ["_u"];
	(expectedDestination _u) params [["_point",[]],["_mode",""]];
	[currentCommand _u, unitReady _u, _mode,
		if (count _point < 3 || { (_point select [0,2]) isEqualTo [0,0] }) then {[]} else {[_u,_point] call BMD_xy}]
};
BMD_ownership = {
	params ["_u"];
	[[_u] call bcombat_fnc_task_get_name, (_u getVariable ["bcombat_task",[]]) param [2,-1],
		[_u,"move"] call bcombat_fnc_owner_holds, [_u,"trigger",""] call bcombat_fnc_cover_field,
		[_u,"via",""] call bcombat_fnc_cover_field, [_u] call bcombat_fnc_scout_active,
		[_u] call bcombat_fnc_hop_active]
};
// Benchmark chest ray plus a separate eye ray. A different blocker is not credited to a fixture wall.
BMD_protection = {
	params ["_u","_enemies","_walls"];
	if (isNull (_enemies select 0)) exitWith { [false,false,false,false,-1] };
	private _torso = (getPosASL _u) vectorAdd [0,0,[1.0,0.35] select (stance _u == "PRONE")];
	private _blocked = [true,true];
	private _wall = [true,true];
	private _d = -1;
	{
		private _e = _x;
		{
			private _hit = lineIntersectsSurfaces [eyePos _e,_x,_u,_e,true,1,"FIRE","GEOM"];
			if (_hit isEqualTo []) then {
				_blocked set [_forEachIndex,false];
				_wall set [_forEachIndex,false];
			} else {
				(_hit select 0) params ["_point","","_obj","_parent"];
				if !(_obj in _walls || { _parent in _walls }) then { _wall set [_forEachIndex,false] };
				if (_forEachIndex == 0) then { _d = _u distance2D _point };
			};
		} forEach [_torso,eyePos _u];
	} forEach _enemies;
	[_blocked select 0,_blocked select 1,_wall select 0,_wall select 1,_d]
};
BMD_sample = {
	params ["_subject","_kind"];
	_subject params ["_u","_enemies","_walls","_base"];
	private _slot = formationPosition _u;
	private _enemy = _u findNearestEnemy _u;
	if (!isNull _enemy && { !(_enemy in _enemies) }) then { BMD_foreign = BMD_foreign + 1 };
	[_u,_kind,[
		[_u] call BMD_xy, vectorMagnitude velocity _u, [_u] call BMD_plan, [_u] call BMD_ownership,
		[_u,_enemies,_walls] call BMD_protection, stance _u, [_u] call BCB_isIdleWithKnowledge,
		[_u,getPosATL leader _u] call BMD_xy,
		if (count _slot < 3 || { _slot isEqualTo [0,0,0] }) then {[]} else {[_u,_slot] call BMD_xy},
		[_u] call BCB_isFollowing, netId leader _u, netId formLeader _u, netId assignedTarget _u,
		_u getVariable ["bcombat_suppression_level",0], _u getVariable ["bcombat_halt_next",-1],
		+(_u getVariable ["bcombat_initiative",[]]), behaviour _u, alive _u, local _u
	]] call BMD_record;
};
