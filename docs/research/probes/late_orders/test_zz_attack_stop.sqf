// Late orders probe, part 2: does a doStop end a soldier's moveTo while the engine has him in its own ATTACK, and does
// the hand-back that bCombat issues in the same frame (doFollow) undo it? test_attack_cover's K2 fight: a RED squad of
// four, leader pinned, a harmless invulnerable enemy 90 m north. A subordinate in ATTACK is given a moveTo to a spot
// 16 m east and 2 m south, as the cover move gives it (TARGET and AUTOTARGET off, a watch on the spot), and is
// interrupted once he runs toward it 9 to 15 m out. Ways to interrupt, one per lane and rotated across rounds:
//   none        nothing (control: the moveTo runs on)
//   stop        doStop, then TARGET/AUTOTARGET back and doWatch objNull, as the cover move's cleanup does
//   stopfollow  the same, then doFollow the leader in the same frame: what bCombat's cleanup and hand-back do
//   stoplater   the same as stop, then doFollow the leader 1 s later
//   moveto      moveTo his own position, then TARGET/AUTOTARGET back and doWatch objNull
//   setdest     setDestination to his own position (DoNotPlan), then TARGET/AUTOTARGET back and doWatch objNull
//   nomove      MOVE off, TARGET/AUTOTARGET back and doWatch objNull; 0.5 s later MOVE on and doFollow the leader
//   againstop   the moveTo given a second time (with its watch) 1.5 s after the first, or when he first runs in the
//               window if sooner, as the cover move re-issues it ("given again"); then as stop
//   againfollow the same, then as stopfollow
//   againstop2  the same, then doStop twice in the frame
//   againmoveto the same, then as moveto
//   againquick  the moveTo given a second time when he first runs in the window, and doStop at the next check (0.05 s):
//               the order of the cover move's re-issue and its cleanup when a preemption lands just after a re-issue
//   againquickmoveto  the same, then as moveto instead of the doStop
//   againquicklate    as againquick, and doStop once more 0.5 s later
//   bcombat     bCombat on: its own cover task (bcombat_fnc_task_move_to_cover) preempted by task_clear, as K2 does
//   bcombat0    the same with the cover move's re-issue of the moveTo switched off (bcombat_cover_attack_reasserts 0)
// bCombat is off for every lane but the bcombat ones, and there the subordinates' danger FSM is off ("FSM"): the first launch
// (as1) found its fallback stopping 10 of 11 interrupted soldiers 0.27 s after TARGET came back (forceSpeed 0 for 4-8 s),
// which hid what the orders did. Logs "[zz attackstop] ..." per lane: whether he reached 1.5 m of the
// spot within 6 s (the test's "run on"), the distance left after 3 s, and a 0.25 s trace: seconds, command, metres
// left, plan's error from the spot, speed, forced speed and danger-FSM state.
call compile preprocessFileLineNumbers "tests\handback_trace.sqf";
private _was = bcombat_enable;
private _saved = [bcombat_degradation_distance, bcombat_danger_max_distance, +bcombat_allowed_sides, bcombat_allow_direct_hop,
	bcombat_allow_smoke_grenades, bcombat_allow_halt_cover, bcombat_allow_initiative, bcombat_cover_mode];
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
// The first launch (as1) ran ["none", "stop", "stopfollow", "stoplater", "moveto", "setdest", "nomove", "bcombat"],
// the second (as2) the first nine below, the fourth (as4) ["none", "stop", "againquick", "againquickmoveto", "againquicklate", "bcombat"].
private _ways = missionNamespace getVariable ["BCT_attackStopWays", ["none", "stop", "stopfollow", "againstop", "againfollow", "againstop2", "againmoveto", "bcombat", "bcombat0", "againquick", "againquickmoveto", "againquicklate"]];
private _savedReasserts = bcombat_cover_attack_reasserts;
private _roundCount = missionNamespace getVariable ["BCT_attackStopRounds", 4];

