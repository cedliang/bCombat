// A/B benchmark: which cover a soldier under fire picks when it can choose between a tall wall it cannot shoot over
// and a low wall it can, and whether it can then fight from it (roadmap A1, cover intents).
// Each trial is a lone, armed soldier (its own group, COMBAT, YELLOW so it may fire but holds its ground, no damage)
// standing in the open with a known enemy due north. A 3.6 m concrete wall and a 0.9 m sandbag row lie to its left
// and right, each with its long side square to the enemy and its near end 6 m from the soldier, so both offer a
// leeward spot at about the same walk. Even trials put the tall wall on the east, odd trials on the west. The
// scripted scenarios deliver passes through bcombat_fnc_bullet_incoming from a disarmed, frozen enemy, as the
// engine's Suppressed EH would: loose passes (6 m) are what A1's Fight intent answers, close passes (1 m) keep the
// Evade scoring and are the control. The live scenario pits the soldier against an armed shooter who holds its
// ground. The soldier is free to fire back in every scenario, so trials sit 3 km apart and run the cross-trial
// isolation check. Every scenario runs its trials side by side and samples every 0.1 s. Geometry is the bench's own
// (rays from and to the threat), never bCombat's cover helpers. Metrics per trial:
//   moved            1 if the soldier ended more than 1.5 m from its start
//   coverTask        1 if a bCombat move-to-cover task was ever active
//   firstPick        which wall the first cover move headed for (low, full, none = near neither wall, na = no
//                    cover move), read from the move-to-cover task's destination
//   endCover         which wall the soldier ends within 2.5 m of (low, full, none); endLow / endFull as 0/1 flags
//   endCanEngage     1 if a crouching or standing soldier at the end position could fire at the threat: the muzzle
//                    (0.82 m crouch, 1.30 m stand) has a clear 2.5 m FIRE ray toward the threat's aim point and the
//                    eye (1.05 m, 1.53 m) sees it with checkVisibility above 0.3
//   endProtectedLow  1 if a point 0.6 m above the end position is hidden from the threat's eyes by FIRE geometry
//   tProtected       seconds from the start (the first pass, or the mutual reveal in the live scenario) until first
//                    protected at 0.6 m ("na" if never)
//   exposedFrac      fraction of samples with the soldier exposed (BCB_isExposed)
//   protectedFrac    fraction of samples protected at 0.6 m
//   engageFrac       fraction of 1 s samples in which the soldier's current position passes the endCanEngage check
//   shotsSubject     rounds the soldier fired (the scripted enemy is unarmed and draws little fire, so this and the
//                    idle metrics mainly speak for the live scenario)
//   idleS / maxIdleS seconds the soldier spent idle with knowledge of the threat, in total and in the longest
//                    unbroken lull (BCB_isIdleWithKnowledge)
//   endStance        stance at the end of the window
//   shotsShooter     rounds the live shooter fired (live scenario only)
call compile preprocessFileLineNumbers "bench\helpers.sqf";

private _savedDetail = bcombat_degradation_distance;
private _savedRadius = bcombat_cover_radius;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_cover_radius = [40, 25];

private _fullClass = "Land_CncWall4_F";
private _lowClass = "Land_BagFence_Long_F";
// Metres from the soldier to the near end of each wall.
private _gap = 6;
// Scripted passes: one every _passEvery seconds while less than _passFor seconds have passed.
private _passEvery = 2;
private _passFor = 10;

// [id, window (s), trials, threat distance north (m), pass proximity (m), -1 for a live shooter]
private _scenarios = [
	["choice_loose_pass", 20, 4, 120, 6],
	["choice_close_pass", 20, 4, 120, 1],
	["live_choice_100m", 35, 4, 100, -1]
];

// Places _class with its long side running east-west (square to a threat due north), centred on _base's east-west
// line, with its near end _gap metres from _base on _side (1 east, -1 west).
private _placeWall = {
	params ["_class", "_base", "_side"];
	private _wall = createVehicle [_class, _base vectorAdd [_side * 20, 0, 0], [], 0, "CAN_COLLIDE"];
	_wall setDir 0;
	(boundingBoxReal _wall) params ["_mn", "_mx"];
	if (((_mx select 1) - (_mn select 1)) > ((_mx select 0) - (_mn select 0))) then { _wall setDir 90; };
	private _half = (((_mx select 0) - (_mn select 0)) max ((_mx select 1) - (_mn select 1))) / 2;
	private _target = _base vectorAdd [_side * (_gap + _half), 0, 0];
	// Put the footprint's centre, not the model origin, on the target.
	private _centre = _wall modelToWorld [((_mn select 0) + (_mx select 0)) / 2, ((_mn select 1) + (_mx select 1)) / 2, 0];
	private _pos = getPosATL _wall;
	_wall setPosATL [
		(_pos select 0) + (_target select 0) - (_centre select 0),
		(_pos select 1) + (_target select 1) - (_centre select 1),
		_pos select 2
	];
	_wall
};

