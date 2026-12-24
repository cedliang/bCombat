// Two arms within one fight, for the corner routine as built. Stands at the end of lib/corner.sqf in a scratch build (README.md).
// Every time a corner is offered a coin is tossed. Heads: he is played as built. Tails: what the mod does without the routine: the
// run goes to the cover as chosen, and the hold it ends in has no routine. The offer itself is made alike in both arms, so the
// soldiers compared are of one kind, in the same fights, on both sides.
//   "aim"  the coin at a run to cover, whose end would be moved to the corner. It holds for the hold that follows
//   "hold" the coin at a hold whose run had no offer, the first time he finds a corner beside him
// One line a toss: [CRA] ["aim"|"hold", seconds of the fight, soldier's number in the fight, arm (1 as built)]
// arms.py counts the hits he deals and takes afterwards from the observer's own lines.
CRA_note = {
	params ["_unit", "_kind", "_arm"];
	diag_log text format ["[CRA] %1", str [_kind, if (isNil "BTF_t0") then { -1 } else { (time - BTF_t0) toFixed 2 }, _unit getVariable ["BTF_uid", -1], _arm]];
};
CRA_aim = bcombat_fnc_corner_aim;
bcombat_fnc_corner_aim = {
	params ["_unit", "_args"];
	private _aimed = _this call CRA_aim;
	_unit setVariable ["CRA_arm", nil];
	if ((_aimed select 0) isEqualTo (_args select 0)) exitWith { _aimed };
	private _arm = floor random 2;
	_unit setVariable ["CRA_arm", _arm];
	[_unit, "aim", _arm] call CRA_note;
	[_args, _aimed] select _arm
};
CRA_consider = bcombat_fnc_corner_consider;
bcombat_fnc_corner_consider = {
	params ["_unit"];
	private _arm = _unit getVariable ["CRA_arm", -1];
	_unit setVariable ["CRA_arm", nil];
	if (_arm == 0) exitWith { [_unit, "new hold"] call bcombat_fnc_corner_release; };
	_this call CRA_consider;
	private _r = _unit getVariable "bcombat_corner";
	if (!isNil "_r") then { _r set ["arm", _arm]; };
};
CRA_offer = bcombat_fnc_corner_offer;
bcombat_fnc_corner_offer = {
	params ["_unit", "", "", ["_run", false]];
	private _answer = _this call CRA_offer;
	private _r = _unit getVariable "bcombat_corner";
	if (_run || { (_answer select 1) != "" } || { isNil "_r" } || { (_r getOrDefault ["arm", 1]) != -1 }) exitWith { _answer };
	private _arm = floor random 2;
	_r set ["arm", _arm];
	[_unit, "hold", _arm] call CRA_note;
	if (_arm == 1) exitWith { _answer };
	_r set ["asks", 99];
	[createHashMap, "other arm"]
};
