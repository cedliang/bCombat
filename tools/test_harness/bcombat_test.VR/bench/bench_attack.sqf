// A/B benchmark: a RED squad's engine attack into a dug-in fire team (cover under an engine attack).
// A six-man west squad (leader, MG, four riflemen) in COMBAT/RED with no waypoint faces a four-man east fire team
// behind low barriers 180 m north (attack_red_heavy: six men, three of them automatic riflemen, 120 m north).
// Contact is revealed both ways at the start, so the engine's own ATTACK drives the west squad. Scattered low
// barriers and two tall wall pieces lie between. Both teams run bCombat. Every 0.5 s the bench samples each west
// soldier. Metrics per trial:
//   wAdvance   mean distance gained toward the fire team per west soldier, in metres
//   wAttack    fraction of living-soldier samples under an engine ATTACK command
//   wExposed   fraction of living-soldier samples visible (FIRE LOD) to at least one living east soldier
//   wAtkExpSt  fraction of living-soldier samples under ATTACK, exposed and standing still: a stalled attack in the open
//   wIdle      fraction of living-soldier samples idle with knowledge (BCB_isIdleWithKnowledge)
//   wCovMove   cover moves requested per west soldier (decision log "requested")
//   wCovArr    cover moves that arrived (decision log "holding" or "arrived") per west soldier
//   wCovRepl   cover moves abandoned as "order replaced" per west soldier
//   wCovLost   cover moves abandoned short of the spot (BCB_traceLostReasons: fell short, timed out, not reached,
//              dragged off) per west soldier: mostly the engine ATTACK winning the tug-of-war over a cover moveTo
//   wLostShare lost cover moves as a fraction of lost plus arrived ones, from the cover move tracer
//              (BCB_traceMoves); "na" when no move ended either way
//   wLostSec   seconds per west soldier spent in cover moves that were lost
//   wDragSec   seconds per west soldier spent in lost cover moves after the soldier had been pulled
//              BCB_traceDragDist m further from the spot than the closest he came: the time a lost move
//              still held him once the drag showed
//   wDecPress  cover decisions that chose to press on, per west soldier (0 on builds without)
//   wDecCover  cover decisions that chose a cover move, per west soldier
//   wIdleHold  fraction of living-soldier samples idle (as wIdle) while holding cover after a cover move
//   wNoCmd     fraction of living-soldier samples with no command at all (currentCommand ""): neither an ATTACK nor
//              a move nor a STOP, so following the formation, or out of the attack after a cover hold
//   wAlert     mean alertness (bcombat_fnc_alertness) over living-soldier samples
//   wShots     rounds fired per west soldier
//   eShots     rounds fired per east soldier
//   wSupHigh   fraction of living-soldier samples with suppression at or above 65, the level where the cover
//              decision's pressure is full and any cover found beats pressing on
//   wAlive, eAlive  soldiers alive at the end (damage scenarios only)
call compile preprocessFileLineNumbers "bench\helpers.sqf";

private _savedDetail = bcombat_degradation_distance;
private _savedDanger = bcombat_danger_max_distance;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;

// [id, window (s), trials, allow damage, heavy fire]. Heavy fire: a six-man east team with three automatic riflemen,
// 120 m off instead of 180, so the attackers come under heavy suppression.
call compile preprocessFileLineNumbers "bench\morale.sqf";
private _scenarios = [
	["attack_red", 90, 2, false, false],
	["attack_red_damage", 90, 2, true, false],
	["attack_red_heavy", 90, 2, true, true]
];

private _westClasses = ["B_Soldier_TL_F", "B_Soldier_AR_F", "B_Soldier_F", "B_Soldier_F", "B_Soldier_F", "B_Soldier_F"];
private _eastLight = ["O_Soldier_TL_F", "O_Soldier_AR_F", "O_Soldier_F", "O_Soldier_F"];
private _eastHeavy = ["O_Soldier_TL_F", "O_Soldier_AR_F", "O_Soldier_AR_F", "O_Soldier_AR_F", "O_Soldier_F", "O_Soldier_F"];
// Scattered cover between the lines, relative to the squad's start: [class, dx, dy].
private _fieldCover = [
	["Land_CncBarrier_F", -14, 25], ["Land_CncBarrier_F", 6, 30], ["Land_CncWall1_F", -4, 50],
	["Land_CncBarrier_F", 16, 60], ["Land_CncBarrier_F", -10, 80], ["Land_CncWall1_F", 8, 95],
	["Land_CncBarrier_F", -2, 115]
];
private _eastLine = [["Land_CncBarrier_F", -9], ["Land_CncBarrier_F", -3], ["Land_CncBarrier_F", 3], ["Land_CncBarrier_F", 9]];

