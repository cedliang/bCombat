// Stop and resume probe: what a soldier in the engine's ATTACK does after his moveTo to a cover spot is interrupted.
// test_attack_cover's K2 fight on every lane: a squad of four in RED, leader pinned, a harmless, invulnerable enemy
// 90 m north. A subordinate in ATTACK is sent 16 m east and 2 m south by moveTo and interrupted once he runs toward the
// spot 9 to 15 m out with his plan on it (K2's own condition).
//
// All lanes run side by side. bCombat is scoped to one side (bcombat_allowed_sides), so the "mod" lanes (west) run its own
// cover move while the plain lanes (independent, danger FSM off) get only the commands named here:
//   mod           bCombat's cover move, preempted by task_clear as K2 does
//   modself       the same, then a moveTo to his own position in the same frame
//   modselfbefore a moveTo to his own position first, then task_clear
//   modselfN      task_clear, then after N seconds (0.25, 0.5, 1, 2) a moveTo to his own position if his plan is still the spot
//   modsetdest    task_clear, then setDestination to his own position (DoNotPlan, forced)
//   modlead       task_clear, then setDestination to his own position (LEADER PLANNED, forced); modleadlate the same 0.5 s later
//   modform       task_clear, then setDestination to his formation slot (FORMATION PLANNED, forced); modformlate 0.5 s later
//   modnear       task_clear, then 0.5 s later a moveTo to a point 1.5 m farther along his way
//   modtarget     doTarget objNull first, then task_clear
//   modpath       task_clear with PATH off for a tenth of a second
//   moddomove     task_clear, then doMove to his own position and doFollow the leader
//   modown        bCombat's own doMove to the spot buried under the ATTACK, then task_clear
//   modorder      a doMove 25 m the other way, as a mission would give it, buried under the ATTACK, then task_clear
//   modtask       a fire task preempts the move (task_set hands over, no hand-back to the leader)
//   modtimeout    the move runs out of time by itself (set BCT_resumeExtra to -7, which every lane then gets)
//   arrivee       bCombat's cover move left alone (16 m east): does it arrive?
//   arrivew       the same 16 m west, K1's direction
//   arrivew1      the same with the first soldier who has an ATTACK, as K1 takes him, not the second
//   modmove       task_clear with MOVE off for a tenth of a second
//   modblue       the ATTACK interrupted first (his combat mode to BLUE and back), then task_clear
//   none          plain moveTo, not interrupted (control)
//   stop          plain moveTo, doStop, TARGET/AUTOTARGET back
//   stopfollow    the same, then doFollow the leader in the same frame (bCombat's cleanup and hand-back)
//   stopself      doStop, then a moveTo to his own position, then TARGET/AUTOTARGET back and doFollow
//   follow        no doStop: TARGET/AUTOTARGET back and doFollow the leader
//
// Per lane, for BCT_resumeSpan seconds after the interruption: the least distance left to the spot, when he first stood
// still, how long, when he set off again and whether that led to the spot, and a trace every 0.25 s.
call compile preprocessFileLineNumbers "tests\handback_trace.sqf";
private _saved = [bcombat_degradation_distance, bcombat_danger_max_distance, +bcombat_allowed_sides, bcombat_allow_direct_hop,
	bcombat_allow_smoke_grenades, bcombat_allow_halt_cover, bcombat_allow_initiative, bcombat_cover_mode];
private _friends = [independent getFriend east, east getFriend independent, independent getFriend west, west getFriend independent];
// As in test_attack_cover.
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allowed_sides = [west];
bcombat_allow_smoke_grenades = false;
bcombat_allow_direct_hop = false;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
bcombat_cover_mode = 1;
independent setFriend [east, 0];
east setFriend [independent, 0];
independent setFriend [west, 1];
west setFriend [independent, 1];

private _ways = missionNamespace getVariable ["BCT_resumeWays", ["mod", "mod", "modself", "modselfbefore", "stopfollow", "stop", "stopself", "follow", "none"]];
private _lanes = missionNamespace getVariable ["BCT_resumeLanes", 27];
private _savedExtra = bcombat_cover_attack_extra_time;
bcombat_cover_attack_extra_time = missionNamespace getVariable ["BCT_resumeExtra", _savedExtra];
BCT_resumeSpan = missionNamespace getVariable ["BCT_resumeSpan", 20];

