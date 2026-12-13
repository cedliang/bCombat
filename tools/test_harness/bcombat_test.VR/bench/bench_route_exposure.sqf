// A/B benchmark: which cover a soldier runs to when one run is sheltered and the other is not, and how long he spends
// in the open on the way. The subject stands in the open with a scripted shooter 30 m north. Wall A lies south-west,
// about 11 m away, and the run there crosses open ground. Wall B lies east, about 14 m away; in the "screened"
// scenarios a parked tank (a live vehicle, so nobody's cover spot) shelters most of that run. The "open" scenario
// drops the tank: neither run is sheltered, so it is the control.
// Metrics per trial:
//   coverTask    1 if a bCombat move-to-cover task was ever active
//   endA / endB  1 if the soldier ended within 3 m of wall A's / wall B's sheltered side
//   protected    1 if the soldier was ever shielded from the shooter
//   tProtected   seconds from the stimulus until first shielded ("na" if never)
//   exposedFrac  fraction of samples with the soldier exposed
//   exposedMoveS seconds the soldier spent exposed while moving (faster than 0.5 m/s)
//   endExposed   1 if exposed at the end of the window
//   moved        metres moved from the start position
call compile preprocessFileLineNumbers "bench\helpers.sqf";

private _savedDetail = bcombat_degradation_distance;
private _savedRadius = bcombat_cover_radius;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_cover_radius = [40, 25];

// [id, window (s), trials, screened, stimulus]. Stimuli: "pass" one close pass, "sustained" a close pass every
// 1.5 s for 9 s.
private _scenarios = [
	["screened_pass", 14, 6, true, "pass"],
	["screened_sustained", 14, 6, true, "sustained"],
	["open_pass", 14, 6, false, "pass"]
];

{
	_x params ["_name", "_window", "_trials", "_screened", "_stimulus"];
	if !([_name] call BCB_runScenario) then { continue; };
	private _row = _forEachIndex;

	private _cases = [];
	for "_t" from 0 to (_trials - 1) do {
		private _base = [2000 + _t * 150, 6500 + _row * 200, 0];
		private _objects = [];
		{
			_x params ["_class", "_off", "_dir"];
			private _o = createVehicle [_class, _base vectorAdd _off, [], 0, "CAN_COLLIDE"];
			_o setDir _dir;
			_o setPosATL (_base vectorAdd _off);
			_o allowDamage false;
			_objects pushBack _o;
		} forEach ([
			["Land_Stone_8m_F", [-9, -8, 0], 0],
			["Land_Stone_8m_F", [16, 0, 0], 0]
		] + ([[], [["B_MBT_01_cannon_F", [5.5, 2.6, 0], 90]]] select _screened));
		if (_screened) then { (_objects select 2) lock 2; };
		private _unit = [west, _base] call BCT_spawnUnit;
		private _shooter = [east, _base vectorAdd [0, 30, 0]] call BCT_spawnUnit;
		[_unit] call BCB_prepPassive;
		[_shooter] call BCB_prepUnarmed;
		_shooter disableAI "ALL";
		_shooter setDir 180;
		_cases pushBack [_unit, _shooter, _objects, _base];
	};

	private _ready = true;
	{
		_x params ["_unit", "_shooter", "", "_base"];
		if !([_unit, 8] call BCT_waitUnitInit && { [_shooter, 8] call BCT_waitUnitInit }) then { _ready = false; };
		_unit setPosATL _base;
		_shooter setPosATL (_base vectorAdd [0, 30, 0]);
		_unit reveal [_shooter, 4];
	} forEach _cases;
	[_ready, format ["%1: fixture units should initialize", _name]] call BCT_assertTrue;
	sleep 1;

	// [first protected time, exposed samples, exposed-while-moving seconds, cover task seen, start position]
	private _stats = _cases apply { [-1, 0, 0, false, getPosASL (_x select 0)] };
	private _samples = 0;
	private _t0 = time;
	private _nextPass = _t0;
	private _lastSample = _t0;

	while { time - _t0 < _window } do {
		if (time >= _nextPass) then {
			isNil { { [_x select 0, _x select 1] call BCB_closePass; } forEach _cases; };
			_nextPass = if (_stimulus == "sustained" && { time - _t0 < 9 }) then { _nextPass + 1.5 } else { 1e9 };
		};
		_samples = _samples + 1;
		private _dt = time - _lastSample;
		_lastSample = time;
		{
			_x params ["_unit", "_shooter"];
			private _st = _stats select _forEachIndex;
			if ([_unit, _shooter] call BCB_isExposed) then {
				_st set [1, (_st select 1) + 1];
				if ((vectorMagnitude velocity _unit) > 0.5) then { _st set [2, (_st select 2) + _dt]; };
			} else {
				if ((_st select 0) < 0) then { _st set [0, time - _t0]; };
			};
			if (([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover") then { _st set [3, true]; };
		} forEach _cases;
		sleep 0.1;
	};

	{
		_x params ["_unit", "_shooter", "_objects", "_base"];
		(_stats select _forEachIndex) params ["_tProt", "_exposed", "_exposedMove", "_coverTask", "_startASL"];
		// Each wall's sheltered side is its south face, 1.1 m south of its centre line.
		private _nearWall = {
			params ["_wall"];
			private _rel = _wall worldToModel (ASLToAGL (getPosASL _unit));
			abs (_rel select 0) < 5 && { (_rel select 1) < 0 } && { (_rel select 1) > -3 }
		};
		private _pairs = [
			["coverTask", [0, 1] select _coverTask],
			["endA", [0, 1] select ([_objects select 0] call _nearWall)],
			["endB", [0, 1] select ([_objects select 1] call _nearWall)],
			["protected", [0, 1] select (_tProt >= 0)],
			["tProtected", ["na", _tProt toFixed 1] select (_tProt >= 0)],
			["exposedFrac", (_exposed / (_samples max 1)) toFixed 2],
			["exposedMoveS", _exposedMove toFixed 1],
			["endExposed", [0, 1] select ([_unit, _shooter] call BCB_isExposed)],
			["moved", ((getPosASL _unit) distance2D _startASL) toFixed 1]
		];
		[_name, _forEachIndex, _pairs] call BCB_emit;
		[[_unit, _shooter]] call BCT_cleanup;
		{ deleteVehicle _x; } forEach _objects;
	} forEach _cases;
	sleep 0.5;
} forEach _scenarios;

bcombat_degradation_distance = _savedDetail;
bcombat_cover_radius = _savedRadius;
bcombat_player_positions_until = -1;