BCT_attackStopLane = {
	params ["_way", "_base", "_slot"];
	private _items = [];
	private _grp = createGroup [west, true];
	for "_i" from 0 to 3 do {
		private _u = _grp createUnit ["B_Soldier_F", _base vectorAdd [_i * 4, 0, 0], [], 0, "NONE"];
		_u allowDamage false;
		_u allowFleeing 0;
		_u setDir 0;
		_items pushBack _u;
	};
	(leader _grp) disableAI "PATH";
	private _mod = _way in ["bcombat", "bcombat0"];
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
	if (_mod) then { { [_x, 8] call BCT_waitUnitInit } forEach units _grp; };
	{ _x reveal [_e, 4]; } forEach units _grp;
	private _u = objNull;
	private _attack = [{
		private _found = (units _grp) select { _x != leader _grp && { currentCommand _x in ["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"] } };
		if (_found isNotEqualTo []) then { _u = _found select 0 };
		!isNull _u
	}, 25, 0.1] call BCT_waitUntil;
	_slot set ["attack", _attack];
	if (!_attack) exitWith {};
	private _dest = (getPosATL _u) vectorAdd [16, -2, 0];
	_dest set [2, 0];
	bcombat_cover_attack_reasserts = [_savedReasserts, 0] select (_way == "bcombat0");
	private _issuedAt = time;
	if (_mod) then {
		_slot set ["task", [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_dest, objNull, 2, createHashMap], _e, "request"]] call bcombat_fnc_task_set];
	} else {
		_u disableAI "TARGET";
		_u disableAI "AUTOTARGET";
		_u doWatch (_dest vectorAdd [0, 0, 1.5]);
		_u moveTo _dest;
	};
	private _again = (_way select [0, 5]) == "again";
	private _quick = (_way select [0, 10]) == "againquick";
	private _againAt = -1;
	private _running = [{
		private _d = _u distance2D _dest;
		private _in = _d >= 9 && { _d < 15 }
			&& { ((velocity _u) vectorDotProduct (_dest vectorDiff getPosATL _u)) > 1.5 * _d }
			&& { ((expectedDestination _u) param [0, [0, 0, 0]]) distance2D _dest <= 2.5 };
		if (_again && { _againAt < 0 } && { _in || { !_quick && { time >= _issuedAt + 1.5 } } }) then {
			_againAt = time;
			_u doWatch (_dest vectorAdd [0, 0, 1.5]);
			_u moveTo _dest;
		};
		// After a second order, interrupt from 0.5 s later (the quick ways at the next check), still at least 6 m out.
		if (_again) then {
			_againAt >= 0 && { time >= _againAt + ([0.5, 0.03] select _quick) } && { _d >= 6 } && { _d < 15 }
				&& { ((velocity _u) vectorDotProduct (_dest vectorDiff getPosATL _u)) > 1.5 * _d }
		} else { _in }
	}, 16, 0.05] call BCT_waitUntil;
	if (_again) then { _slot set ["again", [-1, parseNumber ((_againAt - _issuedAt) toFixed 2)] select (_againAt >= 0)]; };
	_slot set ["running", _running];
	if (!_running) exitWith {};
	private _t0 = time;
	_slot set ["at", [parseNumber ((_u distance2D _dest) toFixed 1), parseNumber ((vectorMagnitude velocity _u) toFixed 1), currentCommand _u, animationState _u]];
	private _restore = { _u enableAI "TARGET"; _u enableAI "AUTOTARGET"; _u doWatch objNull; };
	isNil {
		switch (_way) do {
			case "stop": { doStop _u; call _restore; };
			case "againstop": { doStop _u; call _restore; };
			case "stopfollow": { doStop _u; call _restore; _u doFollow leader _u; };
			case "againfollow": { doStop _u; call _restore; _u doFollow leader _u; };
			case "againstop2": { doStop _u; doStop _u; call _restore; };
			case "againmoveto": { _u moveTo getPosATL _u; call _restore; };
			case "againquick": { doStop _u; call _restore; };
			case "againquickmoveto": { _u moveTo getPosATL _u; call _restore; };
			case "againquicklate": { doStop _u; call _restore; };
			case "stoplater": { doStop _u; call _restore; };
			case "moveto": { _u moveTo getPosATL _u; call _restore; };
			case "setdest": { _u setDestination [getPosATL _u, "DoNotPlan", true]; call _restore; };
			case "nomove": { _u disableAI "MOVE"; call _restore; };
			case "bcombat": { [_u] call bcombat_fnc_task_clear; };
			case "bcombat0": { [_u] call bcombat_fnc_task_clear; };
			default {};
		};
	};
	if (_mod) then { _slot set ["log", (_u getVariable ["bcombat_owner_log", []]) apply { [parseNumber (((_x select 0) - _issuedAt) toFixed 2), _x select 2, _x select 4, _x select 5] }]; };
	_slot set ["at", (_slot get "at") + [parseNumber ((_t0 - _issuedAt) toFixed 2)]];
	private _trace = [];
	private _left3 = -1;
	private _reached = false;
	private _later = _way == "stoplater";
	private _unlock = _way == "nomove";
	private _stopAgain = _way == "againquicklate";
	while { time < _t0 + 6 } do {
		if (_later && { time >= _t0 + 1 }) then { _later = false; _u doFollow leader _u; };
		if (_unlock && { time >= _t0 + 0.5 }) then { _unlock = false; _u enableAI "MOVE"; _u doFollow leader _u; };
		if (_stopAgain && { time >= _t0 + 0.5 }) then { _stopAgain = false; doStop _u; };
		private _d = _u distance2D _dest;
		if (_left3 < 0 && { time >= _t0 + 3 }) then { _left3 = _d };
		if (_d <= 1.5) exitWith { _reached = true };
		private _plan = (expectedDestination _u) param [0, []];
		_trace pushBack [parseNumber ((time - _t0) toFixed 2), currentCommand _u, parseNumber (_d toFixed 1),
			[-1, parseNumber ((_plan distance2D _dest) toFixed 1)] select (_plan isNotEqualTo []), parseNumber ((vectorMagnitude velocity _u) toFixed 1),
			getForcedSpeed _u, _u getVariable ["bcombat_debug_danger_state", ""]];
		sleep 0.25;
	};
	_slot set ["reached", _reached];
	_slot set ["left3", parseNumber (([_left3, _u distance2D _dest] select (_left3 < 0)) toFixed 1)];
	_slot set ["end", [currentCommand _u, moveToCompleted _u, moveToFailed _u]];
	_slot set ["trace", _trace];
};

