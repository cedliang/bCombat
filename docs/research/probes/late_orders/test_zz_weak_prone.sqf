// Weak prone probe: does a soldier told to lie down with setUnitPosWeak "Down" stay down, and does his pose decide
// between "fire" and "suppress" in test_initiative's low-barrier fixture?
//
// Six lanes of each way, side by side and 700 m apart. The subject knows an unarmed, frozen enemy 80 m north, stands
// 1.2 m behind a 0.78 m barrier and is told to lie down as the test does it. bCombat is scoped to west.
//   blue    west, BLUE, as in the test's case 1 and its lock control
//   attack  west, PATH off, RED and doTarget once he lies, as in the test's case 5
//   bluex, attackx  the same on independent, outside bCombat's scope and with its danger FSM off
//   try1, try5            west: the test's own steps and one decision, for case 1 and case 5
//   try1wait, try5wait    the same, with bCombat's next look at his stance put off (bcombat_suppression_stance_wait)
//   try1lock, try5lock    the same with the SUPPRESSION lock, which takes his stance out of bCombat's hands
// The try ways log the decision and the pose it was taken in. The others, for 30 s every 0.1 s: his pose, unitPos, command and whether the burst line over the barrier is open from it.
private _saved = [bcombat_degradation_distance, bcombat_allow_initiative, +bcombat_allowed_sides];
private _friends = [independent getFriend east, east getFriend independent, independent getFriend west, west getFriend independent];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_allowed_sides = [west];
independent setFriend [east, 0];
east setFriend [independent, 0];
independent setFriend [west, 1];
west setFriend [independent, 1];

private _ways = missionNamespace getVariable ["BCT_proneWays", ["blue", "attack", "bluex", "attackx"]];
(call compile preprocessFileLineNumbers "tests\initiative_helpers.sqf") params ["_iniMake", "_iniQuiet", "_iniTry"];
BCT_proneQuiet = _iniQuiet;
BCT_proneTry = _iniTry;

