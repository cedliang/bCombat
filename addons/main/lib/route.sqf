// ----------------------------------------
// bCombat Library: route.sqf
// ----------------------------------------
// The way round obstacles for a walk to cover that the engine holds. When a new enemy shows up the engine plans the
// walk anew around it, and the soldier stands in the open for seconds, whatever he is told (VR probes, December 2026).
// A direct hop (lib/hop.sqf) moves him by animation, which nothing holds, but sees no further than two straight legs.
// This file finds the whole way, so that a hop can follow it.
//
// The way is the straight line where a man's width of it is clear, else a route planned by a hidden agent that knows no
// enemy and vanishes within a few frames.
//
// Pushing the engine's own movement along the route instead (setDestination every frame) works only on a slow server:
// at 60 frames a second and more the running order overwrites every write and the soldier stutters (VR probes at 30 to
// 900 frames a second).
//
// bcombat_route (HashMap, machine-local) is the last request: "pos" the spot, "from" and "at" where and when it was
// asked, "points" the way from there (ASL) once known, "why" the reason there is none, "boxes" the footprints near it
// (bcombat_fnc_hop_boxes_collect), "planner" the agent planning it, null once he is gone.

// Dev: Body. Try a checked way round a footprint crossed by a planned leg.
bcombat_route_bypass = true;
bcombat_route_min_dist = 2;
bcombat_route_max_dist = 60;
// A route may be this much longer than the straight line. The engine keeps longer ones, and the task's deadline.
bcombat_route_stretch = [2, 15];
// Ray heights of the clear lane: over a kerb, and at the chest.
bcombat_route_heights = [0.5, 1.2];
// He is sent to a point this far ahead along the route, the farthest whose lane is clear from where he is. A runner
// turns in an arc: aimed at the corner itself he starts the turn late and swings wide, through whatever stands there.
bcombat_route_ahead = [5, 3, 1.5];
// A looser line is preferred: this much room beside footprints, before the 0.4 m of the lane check itself.
bcombat_route_room = 0.9;
// Metres beside a man in the way at which to pass him, and how far ahead to look for one. A runner covers up to 0.8 m
// between two chances to turn.
bcombat_route_sidestep = [1.1, 1.7];
bcombat_route_see = 3.5;
// Lane checks to shorten one route, all of them in one unscheduled call. Without a bound a route of 35 points in Kavala
// took 557 checks and 78 ms. Nine in ten routes in Altis towns need at most 32, which take 9 ms at the most.
bcombat_route_shorten_checks = 32;
// Within this distance of the leg he is on, a point further along the same leg needs no check.
bcombat_route_lane = 0.5;
// The planning agent takes frames, not seconds, to answer: 2 to 4 as a rule and up to 20 among houses, at 20 to 60 frames
// a second (VR and Altis probes), or now and then never. So he lives this many seconds and this many frames, and the
// soldier stops waiting for him after answer_time seconds.
bcombat_route_planner_life = [0.15, 20];
bcombat_route_answer_time = 0.4;
// Held: no headway for this long, before his first step and after it. Getting up and turning takes the engine up to
// 1.8 s in peace, and a stop at a corner 0.4 s (VR probe).
bcombat_route_first_wait = 1;
bcombat_route_wait = 0.6;
// Outside COMBAT nothing holds him, and the engine only needs its time.
bcombat_route_quiet_wait = 2.2;
// At most this many hops along a route in one walk to cover, and seconds before the next after one that got nowhere.
bcombat_route_tries = 4;
bcombat_route_retry = 0.6;

// Open ground a soldier can be sent straight across: on the terrain, out of the water, not under a roof.
bcombat_fnc_route_on_ground = {
	params ["_unit", "_posASL"];
	!surfaceIsWater _posASL
		&& { abs ((_posASL select 2) - getTerrainHeightASL _posASL) <= 0.35 }
		&& { (lineIntersectsSurfaces [_posASL vectorAdd [0, 0, 0.5], _posASL vectorAdd [0, 0, 12], _unit, objNull, true, 2, "GEOM", "FIRE"]) findIf {
			(_x select 2) isKindOf "Building" || { (_x select 3) isKindOf "Building" }
		} < 0 }
};

