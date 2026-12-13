// A/B benchmark: a squad advancing into contact (fire pauses).
// A six-man west squad (leader, MG, four riflemen) walks to a MOVE waypoint 400 m north, past scattered low
// barriers and two tall wall pieces. A three-man east fire team holds behind low barriers 200 m ahead and fires
// back. Both teams run bCombat. Every 0.5 s the bench samples each west soldier. Metrics per trial:
//   wAdvance   mean distance gained toward the waypoint per west soldier, in metres
//   wLeadAdv   the leader's distance gained
//   wStill     fraction of living-soldier samples standing still (below 0.3 m/s)
//   wPaused    fraction of living-soldier samples in a bCombat fire pause (bcombat_fire_stopped)
//   wShots     rounds fired per west soldier
//   wExposed   fraction of living-soldier samples visible (FIRE LOD) to at least one living east soldier
//   wExpStill  fraction of living-soldier samples exposed and standing still: stopped in the open
//   wIdle      fraction of living-soldier samples idle with knowledge (BCB_isIdleWithKnowledge)
//   wSlotGap   mean distance (m) of a living member (not the leader) from its formation slot
//   wSlotFar   fraction of those member samples more than 20 m from the slot
//   wScreened  share of living samples with live opposition unexposed for at least 3 s
//   wReleases, wResumed  observed move claim ends and those followed by >=3 m north
//              before a new claim, death or cutoff. Includes short censored opportunities.
//   NORMAL without damage adds 50 s without opposition AFTER scoring the original 75 s.
//   wCutStill, wStillTen  stationary soldiers at cutoff and those subsequently gaining 10 m north
//   wTen, wTenS, wAfter   soldiers gaining 10 m, mean time among successes and final mean
//              northward gain across all six, relative to individual positions at cutoff
//   eShots     rounds fired per east soldier
//   wAlive, eAlive  soldiers alive at the end (damage scenario only)
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "bench\recovery.sqf";

private _savedDetail = bcombat_degradation_distance;
private _savedDanger = bcombat_danger_max_distance;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;

// [id, total window (s), trials, west speed mode, allow damage, optional recovery window (s)]
private _scenarios = [
	["advance_normal", 125, 2, "NORMAL", false, 50],
	["advance_limited", 75, 2, "LIMITED", false],
	["advance_full", 75, 2, "FULL", false],
	["advance_normal_damage", 90, 2, "NORMAL", true]
];

private _westClasses = ["B_Soldier_TL_F", "B_Soldier_AR_F", "B_Soldier_F", "B_Soldier_F", "B_Soldier_F", "B_Soldier_F"];
private _eastClasses = ["O_Soldier_F", "O_Soldier_F", "O_Soldier_F"];
// Scattered cover on the route, relative to the squad's start: [class, dx, dy].
private _routeCover = [
	["Land_CncBarrier_F", -12, 45], ["Land_CncBarrier_F", 9, 70], ["Land_CncWall1_F", -2, 85],
	["Land_CncBarrier_F", 14, 105], ["Land_CncBarrier_F", -9, 120], ["Land_CncWall1_F", 5, 140]
];
// The fire team's line, 200 m ahead.
private _eastLine = [["Land_CncBarrier_F", -8], ["Land_CncBarrier_F", 0], ["Land_CncBarrier_F", 8]];
private _goalDy = 400;

