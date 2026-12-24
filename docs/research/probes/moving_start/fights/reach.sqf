// Goes in front of fight.sqf together with ../start/arc.sqf (run.py --extra). Wherever the shipped rule refuses a moving
// soldier his hop, the prototype's check is asked as well and its answer noted with the request:
//   mode # why not the stop # why not the stride # milliseconds # "corner" when the way to the cover has two legs
// Nobody acts on it.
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
				_r set ["what", [_r get "what", _answer select 0, _answer select 4, _answer select 5, ((diag_tickTime - _t) * 1000) toFixed 2, ["", "corner"] select _corner] joinString "#"];
			};
		};
	};
	_ok
};