// A man's width of level, unobstructed ground between two points (ASL). Men on it do not count: he passes them.
bcombat_fnc_route_lane_clear = {
	params ["_unit", "_fromASL", "_toASL", "_boxes"];

	private _dist = _fromASL distance2D _toASL;
	private _steps = (ceil _dist) max 1;
	private _z = getTerrainHeightASL _fromASL;
	private _level = true;
	for "_i" from 1 to _steps do {
		private _p = vectorLinearConversion [0, _steps, _i, _fromASL, _toASL];
		private _next = getTerrainHeightASL _p;
		if (abs (_next - _z) > 0.45 || { surfaceIsWater _p }) exitWith { _level = false; };
		_z = _next;
	};
	_level && { [_unit, _fromASL, _toASL, bcombat_route_heights, _boxes, true, false] call bcombat_fnc_hop_capsule_clear }
};

// Drops the points of an engine route that can be skipped in a straight line, trying the farthest first. Consecutive
// points of the engine's own route need no check: it planned them for a man on foot. So once the checks run out, the
// rest of the route stands as planned.
bcombat_fnc_route_shorten = {
	params ["_unit", "_points", "_boxes"];

	private _route = [_points select 0];
	private _at = 0;
	private _last = count _points - 1;
	private _checks = bcombat_route_shorten_checks;
	while { _at < _last } do {
		private _next = _at + 1;
		for "_i" from _last to _at + 2 step -1 do {
			if (_checks <= 0) exitWith {};
			_checks = _checks - 1;
			if ([_unit, _points select _at, _points select _i, _boxes] call bcombat_fnc_route_lane_clear) exitWith { _next = _i; };
		};
		_at = _next;
		_route pushBack (_points select _at);
	};
	_route
};

// Consecutive points from the planner can go through the footprint
// that the hop's live watch will brake for. Try a wider line past one
// or two corners of that object. Empty leaves the native answer intact.
bcombat_fnc_route_bypass = {
	params ["_unit", "_route", "_boxes", "_context"];
	_context params ["_point", "_enemy", "_area"];
	private _from = _route select 0;
	private _to = _route select -1;
	private _box = [];
	for "_i" from 1 to ((count _route - 1) min 6) do {
		private _a = _route select (_i - 1);
		private _b = _route select _i;
		if !([_unit, _a, _b, 0.25, _boxes, true] call bcombat_fnc_hop_boxes_clear) exitWith {
			private _k = _boxes findIf { !([_unit, _a, _b, 0.25, [_x], true] call bcombat_fnc_hop_boxes_clear) };
			if (_k >= 0) then { _box = _boxes select _k; };
		};
	};
	if (_box isEqualTo []) exitWith { [] };
	_box params ["_obj", "_lo", "_hi"];
	if (isNull _obj || { !([_unit, ASLToAGL _to] call bcombat_fnc_can_move_to_cover) }) exitWith { [] };

	// Stand clear of the arc of a turn, not merely the width of the body.
	private _room = 2;
	private _z = ((_lo select 2) + (_hi select 2)) / 2;
	private _corners = [[0,0],[0,1],[1,1],[1,0]] apply {
		_x params ["_ix","_iy"];
		private _p = _obj modelToWorldWorld [
			[(_lo select 0) - _room, (_hi select 0) + _room] select _ix,
			[(_lo select 1) - _room, (_hi select 1) + _room] select _iy, _z
		];
		_p set [2, getTerrainHeightASL _p];
		_p
	};
	// Keep the detour inside the ground covered by the route's box query.
	private _mid = (_from vectorAdd _to) vectorMultiply 0.5;
	private _radius = (_from distance2D _to) / 2 + 8;
	private _valid = _corners apply {
		private _p = ASLToAGL _x;
		_mid distance2D _x < _radius && { _area isEqualTo [] || { _p inArea _area } } && { [_unit, _p] call bcombat_fnc_can_move_to_cover }
	};
	private _ways = [];
	bcombat_route_stretch params ["_factor", "_extra"];
	private _limit = bcombat_route_max_dist min (_factor * (_from distance2D _to) + _extra);
	private _enter = [];
	private _leave = [];
	{
		if !(_valid select _forEachIndex) then { continue };
		if ([_unit, _from, _x, 0.4, _boxes, true] call bcombat_fnc_hop_boxes_clear) then { _enter pushBack _forEachIndex; };
		if ([_unit, _x, _to, 0.4, _boxes, true] call bcombat_fnc_hop_boxes_clear) then { _leave pushBack _forEachIndex; };
	} forEach _corners;
	{
		private _i = _x;
		private _a = _corners select _i;
		{
			if (abs (_i - _x) == 2) then { continue };
			private _b = _corners select _x;
			private _len = (_from distance2D _a) + (_a distance2D _b) + (_b distance2D _to);
			if (_len <= _limit) then { _ways pushBack [_len, _i, _x]; };
		} forEach _leave;
	} forEach _enter;
	_ways sort true;
	private _best = 1e9;
	private _result = [];
	private _heights = (bcombat_hop_gaits get "upright") select 2;
	{
		_x params ["_len", "_first", "_last"];
		private _path = [_from, _corners select _first];
		if (_first != _last) then { _path pushBack (_corners select _last); };
		_path pushBack _to;
		private _clear = true;
		private _cost = _len;
		for "_i" from 1 to (count _path - 1) do {
			private _a = _path select (_i - 1);
			private _b = _path select _i;
			private _final = _i == count _path - 1;
			if (([_unit, _b, _heights, _a, _final, _boxes, true] call bcombat_fnc_hop_path_clear) != "") exitWith { _clear = false; };
			if (!_final) then {
				private _c = _path select (_i + 1);
				private _cut = bcombat_hop_corner_switch min ((_a distance2D _b) / 2) min ((_b distance2D _c) / 2);
				private _before = _b vectorAdd ((_b vectorFromTo _a) vectorMultiply _cut);
				private _after = _b vectorAdd ((_b vectorFromTo _c) vectorMultiply _cut);
				_clear = [_unit, _before, _after, _heights, _boxes, true] call bcombat_fnc_hop_capsule_clear;
			};
			if (!_clear) exitWith {};
			if (_point isNotEqualTo []) then {
				_cost = _cost - (([_a, _b, _point, _unit, _enemy, true] call bcombat_fnc_cover_path_term) select 0);
			};
		};
		if (_clear && { _cost < _best }) then { _result = _path; _best = _cost; };
	} forEach (_ways select [0, 3]);
	_result
};

