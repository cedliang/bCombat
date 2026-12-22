// ----------------------------------------
// bCombat Library: steer.sqf
// ----------------------------------------
// Gets a held walk to cover going again. When a new enemy shows up, the engine plans the walk anew around it: the
// soldier stops in the open for seconds, whatever he is told (VR probes, December 2026). The cover task gives the
// order as ever and the engine carries it out. This file watches, and once the engine has held him for a moment it
// tells it each frame which point of a known route to walk to (setDestination "LEADER DIRECT"). The engine keeps
// moving, animating and colliding the soldier.
//
// Only a held soldier is steered. While the engine still follows a route of its own, the two pull him about: he stops
// at corners, and on a fast server he can take seconds over his first step (VR probes at 30 to 900 frames a second).
//
// The order stays the engine's own: the next simulation step puts its destination back, so a write lasts one frame.
// expectedDestination never shows it, not even right after the write. Stopping therefore needs no clean-up, nothing
// follows the soldier to another machine, and a new order is seen in the plan before the next write.
//
// A direct destination walks through walls. Every point he is sent to is the next one on a route: the straight line
// where a man's width of it is clear, else a route from calculatePath, which plans on a hidden agent that knows no
// enemy and vanishes within a second.
//
// bcombat_steer (HashMap, machine-local) exists while a walk to cover is watched:
//   "pos" the ordered spot, "via" the command that carries it ("doMove", or "moveTo" under an ATTACK)
//   "on" true while he is steered, "moved" once he has made headway since the order or the takeover
//   "at", "atTime" where and when he last made headway
//   "route" its points from where he was taken over (ASL), [] until known, and "leg" the one he is on; "aim" where he
//   is sent; "boxes" footprints near it (bcombat_fnc_hop_boxes_collect)

bcombat_steer_min_dist = 2;
bcombat_steer_max_dist = 60;
// A route may be this much longer than the straight line. The engine keeps longer ones, and the task's deadline.
bcombat_steer_stretch = [2, 15];
// Ray heights of the clear lane: over a kerb, and at the chest.
bcombat_steer_heights = [0.5, 1.2];
// He is sent to a point this far ahead along the route, the farthest whose lane is clear from where he is. A runner
// turns in an arc: aimed at the corner itself he starts the turn late and swings wide, through whatever stands there.
bcombat_steer_ahead = [5, 3, 1.5];
// A looser line is preferred: this much room beside footprints, before the 0.4 m of the lane check itself.
bcombat_steer_room = 0.9;
// The engine turns a runner by about his heading error per second, so he needs three metres to come round a corner.
// He is sent past the point by this multiple of the error, but no further off his heading than this unless the point
// itself is: he slows down for a sharper turn, and a smaller limit has him circle a near point (VR probe).
bcombat_steer_lead = 2.5;
bcombat_steer_lead_max = 80;
// Within this distance of the leg he is on, a point further along the same leg needs no check.
bcombat_steer_lane = 0.5;
// Held: no headway for this long, before his first step and after it. Getting up and turning takes the engine up to
// 1.8 s in peace, and a stop at a corner 0.4 s (VR probe).
bcombat_steer_first_wait = 2;
bcombat_steer_wait = 0.6;
// Steered and still no headway for this long, before his first step and after it: something is in the way, and the
// engine gets him back until it has held him again.
bcombat_steer_start_time = 6;
bcombat_steer_stuck_time = 1.5;
bcombat_steer_units = [];
bcombat_steer_pfh = -1;

// True while the soldier is steered, not merely watched.
bcombat_fnc_steer_active = {
	params ["_unit"];
	private _steer = _unit getVariable "bcombat_steer";
	!isNil "_steer" && { _steer get "on" }
};

// Open ground a soldier can be sent straight across: on the terrain, out of the water, not under a roof.
bcombat_fnc_steer_on_ground = {
	params ["_unit", "_posASL"];
	!surfaceIsWater _posASL
		&& { abs ((_posASL select 2) - getTerrainHeightASL _posASL) <= 0.35 }
		&& { (lineIntersectsSurfaces [_posASL vectorAdd [0, 0, 0.5], _posASL vectorAdd [0, 0, 12], _unit, objNull, true, 2, "GEOM", "FIRE"]) findIf {
			(_x select 2) isKindOf "Building" || { (_x select 3) isKindOf "Building" }
		} < 0 }
};

