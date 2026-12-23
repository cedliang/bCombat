// How long a maintenance sweep takes in a fight, and what soldiers wait for because of it. Nothing under addons/ changes:
// the mod's functions are wrapped while the fight runs and put back after it.
//   call SW_start; ... the fight ...; ["scenario"] call SW_stop;
//
// [SW] sweep     start and end by both clocks and in frames, soldiers visited, position scans, ms in unscheduled decisions
// [SW] release   every cover hold given back: the reason, how long it had been due, who noticed
// [SW] reassess  every answer of cover_reassess: how long after the cap, first look or not
// [SW] review    every look at another position in a hold: how long it had been due, how long since the last
// [SW] act       every voluntary action the sweep started
// [SW] man       one line a soldier: seconds sampled, in a hold, in a hold already due, gaps between two visits
// [SW] leader    a squad whose leader was dead: seconds until the engine named another, men alive, 1 when it had not by the end
//
// [SW] orphanlog every entry in the cover log of a man led by a dead man: phase, command given, reason
// [SW] orphan    one line a soldier who was led by a dead man: seconds in each state (SW_orphanDoes), quarter seconds apart
//
// Late is split in two. "pace": due, and the sweep has not asked since. "kept": the sweep has asked and did not let him
// go, and "by" says why, with what his leader was doing at that moment.
//
// "Due" comes from a shadow check, four times a second for each holding soldier, of the two things the sweep looks at:
// the hold's cap and cover_exit_reason. It runs unscheduled, issues nothing and leaves no state: what cover_exit_reason
// would write is stubbed, and the group's halt record, which moves with every look at it, is put back.
SW_every = 0.25;
SW_names = ["maintenance_tick", "lean_guard", "position_moves", "cover_reassess", "owner_log", "initiative_try",
	"initiative_offer", "stride_try", "cover_hold_wait", "task_rejoin", "cover_log_retained"];
SW_stubs = ["cover_hold_wait", "cover_adopt", "cover_hold_begin", "cover_log_retained"];

SW_role = { ["f", "l"] select (_this == leader _this) };
SW_id = { _this getVariable ["SW_id", -1] };
SW_r = { (round (_this * 1000)) / 1000 };
SW_say = { diag_log text ("[SW] " + (_this joinString " ")); };

// Due now: "" or why. Leaves nothing behind.
SW_dueWhy = {
	params ["_u"];
	private _hold = [_u] call bcombat_fnc_cover_hold;
	if (_hold isEqualTo [] || { !alive _u } || { (_hold param [3, -1]) < 0 }) exitWith { "none" };
	if ([_u] call bcombat_fnc_has_task) exitWith { "task" };
	if (time >= (_hold param [4, 1e9])) exitWith { ["cap", "extended"] select ([_u] call SW_extended) };
	private _g = group _u;
	private _halt = _g getVariable "bcombat_halt";
	private _saved = SW_stubs apply { missionNamespace getVariable ("bcombat_fnc_" + _x) };
	SW_wait = false;
	{ missionNamespace setVariable ["bcombat_fnc_" + _x, {}]; } forEach SW_stubs;
	bcombat_fnc_cover_hold_wait = { if ((_this select 1) >= 0) then { SW_wait = true; }; };
	private _why = [_u, _hold, _hold select 0] call bcombat_fnc_cover_exit_reason;
	{ missionNamespace setVariable ["bcombat_fnc_" + _x, _saved select _forEachIndex]; } forEach SW_stubs;
	if (isNil "_halt") then { _g setVariable ["bcombat_halt", nil]; } else { _g setVariable ["bcombat_halt", _halt]; };
	if (_why == "" && { SW_wait }) then { "wait" } else { _why }
};
SW_extended = { params ["_u"]; (([_u, "review", []] call bcombat_fnc_cover_field) param [1, ""]) != "" };