// Height of a wall's top above the terrain under it.
private _wallHeight = {
	params ["_wall"];
	(boundingBoxReal _wall) params ["", "_mx"];
	((_wall modelToWorldWorld [0, 0, _mx select 2]) select 2) - (getTerrainHeightASL (getPosASL _wall))
};

// Horizontal distance from _posASL to a wall's footprint (0 inside it).
private _wallDist = {
	params ["_posASL", "_wall"];
	(boundingBoxReal _wall) params ["_mn", "_mx"];
	private _rel = _wall worldToModel (ASLToAGL _posASL);
	private _dx = (((_mn select 0) - (_rel select 0)) max ((_rel select 0) - (_mx select 0))) max 0;
	private _dy = (((_mn select 1) - (_rel select 1)) max ((_rel select 1) - (_mx select 1))) max 0;
	sqrt (_dx ^ 2 + _dy ^ 2)
};

// "low" or "full" for the wall within 2.5 m of _posASL (the nearer one), else "none".
private _nearWall = {
	params ["_posASL", "_full", "_low"];
	private _dFull = [_posASL, _full] call _wallDist;
	private _dLow = [_posASL, _low] call _wallDist;
	if ((_dFull min _dLow) > 2.5) exitWith { "none" };
	["low", "full"] select (_dFull <= _dLow)
};

// True when a point 0.6 m above _posASL is hidden from the threat's eyes by FIRE geometry.
private _protectedAt = {
	params ["_posASL", "_unit", "_threat"];
	(lineIntersectsSurfaces [eyePos _threat, _posASL vectorAdd [0, 0, 0.6], _unit, _threat, true, 1, "FIRE", "GEOM"]) isNotEqualTo []
};

// True when a crouching or standing soldier at _posASL could fire at the threat: a clear 2.5 m FIRE ray from the
// muzzle toward the threat's aim point, and the eye sees that point (checkVisibility above 0.3).
private _canEngageAt = {
	params ["_posASL", "_unit", "_threat"];
	private _aim = aimPos _threat;
	private _ok = false;
	{
		_x params ["_muzzleZ", "_eyeZ"];
		private _muzzle = _posASL vectorAdd [0, 0, _muzzleZ];
		private _probe = _muzzle vectorAdd ((vectorNormalized (_aim vectorDiff _muzzle)) vectorMultiply 2.5);
		if (
			(lineIntersectsSurfaces [_muzzle, _probe, _unit, _threat, true, 1, "FIRE", "GEOM"]) isEqualTo []
			&& { ([_unit, "VIEW", _threat] checkVisibility [_posASL vectorAdd [0, 0, _eyeZ], _aim]) > 0.3 }
		) exitWith { _ok = true; };
	} forEach [[0.82, 1.05], [1.30, 1.53]];
	_ok
};

// Destination of the soldier's active move-to-cover task ([] if none). The task layout [handle, name, priority,
// [cover, threat, trigger]] with cover = [posAGL, ...] exists in every build the bench compares.
private _coverDestination = {
	params ["_unit"];
	if (([_unit] call bcombat_fnc_task_get_name) != "bcombat_fnc_task_move_to_cover") exitWith { [] };
	private _task = _unit getVariable ["bcombat_task", []];
	private _args = if (_task isEqualType [] && { count _task > 3 }) then { _task select 3 } else { [] };
	private _cover = if (_args isEqualType [] && { count _args > 0 }) then { _args select 0 } else { [] };
	private _dest = if (_cover isEqualType [] && { count _cover > 0 }) then { _cover select 0 } else { [] };
	if (_dest isEqualType [] && { count _dest >= 2 } && { (_dest select 0) isEqualType 0 }) then { _dest } else { [] }
};

