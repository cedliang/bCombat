// A/B benchmark: reactive cover moves under sustained close-range fire that can trigger Arma's
// native suppression-freeze on doMove, plus a fast-cover control scenario where the soldier runs
// straight into cover without stalling.
//
// Every scenario runs four isolated trials 3 km apart, with fixed-aim east AR shooters firing a
// timed burst while west runs bCombat (bcombat_allowed_sides = [west]). Metrics per trial:
//   protected     1 if the soldier was ever shielded from all trial shooters (BCB_isExposed false)
//   tProtected    seconds from burst start until first shielded ("na" if never)
//   exposedFrac   fraction of 0.1 s samples with the soldier exposed to any trial shooter
//   proneFrac     fraction of samples spent prone
//   endExposed    1 if exposed at the end of the 16 s window
//   moved         metres moved from the start position
//   shotsSubject  total rounds fired by the subject during the window
//   shotsInBurst  rounds fired by the subject while the enemy burst is active
//   firstShot     seconds from burst start until the subject's first round ("na" if none)
//   hits          Hit events received by the subject during the window
//   endStance     stance at the end of the window
call compile preprocessFileLineNumbers "bench\helpers.sqf";

private _savedDetail = bcombat_degradation_distance;
private _savedDanger = bcombat_danger_max_distance;
private _savedSides = +bcombat_allowed_sides;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;

// [id, window (s), trials, wall class, wall offset, shooter range, shooter count, aim mode, burst (s), combat mode, squad]
private _scenarios = [
	["fast_cover_burst", 16, 4, "Land_Stone_8m_F", [6.5, -1.2, 0], 15, 2, "aim", 6.0, "YELLOW", false],
	["freeze_burst_5s", 16, 4, "Land_CncWall4_F", [7.0, -1.0, 0], 10, 1, "miss", 5.0, "YELLOW", false],
	["freeze_burst_9s", 16, 4, "Land_CncWall4_F", [7.0, -1.0, 0], 10, 1, "miss", 9.0, "YELLOW", false],
	["freeze_red_squad_5s", 16, 4, "Land_CncWall4_F", [7.0, -1.0, 0], 10, 1, "miss", 5.0, "RED", true]
];