// What holds a leader up, in the eyes of a follower who may not follow him.
SW_leaderDoes = {
	params ["_u"];
	private _l = leader _u;
	if (_l == _u) exitWith { "self" };
	if (isNull _l || { !alive _l }) exitWith { "dead" };
	if (([_l] call bcombat_fnc_cover_hold) isNotEqualTo []) exitWith {
		private _m = SW_men get (_l call SW_id);
		if (!isNil "_m" && { (_m get "due") >= 0 }) then { "holds,due" } else { "holds" }
	};
	if (currentCommand _l == "STOP") exitWith { "stopped" };
	"free"
};
// First time the sweep asked since _due, or -1.
SW_asked = {
	params ["_m", "_due"];
	private _i = (_m get "asks") findIf { _x >= _due };
	if (_i < 0) then { -1 } else { (_m get "asks") select _i }
};

SW_ready = {
	params ["_u"];
	private _episode = [_u, "episode", createHashMap] call bcombat_fnc_cover_field;
	time >= (_episode getOrDefault ["next", 1e10]) && { currentCommand _u == "STOP" } && { !([_u] call bcombat_fnc_has_task) }
		&& { time - (_u getVariable ["bcombat_fire_time", -1e6]) >= 2 } && { time - (_u getVariable ["bcombat_suppression_time", -1e6]) >= 2 }
};

SW_sample = {
	params ["_u"];
	private _m = SW_men get (_u call SW_id);
	if (isNil "_m" || { !alive _u }) exitWith {};
	private _g = group _u;
	private _since = _g getVariable "SW_leaderless";
	if (alive leader _g) then {
		if (!isNil "_since") then { [_g, 0] call SW_named; };
	} else {
		if (isNil "_since") then { _g setVariable ["SW_leaderless", time]; };
	};
	private _dt = (time - (_m get "at")) min 1;
	if !(alive leader _g) then {
		private _does = [_u] call SW_orphanDoes;
		(_m get "orphan") set [_does, ((_m get "orphan") getOrDefault [_does, 0]) + _dt];
	};
	_m set ["at", time];
	_m set ["sampled", (_m get "sampled") + _dt];
	private _why = [_u] call SW_dueWhy;
	if (_why != "none") then { _m set ["hold", (_m get "hold") + _dt]; };
	if (_why == "task") then { _m set ["task", (_m get "task") + _dt]; };
	if (_why == "extended") then { _m set ["ext", 1]; };
	if (_why == "none") then { _m set ["ext", 0]; };
	if (_why in ["none", "task", "extended", ""]) then {
		// It was due and is no longer, and nobody had looked.
		if ((_m get "due") >= 0 && { _why == "" }) then { _m set ["lapsed", (_m get "lapsed") + 1]; };
		_m set ["due", -1]; _m set ["why", ""];
	} else {
		if (_why != (_m get "why")) then {
			if ((_m get "due") < 0 || { _why == "wait" } || { (_m get "why") == "wait" }) then { _m set ["due", time]; };
			_m set ["why", _why];
		};
		if (_why == "wait") then { _m set ["waiting", (_m get "waiting") + _dt]; } else {
			_m set ["late", (_m get "late") + _dt];
			if (([_m, _m get "due"] call SW_asked) >= 0) then {
				private _by = _m get "by";
				(_m get "kept") set [_by, ((_m get "kept") getOrDefault [_by, 0]) + _dt];
			};
			if (_u == leader _u) then { _m set ["lateLed", (_m get "lateLed") + _dt]; };
		};
	};
	if ([_u] call SW_ready) then {
		if ((_m get "ready") < 0) then { _m set ["ready", time]; };
	} else { _m set ["ready", -1]; };
};