// A man's width of level, unobstructed ground between two points (ASL).
bcombat_fnc_steer_lane_clear = {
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
	_level && { [_unit, _fromASL, _toASL, bcombat_steer_heights, _boxes, true] call bcombat_fnc_hop_capsule_clear }
};

// Drops the points of an engine route that can be skipped in a straight line. Consecutive points of the engine's own
// route need no check: it planned them for a man on foot.
bcombat_fnc_steer_shorten = {
	params ["_unit", "_points", "_boxes"];

	private _route = [_points select 0];
	private _at = 0;
	private _last = count _points - 1;
	while { _at < _last } do {
		private _next = _at + 1;
		for "_i" from _last to _at + 2 step -1 do {
			if ([_unit, _points select _at, _points select _i, _boxes] call bcombat_fnc_steer_lane_clear) exitWith { _next = _i; };
		};
		_at = _next;
		_route pushBack (_points select _at);
	};
	_route
};

bcombat_fnc_steer_on_path = {
	params ["_agent", "_path"];

	(_agent getVariable ["bcombat_steer_for", []]) params [["_unit", objNull], "_steer"];
	// The engine calls back twice, once without a route.
	if (isNull _unit || { count _path < 2 } || { !local _unit }) exitWith {};
	_agent setVariable ["bcombat_steer_for", nil];
	private _live = _unit getVariable "bcombat_steer";
	if (isNil "_live" || { !(_live isEqualRef _steer) }) exitWith {};

	private _goal = AGLToASL (_steer get "pos");
	// It plans to the nearest cell, and only the first stretch of a long way.
	if ((_path select -1) distance2D _goal > 2.5) exitWith { [_unit, "no route"] call bcombat_fnc_steer_end; };
	private _points = [getPosASL _unit];
	{ _points pushBack [_x select 0, _x select 1, getTerrainHeightASL _x]; } forEach (_path select [1, count _path - 2]);
	_points pushBack _goal;
	private _route = [_unit, _points, _steer get "boxes"] call bcombat_fnc_steer_shorten;
	private _length = 0;
	for "_i" from 1 to count _route - 1 do { _length = _length + ((_route select (_i - 1)) distance2D (_route select _i)); };
	bcombat_steer_stretch params ["_factor", "_extra"];
	if (_length > _factor * (_unit distance2D _goal) + _extra) exitWith { [_unit, "long way round"] call bcombat_fnc_steer_end; };
	_steer set ["route", _route];
};

// Call right after the order was given. It gives none itself, and only watches until the engine holds him.
bcombat_fnc_steer_begin = {
	params ["_unit", "_pos", ["_via", "doMove"]];

	[_unit, "new leg"] call bcombat_fnc_steer_end;
	if (!bcombat_allow_steady_travel || { !local _unit }) exitWith {};
	private _dist = _unit distance2D _pos;
	if (_dist < bcombat_steer_min_dist || { _dist > bcombat_steer_max_dist }) exitWith {};
	_unit setVariable ["bcombat_steer", createHashMapFromArray [
		["pos", _pos], ["via", _via], ["on", false], ["moved", false], ["route", []], ["boxes", []],
		["leg", 0], ["aim", []], ["aimAt", 0], ["next", 0], ["at", getPosASL _unit], ["atTime", time]
	]];
	bcombat_steer_units pushBackUnique _unit;
	if (bcombat_steer_pfh < 0) then { bcombat_steer_pfh = [bcombat_fnc_steer_tick, 0] call CBA_fnc_addPerFrameHandler; };
};

