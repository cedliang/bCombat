// A walk to cover keeps going when an enemy turns up in the frame it is ordered (lib/steer.sqf), stays out of the
// walls on the way, and gives way at once to any order, lock or end of the task that comes in the middle of it.
//   open, wall      he gets there, round a wall across the way in the second
//   move            a mission doMove the other way
//   stop, follow    doStop, and doFollow of his leader
//   waypoint        his group gets a new MOVE waypoint the other way
//   lock            disableAI "PATH"
//   captive         made captive
//   clear           the cover task is taken away
//   disable         bCombat switched off (last, on its own)
private _oldAllow = bcombat_allow_steady_travel;
private _oldSmoke = bcombat_allow_smoke_grenades;
bcombat_allow_steady_travel = true;
bcombat_allow_smoke_grenades = false;
private _all = [];
// Why each steering ended, for the failure messages.
BCT_steerEnd = bcombat_fnc_steer_end;
bcombat_fnc_steer_end = {
	params ["_u", ["_why", ""]];
	if ([_u] call bcombat_fnc_steer_active) then { _u setVariable ["BCT_steerEnds", (_u getVariable ["BCT_steerEnds", []]) + [_why]] };
	_this call BCT_steerEnd
};

private _lane = {
	params ["_case", "_index", "_origin"];
	private _start = _origin vectorAdd [300 * (_index mod 6), 300 * floor (_index / 6), 0];
	private _goal = _start vectorAdd [14, 0, 0];
	_all pushBack createVehicle ["Land_CncWall4_F", _goal vectorAdd [0, 1.45, 0], [], 0, "CAN_COLLIDE"];
	if (_case == "wall") then {
		private _w = createVehicle ["Land_CncWall4_F", _start vectorAdd [6, 0, 0], [], 0, "CAN_COLLIDE"];
		_w setDir 90;
		_w setPosATL (_start vectorAdd [6, 0, 0]);
		_all pushBack _w;
	};
	private _u = [west, _start] call BCT_spawnUnit;
	_u setPosATL _start;
	private _leader = _u;
	if (_case == "follow") then {
		_leader = (group _u) createUnit ["B_Soldier_F", _start vectorAdd [0, -8, 0], [], 0, "CAN_COLLIDE"];
		(group _u) selectLeader _leader;
		_leader disableAI "PATH";
		_leader allowDamage false;
		_all pushBack _leader;
	};
	private _s = [east, _start vectorAdd [0, 18, 0]] call BCT_spawnUnit;
	_s setPosATL (_start vectorAdd [0, 18, 0]);
	_s setCaptive true;
	{ _s disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON"];
	{ _x allowDamage false; _all pushBack _x } forEach [_u, _s];
	(group _u) setBehaviour "COMBAT";
	createHashMapFromArray [["case", _case], ["u", _u], ["s", _s], ["goal", _goal], ["start", _start], ["leader", _leader]]
};

// The order and the contact in one frame, then a per-frame record of the walk.
private _go = {
	params ["_lanes"];
	{ [[_x get "u"] call BCT_waitUnitInit, "steady travel fixture"] call BCT_assertTrue } forEach _lanes;
	sleep 2;
	isNil {
		{
			private _rec = _x;
			private _u = _rec get "u";
			private _s = _rec get "s";
			private _goal = _rec get "goal";
			_s setCaptive false;
			(group _u) reveal [_s, 4];
			private _meta = createHashMapFromArray [["threatASL", (getPosASL _s) vectorAdd [0, 0, 1.4]]];
			_rec set ["accepted", [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 2, _meta], _s, "hit"]] call bcombat_fnc_task_set];
			_rec set ["boxes", [_u, (_rec get "start") vectorAdd [7, 0, 0], 20] call bcombat_fnc_hop_boxes_collect];
			{ _rec set _x } forEach [["steered", 0], ["wall", 0], ["held", false], ["last", getPosASL _u], ["cutAt", -1], ["after", 0], ["cutX", 0], ["t0", time], ["until", -1]];
			_rec set ["pfh", [{
				params ["_rec", "_handle"];
				private _u = _rec get "u";
				if (isNull _u) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
				private _at = getPosASL _u;
				private _on = [_u] call bcombat_fnc_steer_active;
				if (_on) then { _rec set ["steered", (_rec get "steered") + 1] };
				if !([_u, _rec get "last", _at, 0, _rec get "boxes", true] call bcombat_fnc_hop_boxes_clear) then { _rec set ["wall", (_rec get "wall") + 1] };
				// Targeting is given back on arrival. Look again with no task of his own holding it (a peek, a shot).
				if ((_rec get "until") >= 0 && { !([_u] call bcombat_fnc_has_task) } && { !([_u] call bcombat_fnc_cover_moving) }) then {
					_rec set ["free", _u checkAIFeature "TARGET" && { _u checkAIFeature "AUTOTARGET" }];
				};
				if ((_rec get "until") < 0 && { time > (_rec get "t0") + 0.5 } && { !([_u] call bcombat_fnc_cover_moving) }) then {
					_rec set ["until", time - (_rec get "t0")];
					_rec set ["short", _u distance2D (_rec get "goal")];
				};
				_rec set ["last", _at];
				if (time >= (_rec getOrDefault ["next", 0])) then {
					_rec set ["next", time + 0.5];
					(_rec getOrDefault ["trace", [], true]) pushBack format ["%1:%2,%3 %4 %5 %6 %7 %8", (time - (_rec get "t0")) toFixed 1,
						((_at vectorDiff (_rec get "start")) select 0) toFixed 1, ((_at vectorDiff (_rec get "start")) select 1) toFixed 1, animationState _u,
						currentCommand _u, _on, getForcedSpeed _u, (_u getVariable ["bcombat_task", []]) param [1, "-"]];
				};
				private _dx = (_at select 0) - ((_rec get "start") select 0);
				if ((_rec get "cutAt") < 0) then {
					if ((_rec get "case") in ["open", "wall"] || { !_on } || { _dx < 2.5 }) exitWith {};
					_rec set ["cutAt", diag_frameNo];
					_rec set ["cutX", _dx];
					switch (_rec get "case") do {
						case "move": { _u doMove ((_rec get "start") vectorAdd [-250, 0, 0]) };
						case "stop": { doStop _u };
						case "follow": { _u doFollow (_rec get "leader") };
						case "waypoint": {
							private _wp = (group _u) addWaypoint [(_rec get "start") vectorAdd [-60, 0, 0], 0];
							_wp setWaypointType "MOVE";
							(group _u) setCurrentWaypoint _wp;
						};
						case "lock": { _u disableAI "PATH" };
						case "captive": { _u setCaptive true };
						case "clear": { [_u] call bcombat_fnc_task_clear };
						case "disable": { bcombat_enable = false };
					};
				} else {
					if (_on) then { _rec set ["after", diag_frameNo - (_rec get "cutAt")]; };
					_rec set ["cutX", (_rec get "cutX") max _dx];
				};
			}, 0, _rec] call CBA_fnc_addPerFrameHandler];
		} forEach _lanes;
	};
};