// What a man led by a dead man is doing: whose he is, and whether he moves (0.5 m/s) or has fired in the last 2 s.
SW_orphanDoes = {
	params ["_u"];
	private _whose = switch (true) do {
		case ([_u] call bcombat_fnc_has_task): { "task" };
		case (([_u] call bcombat_fnc_cover_hold) isNotEqualTo []): {
			["hold,due", "hold"] select (([_u] call SW_dueWhy) in ["", "none", "task", "extended", "wait"])
		};
		case (currentCommand _u == "STOP"): { "stopped" };
		default { "free" };
	};
	_whose + (if (vectorMagnitude velocity _u >= 0.5) then { ",moves" } else {
		[",stands", ",fires"] select (time - (_u getVariable ["bcombat_fire_time", -1e6]) < 2)
	})
};

SW_named = {
	params ["_g", "_open"];
	["leader", (time - SW_t0) call SW_r, 0, "g", "seconds", (time - (_g getVariable "SW_leaderless")) call SW_r, "alive", { alive _x } count units _g, "stopped",
		{ alive _x && { currentCommand _x == "STOP" } } count units _g, "open", _open] call SW_say;
	_g setVariable ["SW_leaderless", nil];
};

SW_start = {
	{ missionNamespace setVariable ["SW_o_" + _x, missionNamespace getVariable ("bcombat_fnc_" + _x)]; } forEach SW_names;
	SW_in = false; SW_unit = objNull; SW_visited = 0; SW_scans = 0; SW_ms = 0; SW_n = 0; SW_t0 = time; SW_begun = time;
	SW_all = allUnits select { local _x && { !isPlayer _x } && { !(_x isKindOf "VirtualMan_F") } };
	SW_men = createHashMap;
	{
		_x setVariable ["SW_id", _forEachIndex];
		SW_men set [_forEachIndex, createHashMapFromArray [["at", time], ["sampled", 0], ["hold", 0], ["task", 0], ["late", 0], ["lateLed", 0],
			["due", -1], ["why", ""], ["waiting", 0], ["ext", 0], ["lapsed", 0], ["ready", -1], ["reviewed", -1], ["reviewHold", []], ["visit", -1], ["gaps", []], ["asks", []], ["by", "?"], ["kept", createHashMap], ["orphan", createHashMap], ["role", _x call SW_role]]];
	} forEach SW_all;
	SW_next = 0;

	bcombat_fnc_maintenance_tick = {
		SW_visited = 0; SW_scans = 0; SW_ms = 0; SW_acts = 0;
		private _a = [diag_tickTime, time, diag_frameNo];
		SW_begun = time;
		SW_in = true;
		call SW_o_maintenance_tick;
		SW_in = false; SW_unit = objNull;
		SW_n = SW_n + 1;
		["sweep", SW_n, ((_a select 1) - SW_t0) call SW_r, "ms", round ((diag_tickTime - (_a select 0)) * 1000), "sim", ((time - (_a select 1)) call SW_r),
			"frames", diag_frameNo - (_a select 2), "visited", SW_visited, "scans", SW_scans, "work", round SW_ms, "acts", SW_acts] call SW_say;
	};
	bcombat_fnc_lean_guard = {
		if (SW_in && { canSuspend }) then {
			SW_unit = _this select 0;
			SW_visited = SW_visited + 1;
			private _m = SW_men get (SW_unit call SW_id);
			if (!isNil "_m") then {
				if ((_m get "visit") >= 0) then { (_m get "gaps") pushBack ((time - (_m get "visit")) call SW_r); };
				_m set ["visit", time];
			};
		};
		_this call SW_o_lean_guard
	};
	bcombat_fnc_position_moves = { if (SW_in && { SW_unit == (_this select 0) }) then { SW_scans = SW_scans + 1; }; _this call SW_o_position_moves };
	bcombat_fnc_stride_try = {
		if (canSuspend) exitWith { [bcombat_fnc_stride_try, _this] call CBA_fnc_directCall };
		private _t = diag_tickTime;
		private _r = _this call SW_o_stride_try;
		SW_ms = SW_ms + (diag_tickTime - _t) * 1000;
		if (_r) then { SW_acts = SW_acts + 1; ["act", (time - SW_t0) call SW_r, (_this select 0) call SW_id, (_this select 0) call SW_role, "stride"] call SW_say; };
		_r
	};
	bcombat_fnc_initiative_try = {
		if (canSuspend) exitWith { [bcombat_fnc_initiative_try, _this] call CBA_fnc_directCall };
		private _t = diag_tickTime;
		private _r = _this call SW_o_initiative_try;
		if (_this param [4, false]) then {
			SW_ms = SW_ms + (diag_tickTime - _t) * 1000;
			if (_r != "") then { SW_acts = SW_acts + 1; ["act", (time - SW_t0) call SW_r, (_this select 0) call SW_id, (_this select 0) call SW_role, _r] call SW_say; };
		};
		_r
	};
	bcombat_fnc_initiative_offer = {
		private _u = (_this select 0) get "unit";
		private _m = SW_men get (_u call SW_id);
		if (!isNil "_m" && { (_this select 0) get "held" } && { !(_this select 1) } && { [_u] call SW_ready }) then {
			private _hold = [_u] call bcombat_fnc_cover_hold;
			private _next = ([_u, "episode", createHashMap] call bcombat_fnc_cover_field) getOrDefault ["next", -1];
			private _since = [_m get "ready", time] select ((_m get "ready") < 0);
			private _again = (_m get "reviewed") >= 0 && { (_m get "reviewHold") isEqualRef _hold };
			["review", (time - SW_t0) call SW_r, _u call SW_id, _u call SW_role, "late", (time - _since) call SW_r, "next", (time - _next) call SW_r,
				"gap", if (_again) then { (time - (_m get "reviewed")) call SW_r } else { -1 }, "sweep", parseNumber (_this select 2)] call SW_say;
			_m set ["reviewed", time]; _m set ["reviewHold", _hold]; _m set ["ready", -1];
		};
		_this call SW_o_initiative_offer
	};
	bcombat_fnc_cover_reassess = {
		params ["_u", "_hold", "", "_review"];
		private _first = (_review select 1) == "";
		private _r = _this call SW_o_cover_reassess;
		["reassess", (time - SW_t0) call SW_r, _u call SW_id, _u call SW_role, "first", parseNumber _first, "after", (time - (_hold select 4)) call SW_r,
			"task", parseNumber ((_u getVariable ["bcombat_task_end_time", -1]) >= (_hold select 4)), "sweep", parseNumber (SW_in && { SW_unit == _u }), "answer",
			((_r select 0) + ":" + (_r select 1)) splitString " " joinString "_"] call SW_say;
		_r
	};
	bcombat_fnc_task_rejoin = {
		private _m = SW_men get ((_this select 0) call SW_id);
		if (SW_in && { SW_unit == (_this select 0) } && { !isNil "_m" }) then { (_m get "asks") pushBack time; _m set ["by", "?"]; };
		_this call SW_o_task_rejoin
	};
	bcombat_fnc_cover_log_retained = {
		params ["_u", "_reason"];
		private _m = SW_men get (_u call SW_id);
		if (!isNil "_m") then { _m set ["by", ((_reason splitString " ,") joinString "_") + ":" + ([_u] call SW_leaderDoes)]; };
		_this call SW_o_cover_log_retained
	};
	bcombat_fnc_cover_hold_wait = {
		params ["_u", "_until"];
		private _m = SW_men get (_u call SW_id);
		if (!isNil "_m" && { _until >= 0 } && { (_m get "why") == "wait" }) then {
			["wait", (time - SW_t0) call SW_r, _u call SW_id, _u call SW_role, "late", (time - (_m get "due")) call SW_r] call SW_say;
			_m set ["due", -1]; _m set ["why", ""];
		};
		_this call SW_o_cover_hold_wait
	};
	bcombat_fnc_owner_log = {
		params ["_u", "_what", "_phase", ["_outcome", ""], ["_reason", ""]];
		if (_what == "cover" && { alive _u } && { !isNull group _u } && { !alive leader _u }) then {
			["orphanlog", (time - SW_t0) call SW_r, _u call SW_id, _u call SW_role, _phase, (_outcome + ".") splitString " " joinString "_", (_reason + ".") splitString " " joinString "_"] call SW_say;
		};
		if (_what == "cover" && { _phase == "released" }) then {
			private _m = SW_men get (_u call SW_id);
			if (!isNil "_m") then {
				private _hold = [_u] call bcombat_fnc_cover_hold;
				private _cap = _hold param [4, -1];
				private _due = switch (true) do {
					// A task may outlast the cap. Then he goes when it ends.
					case (_reason == "max hold reached"): { _cap max (_u getVariable ["bcombat_task_end_time", -1]) };
					case ((_m get "due") >= 0): { _m get "due" };
					default { time };
				};
				private _late = time - _due;
				private _seen = [_m, _due] call SW_asked;
				private _pace = if (_seen < 0) then { _late } else { _seen - _due };
				["release", (time - SW_t0) call SW_r, _u call SW_id, _u call SW_role, "late", _late call SW_r, "pace", _pace call SW_r, "sweep", parseNumber (SW_in && { SW_unit == _u }),
					"start", (time - SW_begun) call SW_r, "ext", _m get "ext", "shadow", ((_m get "why") + ".") splitString " " joinString "_", "why", _reason splitString " " joinString "_"] call SW_say;
				_m set ["due", -1]; _m set ["why", ""]; _m set ["ext", 0];
			};
		};
		_this call SW_o_owner_log
	};

	SW_eh = addMissionEventHandler ["EachFrame", {
		private _n = count SW_all;
		private _step = ceil (_n * ((diag_deltaTime min 0.1) / SW_every)) min _n;
		private _t = diag_tickTime;
		for "_i" from 1 to _step do {
			[SW_all select SW_next] call SW_sample;
			SW_next = (SW_next + 1) mod _n;
		};
		SW_cost = (missionNamespace getVariable ["SW_cost", 0]) + (diag_tickTime - _t) * 1000;
	}];
	["start", "men", count SW_all, "clock", bcombat_features_clock, "fps", round diag_fps] call SW_say;
};

