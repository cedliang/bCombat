// Observer geometry. Sight of the real man is an outcome, never an input
// to the choice of point, stance, corner or lane.
QS_clear = {
	params ["_u","_eye","_e"];
	([_u,"VIEW",_e] checkVisibility [_eye,eyePos _e]) > bcombat_visibility_threshold
		|| { ([_u,"VIEW",_e] checkVisibility [_eye,aimPos _e]) > bcombat_visibility_threshold }
};

QS_visible = {
	params ["_u","_eye","_to","_target"];
	private _bearing = _eye getDir _to;
	private _result = 0;
	{
		if (alive _x && { abs ((((_eye getDir _x) - _bearing + 540) mod 360) - 180) <= 30 }
			&& { [_u,_eye,_x] call QS_clear }) then {
			_result = 1;
			if (_x == _target) exitWith { _result = 2; };
		};
		if (_result == 2) exitWith {};
	} forEach QS_red;
	_result
};

// Is what now hides him a solid object within 3 m of the remembered
// feet too? Sample the old surroundings, omitting men and foliage.
QS_same = {
	params ["_u","_e","_place"];
	private _now = getPosASL _e;
	private _hit = [_now,0.6,eyePos _u,_e,_u] call bcombat_fnc_close_cover_probe;
	private _obj = _hit select 1;
	if (!(_hit select 0) || { isNull _obj }) exitWith { false };
	private _foot = +_place;
	_foot set [2,(getTerrainHeightASL _place) + 0.6];
	[0,45,90,135,180,225,270,315] findIf {
		private _end = _foot vectorAdd [3*sin _x,3*cos _x,0];
		([_end,_foot,_u,_e] call bcombat_fnc_hard_occlusion_hit) select 2 == _obj
	} >= 0
};

QS_angle = {
	params ["_u","_e","_age","_place","_lanes"];
	private _foot = getPosASL _u;
	private _stance = [_u] call bcombat_fnc_stance_get;
	private _radius = (_age - 30) * 0.5;
	private _rise = "";
	private _centre = false;
	private _viaRise = -1;
	// The original estimate, then eight fixed spokes at half the
	// proposed error. Keep the first rise, never pick by actual sight.
	if (_stance != "Up" && { _foot distance2D _place <= ([_u] call QS_weapon_max_range) }) then {
		private _points = [+_place];
		{ _points pushBack (_place getPos [_radius * 0.5,_x]); } forEach [0,45,90,135,180,225,270,315];
		{
			private _pt = _x;
			private _on = _forEachIndex == 0;
			private _z = getTerrainHeightASL _pt + 1.5;
			if (_on) then { _z = _z max (_pt select 2); };
			_pt set [2,_z - bcombat_blind_kneel_drop];
			if (_foot distance2D _pt < 8 || { surfaceIsWater _pt }) then { continue };
			([_u,_e,[],_pt,_stance] call QS_cover_rises) params ["_seen","","_options"];
			if (_seen || { _options isEqualTo [] }) then { continue };
			private _poses = [_u,_e,_pt,_stance,_options] call bcombat_fnc_blind_rises;
			if (_poses isNotEqualTo []) exitWith {
				_rise = _poses select 0 select 0;
				_centre = _on;
				private _eye = _foot vectorAdd [0,0,(bcombat_stance_heights get _rise) select 1];
				_viaRise = [_u,_eye,_pt,_e] call QS_visible;
			};
		} forEach _points;
	};
	private _viaLane = -1;
	if (_lanes && { abs ((_foot select 2) - getTerrainHeightASL _foot) <= 0.35 }) then {
		private _cue = +_place;
		_cue set [2,(_cue select 2) max (getTerrainHeightASL _cue + 1.2)];
		{
			private _at = _x;
			([_u,_foot,_at] call QS_corner_offer) params ["_offer","_why"];
			if (_why == "" && { [_offer get "anchor",_cue,_u] call bcombat_fnc_corner_covered }
				&& { !([_u,_offer,_at] call bcombat_fnc_corner_lane_taken) }) exitWith {
				private _out = _offer get "out";
				private _dir = _out getDir _at;
				private _eye = _out vectorAdd [bcombat_corner_eye_right*cos _dir,-bcombat_corner_eye_right*sin _dir,(bcombat_stance_heights get "Middle") select 1];
				_viaLane = [_u,_eye,_at,_e] call QS_visible;
			};
		} forEach ([_u,_foot,_cue] call QS_corner_lanes);
	};
	private _miss = _e distance2D _place;
	[QS_red find _e,_age,_miss,alive _e,_miss <= _radius,alive _e && { [_u,_e,_place] call QS_same },
		_rise,_centre,_viaRise,_viaLane,alive _e && { [_u,eyePos _u,_e] call QS_clear }]
};

// The memory store and the public reader's filters answer different questions.
QS_memories = {
	params ["_u","_sec","_id","_onSpot"];
	private _stored = [];
	private _latest = [];
	{
		private _enemy = _x select 0;
		private _k = _stored find _enemy;
		if (_k < 0) then { _stored pushBack _enemy; _latest pushBack (_x select 2); } else {
			_latest set [_k,(_latest select _k) max (_x select 2)];
		};
	} forEach ((_u getVariable ["bcombat_memory",[]]) + ((group _u) getVariable ["bcombat_memory",[]]));
	private _old = { time - _x >= 30 && { time - _x < 180 } } count _latest;
	private _known = [_u] call QS_memory_known;
	private _ages = [];
	{
		_x params ["_e","_age","","_place"];
		if (_age < 30) then { continue };
		_ages pushBack _age;
		if (_onSpot) then {
			private _result = [_u,_e,_age,_place,_forEachIndex < bcombat_corner_lane_cues] call QS_angle;
			["angle",_sec,_id,_result] call QS_log;
		};
	} forEach _known;
	[_old,count _ages]
};
