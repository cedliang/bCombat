// What an earlier fight leaves on a piece of ground. Written by docs/research/probes/used_ground/run.py into the mission as a benchmark.
// Up to nine lanes, 2.6 km or more apart, each with its own case: [name, first scene, cleanup, second side, [seconds after the cleanup, ...], behaviour of the walkers, seconds].
// First scene (75 s): six riflemen walk north on a MOVE waypoint. Two enemies 170 m north-east fire on them for 25 s, nobody can be
// hurt. At 40 s three enemies open fire from 110 m, 35 degrees right of the route, and the squad can be hurt.
//   full      as above                       nodeath  the squad cannot be hurt
//   contact   the first two only, 25 s       silent   the first two only, known to the squad, holding fire
//   unknown   the first two only, disarmed and 700 m of open ground away behind a wall, never known to anyone
//   walk      no enemy at all                corpses  no enemy, half the squad dies and is deleted like the rest
//   none      nobody
// Cleanup, always every soldier and group:
//   bench     as the benchmarks do            all     and every object, weapon and crater left within 400 m
//   killed    the enemies die first, 3 s before they are deleted            dead   the same, and their bodies stay
//   moved     the enemies are put 500 m further east and deleted 0.5 s later       movedseen  the same, revealed to the squad there first
//   killedstay, gonestay, movedstay   the enemies die, are deleted or are put 500 m further east, and the squad lives on for 90 s
//   The next ones last the case's seconds. With them the first two enemies of a full scene die as well and are not deleted alive.
//   kill      the enemies die, the squad lives on, then all are deleted     killall  everybody dies first
//   bury      the enemies die and are deleted at once, the squad lives on   widow    the squad is deleted, then the enemies die
//   join      the enemies join a side friendly to the squad's               captive  the enemies are made captive
//   witness   as widow, but a new soldier of the squad's side is told of the enemies before they die and lives on
//   both      one new soldier of each side is told of everybody on the other, then everybody but the two dies
//   forget    every squad member forgets every enemy first (forgetTarget)
// Then, after each wait, soldiers of the second side get a MOVE waypoint 1,400 m north: a squad of six on the squad's old start and
// single riflemen at offsets. Nobody meets anybody. For each: the first planned route (its farthest point left or right of the
// straight line) and where he is after 10 s. Walks take 14 s and are deleted. No command goes to anyone else.
// A reset, if the mission has one, runs once for the whole mission 25 s after the last lane's first walk, when every soldier is gone:
//   centers  deleteCenter and createCenter for the three sides      friend  the sides made friends for 5 s, then enemies again
//   skip     skipTime 6                                             groups  every group without soldiers deleted
call compile preprocessFileLineNumbers "bench\helpers.sqf";
UG_cases = call compile preprocessFileLineNumbers "used_ground_cases.sqf";
(call compile preprocessFileLineNumbers "used_ground_mode.sqf") params ["_offsets", "_reset"];
UG_offsets = _offsets;
if (["ug"] call BCB_runScenario) then {
	bcombat_degradation_distance = -1;
	resistance setFriend [east, 0]; east setFriend [resistance, 0];
	resistance setFriend [west, 1]; west setFriend [resistance, 1];
	UG_men = {
		params ["_side", "_class", "_places", "_harm"];
		private _g = createGroup [_side, true];
		_places apply {
			private _u = _g createUnit [_class, _x, [], 0, "NONE"];
			_u setPosATL _x;
			_u allowDamage _harm;
			_u allowFleeing 0;
			_u
		}
	};
	UG_foes = {
		params ["_places", "_from", "_team", "_fire"];
		private _all = [east, "O_Soldier_F", _places, false] call UG_men;
		{ _x setDir _from; _x disableAI "PATH"; _x setSkill 0.3; _x setSkill ["aimingAccuracy", 0.15] } forEach _all;
		(group (_all select 0)) setBehaviour "COMBAT";
		(group (_all select 0)) setCombatMode (["BLUE", "RED"] select _fire);
		{ private _foe = _x; { _foe reveal [_x, 4]; if (!_fire) then { _x reveal [_foe, 4] } } forEach _team } forEach _all;
		_all
	};
	UG_lane = {
		params ["_id", "_case", "_base"];
		_case params ["_name", "_first", "_clean", "_second", "_waits", ["_mood", "AWARE"], ["_secs", 0]];
		private _bodies = [];
		private _team = [];
		private _foes = [];
		private _known = -1;
		private _dead = 0;
		if (_first != "none") then {
			_team = [west, "B_Soldier_F", [[0,0,0],[5,-5,0],[-5,-5,0],[10,-10,0],[-10,-10,0],[15,-15,0]] apply { _base vectorAdd _x }, false] call UG_men;
			private _g = group (_team select 0);
			_g setBehaviour "AWARE";
			_g setCombatMode "YELLOW";
			sleep 2;
			(_g addWaypoint [_base vectorAdd [0, 1400, 0], 0]) setWaypointType "MOVE";
			private _wall = [];
			if !(_first in ["walk", "corpses"]) then {
				private _spots = [[120,120,0],[132,112,0]];
				if (_first == "unknown") then {
					_spots = [[120,700,0],[132,692,0]];
					for "_x" from 96 to 156 step 4 do {
						_wall pushBack createVehicle ["Land_CncWall4_F", _base vectorAdd [_x, 684, 0], [], 0, "CAN_COLLIDE"];
					};
				};
				_foes = [_spots apply { _base vectorAdd _x }, 225, [_team, []] select (_first == "unknown"), !(_first in ["silent", "unknown"])] call UG_foes;
				if (_first == "unknown") then { { removeAllWeapons _x } forEach _foes };
			};
			sleep 25;
			private _long = _first in ["full", "nodeath"];
			if (_long) then {
				if (_secs > 0) then { { _x allowDamage true; _x setDamage 1 } forEach _foes; _bodies = _foes } else { { deleteVehicle _x } forEach _foes };
				_foes = [];
			};
			sleep 15;
			if (_long) then {
				private _spot = (leader _g) getPos [110, 35];
				_foes = [[-1, 0, 1] apply { private _p = _spot getPos [6 * _x, 125]; [_p select 0, _p select 1, 0] }, 215, _team, true] call UG_foes;
				{ _x allowDamage (_first == "full") } forEach _team;
			};
			if (_first == "corpses") then { { if (_forEachIndex > 2) then { _x allowDamage true; _x setDamage 1 } } forEach _team };
			sleep 35;
			_known = 0;
			{ private _foe = _x; { _known = _known max (_x knowsAbout _foe) } forEach _team } forEach _foes;
			_dead = { !alive _x } count _team;
			if (_clean == "forget") then { { private _foe = _x; { (group _x) forgetTarget _foe } forEach _team } forEach _foes };
			if (_clean in ["killed", "dead"]) then { { _x allowDamage true; _x setDamage 1 } forEach _foes; sleep 3 };
			if (_clean in ["moved", "movedseen"]) then {
				{ _x setPosATL ((getPosATL _x) vectorAdd [500, 0, 0]) } forEach _foes;
				sleep 0.2;
				if (_clean == "movedseen") then { { private _foe = _x; { _x reveal [_foe, 4] } forEach _team } forEach _foes };
				sleep 0.3;
				{ private _foe = _x; diag_log text format ["[UG] foe %1 %2 at=%3 believed=%4", _id, _name, (getPosATL _foe) vectorDiff _base, ((leader (group (_team select 0))) getHideFrom _foe) vectorDiff _base] } forEach _foes;
			};
			if (_clean == "killedstay") then { { _x allowDamage true; _x setDamage 1 } forEach _foes };
			if (_clean == "gonestay") then { { deleteVehicle _x } forEach _foes };
			if (_clean == "movedstay") then { { _x setPosATL ((getPosATL _x) vectorAdd [500, 0, 0]) } forEach _foes };
			if (_clean in ["killedstay", "gonestay", "movedstay"]) then { sleep 90 };
			if (_secs > 0) then {
				if (_clean in ["witness", "both"]) then {
					{
						_x params ["_side", "_class", "_dx", "_others"];
						private _new = ([_side, _class, [_base vectorAdd [_dx, -300, 0]], false] call UG_men) select 0;
						_new setCaptive true;
						_new disableAI "PATH";
						{ _new reveal [_x, 4] } forEach _others;
						_bodies pushBack _new;
					} forEach ([[west, "B_Soldier_F", -300, _foes]] + ([[], [[east, "O_Soldier_F", 300, _team]]] select (_clean == "both")));
				};
				if (_clean in ["widow", "witness"]) then { { deleteVehicle _x } forEach _team; sleep 1 };
				switch (_clean) do {
					case "join": { private _friends = createGroup [resistance, true]; _foes joinSilent _friends };
					case "captive": { { _x setCaptive true } forEach _foes };
					default { { _x allowDamage true; _x setDamage 1 } forEach ([_foes, _foes + _team] select (_clean in ["killall", "both"])) };
				};
				if (_clean == "bury") then { sleep 0.5; { deleteVehicle _x } forEach (_foes + _bodies) };
				sleep _secs;
			};
			private _old = [_team + _foes, _team] select (_clean == "dead");
			private _groups = (_team + _foes) apply { group _x };
			{ deleteVehicle _x } forEach (_old + _wall + _bodies);
			sleep 0.1;
			{ if (!isNull _x && { units _x isEqualTo [] }) then { deleteGroup _x } } forEach _groups;
			if (_clean == "all") then {
				{ if !(_x isKindOf "Logic") then { deleteVehicle _x } } forEach ((nearestObjects [_base vectorAdd [0, 150, 0], [], 400]) select { !(_x isKindOf "CAManBase") });
			};
		} else {
			sleep 77;
		};
		private _cleaned = time;
		private _left = count (nearestObjects [_base vectorAdd [0, 150, 0], [], 400]);
		diag_log text format ["[UG] lane %1 %2 first=%3 clean=%4 second=%5 known=%6 dead=%7 left=%8", _id, _name, _first, _clean, _second, _known toFixed 1, _dead, _left];
		{
			private _wait = _x;
			sleep ((_cleaned + _wait - time) max 0.5);
			private _side = [west, resistance, east] select (["west", "guer", "east"] find _second);
			private _class = ["B_Soldier_F", "I_soldier_F", "O_Soldier_F"] select (["west", "guer", "east"] find _second);
			private _walkers = [];
			{
				private _at = _base vectorAdd [_x select 0, _x select 1, 0];
				private _places = [[_at], [[0,0,0],[5,-5,0],[-5,-5,0],[10,-10,0],[-10,-10,0],[15,-15,0]] apply { _at vectorAdd _x }] select (_forEachIndex == 0);
				private _men = [_side, _class, _places, false] call UG_men;
				private _g = group (_men select 0);
				_g setBehaviour _mood;
				_g setCombatMode "YELLOW";
				private _u = _men select 0;
				_u setVariable ["UG_at", _at];
				_u addEventHandler ["PathCalculated", {
					params ["_who", "_path"];
					if (!isNil { _who getVariable "UG_route" } || { count _path < 2 }) exitWith {};
					private _at = _who getVariable "UG_at";
					private _side = 0;
					private _long = 0;
					{
						private _dx = (_x select 0) - (_at select 0);
						if (abs _dx > abs _side) then { _side = _dx };
						if (_forEachIndex > 0) then { _long = _long + (_x distance2D (_path select (_forEachIndex - 1))) };
					} forEach _path;
					_who setVariable ["UG_route", [count _path, _side, _long, (_path select -1) select 1]];
				}];
				_walkers pushBack [_x, _u, _men, _at];
			} forEach UG_offsets;
			sleep 2;
			{ ((group (_x select 1)) addWaypoint [(_x select 3) vectorAdd [0, 1400, 0], 0]) setWaypointType "MOVE" } forEach _walkers;
			sleep 10;
			{
				_x params ["_offset", "_u", "", "_at"];
				private _p = getPosATL _u;
				(_u getVariable ["UG_route", [0, 0, 0, _at select 1]]) params ["_n", "_dev", "_len", "_end"];
				diag_log text format ["[UG] walk %1 %2 wait=%3 dx=%4 dy=%5 x10=%6 y10=%7 dev=%8 n=%9 len=%10 end=%11", _id, _name, _wait, _offset select 0, _offset select 1,
					((_p select 0) - (_at select 0)) toFixed 1, ((_p select 1) - (_at select 1)) toFixed 1, _dev toFixed 0, _n, _len toFixed 0, (_end - (_at select 1)) toFixed 0];
			} forEach _walkers;
			{ { deleteVehicle _x } forEach (_x select 2) } forEach _walkers;
			if (_forEachIndex == 0) then { UG_walked = UG_walked + 1 };
		} forEach _waits;
	};
	UG_walked = 0;
	private _scripts = [];
	{
		private _base = [1300 + 2800 * (_forEachIndex mod 3), 1000 + 2650 * floor (_forEachIndex / 3), 0];
		_scripts pushBack ([_forEachIndex, _x, _base] spawn UG_lane);
	} forEach UG_cases;
	if (_reset != "none") then {
		waitUntil { sleep 1; UG_walked >= count UG_cases };
		sleep 25;
		private _relations = [[west, east], [east, west], [resistance, east], [east, resistance], [resistance, west], [west, resistance]] apply { [_x select 0, _x select 1, (_x select 0) getFriend (_x select 1)] };
		private _before = [count allUnits, count allDeadMen, count allGroups];
		if (_reset in ["groups", "centers"]) then { { if (units _x isEqualTo []) then { deleteGroup _x } } forEach +allGroups };
		if (_reset == "centers") then { { deleteCenter _x; createCenter _x } forEach [west, east, resistance] };
		if (_reset == "friend") then { { (_x select 0) setFriend [_x select 1, 1] } forEach _relations; sleep 5 };
		if (_reset == "skip") then { skipTime 6 };
		if (_reset in ["friend", "centers"]) then { { (_x select 0) setFriend [_x select 1, _x select 2] } forEach _relations };
		diag_log text format ["[UG] reset %1 before=%2 groups=%3 enemies=%4", _reset, _before, count allGroups, west getFriend east];
	};
	waitUntil { sleep 1; _scripts findIf { !scriptDone _x } < 0 };
	["ug", 0, [["lanes", count UG_cases]]] call BCB_emit;
};