SW_stop = {
	params ["_name"];
	removeMissionEventHandler ["EachFrame", SW_eh];
	waitUntil { !SW_in };
	isNil { { missionNamespace setVariable ["bcombat_fnc_" + _x, missionNamespace getVariable ("SW_o_" + _x)]; } forEach SW_names; };
	{
		private _m = SW_men get _forEachIndex;
		["man", _forEachIndex, _m get "role", "sampled", (_m get "sampled") call SW_r, "hold", (_m get "hold") call SW_r, "task", (_m get "task") call SW_r,
			"late", (_m get "late") call SW_r, "lateLed", (_m get "lateLed") call SW_r, "waiting", (_m get "waiting") call SW_r, "lapsed", _m get "lapsed", "kept", ((keys (_m get "kept")) apply { _x + "=" + str (((_m get "kept") get _x) call SW_r) }) joinString ";", "gaps", (_m get "gaps") joinString ","] call SW_say;
		private _o = _m get "orphan";
		if (count _o > 0) then { ["orphan", 0, _forEachIndex, _m get "role", "does", ((keys _o) apply { _x + "=" + str ((_o get _x) call SW_r) }) joinString ";"] call SW_say; };
	} forEach SW_all;
	{ if (!isNil { _x getVariable "SW_leaderless" }) then { [_x, 1] call SW_named; }; } forEach allGroups;
	["stop", _name, "seconds", (time - SW_t0) call SW_r, "sweeps", SW_n, "shadowMs", round SW_cost, "fps", round diag_fps] call SW_say;
};
