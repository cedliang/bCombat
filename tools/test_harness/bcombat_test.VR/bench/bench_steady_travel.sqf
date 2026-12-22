// Walks to cover under fire. In the first four scenes an enemy never seen before turns up in the frame of the order, and
// the cover task is submitted directly, so the choice of cover is the same on both builds and only the execution differs.
//   travel_open     14 m of open ground
//   travel_wall     a wall across the way
//   travel_member   a follower of a standing leader, wall across the way
//   travel_known    the enemy has been known for a while
//   travel_ambush   two squads of six on a route past scattered walls, each ambushed by four riflemen nobody has seen.
//                   They choose their covers themselves. The ambushers disappear 45 s later.
// arrived is within 2.5 m of the spot when the task ends or at 12 s. still counts seconds below 0.5 m/s before that,
// longest the longest such stop, prone those lying down when the order comes, seen the share of the walk with a clear line from the enemy. wall counts frames
// with the body centre inside a wall. In the ambush, walks counts the squad's walks to cover, made those that got there,
// timedOut those given up as too slow, slow those of 8 s or more, stops the times a man on such a walk stood for 2.5 s,
// and route the squad's waypoints left as the mission placed them.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _scenarios = [
	["travel_open", 14, 4, [false, false, false]],
	["travel_wall", 14, 4, [true, false, false]],
	["travel_member", 14, 4, [true, true, false]],
	["travel_known", 14, 4, [true, false, true]],
	["travel_ambush", 110, 2, []]
];
private _savedSmoke = bcombat_allow_smoke_grenades;
private _savedDetail = bcombat_degradation_distance;
bcombat_allow_smoke_grenades = false;
bcombat_degradation_distance = -1;
{
	_x params ["_name", "_window", "_trials", "_setup"];
	if (_name == "travel_ambush" || { !([_name] call BCB_runScenario) }) then { continue };
	_setup params ["_block", "_follower", "_known"];
	call BCB_beginIsolationCheck;
	private _all = [];
	private _recs = [];
	for "_trial" from 0 to (_trials - 1) do {
		private _start = [1200 + 3000 * (_trial mod 2), 1500 + 3000 * floor (_trial / 2), 0];
		private _dir = [1, -1] select (_trial mod 2);
		private _goal = _start vectorAdd [14 * _dir, 0, 0];
		_all pushBack createVehicle ["Land_CncWall4_F", _goal vectorAdd [0, 1.45, 0], [], 0, "CAN_COLLIDE"];
		if (_block) then {
			private _w = createVehicle ["Land_CncWall4_F", _start vectorAdd [6 * _dir, 0, 0], [], 0, "CAN_COLLIDE"];
			_w setDir 90;
			_w setPosATL (_start vectorAdd [6 * _dir, 0, 0]);
			_all pushBack _w;
		};
		private _u = [west, _start] call BCT_spawnUnit;
		_u setPosATL _start;
		private _s = [east, [[100 + 60 * _trial, 100, 0], _start vectorAdd [0, 18, 0]] select _known] call BCT_spawnUnit;
		_s setDir 180;
		{ _s disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON"];
		private _men = [_u, _s];
		if (_follower) then {
			private _l = (group _u) createUnit ["B_Soldier_F", _start vectorAdd [0, -8, 0], [], 0, "CAN_COLLIDE"];
			(group _u) selectLeader _l;
			_l disableAI "PATH";
			_men pushBack _l;
		};
		{ _x allowDamage false; _x allowFleeing 0; [_x, _trial] call BCB_watchTrialUnit; _all pushBack _x } forEach _men;
		(group _u) setBehaviour "COMBAT";
		if (_known) then { (group _u) reveal [_s, 4] };
		_u forceSpeed 0;
		_recs pushBack createHashMapFromArray [["u", _u], ["s", _s], ["goal", _goal], ["start", _start], ["still", 0], ["stop", 0], ["longest", 0],
			["seen", 0], ["total", 0], ["wall", 0], ["end", -1], ["first", -1]];
	};
	{ [[_x get "u"] call BCT_waitUnitInit, _name + " soldier initialized"] call BCT_assertTrue } forEach _recs;
	sleep 3;
	isNil {
		{
			private _u = _x get "u";
			private _s = _x get "s";
			_s setPosATL ((_x get "start") vectorAdd [0, 18, 0]);
			_u forceSpeed -1;
			(group _u) reveal [_s, 4];
			private _meta = createHashMapFromArray [["threatASL", (getPosASL _s) vectorAdd [0, 0, 1.4]]];
			private _ok = [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_x get "goal", objNull, 2, _meta], _s, "incoming fire"]] call bcombat_fnc_task_set;
			[_ok, _name + " cover task accepted"] call BCT_assertTrue;
			_x set ["boxes", [_u, ((_x get "start") vectorAdd (_x get "goal")) vectorMultiply 0.5, 20] call bcombat_fnc_hop_boxes_collect];
			_x set ["t0", time];
			_x set ["last", time];
			_x set ["at", getPosASL _u];
			_x set ["prone", parseNumber (stance _u == "PRONE")];
			[{
				params ["_rec", "_handle"];
				private _u = _rec get "u";
				if (isNull _u || { (_rec get "end") >= 0 }) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
				private _now = time - (_rec get "t0");
				private _dt = time - (_rec get "last");
				_rec set ["last", time];
				if (_now > 12 || { _now > 0.5 && { !([_u] call bcombat_fnc_cover_moving) } }) exitWith {
					_rec set ["end", _now];
					_rec set ["left", _u distance2D (_rec get "goal")];
				};
				private _p = getPosASL _u;
				if !([_u, _rec get "at", _p, 0, _rec get "boxes", true] call bcombat_fnc_hop_boxes_clear) then { _rec set ["wall", (_rec get "wall") + 1] };
				_rec set ["at", _p];
				if ((_rec get "first") < 0 && { _u distance2D (_rec get "start") > 0.4 }) then { _rec set ["first", _now] };
				_rec set ["total", (_rec get "total") + _dt];
				if ([_u, _rec get "s"] call BCB_isExposed) then { _rec set ["seen", (_rec get "seen") + _dt] };
				if (vectorMagnitude velocity _u < 0.5) then {
					_rec set ["still", (_rec get "still") + _dt];
					_rec set ["stop", (_rec get "stop") + _dt];
					_rec set ["longest", (_rec get "longest") max (_rec get "stop")];
				} else { _rec set ["stop", 0] };
			}, 0, _x] call CBA_fnc_addPerFrameHandler;
		} forEach _recs;
	};
	private _until = time + _window;
	while { time < _until } do {
		sleep 0.5;
		{ [_x get "u", _x get "s"] call BCB_sampleTrialTargets } forEach _recs;
	};
	{
		private _u = _x get "u";
		private _arrived = (_x getOrDefault ["left", 99]) <= 2.5;
		[_name, _forEachIndex, [
			["arrived", parseNumber _arrived], ["took", if (_arrived) then { (_x get "end") toFixed 2 } else { "na" }],
			["first", if ((_x get "first") < 0) then { "na" } else { (_x get "first") toFixed 2 }],
			["still", (_x get "still") toFixed 2], ["longest", (_x get "longest") toFixed 2], ["seen", ((_x get "seen") / ((_x get "total") max 0.01)) toFixed 2],
			["exposedFor", (_x get "seen") toFixed 2], ["wall", _x get "wall"], ["prone", _x get "prone"]
		]] call BCB_emit;
	} forEach _recs;
	[_name] call BCB_endIsolationCheck;
	[_all] call BCT_cleanup;
} forEach _scenarios;

