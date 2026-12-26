// Which way lets a stride of lib/step.sqf move him in a fight? A coin for every step of the corner routine. Put at the end of
// addons/main/lib/corner.sqf in a scratch build, as arms.sqf, and read with stride.py. Changes nothing else.
//   none      the stride's animation alone                       MOVE      disableAI "MOVE" from the stride to its end
//   replan    the path below in every frame, with a replanning asked for
//   build     bcombat_fnc_step_path: a straight path to the mark in every frame until the stop, no replanning
// One line a step: [STRIDE] [way, result, seconds, metres to the mark, metres gone 0.7 s after the stride showed, metres off the mark,
//   metres he walked in the 1.5 s after the end if nothing else took him, his command then]
STRIDE_ways = ["none", "MOVE", "replan", "build"];
STRIDE_path = bcombat_fnc_step_path;
bcombat_fnc_step_path = {
	params ["_u", "_s"];
	private _way = _s get "way";
	private _first = isNil "_way";
	if (_first) then { _way = selectRandom STRIDE_ways; _s set ["way", _way]; };
	switch (_way) do {
		case "MOVE": { if (_first) then { _u disableAI "MOVE"; }; };
		case "replan": { _u setDestination [ASLToATL (_s get "mark"), "LEADER DIRECT", true]; };
		case "build": { _this call STRIDE_path; };
	};
};
STRIDE_locked = bcombat_fnc_step_locked;
bcombat_fnc_step_locked = {
	private _why = _this call STRIDE_locked;
	if (_why == "MOVE lock" && { ((_this select 0) getVariable ["bcombat_step", createHashMap]) getOrDefault ["way", ""] == "MOVE" }) then { _why = ""; };
	_why
};
STRIDE_tick = bcombat_fnc_step_tick;
bcombat_fnc_step_tick = {
	if ((_this get "shownAt") >= 0 && { !("gone" in _this) } && { time > (_this get "shownAt") + 0.7 }) then { _this set ["gone", (_this get "unit") distance2D (_this get "from")]; };
	_this call STRIDE_tick;
};
STRIDE_end = bcombat_fnc_step_end;
bcombat_fnc_step_end = {
	params ["_s", "_result"];
	private _u = _s get "unit";
	if (_s getOrDefault ["way", ""] == "MOVE") then { _u enableAI "MOVE"; };
	_this call STRIDE_end;
	if !("way" in _s) exitWith {};
	[{
		params ["_u", "_s", "_at", "_took"];
		private _still = alive _u && { local _u } && { isNil { _u getVariable "bcombat_step" } };
		diag_log text format ["[STRIDE] %1", str [_s get "way", _s get "result", _took, (_s get "plan") get "dist", _s getOrDefault ["gone", -1], _s getOrDefault ["error", -1], [-1, _u distance2D _at] select _still, currentCommand _u]];
	}, [_u, _s, getPosASL _u, time - (_s get "start")], 1.5] call CBA_fnc_waitAndExecute;
};