private _cases = ["open", "open", "wall", "wall", "move", "stop", "follow", "waypoint", "lock", "captive", "clear"];
private _lanes = [];
{ _lanes pushBack ([_x, _forEachIndex, [1500, 1500, 0]] call _lane) } forEach _cases;
[_lanes] call _go;
[{
	_lanes findIf {
		private _u = _x get "u";
		switch (_x get "case") do {
			case "open"; case "wall": { (_x get "until") < 0 };
			case "move"; case "waypoint": { (getPosATL _u select 0) > ((_x get "start") select 0) - 3 };
			default { (_x get "cutAt") < 0 || { diag_frameNo - (_x get "cutAt") < 100 } };
		}
	} < 0
}, 40, 0.1] call BCT_waitUntil;
{
	private _case = _x get "case";
	private _u = _x get "u";
	private _dx = (getPosATL _u select 0) - ((_x get "start") select 0);
	diag_log format ["[BCOMBAT_TEST] INFO steady travel %1 frames=%2 ended=%3 wall=%4 cutX=%5 after=%6 cmd=%7 x=%8", _case,
		_x get "steered", _x get "until", _x get "wall", _x get "cutX", _x get "after", currentCommand _u, _dx];
	[_x get "accepted", _case + " cover task accepted"] call BCT_assertTrue;
	[(_x get "steered") > 0, _case + " walk was steered"] call BCT_assertTrue;
	[_x get "wall", 0, _case + " never in a wall"] call BCT_assertEqual;
	[[_u] call bcombat_fnc_steer_active, _case + " no steering left behind"] call BCT_assertFalse;
	if (_case in ["open", "wall"]) then {
		[(_x get "until") > 0 && { (_x getOrDefault ["short", 99]) <= 2.5 }, format ["%1 reached the cover (%2 m short)", _case, _x getOrDefault ["short", 99]]] call BCT_assertTrue;
		[_x getOrDefault ["free", false], _case + " targeting given back at the cover"] call BCT_assertTrue;
		continue;
	};
	[(_x get "cutAt") > 0, format ["%1 came in the middle of the walk (%2)", _case, _u getVariable ["BCT_steerEnds", []]]] call BCT_assertTrue;
	if ((_x get "cutAt") < 0) then { { diag_log text format ["[BCOMBAT_TEST] INFO steady travel %1 trace %2", _case, _x] } forEach ((_x get "trace") select [0, 30]) };
	// Orders and the task are looked at every frame, whether he may move at all five times a second.
	// The leader finishes a short walk to cover before he takes a new route, steered or not, and holds there a while.
	if (_case == "waypoint") then {
		[_dx < -3, format ["the new group waypoint carried him the other way (%1 m)", _dx toFixed 1]] call BCT_assertTrue;
		[currentWaypoint group _u, count waypoints group _u - 1, "the new waypoint is still the active one"] call BCT_assertEqual;
		continue;
	};
	[(_x get "after") <= ([3, 20] select (_case in ["captive", "lock"])), format ["%1 ended the steering in %2 frames", _case, _x get "after"]] call BCT_assertTrue;
	// The rest of a running stride is his own: a sprint ending in a dive slides him 5 m, locked or not (VR probe).
	// A captive keeps the walk the engine was given, unsteered.
	[_case == "captive" || { (_x get "cutX") < 9 }, _case + " did not carry on to the cover"] call BCT_assertTrue;
	// Free again he may fire at once, and a fire pause holds him at speed 0. The travel speed is 20.
	[(getForcedSpeed _u) <= 0, format ["%1 travel speed given back (%2)", _case, getForcedSpeed _u]] call BCT_assertTrue;
	[_u checkAIFeature "TARGET" && { _u checkAIFeature "AUTOTARGET" }, _case + " targeting given back"] call BCT_assertTrue;
	switch (_case) do {
		case "move": {
			[currentCommand _u, "MOVE", "mission move still his command"] call BCT_assertEqual;
			[_dx < -3, "mission move carried him the other way"] call BCT_assertTrue;
		};
		case "stop": { [currentCommand _u, "STOP", "mission stop kept"] call BCT_assertEqual };
		case "follow": { [currentCommand _u in ["", "FOLLOW"], format ["back with his leader (%1)", currentCommand _u]] call BCT_assertTrue };
		case "lock": { [_u checkAIFeature "PATH", "mission PATH lock kept"] call BCT_assertFalse };
	};
} forEach _lanes;
[_all] call BCT_cleanup;
_all = [];

