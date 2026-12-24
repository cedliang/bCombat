// Two arms within one fight, for corners against the other enemies he knows of (docs/plans/corner_known_enemies.md). Stands at the
// end of lib/corner.sqf in a scratch build with the dev features Body and Cover both on. The coin of arms.sqf at the moment he would
// go. Tails: the hold has no routine, and where the comparison of a blind holder had chosen the corner it is made again at once, so
// that he does what it would have chosen without one.
//   [CRA] [kind, seconds of the fight, soldier, arm (1 as built), who sent him, enemies who could see him where he comes out, metres
//         to the enemy, seconds since his squad had that one in view, seconds since the corner was found]
//         kind "own": the corner is for the enemy he fights. "other": for another
//   [CRT] [kind, seconds of the fight, soldier, number of the turn, seconds out, rounds, why he went back]
//   [CRL] [seconds of the fight, place of the enemy in the sweep, ms of the look, what came of it, ms of a cheap forecast, what it said]
//   [CRP] [ms to place the enemies of a sweep, how many]
// Forecast: a step of 1, 2 or 3 m to either side after which a kneeling man sees the enemy's place, as lib/places.sqf of the branch
// claude/cover_to_cover asks it.
CRA_clock = { if (isNil "BTF_t0") then { -1 } else { parseNumber ((time - BTF_t0) toFixed 2) } };
CRA_kind = {
	params ["_r", "_unit"];
	private _own = ([_unit, [_unit, _r get "hold"] call bcombat_fnc_corner_enemies] call bcombat_fnc_corner_threat) param [0, objNull];
	["other", "own"] select (_own isEqualTo (_r get "for"))
};
CRA_by = "self";
CRA_go = bcombat_fnc_corner_go;
bcombat_fnc_corner_go = {
	params ["_r", "_unit"];
	if !("arm" in _r) then {
		private _enemy = _r get "for";
		private _out = (_r get "offer") get "out";
		private _arm = floor random 2;
		_r set ["arm", _arm];
		_r set ["kind", [_r, _unit] call CRA_kind];
		diag_log text format ["[CRA] %1", str [_r get "kind", call CRA_clock, _unit getVariable ["BTF_uid", -1], _arm, CRA_by, count ([_unit, _out, _enemy] call bcombat_fnc_corner_viewers),
			round (_unit distance2D (([_unit, [_enemy]] call bcombat_fnc_corner_threat) param [1, getPosASL _unit])), parseNumber (([_unit, _enemy] call bcombat_fnc_squad_view_age) toFixed 1),
			parseNumber ((time - (_r getOrDefault ["foundAt", time])) toFixed 1)]];
	};
	if ((_r get "arm") == 1) exitWith { _this call CRA_go; };
	[_r, "other arm"] call bcombat_fnc_corner_end;
};
CRA_commit = bcombat_fnc_corner_blind_commit;
bcombat_fnc_corner_blind_commit = {
	params ["_s", "_chosen"];
	private _unit = _s get "unit";
	CRA_by = "comparison";
	private _did = _this call CRA_commit;
	CRA_by = "self";
	if (((_chosen select 2) get "arm") == 1) exitWith { _did };
	[_unit, _s get "target", true, false, false, _s get "release"] call bcombat_fnc_initiative_try
};
CRA_fix = bcombat_fnc_corner_tick_fix;
bcombat_fnc_corner_tick_fix = {
	params ["_r", "_unit"];
	private _turns = _r get "turns";
	private _rounds = _r get "rounds";
	private _out = if ((_r get "fireAt") < 0) then { -1 } else { (_r get "backAt") - (_r get "fireAt") };
	private _why = _r get "backWhy";
	_this call CRA_fix;
	if ((_r get "turns") > _turns) then {
		diag_log text format ["[CRT] %1", str [_r getOrDefault ["kind", ""], call CRA_clock, _unit getVariable ["BTF_uid", -1], _r get "turns", parseNumber (_out toFixed 2), _rounds, _why]];
	};
};
CRA_step = {
	params ["_unit", "_enemy", "_point"];
	private _pos = getPosASL _unit;
	private _low = _point vectorAdd [0, 0, -0.4];
	private _dir = _pos getDir _low;
	private _found = 0;
	{
		private _metres = _x;
		{
			private _to = _pos getPos [_metres, _dir + _x];
			_to set [2, _pos select 2];
			if (!lineIntersects [_pos vectorAdd [0, 0, 0.85], _to vectorAdd [0, 0, 0.85], _unit]
				&& { ([_unit, "VIEW", _enemy] checkVisibility [_to vectorAdd [0, 0, 1.05], _low]) > bcombat_visibility_threshold }) exitWith { _found = _metres; };
		} forEach [90, -90];
		if (_found > 0) then { break };
	} forEach [1, 2, 3];
	_found
};
CRA_asked = 0;
CRA_asks = bcombat_fnc_corner_asks;
bcombat_fnc_corner_asks = {
	private _from = diag_tickTime;
	private _asks = _this call CRA_asks;
	diag_log text format ["[CRP] %1", str [parseNumber ((1000 * (diag_tickTime - _from)) toFixed 3), count _asks]];
	(_this select 0) setVariable ["CRA_asked", 0];
	_asks
};
CRA_ask = bcombat_fnc_corner_tick_ask;
bcombat_fnc_corner_tick_ask = {
	params ["_r", "_unit"];
	private _head = (_r get "queue") param [0, []];
	private _left = count (_r get "queue");
	private _from = diag_tickTime;
	_this call CRA_ask;
	private _took = 1000 * (diag_tickTime - _from);
	if (_head isEqualTo [] || { count (_r get "queue") == _left }) exitWith {};
	private _place = _unit getVariable ["CRA_asked", 0];
	_unit setVariable ["CRA_asked", _place + 1];
	private _found = (_r get "state") == "watch";
	if (_found) then { _r set ["foundAt", time]; };
	_from = diag_tickTime;
	private _step = [_unit, _head select 0, _head select 1] call CRA_step;
	private _cheap = 1000 * (diag_tickTime - _from);
	diag_log text format ["[CRL] %1", str [call CRA_clock, _place, parseNumber (_took toFixed 2), ["", _r get "why"] select !_found, parseNumber (_cheap toFixed 3), _step]];
};