BCT_resumeLane = {
	params ["_way", "_base", "_slot"];
	private _free = (_way select [0, 6]) == "arrive";
	private _mod = _free || { (_way select [0, 3]) == "mod" };
	private _grp = createGroup [[independent, west] select _mod, true];
	private _items = [];
	for "_i" from 0 to 3 do {
		private _u = _grp createUnit [["I_soldier_F", "B_Soldier_F"] select _mod, _base vectorAdd [_i * 4, 0, 0], [], 0, "NONE"];
		_u allowDamage false;
		_u allowFleeing 0;
		_u setDir 0;
		_items pushBack _u;
	};
	(leader _grp) disableAI "PATH";
	if (!_mod) then { { if (_x != leader _grp) then { _x disableAI "FSM" }; } forEach units _grp; };
	_grp setBehaviour "COMBAT";
	_grp setCombatMode "RED";
	private _e = [east, _base vectorAdd [4, 90, 0]] call BCT_spawnUnit;
	_e allowDamage false;
	_e disableAI "FIREWEAPON";
	_e disableAI "MOVE";
	_e setUnitPos "UP";
	_items append [_e, group _e, _grp];
	_slot set ["items", _items];
	{ [_x, 8] call BCT_waitUnitInit } forEach units _grp;
	{ _x reveal [_e, 4]; } forEach units _grp;
	private _u = objNull;
	private _attack = [{
		private _found = (units _grp) select { _x != leader _grp && { currentCommand _x in ["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"] } };
		if (count _found >= 2) then { _u = _found select ([1, 0] select (_way == "arrivew1")) };
		!isNull _u
	}, 25, 0.1] call BCT_waitUntil;
	_slot set ["attack", _attack];
	if (!_attack) exitWith {};
	private _dest = (getPosATL _u) vectorAdd [[16, -16] select (_way in ["arrivew", "arrivew1"]), -2, 0];
	_dest set [2, 0];
	private _issuedAt = time;
	if (_mod) then {
		[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_dest, objNull, 2, createHashMap], _e, "request"]] call bcombat_fnc_task_set;
	} else {
		_u disableAI "TARGET";
		_u disableAI "AUTOTARGET";
		_u doWatch (_dest vectorAdd [0, 0, 1.5]);
		_u moveTo _dest;
	};
	if (_free) exitWith {
		private _start = getPosATL _u;
		private _done = [{ !([_u] call bcombat_fnc_has_task) }, 40, 0.1] call BCT_waitUntil;
		private _log = [_u] call BCT_ownerEntries;
		_slot set ["running", _done];
		_slot set ["at", [parseNumber (_issuedAt toFixed 1), (units _grp) find _u]];
		_slot set ["result", [["end", parseNumber ((_u distance2D _dest) toFixed 1)], ["seconds", parseNumber ((time - _issuedAt) toFixed 1)],
			["log", (_log select { (_x select 2) in ["holding", "arrived", "abandoned"] }) apply { [_x select 2, _x select 4, _x select 5] }],
			["again", { (_x select 5) == "given again" } count _log]]];
	};
	private _running = [{
		private _d = _u distance2D _dest;
		_d >= 9 && { _d < 15 }
			&& { ((velocity _u) vectorDotProduct (_dest vectorDiff getPosATL _u)) > 1.5 * _d }
			&& { ((expectedDestination _u) param [0, [0, 0, 0]]) distance2D _dest <= 2.5 }
	}, 16, 0.05] call BCT_waitUntil;
	_slot set ["running", _running];
	if (!_running) exitWith {};
	if (_way == "modtimeout") then { [{ !([_u] call bcombat_fnc_has_task) }, 12, 0.02] call BCT_waitUntil; };
	private _t0 = time;
	private _order = [];
	private _restore = { _u enableAI "TARGET"; _u enableAI "AUTOTARGET"; _u doWatch objNull; };
	_slot set ["at", [parseNumber ((_u distance2D _dest) toFixed 1), parseNumber ((vectorMagnitude velocity _u) toFixed 1), parseNumber ((_t0 - _issuedAt) toFixed 2)]];
	private _frames = [];
	private _see = { private _p = expectedDestination _u; _frames pushBack [_this, currentCommand _u, parseNumber (((_p select 0) distance2D _dest) toFixed 1), _p select 1] };
	isNil {
		"before" call _see;
		switch (_way) do {
			case "mod": { [_u] call bcombat_fnc_task_clear; };
			case "modself": { [_u] call bcombat_fnc_task_clear; "cleared" call _see; _u moveTo getPosATL _u; };
			case "modselfbefore": { _u moveTo getPosATL _u; "self" call _see; [_u] call bcombat_fnc_task_clear; };
			case "modsetdest": { [_u] call bcombat_fnc_task_clear; _u setDestination [getPosATL _u, "DoNotPlan", true]; };
			case "modlead": { [_u] call bcombat_fnc_task_clear; _u setDestination [getPosATL _u, "LEADER PLANNED", true]; };
			case "modform": { [_u] call bcombat_fnc_task_clear; _u setDestination [formationPosition _u, "FORMATION PLANNED", true]; };
			case "modtimeout": {};
			case "modown": {
				[_u, _dest, "Up", "doMove"] call bcombat_fnc_cover_issue_move; _u doMove _dest;
				[_u, _dest, "Up", "moveTo"] call bcombat_fnc_cover_issue_move; _u moveTo _dest;
				"own" call _see; [_u] call bcombat_fnc_task_clear;
			};
			case "modorder": {
				_order = (getPosATL _u) vectorAdd [-25, 0, 0];
				_u doMove _order; "order" call _see; [_u] call bcombat_fnc_task_clear;
			};
			case "modtask": { [_u, "bcombat_fnc_task_fire", 200, [_e, 1]] call bcombat_fnc_task_set; };
			case "modtarget": { _u doTarget objNull; "target" call _see; [_u] call bcombat_fnc_task_clear; };
			case "modpath": { _u disableAI "PATH"; [_u] call bcombat_fnc_task_clear; };
			case "moddomove": { [_u] call bcombat_fnc_task_clear; _u doMove getPosATL _u; "domove" call _see; _u doFollow leader _u; };
			case "modmove": { _u disableAI "MOVE"; [_u] call bcombat_fnc_task_clear; };
			case "modblue": {
				private _mode = unitCombatMode _u;
				_u setUnitCombatMode "BLUE"; "blue" call _see;
				[_u] call bcombat_fnc_task_clear; "cleared" call _see;
				_u setUnitCombatMode _mode;
			};
			case "stop": { doStop _u; "stop" call _see; call _restore; };
			case "stopfollow": { doStop _u; "stop" call _see; call _restore; _u doFollow leader _u; };
			case "stopself": { doStop _u; "stop" call _see; _u moveTo getPosATL _u; "self" call _see; call _restore; _u doFollow leader _u; };
			case "follow": { call _restore; _u doFollow leader _u; };
			default { if (_mod) then { [_u] call bcombat_fnc_task_clear; }; };
		};
		"after" call _see;
	};
	_slot set ["orders", _frames];
	if (_mod) then { _slot set ["again", (([_u, "moving"] call BCT_ownerEntries) select { (_x select 5) == "given again" }) apply { parseNumber ((_t0 - (_x select 0)) toFixed 2) }]; };
	private _d0 = _u distance2D _dest;
	private _from = getPosATL _u;
	private _least = _d0;
	private _still = -1;
	private _resumed = -1;
	private _reached = -1;
	private _trace = [];
	private _stoodAt = [];
	private _later = if (_way select [0, 7] == "modself" && { _way != "modself" } && { _way != "modselfbefore" }) then { parseNumber (_way select [7]) } else { [-1, 0.5] select (_way in ["modleadlate", "modformlate", "modnear"]) };
	private _moveOn = _way in ["modmove", "modpath"];
	// Rounds fired after the interruption, to see what an interrupted ATTACK costs.
	_u setVariable ["BCT_resumeShots", []];
	_u addEventHandler ["Fired", { ((_this select 0) getVariable "BCT_resumeShots") pushBack time; }];
	_slot set ["later", []];
	while { time < _t0 + BCT_resumeSpan } do {
		private _t = parseNumber ((time - _t0) toFixed 2);
		private _d = _u distance2D _dest;
		private _v = vectorMagnitude velocity _u;
		_least = _least min _d;
		if (_still < 0 && { _v < 0.3 }) then { _still = _t; _stoodAt = getPosATL _u; };
		if (_still >= 0 && { _resumed < 0 } && { _u distance2D _stoodAt > 0.8 }) then { _resumed = _t; };
		if (_reached < 0 && { _d <= 1.5 }) then { _reached = _t; };
		private _plan = expectedDestination _u;
		if (_moveOn && { _t >= 0.1 }) then { _moveOn = false; _u enableAI "MOVE"; _u enableAI "PATH"; };
		if (_later >= 0 && { _t >= _later }) then {
			_later = -1;
			_slot set ["later", [_t, parseNumber (((_plan select 0) distance2D _dest) toFixed 1), currentCommand _u, parseNumber (_v toFixed 1)]];
			if ((_plan select 0) distance2D _dest < 0.5) then {
				switch (_way) do {
					case "modleadlate": { _u setDestination [getPosATL _u, "LEADER PLANNED", true]; };
					case "modformlate": { _u setDestination [formationPosition _u, "FORMATION PLANNED", true]; };
					case "modnear": { _u moveTo ((getPosATL _u) vectorAdd ((vectorNormalized (_dest vectorDiff getPosATL _u)) vectorMultiply 1.5)); };
					default { _u moveTo getPosATL _u; };
				};
			};
		};
		_trace pushBack [_t, currentCommand _u, parseNumber (_d toFixed 1), parseNumber (((_plan select 0) distance2D _dest) toFixed 1), _plan select 1,
			parseNumber (_v toFixed 1), getForcedSpeed _u, [_u] call bcombat_fnc_task_get_name];
		sleep ([0.25, 0.05] select (_moveOn || { _later >= 0 }));
	};
	_slot set ["log", ([_u] call BCT_ownerEntries) apply { [parseNumber (((_x select 0) - _t0) toFixed 2), _x select 1, _x select 2, _x select 4, _x select 5] }];
	_slot set ["result", [["least", parseNumber (_least toFixed 1)], ["gained", parseNumber ((_d0 - _least) toFixed 1)], ["still", _still], ["resumed", _resumed],
		["reached", _reached], ["end", parseNumber ((_u distance2D _dest) toFixed 1)], ["moved", parseNumber ((_u distance2D _from) toFixed 1)],
		["shots", count (_u getVariable "BCT_resumeShots")], ["firstshot", parseNumber ((((_u getVariable "BCT_resumeShots") param [0, _t0 - 1]) - _t0) toFixed 1)],
		["attack", ({ (_x select 1) in ["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"] } count _trace) / (count _trace max 1)],
		["toorder", if (_order isEqualTo []) then { -1 } else { parseNumber ((_u distance2D _order) toFixed 1) }]]];
	_slot set ["trace", _trace];
};

