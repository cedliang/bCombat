// How often a look that finds no corner against the enemy a soldier fights would find one against another he knows of. Stands at the
// end of lib/corner.sqf in a scratch build, like arms.sqf. Changes nothing he does.
// One line a look: [CRO] [soldier, second, which look of the hold, why there was no offer, milliseconds, answer for the others, detail]
//   answer: "none", or a corner whose hiding place is "hidden from the first" enemy too or "open to the first"
//   detail: [index of the enemy, seconds since he saw him, 1 if he may look at him by today's rule, 1 if he has a target assigned,
//   enemies placed], or [enemies placed]
CRO_offer = bcombat_fnc_corner_offer;
bcombat_fnc_corner_offer = {
	params ["_unit", "_place", "_point", ["_run", false]];
	private _t = diag_tickTime;
	private _answer = _this call CRO_offer;
	private _ms = 1000 * (diag_tickTime - _t);
	private _why = _answer select 1;
	private _r = _unit getVariable "bcombat_corner";
	if (_run || { isNil "_r" }) exitWith { _answer };
	private _others = [];
	private _said = "";
	if (_why in ["no edge", "no line past the edge"]) then {
		private _first = _r get "enemy";
		private _known = [_unit, (_unit targets [true, 400, [], bcombat_initiative_memory_seconds]) - [_first], 4] call bcombat_fnc_corner_threats;
		_said = "none";
		{
			_x params ["_enemy", "_at", "_seen"];
			([_unit, _place, _at] call CRO_offer) params ["_offer", "_no"];
			if (_no == "") exitWith {
				_said = ["hidden from the first", "open to the first"] select !([_offer get "anchor", _point, _unit] call bcombat_fnc_corner_hidden);
				_others = [_forEachIndex, _seen toFixed 0, parseNumber ([_unit, _enemy] call bcombat_fnc_may_raise_in_cover), parseNumber !isNull (assignedTarget _unit)];
			};
		} forEach _known;
		_others pushBack count _known;
	};
	diag_log text format ["[CRO] %1", str [netId _unit, time toFixed 1, _r get "asks", _why, _ms toFixed 2, _said, _others]];
	_answer
};
