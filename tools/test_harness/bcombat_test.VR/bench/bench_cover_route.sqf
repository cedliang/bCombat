// A real cover detour, then a waypoint turn. Measure the original team even
// when Arma has passed formation leadership on to someone else.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
// Full detail: with nobody connected every soldier is beyond the shipped detail distance, and bCombat's reactions
// to fire, its cover search and its hearing would not run. A benchmark shows the soldier a player meets nearby.
private _savedDetail = bcombat_degradation_distance;
bcombat_degradation_distance = -1;
private _scenarios = [
	["turn_in_cover", 55, 4, true],
	["turn_after_cover", 55, 4, false]
];
{
	_x params ["_name", "_window", "_trials", "_during"];
	if !([_name] call BCB_runScenario) then { continue };
	call BCB_beginIsolationCheck;
	private _cases = [];
	for "_i" from 0 to (_trials - 1) do {
		private _base = [1000 + 3000 * (_i mod 2), 1000 + 3000 * floor (_i / 2), 0];
		private _g = createGroup [west, true];
		private _team = [];
		{
			private _u = _g createUnit ["B_Soldier_F", _base vectorAdd _x, [], 0, "NONE"];
			[_u, _i] call BCB_watchTrialUnit;
			_u allowDamage false;
			_team pushBack _u;
		} forEach [[0,0,0], [5,-5,0], [-5,-5,0], [10,-10,0]];
		_g setBehaviour "COMBAT";
		_g setCombatMode "YELLOW";
		_cases pushBack [_team, _base vectorAdd [0,300,0]];
	};
	{
		{ [[_x, 8] call BCT_waitUnitInit, "route member initialized"] call BCT_assertTrue } forEach (_x select 0);
	} forEach _cases;
	{
		_x params ["_team", "_north"];
		private _wp = (group (_team select 0)) addWaypoint [_north, 0];
		_wp setWaypointType "MOVE";
		_x pushBack _wp;
	} forEach _cases;
	private _start = time;
	sleep 5;
	{
		private _u = (_x select 0) select 0;
		private _spot = (getPosATL _u) vectorAdd [7,0,0];
		[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_spot, objNull, 2]]] call bcombat_fnc_task_set;
	} forEach _cases;
	while { time - _start < _window } do {
		{
			_x params ["_team", "", "_wp"];
			_team call BCB_sampleTrialTargets;
			if (count _x > 3) then { continue };
			private _u = _team select 0;
			private _phase = ["released", "holding"] select _during;
			private _event = [_u, _phase] call BCT_ownerLastEntry;
			// Still turn on a missed hold. Report the missed stimulus separately.
			private _hit = _event isNotEqualTo [] && { time - (_event select 0) >= ([2, 0.5] select _during) }
				&& { !_during || { currentCommand _u == "STOP" && { [_u, "move"] call bcombat_fnc_owner_holds } } };
			if (_hit || { time - _start > 22 }) then {
				private _east = (getPosATL _u) vectorAdd [230,0,0];
				_x append [_east, _team apply { _x distance2D _east }, _hit, time - _start];
				_wp setWaypointPosition [_east, 0];
			};
		} forEach _cases;
		sleep 0.2;
	};
	{
		_x params ["_team", "", "", "_east", "_before", "_hit", "_turn"];
		private _u = _team select 0;
		private _gain = [];
		{ _gain pushBack ((_before select _forEachIndex) - (_x distance2D _east)) } forEach _team;
		private _return = ([_u, "released"] call BCT_ownerLastEntry) param [4, ""];
		[_name, _forEachIndex, [
			["editInPhase", parseNumber _hit], ["turnSeconds", _turn toFixed 1],
			["held", parseNumber (([_u, "holding"] call BCT_ownerLastEntry) isNotEqualTo [])],
			["replayed", parseNumber (_return == "doMove prior move")], ["resumed", parseNumber (_return == "doFollow self")],
			["leaderGain", (_gain select 0) toFixed 1], ["leastGain", (selectMin _gain) toFixed 1],
			["maxGap", (selectMax (_team apply { _x distance2D _u })) toFixed 1],
			["endStop", parseNumber (currentCommand _u == "STOP")]
		]] call BCB_emit;
		[_team] call BCT_cleanup;
	} forEach _cases;
	[_name] call BCB_endIsolationCheck;
} forEach _scenarios;
bcombat_degradation_distance = _savedDetail;
