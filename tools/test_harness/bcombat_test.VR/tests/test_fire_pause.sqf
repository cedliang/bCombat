// A direct engagement stops a soldier on the move only when it pays (bcombat_fnc_fire_pause_kind).
// Each case: a lone soldier walks to a MOVE waypoint, then return fire is requested on a visible, hold-fire,
// invulnerable enemy. Expected kinds: "" (fires on the move, keeps walking), "short" (one burst, ends by itself),
// "full" (the long-standing pause). The speed cap must come back unchanged every time.
private _savedDetail = bcombat_degradation_distance;
private _savedOverwatch = bcombat_allow_overwatch;
private _savedOverwatchMode = bcombat_overwatch_mode;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_overwatch = true;
bcombat_overwatch_mode = 0;

// P0: the on-the-move predicate.
private _p0Grp = createGroup [west, true];
private _p0 = _p0Grp createUnit ["B_Soldier_F", [6600, 3300, 0], [], 0, "NONE"];
_p0 allowDamage false;
[_p0, 8] call BCT_waitUnitInit;
sleep 1;
[[_p0] call bcombat_fnc_is_on_the_move, "P0: a soldier standing with nowhere to go is not on the move"] call BCT_assertFalse;
private _p0Wp = _p0Grp addWaypoint [[6600, 3420, 0], 0];
_p0Wp setWaypointType "MOVE";
private _p0Walking = [{ [_p0] call bcombat_fnc_is_on_the_move }, 8, 0.1] call BCT_waitUntil;
[_p0Walking, format ["P0: a soldier walking to a waypoint is on the move (speed=%1 exp=%2)", vectorMagnitude velocity _p0, expectedDestination _p0]] call BCT_assertTrue;
[[_p0]] call BCT_cleanup;

// [tag, class, speed mode, enemy distance, walk to a waypoint, walk along a wall's lee, expected kind]
private _cases = [
	["open, NORMAL, 120 m", "B_Soldier_F", "NORMAL", 120, true, false, ""],
	["open, NORMAL, 30 m", "B_Soldier_F", "NORMAL", 30, true, false, "short"],
	["MG, NORMAL, 120 m", "B_Soldier_AR_F", "NORMAL", 120, true, false, "full"],
	["open, LIMITED, 120 m", "B_Soldier_F", "LIMITED", 120, true, false, "full"],
	["open, FULL, 30 m", "B_Soldier_F", "FULL", 30, true, false, ""],
	["standing, NORMAL, 120 m", "B_Soldier_F", "NORMAL", 120, false, false, "full"],
	["behind low cover, NORMAL, 120 m", "B_Soldier_F", "NORMAL", 120, true, true, "full"]
];

