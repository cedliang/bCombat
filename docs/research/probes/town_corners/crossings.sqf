// Static geometry only. Force both representations to load first.
// The source positions are rounded by the engine. Prefer the live
// flags to a missed return in this independent replay.
{
	_x params ["_case","_model","_a","_b",["_localA",[]],["_localB",[]]];
	private _near = nearestTerrainObjects [ASLToAGL _a,[],45,false,true];
	{
		private _o = _x;
		if (toLowerANSI ((getModelInfo _o) param [0,""]) != _model) then {continue};
		private _bb = boundingBoxReal [_o,"Geometry"];
		private _fire = boundingBoxReal [_o,"FireGeometry"];
		private _s = _o worldToModel (ASLToAGL _a);
		private _e = _o worldToModel (ASLToAGL _b);
		_bb params ["_lo","_hi"];
		if ([0,1] findIf { (_s select _x) < (_lo select _x)-5 || { (_s select _x)> (_hi select _x)+5 } } >= 0) then {continue};
		// On the released runs match the object by both ends before
		// recovering the less rounded chord in that object's axes.
		private _start = _a;
		private _end = _b;
		if (_localA isNotEqualTo []) then {
			if (_s distance _localA > 0.1 || { _e distance _localB > 0.1 }) then {continue};
			_start = _o modelToWorldWorld _localA;
			_end = _o modelToWorldWorld _localB;
			_s = _o worldToModel (ASLToAGL _start);
			_e = _o worldToModel (ASLToAGL _end);
		};
		private _row = [];
		{
			private _lod = _x;
			private _at = [];
			{
				private _p = _start vectorAdd [0,0,_x];
				private _q = _end vectorAdd [0,0,_x];
				private _hits = [];
				{
					{
						if (_o in (_x select [2,2])) then { _hits pushBack ((_x select 0) distance2D _p); };
					} forEach (lineIntersectsSurfaces (_x + [objNull,objNull,true,10,_lod,"NONE"]));
				} forEach [[_p,_q],[_q,_p]];
				_at pushBack _hits;
			} forEach [0.3,0.5,0.8,1.3,1.7];
			_row pushBack _at;
		} forEach ["GEOM","FIRE","VIEW"];
		diag_log text ("[SPOT] " + str [_case,_model,_lo,_hi,_s,_e,_row,_fire select 0,_fire select 1]);
	} forEach _near;
} forEach HE_spots;
true
