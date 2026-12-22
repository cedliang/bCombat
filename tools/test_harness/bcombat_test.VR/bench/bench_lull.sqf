// A/B benchmark: lulls in a firefight between two fire teams in partial cover.
// Each team of four stands behind a line of low concrete barriers with two tall wall pieces,
// facing the other team across open ground. Nobody has waypoints. Every 0.5 s the bench samples
// each soldier. Metrics per trial, per side ("w" = west, "e" = east):
//   <side>Idle      fraction of living-soldier samples spent idle with knowledge (BCB_isIdleWithKnowledge)
//   <side>MaxIdleS  mean over soldiers of the longest unbroken idle-with-knowledge lull, in seconds
//   <side>Shots     rounds fired per soldier
//   <side>Exposed   fraction of living-soldier samples visible (FIRE LOD) to at least one living enemy
//   <side>FirstShot seconds from the start until the side's first round ("na" if none)
//   <side>Orders, Goals, Repeat, progress, visit
//                   chase issues, distinct XYs per soldier, repeated destinations,
//                   >=0.4 m approach and <=2 m visit before the next issue or censoring
//   <side>living, episodes, calls, requests, scouts, expiry
//                   soldier seconds, sampled lost assignments, attempts, proposals and scout lifecycle
//   <side>hands, active   handbacks and subsequent attack or shot observed within five seconds
//   <side>depart, back, Away
//                   follower excursions beyond 3 m, returns within 3 m in formation for 3 s,
//                   living unresolved excursions at end. Includes starting out of formation.
//                   Both sides use the native formation plan, even with bCombat disabled.
//                   A new group leader censors the excursion. A missing slot breaks the 3 s streak.
//   <side>walkBack  subset of returns with >=3 m net soldier travel since departure
//   <side>forms     sampled formLeader changes, including temporary formation splits
//   <side>tracked, unitM, leadM, slotM
//                   living followers with a valid final sample and mean net displacements (m)
//                   of member, group leader and slot since first valid sample under this leader
//   <side>Alive     soldiers alive at the end (damage scenarios only)
//   <side>IniFire, IniSupp, IniShift, IniHand, IniNone
//                   initiative attempts per soldier by outcome (fire, suppressive burst, peek shift,
//                   handback, nothing viable). Read from bcombat_initiative, so always 0 on builds without it
//   <side>IniExposed fraction of exposed samples spent in an initiative task (task priority 0)
//   <side>Smoke     smoke grenades thrown per soldier
// Search totals per side: living seconds, episodes of assigned hidden contact,
// chase calls/requests/Orders, Goals (distinct per soldier), Repeat (same goal),
// scouts and observed expiry, hands with active ATTACK or a shot within 5 s,
// departures >3 m from slot and sustained 3 s formation returns. Differences
// include deaths and censored observations. Zero opportunities imply no rate.
// In the "vanilla" scenario only west runs bCombat (bcombat_allowed_sides = [west]), so west's
// numbers compare the two builds against an unchanged opponent.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "bench\recovery.sqf";

call compile preprocessFileLineNumbers "bench\search.sqf";
call BCB_startSearch;
call compile preprocessFileLineNumbers "bench\position_trace.sqf";

private _savedDetail = bcombat_degradation_distance;
private _savedDanger = bcombat_danger_max_distance;
private _savedSides = +bcombat_allowed_sides;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;

// [id, window (s), trials, separation (m), combat mode, allow damage, bCombat sides ([] = both)]
call compile preprocessFileLineNumbers "bench\morale.sqf";
private _scenarios = [
	["teams_200m_yellow", 90, 2, 200, "YELLOW", false, []],
	["teams_150m_red", 90, 2, 150, "RED", false, []],
	["vanilla_180m_damage", 120, 2, 180, "YELLOW", true, [west]],
	["opposed_yellow", 75, 2, 165, "YELLOW", true, []],
	["opposed_red", 75, 2, 165, "RED", true, []]
];

private _westClasses = ["B_Soldier_TL_F", "B_Soldier_AR_F", "B_Soldier_F", "B_Soldier_F"];
private _eastClasses = ["O_Soldier_TL_F", "O_Soldier_AR_F", "O_Soldier_F", "O_Soldier_F"];

// Cover line relative to the team's line centre: low barriers plus two tall pieces.
private _coverLine = [
	["Land_CncBarrier_F", -9], ["Land_CncBarrier_F", -3], ["Land_CncBarrier_F", 3], ["Land_CncBarrier_F", 9],
	["Land_CncWall1_F", -6], ["Land_CncWall1_F", 6]
];

