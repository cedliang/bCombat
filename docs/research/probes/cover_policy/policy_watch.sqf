// Keep reference work in the observer. All actual commands and perception
// still run on the mounted build. Write diagnostics after the travel test.
CP_person = {
	params ["_u"];
	private _team = (_u getVariable "CR_record") get "team";
	[currentCommand _u, _team find formLeader _u, _team find formationLeader _u, count formationMembers _u,
		expectedDestination _u select [0,2], getPosATL _u]
};
CP_mark = {
	params ["_u", "_when"];
	private _r = _u getVariable "CR_record";
	private _clock = _r get "clock";
	[_u,_when,[[_u] call CP_person, [_u] call CR_free, time - _clock, _u getVariable ["bcombat_move_to_cover_checktime",-1],
		(_u getVariable ["bcombat_bullet_last_window",[]]) param [0,-1],_u getVariable ["bcombat_suppression_level",0]]] call CR_event;
};
CP_setup = {
	params ["_u", "_team", "_v", "_at"];
	[_u,_team,_v] call CR_init;
	private _r = _u getVariable "CR_record";
	_r set ["clock", _at];
	_r set ["next", -1];
	_r set ["last", -1];
	_r set ["exposed",0];
	_r set ["still",0];
	_r set ["strict",0];
	_r set ["tSafe",-1];
	_r set ["tStrict",-1];
	_r set ["longest",0];
	_r set ["best",0];
	_r set ["blindStill",0];
};
CP_sample = {
	params ["_u","_v","_now","_lit"];
	private _r = _u getVariable "CR_record";
	private _prev = _r get "last";
	_r set ["last",_now];
	private _dt = [0,(_now - _prev) min 0.3] select (_prev >= 0);
	private _speed = vectorMagnitude velocity _u;
	private _held = [_u] call bcombat_fnc_cover_owns_stop;
	private _moving = [_u] call bcombat_fnc_cover_moving;
	private _active = [_u] call bcombat_fnc_hop_active;
	private _blocked = false;
	private _torso = false;
	private _seen = false;
	private _near = false;
	private _activeWindow = _lit && { !isNull _v };
	if (_activeWindow) then {
		_blocked = !([_u,_v] call BCB_isExposed);
		_torso = _blocked && { (lineIntersectsSurfaces [eyePos _v,aimPos _u,_u,_v,true,1,"FIRE","GEOM"]) isNotEqualTo [] };
		private _raw = _u targetKnowledge _v;
		_seen = (_raw param [1,false]) && { (_raw param [2,-99]) >= _now - 1 } && { [_u,_v] call bcombat_fnc_is_visible };
		private _issues = _u getVariable ["BCB_issues",[]];
		private _issue = if (_issues isEqualTo []) then { [] } else { _issues select -1 };
		if (_issue isNotEqualTo []) then {
			_issue params ["","","_origin","_dest"];
			if (count _dest >= 2) then {
				private _gain = (_origin distance2D _dest) - (_u distance2D _dest);
				_r set ["approach",(_r get "approach") max _gain];
				_near = _gain >= 2 && { _u distance2D _dest <= 3 };
			};
		};
		if (_now - _prev > 0.3) then { _r deleteAt "since"; };
		if (_blocked) then {
			_r set ["screen", (_r get "screen") + _dt];
			private _since = _r getOrDefault ["since",_now,true];
			_r set ["longest", (_r get "longest") max (_now - _since)];
			if (_now - _since >= 1 && { (_r get "safe") == 0 }) then {
				_r set ["safe",1]; _r set ["tSafe",_since];
			};
		} else {
			_r deleteAt "since";
			_r set ["exposed", (_r get "exposed") + _dt];
			if (_speed < 0.5) then { _r set ["still", (_r get "still") + _dt]; };
		};
		// Attribute shelter only near the actual, approached detour. Gaps
		// outside the cadence break continuous protection.
		if (!_torso || { !_near } || { _now - _prev > 0.3 }) then { _r deleteAt "nearSince"; };
		if (_torso && { _near }) then {
			private _since = _r getOrDefault ["nearSince",_now,true];
			_r set ["best", (_r get "best") max (_now - _since)];
			if (_now - _since >= 1 && { (_r get "strict") == 0 }) then {
				_r set ["strict",1]; _r set ["tStrict",_since];
			};
		};
		if (_held) then {
			_r set ["heldTime",(_r get "heldTime") + _dt];
			if (_seen) then { _r set ["visibleTime", (_r get "visibleTime") + _dt]; };
			if (!_seen && { _speed < 0.5 }) then { _r set ["blindStill", (_r get "blindStill") + _dt]; };
		};
	};
	private _flags = [_activeWindow,_blocked,_torso,_seen,_near,_held,_moving,_active,_speed < 0.5];
	if (_now >= (_r get "next") || { _flags isNotEqualTo (_r getOrDefault ["flags",[]]) }) then {
		_r set ["next",_now + 0.5];
		_r set ["flags",_flags];
		[_u,"sample",[[_u] call CP_person,_speed,_flags,stance _u]] call CR_event;
	};
};
CP_finish = {
	params ["_u","_gain","_ok"];
	private _r = _u getVariable "CR_record";
	private _issues = _u getVariable ["BCB_issues",[]];
	private _events = _r get "events";
	private _counts = ["safe","screen","exposed","still","approach","strict","tSafe","tStrict","longest","best",
		"shots","smoke","screenShots","admits","displaced","cut","heldTime","visibleTime","blindStill"] apply { [_x,_r get _x] };
	_counts append [["react",{(_x select 2) == "react"} count _events],["decisions",{(_x select 2) == "choice"} count _events],
		["searches",_u getVariable ["BCB_searches",0]],["starts",count _issues]];
	[_u,"end",[[_u] call CP_person,_gain,[_u] call CR_free,_counts,_ok,!isNil { _u getVariable "bcombat_stance" },
		[_u] call bcombat_fnc_suppression_is_active,!isNil { _u getVariable "bcombat_cover_replan" }]] call CR_event;
	{ [_u,"issue",_x] call CR_event; } forEach _issues;
	_counts
};
CP_flush = {
	params ["_u","_name","_id","_index"];
	private _events = (_u getVariable "CR_record") get "events";
	{ diag_log format ["[POLICY] %1",[_name,_id,_index,_forEachIndex,_x]]; } forEach _events;
	[local _u && { local group _u } && { alive _u },"original member alive on server"] call BCT_assertTrue;
	_u setVariable ["CR_record",nil];
};