bcombat_fnc_route_on_path = {
	params ["_agent", "_path"];

	(_agent getVariable ["bcombat_route_for", []]) params [["_unit", objNull], "_request"];
	// The engine can also call back without a route.
	if (isNull _unit || { count _path < 2 }) exitWith {};
	_agent setVariable ["bcombat_route_for", nil];
	deleteVehicle _agent;

	private _goal = AGLToASL (_request get "pos");
	// It plans to the nearest cell, and only the first stretch of a long way.
	if ((_path select -1) distance2D _goal > 2.5) exitWith { _request set ["why", "no route"]; };
	private _points = [_request get "from"];
	// It also starts from the nearest cell, which can lie round the end of a wall he stands against.
	private _skip = parseNumber ((_path select 0) distance2D (_request get "from") < 0.3);
	{ _points pushBack [_x select 0, _x select 1, getTerrainHeightASL _x]; } forEach (_path select [_skip, count _path - 1 - _skip]);
	_points pushBack _goal;
	private _route = [_unit, _points, _request get "boxes"] call bcombat_fnc_route_shorten;
	if (bcombat_dev_body && { bcombat_route_bypass } && { "bypass" in _request } && { local _unit && { alive _unit } }) then {
		private _way = [_unit, _route, _request get "boxes", _request get "bypass"] call bcombat_fnc_route_bypass;
		if (_way isNotEqualTo []) then {
			_route = _way;
			_request set ["bends", _way select [1, count _way - 2]];
		};
	};
	private _length = 0;
	for "_i" from 1 to count _route - 1 do { _length = _length + ((_route select (_i - 1)) distance2D (_route select _i)); };
	bcombat_route_stretch params ["_factor", "_extra"];
	if (_length > _factor * ((_request get "from") distance2D _goal) + _extra) exitWith { _request set ["why", "long way round"]; };
	_request set ["points", _route];
};

// Only the bypass supplies bends. Leg zero leads to the first one.
// A waypoint edit can leave the destination legal but exclude a turn.
bcombat_fnc_route_bends_free = {
	params ["_unit", "_bends", ["_leg", 0]];
	if (_leg >= count _bends) exitWith { true };
	private _wp = group _unit call bcombat_fnc_group_get_waypoint;
	((_bends select [_leg]) findIf { !([_unit, ASLToAGL _x, _wp] call bcombat_fnc_can_move_to_cover) }) < 0
};