// Switched off as a whole while he walks, and the setting on its own.
private _off = ["disable", 0, [1500, 2400, 0]] call _lane;
[[_off]] call _go;
[{ (_off get "cutAt") > 0 && { diag_frameNo - (_off get "cutAt") > 30 } }, 10, 0.1] call BCT_waitUntil;
bcombat_enable = true;
[(_off get "cutAt") > 0, "switched off in the middle of the walk"] call BCT_assertTrue;
[[_off get "u"] call bcombat_fnc_steer_active, "no steering after bCombat is switched off"] call BCT_assertFalse;
bcombat_allow_steady_travel = false;
private _stock = ["open", 1, [1500, 2400, 0]] call _lane;
[[_stock]] call _go;
sleep 3;
[_stock get "accepted", "cover task runs without steering"] call BCT_assertTrue;
[_stock get "steered", 0, "setting off, no steering"] call BCT_assertEqual;
[_all] call BCT_cleanup;
[bcombat_steer_units isEqualTo [] && { bcombat_steer_pfh < 0 }, "per-frame handler stops when nobody is steered"] call BCT_assertTrue;
bcombat_fnc_steer_end = BCT_steerEnd;
BCT_steerEnd = nil;
bcombat_allow_steady_travel = _oldAllow;
bcombat_allow_smoke_grenades = _oldSmoke;
