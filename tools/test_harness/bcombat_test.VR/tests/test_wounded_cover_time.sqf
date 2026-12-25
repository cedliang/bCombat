// The time limit of a wounded soldier's run to cover (lib/task.sqf bcombat_fnc_cover_wounded_until).
// Wounded legs walk at about 1 m/s, so 20 m take longer than the ordinary 10 s.
//   W1: with the part on (bcombat_cover_wounded_walk_on) he goes on past 10 s while he gets nearer, and arrives.
//   W2: with it off he is stopped at 10 s, part way.
//   W3: boxed in by walls he gets no nearer and is stopped at 10 s, rule or no rule.
//   W4: a whole soldier boxed in the same way keeps the ordinary limit.
//   W5: the walk ends at the upper bound even while he still gets nearer.
private _savedDetail = bcombat_degradation_distance;
private _savedHop = bcombat_allow_driven_movement;
private _savedOn = bcombat_cover_wounded_walk_on;
[_savedOn, "the part is on"] call BCT_assertTrue;
private _savedMax = bcombat_cover_wounded_max;
bcombat_degradation_distance = -1;
bcombat_allow_driven_movement = false;

private _cleanup = [];
private _mk = {
	params ["_x0", "_wounded", "_boxed"];
	private _base = [_x0, 7850, 0]; // where no other test has soldiers within 250 m
	private _u = [west, _base] call BCT_spawnUnit;
	_u allowFleeing 0;
	_u setDir 0;
	_cleanup pushBack _u;
	[[_u] call BCT_waitUnitInit, "soldier initialised"] call BCT_assertTrue;
	if (_wounded) then { _u setHitPointDamage ["hitLegs", 0.6]; };
	if (_boxed) then {
		{
			_x params ["_off", "_dir"];
			private _wall = createVehicle ["Land_CncWall4_F", _base vectorAdd _off, [], 0, "CAN_COLLIDE"];
			_wall setDir _dir;
			_wall setPosATL (_base vectorAdd _off);
			_cleanup pushBack _wall;
		} forEach [[[0, 2.2, 0], 0], [[0, -2.2, 0], 180], [[2.2, 0, 0], 90], [[-2.2, 0, 0], 270]];
	};
	_u
};
private _send = {
	params ["_u"];
	private _dest = (getPosATL _u) vectorAdd [0, 20, 0];
	_dest set [2, 0];
	_u setVariable ["bcombat_owner_log", []];
	_u setVariable ["BCT_sent", time];
	[[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_dest, objNull, 0, createHashMap], objNull, "request"]] call bcombat_fnc_task_set, "cover move admitted"] call BCT_assertTrue;
	_u setVariable ["BCT_dest", _dest];
};
// [arrived, timed out, seconds it took, metres left]
private _outcome = {
	params ["_u"];
	[{ !([_u] call bcombat_fnc_cover_moving) && { ([_u] call BCT_ownerEntries) findIf { (_x select 2) in ["holding", "arrived", "abandoned"] } >= 0 } }, 30, 0.1] call BCT_waitUntil;
	private _log = [_u] call BCT_ownerEntries;
	private _end = _log select { (_x select 2) in ["holding", "arrived", "abandoned"] };
	if (_end isEqualTo []) exitWith { [false, false, 99, _u distance2D (_u getVariable "BCT_dest"), _log] };
	_end = _end select 0;
	[(_end select 2) != "abandoned", (_end select 5) == "timed out", (_end select 0) - (_u getVariable "BCT_sent"), _u distance2D (_u getVariable "BCT_dest"), _log]
};

// All at once: with the part on.
private _w1 = [5000, true, false] call _mk;
private _w3 = [5060, true, true] call _mk;
private _w4 = [5120, false, true] call _mk;
{ [_x] call _send; } forEach [_w1, _w3, _w4];
{
	_x params ["_u", "_case", "_arrives"];
	private _r = [_u] call _outcome;
	_r params ["_arrived", "_timedOut", "_took", "_left", "_log"];
	diag_log format ["[BCOMBAT_TEST] INFO %1 arrived=%2 timed out=%3 after %4 s, %5 m left", _case, _arrived, _timedOut, _took toFixed 1, _left toFixed 1];
	if (_arrives) then {
		[_arrived && { _took > 10.5 }, format ["%1 should walk on past the ordinary limit and arrive (%2)", _case, _r]] call BCT_assertTrue;
	} else {
		[_timedOut && { _took >= 9.5 && { _took < 12.5 } }, format ["%1 should be stopped at the ordinary limit (%2)", _case, _r]] call BCT_assertTrue;
	};
} forEach [[_w1, "W1 a wounded soldier who gets nearer", true], [_w3, "W3 a wounded soldier who is stuck", false], [_w4, "W4 a whole soldier who is stuck", false]];

// With the part off.
bcombat_cover_wounded_walk_on = false;
private _w2 = [5180, true, false] call _mk;
[_w2] call _send;
([_w2] call _outcome) params ["", "_timedOut", "_took", "_left", "_log"];
[_timedOut && { _took < 12 } && { _left > 3 }, format ["W2 with the part off the ordinary limit stops him part way (%1 s, %2 m left, %3)", _took, _left, _log]] call BCT_assertTrue;

// The upper bound.
bcombat_cover_wounded_walk_on = true;
bcombat_cover_wounded_max = 13;
private _w5 = [5240, true, false] call _mk;
[_w5] call _send;
([_w5] call _outcome) params ["", "_timedOut", "_took", "_left", "_log"];
[_timedOut && { _took > 12 } && { _took < 14.5 } && { _left > 1 }, format ["W5 the upper bound ends the walk (%1 s, %2 m left, %3)", _took, _left, _log]] call BCT_assertTrue;

bcombat_degradation_distance = _savedDetail;
bcombat_allow_driven_movement = _savedHop;
bcombat_cover_wounded_walk_on = _savedOn;
bcombat_cover_wounded_max = _savedMax;
{ deleteVehicle _x; } forEach _cleanup;
