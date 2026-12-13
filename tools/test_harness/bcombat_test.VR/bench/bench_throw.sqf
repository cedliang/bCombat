// A/B benchmark: how long a throw holds the soldier, and where the grenade lands.
// Each trial is one soldier in COMBAT with a single grenade of the scenario's kind, and an inert, invulnerable
// friendly dummy as the target (the throw task accepts any target; a friendly one keeps the engine's own fire out
// of the trial). The bench calls the throw task directly, so the decision to throw is not measured, only the throw.
// Trials sit 3 km apart. Metrics per trial:
//   setupS    time to satisfy the walking precondition, before task submission ("na" when static)
//   tThrow    seconds from the task starting to the grenade leaving the hand (FiredMan), "na" if never thrown
//   tRelease  seconds from the grenade leaving the hand to the task ending, "na" if never thrown
//   tStill    seconds the soldier stood still (under 0.5 m/s) after the task started, until it walked again
//             (over 1 m/s after the throw); up to the window's end if it never did ("na" when static)
//   landErr   metres from where the grenade came to rest (or burst) to the target, "na" if never thrown
call compile preprocessFileLineNumbers "bench\helpers.sqf";

call BCT_beginThrowControl;
private _savedDetail = bcombat_degradation_distance;
bcombat_degradation_distance = -1;

// [id, window (s), trials, options]
// Options: "type" frag or smoke; "magazine"; "targetAt" offset from the soldier [x, y]; "walkTo" offset the soldier
// is walking to when the task starts (mobile), or [] for a soldier held in place by a mission PATH lock.
private _scenarios = [
	["frag_static_side", 15, 4, createHashMapFromArray [["type", "frag"], ["magazine", "HandGrenade"], ["targetAt", [22, 0]], ["walkTo", []]]],
	["frag_mobile_side", 15, 4, createHashMapFromArray [["type", "frag"], ["magazine", "HandGrenade"], ["targetAt", [22, 10]], ["walkTo", [0, 80]]]],
	["smoke_mobile_back", 15, 4, createHashMapFromArray [["type", "smoke"], ["magazine", "SmokeShell"], ["targetAt", [0, -35]], ["walkTo", [0, 80]]]]
];