BCT_proneLane = {
	params ["_way", "_base", "_slot"];
	private _plain = _way in ["bluex", "attackx"];
	private _u = [[west, independent] select _plain, _base vectorAdd [0, -1.2, 0]] call BCT_spawnUnit;
	private _t = [east, _base vectorAdd [0, 80, 0]] call BCT_spawnUnit;
	_slot set ["items", [_u, _t]];
	_t allowDamage false;
	_t disableAI "ALL";
	removeAllWeapons _t;
	_u allowDamage false;
	_u allowFleeing 0;
	_u disableAI "AUTOCOMBAT";
	if (_plain) then { _u disableAI "FSM"; };
	_u setDir 0;
	(group _u) setBehaviour "COMBAT";
	(group _u) setCombatMode "BLUE";
	[_u, 8] call BCT_waitUnitInit;
	_u reveal [_t, 4];
	[{ ((_u targetKnowledge _t) select 2) >= 0 }, 6, 0.1] call BCT_waitUntil;
	private _wall = createVehicle ["Land_CncBarrier_F", _base, [], 0, "CAN_COLLIDE"];
	_wall setDir 0;
	(_slot get "items") pushBack _wall;
	private _attack = _way in ["attack", "attackx"];
	if (_attack) then { _u disableAI "PATH"; };
	private _case5 = (_way select [0, 4]) == "try5";
	if (_case5) then { _u disableAI "PATH"; };
	private _t0 = time;
	if ("wait" in _way) then { _u setVariable ["bcombat_suppression_stance_wait", time + 60]; };
	if ("lock" in _way) then {
		_u disableAI "SUPPRESSION";
		[{ !(_u getVariable ["bcombat_suppression_active", false]) }, 3, 0.05] call BCT_waitUntil;
	};
	_u setUnitPosWeak "Down";
	if (!_plain) then { _u setVariable ["bcombat_stance", "Down"]; };
	_slot set ["prone", [{ stance _u == "PRONE" }, 6, 0.1] call BCT_waitUntil];
	[{ unitReady _u && { vectorMagnitude velocity _u < 0.1 } }, 6, 0.1] call BCT_waitUntil;
	if ((_way select [0, 3]) == "try") exitWith {
		private _res = "not_ready";
		private _pose = "";
		private _why = [];
		// What the offer reads, for a decision that comes back other than "fire".
		private _reads = {
			private _raw = _u targetKnowledge _t;
			private _point = AGLToASL (_u getHideFrom _t);
			[["peeks", ([_u] call bcombat_fnc_cover_peek_stances) apply { _x select 0 }], ["fix", ([_u, _raw, time] call bcombat_fnc_sight_fix) isNotEqualTo []],
				["seen", parseNumber ((time - (_raw select 2)) toFixed 1)], ["line", [_u, _point, _t] call bcombat_fnc_initiative_burst_line_open],
				["speed", parseNumber ((vectorMagnitude velocity _u) toFixed 2)], ["command", currentCommand _u], ["ready", unitReady _u]]
		};
		private _iniQuiet = BCT_proneQuiet;
		_u setVariable ["BCT_mode", ["YELLOW", "RED"] select _case5];
		if (_case5) then {
			(group _u) setCombatMode "RED";
			_u doTarget _t;
			private _deadline = time + 10;
			waitUntil {
				sleep 0.1;
				isNil {
					if (currentCommand _u == "ATTACK" && { vectorMagnitude velocity _u < 0.5 } && { !([_u] call bcombat_fnc_has_task) }) then {
						[_u] call BCT_proneQuiet;
						_pose = stance _u;
						_why = call _reads;
						_res = [_u, _t, true] call BCT_proneTry;
					};
				};
				(group _u) setCombatMode "RED";
				_res != "not_ready" || { time > _deadline }
			};
		} else {
			[_u] call BCT_proneQuiet;
			isNil { _pose = stance _u; _why = call _reads; _res = [_u, _t] call BCT_proneTry; };
		};
		_slot set ["result", [["decision", _res], ["pose", _pose], ["after", parseNumber ((time - _t0) toFixed 1)],
			["why", _why], ["stance timeout", parseNumber (((_u getVariable ["bcombat_suppression_timeout_max", time]) - time) toFixed 1)]]];
	};
	private _ready = parseNumber ((time - _t0) toFixed 1);
	if (_attack) then { (group _u) setCombatMode "RED"; _u doTarget _t; };
	private _changes = [];
	private _last = [];
	private _table = createHashMap;
	private _until = time + 30;
	while { time < _until } do {
		private _point = AGLToASL (_u getHideFrom _t);
		private _open = [_u, _point, _t] call bcombat_fnc_initiative_burst_line_open;
		private _now = [stance _u, unitPos _u, currentCommand _u, _u getVariable ["bcombat_stance", ""]];
		if (_now isNotEqualTo _last) then { _changes pushBack ([parseNumber ((time - _t0) toFixed 1)] + _now); _last = _now; };
		private _key = format ["%1 %2", stance _u, _open];
		_table set [_key, (_table getOrDefault [_key, 0]) + 1];
		sleep 0.1;
	};
	_slot set ["result", [["ready", _ready], ["changes", _changes], ["pose and open line", _table]]];
};

private _slots = [];
private _handles = [];
{
	private _way = _x;
	private _row = _forEachIndex;
	for "_i" from 0 to 5 do {
		private _slot = createHashMapFromArray [["way", _way], ["lane", _row * 6 + _i]];
		_slots pushBack _slot;
		_handles pushBack ([_way, [900 + _i * 700, 900 + _row * 700, 0], _slot] spawn BCT_proneLane);
	};
} forEach _ways;
waitUntil { sleep 0.5; _handles findIf { !scriptDone _x } < 0 };
{
	diag_log text format ["[zz prone] lane=%1 way=%2 prone=%3 result=%4", _x get "lane", _x get "way", _x getOrDefault ["prone", false], _x getOrDefault ["result", []]];
	[_x getOrDefault ["items", []]] call BCT_cleanup;
} forEach _slots;
BCT_proneLane = nil;
BCT_proneQuiet = nil;
BCT_proneTry = nil;

independent setFriend [east, _friends select 0];
east setFriend [independent, _friends select 1];
independent setFriend [west, _friends select 2];
west setFriend [independent, _friends select 3];
bcombat_degradation_distance = _saved select 0;
bcombat_allow_initiative = _saved select 1;
bcombat_allowed_sides = _saved select 2;
bcombat_player_positions_until = -1;
