// A walk to cover is run along a planned route (lib/route.sqf, lib/hop.sqf) when an enemy never seen before turns up in
// the frame of the order. It stays out of the walls on the way, and gives way at once to any order, lock or end of the
// task that comes in the middle of it. The shortening of a planned route, tried on one of 40 points, checks at most
// bcombat_route_shorten_checks lanes and keeps a way from one end to the other over clear lanes or the engine's legs.
//   open, wall      he gets there, round a wall across the way in the second. Turning on the run, he is drawn moving on
//                   every frame: the engine moves him 5 to 10 times a second and draws him in between, and a command that
//                   drops the frames in between, such as setDir, leaves him standing still on most of them
//   man             a squadmate stands in the way and is passed without running up to him first
//   held            the engine was given the walk, and a hop along a route takes it over
//   move            a mission doMove the other way
//   stop            doStop
//   follow          doFollow of his leader, who took over from the engine's walk like "held": a man who has been in
//                   formation all along is given no new order by it
//   waypoint        his group gets a new MOVE waypoint the other way
//   lock            disableAI "PATH"
//   captive         made captive
//   clear           the cover task is taken away
//   alarm           like "held", but only Arma's own alarm puts him in COMBAT: his orders say AWARE
//   quiet           no enemy about, and he has to turn right round first: the engine keeps its walk
//   disable         bCombat switched off (last, on its own)
// At the end, a way round a wall is planned eight times, and no presence trigger for civilians over him or on the cover,
// or for his own side counting anyone but him, is set off. A planning agent whose request gets no answer has to be gone
// within 22 frames or 0.2 s. An answer that takes a dozen frames, as among houses, has to reach the request he waits for,
// with one agent planning at a time. No question of a busy machine's scheduled script goes without an answer.
private _oldAllow = bcombat_allow_steady_travel;
private _oldSmoke = bcombat_allow_smoke_grenades;
bcombat_allow_steady_travel = true;
bcombat_allow_smoke_grenades = false;
private _all = [];
// Why each hop ended, for the failure messages.
BCT_hopEnd = bcombat_fnc_hop_end;
bcombat_fnc_hop_end = {
	params ["_u", "", ["_why", ""]];
	_u setVariable ["BCT_hopEnds", (_u getVariable ["BCT_hopEnds", []]) + [_why]];
	_this call BCT_hopEnd
};
BCT_onRoute = {
	params ["_u"];
	private _hop = _u getVariable "bcombat_hop";
	!isNil "_hop" && { "route" in _hop }
};