// Asks for the way from where _unit stands to _pos (AGL). The answer is in the returned record's "points" or "why",
// at once for a clear line and a few frames later otherwise. For the same place a request still being planned stands, and
// a recent answer is used again.
bcombat_fnc_route_request = {
	params ["_unit", "_pos", ["_context", []]];

	private _from = getPosASL _unit;
	private _old = _unit getVariable "bcombat_route";
	if (
		!isNil "_old" && { (_old get "pos") isEqualTo _pos } && { (_old getOrDefault ["bypass", []]) isEqualTo _context } && { (_old get "from") distance2D _from < 1 }
		&& {
			if ((_old get "points") isEqualTo [] && { (_old get "why") == "" }) then { !isNull (_old get "planner") } else { time - (_old get "at") < 3 }
		}
		&& { !("bends" in _old) || { [_unit, _old get "bends"] call bcombat_fnc_route_bends_free } }
	) exitWith { _old };
	// Nobody reads the answer about a place he no longer asks for.
	if (!isNil "_old") then { deleteVehicle (_old get "planner"); };
	private _to = AGLToASL _pos;
	private _dist = _from distance2D _to;
	private _request = createHashMapFromArray [["pos", _pos], ["from", _from], ["at", time], ["points", []], ["why", ""], ["boxes", []], ["planner", objNull]];
	if (_context isNotEqualTo []) then { _request set ["bypass", _context]; };
	_unit setVariable ["bcombat_route", _request];
	if (_dist < bcombat_route_min_dist || { _dist > bcombat_route_max_dist }) exitWith { _request set ["why", "distance"]; _request };
	if !([_unit, _from] call bcombat_fnc_route_on_ground && { [_unit, _to] call bcombat_fnc_route_on_ground }) exitWith { _request set ["why", "off terrain"]; _request };
	private _boxes = [_unit, ASLToAGL ((_from vectorAdd _to) vectorMultiply 0.5), _dist / 2 + 8] call bcombat_fnc_hop_boxes_collect;
	_request set ["boxes", _boxes];
	if ([_unit, _from, _to, _boxes] call bcombat_fnc_route_lane_clear) exitWith { _request set ["points", [_from, _to]]; _request };
	// The planner is an agent of the Zeus entity's class, VirtualMan_F: side LOGIC, which no side's presence trigger
	// counts and nobody fights. He plans from where he stands, so he stands exactly where the soldier does. calculatePath
	// plans on a hidden civilian instead, whom a Civilian present trigger sees, and who is moved onto the cover with the
	// answer. That civilian lives on one machine. This agent is created on every machine for a few frames. An enemy there
	// learns nothing from him about the soldier, out of sight or not (VR probes, December 2026).
	// In one go: a busy scheduler can stop the asking script at any line, and he then stood there unhidden and idle for up
	// to 9 frames (VR probe). His deletion is arranged in the same go, as the engine does not remove him and the end of the
	// soldier's task terminates the script.
	isNil {
		private _agent = createAgent ["VirtualMan_F", ASLToATL _from, [], 0, "CAN_COLLIDE"];
		_agent setPosASL _from;
		// Hidden, he neither blocks sight nor collides. Only the server can hide him everywhere.
		if (isServer) then { hideObjectGlobal _agent } else { hideObject _agent };
		_agent allowDamage false;
		_agent setBehaviour "CARELESS";
		// The checks for men in the way skip VirtualMan_F. The mark is for the tests, which look for him.
		_agent setVariable ["bcombat_route_agent", true];
		_agent setVariable ["bcombat_route_for", [_unit, _request]];
		_request set ["planner", _agent];
		_agent addEventHandler ["PathCalculated", { _this call bcombat_fnc_route_on_path; }];
		_agent setDestination [ASLToATL _to, "LEADER PLANNED", true];
		[{ isNull (_this select 0) || { time >= (_this select 1) && { diag_frameNo >= (_this select 2) } } }, { deleteVehicle (_this select 0); },
			[_agent, time + (bcombat_route_planner_life select 0), diag_frameNo + (bcombat_route_planner_life select 1)]] call CBA_fnc_waitUntilAndExecute;
	};
	_request
};

