// Six original soldiers, north then an edit east through the live stride.
// Lanes 0/1 are quiet: open ground and a staggered wall. Lanes 2/3 meet two
// opponents on open ground, who go after 24 s (YELLOW/RED). Lanes 4/5 are
// 2/3 with the wall of lane 1, so that cover moves have somewhere to go.
// The lanes stand in two rows of three, 2.7 km and 3 km apart, all on the map.
// Compare by lane as well as across all six.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
// Full detail: with nobody connected every soldier is beyond the shipped detail distance, and bCombat's reactions
// to fire, its cover search and its hearing would not run. A benchmark shows the soldier a player meets nearby.
private _savedDetail = bcombat_degradation_distance;
// Who was asked about a renewed formation order, who got one and what he did next (docs/plans/alarm_renewal.md).
private _savedLevels = +bcombat_debug_levels;
bcombat_debug_levels pushBackUnique 80;
bcombat_degradation_distance = -1;
private _scenarios = [
	["stride_pause", 75, 6, "COMBAT"]
];
{
	_x params ["_name", "_window", "_trials", "_behaviour"];
	if !([_name] call BCB_runScenario) then { continue };
	call BCB_beginIsolationCheck;
	private _cases = [];
	BCB_shots = createHashMap;
	BCB_lastShot = createHashMap;
	for "_lane" from 0 to (_trials - 1) do {
		private _base = [1400 + 2700 * (_lane mod 3), 1500 + 3000 * floor (_lane / 3), 0];
		private _g = createGroup [west, true];
		private _team = [];
		private _opposition = [];
		private _walls = [];
		{
			private _pos = _base vectorAdd _x;
			private _class = ["B_Soldier_TL_F", "B_Soldier_AR_F"] param [_forEachIndex, "B_Soldier_F"];
			private _u = _g createUnit [_class, _pos, [], 0, "NONE"];
			[_u, _lane] call BCB_watchTrialUnit;
			[_u] call BCB_trackShots;
			_u setPosATL _pos;
			_u setDir 0;
			_u allowDamage false;
			_u allowFleeing 0;
			_team pushBack _u;
		} forEach [[0,0,0],[5,-5,0],[-5,-5,0],[10,-10,0],[-10,-10,0],[15,-15,0]];
		_g setBehaviour _behaviour;
		_g setCombatMode (["YELLOW","RED"] select (_lane in [3, 5]));
		if (_lane in [1, 4, 5]) then {
			{
				_x params ["_dx", "_dy"];
				private _o = createVehicle ["Land_CncWall4_F", _base vectorAdd [_dx,_dy,0], [], 0, "CAN_COLLIDE"];
				_o setDir 0;
				_walls pushBack _o;
			} forEach [[-10,21],[-5,21],[0,21],[4,49],[9,49],[14,49]];
		};
		if (_lane >= 2) then {
			private _other = createGroup [east, true];
			{
				private _pos = _base vectorAdd [_x,170,0];
				private _u = _other createUnit ["O_Soldier_F", _pos, [], 0, "NONE"];
				[_u, _lane] call BCB_watchTrialUnit;
				_u setPosATL _pos;
				_u setDir 180;
				_u allowDamage false;
				_u allowFleeing 0;
				_u disableAI "PATH";
				_opposition pushBack _u;
			} forEach [-6,6];
			_other setBehaviour "COMBAT";
			_other setCombatMode "YELLOW";
		};
		_cases pushBack [_team, _base, _opposition, _walls];
	};
	{
		{ [[_x, 8] call BCT_waitUnitInit, "stride actor initialized"] call BCT_assertTrue } forEach ((_x select 0) + (_x select 2));
	} forEach _cases;

	// Observe dispatch separately from motion. Keep the original unscheduled boundary.
	BCB_refresh = bcombat_fnc_try_refresh_formation;
	bcombat_fnc_try_refresh_formation = {
		if (canSuspend) exitWith { [bcombat_fnc_try_refresh_formation, _this] call CBA_fnc_directCall };
		params ["_u"];
		private _issued = _this call BCB_refresh;
		if (_issued) then {
			_u setVariable ["BCB_count", 1 + (_u getVariable ["BCB_count", 0])];
		};
		_issued
	};
	{
		_x params ["_team", "_base", "_opposition"];
		private _wp = (group (_team select 0)) addWaypoint [_base vectorAdd [0,400,0], 0];
		_wp setWaypointType "MOVE";
		if (_opposition isNotEqualTo []) then {
			(_team select 0) reveal [_opposition select 0, 1.5];
			(_opposition select 0) reveal [_team select 0, 1.5];
		};
		private _north = _team apply { getPosATL _x select 1 };
		_x append [_wp, _north, _north, 0, 0, 0, 0, [], [], []];
	} forEach _cases;
	private _start = time;
	private _last = _start;
	while { _last - _start < _window } do {
		sleep 0.5;
		private _now = time;
		private _t = _now - _start;
		{
			_x params ["_team","_base","_opposition","","_wp","_initial","_lastN","_n","_four","_pauses","_through","_restart","_turn","_east"];
			private _lane = _forEachIndex;
			private _case = _x;
			private _lead = _team select 0;
			(_team + _opposition) call BCB_sampleTrialTargets;
			private _north = _team apply { getPosATL _x select 1 };
			if (_t >= 24 && { _restart isEqualTo [] }) then {
				[_opposition] call BCT_cleanup;
				_case set [2, []];
				_case set [11, _north];
			};
			if (_t >= 47 && { _turn isEqualTo [] }) then {
				private _point = (getPosATL _lead) vectorAdd [190,0,0];
				_case set [12, _team apply { getPosATL _x select 0 }];
				_case set [13, _point];
				_wp setWaypointPosition [_point, 0];
			};
			private _moving = 0;
			private _rows = [];
			{
				private _i = _forEachIndex;
				private _dy = (_north select _i) - (_lastN select _i);
				if (_turn isEqualTo []) then {
					if (_dy > (_now - _last)) then {
						_moving = _moving + 1;
						private _stride = (_x getVariable ["BCB_stride", 0]) + _dy;
						_x setVariable ["BCB_stride", _stride];
						_x setVariable ["BCB_best", _stride max (_x getVariable ["BCB_best", 0])];
					} else {
						_x setVariable ["BCB_stride", 0];
					};
					if (_restart isNotEqualTo [] && { _north select _i > (_restart select _i) + 1 }
						&& { isNil { _x getVariable "BCB_metre" } }) then {
						_x setVariable ["BCB_metre", _t - 24];
					};
				};
				private _pos = (getPosATL _x) vectorDiff _base;
				_rows pushBack [round ((_pos select 0) * 10), round ((_pos select 1) * 10), currentCommand _x,
					_team find (formLeader _x), _x getVariable ["BCB_count", 0], BCB_shots getOrDefault [netId _x, 0],
					parseNumber ([_x,"move"] call bcombat_fnc_owner_holds), parseNumber (!isNull assignedTarget _x)];
			} forEach _team;
			diag_log format ["[STRIDE] %1", [_lane, round (_t * 100), _rows]];
			if (_turn isEqualTo []) then {
				_case set [6, _north];
				_case set [7, _n + 1];
				if (_moving >= 4) then { _case set [8, _four + 1] };
				if (abs ((_north select 0) - (_lastN select 0)) < 0.3 * (_now - _last)) then {
					_case set [9, _pauses + 1];
					if (_moving >= 3) then { _case set [10, _through + 1] };
				};
			};
		} forEach _cases;
		_last = _now;
	};
	bcombat_fnc_try_refresh_formation = BCB_refresh;
	BCB_refresh = nil;
	{
		_x params ["_team","","","_walls","","_initial","_lastN","_n","_four","_pauses","_through","_restart","_turn","_east"];
		private _northGain = [];
		private _eastGain = [];
		private _sumNorth = 0;
		private _sumEast = 0;
		private _recovery = 0;
		private _stride = 0;
		private _metre = 0;
		private _shots = 0;
		private _orders = 0;
		{
			private _i = _forEachIndex;
			private _dy = (_lastN select _i) - (_initial select _i);
			private _dx = (getPosATL _x select 0) - (_turn select _i);
			_northGain pushBack _dy;
			_eastGain pushBack _dx;
			_sumNorth = _sumNorth + _dy;
			_sumEast = _sumEast + _dx;
			_recovery = _recovery + (_lastN select _i) - (_restart select _i);
			_stride = _stride + (_x getVariable ["BCB_best",0]);
			_metre = _metre + (_x getVariable ["BCB_metre",23]);
			_shots = _shots + (BCB_shots getOrDefault [netId _x,0]);
			_orders = _orders + (_x getVariable ["BCB_count",0]);
		} forEach _team;
		[_name, _forEachIndex, [
			["meanNorth", (_sumNorth / 6) toFixed 1], ["leastNorth", (selectMin _northGain) toFixed 1],
			["fourMoving", (_four / (_n max 1)) toFixed 3], ["pauses", _pauses], ["threeThrough", _through],
			["meanBestStride", (_stride / 6) toFixed 1], ["restartMetreS", (_metre / 6) toFixed 1],
			["restartGain", (_recovery / 6) toFixed 1], ["shots", _shots], ["renewals", _orders],
			["meanEast", (_sumEast / 6) toFixed 1], ["leastEast", (selectMin _eastGain) toFixed 1],
			["eastPlan", parseNumber (((expectedDestination (_team select 0)) select 0) distance2D _east < 3)]
		]] call BCB_emit;
		[_team] call BCT_cleanup;
		{ deleteVehicle _x } forEach _walls;
	} forEach _cases;
	[_name] call BCB_endIsolationCheck;
	BCB_shots = nil;
	BCB_lastShot = nil;
} forEach _scenarios;
bcombat_degradation_distance = _savedDetail;
bcombat_debug_levels = _savedLevels;