{
	_x params ["_name", "_window", "_trials", "_wallCls", "_wallOff", "_rangeM", "_nSh", "_aimMode", "_burstS", "_cmode", "_isSq"];
	if !([_name] call BCB_runScenario) then { continue; };

	bcombat_allowed_sides = [west];
	call BCB_beginIsolationCheck;

	private _cases = [];
	private _allObjs = [];
	private _allUnits = [];
	for "_t" from 0 to (_trials - 1) do {
		// Stagger the northern row east by 500 m so no trial lies downrange of another's firing axis.
		private _base = [1500 + (_t mod 2) * 3000 + (floor (_t / 2)) * 500, 2200 + (floor (_t / 2)) * 3000, 0];

		private _grp = createGroup [west, true];
		private _u = _grp createUnit ["B_Soldier_F", _base, [], 0, "CAN_COLLIDE"];
		_u setPosATL _base;
		_u setDir ([0, 90] select (_aimMode == "miss"));
		_u addEventHandler ["HandleDamage", { 0 }];
		_u allowFleeing 0;
		[_u, _t] call BCB_watchTrialUnit;
		_allUnits pushBack _u;

		if (_isSq) then {
			{
				private _m = _grp createUnit ["B_Soldier_F", _base vectorAdd _x, [], 0, "CAN_COLLIDE"];
				_m setPosATL (_base vectorAdd _x);
				_m allowDamage false;
				_m allowFleeing 0;
				_m disableAI "MOVE";
				_m disableAI "PATH";
				_m setUnitCombatMode "BLUE";
				[_m, _t] call BCB_watchTrialUnit;
				_allUnits pushBack _m;
			} forEach [[-10, -10, 0], [10, -10, 0]];
			_grp selectLeader _u;
		};

		_grp setBehaviour "AWARE";
		_grp setCombatMode _cmode;
		_cases pushBack [_u, [], objNull, _base];
	};

	private _ready = true;
	{
		if !([_x select 0, 8] call BCT_waitUnitInit) then { _ready = false; };
	} forEach _cases;
	[_ready, format ["%1: fixture units should initialize", _name]] call BCT_assertTrue;
	sleep 2.0;

	private _offsets = if (_nSh == 2) then { [[-1.5, _rangeM, 0], [1.5, _rangeM, 0]] } else { [[0, _rangeM, 0]] };
	{
		private _t = _forEachIndex;
		private _u = _x select 0;
		private _p = getPosATL _u;
		_p set [2, 0];

		private _wall = createVehicle [_wallCls, _p vectorAdd _wallOff, [], 0, "CAN_COLLIDE"];
		_wall setDir 0;
		_allObjs pushBack _wall;

		private _shooters = [];
		{
			private _sg = createGroup [east, true];
			private _sPos = _p vectorAdd _x;
			private _s = _sg createUnit ["O_Soldier_AR_F", _sPos, [], 0, "CAN_COLLIDE"];
			_s setPosATL _sPos;
			_s setDir 180;
			_s allowDamage false;
			_s setCaptive true;
			_s disableAI "MOVE";
			_s disableAI "PATH";
			_s disableAI "TARGET";
			_s disableAI "AUTOTARGET";
			_s setUnitPos "UP";
			_s setSkill ["aimingAccuracy", 0.99];
			_s setSkill ["aimingShake", 0.99];
			_sg setBehaviour "COMBAT";
			_sg setCombatMode "BLUE";
			private _aimPos = if (_aimMode == "miss") then {
				_p vectorAdd [1.5, -(_rangeM * 0.5), 1.25]
			} else {
				_p vectorAdd [[0.3, -0.4] select _forEachIndex, -(_rangeM * 0.4), 1.15]
			};
			_s setDir (_s getDir _aimPos);
			_s doWatch _aimPos;
			[_s, _t] call BCB_watchTrialUnit;
			_allUnits pushBack _s;
			_shooters pushBack _s;
		} forEach _offsets;

		_x set [1, _shooters];
		_x set [2, _wall];
		_x set [3, _p];
	} forEach _cases;

	// Let shooters finish aiming before going hostile and opening fire.
	sleep 2.5;
	{ { _x setCaptive false; } forEach (_x select 1); } forEach _cases;

	BCB_shots = createHashMap;
	BCB_lastShot = createHashMap;
	BCB_stallT0 = time;
	BCB_stallBurstEnd = BCB_stallT0 + _burstS;
	BCB_stallHits = createHashMap;
	BCB_stallShotsInBurst = createHashMap;
	BCB_stallFirstShot = createHashMap;

	{
		private _u = _x select 0;
		[_u] call BCB_trackShots;
		_u addEventHandler ["Hit", {
			params ["_unit"];
			if (time >= BCB_stallT0) then {
				BCB_stallHits set [netId _unit, (BCB_stallHits getOrDefault [netId _unit, 0]) + 1];
			};
		}];
		_u addEventHandler ["FiredMan", {
			params ["_unit"];
			if (time >= BCB_stallT0) then {
				if (time <= BCB_stallBurstEnd) then {
					BCB_stallShotsInBurst set [netId _unit, (BCB_stallShotsInBurst getOrDefault [netId _unit, 0]) + 1];
				};
				if (isNil { BCB_stallFirstShot get (netId _unit) }) then {
					BCB_stallFirstShot set [netId _unit, time - BCB_stallT0];
				};
			};
		}];
	} forEach _cases;

	BCB_stallShooters = [];
	{
		{ BCB_stallShooters pushBack [_x, -10]; } forEach (_x select 1);
	} forEach _cases;

	private _firePfh = [{
		if (time >= BCB_stallBurstEnd) exitWith {
			[_this select 1] call CBA_fnc_removePerFrameHandler;
		};
		{
			_x params ["_s", "_last"];
			if (time - _last >= 0.08) then {
				_x set [1, time];
				private _w = currentWeapon _s;
				if (_w != "") then {
					_s setWeaponReloadingTime [_s, currentMuzzle _s, 0];
					_s forceWeaponFire [_w, (getArray (configFile >> "CfgWeapons" >> _w >> "modes")) select 0];
				};
			};
		} forEach BCB_stallShooters;
	}, 0] call CBA_fnc_addPerFrameHandler;

	// [first protected time, exposed samples, prone samples, start ASL]
	private _stats = _cases apply { [-1, 0, 0, getPosASL (_x select 0)] };
	private _samples = 0;
	while { time - BCB_stallT0 < _window } do {
		_samples = _samples + 1;
		{
			_x params ["_u", "_shooters"];
			private _st = _stats select _forEachIndex;
			([_u] + _shooters) call BCB_sampleTrialTargets;
			private _exp = (_shooters findIf { [_u, _x] call BCB_isExposed }) >= 0;
			if (_exp) then {
				_st set [1, (_st select 1) + 1];
			} else {
				if ((_st select 0) < 0) then { _st set [0, time - BCB_stallT0]; };
			};
			if (stance _u == "PRONE") then { _st set [2, (_st select 2) + 1]; };
		} forEach _cases;
		sleep 0.1;
	};

	[_firePfh] call CBA_fnc_removePerFrameHandler;

	{
		_x params ["_u", "_shooters"];
		(_stats select _forEachIndex) params ["_tProt", "_exposed", "_prone", "_startASL"];
		private _id = netId _u;
		private _endExp = (_shooters findIf { [_u, _x] call BCB_isExposed }) >= 0;
		private _fs = BCB_stallFirstShot getOrDefault [_id, -1];
		private _pairs = [
			["protected", [0, 1] select (_tProt >= 0)],
			["tProtected", ["na", _tProt toFixed 1] select (_tProt >= 0)],
			["exposedFrac", (_exposed / (_samples max 1)) toFixed 2],
			["proneFrac", (_prone / (_samples max 1)) toFixed 2],
			["endExposed", [0, 1] select _endExp],
			["moved", ((getPosASL _u) distance2D _startASL) toFixed 1],
			["shotsSubject", BCB_shots getOrDefault [_id, 0]],
			["shotsInBurst", BCB_stallShotsInBurst getOrDefault [_id, 0]],
			["firstShot", ["na", _fs toFixed 1] select (_fs >= 0)],
			["hits", BCB_stallHits getOrDefault [_id, 0]],
			["endStance", stance _u]
		];
		[_name, _forEachIndex, _pairs] call BCB_emit;
	} forEach _cases;

	[_allUnits] call BCT_cleanup;
	{ deleteVehicle _x; } forEach _allObjs;
	[_name] call BCB_endIsolationCheck;
	sleep 0.5;
} forEach _scenarios;

BCB_shots = nil;
BCB_lastShot = nil;
BCB_stallT0 = nil;
BCB_stallBurstEnd = nil;
BCB_stallHits = nil;
BCB_stallShotsInBurst = nil;
BCB_stallFirstShot = nil;
BCB_stallShooters = nil;
bcombat_degradation_distance = _savedDetail;
bcombat_danger_max_distance = _savedDanger;
bcombat_allowed_sides = _savedSides;
bcombat_player_positions_until = -1;