{
	_x params ["_name", "_window", "_trials", "_damage", "_heavy"];
	private _eastClasses = [_eastLight, _eastHeavy] select _heavy;
	private _eastDy = [180, 120] select _heavy;
	if !([_name] call BCB_runScenario) then { continue; };
	private _row = _forEachIndex;

	call BCB_beginIsolationCheck;
	call BCB_moraleBegin;
	private _cases = [];
	for "_t" from 0 to (_trials - 1) do {
		private _base = [1400 + _t * 3000, 4400 + _row * 900, 0];
		private _objs = [];
		{
			_x params ["_cls", "_dx", "_dy"];
			private _o = createVehicle [_cls, _base vectorAdd [_dx, _dy, 0], [], 0, "CAN_COLLIDE"];
			_o setDir 0;
			_objs pushBack _o;
		} forEach _fieldCover;
		{
			_x params ["_cls", "_dx"];
			private _o = createVehicle [_cls, _base vectorAdd [_dx, _eastDy - 3, 0], [], 0, "CAN_COLLIDE"];
			_o setDir 0;
			_objs pushBack _o;
		} forEach _eastLine;

		private _wGrp = createGroup [west, true];
		private _w = [];
		{
			private _u = _wGrp createUnit [_x, _base vectorAdd [_forEachIndex * 4 - 10, 0, 0], [], 0, "NONE"];
			[_u, _t] call BCB_watchTrialUnit;
			_u setDir 0;
			_u allowFleeing 0;
			if (!_damage) then { _u allowDamage false; };
			_w pushBack _u;
		} forEach _westClasses;
		_wGrp setBehaviour "COMBAT";
		_wGrp setCombatMode "RED";

		private _eGrp = createGroup [east, true];
		private _e = [];
		{
			private _u = _eGrp createUnit [_x, _base vectorAdd [(_forEachIndex - (count _eastClasses - 1) / 2) * 6, _eastDy, 0], [], 0, "NONE"];
			[_u, _t] call BCB_watchTrialUnit;
			_u setDir 180;
			_u allowFleeing 0;
			// The fire team holds its line: the mission's own lock, which bCombat respects.
			_u disableAI "PATH";
			if (!_damage) then { _u allowDamage false; };
			_e pushBack _u;
		} forEach _eastClasses;
		_eGrp setBehaviour "COMBAT";
		_eGrp setCombatMode "YELLOW";
		_cases pushBack [_w, _e, _objs, _base];
	};

	private _ready = true;
	{
		_x params ["_w", "_e"];
		{ if !([_x, 8] call BCT_waitUnitInit) then { _ready = false; }; } forEach (_w + _e);
	} forEach _cases;
	[_ready, format ["%1: fixture units should initialize", _name]] call BCT_assertTrue;

	BCB_shots = createHashMap;
	BCB_lastShot = createHashMap;
	// Per west soldier: [alive samples, attack, exposed, attack+exposed+still, idle, cover moves, arrivals, replaced, lost,
	// press decisions, cover decisions, no command, idle in a cover hold, suppression at or above 65, alertness sum]
	private _stats = createHashMap;
	private _startY = createHashMap;
	private _logSeen = createHashMap;
	{
		_x params ["_w", "_e"];
		{ [_x] call BCB_trackShots; } forEach (_w + _e);
		{ _x reveal [leader (_e select 0), 2]; } forEach _w;
		{ _x reveal [leader (_w select 0), 2]; } forEach _e;
		{
			_stats set [netId _x, [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]];
			_x setVariable ["bcombat_bench_dec", -1];
			_startY set [netId _x, (getPosATL _x) select 1];
			_logSeen set [netId _x, time];
		} forEach _w;
	} forEach _cases;

	BCB_traceStop = false;
	BCB_traceStats = createHashMap;
	private _tracers = [];
	{ _tracers pushBack ([_x select 0, format ["%1/%2", _name, _forEachIndex], _heavy] spawn BCB_traceMoves); } forEach _cases;
	private _t0 = time;
	while { time - _t0 < _window } do {
		sleep 0.5;
		{
			_x params ["_w", "_e"];
			(_w + _e) call BCB_sampleTrialTargets;
			(_w + _e) call BCB_moraleSample;
			private _liveEast = _e select { alive _x };
			{
				private _u = _x;
				private _st = _stats get (netId _u);
				// New decision-log entries since the last sample (the log is capped, so read it as it grows).
				private _since = _logSeen get (netId _u);
				private _log = (_u getVariable ["bcombat_owner_log", []]) select { (_x select 0) > _since && { (_x select 1) == "cover" } };
				if (_log isNotEqualTo []) then {
					_logSeen set [netId _u, (_log select -1) select 0];
					{
						_x params ["", "", "_phase", "", "", "_reason"];
						if (_phase == "requested") then { _st set [5, (_st select 5) + 1]; };
						if (_phase in ["holding", "arrived"]) then { _st set [6, (_st select 6) + 1]; };
						if (_phase == "abandoned" && { _reason == "order replaced" }) then { _st set [7, (_st select 7) + 1]; };
						if (_phase == "abandoned" && { _reason in BCB_traceLostReasons }) then { _st set [8, (_st select 8) + 1]; };
					} forEach _log;
				};
				(_u getVariable ["bcombat_cover_decision", []]) params [["_decT", -1], ["_decWin", ""]];
				if (_decT > (_u getVariable ["bcombat_bench_dec", -1])) then {
					_u setVariable ["bcombat_bench_dec", _decT];
					if (_decWin == "press") then { _st set [9, (_st select 9) + 1]; };
					if (_decWin == "cover") then { _st set [10, (_st select 10) + 1]; };
				};
				if (alive _u) then {
					if (currentCommand _u == "") then { _st set [11, (_st select 11) + 1]; };
					private _still = vectorMagnitude (velocity _u) < 0.3;
					private _attack = currentCommand _u in ["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"];
					private _exposed = (_liveEast findIf { [_u, _x] call BCB_isExposed }) >= 0;
					_st set [0, (_st select 0) + 1];
					if ((_u getVariable ["bcombat_suppression_level", 0]) >= 65) then { _st set [13, (_st select 13) + 1]; };
					_st set [14, (_st select 14) + ([_u] call bcombat_fnc_alertness)];
					if (_attack) then { _st set [1, (_st select 1) + 1]; };
					if (_exposed) then { _st set [2, (_st select 2) + 1]; };
					if (_attack && { _exposed } && { _still }) then { _st set [3, (_st select 3) + 1]; };
					if ([_u] call BCB_isIdleWithKnowledge) then {
						_st set [4, (_st select 4) + 1];
						if (!isNil "bcombat_fnc_cover_hold" && { ([_u] call bcombat_fnc_cover_hold) isNotEqualTo [] }) then { _st set [12, (_st select 12) + 1]; };
					};
				};
			} forEach _w;
		} forEach _cases;
	};

	BCB_traceStop = true;
	waitUntil { sleep 0.1; (_tracers findIf { !scriptDone _x }) < 0 };
	{
		_x params ["_w", "_e", "_objs", "_base"];
		private _trial = _forEachIndex;
		private _sum = [0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0];
		private _adv = 0;
		private _wShots = 0;
		{
			private _st = _stats get (netId _x);
			{ _sum set [_forEachIndex, (_sum select _forEachIndex) + _x]; } forEach _st;
			_adv = _adv + (((getPosATL _x) select 1) - (_startY get (netId _x)));
			_wShots = _wShots + (BCB_shots getOrDefault [netId _x, 0]);
		} forEach _w;
		private _tr = [0, 0, 0, 0];
		{
			private _ts = BCB_traceStats getOrDefault [netId _x, [0, 0, 0, 0]];
			{ _tr set [_forEachIndex, (_tr select _forEachIndex) + _x]; } forEach _ts;
		} forEach _w;
		private _eShots = 0;
		{ _eShots = _eShots + (BCB_shots getOrDefault [netId _x, 0]); } forEach _e;
		private _n = (_sum select 0) max 1;
		private _nw = count _w;
		private _pairs = [
			["wAdvance", (_adv / _nw) toFixed 1],
			["wAttack", ((_sum select 1) / _n) toFixed 2],
			["wExposed", ((_sum select 2) / _n) toFixed 2],
			["wAtkExpSt", ((_sum select 3) / _n) toFixed 2],
			["wIdle", ((_sum select 4) / _n) toFixed 2],
			["wCovMove", ((_sum select 5) / _nw) toFixed 2],
			["wCovArr", ((_sum select 6) / _nw) toFixed 2],
			["wCovRepl", ((_sum select 7) / _nw) toFixed 2],
			["wCovLost", ((_sum select 8) / _nw) toFixed 2],
			["wDecPress", ((_sum select 9) / _nw) toFixed 2],
			["wDecCover", ((_sum select 10) / _nw) toFixed 2],
			["wNoCmd", ((_sum select 11) / _n) toFixed 2],
			["wIdleHold", ((_sum select 12) / _n) toFixed 2],
			["wAlert", ((_sum select 14) / _n) toFixed 1],
			["wSupHigh", ((_sum select 13) / _n) toFixed 2],
			["wLostShare", if ((_tr select 0) + (_tr select 1) > 0) then { ((_tr select 1) / ((_tr select 0) + (_tr select 1))) toFixed 2 } else { "na" }],
			["wLostSec", ((_tr select 2) / _nw) toFixed 1],
			["wDragSec", ((_tr select 3) / _nw) toFixed 1],
			["wShots", (_wShots / _nw) toFixed 1],
			["eShots", (_eShots / count _e) toFixed 1]
		];
		if (_damage) then {
			_pairs pushBack ["wAlive", { alive _x } count _w];
			_pairs pushBack ["eAlive", { alive _x } count _e];
		};
		[_name, _trial, _pairs] call BCB_emit;

		[_w + _e] call BCT_cleanup;
		{ deleteVehicle _x; } forEach _objs;
	} forEach _cases;
	call BCB_moraleEnd;
	[_name] call BCB_endIsolationCheck;
	sleep 0.5;
} forEach _scenarios;

BCB_shots = nil;
BCB_lastShot = nil;
BCB_traceStats = nil;
bcombat_degradation_distance = _savedDetail;
bcombat_danger_max_distance = _savedDanger;
bcombat_player_positions_until = -1;