// The point _ahead metres along the route from _along metres into leg _leg, as [point, leg].
bcombat_fnc_route_point = {
	params ["_route", "_leg", "_along", "_ahead"];

	private _left = _along + _ahead;
	private _point = _route select -1;
	private _on = count _route - 2;
	for "_i" from _leg to count _route - 2 do {
		private _a = _route select _i;
		private _b = _route select (_i + 1);
		private _len = _a distance2D _b;
		if (_left <= _len) exitWith {
			_point = _a vectorAdd ((_b vectorDiff _a) vectorMultiply (_left / (_len max 0.01)));
			_on = _i;
		};
		_left = _left - _len;
	};
	[_point, _on]
};

// Finds where a hop along a route is on it, never going back a leg, and picks the point to run to. Sets the hop's
// "leg", "left" (metres to go along the route) and "aim" (ASL).
bcombat_fnc_route_aim = {
	params ["_unit", "_hop"];

	private _route = _hop get "route";
	private _at = getPosASL _unit;
	private _leg = _hop get "leg";
	private _best = [1e9, _leg, 0, 0];
	for "_i" from _leg to ((_leg + 1) min (count _route - 2)) do {
		private _a = _route select _i;
		private _way = (_route select (_i + 1)) vectorDiff _a;
		_way set [2, 0];
		private _len = (vectorMagnitude _way) max 0.01;
		private _along = 0 max ((((_at vectorDiff _a) vectorDotProduct _way) / _len) min _len);
		private _off = _at distance2D (_a vectorAdd (_way vectorMultiply (_along / _len)));
		if (_off < (_best select 0)) then { _best = [_off, _i, _along, _len - _along]; };
	};
	_best params ["_off", "_on", "_along", "_left"];
	for "_i" from _on + 1 to count _route - 2 do { _left = _left + ((_route select _i) distance2D (_route select (_i + 1))); };
	_hop set ["leg", _on];
	_hop set ["left", _left];
	private _boxes = _hop get "boxes";
	private _aim = [];
	private _tight = [];
	{
		([_route, _on, _along, _x] call bcombat_fnc_route_point) params ["_point", "_pointLeg"];
		if (_pointLeg == _on && { _off <= bcombat_route_lane }) then { _aim = _point; } else {
			if ([_unit, _at, _point, _boxes] call bcombat_fnc_route_lane_clear) then {
				if ([_unit, _at, _point, bcombat_route_room, _boxes, true] call bcombat_fnc_hop_boxes_clear) then { _aim = _point; } else {
					if (_tight isEqualTo []) then { _tight = _point; };
				};
			};
		};
		if (_aim isNotEqualTo []) exitWith {};
	} forEach bcombat_route_ahead;
	// Only a tight line is clear: the farthest point of it. Nothing at all: back onto the route first.
	if (_aim isEqualTo []) then {
		_aim = if (_tight isEqualTo []) then { ([_route, _on, _along, 0.5] call bcombat_fnc_route_point) select 0 } else { _tight };
	};
	// A man in the way: run for a point beside him, on the side where he leaves more room.
	private _dir = _at getDir _aim;
	private _fwd = [sin _dir, cos _dir, 0];
	private _man = objNull;
	{
		if (isNull _man || { _x distance2D _unit < _man distance2D _unit }) then { _man = _x; };
	} forEach ([_unit, _at, _at vectorAdd (_fwd vectorMultiply (bcombat_route_see min _left))] call bcombat_fnc_hop_men_in_lane);
	if (!isNull _man) then {
		private _right = [cos _dir, -(sin _dir), 0];
		private _sign = [1, -1] select ((((getPosASL _man) vectorDiff _at) vectorDotProduct _right) > 0);
		private _past = (getPosASL _man) vectorAdd (_fwd vectorMultiply 0.5);
		private _beside = [];
		{
			{
				private _side = _past vectorAdd (_right vectorMultiply _x);
				_side set [2, getTerrainHeightASL _side];
				if (!([_unit, _at, _side] call bcombat_fnc_hop_man_in_lane) && { [_unit, _at, _side, _boxes] call bcombat_fnc_route_lane_clear }) exitWith { _beside = _side; };
			} forEach [_sign * _x, -_sign * _x];
			if (_beside isNotEqualTo []) exitWith { _aim = _beside; };
		} forEach bcombat_route_sidestep;
	};
	_hop set ["aim", _aim];
};