// The engine holds him: find a route from where he stands and steer him along it. False when that cannot work here.
bcombat_fnc_steer_take_over = {
	params ["_unit", "_steer"];

	private _from = getPosASL _unit;
	private _to = AGLToASL (_steer get "pos");
	if !([_unit, _from] call bcombat_fnc_steer_on_ground && { [_unit, _to] call bcombat_fnc_steer_on_ground }) exitWith { false };
	private _boxes = [_unit, ASLToAGL ((_from vectorAdd _to) vectorMultiply 0.5), (_from distance2D _to) / 2 + 8] call bcombat_fnc_hop_boxes_collect;
	{ _steer set _x } forEach [["on", true], ["moved", false], ["route", []], ["boxes", _boxes], ["leg", 0], ["aim", []], ["aimAt", 0], ["at", _from], ["atTime", time]];
	[{ format ["steer - unit=%1 held %2 m from the cover", _unit, round (_from distance2D _to)] }, 30] call bcombat_fnc_debug;
	if ([_unit, _from, _to, _boxes] call bcombat_fnc_steer_lane_clear) exitWith { _steer set ["route", [_from, _to]]; true };
	private _agent = calculatePath ["man", "CARELESS", ASLToATL _from, ASLToATL _to];
	_agent setVariable ["bcombat_steer_for", [_unit, _steer]];
	_agent addEventHandler ["PathCalculated", { _this call bcombat_fnc_steer_on_path; }];
	true
};

bcombat_fnc_steer_end = {
	params ["_unit", ["_why", ""]];

	if (isNil { _unit getVariable "bcombat_steer" }) exitWith {};
	_unit setVariable ["bcombat_steer", nil];
	[{ format ["steer end - unit=%1 why=%2", _unit, _why] }, 30] call bcombat_fnc_debug;
};

// Why the soldier must no longer be steered, or "". The engine's plan still names the ordered spot while the order
// stands, so another point there is somebody's new order, before this machine has written over anything.
bcombat_fnc_steer_check = {
	params ["_unit", "_steer"];

	private _cmd = currentCommand _unit;
	if ((_steer get "via") == "moveTo") exitWith {
		["order", ""] select (_cmd == "" || { _cmd in bcombat_engine_attack_commands })
	};
	if (_cmd != "MOVE") exitWith { "order" };
	(expectedDestination _unit) params ["_planned", "_mode"];
	// For a frame or two after the order the old plan is still there, as DoNotPlan.
	["", "order"] select (_mode != "DoNotPlan" && { _planned distance2D (_steer get "pos") > 2 })
};