for "_r" from 0 to _roundCount - 1 do {
	private _slots = [];
	private _handles = [];
	{
		private _way = _ways select ((_forEachIndex + _r) mod count _ways);
		private _on = _way in ["bcombat", "bcombat0"];
		missionNamespace setVariable ["bcombat_enable", _on, true];
		private _slot = createHashMapFromArray [["way", _way], ["round", _r], ["lane", _forEachIndex]];
		_slots pushBack _slot;
		// Fresh ground for every lane, inside the 8 km map.
		private _base = [350 + (_forEachIndex mod 4) * 1300, 1750 + _r * 1500 + (floor (_forEachIndex / 4)) * 700, 0];
		// One round's lanes run one after the other: bCombat's switch is machine-wide.
		[_way, _base, _slot] call BCT_attackStopLane;
		diag_log text format ["[zz attackstop] round=%1 lane=%2 way=%3 attack=%4 running=%5 at=%6 reached=%7 left3=%8 end=%9 log=%10 again=%11",
			_r, _forEachIndex, _way, _slot getOrDefault ["attack", false], _slot getOrDefault ["running", false], _slot getOrDefault ["at", []],
			_slot getOrDefault ["reached", "-"], _slot getOrDefault ["left3", -1], _slot getOrDefault ["end", []], _slot getOrDefault ["log", []],
			_slot getOrDefault ["again", ""]];
		[format ["[zz attackstop] trace %1_%2", _r, _forEachIndex], str (_slot getOrDefault ["trace", []])] call BCT_handbackLog;
		[_slot getOrDefault ["items", []]] call BCT_cleanup;
		sleep 1;
	} forEach _ways;
};
missionNamespace setVariable ["bcombat_enable", _was, true];
bcombat_degradation_distance = _saved select 0;
bcombat_danger_max_distance = _saved select 1;
bcombat_allowed_sides = _saved select 2;
bcombat_allow_direct_hop = _saved select 3;
bcombat_allow_smoke_grenades = _saved select 4;
bcombat_allow_halt_cover = _saved select 5;
bcombat_allow_initiative = _saved select 6;
bcombat_cover_mode = _saved select 7;
bcombat_cover_attack_reasserts = _savedReasserts;
