// Quiet COMBAT advance, followed by an edit of the current waypoint. Keep the
// original roster. Concurrent travel counts net motion along the ordered axis.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
// Full detail: with nobody connected every soldier is beyond the shipped detail distance, and bCombat's reactions
// to fire, its cover search and its hearing would not run. A benchmark shows the soldier a player meets nearby.
private _savedDetail = bcombat_degradation_distance;
bcombat_degradation_distance = -1;
private _scenarios = [
	["formation_turn", 110, 4, "COMBAT"]
];
{
	_x params ["_name", "_window", "_trials", "_behaviour"];
	if !([_name] call BCB_runScenario) then { continue };
	call BCB_beginIsolationCheck;
	private _cases = [];
	for "_lane" from 0 to (_trials - 1) do {
		private _base = [1500 + 3000 * _lane, 1700, 0];
		private _g = createGroup [west, true];
		private _team = [];
		{
			private _pos = _base vectorAdd _x;
			private _class = ["B_Soldier_TL_F", "B_Soldier_AR_F"] param [_forEachIndex, "B_Soldier_F"];
			private _u = _g createUnit [_class, _pos, [], 0, "NONE"];
			[_u, _lane] call BCB_watchTrialUnit;
			_u setPosATL _pos;
			_u setDir 0;
			_u allowDamage false;
			_team pushBack _u;
		} forEach [[0,0,0], [5,-5,0], [-5,-5,0], [10,-10,0], [-10,-10,0], [15,-15,0]];
		_g setBehaviour _behaviour;
		_g setCombatMode "YELLOW";
		_g setSpeedMode "NORMAL";
		_cases pushBack [_team, _base vectorAdd [0,550,0]];
	};
	{
		{ [[_x, 8] call BCT_waitUnitInit, "formation member initialized"] call BCT_assertTrue } forEach (_x select 0);
	} forEach _cases;
	{
		_x params ["_team", "_goal"];
		private _wp = (group (_team select 0)) addWaypoint [_goal, 0];
		_wp setWaypointType "MOVE";
		_x pushBack _wp;
	} forEach _cases;
	private _start = time;
	sleep 6;
	private _previous = time;
	{
		private _north = (_x select 0) apply { (getPosATL _x) select 1 };
		_x append [_north, _north, 0, 0];
	} forEach _cases;
	while { _previous - _start < 66 } do {
		sleep 1;
		private _now = time;
		{
			_x params ["_team", "", "", "", "_last", "_samples", "_together"];
			_team call BCB_sampleTrialTargets;
			private _north = _team apply { (getPosATL _x) select 1 };
			private _moving = 0;
			{
				if (_x - (_last select _forEachIndex) > _now - _previous) then { _moving = _moving + 1 };
			} forEach _north;
			_x set [4, _north];
			_x set [5, _samples + 1];
			if (_moving >= 4) then { _x set [6, _together + 1] };
		} forEach _cases;
		_previous = _now;
	};
	{
		_x params ["_team", "", "_wp"];
		private _east = (getPosATL (leader (_team select 0))) vectorAdd [190,0,0];
		_x append [_team apply { (getPosATL _x) select 0 }, _east];
		_wp setWaypointPosition [_east, 0];
	} forEach _cases;
	while { time - _start < _window } do {
		sleep 1;
		{ (_x select 0) call BCB_sampleTrialTargets } forEach _cases;
	};
	{
		_x params ["_team", "", "", "_initial", "_last", "_samples", "_together", "_turn", "_east"];
		private _lead = leader (_team select 0);
		private _northGain = [];
		private _eastGain = [];
		private _sumNorth = 0;
		private _sumEast = 0;
		{
			private _dy = (_last select _forEachIndex) - (_initial select _forEachIndex);
			private _dx = ((getPosATL _x) select 0) - (_turn select _forEachIndex);
			_northGain pushBack _dy;
			_eastGain pushBack _dx;
			_sumNorth = _sumNorth + _dy;
			_sumEast = _sumEast + _dx;
		} forEach _team;
		[_name, _forEachIndex, [
			["meanNorth", (_sumNorth / count _team) toFixed 1], ["leastNorth", (selectMin _northGain) toFixed 1],
			["fourMoving", (_together / (_samples max 1)) toFixed 3],
			["meanEast", (_sumEast / count _team) toFixed 1], ["leastEast", (selectMin _eastGain) toFixed 1],
			["eastPlan", parseNumber (((expectedDestination _lead) select 0) distance2D _east < 3)],
			["maxGap", (selectMax (_team apply { _x distance2D _lead })) toFixed 1]
		]] call BCB_emit;
		[_team] call BCT_cleanup;
	} forEach _cases;
	[_name] call BCB_endIsolationCheck;
} forEach _scenarios;
bcombat_degradation_distance = _savedDetail;