{
	_x params ["_name", "_window", "_trials", "_opts"];
	if !([_name] call BCB_runScenario) then { continue; };
	private _row = _forEachIndex;
	private _type = _opts get "type";
	private _magazine = _opts get "magazine";
	private _targetAt = _opts get "targetAt";
	private _walkTo = _opts get "walkTo";
	private _mobile = _walkTo isNotEqualTo [];

	private _cases = [];
	for "_t" from 0 to (_trials - 1) do {
		private _base = [1500 + (_t mod 2) * 3000, 2200 + (floor (_t / 2)) * 3000 + _row * 250, 0];
		private _target = [west, _base vectorAdd [_targetAt select 0, _targetAt select 1, 0]] call BCT_spawnUnit;
		_target allowDamage false;
		_target disableAI "ALL";
		private _unit = [west, _base] call BCT_spawnUnit;
		_unit allowDamage false;
		_unit allowFleeing 0;
		_unit setDir 0;
		_unit setUnitPos "UP";
		{ _unit removeMagazines _x; } forEach (magazines _unit select { isThrowable _x });
		_unit addMagazine _magazine;
		(group _unit) setBehaviour "COMBAT";
		(group _unit) setCombatMode "YELLOW";
		if (!_mobile) then { _unit disableAI "PATH"; };
		// [task start, FiredMan time, task end, still since, walking again at, unused, landing pos]
		_unit setVariable ["BCB_throw", [-1, -1, -1, -1, -1, 0, []]];
		_unit addEventHandler ["FiredMan", {
			params ["_who", "_weapon", "", "", "", "", "_projectile"];
			if (_weapon != "Throw") exitWith {};
			private _st = _who getVariable "BCB_throw";
			if ((_st select 1) >= 0) exitWith {};
			_st set [1, time];
			[_projectile, _st] spawn {
				params ["_p", "_st"];
				private _until = time + 8;
				private _last = getPosATL _p;
				while { !isNull _p && { time < _until } } do {
					_last = getPosATL _p;
					if (time > ((_st select 1) + 0.5) && { vectorMagnitude (velocity _p) < 0.2 }) exitWith {};
					sleep 0.05;
				};
				_st set [6, _last];
			};
		}];
		_cases pushBack [_unit, _target, _base];
	};

	private _ready = true;
	{ { if !([_x, 8] call BCT_waitUnitInit) then { _ready = false; }; } forEach [_x select 0, _x select 1]; } forEach _cases;
	[_ready, format ["%1: fixture units should initialize", _name]] call BCT_assertTrue;

	private _setup = "na";
	if (_mobile) then {
		private _walkStart = time;
		{ (_x select 0) doMove ((_x select 2) vectorAdd [_walkTo select 0, _walkTo select 1, 0]); } forEach _cases;
		// Retain the original run-in. Vanilla can take longer to start the
		// walk. Never attribute that delay to the subsequent throw.
		sleep 3;
		[{ _cases findIf { speed (_x select 0) <= 2 } < 0 }, 5, 0.05] call BCT_waitUntil;
		_setup = (time - _walkStart) toFixed 2;
		{
			private _walker = _x select 0;
			[speed _walker > 2, format ["%1 trial %2: walking required after %3 s cmd=%4 plan=%5 speed=%6",
				_name, _forEachIndex, _setup, currentCommand _walker, expectedDestination _walker, speed _walker]] call BCT_assertTrue;
		} forEach _cases;
	} else {
		sleep 1;
	};

	{
		_x params ["_unit", "_target"];
		private _st = _unit getVariable "BCB_throw";
		_st set [0, time];
		private _ok = [_unit, "bcombat_fnc_task_throw", bcombat_task_prio_throw, [_unit, _target, _type] call BCT_throwArgs] call bcombat_fnc_task_set;
		[_ok, format ["%1 trial %2: the throw task should start", _name, _forEachIndex]] call BCT_assertTrue;
	} forEach _cases;

	private _t0 = time;
	while { time - _t0 < _window } do {
		{
			_x params ["_unit"];
			private _st = _unit getVariable "BCB_throw";
			if ((_st select 2) < 0 && { !([_unit] call bcombat_fnc_has_task) }) then { _st set [2, time]; };
			private _v = vectorMagnitude (velocity _unit);
			if ((_st select 3) < 0 && { _v < 0.5 }) then { _st set [3, time]; };
			if ((_st select 3) >= 0 && { (_st select 4) < 0 } && { (_st select 1) >= 0 } && { _v > 1 }) then { _st set [4, time]; };
		} forEach _cases;
		sleep 0.05;
	};

	{
		_x params ["_unit", "_target"];
		(_unit getVariable "BCB_throw") params ["_start", "_fired", "_end", "_stillAt", "_walkAt", "", "_land"];
		private _thrown = _fired >= 0;
		private _tStill = "na";
		if (_mobile && { _stillAt >= 0 }) then {
			_tStill = [((time - _stillAt) toFixed 2), ((_walkAt - _stillAt) toFixed 2)] select (_walkAt >= 0);
		};
		private _pairs = [
			["setupS",_setup],
			["tThrow", ["na", (_fired - _start) toFixed 2] select _thrown],
			["tRelease", ["na", ((_end max _fired) - _fired) toFixed 2] select (_thrown && { _end >= 0 })],
			["tStill", _tStill],
			["landErr", ["na", (_land distance2D _target) toFixed 1] select (_thrown && { _land isNotEqualTo [] })]
		];
		[_name, _forEachIndex, _pairs] call BCB_emit;
		[[_unit, _target]] call BCT_cleanup;
	} forEach _cases;
	{ deleteVehicle _x; } forEach (allMissionObjects "SmokeShell");
	sleep 0.5;
} forEach _scenarios;

call BCT_endThrowControl;
bcombat_degradation_distance = _savedDetail;
