// What a soldier in a cover hold does, with the dev features Body and Cover both on (docs/plans/corner_routine.md#the-merged-build).
// Put at the end of lib/corner.sqf in a scratch build. It only looks: four times a second at every local soldier in a hold.
//   [CHD] one line a hold, when it is over: [second of the fight at its start, soldier, why he went to cover, "dash" or "walk", was the walk's goal
//         past the spot, did he run one stride more, did it begin without a leader, seconds held, looks for a corner, seconds until one was
//         found, until he was sent, until he was seated (-1 never), times seated, turns, turns with a round, how the routine ended or its last
//         reason, [[without a leader, seated, stance, told to lie down, seconds], ...]]
CH_clock = { if (isNil "BTF_t0") then { -1 } else { parseNumber ((time - BTF_t0) toFixed 1) } };
CH_walk = bcombat_fnc_cover_walk_goal;
bcombat_fnc_cover_walk_goal = {
	private _to = _this call CH_walk;
	(_this select 0) setVariable ["CH_past", [_to isNotEqualTo [], time]];
	_to
};
CH_run = bcombat_fnc_hop_run_on;
bcombat_fnc_hop_run_on = {
	private _more = _this call CH_run;
	if (_more) then { (_this select 0) setVariable ["CH_more", time]; };
	_more
};
CH_open = createHashMap;
CH_close = {
	params ["_key", "_h"];
	CH_open deleteAt _key;
	private _r = _h get "r";
	private _sec = { parseNumber (_this toFixed 2) };
	private _time = [];
	{ _time pushBack ((parseSimpleArray _x) + [_y call _sec]); } forEach (_h get "time");
	diag_log text format ["[CHD] %1", str ((_h get "head") + [(time - (_h get "at")) call _sec, _r getOrDefault ["asks", 0], (_h get "found") call _sec, (_h get "sent") call _sec, (_h get "seated") call _sec,
		_r getOrDefault ["seats", 0], _r getOrDefault ["turns", 0], _h get "fired", _r getOrDefault ["result", _r getOrDefault ["why", ""]],
		_time])];
};
CH_tick = {
	params ["_u", "_dt"];
	if ([_u] call bcombat_fnc_hop_active) then { _u setVariable ["CH_hop", time]; };
	private _key = netId _u;
	private _h = CH_open getOrDefault [_key, createHashMap];
	private _hold = [_u] call bcombat_fnc_cover_hold;
	private _in = count _hold >= 5 && { [_u] call bcombat_fnc_cover_at_hold };
	if (count _h > 0 && { !_in || { !((_h get "hold") isEqualRef _hold) } }) then { [_key, _h] call CH_close; _h = createHashMap; };
	if (!_in) exitWith {};
	private _locked = parseNumber ([_u] call bcombat_fnc_cover_locked);
	if (count _h == 0) then {
		(_u getVariable ["CH_past", [false, -99]]) params ["_past", "_pastAt"];
		_h = createHashMapFromArray [["u", _u], ["hold", _hold], ["at", time], ["r", _u getVariable ["bcombat_corner", createHashMap]], ["found", -1], ["sent", -1], ["seated", -1], ["fired", 0], ["last", ""], ["time", createHashMap],
			["head", [call CH_clock, _u getVariable ["BTF_uid", -1], [_u, "trigger", ""] call bcombat_fnc_cover_field, ["walk", "dash"] select (time - (_u getVariable ["CH_hop", -99]) < 2),
				parseNumber (_past && { time - _pastAt < 20 }), parseNumber (time - (_u getVariable ["CH_more", -99]) < 4), _locked]]];
		CH_open set [_key, _h];
	};
	private _r = _h get "r";
	private _state = _r getOrDefault ["state", ""];
	private _since = time - (_h get "at");
	if ((_h get "found") < 0 && { "anchor" in (_r getOrDefault ["offer", createHashMap]) }) then { _h set ["found", _since]; };
	if ((_h get "sent") < 0 && { _state in ["wait", "seat"] }) then { _h set ["sent", _since]; };
	if ((_h get "seated") < 0 && { _state in ["hold", "out", "fire", "back", "fix"] }) then { _h set ["seated", _since]; };
	if (_state != (_h get "last")) then {
		if (_state in ["fix", "hold"] && { (_h get "last") in ["fire", "back"] } && { (_r getOrDefault ["rounds", 0]) > 0 }) then { _h set ["fired", (_h get "fired") + 1]; };
		_h set ["last", _state];
	};
	(_u getVariable ["bcombat_evasive_cover", []]) params [["_choice", ""], "", "", "", ["_duck", ""], "", ["_until", 0]];
	private _slot = str [_locked, parseNumber ([_u] call bcombat_fnc_corner_seated), stance _u, parseNumber (_choice == "stay" && { _duck == "Down" } && { time < _until })];
	(_h get "time") set [_slot, ((_h get "time") getOrDefault [_slot, 0]) + _dt];
};
CH_at = time;
[{
	private _dt = time - CH_at;
	CH_at = time;
	{ if (local _x && { alive _x }) then { [_x, _dt] call CH_tick; }; } forEach (allUnits select { !isPlayer _x });
	{ if (!alive (_y get "u")) then { [_x, _y] call CH_close; }; } forEach +CH_open;
}, 0.25] call CBA_fnc_addPerFrameHandler;