// The point _ahead metres along the route from _along metres into leg _leg, as [point, leg].
bcombat_fnc_steer_point = {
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

// Finds where he is on the route, never going back a leg, and picks the point to send him to.
bcombat_fnc_steer_aim = {
	params ["_unit", "_steer"];

	private _route = _steer get "route";
	private _at = getPosASL _unit;
	private _leg = _steer get "leg";
	private _best = [1e9, _leg, 0];
	for "_i" from _leg to ((_leg + 1) min (count _route - 2)) do {
		private _a = _route select _i;
		private _way = (_route select (_i + 1)) vectorDiff _a;
		_way set [2, 0];
		private _len = (vectorMagnitude _way) max 0.01;
		private _along = 0 max ((((_at vectorDiff _a) vectorDotProduct _way) / _len) min _len);
		private _off = _at distance2D (_a vectorAdd (_way vectorMultiply (_along / _len)));
		if (_off < (_best select 0)) then { _best = [_off, _i, _along]; };
	};
	_best params ["_off", "_on", "_along"];
	_steer set ["leg", _on];
	private _boxes = _steer get "boxes";
	private _aim = [];
	private _tight = [];
	{
		([_route, _on, _along, _x] call bcombat_fnc_steer_point) params ["_point", "_pointLeg"];
		if (_pointLeg == _on && { _off <= bcombat_steer_lane }) exitWith { _aim = _point; };
		if ([_unit, _at, _point, _boxes] call bcombat_fnc_steer_lane_clear) then {
			if ([_unit, _at, _point, bcombat_steer_room, _boxes, true] call bcombat_fnc_hop_boxes_clear) exitWith { _aim = _point; };
			if (_tight isEqualTo []) then { _tight = _point; };
		};
		if (_aim isNotEqualTo []) exitWith {};
	} forEach bcombat_steer_ahead;
	// Only a tight line is clear: the nearest point of it. Nothing at all: back onto the route first.
	if (_aim isEqualTo []) then {
		_aim = if (_tight isEqualTo []) then { ([_route, _on, _along, 0.5] call bcombat_fnc_steer_point) select 0 } else { _tight };
	};
	_steer set ["aim", ASLToAGL ([_unit, _at, _aim] call bcombat_fnc_steer_turn)];
};

// The point to give the engine so that a running soldier comes round to _aim in time.
bcombat_fnc_steer_turn = {
	params ["_unit", "_at", "_aim"];

	private _v = velocity _unit;
	if (vectorMagnitude [_v select 0, _v select 1, 0] < 1.5) exitWith { _aim };
	private _heading = (_v select 0) atan2 (_v select 1);
	private _error = (((_at getDir _aim) - _heading + 540) mod 360) - 180;
	if (abs _error < 8) exitWith { _aim };
	private _most = bcombat_steer_lead_max max abs _error;
	private _turn = (-_most) max ((_error * bcombat_steer_lead) min _most);
	private _to = _at getPos [(_at distance2D _aim) max 2, _heading + _turn];
	[_to select 0, _to select 1, getTerrainHeightASL _to]
};

// Five times a second: may he still walk, is he making headway, and whose turn is it. Returns why to let go, or "".
bcombat_fnc_steer_review = {
	params ["_unit", "_steer"];

	if !([_unit] call bcombat_fnc_is_ai_unit && { [_unit] call bcombat_fnc_can_reposition }) exitWith { "not eligible" };
	private _pos = _steer get "pos";
	if (([_unit] call bcombat_fnc_cover_target) isNotEqualTo _pos) exitWith { "cover ended" };
	if (_unit distance2D (_steer get "at") >= 0.4 || { [_unit] call bcombat_fnc_hop_active }) then {
		private _at = getPosASL _unit;
		private _aim = [_steer get "aim", _pos] select ((_steer get "aim") isEqualTo []);
		// A soldier ordered while walking the other way first has to stop and turn round.
		if ((_at vectorDiff (_steer get "at")) vectorDotProduct ((AGLToASL _aim) vectorDiff _at) > 0) then { _steer set ["moved", true]; };
		_steer set ["at", _at];
		_steer set ["atTime", time];
	};
	private _held = time - (_steer get "atTime");
	private _moved = _steer get "moved";
	if (_steer get "on") exitWith {
		if (_held >= ([bcombat_steer_start_time, bcombat_steer_stuck_time] select _moved)) then {
			{ _steer set _x } forEach [["on", false], ["moved", false], ["atTime", time]];
		};
		""
	};
	if (_held < ([bcombat_steer_first_wait, bcombat_steer_wait] select _moved) || { _unit distance2D _pos < bcombat_steer_min_dist }) exitWith { "" };
	["no route", ""] select ([_unit, _steer] call bcombat_fnc_steer_take_over)
};

bcombat_fnc_steer_tick = {
	bcombat_steer_units = bcombat_steer_units select {
		private _unit = _x;
		private _steer = _unit getVariable "bcombat_steer";
		if (isNil "_steer") then { false } else {
			private _why = call {
				if (!local _unit || { !alive _unit }) exitWith { "remote" };
				private _reason = [_unit, _steer] call bcombat_fnc_steer_check;
				if (_reason != "" || { time < (_steer get "next") }) exitWith { _reason };
				_steer set ["next", time + 0.2];
				[_unit, _steer] call bcombat_fnc_steer_review
			};
			if (_why != "") then { [_unit, _why] call bcombat_fnc_steer_end; false } else {
				// A hop moves him by animation; it hands back to a fresh leg.
				if (_steer get "on" && { (_steer get "route") isNotEqualTo [] } && { !([_unit] call bcombat_fnc_hop_active) }) then {
					if (time >= (_steer get "aimAt")) then {
						_steer set ["aimAt", time + 0.1];
						[_unit, _steer] call bcombat_fnc_steer_aim;
					};
					_unit setDestination [_steer get "aim", "LEADER DIRECT", false];
				};
				true
			};
		};
	};
	if (bcombat_steer_units isEqualTo []) then {
		[bcombat_steer_pfh] call CBA_fnc_removePerFrameHandler;
		bcombat_steer_pfh = -1;
	};
};
