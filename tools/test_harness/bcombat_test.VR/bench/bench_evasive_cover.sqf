// A/B benchmark: how soldiers react to close fire near a wall or a low barrier.
// Every scenario runs its trials side by side, applies the same stimulus to each trial,
// then samples exposure every 0.1 s. Metrics per trial:
//   coverTask    1 if a bCombat move-to-cover task was ever active
//   protected    1 if the soldier was ever shielded from the shooter
//   tProtected   seconds from the stimulus until first shielded ("na" if never)
//   exposedFrac  fraction of samples with the soldier exposed
//   proneFrac    fraction of samples spent prone
//   endExposed   1 if exposed at the end of the window
//   moved        metres moved from the start position
//   fireTask     1 if a bCombat fire task was ever active
//   reachedOrder 1 if an ordered move reached its destination (ordered scenarios only). The order into shelter
//                ends about where the cover move stops, so there it mostly measures that stop; the order past
//                shelter lies 6 m beyond the wall and needs the order resumed after the hold
//   shotsSubject / shotsShooter  rounds fired (live scenarios only)
//   idleS / maxIdleS  seconds the subject spent idle with knowledge of the shooter, in total and in
//                the longest unbroken lull (live scenarios only; see BCB_isIdleWithKnowledge)
//   endStance    stance at the end of the window
//   burst rows also count adapter calls, collections, rankings, Fight rankings and engagement checks per trial.
call compile preprocessFileLineNumbers "bench\helpers.sqf";

private _savedDetail = bcombat_degradation_distance;
private _savedRadius = bcombat_cover_radius;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_cover_radius = [40, 25];

// [id, window (s), trials, wall class, subject offset, shooter offset, stimulus, options]
// Offsets are relative to the wall centre. The 8 m stone wall runs east-west; the shooter is north.
// Stimuli: "pass" one close pass, "hit" one hit, "sustained" a close pass every 1.5 s for 9 s,
// "live" both soldiers armed and free to fight, "volley" one close pass, then real rounds fired just past the
// subject ten times a second for 6 s: the scripted passes fire no rounds, so only "live" and "volley" let the
// engine's own reaction to close fire hold a move.
// Options: "hop" turns on direct cover hops for the scenario where the build has them.
private _scenarios = [
	["exposed_20m_pass", 12, 4, "Land_Stone_8m_F", [6, -1.2], [0, 19], "pass", createHashMap],
	["exposed_20m_hit", 12, 4, "Land_Stone_8m_F", [6, -1.2], [0, 19], "hit", createHashMap],
	["runner_20m_pass", 12, 4, "Land_Stone_8m_F", [6, -1.2], [0, 19], "pass", createHashMapFromArray [["runner", true]]],
	["exposed_40m_pass", 12, 4, "Land_Stone_8m_F", [6, -1.2], [0, 40], "pass", createHashMap],
	["sheltered_burst", 6, 4, "Land_Stone_8m_F", [-1, -1.2], [0, 19], "burst", createHashMap],
	["sheltered_20m_pass", 12, 4, "Land_Stone_8m_F", [-1, -1.2], [0, 19], "pass", createHashMap],
	["lowbarrier_standing_pass", 12, 4, "Land_CncBarrier_F", [0, -1.2], [0, 19], "pass", createHashMapFromArray [["standUp", true]]],
	["lowbarrier_standing_sustained", 12, 4, "Land_CncBarrier_F", [0, -1.2], [0, 19], "sustained", createHashMapFromArray [["standUp", true]]],
	["ordered_move_into_shelter_pass", 12, 4, "Land_Stone_8m_F", [1.8, 2], [0, 19], "pass", createHashMapFromArray [["order", [1.8, -1.2]]]],
	["live_duel_40m", 30, 4, "Land_Stone_8m_F", [6, -1.2], [0, 40], "live", createHashMap],
	["ordered_move_past_shelter_pass", 20, 4, "Land_Stone_8m_F", [1.8, 2], [0, 19], "pass", createHashMapFromArray [["order", [1.8, -8]]]],
	["volley_20m", 12, 4, "Land_Stone_8m_F", [6, -1.2], [0, 19], "volley", createHashMapFromArray [["hop", true]]],
	["volley_20m_far", 14, 4, "Land_Stone_8m_F", [9, -1.2], [0, 19], "volley", createHashMapFromArray [["hop", true]]],
	["sheltered_fight_burst", 6, 4, "Land_CncWall4_F", [0, -1.2], [0, 39], "burst", createHashMapFromArray [["fight",true]]]
];
private _savedHop = if (isNil "bcombat_allow_driven_movement") then { nil } else { bcombat_allow_driven_movement };

