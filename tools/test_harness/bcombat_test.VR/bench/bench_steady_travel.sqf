// Walks to a given cover while an enemy turns up in the frame of the order. A cover task is submitted directly, so the
// choice of cover is the same on both builds and only the execution differs.
//   travel_open     14 m of open ground
//   travel_wall     a wall across the way
//   travel_member   a follower of a standing leader, wall across the way
//   travel_known    an enemy known for a while: the engine alone copes with this one
// arrived is within 2.5 m of the spot when the task ends or at 12 s. still counts seconds below 0.5 m/s before that,
// longest the longest such stop, seen the share of the walk with a clear line from the enemy. wall counts frames
// with the body centre inside a wall.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _scenarios = [
	["travel_open", 14, 4, [false, false, false]],
	["travel_wall", 14, 4, [true, false, false]],
	["travel_member", 14, 4, [true, true, false]],
	["travel_known", 14, 4, [true, false, true]]
];
private _savedSmoke = bcombat_allow_smoke_grenades;
private _savedDetail = bcombat_degradation_distance;
bcombat_allow_smoke_grenades = false;
bcombat_degradation_distance = -1;
{
	_x params ["_name", "_window", "_trials", "_setup"];
	if !([_name] call BCB_runScenario) then { continue };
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
		private _s = [east, _start vectorAdd [0, 18, 0]] call BCT_spawnUnit;
		_s setPosATL (_start vectorAdd [0, 18, 0]);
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
		if (_known) then { (group _u) reveal [_s, 4] } else { _s setCaptive true };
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
			_s setCaptive false;
			_u forceSpeed -1;
			(group _u) reveal [_s, 4];
			private _meta = createHashMapFromArray [["threatASL", (getPosASL _s) vectorAdd [0, 0, 1.4]]];
			private _ok = [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_x get "goal", objNull, 2, _meta], _s, "hit"]] call bcombat_fnc_task_set;
			[_ok, _name + " cover task accepted"] call BCT_assertTrue;
			_x set ["boxes", [_u, ((_x get "start") vectorAdd (_x get "goal")) vectorMultiply 0.5, 20] call bcombat_fnc_hop_boxes_collect];
			_x set ["t0", time];
			_x set ["last", time];
			_x set ["at", getPosASL _u];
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
			["exposedFor", (_x get "seen") toFixed 2], ["wall", _x get "wall"]
		]] call BCB_emit;
	} forEach _recs;
	[_name] call BCB_endIsolationCheck;
	[_all] call BCT_cleanup;
} forEach _scenarios;
bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_degradation_distance = _savedDetail;