{
	_x params ["_name", "_window", "_trials", "_threatDist", "_proximity"];
	if !([_name] call BCB_runScenario) then { continue; };
	private _row = _forEachIndex;
	private _live = _proximity < 0;

	call BCB_beginIsolationCheck;
	private _cases = [];
	for "_t" from 0 to (_trials - 1) do {
		private _base = [1800 + (_t mod 2) * 3000, 1500 + (floor (_t / 2)) * 3000 + _row * 250, 0];
		private _fullSide = [1, -1] select (_t mod 2 == 1);
		private _full = [_fullClass, _base, _fullSide] call _placeWall;
		private _low = [_lowClass, _base, -_fullSide] call _placeWall;

		private _unit = [west, _base] call BCT_spawnUnit;
		_unit setPosATL _base;
		_unit setDir 0;
		_unit allowDamage false;
		_unit allowFleeing 0;
		(group _unit) setBehaviour "COMBAT";
		(group _unit) setCombatMode "YELLOW";

		private _threatPos = _base vectorAdd [0, _threatDist, 0];
		private _threat = [east, _threatPos] call BCT_spawnUnit;
		_threat setPosATL _threatPos;
		_threat setDir 180;
		if (_live) then {
			_threat allowDamage false;
			_threat allowFleeing 0;
			(group _threat) setBehaviour "COMBAT";
			(group _threat) setCombatMode "RED";
			// The shooter holds its ground so both builds face the same firing position.
			_threat disableAI "PATH";
		} else {
			[_threat] call BCB_prepUnarmed;
			_threat disableAI "ALL";
		};
		{ [_x, _t] call BCB_watchTrialUnit; } forEach [_unit, _threat];
		_cases pushBack [_unit, _threat, _full, _low, _base];
	};

	private _ready = true;
	{
		_x params ["_unit", "_threat"];
		if !([_unit, 8] call BCT_waitUnitInit && { [_threat, 8] call BCT_waitUnitInit }) then { _ready = false; };
	} forEach _cases;
	[_ready, format ["%1: fixture units should initialize", _name]] call BCT_assertTrue;

	{
		_x params ["_unit", "_threat", "_full", "_low", "_base"];
		private _hFull = if (isNull _full) then { 0 } else { [_full] call _wallHeight };
		private _hLow = if (isNull _low) then { 0 } else { [_low] call _wallHeight };
		private _dFull = if (isNull _full) then { -1 } else { [getPosASL _unit, _full] call _wallDist };
		private _dLow = if (isNull _low) then { -1 } else { [getPosASL _unit, _low] call _wallDist };
		if (_forEachIndex == 0) then {
			diag_log format ["[BCOMBAT_TEST] INFO %1 %2 walls: full %3 height=%4 bbox=%5 dist=%6, low %7 height=%8 bbox=%9 dist=%10",
				BCT_currentTest, _name, _fullClass, _hFull toFixed 2, boundingBoxReal _full, _dFull toFixed 2,
				_lowClass, _hLow toFixed 2, boundingBoxReal _low, _dLow toFixed 2];
		};
		[
			!isNull _full && { !isNull _low } && { _hFull >= 1.8 } && { _hLow >= 0.7 } && { _hLow <= 1.2 }
				&& { abs (_dFull - _gap) < 0.5 } && { abs (_dLow - _gap) < 0.5 },
			format ["%1 trial %2: both walls should stand %3 m from the soldier (full %4 m tall at %5 m, low %6 m tall at %7 m)",
				_name, _forEachIndex, _gap, _hFull toFixed 2, _dFull toFixed 2, _hLow toFixed 2, _dLow toFixed 2]
		] call BCT_assertTrue;
	} forEach _cases;

	BCB_shots = createHashMap;
	BCB_lastShot = createHashMap;
	{
		_x params ["_unit", "_threat"];
		{ [_x] call BCB_trackShots; } forEach [_unit, _threat];
		_unit reveal [_threat, 4];
		if (_live) then { _threat reveal [_unit, 4]; };
	} forEach _cases;
	[{ (_cases findIf { ((_x select 0) knowsAbout (_x select 1)) < 1.5 }) == -1 }, 2, 0.05] call BCT_waitUntil;
	{
		_x params ["_unit", "_threat", "", "", "_base"];
		private _perceived = (_unit targetKnowledge _threat) param [6, [0, 0, 0]];
		[
			(_unit knowsAbout _threat) >= 1.5 && { _perceived isNotEqualTo [0, 0, 0] },
			format ["%1 trial %2: the soldier should perceive the threat (knowsAbout %3)", _name, _forEachIndex, _unit knowsAbout _threat]
		] call BCT_assertTrue;
		[
			[_unit, _threat] call BCB_isExposed && { !([getPosASL _unit, _unit, _threat] call _protectedAt) }
				&& { _unit distance2D _base < 1 },
			format ["%1 trial %2: the soldier should start in the open", _name, _forEachIndex]
		] call BCT_assertTrue;
	} forEach _cases;

	// [first protected time, exposed samples, protected samples, cover task seen, start position, idle seconds,
	//  current idle streak, longest idle streak, engage samples passed, engage samples, first cover pick]
	private _stats = _cases apply { [-1, 0, 0, false, getPosASL (_x select 0), 0, 0, 0, 0, 0, "na"] };
	private _samples = 0;
	private _t0 = time;
	private _nextPass = [_t0, 1e9] select _live;
	private _nextEngage = _t0;
	private _lastSample = _t0;

	while { time - _t0 < _window } do {
		if (time >= _nextPass) then {
			isNil {
				{
					_x params ["_unit", "_threat"];
					_unit setVariable ["bcombat_suppression_time", -999];
					[_unit, _threat, getPosATL _threat, _proximity] call bcombat_fnc_bullet_incoming;
				} forEach _cases;
			};
			_nextPass = if ((_nextPass + _passEvery) - _t0 < _passFor) then { _nextPass + _passEvery } else { 1e9 };
		};
		private _engageTick = time >= _nextEngage;
		if (_engageTick) then { _nextEngage = _nextEngage + 1; };

		_samples = _samples + 1;
		private _dt = time - _lastSample;
		_lastSample = time;
		{
			_x params ["_unit", "_threat", "_full", "_low"];
			private _st = _stats select _forEachIndex;
			private _posASL = getPosASL _unit;
			[_unit, _threat] call BCB_sampleTrialTargets;
			if ([_unit, _threat] call BCB_isExposed) then { _st set [1, (_st select 1) + 1]; };
			if ([_posASL, _unit, _threat] call _protectedAt) then {
				_st set [2, (_st select 2) + 1];
				if ((_st select 0) < 0) then { _st set [0, time - _t0]; };
			};
			if ([_unit] call BCB_isIdleWithKnowledge) then {
				_st set [5, (_st select 5) + _dt];
				_st set [6, (_st select 6) + _dt];
				_st set [7, (_st select 7) max (_st select 6)];
			} else {
				_st set [6, 0];
			};
			if (_engageTick) then {
				_st set [9, (_st select 9) + 1];
				if ([_posASL, _unit, _threat] call _canEngageAt) then { _st set [8, (_st select 8) + 1]; };
			};
			private _dest = [_unit] call _coverDestination;
			if (_dest isNotEqualTo []) then {
				_st set [3, true];
				if ((_st select 10) == "na") then { _st set [10, [AGLToASL _dest, _full, _low] call _nearWall]; };
			};
		} forEach _cases;
		sleep 0.1;
	};

	{
		_x params ["_unit", "_threat", "_full", "_low"];
		(_stats select _forEachIndex) params [
			"_tProt", "_exposed", "_protected", "_coverTask", "_startASL", "_idleS", "", "_maxIdleS", "_engaged", "_engageSamples", "_firstPick"
		];
		private _endASL = getPosASL _unit;
		private _endCover = [_endASL, _full, _low] call _nearWall;
		private _pairs = [
			["moved", [0, 1] select (_endASL distance2D _startASL > 1.5)],
			["coverTask", [0, 1] select _coverTask],
			["firstPick", _firstPick],
			["endCover", _endCover],
			["endLow", [0, 1] select (_endCover == "low")],
			["endFull", [0, 1] select (_endCover == "full")],
			["endCanEngage", [0, 1] select ([_endASL, _unit, _threat] call _canEngageAt)],
			["endProtectedLow", [0, 1] select ([_endASL, _unit, _threat] call _protectedAt)],
			["tProtected", ["na", _tProt toFixed 1] select (_tProt >= 0)],
			["exposedFrac", (_exposed / (_samples max 1)) toFixed 2],
			["protectedFrac", (_protected / (_samples max 1)) toFixed 2],
			["engageFrac", (_engaged / (_engageSamples max 1)) toFixed 2],
			["shotsSubject", BCB_shots getOrDefault [netId _unit, 0]],
			["idleS", _idleS toFixed 1],
			["maxIdleS", _maxIdleS toFixed 1],
			["endStance", stance _unit]
		];
		if (_live) then { _pairs pushBack ["shotsShooter", BCB_shots getOrDefault [netId _threat, 0]]; };
		[_name, _forEachIndex, _pairs] call BCB_emit;

		[[_unit, _threat]] call BCT_cleanup;
		{ deleteVehicle _x; } forEach [_full, _low];
	} forEach _cases;
	[_name] call BCB_endIsolationCheck;
	sleep 0.5;
} forEach _scenarios;

BCB_shots = nil;
BCB_lastShot = nil;
bcombat_degradation_distance = _savedDetail;
bcombat_cover_radius = _savedRadius;
bcombat_player_positions_until = -1;
