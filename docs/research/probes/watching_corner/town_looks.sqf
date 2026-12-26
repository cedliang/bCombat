// What becomes of each corner and each look in the Altis fights of ../town_corners, whose observer stands before this file: every
// change of state of the routine, how it ended, and every hit and death. Nothing here gives an order or writes state of the mod.
//   state <record> <soldier> <time> <from> <to> <kind> <word back> <method> <rounds of this turn>
//   end <record> <soldier> <time> <result> <seats> <turns> <last state> <kind> <why> <what kept him from being seated: [why, times]>
//   met <record> <soldier> <time> <nobody, he only fired> <metres to the man> <degrees off the lane> <seconds since his squad last saw him, -1 never>
//   hit|killed <soldier> <time>
WK_log = { diag_log text ("[WK] " + str _this); };
WK_tracks = [];
WK_count = 0;
WK_frame = {
	if (isNil "BTF_t0" || { time - BTF_t0 >= 150 }) exitWith {};
	{
		private _man = _x;
		private _who = _forEachIndex;
		private _track = WK_tracks select _who;
		if (_track isNotEqualTo []) then {
			_track params ["_r", "_id", "_was"];
			if ("result" in _r) then {
				private _said = (_r getOrDefault ["said", createHashMap]) getOrDefault ["not seated", createHashMap];
				["end", _id, _who, time toFixed 2, _r get "result", _r get "seats", _r get "turns", _was, _r getOrDefault ["kind", ""], _r get "why", _said toArray false] call WK_log;
				WK_tracks set [_who, []];
			};
		};
		private _r = _man getVariable "bcombat_corner";
		if (isNil "_r" || { "result" in _r }) then { continue };
		_track = WK_tracks select _who;
		if (_track isEqualTo [] || { !((_track select 0) isEqualRef _r) }) then {
			WK_count = WK_count + 1;
			_track = [_r, WK_count, ""];
			WK_tracks set [_who, _track];
		};
		private _state = _r get "state";
		if (_state != (_track select 2)) then {
			["state", _track select 1, _who, time toFixed 2, _track select 2, _state, _r getOrDefault ["kind", ""], _r getOrDefault ["backWhy", ""], _r getOrDefault ["method", ""], _r get "rounds"] call WK_log;
			if ((_track select 2) == "look" && { _state == "fire" } && { "laneAt" in _r }) then {
				private _seen = _r get "for";
				private _known = ([_man] call bcombat_fnc_memory_known) select { (_x select 0) == _seen };
				["met", _track select 1, _who, time toFixed 2, isNull _seen, round (_man distance2D _seen), round abs ([_man getDir _seen, _man getDir (_r get "laneAt")] call bcombat_fnc_step_angle), if (_known isEqualTo []) then { -1 } else { round (_known select 0 select 1) }] call WK_log;
			};
			_track set [2, _state];
		};
	} forEach TC_men;
};
WK_townStart = TC_start;
TC_start = {
	WK_tracks = (_this select 0) apply { [] };
	_this call WK_townStart;
	{
		_x addEventHandler ["Hit", { ["hit", (_this select 0) getVariable ["BTF_uid", -1], time toFixed 2] call WK_log; }];
		_x addEventHandler ["Killed", { ["killed", (_this select 0) getVariable ["BTF_uid", -1], time toFixed 2] call WK_log; }];
	} forEach TC_men;
	WK_handler = addMissionEventHandler ["EachFrame", WK_frame];
	[bcombat_dev_body, "Dev: Body is off"] call BCT_assertTrue;
};
WK_townStop = TC_stop;
TC_stop = {
	removeMissionEventHandler ["EachFrame", WK_handler];
	["done", WK_count, BTF_t0] call WK_log;
	call WK_townStop;
};