{
	_x params ["_name", "_window", "_trials", "_sep", "_mode", "_damage", "_sides"];
	if !([_name] call BCB_runScenario) then { continue; };
	private _trace = _name find "opposed_" == 0;
	private _row = _forEachIndex - ([0,6] select _trace);
	if (_trace) then { call BCB_positionBegin; };
	bcombat_allowed_sides = +_sides;

	call BCB_beginIsolationCheck;
	call BCB_moraleBegin;
	private _cases = [];
	for "_t" from 0 to (_trials - 1) do {
		private _base = [1500 + _t * 3000, 6000 + _row * 900, 0];
		private _objs = [];
		private _teams = [];
		{
			_x params ["_side", "_classes", "_dy", "_dir"];
			private _lineY = (_base select 1) + _dy;
			{
				_x params ["_cls", "_dx"];
				private _o = createVehicle [_cls, [(_base select 0) + _dx, _lineY, 0], [], 0, "CAN_COLLIDE"];
				_o setDir 0;
				_objs pushBack _o;
			} forEach _coverLine;
			private _grp = createGroup [_side, true];
			private _behind = [-5, 5] select (_dy > 0);
			private _units = [];
			{
				private _u = _grp createUnit [_x, [(_base select 0) - 6 + _forEachIndex * 4, _lineY + _behind, 0], [], 0, "NONE"];
				[_u, _t] call BCB_watchTrialUnit;
				_u setDir _dir;
				_u allowFleeing 0;
				if (!_damage) then { _u allowDamage false; };
				_units pushBack _u;
			} forEach _classes;
			_grp setBehaviour "COMBAT";
			_grp setCombatMode _mode;
			_teams pushBack _units;
		} forEach [[west, _westClasses, 0, 0], [east, _eastClasses, _sep, 180]];
		_cases pushBack [_teams select 0, _teams select 1, _objs];
	};

	private _ready = true;
	{
		_x params ["_w", "_e"];
		{
			// Units outside bcombat_allowed_sides never initialise bCombat.
			if (_sides isEqualTo [] || { side _x in _sides }) then {
				if !([_x, 8] call BCT_waitUnitInit) then { _ready = false; };
			};
		} forEach (_w + _e);
	} forEach _cases;
	[_ready, format ["%1: fixture units should initialize", _name]] call BCT_assertTrue;

	BCB_shots = createHashMap;
	BCB_lastShot = createHashMap;
	BCB_smokes = createHashMap;
	private _firstShot = createHashMap;
	{
		_x params ["_w", "_e"];
		{
			[_x] call BCB_trackShots;
			_x addEventHandler ["FiredMan", {
				params ["_who", "", "", "", "_ammo"];
				if ((toLowerANSI _ammo) find "smoke" >= 0) then { BCB_smokes set [netId _who, (BCB_smokes getOrDefault [netId _who, 0]) + 1]; };
			}];
		} forEach (_w + _e);
		// One sighting each way starts contact in every trial at the same moment.
		(leader (_w select 0)) reveal [leader (_e select 0), 1.5];
		(leader (_e select 0)) reveal [leader (_w select 0), 1.5];
	} forEach _cases;

	// Per soldier: [idle seconds, current streak, longest streak, alive samples, exposed samples,
	// exposed samples in an initiative task]
	private _stats = createHashMap;
	// Per soldier: HashMap of initiative attempt time -> action, sampled from bcombat_initiative.
	private _iniLog = createHashMap;
	{
		_x params ["_w", "_e"];
		{ _stats set [netId _x, [0, 0, 0, 0, 0, 0]]; _iniLog set [netId _x, createHashMap]; } forEach (_w + _e);
	} forEach _cases;

	private _t0 = time;
	if (_trace) then {
		{
			_x params ["_w","_e"];
			private _trial = _forEachIndex;
			{
				_x setVariable ["BCB_position",[_name,_trial,_forEachIndex,_t0]];
				_x addEventHandler ["Killed",{
					private _id = (_this select 0) getVariable "BCB_position";
					diag_log format ["[angle killed] %1",[_id,time - (_id select 3)]];
				}];
			} forEach (_w + _e);
		} forEach _cases;
	};
	private _lastSample = _t0;
	while { time - _t0 < _window } do {
		sleep 0.5;
		private _dt = time - _lastSample;
		_lastSample = time;
		{
			_x params ["_w", "_e"];
			private _trial = _forEachIndex;
			{
				_x params ["_mine", "_theirs", "_key"];
				private _fsKey = format ["%1%2", _trial, _key];
				if (isNil { _firstShot get _fsKey } && { (_mine findIf { (BCB_shots getOrDefault [netId _x, 0]) > 0 }) >= 0 }) then {
					_firstShot set [_fsKey, time - _t0];
				};
				_mine call BCB_sampleTrialTargets;
				_mine call BCB_moraleSample;
				private _liveEnemies = _theirs select { alive _x };
				{
					private _u = _x;
					if (alive _u) then {
						[_u,_dt] call BCB_sampleSearch;
						private _st = _stats get (netId _u);
						_st set [3, (_st select 3) + 1];
						private _idleNow = [_u] call BCB_isIdleWithKnowledge;
						if (_idleNow) then {
							_st set [0, (_st select 0) + _dt];
							_st set [1, (_st select 1) + _dt];
							_st set [2, (_st select 2) max (_st select 1)];
						} else {
							_st set [1, 0];
						};
						private _open = (_liveEnemies findIf { [_u, _x] call BCB_isExposed }) >= 0;
						if (_trace) then {
							[_u,_liveEnemies,[1500 + _trial * 3000,6000 + _row * 900,0],_idleNow,_open] call BCB_positionSample;
						};
						if (_open) then {
							_st set [4, (_st select 4) + 1];
							if (((_u getVariable ["bcombat_task", []]) param [2, -99]) isEqualTo 0) then {
								_st set [5, (_st select 5) + 1];
							};
						};
						private _ini = _u getVariable "bcombat_initiative";
						if (!isNil "_ini" && { _ini isEqualType [] } && { count _ini >= 3 }) then {
							(_iniLog get (netId _u)) set [_ini select 0, _ini select 2];
						};
					};
				} forEach _mine;
			} forEach [[_w, _e, "w"], [_e, _w, "e"]];
		} forEach _cases;
	};

	{
		_x params ["_w", "_e", "_objs"];
		private _trial = _forEachIndex;
		private _pairs = [];
		{
			_x params ["_units", "_key"];
			private _idle = 0;
			private _alive = 0;
			private _exposed = 0;
			private _maxIdle = 0;
			private _shots = 0;
			private _iniExposed = 0;
			private _smokes = 0;
			private _iniCounts = createHashMapFromArray [["fire", 0], ["suppress", 0], ["shift", 0], ["handback", 0], ["", 0]];
			{
				(_stats get (netId _x)) params ["_idleS", "", "_maxS", "_aliveN", "_expN", "_iniExpN"];
				_idle = _idle + (_idleS / 0.5);
				_alive = _alive + _aliveN;
				_exposed = _exposed + _expN;
				_iniExposed = _iniExposed + _iniExpN;
				_maxIdle = _maxIdle + _maxS;
				_shots = _shots + (BCB_shots getOrDefault [netId _x, 0]);
				_smokes = _smokes + (BCB_smokes getOrDefault [netId _x, 0]);
				{ _iniCounts set [_y, (_iniCounts getOrDefault [_y, 0]) + 1]; } forEach (_iniLog get (netId _x));
			} forEach _units;
			private _n = count _units;
			private _fs = _firstShot get (format ["%1%2", _trial, _key]);
			_pairs append [
				[_key + "Idle", ((_idle / (_alive max 1)) min 1) toFixed 2],
				[_key + "MaxIdleS", (_maxIdle / _n) toFixed 1],
				[_key + "Shots", (_shots / _n) toFixed 1],
				[_key + "Exposed", (_exposed / (_alive max 1)) toFixed 2],
				[_key + "FirstShot", if (isNil "_fs") then { "na" } else { _fs toFixed 1 }],
				[_key + "IniFire", ((_iniCounts get "fire") / _n) toFixed 2],
				[_key + "IniSupp", ((_iniCounts get "suppress") / _n) toFixed 2],
				[_key + "IniShift", ((_iniCounts get "shift") / _n) toFixed 2],
				[_key + "IniHand", ((_iniCounts get "handback") / _n) toFixed 2],
				[_key + "IniNone", ((_iniCounts get "") / _n) toFixed 2],
				[_key + "IniExposed", (_iniExposed / (_exposed max 1)) toFixed 2],
				[_key + "Smoke", (_smokes / _n) toFixed 2]
			];
			_pairs append ([_units,_key] call BCB_searchPairs);
			if (_damage) then {
				_pairs pushBack [_key + "Alive", { alive _x } count _units];
			};
		} forEach [[_w, "w"], [_e, "e"]];
		[_name, _trial, _pairs] call BCB_emit;

		[_w + _e] call BCT_cleanup;
		{ deleteVehicle _x; } forEach _objs;
	} forEach _cases;
	if (_trace) then { call BCB_positionEnd; };
	call BCB_moraleEnd;
	[_name] call BCB_endIsolationCheck;
	sleep 0.5;
} forEach _scenarios;

call BCB_stopSearch;
BCB_shots = nil;
BCB_smokes = nil;
BCB_lastShot = nil;
bcombat_allowed_sides = _savedSides;
bcombat_degradation_distance = _savedDetail;
bcombat_danger_max_distance = _savedDanger;
bcombat_player_positions_until = -1;
