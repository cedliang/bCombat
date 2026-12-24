// Holding his fire while hidden, or not: a coin the first time in a hold that he goes to the corner.
CRA_go = bcombat_fnc_corner_go;
bcombat_fnc_corner_go = {
	params ["_r", "_unit"];
	if !("arm" in _r) then {
		_r set ["arm", floor random 2];
		diag_log text format ["[CRA] %1", str ["hush", if (isNil "BTF_t0") then { -1 } else { (time - BTF_t0) toFixed 2 }, _unit getVariable ["BTF_uid", -1], _r get "arm"]];
		_r set ["CRH", [0, 0, 0, 0]];
		_unit addEventHandler ["Fired", {
			private _r = (_this select 0) getVariable "bcombat_corner";
			if (isNil "_r" || { !("CRH" in _r) }) exitWith {};
			private _c = _r get "CRH";
			if (_r getOrDefault ["down", false]) then { _c set [1, (_c select 1) + 1]; } else { if ((_r get "state") in ["fire", "out"]) then { _c set [2, (_c select 2) + 1]; }; };
		}];
	};
	_this call CRA_go;
};
CRA_frame = bcombat_fnc_corner_hush_frame;
bcombat_fnc_corner_hush_frame = {
	private _r = _this getVariable ["bcombat_corner", createHashMap];
	if ((_r getOrDefault ["arm", 1]) == 1) then { _this call CRA_frame; };
};
CRA_tick = bcombat_fnc_corner_tick;
bcombat_fnc_corner_tick = {
	if ("CRH" in _this && { _this getOrDefault ["down", false] }) then { private _c = _this get "CRH"; _c set [0, (_c select 0) + diag_deltaTime]; };
	_this call CRA_tick;
};
CRA_end = bcombat_fnc_corner_end;
bcombat_fnc_corner_end = {
	params ["_r"];
	if ("CRH" in _r && { !("result" in _r) }) then {
		private _c = _r get "CRH";
		diag_log text format ["[CRH] %1", str [_r get "arm", (_c select 0) toFixed 1, _c select 1, _c select 2, _r get "turns", (_r getOrDefault ["step", createHashMap]) getOrDefault ["result", ""], _this param [1, ""]]];
	};
	_this call CRA_end;
};
