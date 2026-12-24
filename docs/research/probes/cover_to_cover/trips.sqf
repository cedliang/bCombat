// Two arms within one fight, for the trips to a closer cover. Stands at the end of lib/places.sqf in a scratch build (README.md).
// A coin is tossed each time a soldier would go. Heads: he goes, and whatever follows is as built. Tails: the next best option of
// the same comparison is carried out, and he is offered no trip for 30 s, the time measured.
// One line a toss: [CTC] [seconds of the fight, soldier's number, arm (1 goes), gain, metres nearer, metres in view on the way,
//   the step beside his place now: metres, 0 for none that shows an enemy, and how many other known enemies have him open there]
// One line an arrival that found cover: [CTE] [seconds of the fight, soldier's number, enemies known, the step beside his new place]
CTC_step = {
	params ["_unit"];
	private _against = [_unit] call bcombat_fnc_place_against;
	if (_against isEqualTo []) exitWith { [0, 0, 0] };
	([_unit, getPosASL _unit, _against] call bcombat_fnc_place_ask_step) params ["_metres", "", "_others"];
	[count _against, _metres, _others]
};
CTC_clock = { if (isNil "BTF_t0") then { -1 } else { (time - BTF_t0) toFixed 2 } };
CTC_landed = bcombat_fnc_place_landed;
bcombat_fnc_place_landed = {
	private _ok = _this call CTC_landed;
	params ["_unit"];
	if (_ok) then { diag_log text format ["[CTE] %1", str ([call CTC_clock, _unit getVariable ["BTF_uid", -1]] + ([_unit] call CTC_step))]; };
	_ok
};
CTC_go = bcombat_fnc_place_go;
bcombat_fnc_place_go = {
	params ["_s", "_chosen"];
	private _unit = _s get "unit";
	private _arm = floor random 2;
	private _best = (_chosen select 2) select 0;
	private _did = "tails";
	private _step = [_unit] call CTC_step;
	if (_arm == 1) then { _did = _this call CTC_go; };
	if (_did == "") exitWith { "" };
	diag_log text format ["[CTC] %1", str [call CTC_clock, _unit getVariable ["BTF_uid", -1], _arm, _best select 0, _best select 4, _best select 3, _step select [1, 2]]];
	if (_arm == 1) exitWith { _did };
	((_unit getVariable "bcombat_place")) set ["next", time + 30];
	private _options = (_s get "options") select { _x select 0 != "closer" };
	_s set ["options", _options];
	[_s, [_options] call bcombat_fnc_utility_best] call bcombat_fnc_voluntary_commit
};
