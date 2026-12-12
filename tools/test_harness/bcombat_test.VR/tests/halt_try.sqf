// The setting stays off between calls, so only these calls start halt moves; the tick still runs every hold's release.
private _try = {
	params [["_setup", {}], ["_unit", _sub], ["_threat", _enemy], ["_allow", true]];
	private _ret = "";
	isNil {
		bcombat_allow_halt_cover = _allow;
		_unit setVariable ["bcombat_halt_next", nil];
		// Every member case starts on the slot, in the open, wherever the engine's formation walked it meanwhile.
		if (_unit == _sub) then { _sub setPosATL _subHome; };
		call _setup;
		_ret = [_unit, _threat, false] call bcombat_fnc_halt_try;
		bcombat_allow_halt_cover = false;
	};
	_ret
};