if (["travel_ambush"] call BCB_runScenario) then {
	private _savedLog = bcombat_owner_log_size;
	bcombat_owner_log_size = 200;
	call BCB_beginIsolationCheck;
	private _all = [];
	private _squads = [];
	for "_trial" from 0 to 1 do {
		private _base = [800, 1500 + 3500 * _trial, 0];
		private _g = createGroup [west, true];
		private _team = [];
		{
			private _u = _g createUnit [_x, _base vectorAdd [-6 * _forEachIndex, -4 * _forEachIndex, 0], [], 0, "NONE"];
			_team pushBack _u;
		} forEach ["B_Soldier_TL_F", "B_Soldier_F", "B_soldier_AR_F", "B_Soldier_F", "B_Soldier_GL_F", "B_Soldier_F"];
		private _seed = 104729 + 31 * _trial;
		for "_k" from 0 to 27 do {
			private _w = createVehicle [["Land_CncWall4_F", "Land_CncBarrier_F"] select (_k mod 2),
				_base vectorAdd [20 + 8 * _k, -18 + 36 * ((_seed + _k) random 1), 0], [], 0, "CAN_COLLIDE"];
			_w setDir (180 * ((_seed + 100 + _k) random 1));
			_all pushBack _w;
		};
		_g setBehaviour "AWARE";
		_g setCombatMode "YELLOW";
		{ (_g addWaypoint [_base vectorAdd [_x, 0, 0], 0]) setWaypointType "MOVE" } forEach [150, 215];
		private _foes = createGroup [east, true];
		for "_k" from 0 to 3 do {
			private _e = _foes createUnit ["O_Soldier_F", [100 + 60 * _k, 100 + 300 * _trial, 0], [], 0, "NONE"];
			_e setVariable ["BCT_spot", _base vectorAdd [80 + 12 * _k, 45, 0]];
			{ _e disableAI _x } forEach ["PATH", "FIREWEAPON"];
		};
		{ _x allowDamage false; _x allowFleeing 0; [_x, _trial] call BCB_watchTrialUnit; _all pushBack _x } forEach (_team + units _foes);
		// Where the engine put the waypoints, moved aside from a wall or not.
		_squads pushBack createHashMapFromArray [["g", _g], ["team", _team], ["foes", _foes], ["spots", (waypoints _g) apply { waypointPosition _x }],
			["contact", -1], ["walk", 0], ["still", 0], ["stops", 0], ["stand", createHashMap], ["last", time]];
	};
	{ { [[_x] call BCT_waitUnitInit, "ambushed soldier initialized"] call BCT_assertTrue } forEach (_x get "team") } forEach _squads;
	{
		[{
			params ["_rec", "_handle"];
			private _team = _rec get "team";
			if ("done" in _rec || { isNull (_team select 0) }) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
			private _dt = time - (_rec get "last");
			_rec set ["last", time];
			private _g = _rec get "g";
			private _foes = units (_rec get "foes");
			if ((_rec get "contact") < 0) then {
				if ((getPosATL leader _g) select 0 < 870) exitWith {};
				_rec set ["contact", time];
				{
					_x setPosATL (_x getVariable "BCT_spot");
					_x setDir 180;
					_x enableAI "FIREWEAPON";
					_x reveal [leader _g, 4];
					_x doTarget (_team select (_forEachIndex mod 6));
				} forEach _foes;
			} else {
				if (time > (_rec get "contact") + 45 && { _foes isNotEqualTo [] }) then { { deleteVehicle _x } forEach _foes };
			};
			private _stand = _rec get "stand";
			{
				private _for = 0;
				if ([_x] call bcombat_fnc_cover_moving) then {
					_rec set ["walk", (_rec get "walk") + _dt];
					if (vectorMagnitude velocity _x < 0.5) then {
						_rec set ["still", (_rec get "still") + _dt];
						_for = (_stand getOrDefault [_forEachIndex, 0]) + _dt;
						if (_for >= 2.5 && { _for - _dt < 2.5 }) then { _rec set ["stops", (_rec get "stops") + 1] };
					};
				};
				_stand set [_forEachIndex, _for];
			} forEach _team;
		}, 0, _x] call CBA_fnc_addPerFrameHandler;
	} forEach _squads;
	[{ (_squads findIf { (_x get "contact") < 0 || { time < (_x get "contact") + 60 } }) < 0 }, 110, 0.5] call BCT_waitUntil;
	{
		_x set ["done", true];
		private _g = _x get "g";
		private _walks = [];
		{
			private _open = -1;
			{
				_x params ["_at", "_what", "_phase", "", "", ["_why", ""]];
				if (_what == "cover") then {
					if (_phase == "requested") then { _open = _at };
					if (_open >= 0 && { _phase in ["holding", "arrived", "abandoned"] }) then { _walks pushBack [_at - _open, _phase, _why]; _open = -1 };
				};
			} forEach (_x getVariable ["bcombat_owner_log", []]);
		} forEach (_x get "team");
		private _made = _walks select { (_x select 1) != "abandoned" };
		private _spots = (waypoints _g) apply { waypointPosition _x };
		["travel_ambush", _forEachIndex, [
			["contact", parseNumber ((_x get "contact") >= 0)], ["walks", count _walks], ["made", ((count _made) / ((count _walks) max 1)) toFixed 2],
			["timedOut", ({ (_x select 2) == "timed out" } count _walks) / ((count _walks) max 1) toFixed 2],
			["slow", ({ (_x select 0) >= 8 } count _walks) / ((count _walks) max 1) toFixed 2],
			["stops", _x get "stops"], ["still", ((_x get "still") / ((_x get "walk") max 0.01)) toFixed 2],
			["route", parseNumber (count _spots == count (_x get "spots") && { ((_x get "spots") select [1, 2]) isEqualTo (_spots select [1, 2]) })]
		]] call BCB_emit;
	} forEach _squads;
	["travel_ambush"] call BCB_endIsolationCheck;
	[_all] call BCT_cleanup;
	bcombat_owner_log_size = _savedLog;
};
bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_degradation_distance = _savedDetail;
