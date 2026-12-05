// A/B benchmark: spotting an enemy walking in, by day and by night (roadmap D3).
// Each trial is a stationary observer in AWARE facing north and one enemy that jogs straight at it from 260 m
// across open ground. The enemy cannot fire or be hurt and pays no attention to the observer. The observer may
// fire. Its shots cannot hurt the enemy, so the walk-in plays out the same in every trial. Every 0.25 s the bench
// samples each trial. Metrics per trial:
//   detected    1 if the observer ever knew of the enemy (knowsAbout >= 1.5)
//   detectDist  distance in metres when the observer first knew of the enemy ("na" if never)
//   tDetect     seconds from the start until then ("na" if never)
//   tFirstShot  seconds from the start until the observer's first round ("na" if none)
//   shots       rounds the observer fired
//   endKnows    the observer's knowsAbout of the enemy at the end of the window
// Fixture sanity: the observer must not know of the enemy at the start.
call compile preprocessFileLineNumbers "bench\helpers.sqf";

private _savedDetail = bcombat_degradation_distance;
private _date0 = date;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;

// [id, window (s), trials, date, observer keeps NVG]
private _scenarios = [
	["walkin_day", 75, 3, [2035, 6, 24, 12, 0], true],
	["walkin_moonless_nvg", 75, 3, [2035, 6, 24, 0, 0], true],
	["walkin_moonless_no_nvg", 75, 3, [2035, 6, 24, 0, 0], false],
	["walkin_fullmoon_no_nvg", 75, 3, [2035, 6, 9, 0, 0], false]
];

{
	_x params ["_name", "_window", "_trials", "_date", "_nvg"];
	if !([_name] call BCB_runScenario) then { continue; };
	private _row = _forEachIndex;
	setDate _date;

	call BCB_beginIsolationCheck;
	BCB_shots = createHashMap;
	BCB_lastShot = createHashMap;
	private _cases = [];
	for "_t" from 0 to (_trials - 1) do {
		private _base = [1000 + _t * 3000, 1500 + _row * 1100, 0];
		private _obs = [west, _base] call BCT_spawnUnit;
		private _enemy = [east, _base vectorAdd [0, 260, 0]] call BCT_spawnUnit;
		_obs setDir 0;
		_obs allowDamage false;
		_obs allowFleeing 0;
		_obs disableAI "MOVE";
		_obs disableAI "PATH";
		(group _obs) setBehaviour "AWARE";
		if (!_nvg) then { _obs unlinkItem (hmd _obs); };

		_enemy setDir 180;
		_enemy allowDamage false;
		_enemy allowFleeing 0;
		{ _enemy disableAI _x; } forEach ["TARGET", "AUTOTARGET", "FIREWEAPON", "AUTOCOMBAT", "SUPPRESSION", "COVER"];
		(group _enemy) setBehaviour "CARELESS";
		(group _enemy) setCombatMode "BLUE";
		(group _enemy) setSpeedMode "FULL";
		_enemy setUnitPos "UP";
		_enemy forceSpeed 4;

		[_obs, _t] call BCB_watchTrialUnit;
		[_enemy, _t] call BCB_watchTrialUnit;
		[_obs] call BCB_trackShots;
		_obs addEventHandler ["FiredMan", {
			params ["_who"];
			if (isNil { _who getVariable "BCB_firstShot" }) then { _who setVariable ["BCB_firstShot", time]; };
		}];
		_cases pushBack [_obs, _enemy, _base];
	};

	private _ready = true;
	{
		_x params ["_obs", "_enemy"];
		if !([_obs, 8] call BCT_waitUnitInit && { [_enemy, 8] call BCT_waitUnitInit }) then { _ready = false; };
	} forEach _cases;
	[_ready, format ["%1: fixture units should initialize", _name]] call BCT_assertTrue;
	{
		_x params ["_obs", "_enemy"];
		[(_obs knowsAbout _enemy) < 1.5, format ["%1: fixture: the observer should not know of the enemy at the start", _name]] call BCT_assertTrue;
	} forEach _cases;
	{ (_x select 1) doMove ((_x select 2) vectorAdd [0, 6, 0]); } forEach _cases;

	// [detect time, detect distance]
	private _stats = _cases apply { [-1, -1] };
	private _t0 = time;
	while { time - _t0 < _window } do {
		{
			_x params ["_obs", "_enemy"];
			private _st = _stats select _forEachIndex;
			if ((_st select 0) < 0 && { (_obs knowsAbout _enemy) >= 1.5 }) then {
				_st set [0, time - _t0];
				_st set [1, _obs distance2D _enemy];
			};
		} forEach _cases;
		(_cases apply { _x select 0 }) call BCB_sampleTrialTargets;
		sleep 0.25;
	};

	{
		_x params ["_obs", "_enemy"];
		(_stats select _forEachIndex) params ["_tDet", "_dDet"];
		private _shots = BCB_shots getOrDefault [netId _obs, 0];
		[_name, _forEachIndex, [
			["detected", [0, 1] select (_tDet >= 0)],
			["detectDist", ["na", _dDet toFixed 0] select (_tDet >= 0)],
			["tDetect", ["na", _tDet toFixed 1] select (_tDet >= 0)],
			["tFirstShot", ["na", ((_obs getVariable ["BCB_firstShot", _t0]) - _t0) toFixed 1] select (_shots > 0)],
			["shots", _shots],
			["endKnows", (_obs knowsAbout _enemy) toFixed 2]
		]] call BCB_emit;
		[[_obs, _enemy]] call BCT_cleanup;
	} forEach _cases;
	[_name] call BCB_endIsolationCheck;
	sleep 0.5;
} forEach _scenarios;

setDate _date0;
bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