{
	_x params ["_name", "_window", "_trials", "_wallClass", "_unitOff", "_shooterOff", "_stimulus", "_opts"];
	if !([_name] call BCB_runScenario) then { continue; };
	private _row = _forEachIndex;
	private _live = _stimulus == "live";
	private _volley = _stimulus == "volley";
	private _fightBurst = _opts getOrDefault ["fight", false];
	private _order = _opts getOrDefault ["order", []];
	if (_opts getOrDefault ["hop", false] && { !isNil "_savedHop" }) then { bcombat_allow_driven_movement = true; };

	if (_live) then { call BCB_beginIsolationCheck; };
	private _cases = [];
	for "_t" from 0 to (_trials - 1) do {
		// Real rounds carry on far past the trial, so they are spaced like live ones.
		private _base = if (_live || _volley) then {
			[1500 + (_t mod 2) * 3000, 2200 + (floor (_t / 2)) * 3000, 0]
		} else {
			[3000 + _t * 120, 3000 + _row * 150, 0]
		};
		private _wall = createVehicle [_wallClass, _base, [], 0, "CAN_COLLIDE"];
		_wall setDir 0;
		private _unit = [west, _base vectorAdd [_unitOff select 0, _unitOff select 1, 0]] call BCT_spawnUnit;
		private _shooter = [east, _base vectorAdd [_shooterOff select 0, _shooterOff select 1, 0]] call BCT_spawnUnit;
		if (_live) then {
			{ [_x, _t] call BCB_watchTrialUnit; } forEach [_unit, _shooter];
			{
				_x allowDamage false;
				_x allowFleeing 0;
				(group _x) setBehaviour "COMBAT";
				(group _x) setCombatMode "RED";
			} forEach [_unit, _shooter];
			// The shooter holds its ground so both builds face the same firing position.
			_shooter disableAI "PATH";
		} else {
			[_unit] call BCB_prepPassive;
			if (_fightBurst) then {
				(group _unit) setCombatMode "YELLOW";
				_unit setUnitCombatMode "YELLOW";
				_unit setUnitPos "UP";
			};
			if (_volley) then {
				// Armed but scripted: it fires only when told, at a point 4 m beyond the subject and 0.6 m to its side.
				_shooter allowDamage false;
				_shooter allowFleeing 0;
				{ _shooter disableAI _x; } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "AUTOCOMBAT"];
				_shooter setUnitPos "UP";
				_shooter setSkill ["aimingAccuracy", 1];
				_shooter setSkill ["aimingShake", 1];
				(group _shooter) setBehaviour "COMBAT";
				(group _shooter) setCombatMode "BLUE";
			} else {
				[_shooter] call BCB_prepUnarmed;
				_shooter disableAI "ALL";
			};
		};
		_shooter setDir 180;
		if (_volley) then {
			private _aim = _base vectorAdd [(_unitOff select 0) + 0.6, (_unitOff select 1) - 4, 1.1];
			_shooter setDir (_shooter getDir _aim);
			_shooter doWatch _aim;
		};
		_cases pushBack [_unit, _shooter, _wall, _base];
	};

	private _ready = true;
	{
		_x params ["_unit", "_shooter"];
		if !([_unit, 8] call BCT_waitUnitInit && { [_shooter, 8] call BCT_waitUnitInit }) then { _ready = false; };
	} forEach _cases;
	[_ready, format ["%1: fixture units should initialize", _name]] call BCT_assertTrue;

	BCB_shots = createHashMap;
	BCB_lastShot = createHashMap;
	{
		_x params ["_unit", "_shooter"];
		_unit reveal [_shooter, 4];
		if (_live) then {
			_shooter reveal [_unit, 4];
			{ [_x] call BCB_trackShots; } forEach [_unit, _shooter];
		};
	} forEach _cases;

	if (_opts getOrDefault ["standUp", false]) then {
		{ (_x select 0) setUnitPos "UP"; } forEach _cases;
		[{ (_cases findIf { stance (_x select 0) != "STAND" }) == -1 }, 3, 0.05] call BCT_waitUntil;
		{ (_x select 0) setUnitPos "AUTO"; } forEach _cases;
	};
	if (_order isNotEqualTo []) then {
		{ (_x select 0) doMove ((_x select 3) vectorAdd [_order select 0, _order select 1, 0]); } forEach _cases;
		[{ (_cases findIf { currentCommand (_x select 0) != "MOVE" }) == -1 }, 3, 0.05] call BCT_waitUntil;
	};

	// [first protected time, exposed samples, prone samples, cover task seen, start position, fire task seen,
	//  idle seconds, current idle streak, longest idle streak]
	private _stats = _cases apply { [-1, 0, 0, false, getPosASL (_x select 0), false, 0, 0, 0] };
	private _samples = 0;
	private _t0 = time;
	private _nextPass = _t0;
	private _lastSample = _t0;

	while { time - _t0 < _window } do {
		if (_volley && { time - _t0 < 6 }) then {
			{
				private _shooter = _x select 1;
				private _w = currentWeapon _shooter;
				if (_w != "") then {
					_shooter setAmmo [_w, 30];
					_shooter setWeaponReloadingTime [_shooter, currentMuzzle _shooter, 0];
					_shooter forceWeaponFire [_w, (getArray (configFile >> "CfgWeapons" >> _w >> "modes")) select 0];
				};
			} forEach _cases;
		};
		// Scripted repeated decisions on identical protected geometry. Count
		// collection and ranking separately from wall-clock cost. Older refs
		// may have neither helper, so report those counters as unavailable.
		if (_stimulus == "burst") then {
			isNil {
				private _collectFn = missionNamespace getVariable ["bcombat_fnc_cover_pool", {}];
				private _rankFn = missionNamespace getVariable ["bcombat_fnc_cover_evaluate", {}];
				private _supported = !isNil "bcombat_fnc_cover_pool" && { !isNil "bcombat_fnc_cover_evaluate" };
				if (_supported) then {
					bcombat_fnc_cover_pool = { _collections = _collections + 1; _this call _collectFn };
					bcombat_fnc_cover_evaluate = {
						_rankings = _rankings + 1;
						if ((_this select 2) == "fight") then { _fightRanks = _fightRanks + 1; };
						private _counts = _this call _rankFn;
						_engagements = _engagements + (_counts select 1);
						_counts
					};
				};
				{
					_x params ["_unit", "_shooter"];
					(_unit getVariable ["BCB_cost",[0,0,0,0,0,0]]) params ["_calls","_elapsed","_collections","_rankings","_fightRanks","_engagements"];
					private _begin = diag_tickTime;
					[_unit,_shooter,true,true,-1,"incoming fire",[1,4] select _fightBurst] call bcombat_fnc_evasive_cover;
					_elapsed = _elapsed + (diag_tickTime - _begin);
					_unit setVariable ["BCB_cost",[_calls+1,_elapsed,[_collections,-1] select (!_supported),[_rankings,-1] select (!_supported),
						[_fightRanks,-1] select (!_supported),[_engagements,-1] select (!_supported)]];
				} forEach _cases;
				if (_supported) then {
					bcombat_fnc_cover_pool = _collectFn;
					bcombat_fnc_cover_evaluate = _rankFn;
				};
			};
		};
		if (_stimulus in ["pass", "hit", "sustained", "volley"] && { time >= _nextPass }) then {
			isNil {
				{
					_x params ["_unit", "_shooter"];
					if (_opts getOrDefault ["runner", false] && { _nextPass == _t0 }) then { _unit setVelocity [0, -4, 0]; };
					if (_stimulus == "hit") then { [_unit, _shooter] call BCB_hit; } else { [_unit, _shooter] call BCB_closePass; };
				} forEach _cases;
			};
			_nextPass = if (_stimulus == "sustained" && { time - _t0 < 9 }) then { _nextPass + 1.5 } else { 1e9 };
		};

		_samples = _samples + 1;
		private _dt = time - _lastSample;
		_lastSample = time;
		{
			_x params ["_unit", "_shooter"];
			private _st = _stats select _forEachIndex;
			if (_live) then {
				[_unit, _shooter] call BCB_sampleTrialTargets;
				if ([_unit] call BCB_isIdleWithKnowledge) then {
					_st set [6, (_st select 6) + _dt];
					_st set [7, (_st select 7) + _dt];
					_st set [8, (_st select 8) max (_st select 7)];
				} else {
					_st set [7, 0];
				};
			};
			if ([_unit, _shooter] call BCB_isExposed) then {
				_st set [1, (_st select 1) + 1];
			} else {
				if ((_st select 0) < 0) then { _st set [0, time - _t0]; };
			};
			if (stance _unit == "PRONE") then { _st set [2, (_st select 2) + 1]; };
			private _task = [_unit] call bcombat_fnc_task_get_name;
			if (_task == "bcombat_fnc_task_move_to_cover") then { _st set [3, true]; };
			if (_task == "bcombat_fnc_task_fire") then { _st set [5, true]; };
		} forEach _cases;
		sleep 0.1;
	};

	{
		_x params ["_unit", "_shooter", "_wall", "_base"];
		(_stats select _forEachIndex) params ["_tProt", "_exposed", "_prone", "_coverTask", "_startASL", "_fireTask", "_idleS", "", "_maxIdleS"];
		private _pairs = [
			["coverTask", [0, 1] select _coverTask],
			["protected", [0, 1] select (_tProt >= 0)],
			["tProtected", ["na", _tProt toFixed 1] select (_tProt >= 0)],
			["exposedFrac", (_exposed / (_samples max 1)) toFixed 2],
			["proneFrac", (_prone / (_samples max 1)) toFixed 2],
			["endExposed", [0, 1] select ([_unit, _shooter] call BCB_isExposed)],
			["moved", ((getPosASL _unit) distance2D _startASL) toFixed 1],
			["fireTask", [0, 1] select _fireTask],
			["endStance", stance _unit]
		];
		if (_order isNotEqualTo []) then {
			private _goal = _base vectorAdd [_order select 0, _order select 1, 0];
			_pairs pushBack ["reachedOrder", [0, 1] select (_unit distance2D _goal < 1.5)];
		};
		if (_live) then {
			_pairs pushBack ["shotsSubject", BCB_shots getOrDefault [netId _unit, 0]];
			_pairs pushBack ["shotsShooter", BCB_shots getOrDefault [netId _shooter, 0]];
			_pairs pushBack ["idleS", _idleS toFixed 1];
			_pairs pushBack ["maxIdleS", _maxIdleS toFixed 1];
		};
		if (_stimulus == "burst") then {
			(_unit getVariable "BCB_cost") params ["_calls","_elapsed","_collections","_rankings","_fightRanks","_engagements"];
			_pairs append [["calls",_calls],["meanMs",(1000*_elapsed/_calls) toFixed 3],["collections",_collections],["rankings",_rankings],["fightRankings",_fightRanks],["engagementChecks",_engagements]];
		};
		[_name, _forEachIndex, _pairs] call BCB_emit;

		[[_unit, _shooter]] call BCT_cleanup;
		deleteVehicle _wall;
	} forEach _cases;
	if (_live) then { [_name] call BCB_endIsolationCheck; };
	if (!isNil "_savedHop") then { bcombat_allow_driven_movement = _savedHop; };
	sleep 0.5;
} forEach _scenarios;

BCB_shots = nil;
BCB_lastShot = nil;
bcombat_degradation_distance = _savedDetail;
bcombat_cover_radius = _savedRadius;
bcombat_player_positions_until = -1;
