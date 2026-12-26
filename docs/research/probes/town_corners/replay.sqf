// A fresh Altis terrain. Each event carries the soldier, the point he knew and
// all the cover finalists at decision time, in ASL. No men are placed or ordered.
TC_ground = {
	private _p = +_this;
	_p set [2,getTerrainHeightASL _p];
	_p
};

// A bounding-box vertex alone can be an eave, a short post or the joint of two
// panels. Verify the same object's shadow on the inside and open air beside it.
// Test the short local line before asking for the whole line to the enemy.
TC_check = {
	params ["_object","_tip","_point","_side","_spots"];
	private _delta = _point vectorDiff _tip;
	_delta set [2,0];
	private _fwd = vectorNormalized _delta;
	private _right = [_fwd select 1,-(_fwd select 0),0] vectorMultiply _side;
	private _base = _tip vectorDiff (_fwd vectorMultiply 1.3);
	private _in = (_base vectorDiff (_right vectorMultiply 0.35)) call TC_ground;
	if (surfaceIsWater _in || { _spots findIf { _x distance2D _in <= bcombat_corner_catchment } >= 0 }) exitWith { 0 };
	private _screen = bcombat_corner_heights findIf {
		private _a = _in vectorAdd [0,0,_x];
		private _b = _a vectorAdd ((vectorNormalized (_point vectorDiff _a)) vectorMultiply 3);
		(([_b,_a] call bcombat_fnc_hard_occlusion_hit) select 2) != _object
	};
	if (_screen >= 0) exitWith { 0 };
	private _answer = 0;
	{
		private _out = (_base vectorAdd (_right vectorMultiply _x)) call TC_ground;
		if (surfaceIsWater _out || { [_in,_out,objNull] call bcombat_fnc_corner_shut }) then { continue };
		private _eye = _out vectorAdd [0,0,1.1];
		private _to = _eye vectorAdd ((vectorNormalized (_point vectorDiff _eye)) vectorMultiply 3);
		if ([_to,_eye] call bcombat_fnc_is_hard_occluded) then { continue };
		_answer = 1;
		if ([_out,_point,objNull] call bcombat_fnc_corner_line_open) exitWith { _answer = 2; };
	} forEach [0.30,0.45,0.60,0.75,0.90];
	_answer
};

// Return horizontal distances to the nearest verified end and to the nearest
// with a line. Include the kind of the latter as a check on object selection.
TC_measure = {
	params ["_slot","_event","_key","_from","_point"];
	private _spots = _this select [5];
	private _near = 99;
	private _line = 99;
	private _kind = "";
	if (_point isNotEqualTo []) then {
		{
			private _type = ["house","wall"] select _forEachIndex;
			{
				private _object = _x;
				private _box = boundingBoxReal [_object,"FireGeometry"];
				_box params ["_lo","_hi"];
				private _dims = _hi vectorDiff _lo;
				if (selectMin _dims <= 0.01) then {
					_box = boundingBoxReal _object;
					_lo = _box select 0;
					_hi = _box select 1;
					_dims = _hi vectorDiff _lo;
				};
				if ((_dims select 2) < 1 || { ((_dims select 0) max (_dims select 1)) < 2 }) then { continue };
				private _z = ((_hi select 2) + (_lo select 2)) / 2;
				{
					_x params ["_a","_b"];
					private _tip = _object modelToWorldWorld [_a select 0,_b select 1,_z];
					private _d = _from distance2D _tip;
					if (_d > 20 || { _d >= _line } || { _point distance2D _tip <= 3 }) then { continue };
					{
						private _answer = [_object,_tip,_point,_x,_spots] call TC_check;
						if (_answer > 0) then { _near = _near min _d; };
						if (_answer == 2) exitWith { _line = _d; _kind = _type; };
					} forEach [-1,1];
				} forEach [[_lo,_lo],[_lo,_hi],[_hi,_lo],[_hi,_hi]];
			} forEach nearestTerrainObjects [ASLToAGL _from,_x,45,true,true];
		} forEach [["HOUSE","BUILDING"],["WALL"]];
	};
	diag_log text format ["[TC] %1", ["edge",_slot,_event,_key,_near,_line,_kind]];
};
{ _x call TC_measure; } forEach TC_events;
true