{
	_x params ["_name", "_window", "_trials", "_speedMode", "_damage", ["_tail", 0]];
	if !([_name] call BCB_runScenario) then { continue; };
	private _row = _forEachIndex;

	call BCB_beginIsolationCheck;
	private _cases = [];
	for "_t" from 0 to (_trials - 1) do {
		private _base = [1200 + _t * 3000, 1800 + _row * 1300, 0];
		private _objs = [];
		{
			_x params ["_cls", "_dx", "_dy"];
			private _o = createVehicle [_cls, _base vectorAdd [_dx, _dy, 0], [], 0, "CAN_COLLIDE"];
			_o setDir 0;
			_objs pushBack _o;
		} forEach _routeCover;
		{
			_x params ["_cls", "_dx"];
			private _o = createVehicle [_cls, _base vectorAdd [_dx, 200, 0], [], 0, "CAN_COLLIDE"];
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
		_wGrp setBehaviour "AWARE";
		_wGrp setCombatMode "YELLOW";
		_wGrp setSpeedMode _speedMode;
		private _wp = _wGrp addWaypoint [_base vectorAdd [0, _goalDy, 0], 0];
		_wp setWaypointType "MOVE";

		private _eGrp = createGroup [east, true];
		private _e = [];
		{
			private _u = _eGrp createUnit [_x, _base vectorAdd [_forEachIndex * 8 - 8, 204, 0], [], 0, "NONE"];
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
	// Per west soldier: [alive samples, still, paused, exposed, exposed and still, idle, member samples with a slot,
	// summed slot gap, samples more than 20 m from the slot]
	private _stats = createHashMap;
	private _startY = createHashMap;
	{
		_x params ["_w", "_e"];
		{ [_x] call BCB_trackShots; } forEach (_w + _e);
		// One sighting each way starts contact in every trial at the same moment. Without it a squad walking at
		// LIMITED pace was rarely spotted, and its scenario had no fight to measure.
		(leader (_w select 0)) reveal [leader (_e select 0), 1.5];
		(leader (_e select 0)) reveal [leader (_w select 0), 1.5];
		{
			_stats set [netId _x, [0, 0, 0, 0, 0, 0, 0, 0, 0]];
			_startY set [netId _x, (getPosATL _x) select 1];
		} forEach _w;
	} forEach _cases;

	private _t0 = time;
	while { time - _t0 < _window - _tail } do {
		sleep 0.5;
		{
			_x params ["_w", "_e"];
			(_w + _e) call BCB_sampleTrialTargets;
			private _liveEast = _e select { alive _x };
			{
				private _u = _x;
				if (alive _u) then {
					private _st = _stats get (netId _u);
					private _still = vectorMagnitude (velocity _u) < 0.3;
					private _exposed = (_liveEast findIf { [_u, _x] call BCB_isExposed }) >= 0;
					[_u, [_u, "move"] call bcombat_fnc_owner_holds, _liveEast isNotEqualTo [], _exposed, time] call BCB_sampleAdvance;
					_st set [0, (_st select 0) + 1];
					if (_still) then { _st set [1, (_st select 1) + 1]; };
					if (_u getVariable ["bcombat_fire_stopped", false]) then { _st set [2, (_st select 2) + 1]; };
					if (_exposed) then { _st set [3, (_st select 3) + 1]; };
					if (_exposed && { _still }) then { _st set [4, (_st select 4) + 1]; };
					if ([_u] call BCB_isIdleWithKnowledge) then { _st set [5, (_st select 5) + 1]; };
					private _slot = if (_u == leader _u) then { [] } else { formationPosition _u };
					if (count _slot >= 2) then {
						private _gap = _u distance2D _slot;
						_st set [6, (_st select 6) + 1];
						_st set [7, (_st select 7) + _gap];
						if (_gap > 20) then { _st set [8, (_st select 8) + 1]; };
					};
				};
			} forEach _w;
		} forEach _cases;
	};

	{
		_x params ["_w", "_e", "_objs", "_base"];
		private _case = _x;
		private _opposed = 0;
		private _screened = 0;
		private _releases = 0;
		private _resumed = 0;
		private _sum = [0, 0, 0, 0, 0, 0, 0, 0, 0];
		private _adv = 0;
		private _wShots = 0;
		{
			private _st = _stats get (netId _x);
			{ _sum set [_forEachIndex, (_sum select _forEachIndex) + _x]; } forEach _st;
			_opposed = _opposed + (_x getVariable ["BCB_opposed", 0]);
			_screened = _screened + (_x getVariable ["BCB_screened", 0]);
			_releases = _releases + (_x getVariable ["BCB_releases", 0]);
			_resumed = _resumed + (_x getVariable ["BCB_resumed", 0]);
			_adv = _adv + (((getPosATL _x) select 1) - (_startY get (netId _x)));
			_wShots = _wShots + (BCB_shots getOrDefault [netId _x, 0]);
		} forEach _w;
		private _eShots = 0;
		{ _eShots = _eShots + (BCB_shots getOrDefault [netId _x, 0]); } forEach _e;
		private _ldr = _w select 0;
		private _n = (_sum select 0) max 1;
		private _nSlot = (_sum select 6) max 1;
		private _pairs = [
			["wAdvance", (_adv / count _w) toFixed 1],
			["wLeadAdv", (((getPosATL _ldr) select 1) - (_startY get (netId _ldr))) toFixed 1],
			["wStill", ((_sum select 1) / _n) toFixed 2],
			["wPaused", ((_sum select 2) / _n) toFixed 2],
			["wShots", (_wShots / count _w) toFixed 1],
			["wExposed", ((_sum select 3) / _n) toFixed 2],
			["wExpStill", ((_sum select 4) / _n) toFixed 2],
			["wIdle", ((_sum select 5) / _n) toFixed 2],
			["wSlotGap", ((_sum select 7) / _nSlot) toFixed 1],
			["wSlotFar", ((_sum select 8) / _nSlot) toFixed 2],
			["wScreened", if (_opposed == 0) then { "na" } else { (_screened / _opposed) toFixed 2 }],
			["wReleases", _releases], ["wResumed", _resumed],
			["eShots", (_eShots / count _e) toFixed 1]
		];
		if (_damage) then {
			_pairs pushBack ["wAlive", { alive _x } count _w];
			_pairs pushBack ["eAlive", { alive _x } count _e];
		};
		_case pushBack _pairs;
	} forEach _cases;
	if (_tail > 0) then { [_cases, _tail] call BCB_afterContact };
	{
		_x params ["_w", "_e", "_objs", "", "_pairs"];
		[_name, _forEachIndex, _pairs] call BCB_emit;
		[_w + _e] call BCT_cleanup;
		{ deleteVehicle _x; } forEach _objs;
	} forEach _cases;
	[_name] call BCB_endIsolationCheck;
	sleep 0.5;
} forEach _scenarios;

BCB_shots = nil;
BCB_lastShot = nil;
bcombat_degradation_distance = _savedDetail;
bcombat_danger_max_distance = _savedDanger;
bcombat_player_positions_until = -1;