private _lane = {
	params ["_case", "_index", "_origin"];
	private _start = _origin vectorAdd [300 * (_index mod 6), 300 * floor (_index / 6), 0];
	private _goal = _start vectorAdd [14, 0, 0];
	_all pushBack createVehicle ["Land_CncWall4_F", _goal vectorAdd [0, 1.45, 0], [], 0, "CAN_COLLIDE"];
	if (_case in ["wall", "held", "alarm"]) then {
		private _w = createVehicle ["Land_CncWall4_F", _start vectorAdd [6, 0, 0], [], 0, "CAN_COLLIDE"];
		_w setDir 90;
		_w setPosATL (_start vectorAdd [6, 0, 0]);
		_all pushBack _w;
	};
	private _u = [west, _start] call BCT_spawnUnit;
	_u setPosATL _start;
	private _leader = _u;
	if (_case in ["follow", "man"]) then {
		private _spot = _start vectorAdd ([[0, -8, 0], [5, 0, 0]] select (_case == "man"));
		_leader = (group _u) createUnit ["B_Soldier_F", _spot, [], 0, "CAN_COLLIDE"];
		_leader setPosATL _spot;
		(group _u) selectLeader _leader;
		_leader disableAI "PATH";
		_leader allowDamage false;
		_all pushBack _leader;
	};
	private _s = [east, [100 + 50 * _index, 100, 0]] call BCT_spawnUnit;
	{ _s disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON"];
	{ _x allowDamage false; _all pushBack _x } forEach [_u, _s];
	(group _u) setBehaviour (["COMBAT", "AWARE"] select (_case in ["quiet", "alarm"]));
	if (_case == "quiet") then { _u setDir 270 };
	// Kept from strolling to his place in the formation before the order.
	_u forceSpeed 0;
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
			private _quiet = (_rec get "case") == "quiet";
			_u forceSpeed -1;
			if !(_quiet) then { _s setPosATL ((_rec get "start") vectorAdd [0, 18, 0]) };
			if !(_quiet) then { (group _u) reveal [_s, 4] };
			private _meta = if (_quiet) then { createHashMap } else { createHashMapFromArray [["threatASL", (getPosASL _s) vectorAdd [0, 0, 1.4]]] };
			private _trigger = switch (_rec get "case") do { case "held"; case "alarm"; case "follow": { "hit" }; case "quiet": { "request" }; default { "incoming fire" } };
			_rec set ["accepted", [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 2, _meta], [_s, objNull] select _quiet, _trigger]] call bcombat_fnc_task_set];
			_rec set ["boxes", [_u, (_rec get "start") vectorAdd [7, 0, 0], 20] call bcombat_fnc_hop_boxes_collect];
			{ _rec set _x } forEach [["ran", 0], ["wall", 0], ["held", false], ["last", getPosASL _u], ["cutAt", -1], ["after", 0], ["cutX", 0], ["t0", time], ["until", -1],
				["drawnAt", getPosWorldVisual _u], ["dir", getDir _u], ["turnAt", -1], ["turning", 0], ["frozen", 0]];
			_rec set ["pfh", [{
				params ["_rec", "_handle"];
				private _u = _rec get "u";
				if (isNull _u) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
				private _at = getPosASL _u;
				private _on = [_u] call BCT_onRoute;
				if (_on) then { _rec set ["ran", (_rec get "ran") + 1] };
				private _drawnAt = getPosWorldVisual _u;
				private _dir = getDir _u;
				if (abs (((_dir - (_rec get "dir") + 540) mod 360) - 180) > 0.5) then { _rec set ["turnAt", time] };
				if (_on && { "mrun" in animationState _u } && { vectorMagnitude velocity _u > 2 } && { time - (_rec get "turnAt") < 0.2 }) then {
					_rec set ["turning", (_rec get "turning") + 1];
					if (_drawnAt distance (_rec get "drawnAt") < 0.5 * diag_deltaTime) then { _rec set ["frozen", (_rec get "frozen") + 1] };
				};
				_rec set ["drawnAt", _drawnAt];
				_rec set ["dir", _dir];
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
					if ((_rec get "case") in ["open", "wall", "man", "held", "alarm", "quiet"] || { !_on } || { _dx < 2.5 }) exitWith {};
					_rec set ["cutAt", diag_frameNo];
					_rec set ["cutTime", time];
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
					if (_on) then { _rec set ["after", time - (_rec get "cutTime")]; };
					_rec set ["cutX", (_rec get "cutX") max _dx];
				};
			}, 0, _rec] call CBA_fnc_addPerFrameHandler];
		} forEach _lanes;
	};
};

