// How often a walk under fire goes without its route in a real fight. Loaded by bench\helpers.sqf in a disposable checkout
// (prepare_fight.py), so any benchmark counts. Log only.
//   [RC] ask     a new request: soldier, time asked, scripts at work, answered on the spot or not
//   [RC] answer  a planner's answer: frames and ms since the question, and whether the soldier still reads that request
//   [RC] walk    the soldier stops waiting: ms since his first question, how many questions, route, reason or nothing
if (!isNil "RC_request") exitWith {};
RC_request = bcombat_fnc_route_request;
RC_path = bcombat_fnc_route_on_path;
RC_probe = bcombat_fnc_hop_probe;
RC_say = { diag_log text ("[RC] " + (_this joinString " ")); };
RC_ms = { (1000 * _this) toFixed 0 };
bcombat_fnc_route_request = {
	params ["_u", "_pos"];
	private _r = _this call RC_request;
	isNil {
		if ("rc" in _r) exitWith {};
		_r set ["rc", true];
		private _walk = _u getVariable ["RC_walk", []];
		if (_walk isEqualTo [] || { (_walk select 0) isNotEqualTo _pos } || { time - (_walk select 2) > 1 }) then { _walk = [_pos, _r get "at", 0, 0]; };
		_walk set [2, time];
		_walk set [3, (_walk select 3) + 1];
		_u setVariable ["RC_walk", _walk];
		["ask", hashValue _u, (_r get "at") toFixed 3, "scripts", (diag_activeScripts select 0) + (diag_activeScripts select 1), "open", parseNumber ((_r get "points") isEqualTo [] && { (_r get "why") == "" }),
			"held", parseNumber (!isNil "_routeNext")] call RC_say;
	};
	_r
};
bcombat_fnc_route_on_path = {
	params ["_agent", "_path"];
	(_agent getVariable ["bcombat_route_for", []]) params [["_u", objNull], "_request"];
	if (!isNull _u && { count _path >= 2 }) then {
		["answer", hashValue _u, (_request get "at") toFixed 3, "ms", (time - (_request get "at")) call RC_ms, "read", parseNumber ((_u getVariable ["bcombat_route", createHashMap]) isEqualRef _request)] call RC_say;
	};
	_this call RC_path
};
bcombat_fnc_hop_probe = {
	private _r = _this param [6, createHashMap];
	if ("at" in _r) then {
		private _u = _this select 0;
		private _walk = _u getVariable ["RC_walk", [[], time, 0, 0]];
		// _routeNext belongs to the walk already under way that the engine holds up, not to the wait before the first step.
		["walk", hashValue _u, time toFixed 3, "held", parseNumber (!isNil "_routeNext"), "ms", (time - (_walk select 1)) call RC_ms, "asked", _walk select 3,
			"result", if ((_r get "points") isNotEqualTo []) then { "route" + str (count (_r get "points") - 1) } else { ["none", (_r get "why") splitString " " joinString "_"] select ((_r get "why") != "") }] call RC_say;
	};
	_this call RC_probe
};
