// Empty map. Recover actual chords to millimetres from object coordinates.
// Only the Geometry object that was hit is being tested. Earlier poses
// are hypotheses, never substituted for missing launch or watch samples.
private _rate = bcombat_hop_turn_rate;
private _dt = 0.2;
private _advance = {
	params ["_p","_dir","_d"];
	_p vectorAdd [(_d * sin _dir),(_d * cos _dir),0]
};
{
	_x params ["_key","_mesh","_a","_b","_s","_t","_brake","_prior","_veto"];
	private _matches = (nearestTerrainObjects [ASLToAGL _a,[],45,false,true]) select {
		((getModelInfo _x) param [0,""]) == _mesh &&
		{ (_x worldToModel (ASLToAGL _a)) distance _s < 0.10 } &&
		{ (_x worldToModel (ASLToAGL _b)) distance _t < 0.10 }
	};
	[count _matches,1,_key + " unique object"] call BCT_assertEqual;
	if (count _matches != 1) then { continue };
	private _o = _matches select 0;
	private _start = _o modelToWorldWorld _s;
	private _end = _o modelToWorldWorld _t;
	private _cache = ([objNull,ASLToAGL _start,30] call bcombat_fnc_hop_boxes_collect) select { (_x select 0) == _o };
	[count _cache,1,_key + " matched box"] call BCT_assertEqual;
	private _length = _start distance2D _end;
	private _dir = _start getDir _end;
	private _surface = {
		params ["_p","_q"];
		[0.30,0.80,1.30,1.70] findIf {
			private _z = [0,0,_x];
			private _x0 = _p vectorAdd _z;
			private _x1 = _q vectorAdd _z;
			[[_x0,_x1],[_x1,_x0]] findIf {
				(lineIntersectsSurfaces (_x + [objNull,objNull,true,10,"GEOM","NONE"])) findIf { _o in (_x select [2,2]) } >= 0
			} >= 0
		} >= 0
	};
	private _real = [_start,_end] call _surface;
	private _tests = [];
	private _lead = [];
	if (_brake isNotEqualTo []) then {
		private _v = _brake select 3;
		private _carry = _brake select 7;
		private _facing = _brake select 6;
		private _turn = ((_facing - _carry + 540) mod 360) - 180;
		private _limit = _dt * _rate;
		// Compare directions at equal distance on the contact chord.
		// Also show the error using the speed at the brake instead.
		{
			private _tip = [_start,_x,_length] call _advance;
			private _projected = [_start,_x,_v * _dt] call _advance;
			_tests pushBack [_tip distance2D _end,[_start,_tip] call _surface,_projected distance2D _end];
		} forEach [_carry,_carry + _turn/2,_carry + ((_turn max -_limit) min _limit)];
		// Additional reach check. The old observer did not retain
		// the prior aim. Bound sensitivity to that missing direction.
		private _origin = _start;
		if ((_prior select 0) > (_brake select 0)) then {
			_origin = [_origin,_prior select 7,-_dt * (_prior select 3)] call _advance;
		};
		private _reaches = {
			params ["_base","_angle","_speed"];
			private _knee = [_base,_angle,_dt * _speed] call _advance;
			private _stride = !([objNull,_base,_knee,0.25,_cache,true] call bcombat_fnc_hop_boxes_clear);
			private _tips = [-_limit,0,_limit] apply {
				private _tip = [_knee,_angle + _x,0.85] call _advance;
				_stride || { !([objNull,_knee,_tip,0.25,_cache,true] call bcombat_fnc_hop_boxes_clear) }
			};
			[_stride,_tips]
		};
		private _previous = [_origin,_carry,-_dt * _v] call _advance;
		diag_log text ("[REACH] " + str [_key,_mesh,_turn,[_origin,_facing,_v] call _reaches,
			[_previous,_carry,_v] call _reaches]);
		if (_veto isNotEqualTo []) then {
			// Only two earlier samples exist. Recover a possible origin
			// assuming one full simulation step per change of velocity.
			// Do not use the actual later turn to predict its direction.
			private _base = _start;
			if ((_prior select 0) > (_brake select 0)) then {
				_base = [_base,_prior select 7,-_dt * (_prior select 3)] call _advance;
			};
			private _p = [_base,_carry,-_dt * _v] call _advance;
			private _angle = _veto select 6;
			private _change = ((_angle - (_veto select 7) + 540) mod 360) - 180;
			private _stride = _dt * (_veto select 3);
			private _knee = [_p,_angle,_stride] call _advance;
			// One step along his facing, then compare the nominal
			// upright slide with two full steps on each bearing.
			{
				private _bend = _x;
				{
					private _tip = [_knee,_angle + _bend,_x] call _advance;
					private _surfaceHit = [_p,_knee] call _surface || { [_knee,_tip] call _surface };
					private _boxHit = [[_p,_knee],[_knee,_tip]] findIf {
						!([objNull,_x select 0,_x select 1,0.25,_cache,true] call bcombat_fnc_hop_boxes_clear)
					} >= 0;
					_lead pushBack [_bend,_x,_surfaceHit,_boxHit];
				} forEach [0.85,2 * _stride];
			} forEach [0,_change,-_limit,_limit];
		};
	};
	diag_log text ("[TURN] " + str [_key,_mesh,_end vectorDiff _start,_dir,_real,_tests,_lead]);
} forEach ST_cases;
true