private _slots = [];
private _handles = [];
for "_i" from 0 to _lanes - 1 do {
	private _slot = createHashMapFromArray [["way", _ways select (_i mod count _ways)], ["lane", _i]];
	_slots pushBack _slot;
	private _base = [350 + (_i mod 9) * 850, 900 + (floor (_i / 9)) * 850, 0];
	_handles pushBack ([_slot get "way", _base, _slot] spawn BCT_resumeLane);
};
waitUntil { sleep 0.5; _handles findIf { !scriptDone _x } < 0 };
{
	diag_log text format ["[zz resume] lane=%1 way=%2 attack=%3 running=%4 at=%5 again=%6 result=%7 orders=%8 later=%9", _x get "lane", _x get "way",
		_x getOrDefault ["attack", false], _x getOrDefault ["running", false], _x getOrDefault ["at", []], _x getOrDefault ["again", []],
		_x getOrDefault ["result", []], _x getOrDefault ["orders", []], _x getOrDefault ["later", []]];
	[format ["[zz resume] trace %1", _x get "lane"], str (_x getOrDefault ["trace", []])] call BCT_handbackLog;
	[format ["[zz resume] log %1", _x get "lane"], str (_x getOrDefault ["log", []])] call BCT_handbackLog;
	[_x getOrDefault ["items", []]] call BCT_cleanup;
} forEach _slots;

independent setFriend [east, _friends select 0];
east setFriend [independent, _friends select 1];
independent setFriend [west, _friends select 2];
west setFriend [independent, _friends select 3];
bcombat_degradation_distance = _saved select 0;
bcombat_danger_max_distance = _saved select 1;
bcombat_allowed_sides = _saved select 2;
bcombat_allow_direct_hop = _saved select 3;
bcombat_allow_smoke_grenades = _saved select 4;
bcombat_allow_halt_cover = _saved select 5;
bcombat_allow_initiative = _saved select 6;
bcombat_cover_mode = _saved select 7;
bcombat_player_positions_until = -1;
bcombat_cover_attack_extra_time = _savedExtra;