private _arriving = ["open", "wall", "man", "held", "alarm", "quiet"];
private _cases = ["open", "open", "wall", "wall", "man", "man", "held", "move", "stop", "follow", "waypoint", "lock", "captive", "clear", "quiet", "alarm"];
private _lanes = [];
{ _lanes pushBack ([_x, _forEachIndex, [1500, 1500, 0]] call _lane) } forEach _cases;
// The held walk is taken over at once: whether and for how long the engine holds him varies from run to run.
private _oldWaits = [bcombat_route_first_wait, bcombat_route_wait];
bcombat_route_first_wait = 0;
bcombat_route_wait = 0;
[_lanes] call _go;
[{
	_lanes findIf {
		private _u = _x get "u";
		switch (_x get "case") do {
			case "open"; case "wall"; case "man"; case "held"; case "alarm"; case "quiet": { (_x get "until") < 0 };
			case "move"; case "waypoint": { (getPosATL _u select 0) > ((_x get "start") select 0) - 3 };
			default { (_x get "cutAt") < 0 || { time - (_x get "cutTime") < 3 } };
		}
	} < 0
}, 40, 0.1] call BCT_waitUntil;
{
	private _case = _x get "case";
	private _u = _x get "u";
	private _dx = (getPosATL _u select 0) - ((_x get "start") select 0);
	diag_log format ["[BCOMBAT_TEST] INFO steady travel %1 frames=%2 ended=%3 wall=%4 cutX=%5 after=%6 cmd=%7 x=%8 hops=%9 frozen=%10 of %11 turning", _case,
		_x get "ran", _x get "until", _x get "wall", _x get "cutX", _x get "after", currentCommand _u, _dx, _u getVariable ["BCT_hopEnds", []], _x get "frozen", _x get "turning"];
	[_x get "accepted", _case + " cover task accepted"] call BCT_assertTrue;
	if ((_x get "ran") == 0) then { diag_log text format ["[BCOMBAT_TEST] INFO steady travel %1 log %2", _case, _u getVariable ["bcombat_owner_log", []]] };
	[(_x get "ran") > 0, _case != "quiet", _case + " ran along a route"] call BCT_assertEqual;
	[_x get "wall", 0, _case + " never in a wall"] call BCT_assertEqual;
	[[_u] call BCT_onRoute, _case + " no hop left behind"] call BCT_assertFalse;
	if (_case == "wall") then {
		[(_x get "turning") >= 8 && { (_x get "frozen") <= 0.2 * (_x get "turning") }, format ["wall drawn on every frame of a turn (%1 of %2 frozen)", _x get "frozen", _x get "turning"]] call BCT_assertTrue;
	};
	if (_case == "man") then {
		private _ends = _u getVariable ["BCT_hopEnds", []];
		// Each end is written down twice, as he brakes and once he stands.
		[({ _x == "blocked" } count _ends) <= 2, format ["man passed with at most one stop (%1)", _ends]] call BCT_assertTrue;
	};
	if (_case in _arriving) then {
		[(_x get "until") > 0 && { (_x getOrDefault ["short", 99]) <= 2.5 }, format ["%1 reached the cover (%2 m short)", _case, _x getOrDefault ["short", 99]]] call BCT_assertTrue;
		[_x getOrDefault ["free", false], _case + " targeting given back at the cover"] call BCT_assertTrue;
		continue;
	};
	[(_x get "cutAt") > 0, format ["%1 came in the middle of the walk (%2)", _case, _u getVariable ["BCT_hopEnds", []]]] call BCT_assertTrue;
	if ((_x get "cutAt") < 0) then { { diag_log text format ["[BCOMBAT_TEST] INFO steady travel %1 trace %2", _case, _x] } forEach ((_x get "trace") select [0, 30]) };
	// The leader finishes a short walk to cover before he takes a new route, as he does without a hop, and holds there
	// a while.
	if (_case == "waypoint") then {
		[_dx < -3, format ["the new group waypoint carried him the other way (%1 m)", _dx toFixed 1]] call BCT_assertTrue;
		[currentWaypoint group _u, count waypoints group _u - 1, "the new waypoint is still the active one"] call BCT_assertEqual;
		continue;
	};
	// Orders are looked at every 0.08 s, and he brakes for up to 0.75 s.
	[(_x get "after") <= 1.1, format ["%1 ended the hop in %2 s", _case, _x get "after"]] call BCT_assertTrue;
	// A captive keeps the walk the engine was given.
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
[{ (_off get "cutAt") > 0 && { time - (_off get "cutTime") > 1.2 } }, 10, 0.1] call BCT_waitUntil;
bcombat_enable = true;
[(_off get "cutAt") > 0, "switched off in the middle of the walk"] call BCT_assertTrue;
[[_off get "u"] call BCT_onRoute, "no hop after bCombat is switched off"] call BCT_assertFalse;
[(_off get "u") checkAIFeature "MOVE", "movement given back after bCombat is switched off"] call BCT_assertTrue;
bcombat_allow_steady_travel = false;
private _stock = ["open", 1, [1500, 2400, 0]] call _lane;
[[_stock]] call _go;
sleep 3;
[_stock get "accepted", "cover task runs with the setting off"] call BCT_assertTrue;
[_stock get "ran", 0, "setting off, no hop along a route"] call BCT_assertEqual;
[_all] call BCT_cleanup;

private _asker = [west, [2400, 3000, 0]] call BCT_spawnUnit;
[[_asker] call BCT_waitUnitInit, "asker initialised"] call BCT_assertTrue;
// _reach is how far apart two points may be for the lane between them to count as clear.
private _oldChecks = bcombat_route_shorten_checks;
bcombat_route_shorten_checks = 32;
BCT_laneClear = bcombat_fnc_route_lane_clear;
{
	_x params ["_name", "_reach", "_most", "_kept"];
	private _points = [];
	for "_i" from 0 to 39 do { _points pushBack [2400 + _i, 3100, 0] };
	private _route = [];
	BCT_lanes = [];
	BCT_reach = _reach;
	isNil {
		bcombat_fnc_route_lane_clear = {
			params ["", "_from", "_to"];
			private _clear = _from distance2D _to < BCT_reach + 0.5;
			BCT_lanes pushBack [_from, _to, _clear];
			_clear
		};
		_route = [_asker, _points, []] call bcombat_fnc_route_shorten;
		bcombat_fnc_route_lane_clear = BCT_laneClear;
	};
	diag_log format ["[BCOMBAT_TEST] INFO shortening %1: %2 lane checks, %3 of 40 points kept", _name, count BCT_lanes, count _route];
	[count BCT_lanes <= _most, format ["%1: at most %2 lane checks (%3)", _name, _most, count BCT_lanes]] call BCT_assertTrue;
	[count _route, _kept, _name + ": points kept"] call BCT_assertEqual;
	[[_route select 0, _route select -1], [_points select 0, _points select -1], _name + ": both ends kept"] call BCT_assertEqual;
	private _legs = [];
	for "_i" from 1 to count _route - 1 do {
		private _leg = [_route select (_i - 1), _route select _i];
		private _step = (_points find (_leg select 1)) - (_points find (_leg select 0));
		if (_step != 1 && { _step < 1 || { !((_leg + [true]) in BCT_lanes) } }) then { _legs pushBack _leg };
	};
	[_legs, [], _name + ": every leg is the engine's own or was found clear"] call BCT_assertEqual;
} forEach [
	["open", 39, 1, 2],
	["nothing to skip", 1, 32, 40],
	// He sees eight points on. The 32nd check is the first clear one and skips seven points, the rest stands.
	["short view", 8, 32, 33]
];
bcombat_route_shorten_checks = _oldChecks;
BCT_laneClear = nil;
BCT_lanes = nil;
BCT_reach = nil;
private _screen = createVehicle ["Land_CncWall4_F", [2406, 3000, 0], [], 0, "CAN_COLLIDE"];
_screen setDir 90;
private _planners = { (agents apply { agent _x }) select { !isNil { _x getVariable "bcombat_route_agent" } } };
// What a mission's presence triggers, evaluated on every frame, see of repeated planning round the wall: one for
// civilians over him and one on the cover, and one for his own side over him that counts anyone but him.
BCT_asker = _asker;
BCT_seen = [];
private _watchers = [];
{
	_x params ["_who", "_at", "_cond"];
	private _t = createTrigger ["EmptyDetector", _at, false];
	_t setTriggerArea [6, 6, 0, false];
	_t setTriggerActivation [_who, "PRESENT", true];
	_t setTriggerInterval 0;
	_t setTriggerStatements [_cond, format ["BCT_seen pushBack ['%1', thisList apply { typeOf _x }]", _who], ""];
	_watchers pushBack _t;
} forEach [["CIV", [2400, 3000, 0], "this"], ["CIV", [2414, 3000, 0], "this"], ["WEST", [2400, 3000, 0], "this && { (thisList - [BCT_asker]) isNotEqualTo [] }"]];
sleep 0.5;
private _planned = 0;
for "_i" from 1 to 8 do {
	private _req = createHashMap;
	isNil {
		_asker setVariable ["bcombat_route", nil];
		_req = [_asker, [2414, 3000, 0]] call bcombat_fnc_route_request;
	};
	[{ (_req get "points") isNotEqualTo [] || { (_req get "why") != "" } }, 1, 0.02] call BCT_waitUntil;
	if (count (_req get "points") > 2) then { _planned = _planned + 1 };
	sleep 0.4;
};
_asker setVariable ["bcombat_route", nil];
diag_log format ["[BCOMBAT_TEST] INFO planning round a wall: %1 of 8 planned, triggers %2", _planned, BCT_seen];
[_planned >= 7, format ["the way round the wall was planned (%1 of 8)", _planned]] call BCT_assertTrue;
[BCT_seen, [], "no presence trigger for civilians or his own side saw the planning"] call BCT_assertEqual;
{ deleteVehicle _x } forEach _watchers;
BCT_asker = nil;
BCT_seen = nil;
isNil {
	[_asker, [2414, 3000, 0]] call bcombat_fnc_route_request;
	{ _x removeAllEventHandlers "PathCalculated" } forEach (call _planners);
	BCT_planners = count (call _planners);
	BCT_planned = [diag_frameNo, time, 0, 0];
};
private _watch = [{
	params ["_planners"];
	if ((call _planners) isNotEqualTo []) then { BCT_planned set [2, diag_frameNo - (BCT_planned select 0)]; BCT_planned set [3, time - (BCT_planned select 1)] };
}, 0, _planners] call CBA_fnc_addPerFrameHandler;
[BCT_planners, 1, "one planning agent for a way round a wall"] call BCT_assertEqual;
sleep 1;
[_watch] call CBA_fnc_removePerFrameHandler;
diag_log format ["[BCOMBAT_TEST] INFO planning agent without an answer stayed %1 frames, %2 s", BCT_planned select 2, BCT_planned select 3];
[(BCT_planned select 2) <= 22 || { (BCT_planned select 3) <= 0.2 }, format ["a planning agent without an answer goes soon (%1)", BCT_planned]] call BCT_assertTrue;
// Round a row of 25 walls the engine plans for 11 frames, at 30 and at 60 frames a second alike.
private _row = [];
for "_i" from -12 to 12 do {
	private _wall = createVehicle ["Land_CncWall4_F", [2406, 3000 + 4 * _i, 0], [], 0, "CAN_COLLIDE"];
	_wall setDir 90;
	_wall setPosATL [2406, 3000 + 4 * _i, 0];
	_row pushBack _wall;
};
sleep 1;
private _oldStretch = bcombat_route_stretch;
bcombat_route_stretch = [10, 15];
_asker setVariable ["bcombat_route", nil];
BCT_planners = 0;
private _asked = [];
private _request = createHashMap;
private _frame = diag_frameNo;
private _until = time + 1.5;
waitUntil {
	isNil {
		_request = [_asker, [2414, 3000, 0]] call bcombat_fnc_route_request;
		if (_asked findIf { _x isEqualRef _request } < 0) then { _asked pushBack _request };
		BCT_planners = BCT_planners max count (call _planners);
	};
	(_request get "points") isNotEqualTo [] || { (_request get "why") != "" } || { time >= _until }
};
diag_log format ["[BCOMBAT_TEST] INFO slow answer: %1 requests, %2 points, why %3, %4 frames, %5 s", count _asked, count (_request get "points"),
	_request get "why", diag_frameNo - _frame, time - ((_asked select 0) get "at")];
[count (_request get "points") > 2, "a slow answer reaches the man who waits for it"] call BCT_assertTrue;
[count _asked, 1, "the question is asked once while its planner is at work"] call BCT_assertEqual;
[BCT_planners, 1, "one planning agent at a time"] call BCT_assertEqual;
bcombat_route_stretch = _oldStretch;
{ deleteVehicle _x } forEach _row;
// The task asks from a scheduled script. With others at work the scheduler can stop it at any line for longer than the
// two frames an answer takes, so the planner and his handler have to come about in one go.
sleep 1;
BCT_busy = true;
for "_i" from 1 to 10 do { [] spawn { while { !isNil "BCT_busy" } do { sqrt 2 } } };
private _unanswered = 0;
for "_i" from 1 to 40 do {
	_asker setVariable ["bcombat_route", nil];
	private _request = [_asker, [2414, 3000, 0]] call bcombat_fnc_route_request;
	private _until = time + 1;
	waitUntil { (_request get "points") isNotEqualTo [] || { (_request get "why") != "" } || { time >= _until } };
	if ((_request get "points") isEqualTo [] && { (_request get "why") == "" }) then { _unanswered = _unanswered + 1 };
};
BCT_busy = nil;
[_unanswered, 0, "every question of a busy machine's scheduled script is answered"] call BCT_assertEqual;
BCT_planners = nil;
BCT_planned = nil;
deleteVehicle _screen;
[[_asker]] call BCT_cleanup;
bcombat_fnc_hop_end = BCT_hopEnd;
BCT_hopEnd = nil;
BCT_onRoute = nil;
bcombat_route_first_wait = _oldWaits select 0;
bcombat_route_wait = _oldWaits select 1;
bcombat_allow_steady_travel = _oldAllow;
bcombat_allow_smoke_grenades = _oldSmoke;
