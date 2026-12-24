// A completed waypoint leaves its successor's index readable. Send a
// screened sound north as a group MOVE east activates, after planning, or
// not at all. Keep normal maintenance and independent per-member outcomes.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
// Full detail: with nobody connected every soldier is beyond the shipped detail distance, and bCombat's reactions
// to fire, its cover search and its hearing would not run. A benchmark shows the soldier a player meets nearby.
private _savedDetail = bcombat_degradation_distance;
bcombat_degradation_distance = -1;
private _scenarios = [
	["route_onset", 40, 2, "onset"],
	["route_established", 40, 2, "established"],
	["route_silent", 40, 2, "silent"]
];
{
	_x params ["_name", "_window", "_trials", "_when"];
	if !([_name] call BCB_runScenario) then { continue };
	call BCB_beginIsolationCheck;
	private _cases = [];
	for "_lane" from 0 to (_trials - 1) do {
		private _base = [1500 + 3000 * _lane, 1700 + 1400 * _forEachIndex, 0];
		private _g = createGroup [west, true];
		private _team = [];
		{
			private _pos = _base vectorAdd _x;
			private _u = _g createUnit ["B_Soldier_F", _pos, [], 0, "NONE"];
			[_u, _lane] call BCB_watchTrialUnit;
			_u setPosATL _pos;
			_u setDir 0;
			_u allowDamage false;
			_team pushBack _u;
		} forEach [[0,0,0], [5,-5,0], [-5,-5,0], [10,-10,0]];
		_g setBehaviour "AWARE";
		_g setCombatMode "YELLOW";
		{ _x doFollow (leader _g) } forEach (_team select [1]);
		private _first = _g addWaypoint [_base, 0];
		_first setWaypointType "MOVE";
		_first setWaypointCompletionRadius 8;
		_g setCurrentWaypoint _first;

		private _sound = _base vectorAdd [0, 58, 0];
		private _walls = [-6.15, 0, 6.15] apply {
			createVehicle ["Land_Cargo20_blue_F", _sound vectorAdd [_x,-5,0], [], 0, "CAN_COLLIDE"]
		};
		private _source = [east, _sound] call BCT_spawnUnit;
		[_source, _lane] call BCB_watchTrialUnit;
		_source disableAI "ALL";
		_source setPosATL _sound;
		_source allowDamage false;
		_cases pushBack [_team, _source, _walls, _sound, _base vectorAdd [86,0,0]];
	};
	{
		private _team = _x select 0;
		{ [[_x, 8] call BCT_waitUnitInit, "route group initialized"] call BCT_assertTrue } forEach _team;
	} forEach _cases;
	private _activate = {
		params ["_g", "_east"];
		private _index = currentWaypoint _g;
		private _wp = _g addWaypoint [_east, 0];
		_wp setWaypointType "MOVE";
		_wp setWaypointCompletionRadius 0;
		_g setCurrentWaypoint _wp;
		[currentWaypoint _g, _index, "waypoint reused the completed index"] call BCT_assertEqual;
	};
	{
		_x params ["_team", "_source", "", "_sound", "_east"];
		private _ldr = _team select 0;
		private _g = group _ldr;
		[[{ currentWaypoint _g == count waypoints _g && { currentCommand _ldr == "" } }, 8] call BCT_waitUntil,
			"first waypoint completed"] call BCT_assertTrue;
		if (_when == "established") then {
			[_g, _east] call _activate;
			[[{ currentCommand _ldr == "MOVE" && { ((expectedDestination _ldr) select 0) distance2D _east < 2 } }, 4] call BCT_waitUntil,
				"eastward plan established before sound"] call BCT_assertTrue;
		};
	} forEach _cases;
	private _t0 = time;
	{
		private _case = _x;
		_case params ["_team", "_source", "", "_sound", "_east"];
		private _ldr = _team select 0;
		isNil {
			if (_when != "established") then {
				[group _ldr, _east] call _activate;
				[currentCommand _ldr, "", "activation precedes the individual order"] call BCT_assertEqual;
			};
			[[_ldr, _source] call bcombat_fnc_is_visible, "screened sound"] call BCT_assertFalse;
			_case pushBack (_team apply { (getPosATL _x) select 0 });
			if (_when != "silent") then {
				[_source, objNull, _sound, 140, 1, "gunshot"] call bcombat_fnc_soundalert;
			};
			_case pushBack (parseNumber ([_ldr] call bcombat_fnc_scout_active));
			_case pushBack ({ [_x] call bcombat_fnc_scout_active } count (_team select [1]));
			_case pushBack ({ formLeader _x != _ldr } count (_team select [1]));
			false
		};
	} forEach _cases;
	while { time - _t0 < _window } do {
		sleep 0.5;
		{ (_x select 0) call BCB_sampleTrialTargets } forEach _cases;
	};
	{
		_x params ["_team", "_source", "_walls", "", "_east", "_starts", "_leaderSent", "_othersSent", "_split"];
		private _ldr = _team select 0;
		private _gain = 0;
		{ _gain = _gain + ((getPosATL _x) select 0) - (_starts select _forEachIndex) } forEach _team;
		private _lead = ((getPosATL _ldr) select 0) - (_starts select 0);
		[_name, _forEachIndex, [
			["leaderScout", _leaderSent], ["memberScouts", _othersSent], ["otherFormLeader", _split],
			["leaderEast", _lead toFixed 1], ["memberEast", ((_gain - _lead) / 3) toFixed 1],
			["leaderRemaining", (_ldr distance2D _east) toFixed 1]
		]] call BCB_emit;
		[_team + [_source] + _walls] call BCT_cleanup;
	} forEach _cases;
	[_name] call BCB_endIsolationCheck;
} forEach _scenarios;
bcombat_degradation_distance = _savedDetail;
