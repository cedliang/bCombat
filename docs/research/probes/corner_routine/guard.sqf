// What the look for enemies who have a held man in view costs, how often it finds one while he steps, and whether a step goes on as well
// when his fire is his own (docs/plans/corner_routine.md). Stands at the end of lib/corner.sqf in a scratch build. A coin for every
// step of the routine: tails, and he is held through that step whoever sees him, as before the look was made there.
//   [CGS] [seconds of the fight, soldier, "seat", "out" or "home", arm (1 as built), result, seconds, metres to go, metres off its mark,
//         looks during it, those that found somebody, seconds from its start to the first of these, did he fire during it]
//   [CGC] every ten seconds: [looks, ms of all, ms of the longest, those over 1 ms, over 2 ms, men held or looked after at this moment]
CGZ_clock = { if (isNil "BTF_t0") then { -1 } else { parseNumber ((time - BTF_t0) toFixed 2) } };
CGZ_cost = [0, 0, 0, 0, 0];
CGZ_look = bcombat_fnc_corner_in_view;
bcombat_fnc_corner_in_view = {
	params ["_r", "_unit"];
	private _from = diag_tickTime;
	private _seen = _this call CGZ_look;
	private _ms = 1000 * (diag_tickTime - _from);
	CGZ_cost set [0, (CGZ_cost select 0) + 1];
	CGZ_cost set [1, (CGZ_cost select 1) + _ms];
	CGZ_cost set [2, (CGZ_cost select 2) max _ms];
	if (_ms > 1) then { CGZ_cost set [3, (CGZ_cost select 3) + 1]; };
	if (_ms > 2) then { CGZ_cost set [4, (CGZ_cost select 4) + 1]; };
	private _step = _unit getVariable ["bcombat_step", createHashMap];
	if !("cgz" in _step) exitWith { _seen };
	_step set ["looks", (_step get "looks") + 1];
	if (_seen) then {
		_step set ["seen", (_step get "seen") + 1];
		if ((_step get "seenAt") < 0) then { _step set ["seenAt", time - (_step get "start")]; };
	};
	_seen && { (_step get "cgz") select 1 == 1 }
};
CGZ_say = {
	params ["_step", "_unit"];
	(_step get "cgz") params ["_kind", "_arm"];
	diag_log text format ["[CGS] %1", str [call CGZ_clock, _unit getVariable ["BTF_uid", -1], _kind, _arm, _step get "result", parseNumber ((time - (_step get "start")) toFixed 2),
		parseNumber (((_step get "from") distance2D (_step get "mark")) toFixed 2), parseNumber ((_unit distance2D (_step get "mark")) toFixed 2),
		_step get "looks", _step get "seen", parseNumber ((_step get "seenAt") toFixed 2), parseNumber ((_unit getVariable ["bcombat_fire_time", -1e6]) >= (_step get "start"))]];
};
CGZ_step = bcombat_fnc_corner_step;
bcombat_fnc_corner_step = {
	params ["_r", "_unit"];
	private _step = _this call CGZ_step;
	private _kind = switch (_r get "state") do { case "wait": { "seat" }; case "hold": { "out" }; default { "home" }; };
	{ _step set _x; } forEach [["cgz", [_kind, floor random 2]], ["looks", 0], ["seen", 0], ["seenAt", -1]];
	if ((_step get "result") != "") then { [_step, _unit] call CGZ_say; };
	_step
};
CGZ_end = bcombat_fnc_step_end;
bcombat_fnc_step_end = {
	params ["_step"];
	_this call CGZ_end;
	if ("cgz" in _step && { !isNull (_step get "unit") }) then { [_step, _step get "unit"] call CGZ_say; };
};
[] spawn {
	while { true } do {
		sleep 10;
		isNil {
			if (CGZ_cost select 0 > 0) then {
				diag_log text format ["[CGC] %1", str [CGZ_cost select 0, parseNumber ((CGZ_cost select 1) toFixed 2), parseNumber ((CGZ_cost select 2) toFixed 2), CGZ_cost select 3, CGZ_cost select 4,
					{ _x get "hide" } count bcombat_corners]];
				CGZ_cost = [0, 0, 0, 0, 0];
			};
		};
	};
};
