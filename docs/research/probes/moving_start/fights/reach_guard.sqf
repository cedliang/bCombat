// reach.sqf with a wider note of the ground past the spot, for the guard a build should use. Goes in front of fight.sqf
// together with ../start/arc.sqf in place of reach.sqf (run.py --extra). The answer noted with the request:
//   mode # why not the stop # why not the stride # milliseconds # "corner" when the way to the cover has two legs
//   # metres free past the spot, straight on from the last leg: the most of 1.3, 1, 0.8 and 0.6, or 0
//   # "man" when somebody stands within 1 m past the spot for an upright soldier, 0.6 m for a crouched one
//   # "man" when somebody stands within 1.3 m or 0.8 m
// Nobody acts on it. reach_guard.py counts it. read.py does not read these logs.
MS_join = bcombat_fnc_hop_can_join;
bcombat_fnc_hop_can_join = {
	params ["_unit", "_to", "_offset"];
	private _ok = _this call MS_join;
	if (!_ok) then {
		private _r = if (isNil "MS_record") then { createHashMap } else { _unit call MS_record };
		if (count _r > 0 && { !("asked" in _r) }) then {
			_r set ["asked", true];
			isNil {
				private _t = diag_tickTime;
				private _corner = (_r get "cover") distance2D _to > 0.5;
				private _answer = [_unit, _to, (toLowerANSI animationState _unit) find "amovpknl" != 0, [["carry", "turn"], ["turn"]] select _corner, _offset] call MS_takeover;
				private _ms = (diag_tickTime - _t) * 1000;
				private _cover = _r get "cover";
				_cover = [_cover select 0, _cover select 1, getTerrainHeightASL _cover];
				private _before = if (_corner) then { _to } else { private _ways = _answer select 2; if (_ways isEqualTo []) then { getPosASL _unit } else { private _way = _ways select 0; _way select (count _way - 2) } };
				private _dir = _before getDir _cover;
				private _free = [1.3, 1, 0.8, 0.6] select {
					private _past = _cover vectorAdd [_x * sin _dir, _x * cos _dir, 0];
					_past set [2, getTerrainHeightASL _past];
					[_unit, _cover, _past, [0.3, 0.8, 1.3, 1.7], [], false, false] call bcombat_fnc_hop_capsule_clear
				};
				private _far = [0.6, 1] select ((toLowerANSI animationState _unit) find "amovpknl" != 0);
				private _man = [_unit, _cover, _cover vectorAdd [_far * sin _dir, _far * cos _dir, 0]] call bcombat_fnc_hop_man_in_lane;
				private _far2 = [0.8, 1.3] select ((toLowerANSI animationState _unit) find "amovpknl" != 0);
				private _man2 = [_unit, _cover, _cover vectorAdd [_far2 * sin _dir, _far2 * cos _dir, 0]] call bcombat_fnc_hop_man_in_lane;
				_r set ["what", [_r get "what", _answer select 0, _answer select 4, _answer select 5, _ms toFixed 2, ["", "corner"] select _corner, _free param [0, 0], ["", "man"] select _man, ["", "man"] select _man2] joinString "#"];
			};
		};
	};
	_ok
};