{
	_x params ["_tag", "_cls", "_speedMode", "_enemyDist", "_walk", "_wall", "_expect"];
	private _x0 = 6400 + _forEachIndex * 60;
	private _start = [_x0, 3500, 0];
	private _objs = [];
	if (_wall) then {
		// A line of low concrete barriers along the soldier's right-hand side, between it and the enemy to the east:
		// low cover it can see and shoot over.
		for "_i" from 0 to 16 do {
			private _o = createVehicle ["Land_CncBarrier_F", [_x0 + 1.4, 3494 + _i * 2.8, 0], [], 0, "CAN_COLLIDE"];
			_o setDir 90;
			_objs pushBack _o;
		};
	};
	private _grp = createGroup [west, true];
	private _u = _grp createUnit [_cls, _start, [], 0, "CAN_COLLIDE"];
	_u setPosATL _start;
	_u setDir 0;
	_u allowDamage false;
	_u allowFleeing 0;
	_grp setBehaviour "AWARE";
	_grp setCombatMode "YELLOW";
	_grp setSpeedMode _speedMode;
	private _eGrp = createGroup [east, true];
	// East of the soldier and a little ahead, so the wall case stays between them.
	private _ePos = [_x0 + _enemyDist, 3512, 0];
	private _e = _eGrp createUnit ["O_Soldier_F", _ePos, [], 0, "CAN_COLLIDE"];
	_e setPosATL _ePos;
	_e setDir 270;
	_e allowDamage false;
	_e allowFleeing 0;
	_e disableAI "PATH";
	_eGrp setCombatMode "BLUE";
	[_u, 8] call BCT_waitUnitInit;
	[_e, 8] call BCT_waitUnitInit;

	if (_walk) then {
		private _wp = _grp addWaypoint [[_x0, 3640, 0], 0];
		_wp setWaypointType "MOVE";
		private _moving = [{ [_u] call bcombat_fnc_is_on_the_move && { vectorMagnitude velocity _u >= 1 } }, 10, 0.1] call BCT_waitUntil;
		[_moving, format ["%1: the soldier should be walking before the engagement", _tag]] call BCT_assertTrue;
	} else {
		sleep 1;
	};
	_u reveal [_e, 4];
	private _seen = [{ [_u, _e] call bcombat_fnc_is_visible }, 4, 0.1] call BCT_waitUntil;
	[_seen, format ["%1: the enemy should be visible", _tag]] call BCT_assertTrue;

	private _p1 = getPosATL _u;
	[_u, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_e, 2]] call bcombat_fnc_task_set;
	private _taskOn = [{ ([_u] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire" }, 2, 0.02] call BCT_waitUntil;
	[_taskOn, format ["%1: the fire task should start", _tag]] call BCT_assertTrue;
	private _paused = [{ _u getVariable ["bcombat_fire_stopped", false] }, 1, 0.02] call BCT_waitUntil;
	private _tPause = time;
	private _state = _u getVariable ["bcombat_fire_state", createHashMap];
	private _kind = if (_paused) then { _state getOrDefault ["pauseKind", "full"] } else { "" };
	[_kind, _expect, format ["%1: pause kind (onTheMove=%2 speed=%3 speedMode=%4)", _tag, [_u] call bcombat_fnc_is_on_the_move, (vectorMagnitude velocity _u) toFixed 1, speedMode _grp]] call BCT_assertEqual;

	// The dev overlay's label names the outcome (bcombat_fnc_debug_unit_sample, sampled where the soldier is local).
	private _label = ([_u] call bcombat_fnc_debug_unit_sample) select 1;
	private _want = ["fire on the move", format ["paused to fire (%1)", _expect]] select (_expect != "");
	[_want in _label, format ["%1: the overlay label should say '%2' (label=%3)", _tag, _want, _label]] call BCT_assertTrue;

	switch (_expect) do {
		case "": {
			// Never stopped by bCombat while the task runs, and still walking.
			private _stopped = false;
			private _until = time + 4;
			while { time < _until } do {
				if (_u getVariable ["bcombat_fire_stopped", false] || { getForcedSpeed _u == bcombat_fire_pause_speed }) then { _stopped = true; };
				sleep 0.1;
			};
			[!_stopped, format ["%1: no fire pause while on the move", _tag]] call BCT_assertTrue;
			// Whether it then walks on is the engine's call: under load the switch to COMBAT and turning to the target
			// sometimes held a walking soldier for a few seconds (1 run in 10), and at 30 m the engine may halt it to
			// engage by itself. bench_advance measures the movement; this logs it.
			diag_log format ["[BCOMBAT_TEST] INFO test_fire_pause %1: moved %2 m in 4 s on the move", _tag, (_u distance2D _p1) toFixed 1];
		};
		case "short": {
			[getForcedSpeed _u, bcombat_fire_pause_speed, format ["%1: the burst stops the soldier", _tag]] call BCT_assertEqual;
			private _released = [{ !(_u getVariable ["bcombat_fire_stopped", false]) }, bcombat_fire_pause_short_end + 1.5, 0.05] call BCT_waitUntil;
			[_released, format ["%1: the short pause should end by itself within its hard end", _tag]] call BCT_assertTrue;
			// Its natural end gives the speed back. Whether the soldier then walks on at 30 m is the engine's call: it
			// sometimes halts a soldier to engage a close enemy by itself.
			private _freed = [{ getForcedSpeed _u != bcombat_fire_pause_speed }, 1, 0.05] call BCT_waitUntil;
			[_freed, format ["%1: the end of the burst should give the speed back (speed=%2)", _tag, getForcedSpeed _u]] call BCT_assertTrue;
			// A new engagement right after the burst fires on the move: bursts do not chain into a standing halt.
			[_u] call bcombat_fnc_task_clear;
			sleep 0.2;
			[_u, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_e, 2]] call bcombat_fnc_task_set;
			private _window = (_tPause + bcombat_fire_pause_short_gap - 0.3) - time;
			if (_window > 0.5) then {
				private _again = [{ _u getVariable ["bcombat_fire_stopped", false] }, _window, 0.05] call BCT_waitUntil;
				[_again, format ["%1: no second burst within the gap (%2 s checked)", _tag, _window toFixed 1]] call BCT_assertFalse;
			} else {
				diag_log format ["[BCOMBAT_TEST] INFO test_fire_pause %1: gap check skipped, only %2 s left", _tag, _window toFixed 1];
			};
		};
		default {
			// Keep the fire clock fresh so load jitter does not end the pause before the check.
			_u setVariable ["bcombat_fire_time", time];
			sleep 1.2;
			_u setVariable ["bcombat_fire_time", time];
			sleep 1.2;
			[_u getVariable ["bcombat_fire_stopped", false], format ["%1: the full pause should still hold after 2.4 s", _tag]] call BCT_assertTrue;
			[getForcedSpeed _u, bcombat_fire_pause_speed, format ["%1: the full pause holds the speed", _tag]] call BCT_assertEqual;
		};
	};

	[_u] call bcombat_fnc_task_clear;
	private _restored = [{ getForcedSpeed _u == -1 && { !(_u getVariable ["bcombat_fire_stopped", false]) } }, 2, 0.05] call BCT_waitUntil;
	[_restored, format ["%1: the speed cap should be restored after the task (speed=%2)", _tag, getForcedSpeed _u]] call BCT_assertTrue;
	[currentCommand _u != "STOP", format ["%1: no STOP left behind (cmd=%2)", _tag, currentCommand _u]] call BCT_assertTrue;

	[[_u, _e]] call BCT_cleanup;
	{ deleteVehicle _x; } forEach _objs;
} forEach _cases;

bcombat_allow_overwatch = _savedOverwatch;
bcombat_overwatch_mode = _savedOverwatchMode;
bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
