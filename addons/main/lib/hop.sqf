// Direct hops: short straight moves driven by animation instead of the engine's movement
// planner. Under close fire the planner can hold a soldier in place whatever it is told (the Layer-2
// hold); an animation is not subject to it. An animation also sees nothing: it runs through walls, poles and
// squadmates (VR probes, December 2026). So a hop runs only over ground bcombat_fnc_hop_probe cleared, watches the
// path ahead while running, and brakes and hands back to the engine on anything unexpected.
//
// A hop is one straight leg, or two around a corner (a wall's end, a building's corner) when the straight line is
// blocked and a corner point clears both legs and the cut between them. The cover move (task_move_to_cover) uses hops
// four ways: the whole move when it is short and clear, a first leg out of the fire zone before a long doMove (the
// launch), the last leg of a doMove that is held or under fire (the snap), and the rest of a doMove that is held
// farther out or behind a corner, along a route from lib/route.sqf.
//
// Use: bcombat_fnc_hop_probe (a dry run, no side effects) -> bcombat_fnc_hop_start -> poll the record's "result"
// ("" while running) -> on anything but "arrived", the caller decides what the engine does next. A caller may pass
// its own arrival test to bcombat_fnc_hop_start; the hop then ends "arrived" as soon as that test holds (the cover
// task passes the test its doMove would end on), and otherwise on the spot.
// Everything the hop does, its own time limit included, runs in its per-frame handler. So whoever waits for the result
// also asks bcombat_fnc_hop_silent and ends the hop himself if it stays away.

// Dev: Body. Check the surface at an end inside a known house's enclosing box.
bcombat_hop_house_ends = true;
// Dev: Body. Check the step before giving a runner a new heading.
// With only house ends enabled keep their original velocity watch.
bcombat_hop_stride_check = true;

// Length a hop may cover, in metres (both legs of a corner hop together).
bcombat_hop_min_dist = 1.5;
bcombat_hop_max_dist = 12.0;
// A corner hop: at most this much longer than the straight line, turning at most this much at the corner point, and
// switching to the second leg this far before the point (the crouched run carves a ~1.0 m radius arc at 170 deg/s).
bcombat_hop_corner_stretch = 1.35;
bcombat_hop_corner_turn = 75;
bcombat_hop_corner_switch = 1.1;
// The launch (bcombat_fnc_hop_launch_probe): first legs tried toward a far cover, longest first, and the least
// distance that must remain for the doMove after it.
bcombat_hop_launch_dists = [8, 6, 4];
bcombat_hop_launch_rest = 4;
// The snap: within this distance of the cover, a doMove that is held or under fire hands the rest to a hop.
bcombat_hop_snap_dist = 8;
// Continue a forward stride when the turn can stay close to the cleared line.
bcombat_hop_moving_speed = 1.2;
bcombat_hop_turn_rate = 170;
// A hop that takes over a moving soldier (bcombat_fnc_hop_takeover_wanted). A script variable and no setting, so that a
// benchmark can leave it out, as with the parts below. The least angle between his motion and the way to the spot, in
// degrees. Whether a soldier who is up runs upright, or crouched like the other hops. The frame of this machine's last check of a stop's ground.
bcombat_hop_takeover = true;
bcombat_hop_takeover_bearing = 90;
bcombat_hop_takeover_upright = true;
bcombat_hop_takeover_frame = -1;
// The first hop of a run to cover starts in the upright run if he stands upright
// (bcombat_fnc_hop_upright_wanted).
bcombat_hop_upright_start = true;
// The same for the last stride: false lets a run end wherever its strides bring it nearest the spot, screened or not.
bcombat_hop_stop_screened = true;
// And for every other hop that ends at the cover (bcombat_fnc_hop_screen_wanted).
bcombat_hop_stop_screened_any = true;
// A walk to cover that would end short of the spot and in the open is sent past the spot from the start
// (bcombat_fnc_cover_walk_goal), and bCombat stops him once the cover hides him. Seconds from a metre
// before the spot that this may take in all, and without coming nearer.
bcombat_cover_walk_past = true;
bcombat_cover_step_time = 2;
bcombat_cover_step_stall = 1;
// The run must begin within this many seconds of the start. Leaving an AI idle animation takes ~1.8-2.3 s (probe),
// stretching past 3 s under heavy server load.
bcombat_hop_start_time = 3.5;
// Once running, a hop that closes less than 0.35 m toward its current target in this many seconds has stalled.
bcombat_hop_stall_time = 1.2;
// Orders, eligibility, the path ahead and stalls are checked at this interval; arrival and steering every frame.
bcombat_hop_check_interval = 0.08;
// A hop along a route picks the point it runs to at this interval.
bcombat_hop_aim_interval = 0.1;
// How long hop_end keeps MOVE off while braking over an unreplaced MOVE path so Arma's path-follower never
// snaps the soldier back onto the stale spline (VR probe, December 2026: 1.8-4.4 m teleport without settle).
bcombat_hop_brake_min = 0.35;
bcombat_hop_brake_max = 0.75;
// Longest settle of a soldier who kneels after an upright run under an engine ATTACK.
bcombat_hop_kneel_max = 2;
// A hop whose handler has not run for this long has lost it, and so has one without a result this long after the handler
// must have ended it. Seconds of mission time, which gains at most 0.1 s a frame, so ten frames at the least.
bcombat_hop_silent_margin = 1;

// Gaits: [stance, [rifle, pistol], capsule heights]. Each set has forward, stop, speed (m/s),
// slide (m), two diagonals and optional short runs. Directions can override speed and slide.
// Use the actual angle of the animation's travel (VR velocity and getUnitMovesInfo). Assuming
// exact 45 degree multiples can leave enough drift to trigger a turn just before braking.
bcombat_hop_gaits = createHashMapFromArray [
	["crouch", ["Middle", [
		["AmovPknlMrunSrasWrflDf", "AmovPknlMstpSrasWrflDnon", 2.93, 0.63, [
			[-44.1, "AmovPknlMrunSrasWrflDfl"], [45.1, "AmovPknlMrunSrasWrflDfr"]
		], [
			[-90, "AmovPknlMrunSrasWrflDl", 3.04, 0.65], [90, "AmovPknlMrunSrasWrflDr", 3.04, 0.65],
			[-134.4, "AmovPknlMrunSrasWrflDbl", 2.65, 0.57], [136.6, "AmovPknlMrunSrasWrflDbr", 2.65, 0.57],
			[180, "AmovPknlMrunSrasWrflDb", 2.65, 0.57]
		]],
		["AmovPknlMrunSrasWpstDf", "AmovPknlMstpSrasWpstDnon", 3.55, 0.77, [
			[-44.7, "AmovPknlMrunSrasWpstDfl"], [45.3, "AmovPknlMrunSrasWpstDfr"]
		]]
	], [0.3, 0.8, 1.3]]],
	["upright", ["Up", [
		["AmovPercMrunSrasWrflDf", "AmovPercMstpSrasWrflDnon", 3.93, 0.85, [
			[-45.1, "AmovPercMrunSrasWrflDfl", 3.79, 0.82], [44.8, "AmovPercMrunSrasWrflDfr", 3.79, 0.82]
		]],
		["AmovPercMrunSrasWpstDf", "AmovPercMstpSrasWpstDnon", 3.93, 0.85, [
			[-45.4, "AmovPercMrunSrasWpstDfl"], [44.5, "AmovPercMrunSrasWpstDfr"]
		]]
	], [0.3, 0.8, 1.3, 1.7]]]
];
// [moves class, animation] -> whether that skeleton has the state, so a modded soldier without it never hops.
bcombat_hop_anim_cache = createHashMap;

bcombat_fnc_hop_active = {
	params [["_unit", objNull, [objNull]]];
	!isNull _unit && { !isNil { _unit getVariable "bcombat_hop" } }
};

// The stance the running hop holds, else "".
bcombat_fnc_hop_stance = {
	params [["_unit", objNull, [objNull]]];
	private _hop = _unit getVariable "bcombat_hop";
	if (isNil "_hop") exitWith { "" };
	_hop get "stance"
};

// The men other than _unit in the lane from _fromASL to _toASL (and _halfWidth past its end), _halfWidth either side of
// the line. Rays are not enough: a man who has gone prone lies under them (a lane probe missed one in 4 of 10 runs), and
// an animation runs straight through a man.
bcombat_fnc_hop_men_in_lane = {
	params ["_unit", "_fromASL", "_toASL", ["_halfWidth", 0.6]];

	private _len = _fromASL distance2D _toASL;
	if (_len < 0.01) exitWith { [] };
	private _fwd = [((_toASL select 0) - (_fromASL select 0)) / _len, ((_toASL select 1) - (_fromASL select 1)) / _len, 0];
	private _mid = [((_fromASL select 0) + (_toASL select 0)) / 2, ((_fromASL select 1) + (_toASL select 1)) / 2];
	private _men = _mid nearEntities [["CAManBase"], _len / 2 + _halfWidth * 2];
	_men select {
		// A route planner (lib/route.sqf), his own machine's or another's, is a VirtualMan_F and no man in the way.
		if (_x == _unit || { !alive _x } || { _x isKindOf "VirtualMan_F" }) then { false } else {
			private _rel = (getPosASL _x) vectorDiff _fromASL;
			private _along = (_rel select 0) * (_fwd select 0) + (_rel select 1) * (_fwd select 1);
			private _lat = (_rel select 0) * (_fwd select 1) - (_rel select 1) * (_fwd select 0);
			_along > 0 && { _along < _len + _halfWidth } && { abs _lat < _halfWidth }
		}
	}
};

bcombat_fnc_hop_man_in_lane = { (_this call bcombat_fnc_hop_men_in_lane) isNotEqualTo [] };

// Map-baked terrain obstacle types whose Geometry boxes are checked alongside placed objects.
// Trees and bushes are excluded so overhanging canopies do not refuse clear hops; trunks are caught by the capsule rays.
bcombat_hop_terrain_box_types = [
	"WALL", "FENCE", "HOUSE", "BUILDING", "CHURCH", "CHAPEL", "CROSS", "BUNKER", "FORTRESS",
	"FOUNTAIN", "VIEW-TOWER", "LIGHTHOUSE", "QUAY", "FUELSTATION", "HOSPITAL", "BUSSTOP",
	"TRANSMITTER", "STACK", "RUIN", "TOURISM", "WATERTOWER", "ROCK", "ROCKS", "HIDE",
	"SHIPWRECK", "POWERSOLAR", "POWERWAVE", "POWERWIND"
];

// Collects nearby non-man objects (placed objects plus classless map terrain obstacles) with their Geometry boxes
// and world-space vertical bounds once, so a corner search does not repeat spatial queries per candidate leg.
bcombat_fnc_hop_boxes_collect = {
	params ["_unit", "_centerAGL", "_radius"];

	private _seen = createHashMap;
	private _boxes = [];
	private _addObj = {
		params ["_o"];
		if (_o != _unit && { !(_o isKindOf "CAManBase") } && { isNull objectParent _o }) then {
			private _k = hashValue _o;
			if !(_k in _seen) then {
				_seen set [_k, true];
				(boundingBoxReal [_o, "Geometry"]) params ["_mn", "_mx", "_r"];
				if (_r >= 0.05) then {
					private _cx = ((_mn select 0) + (_mx select 0)) * 0.5;
					private _cy = ((_mn select 1) + (_mx select 1)) * 0.5;
					private _botZ = (_o modelToWorldWorld [_cx, _cy, _mn select 2]) select 2;
					private _topZ = (_o modelToWorldWorld [_cx, _cy, _mx select 2]) select 2;
					if (_botZ > _topZ) then {
						private _tmp = _botZ;
						_botZ = _topZ;
						_topZ = _tmp;
					};
					_boxes pushBack [_o, _mn, _mx, _botZ, _topZ];
				};
			};
		};
	};
	{ [_x] call _addObj; } forEach (nearestObjects [_centerAGL, [], _radius, true]);
	{ [_x] call _addObj; } forEach (nearestTerrainObjects [_centerAGL, bcombat_hop_terrain_box_types, _radius, false]);
	_boxes
};

// Only the outside strip of an intact house can give back ground.
// A line through the middle, even through open doors, keeps the box.
// _enter and _leave clip the line to the widened footprint.
bcombat_fnc_hop_house_clear = {
	params ["_unit", "_obj", "_lo", "_hi", "_a", "_b", "_from", "_to", "_enter", "_leave", "_route"];

	if (!(_obj isKindOf "House") || { !alive _obj }) exitWith { false };
	private _model = toLowerANSI ((getModelInfo _obj) param [0, ""]);
	if (["i_house_small_", "u_house_small_", "i_house_big_", "u_house_big_", "i_shop_", "u_shop_", "i_stone_house"] findIf {
		_model find _x == 0
	} < 0 || { ((_obj buildingPos 0) select 0) == 0 }) exitWith { false };
	if ([0, 1] findIf {
		((_a select _x) max (_b select _x)) <= (_lo select _x) + 2.25
			|| { ((_a select _x) min (_b select _x)) >= (_hi select _x) - 2.25 }
	} < 0) exitWith { false };

	private _start = vectorLinearConversion [0, 1, _enter, _from, _to];
	private _end = vectorLinearConversion [0, 1, _leave, _from, _to];
	private _length = _start distance2D _end;
	if (_length < 0.01 || { _length > 8 }) exitWith { false };
	private _dir = _start getDir _end;
	private _right = [cos _dir, -sin _dir, 0];
	// Full legs use the upright probe's solid clearance. The route
	// probe and its live watch see only the next strides. Allow the
	// full measured upright stop there, including a turn at the end.
	private _segment = _length;
	if (_leave == 1) then {
		private _past = [0.4, 1.3] select _route;
		_end = _end vectorAdd [_past * sin _dir, _past * cos _dir, 0];
		_length = _length + _past;
	};
	private _heights = (bcombat_hop_gaits get "upright") select 2;
	// The caller still tests every other box. Empty here asks just for
	// the terrain-following, two-sided GEOM capsule without recursing.
	if !([_unit, _start, _end, _heights, [], true, false] call bcombat_fnc_hop_capsule_clear) exitWith { false };

	// Along a wall a ray parallel to it can pass entirely inside it.
	// Sweep across the shoulders too, and refuse roofs, lintels and steps.
	private _side = _right vectorMultiply 0.4;
	private _samples = ceil (_segment / 0.35);
	private _extra = ceil ((_length - _segment) / 0.35);
	private _clear = true;
	for "_i" from 0 to _samples + _extra do {
		private _along = if (_i <= _samples) then { _segment * _i / _samples } else {
			_segment + (_length - _segment) * (_i - _samples) / _extra
		};
		private _p = vectorLinearConversion [0, _length, _along, _start, _end];
		_p set [2, getTerrainHeightASL _p];
		// Outside the requested line an eave several metres up
		// is harmless. Still require the full height of the body.
		private _height = [24, 1.9] select (_i > _samples);
		if ([-0.25, 0, 0.25] findIf {
			private _foot = _p vectorAdd (_right vectorMultiply _x);
			_foot set [2, getTerrainHeightASL _foot];
			private _hits = lineIntersectsSurfaces [_foot vectorAdd [0,0,_height], _foot vectorAdd [0,0,0.35], _unit, objNull, true, 4, "GEOM", "FIRE"];
			_hits findIf { _obj in (_x select [2,2]) } >= 0
		} >= 0) exitWith { _clear = false; };
		if (_heights findIf {
			private _at = _p vectorAdd [0,0,_x];
			[_at vectorDiff _side, _at vectorAdd _side, _unit, false] call bcombat_fnc_hop_ray_blocked
		} >= 0) exitWith { _clear = false; };
	};
	if (!_clear) exitWith { false };

	// Some recesses return a face in FIRE and VIEW but none in GEOM.
	// Cast from both ends as a face may be one-sided.
	private _lines = [];
	{
		private _s = _start vectorAdd (_right vectorMultiply _x);
		private _e = _end vectorAdd (_right vectorMultiply _x);
		_lines pushBack [_s, _e];
	} forEach [-0.3, 0, 0.3];
	{ _lines pushBack [_x vectorDiff _side, _x vectorAdd _side]; } forEach [_start, _end];
	_lines findIf {
		_x params ["_s", "_e"];
		_s set [2, getTerrainHeightASL _s];
		_e set [2, getTerrainHeightASL _e];
		_heights findIf {
			private _z = [0,0,_x];
			private _p = _s vectorAdd _z;
			private _q = _e vectorAdd _z;
			[[_p, _q], [_q, _p]] findIf {
				private _line = _x;
				["FIRE", "VIEW"] findIf {
					(lineIntersectsSurfaces (_line + [_unit, objNull, true, 4, _x, "NONE"])) findIf { _obj in (_x select [2,2]) } >= 0
				} >= 0
			} >= 0
		} >= 0
	} < 0
};

// True when an object's Geometry footprint, widened by _halfWidth, lies across the segment at body height. Rays alone
// are not enough: across a concrete wall's long faces (Land_CncWall4_F) GEOM, FIRE and VIEW rays at 0.8 m all pass
// through except over a 0.5 m strip, while its ends stop them, and a corner hop ran through its end (VR probe,
// December 2026). Only surveyed house ends can use the surface check instead. Men are
// checked from their positions (bcombat_fnc_hop_man_in_lane); thin things a box test misses, rays catch.
bcombat_fnc_hop_boxes_clear = {
	params ["_unit", "_fromASL", "_toASL", ["_halfWidth", 0.4], ["_boxes", []], ["_hasBoxes", false], ["_routeStride", false]];

	private _len = _fromASL distance2D _toASL;
	if (!_hasBoxes) then {
		private _mid = ASLToAGL ((_fromASL vectorAdd _toASL) vectorMultiply 0.5);
		_boxes = [_unit, _mid, _len / 2 + 8] call bcombat_fnc_hop_boxes_collect;
	};
	private _segMinZ = (getTerrainHeightASL _fromASL) min (getTerrainHeightASL _toASL);
	private _segMaxZ = (getTerrainHeightASL _fromASL) max (getTerrainHeightASL _toASL);
	private _fromAGL = ASLToAGL _fromASL;
	private _toAGL = ASLToAGL _toASL;
	(_boxes findIf {
		_x params ["_o", "_mn", "_mx", "_botZ", "_topZ"];
		// Body height: from above a 0.35 m step (the downward rays judge those) to a standing head.
		if (_topZ < _segMinZ + 0.35 || { _botZ > _segMaxZ + 1.8 }) then { false } else {
			private _a = _o worldToModel _fromAGL;
			private _b = _o worldToModel _toAGL;
			// Liang-Barsky: does the segment a-b meet the widened rectangle?
			private _x0 = (_mn select 0) - _halfWidth;
			private _x1 = (_mx select 0) + _halfWidth;
			private _y0 = (_mn select 1) - _halfWidth;
			private _y1 = (_mx select 1) + _halfWidth;
			private _dx = (_b select 0) - (_a select 0);
			private _dy = (_b select 1) - (_a select 1);
			private _t0 = 0;
			private _t1 = 1;
			private _hit = true;
			{
				_x params ["_pp", "_qq"];
				if (_pp == 0) then {
					if (_qq < 0) exitWith { _hit = false; };
				} else {
					private _t = _qq / _pp;
					if (_pp < 0) then { _t0 = _t0 max _t; } else { _t1 = _t1 min _t; };
					if (_t0 > _t1) exitWith { _hit = false; };
				};
				if (!_hit) exitWith {};
			} forEach [
				[-_dx, (_a select 0) - _x0], [_dx, _x1 - (_a select 0)],
				[-_dy, (_a select 1) - _y0], [_dy, _y1 - (_a select 1)]
			];
			// Only cached hop lanes. The step, a route's extra turning
			// room and a crossing between two outside points keep the box.
			if (_hit && { _hasBoxes } && { bcombat_dev_body && { bcombat_hop_house_ends } }
				&& { _halfWidth in [0.25, 0.4] } && { _t0 == 0 || { _t1 == 1 } }) then {
				_hit = !([_unit, _o, _mn, _mx, _a, _b, _fromASL, _toASL, _t0, _t1, _routeStride] call bcombat_fnc_hop_house_clear);
			};
			_hit
		};
	}) < 0
};

// Before taking over a moving soldier his current stride can carry
// him through a fence even if the planned leg clears its end.
// Allow four 0.2 s steps (reaction, blend and stop), bounded at the
// destination by the usual solid margin. Use the same full leg
// test here too: the turn at a house can carry him into its wall.
bcombat_fnc_hop_stride_clear = {
	params ["_unit", "_spot", "_boxes", "_velocity"];

	_velocity = [_velocity select 0, _velocity select 1, 0];
	private _speed = vectorMagnitude _velocity;
	if (_speed < bcombat_hop_moving_speed) exitWith { true };
	private _from = getPosASL _unit;
	private _reach = (_speed * 0.8) min ((_from distance2D _spot) + 0.4);
	private _ahead = _from vectorAdd (_velocity vectorMultiply (_reach / _speed));
	[_unit, _from, _ahead, 0.4, _boxes, true] call bcombat_fnc_hop_boxes_clear
};

// The next simulation step follows the facing just requested. Test
// that step and the stop before turning him. At a bend the next aim
// can reverse the turn. If the vertex is more than one turn away,
// check the two limiting directions of the stop too.
bcombat_fnc_hop_turn_clear = {
	params ["_unit", "_velocity", "_heading", "_vertex", "_slide", "_boxes"];

	private _speed = vectorMagnitude [_velocity select 0, _velocity select 1, 0];
	if (_speed < bcombat_hop_moving_speed) exitWith { true };
	private _carry = [0, 0, 0] getDir _velocity;
	if (abs (((_heading - _carry + 540) mod 360) - 180) < 1) exitWith { true };

	private _from = getPosASL _unit;
	private _knee = _from vectorAdd ([sin _heading, cos _heading, 0] vectorMultiply (_speed * 0.2));
	if !([_unit, _from, _knee, 0.25, _boxes, true] call bcombat_fnc_hop_boxes_clear) exitWith { false };
	private _limit = bcombat_hop_turn_rate * 0.2;
	private _directions = [_heading];
	if (abs ((((_unit getDir _vertex) - _carry + 540) mod 360) - 180) > _limit) then {
		_directions append [_heading - _limit, _heading + _limit];
	};
	(_directions findIf {
		private _tip = _knee vectorAdd ([sin _x, cos _x, 0] vectorMultiply _slide);
		!([_unit, _knee, _tip, 0.25, _boxes, true] call bcombat_fnc_hop_boxes_clear)
	}) < 0
};

// True when a GEOM surface crosses the segment, cast both ways: a ray finds only faces turned towards it. Without _men
// it looks past soldiers: a rifle reaches a metre out from the man who holds it.
bcombat_fnc_hop_ray_blocked = {
	params ["_a", "_b", "_unit", ["_men", true]];
	if (!_men) exitWith {
		([[_a, _b], [_b, _a]] findIf {
			((lineIntersectsSurfaces (_x + [_unit, objNull, true, 4, "GEOM", "NONE"])) findIf { !((_x select 2) isKindOf "CAManBase") }) >= 0
		}) >= 0
	};
	(lineIntersectsSurfaces [_a, _b, _unit, objNull, true, 1, "GEOM", "NONE"]) isNotEqualTo []
		|| { (lineIntersectsSurfaces [_b, _a, _unit, objNull, true, 1, "GEOM", "NONE"]) isNotEqualTo [] }
};

// True when no GEOM surface crosses a terrain-following capsule of rays across the shoulders (±0.3 m, 0.15 m spacing),
// at _heights above the ground, from _fromASL to _toASL. Legs longer than 4 m are split into terrain-hugging sub-segments
// so undulating ground (ditches, crests) never lets rays sail over low obstacles or dive underground.
bcombat_fnc_hop_capsule_clear = {
	params ["_unit", "_fromASL", "_toASL", "_heights", ["_boxes", []], ["_hasBoxes", false], ["_men", true]];

	private _len = _fromASL distance2D _toASL;
	if (_len < 0.01) exitWith { true };
	// Check pre-collected object boxes first to reject blocked legs before casting rays.
	if !([_unit, _fromASL, _toASL, 0.4, _boxes, _hasBoxes] call bcombat_fnc_hop_boxes_clear) exitWith { false };
	private _fwd = [((_toASL select 0) - (_fromASL select 0)) / _len, ((_toASL select 1) - (_fromASL select 1)) / _len, 0];
	private _right = [_fwd select 1, -(_fwd select 0), 0];
	private _segs = (ceil (_len / 4.0)) max 1;
	private _dx = (_toASL select 0) - (_fromASL select 0);
	private _dy = (_toASL select 1) - (_fromASL select 1);
	private _blocked = false;
	{
		private _lat = _right vectorMultiply _x;
		private _sx0 = (_fromASL select 0) + (_lat select 0);
		private _sy0 = (_fromASL select 1) + (_lat select 1);
		private _ax = _sx0;
		private _ay = _sy0;
		private _az = getTerrainHeightASL [_ax, _ay];
		for "_i" from 1 to _segs do {
			private _bx = _sx0 + _dx * _i / _segs;
			private _by = _sy0 + _dy * _i / _segs;
			private _bz = getTerrainHeightASL [_bx, _by];
			{
				if ([[_ax, _ay, _az + _x], [_bx, _by, _bz + _x], _unit, _men] call bcombat_fnc_hop_ray_blocked) exitWith { _blocked = true; };
			} forEach _heights;
			if (_blocked) exitWith {};
			_ax = _bx;
			_ay = _by;
			_az = _bz;
		};
		if (_blocked) exitWith {};
	} forEach [0, -0.15, 0.15, -0.3, 0.3];
	!_blocked
};

// Fail-closed geometry for one straight leg from _fromASL (default: where _unit stands) to _toASL. Returns "" when
// clear, else what blocks it. _heights are the capsule's ray heights above the ground. _final: _toASL is where the
// hop ends, so it must also be free to stand on; a corner point only needs the legs through it clear.
bcombat_fnc_hop_path_clear = {
	params ["_unit", "_toASL", "_heights", ["_fromASL", []], ["_final", true], ["_boxes", []], ["_hasBoxes", false]];

	if (_fromASL isEqualTo []) then { _fromASL = getPosASL _unit; };
	private _dist2D = _fromASL distance2D _toASL;
	if (_dist2D < 0.3) exitWith { "too short" };
	if (abs ((_toASL select 2) - (_fromASL select 2)) > 1.2) exitWith { "height" };
	if (surfaceIsWater _fromASL || { surfaceIsWater _toASL }) exitWith { "water" };

	// Both ends on the terrain itself: a floor, bridge, pier or rock under either end needs the engine's pathing.
	private _fromTZ = getTerrainHeightASL _fromASL;
	private _toTZ = getTerrainHeightASL _toASL;
	if (abs ((_fromASL select 2) - _fromTZ) > 0.35 || { abs ((_toASL select 2) - _toTZ) > 0.35 }) exitWith { "off terrain" };

	private _underRoof = false;
	{
		private _hits = lineIntersectsSurfaces [
			[_x select 0, _x select 1, (_x select 2) + 0.5], [_x select 0, _x select 1, (_x select 2) + 12],
			_unit, objNull, true, 2, "GEOM", "FIRE"
		];
		if ((_hits findIf { ((_x select 2) isKindOf "Building") || { (_x select 3) isKindOf "Building" } }) >= 0) exitWith {
			_underRoof = true;
		};
	} forEach [_fromASL, _toASL];
	if (_underRoof) exitWith { "under roof" };

	// Every metre: no water, no step or ledge.
	private _steps = (ceil _dist2D) max 2;
	private _dx = (_toASL select 0) - (_fromASL select 0);
	private _dy = (_toASL select 1) - (_fromASL select 1);
	private _samples = [];
	private _prevZ = _fromTZ;
	private _groundWhy = "";
	for "_i" from 1 to _steps do {
		private _sx = (_fromASL select 0) + _dx * _i / _steps;
		private _sy = (_fromASL select 1) + _dy * _i / _steps;
		if (surfaceIsWater [_sx, _sy]) exitWith { _groundWhy = "water"; };
		private _tz = getTerrainHeightASL [_sx, _sy];
		if (abs (_tz - _prevZ) > 0.45) exitWith { _groundWhy = "slope"; };
		_prevZ = _tz;
		_samples pushBack [_sx, _sy, _tz];
	};
	if (_groundWhy != "") exitWith { _groundWhy };

	// The stop slides on a little, and an animation passes through a man standing there.
	if (_final && { ((nearestObjects [ASLToAGL _toASL, ["CAManBase"], 0.8]) findIf { _x != _unit && { alive _x } && { !(_x isKindOf "VirtualMan_F") } }) >= 0 }) exitWith { "destination occupied" };
	if ([_unit, _fromASL, _toASL] call bcombat_fnc_hop_man_in_lane) exitWith { "man in the way" };

	if !([_unit, _fromASL, _toASL, _heights, _boxes, _hasBoxes] call bcombat_fnc_hop_capsule_clear) exitWith { "obstacle" };

	// Looking down at each sample (centerline every metre, plus alternating ±0.25 m shoulder edges every 2 m):
	// a thin rail, tabletop, or off-center low rock/curb can lie below or between the capsule's heights.
	private _right = [_dy / _dist2D, -_dx / _dist2D, 0];
	private _lowBlocked = false;
	{
		private _hits = lineIntersectsSurfaces [_x vectorAdd [0, 0, 1.5], _x vectorAdd [0, 0, -0.3], _unit, objNull, true, 1, "GEOM", "FIRE"];
		if (_hits isNotEqualTo [] && { ((_hits select 0 select 0) select 2) > (_x select 2) + 0.35 }) exitWith { _lowBlocked = true; };
		if (_forEachIndex mod 2 == 0) then {
			private _side = _right vectorMultiply ([0.25, -0.25] select ((_forEachIndex / 2) mod 2 == 1));
			private _sp = [_x select 0, _x select 1, 0] vectorAdd _side;
			private _stz = getTerrainHeightASL _sp;
			_sp set [2, _stz];
			private _shits = lineIntersectsSurfaces [_sp vectorAdd [0, 0, 1.5], _sp vectorAdd [0, 0, -0.3], _unit, objNull, true, 1, "GEOM", "FIRE"];
			if (_shits isNotEqualTo [] && { ((_shits select 0 select 0) select 2) > _stz + 0.35 }) then { _lowBlocked = true; };
		};
		if (_lowBlocked) exitWith {};
	} forEach _samples;
	if (_lowBlocked) exitWith { "low obstacle" };

	if (_final && { !([_toASL, _unit] call bcombat_fnc_cover_pos_clear) }) exitWith { "destination" };
	""
};

// A corner point for a two-leg hop from where _unit stands to _toASL, whose straight line is blocked: candidates beside
// the line, shortest path first, each needing both legs clear and the cut the runner makes as he turns before the
// point. Returns the point (ASL), or [] when none of the few tried clears. Bounded: at most 5 candidates get the full
// check, after a cheap one per leg (footprints and one ray).
bcombat_fnc_hop_corner = {
	params ["_unit", "_toASL", "_heights", "_maxDist", ["_boxes", []], ["_hasBoxes", false]];

	private _fromASL = getPosASL _unit;
	private _len = _fromASL distance2D _toASL;
	if (_len < 0.5) exitWith { [] };
	private _fwd = [((_toASL select 0) - (_fromASL select 0)) / _len, ((_toASL select 1) - (_fromASL select 1)) / _len, 0];
	private _right = [_fwd select 1, -(_fwd select 0), 0];
	private _maxTotal = _maxDist min (_len * bcombat_hop_corner_stretch);
	private _cands = [];
	private _addCand = {
		params ["_along", "_lat"];
		{
			private _p = _fromASL vectorAdd _along vectorAdd (_right vectorMultiply (_lat * _x));
			_p set [2, getTerrainHeightASL _p];
			private _l1 = _fromASL distance2D _p;
			private _l2 = _p distance2D _toASL;
			private _turn = abs ((((_p getDir _toASL) - (_fromASL getDir _p) + 540) mod 360) - 180);
			if (_l1 >= 0.8 && { _l2 >= 0.8 } && { _l1 + _l2 <= _maxTotal } && { _turn <= bcombat_hop_corner_turn }) then {
				_cands pushBack [_l1 + _l2, _p];
			};
		} forEach [1, -1];
	};
	{
		private _t = _x;
		private _along = _fwd vectorMultiply (_t * _len);
		// A 45-degree bend lets the diagonal-to-forward blend do most of the turn.
		private _h45 = (_len * 0.5) * (sqrt (1 + 4 * _t * (1 - _t)) - 1);
		if (_h45 >= 0.85) then { [_along, _h45] call _addCand; };
		{ [_along, _x] call _addCand; } forEach [1.0, 1.75, 2.5, 3.25, 4.0];
	} forEach [0.5, 0.3, 0.7];
	_cands sort true;

	// Fetch nearby object boxes once for the whole corner search envelope.
	if (!_hasBoxes) then {
		private _midAGL = ASLToAGL ((_fromASL vectorAdd _toASL) vectorMultiply 0.5);
		_boxes = [_unit, _midAGL, _len / 2 + 4 + 8] call bcombat_fnc_hop_boxes_collect;
	};

	// The footprints and one ray: no full check is spent on a candidate these already refuse.
	private _cheap = {
		params ["_a", "_b"];
		[_unit, _a, _b, 0.4, _boxes, true] call bcombat_fnc_hop_boxes_clear
			&& { !([_a vectorAdd [0, 0, 0.8], _b vectorAdd [0, 0, 0.8], _unit] call bcombat_fnc_hop_ray_blocked) }
	};
	private _found = [];
	private _tried = 0;
	{
		_x params ["", "_p"];
		if (_tried >= 5) exitWith {};
		if ([_fromASL, _p] call _cheap && { [_p, _toASL] call _cheap }) then {
			_tried = _tried + 1;
			private _d1 = vectorNormalized (_p vectorDiff _fromASL);
			private _d2 = vectorNormalized (_toASL vectorDiff _p);
			private _cutOff = bcombat_hop_corner_switch min ((_fromASL distance2D _p) * 0.5) min ((_p distance2D _toASL) * 0.5);
			private _cutA = _p vectorDiff (_d1 vectorMultiply _cutOff);
			private _cutB = _p vectorAdd (_d2 vectorMultiply _cutOff);
			if (
				([_unit, _p, _heights, _fromASL, false, _boxes, true] call bcombat_fnc_hop_path_clear) == ""
				&& { ([_unit, _toASL, _heights, _p, true, _boxes, true] call bcombat_fnc_hop_path_clear) == "" }
				&& { [_unit, _cutA, _cutB, _heights, _boxes, true] call bcombat_fnc_hop_capsule_clear }
			) then { _found = _p; };
		};
		if (_found isNotEqualTo []) exitWith {};
	} forEach _cands;
	_found
};

// A running soldier's pace _t seconds after a stop was asked for, measured in lanes to within 0.1 m/s. _paces: his pace
// now, those he passes through, and 0. The stop takes hold 0.27 to 0.37 s after it was asked for, so the last full step is
// counted up to 0.38 s. A step at a twelfth of the pace follows.
bcombat_fnc_hop_stop_pace = {
	params ["_paces", "_t"];
	private _i = floor ((_t - 0.38) / 0.2);
	if (_i < 0) exitWith { _paces select 0 };
	private _k = floor (_i / 2) min (count _paces - 2);
	private _next = _paces select (_k + 1);
	if (_i > 2 * _k) exitWith { _next };
	if (_next == 0) then { 0.08 * (_paces select _k) } else { ((_paces select _k) + 2 * _next) / 3 }
};

// The end of the ground _metres past _spotASL, which a late stop out of a run from _fromASL may carry _unit over, [] if it
// is not free. Two stops in a hundred take one step more than the others and carry him up to 1.28 m past the spot, 0.79 m
// crouched. _solid: look for solid things only that far.
bcombat_fnc_hop_past_spot = {
	params ["_unit", "_fromASL", "_spotASL", "_metres", "_heights", "_boxes", ["_solid", -1]];

	private _dir = _fromASL getDir _spotASL;
	private _past = _spotASL vectorAdd [_metres * sin _dir, _metres * cos _dir, 0];
	_past set [2, getTerrainHeightASL _past];
	if (
		surfaceIsWater _past || { abs ((_past select 2) - (_spotASL select 2)) > 0.45 }
		|| { [_unit, _spotASL, _past] call bcombat_fnc_hop_man_in_lane }
		// Past soldiers with the rays: a rifle reaches a metre out from the man who holds it.
		|| {
			private _end = if (_solid < 0) then { _past } else { _spotASL vectorAdd ((_past vectorDiff _spotASL) vectorMultiply (_solid / _metres)) };
			!([_unit, _spotASL, _end, _heights, _boxes, true, false] call bcombat_fnc_hop_capsule_clear)
		}
	) exitWith { [] };
	_past
};

// May an ordinary hop of _unit, neither an upright start nor a takeover, choose its last stride too?
bcombat_fnc_hop_screen_wanted = {
	params ["_unit"];
	bcombat_hop_stop_screened_any
};

// Would both shoulders of _unit, 0.6 m up, be hidden from _threatASL if he stood at _atASL? _facing: the place from which
// the line to the threat is taken, so that places close together are compared across the same line.
bcombat_fnc_cover_shoulders_hidden = {
	params ["_unit", "_atASL", "_threatASL", "_threat", ["_facing", _this select 1]];

	private _dir = _facing getDir _threatASL;
	private _across = [cos _dir, -(sin _dir), 0];
	([0.2, -0.2] findIf { !(([_atASL vectorAdd (_across vectorMultiply _x), 0.6, _threatASL, _unit, _threat] call bcombat_fnc_close_cover_probe) select 0) }) < 0
};

// The place _metres from _spotASL along _dir, with the ground beneath it: 0.6 m up is where the shoulders are looked for, and
// a slope is a third of a metre higher or lower at the end of a stride. A spot off the ground, as on the floor of a house,
// keeps its height.
bcombat_fnc_cover_beside_spot = {
	params ["_spotASL", "_dir", "_metres"];

	private _at = _spotASL vectorAdd [_metres * sin _dir, _metres * cos _dir, 0];
	private _ground = getTerrainHeightASL _spotASL;
	if (abs ((_spotASL select 2) - _ground) <= 0.35) then { _at set [2, (_spotASL select 2) + (getTerrainHeightASL _at) - _ground]; };
	_at
};

// Where Arma shall walk _unit to for the cover at _pos, or [] for the spot itself. Arma ends a doMove up to
// 1 m before its goal, and there bCombat stopped him too, beside the cover rather than behind it. So where the straight way
// would end open to the threat his cover was chosen for, 0.9 m before a spot that is hidden from it, the goal lies past the
// spot. It has to from the start: a doMove given again in the last two metres left four walkers in ten standing under fire.
// One that ends 1.2 m past the spot brings him 0.2 to 0.8 m past it if nobody stops him (VR probe, 60 of 60), and one that
// ends less than 1.8 m from him ends at once. The ground there must be free, and as nobody can stop him to the decimetre
// the cover must hide him some way past the spot too.
bcombat_fnc_cover_walk_goal = {
	params ["_unit", "_pos", "_threatASL", "_threat"];

	if (!bcombat_cover_walk_past || { _threatASL isEqualTo [] }) exitWith { [] };
	private _from = getPosASL _unit;
	private _spot = AGLToASL _pos;
	private _left = _from distance2D _spot;
	if (_left < 0.2) exitWith { [] };
	private _dir = _from getDir _spot;
	private _hidden = {
		[_unit, [_spot, _dir, _this] call bcombat_fnc_cover_beside_spot, _threatASL, _threat, _spot] call bcombat_fnc_cover_shoulders_hidden
	};
	if ((-(0.9 min _left)) call _hidden || { !(0 call _hidden) } || { !(0.6 call _hidden) }) exitWith { [] };
	private _boxes = [_unit, _pos, 3] call bcombat_fnc_hop_boxes_collect;
	private _goal = [_unit, _from, _spot, 1.2 max (1.85 - _left), [0.3, 0.8, 1.3], _boxes] call bcombat_fnc_hop_past_spot;
	if (_goal isEqualTo []) then { [] } else { ASLToAGL _goal }
};

// Whether _unit should take one more stride before he stops. A soldier whom Arma moves five times a second covers 0.76 m
// upright in one stride, 0.57 m crouched, and can stop only between two. Where the nearest stop lies short of the spot and leaves him outside
// the end of his cover, the next one may lie behind it. Compared are the two places he would come to stand on, both
// shoulders low against the threat his cover was chosen for. The ground to the farther one must be free.
bcombat_fnc_hop_run_on = {
	params ["_unit", "_hop", "_dist", "_stride"];

	private _short = _dist - (_hop get "slide");
	if (!bcombat_hop_stop_screened || { !("screen" in _hop) } || { _short <= 0.15 } || { _stride <= _short }) exitWith { false };
	(_hop get "screen") params ["_threatASL", "_threat"];
	private _from = getPosASL _unit;
	private _spot = _hop get "dest";
	private _dir = _from getDir _spot;
	private _screened = { [_unit, [_spot, _dir, _this] call bcombat_fnc_cover_beside_spot, _threatASL, _threat, _spot] call bcombat_fnc_cover_shoulders_hidden };
	!((-_short) call _screened)
		&& { (_stride - _short) call _screened }
		&& { ([_unit, _from, _spot, _stride - _short, [0.3, 0.8, 1.3], _hop get "boxes"] call bcombat_fnc_hop_past_spot) isNotEqualTo [] }
};

// May a hop run _unit from _fromASL straight to _spotASL, and on past it? Returns why not, or "", and adds what it found
// free to _legs. A leg whose ends lie within a third of a metre of one in _legs is free.
bcombat_fnc_hop_run_ground = {
	params ["_unit", "_fromASL", "_spotASL", "_upright", "_boxes", "_legs"];

	if ((_legs findIf { (_x select 1) isEqualTo _spotASL && { (_x select 0) distance2D _fromASL < 0.35 } }) >= 0) exitWith { "" };
	private _heights = (bcombat_hop_gaits get (["crouch", "upright"] select (_upright || { (toLowerANSI animationState _unit) find "amovperc" == 0 }))) select 2;
	if (([_unit, _spotASL, _heights, _fromASL, true, _boxes, true] call bcombat_fnc_hop_path_clear) != "") exitWith { "stop not clear" };

	private _dir = _fromASL getDir _spotASL;
	private _why = "";
	if ((_legs findIf { (_x select 0) isEqualTo _spotASL && { cos ((_spotASL getDir (_x select 1)) - _dir) > 0.99 } }) < 0) then {
		private _past = [_unit, _fromASL, _spotASL, [0.8, 1.3] select _upright, _heights, _boxes] call bcombat_fnc_hop_past_spot;
		if (_past isEqualTo []) exitWith { _why = "not clear past the spot"; };
		_legs pushBack [_spotASL, _past];
	};
	if (_why == "") then { _legs pushBack [_fromASL, _spotASL]; };
	_why
};

// The ground a moving soldier crosses when a hop stops him now, turns him towards _spotASL while he slides, and runs him
// there in a straight line (docs/plans/moving_start_build.md). Only checks. Returns [why not, or "" when all of it is free;
// the ground it found free, as legs of [from, to]]. _boxes: the obstacles bcombat_fnc_hop_boxes_collect found.
// Arma moves him in steps of 0.2 s, each along the way he faces when it comes. Nothing shows when the next one is due, so
// his slide is worked out for three moments of it. Nor does it show that Arma has already picked his next stride. He then
// takes that up first and stands one or two steps later than usual, often out of a sprint. So the slide has to be free to
// its farthest end. The run is checked from where he usually stands. If he stands elsewhere, bcombat_fnc_hop_check checks
// it from there before he runs.
bcombat_fnc_hop_stop_ground = {
	params ["_unit", "_spotASL", "_upright", "_boxes"];

	private _up = (toLowerANSI (animationState _unit)) find "amovperc" == 0;
	private _heights = (bcombat_hop_gaits get (["crouch", "upright"] select (_upright || _up))) select 2;
	private _speed = vectorMagnitude velocity _unit;
	private _paces = [_speed, _speed max ([4.67, 5.05] select _up), 0];
	private _start = getPosASL _unit;
	private _legs = [];
	private _why = "";
	{
		private _wait = _x;
		_start params ["_px", "_py"];
		private _dir = getDir _unit;
		private _at = _start;
		// As far as his slide has been checked. A step shorter than a third of a metre is checked together with the next.
		private _checked = _start;
		private _turn = bcombat_hop_turn_rate * _wait;
		private _stood = false;
		for "_i" from 0 to 12 do {
			private _t = _wait + 0.2 * _i;
			// Here the usual stop has taken hold.
			if (!_stood && { _t >= 0.38 }) then {
				_stood = true;
				if (_at distance2D _spotASL < 0.6) exitWith { _why = "stop too near"; };
				_why = [_unit, _at, _spotASL, _upright, _boxes, _legs] call bcombat_fnc_hop_run_ground;
			};
			private _pace = [_paces, _t] call bcombat_fnc_hop_stop_pace;
			if (_why != "" || { _pace == 0 }) exitWith {};
			private _diff = (((([_px, _py, 0] getDir _spotASL) - _dir + 540) mod 360) - 180);
			_dir = _dir + ((_diff min _turn) max -_turn);
			// After his first step bcombat_fnc_hop_steer turns him by half as much as after each later one.
			_turn = bcombat_hop_turn_rate * ([0.2, 0.1] select (_i == 0));
			_px = _px + sin _dir * _pace * 0.2;
			_py = _py + cos _dir * _pace * 0.2;
			_at = [_px, _py, getTerrainHeightASL [_px, _py]];
			private _from = _checked;
			if (_from distance2D _at < 0.35) then { continue };
			_checked = _at;
			if ((_legs findIf { (_x select 0) distance2D _from < 0.35 && { (_x select 1) distance2D _at < 0.35 } }) >= 0) then { continue };
			if (([_unit, _at, _heights, _from, false, _boxes, true] call bcombat_fnc_hop_path_clear) != "") exitWith { _why = "stop not clear"; };
			_legs pushBack [_from, _at];
		};
		if (_why != "") exitWith {};
	} forEach [0.01, 0.1, 0.2];
	[_why, [_legs, []] select (_why != "")]
};

// Dry run: may _unit hop to _destAGL now? Changes nothing. Returns a plan whose "why" is "" when the hop may start
// and names the obstacle otherwise. _gait "" picks one from the mission's stance order. _maxDist caps the hop's length
// (default bcombat_hop_max_dist); _corner false keeps it to one straight leg. A launch must face the following walk.
// _request, an answered bcombat_fnc_route_request, has the hop follow that route, whatever its length and corners.
// _first: the hop is the first order of a run to cover. It may take a moving soldier over (bcombat_fnc_hop_takeover_wanted)
// and then has "takeover" in its plan. The ground of his stop is not checked here: by the time of the start he has run on,
// so bcombat_fnc_hop_start does it. And it may start upright from where he stands (bcombat_fnc_hop_upright_wanted).
bcombat_fnc_hop_probe = {
	params [["_unit", objNull, [objNull]], ["_destAGL", [], [[]]], ["_gait", "", [""]], ["_maxDist", -1, [0]], ["_corner", true, [true]], ["_launch", false, [true]], ["_request", createHashMap, [createHashMap]], ["_first", false, [true]]];

	private _asked = _gait;
	private _wanted = _first && { !isNull _unit } && { _destAGL isNotEqualTo [] }
		&& { [_unit, AGLToASL _destAGL] call bcombat_fnc_hop_takeover_wanted };
	private _taken = _wanted;
	private _upright = _first && { !_wanted } && { _gait == "" } && { [_unit] call bcombat_fnc_hop_upright_wanted };
	if (_maxDist < 0) then { _maxDist = bcombat_hop_max_dist; };
	private _plan = createHashMapFromArray [["why", ""]];
	private _why = call {
		if (isNull _unit || { _destAGL isEqualTo [] }) exitWith { "no position" };
		([_unit] call bcombat_fnc_hop_eligibility) params ["_reason", ["_missionStance", ""], ["_weapon", ""]];
		if (_reason != "") exitWith { _reason };
		if (_missionStance != "AUTO") then { _upright = false; };
		private _points = +(_request getOrDefault ["points", []]);
		private _follow = _points isNotEqualTo [];
		if (_gait == "") then {
			// Getting up costs a crouched man more than he gains on a short way.
			private _long = _follow && { _missionStance == "AUTO" } && { stance _unit != "CROUCH" || { _unit distance2D _destAGL > bcombat_hop_max_dist } };
			private _up = _taken && { bcombat_hop_takeover_upright } && { _missionStance == "AUTO" }
				&& { (toLowerANSI animationState _unit) find "amovperc" == 0 };
			_gait = ["crouch", "upright"] select (_missionStance == "UP" || _long || _up || _upright);
		};
		private _spec = bcombat_hop_gaits getOrDefault [_gait, []];
		if (_spec isEqualTo []) exitWith { "no gait" };
		_spec params ["_stance", "_anims", "_heights"];
		private _gaitAnims = _anims select (parseNumber (_weapon == handgunWeapon _unit));
		_gaitAnims params ["_df", "_stop", "_speed", "_slide", ["_diagonals", []], ["_shifts", []]];

		// A mission speed cap below the gait's speed stays the mission's.
		private _cap = [_unit] call bcombat_fnc_mission_speed;
		if (_cap >= 0 && { _cap < _speed }) exitWith { "speed cap" };

		private _moves = getText (configOf _unit >> "moves");
		private _animOk = {
			params ["_a"];
			if (_a == "") exitWith { false };
			private _key = _moves + "/" + _a;
			private _ok = bcombat_hop_anim_cache get _key;
			if (isNil "_ok") then {
				_ok = isClass (configFile >> _moves >> "States" >> _a);
				bcombat_hop_anim_cache set [_key, _ok];
			};
			_ok
		};
		if (!([_df] call _animOk) || { !([_stop] call _animOk) }) exitWith { "no animation" };

		private _fromASL = getPosASL _unit;
		private _toASL = AGLToASL _destAGL;
		private _straight = _fromASL distance2D _toASL;
		if (_straight < bcombat_hop_min_dist) exitWith { "too short" };
		if (!_follow && { _straight > _maxDist }) exitWith { "too far" };
		// Collect obstacle boxes once for straight check, corner fallback, and live lookahead during the run.
		private _midAGL = ASLToAGL ((_fromASL vectorAdd _toASL) vectorMultiply 0.5);
		private _boxes = if (_follow) then { _request get "boxes" } else { [_unit, _midAGL, _straight / 2 + ([8, 12] select _corner)] call bcombat_fnc_hop_boxes_collect };
		private _path = [_toASL];
		private _geo = if (_follow) then {
			private _moved = _fromASL distance2D (_points select 0);
			_points set [0, _fromASL];
			_path = _points select [1, count _points - 1];
			if (_moved > 0.3 && { !([_unit, _fromASL, _path select 0, _boxes] call bcombat_fnc_route_lane_clear) }) exitWith { "off the route" };
			if (((nearestObjects [_destAGL, ["CAManBase"], 0.8]) findIf { _x != _unit && { alive _x } && { !(_x isKindOf "VirtualMan_F") } }) >= 0) exitWith { "destination occupied" };
			// The first strides, as the checks of the running hop will see them.
			private _start = createHashMapFromArray [["route", _points], ["leg", 0], ["boxes", _boxes]];
			[_unit, _start] call bcombat_fnc_route_aim;
			private _aim = _start get "aim";
			private _near = _fromASL vectorAdd ((_fromASL vectorFromTo _aim) vectorMultiply ((_fromASL distance2D _aim) min (_slide + 1)));
			if ([_unit, _fromASL, _near] call bcombat_fnc_hop_man_in_lane) exitWith { "man in the way" };
			["obstacle", ""] select ([_unit, _fromASL, _near, 0.25, _boxes, true, true] call bcombat_fnc_hop_boxes_clear)
		} else {
			[_unit, _toASL, _heights, _fromASL, true, _boxes, true] call bcombat_fnc_hop_path_clear
		};
		// A wall's end or a corner across the line: round it on two legs if a corner point clears.
		// Not in an upright start: the room a corner needs was measured in the crouched run, which turns more tightly.
		if (!_follow && { _corner } && { !_upright } && { _geo in ["obstacle", "low obstacle"] }) then {
			private _p = [_unit, _toASL, _heights, _maxDist, _boxes, true] call bcombat_fnc_hop_corner;
			if (_p isNotEqualTo []) then {
				_path = [_p, _toASL];
				_geo = "";
			};
		};
		if (_geo != "") exitWith { _geo };
		if (bcombat_dev_body && { bcombat_hop_house_ends || bcombat_hop_stride_check } && {
			!([_unit, _toASL, _boxes, velocity _unit] call bcombat_fnc_hop_stride_clear)
		}) exitWith { "obstacle" };
		// Men, steps and water are looked for as far as his longest stop goes, solid things not: most cover has one half a
		// metre behind the spot. One stop in a hundred goes farther than 0.4 m, as with the crouched hop, which looks for
		// nothing there. To brake earlier for it kept him so far from his cover that he was hit three times as often.
		if (_upright && { ([_unit, _fromASL, _toASL, 1.3, _heights, _boxes, 0.4] call bcombat_fnc_hop_past_spot) isEqualTo [] }) exitWith { "not clear past the spot" };

		private _legMoves = [_df];
		private _moveOff = 0;
		private _switchDist = bcombat_hop_corner_switch;
		// Interpolate from a diagonal into a forward run through the bend.
		if (_follow) then { _legMoves = _path apply { _df }; } else { if (count _path > 1) then {
			private _cp = _path select 0;
			private _signedTurn = (((_cp getDir _toASL) - (_fromASL getDir _cp) + 540) mod 360) - 180;
			private _diag = _diagonals param [parseNumber (_signedTurn < 0), []];
			if (abs _signedTurn >= 28 && { _diag isNotEqualTo [] } && { [_diag select 1] call _animOk }) then {
				_legMoves = [_diag select 1, _df];
				_moveOff = _diag select 0;
				_switchDist = 0.65;
			} else {
				_legMoves = [_df, _df];
			};
		} else {
			// From rest, let the feet take the cleared line with the smallest body turn. A running
			// takeover keeps its forward stride. Reserve backpedalling and lateral runs for short shifts.
			if (!_launch && { vectorMagnitude velocity _unit < bcombat_hop_moving_speed }) then {
				private _bearing = (_fromASL getDir _toASL) - getDir _unit;
				private _best = abs (((_bearing + 540) mod 360) - 180);
				private _runs = if (_straight <= 6) then { _diagonals + _shifts } else { _diagonals };
				{
					_x params ["_offset", "_anim", ["_pace", _speed], ["_brake", _slide]];
					private _turn = abs (((_bearing - _offset + 540) mod 360) - 180);
					if (_turn < _best && { _cap < 0 || { _cap >= _pace } } && { [_anim] call _animOk }) then {
						_best = _turn;
						_legMoves = [_anim];
						_moveOff = _offset;
						_speed = _pace;
						_slide = _brake;
					};
				} forEach _runs;
			};
		}; };

		if (_taken) then { _taken = count _path == 1; };
		if (!_taken && { !([_unit, _path select 0, _moveOff] call bcombat_fnc_hop_can_join) }) exitWith { "no room to blend" };
		private _total = 0;
		private _prev = _fromASL;
		{ _total = _total + (_prev distance2D _x); _prev = _x; } forEach _path;
		_plan set ["path", _path];
		_plan set ["legMoves", _legMoves];
		_plan set ["moveOff", _moveOff];
		_plan set ["switchDist", _switchDist];
		_plan set ["boxes", _boxes];
		_plan set ["maxDist", _maxDist];
		_plan set ["corner", _corner];
		_plan set ["launch", _launch];
		_plan set ["request", _request];
		if (_follow) then { _plan set ["route", _points]; };
		if (_taken) then { _plan set ["takeover", true]; };
		// The upright run is his own choice here, not the mission's: he kneels at the spot like after any other hop.
		if (_first && { _gait == "upright" } && { _missionStance == "AUTO" }) then { _plan set ["kneel", true]; };
		_plan set ["dest", _toASL];
		_plan set ["from", _fromASL];
		_plan set ["at", time];
		_plan set ["gait", _gait];
		_plan set ["stance", _stance];
		_plan set ["move", _df];
		_plan set ["stop", _stop];
		_plan set ["weapon", _weapon];
		_plan set ["speed", _speed];
		_plan set ["slide", _slide];
		_plan set ["dist", _total];
		""
	};
	// Where a takeover or an upright start does not fit, the answer is that for any other soldier, in his gait.
	if (_wanted && { _why != "" || { !("takeover" in _plan) } } || { _upright && { _why != "" } }) exitWith {
		[_unit, _destAGL, _asked, _maxDist, _corner, _launch, _request] call bcombat_fnc_hop_probe
	};
	_plan set ["why", _why];
	_plan
};

// True when the straight line from _fromASL to _toASL looks open to an ordinary move: no GEOM across it at knee or
// chest height and no water or step on it. Lighter than a hop's probe: it only says the engine's route from _fromASL
// probably runs on along the line, so that a launch toward the cover is not a run toward a wall.
bcombat_fnc_hop_line_open = {
	params ["_unit", "_fromASL", "_toASL"];

	private _len = _fromASL distance2D _toASL;
	if (_len < 0.5) exitWith { true };
	private _steps = ceil (_len / 2);
	private _prevZ = getTerrainHeightASL _fromASL;
	private _open = true;
	for "_i" from 1 to _steps do {
		private _p = _fromASL vectorAdd ((_toASL vectorDiff _fromASL) vectorMultiply (_i / _steps));
		if (surfaceIsWater _p) exitWith { _open = false; };
		private _z = getTerrainHeightASL _p;
		if (abs (_z - _prevZ) > 0.9) exitWith { _open = false; };
		_prevZ = _z;
	};
	if (!_open) exitWith { false };
	if !([_unit, _fromASL, _toASL, 0.25] call bcombat_fnc_hop_boxes_clear) exitWith { false };
	private _fromTZ = getTerrainHeightASL _fromASL;
	private _toTZ = getTerrainHeightASL _toASL;
	([0.5, 1.2] findIf {
		[[_fromASL select 0, _fromASL select 1, _fromTZ + _x], [_toASL select 0, _toASL select 1, _toTZ + _x], _unit] call bcombat_fnc_hop_ray_blocked
	}) < 0
};

// The launch: a first straight leg toward _destAGL, too far or too blocked to hop whole, that gets the soldier out of
// the fire zone before the doMove takes over. Tries each of bcombat_hop_launch_dists along the line, longest first,
// and needs the line from there on open (bcombat_fnc_hop_line_open) except its last _keepClear metres, where the cover
// itself stands. Returns a plan as bcombat_fnc_hop_probe does ("no launch" when none fits).
bcombat_fnc_hop_launch_probe = {
	params [["_unit", objNull, [objNull]], ["_destAGL", [], [[]]], ["_keepClear", 2.5, [0]]];

	private _fromASL = getPosASL _unit;
	private _toASL = AGLToASL _destAGL;
	private _len = _fromASL distance2D _toASL;
	private _fwd = vectorNormalized [(_toASL select 0) - (_fromASL select 0), (_toASL select 1) - (_fromASL select 1), 0];
	private _plan = createHashMapFromArray [["why", "no launch"]];
	{
		// The rest must stay worth a doMove: a launch that ends next to the cover is just a short hop.
		if (_len - _x >= bcombat_hop_launch_rest) then {
			private _p = _fromASL vectorAdd (_fwd vectorMultiply _x);
			_p set [2, getTerrainHeightASL _p];
			private _restEnd = _p vectorAdd (_fwd vectorMultiply ((_len - _x - _keepClear) max 0));
			if ([_unit, _p, _restEnd] call bcombat_fnc_hop_line_open) then {
				private _try = [_unit, ASLToAGL _p, "", _x + 0.05, false, true] call bcombat_fnc_hop_probe;
				if ((_try get "why") == "") then { _plan = _try; };
			};
		};
		if ((_plan get "why") == "") exitWith {};
	} forEach bcombat_hop_launch_dists;
	_plan
};

// Start the run or change legs. Keep the current stride when it already matches. Otherwise discard
// the previous leg's queue and let Arma blend into the next one, with a cycle in reserve on long legs.
bcombat_fnc_hop_play = {
	params ["_unit", "_hop", "_dist", "_now"];

	private _state = toLowerANSI (animationState _unit);
	private _move = _hop get "move";
	if ((_hop get "animAt") < 0) then {
		_hop set ["animAt", _now];
		if (_state find "mrun" >= 0 && { vectorMagnitude velocity _unit >= bcombat_hop_moving_speed }) then {
			_hop set ["runAt", _now];
			_hop set ["progDist", _dist];
			_hop set ["progT", _now];
		};
	};
	_hop set ["lastPlay", _now];
	if (_state == (_hop get "moveL")) then {
		_unit playMove _move;
	} else {
		_unit playMoveNow _move;
		if (_dist > 3.5) then { _unit playMove _move; };
	};
};

// The steering of a takeover until he runs. The stop is asked for in the frame that takes MOVE from him, in his own
// posture, unless Arma has begun one. He turns after each step while he slides, as in a run, and on every frame once he
// stands. The first stride comes 0.3 s after it is asked for, time for 90 degrees, so it is asked for at 75 or less.
bcombat_fnc_hop_steer_stop = {
	params ["_unit", "_hop", "_dest", "_dist", "_now"];

	private _phase = _hop get "takeover";
	if (_phase == "stop") then {
		private _state = toLowerANSI (animationState _unit);
		if (_state find "mstp" < 0) then {
			_unit playMoveNow (["AmovPercMstpSrasWrflDnon", "AmovPknlMstpSrasWrflDnon"] select (_state find "amovpknl" == 0));
		};
		_phase = "slide";
		_hop set ["haltAt", _now];
	};
	private _speed = vectorMagnitude velocity _unit;
	if (_phase == "slide" && { _speed < 0.5 || { _now - (_hop get "haltAt") > 1.1 } }) then {
		_phase = "turn";
		// Before he runs from here: bcombat_fnc_hop_check.
		_hop set ["nextCheck", 0];
	};
	if (_phase == "turn" && { (_hop get "animAt") >= 0 } && { _speed >= 0.5 }) then { _phase = "run"; };
	_hop set ["takeover", _phase];
	if (_phase == "run") exitWith {};

	private _dir = _hop getOrDefault ["turnDir", getDir _unit];
	private _diff = (((_unit getDir _dest) - _dir + 540) mod 360) - 180;
	private _elapsed = (_now - (_hop get "turnAt")) min diag_deltaTime min 0.05;
	private _step = if (_phase == "turn") then { (300 * _elapsed) min 12 } else {
		bcombat_hop_turn_rate * ([_elapsed, _hop get "stepTime"] select ((_hop get "stepAt") >= 0))
	};
	_dir = _dir + ((_diff min _step) max -_step);
	_hop set ["turnDir", (_dir + 360) mod 360];
	_hop set ["turnAt", _now];
	_unit setVectorDir [sin _dir, cos _dir, 0];
	if (_phase == "turn" && { (_hop get "animAt") < 0 } && { abs _diff <= 75 }) then {
		[_unit, _hop, _dist, _now] call bcombat_fnc_hop_play;
	};
};

// Judge drift by the projected miss in metres. The angle to the spot grows even on a parallel
// track a few centimetres away, where chasing it would twist the body just before braking.
//
// The engine moves a soldier on only 5 to 10 times a second and draws him in between. setDir drops the frames in
// between, so a turning runner looks like 10 frames a second on any machine. setVectorDir keeps them. Turned right
// after each of his own steps, by all he can turn in one, he is drawn turning as evenly as he runs (VR probe).
// "stepTime" is the length of the step he has just made, 0 on a frame without one (bcombat_fnc_hop_tick).
bcombat_fnc_hop_steer = {
	params ["_unit", "_hop", "_dest", "_dist", "_last", "_now"];

	if ((_hop getOrDefault ["takeover", "run"]) != "run") exitWith { [_unit, _hop, _dest, _dist, _now] call bcombat_fnc_hop_steer_stop; };
	private _starting = (_hop get "animAt") < 0;
	if (!_starting && { _dist <= ([1.0, 1.2] select _last) }) exitWith {};
	// The outgoing idle or sprint can turn the body back between frames even while
	// velocity follows the requested heading. Steer from that heading through the blend.
	private _actual = getDir _unit;
	private _dir = _hop getOrDefault ["turnDir", _actual];
	private _correct = abs (((_actual - _dir + 540) mod 360) - 180) > 0.05;
	private _bearing = (_unit getDir _dest) - (_hop get "moveOff");
	private _diff = ((_bearing - _dir + 540) mod 360) - 180;
	private _miss = _dist * sin (abs _diff min 90);
	private _ready = _miss <= ([0.14, 0.04] select _starting);
	if (!_ready) then {
		private _moving = (_hop get "runAt") >= 0 || { vectorMagnitude velocity _unit >= bcombat_hop_moving_speed };
		// Before the run and until its first step, turn on every frame. Never spend a long straight leg's elapsed
		// time on a single turn, even on a slow frame.
		private _step = if (_moving && { (_hop get "stepAt") >= 0 }) then { bcombat_hop_turn_rate * (_hop get "stepTime") } else {
			(([300, bcombat_hop_turn_rate] select _moving) * ((_now - (_hop get "turnAt")) min diag_deltaTime min 0.05)) min 12
		};
		_ready = _moving || { abs _diff <= _step };
		if (_step > 0) then {
			_dir = _dir + ((_diff min _step) max -_step);
			_correct = true;
			if ("turnDir" in _hop) then { _hop set ["turnDir", (_dir + 360) mod 360]; };
			_hop set ["turnAt", _now];
		};
	};
	// Leave the old heading in place. Wake the normal watch on this
	// frame so a superseding order still takes precedence over a block.
	if (_correct && { !_starting && bcombat_dev_body && bcombat_hop_stride_check } && {
		!([_unit, velocity _unit, _dir + (_hop get "moveOff"), (_hop get "path") select (_hop get "leg"),
			_hop get "slide", _hop get "boxes"] call bcombat_fnc_hop_turn_clear)
	}) exitWith {
		_hop set ["turnBlocked", true];
		_hop set ["nextCheck", _now];
	};
	// Restore an intervening engine turn even on a tick with zero elapsed time.
	if (_correct) then { _unit setVectorDir [sin _dir, cos _dir, 0]; };
	if (_starting && _ready) then {
		[_unit, _hop, _dist, _now] call bcombat_fnc_hop_play;
	};
};

// Starts a hop from a plan bcombat_fnc_hop_probe passed. A plan older than half a second, or one the soldier has
// moved away from, is probed again first (before entering unscheduled execution, so corner searches cannot stall a
// frame). Returns the hop record: the caller polls its "result", "" while the hop runs. A hop that could not start
// comes back with the reason already in "result".
// _arrive, [code, args], is the caller's own arrival test, run as ([unit] + args) call code with each throttled
// check: true ends the hop as "arrived" before the spot (a cover move stops once in cover, as its doMove would).
// _ownMoveDest, when given (snap from a running doMove), lets that move finish planning without looking like a new order.
// _onEnd, [code, args], runs unscheduled after braking, just before hop_end restores MOVE.
// _onStart, [code, args], lets a first leg validate and claim movement unscheduled just before the first stride.
// A plan with "takeover" is checked again from where the running soldier is in the frame of the start, ground of the stop
// included. That takes milliseconds, so a machine does it for one soldier a frame: the next one gets "next frame", which
// a scheduled caller never sees.
bcombat_fnc_hop_start = {
	params [
		["_unit", objNull, [objNull]],
		["_plan", createHashMap, [createHashMap]],
		["_arrive", [], [[]]],
		["_ownMoveDest", [], [[]]],
		["_onEnd", [], [[]]],
		["_onStart", [], [[]]]
	];

	private _taken = "takeover" in _plan;
	// He runs upright by his own choice, so he may choose again if the plan is made anew.
	private _upright = !_taken && { "kneel" in _plan };
	if (
		(_plan getOrDefault ["why", "no plan"]) == ""
		&& { !isNull _unit }
		&& {
			private _age = time - (_plan get "at");
			// He is on the move. Only once he stands of himself does he need another plan.
			if (_taken) exitWith { _age > 0.5 || { vectorMagnitude velocity _unit < bcombat_hop_moving_speed } };
			// On his way down by now, the upright run would have to raise him again.
			if (canSuspend && { _upright } && { !([_unit] call bcombat_fnc_hop_upright_wanted) }) exitWith { true };
			private _moved = (getPosASL _unit) distance2D (_plan get "from");
			_age > 0.5 || { _moved > ([0.3, 0.65] select (_age <= 0.25)) }
		}
	) then {
		// If even the refreshed first leg aged across the scheduler handoff, let the task try native travel.
		if (!canSuspend && { _onStart isNotEqualTo [] }) exitWith { _plan = createHashMapFromArray [["why", "stale plan"]]; };
		private _old = _plan;
		_plan = [
			_unit, ASLToAGL (_plan get "dest"), [_plan get "gait", ""] select _upright, _plan get "maxDist", _plan get "corner",
			_plan get "launch", _plan get "request", _taken || _upright
		] call bcombat_fnc_hop_probe;
		{ if (_x in _old) then { _plan set [_x, _old get _x]; }; } forEach ["ordered", "screen"];
	};
	private _why = _plan getOrDefault ["why", "no plan"];
	if (_why != "") exitWith { createHashMapFromArray [["result", _why]] };
	if (canSuspend) exitWith {
		private _args = [_unit, _plan, _arrive, _ownMoveDest, _onEnd, _onStart];
		private _started = [bcombat_fnc_hop_start, _args] call CBA_fnc_directCall;
		if ((_started get "result") != "next frame") exitWith { _started };
		sleep 0.001;
		_args call bcombat_fnc_hop_start
	};

	([_unit] call bcombat_fnc_hop_eligibility) params ["_reason", ["_missionStance", ""], ["_weapon", ""]];
	if (_reason != "") exitWith { createHashMapFromArray [["result", _reason]] };
	if (_weapon != (_plan get "weapon")) exitWith { createHashMapFromArray [["result", "weapon"]] };
	if !(_missionStance in ["AUTO", toUpper (_plan get "stance")]) exitWith { createHashMapFromArray [["result", "mission stance"]] };
	private _speedCap = [_unit] call bcombat_fnc_mission_speed;
	if (_speedCap >= 0 && { _speedCap < (_plan get "speed") }) exitWith { createHashMapFromArray [["result", "speed cap"]] };
	private _path = _plan get "path";
	private _moveOff = _plan get "moveOff";
	_taken = "takeover" in _plan;
	private _ground = [];
	private _whyNot = if (_taken) then {
		if !([_unit, _path select 0] call bcombat_fnc_hop_takeover_wanted) exitWith { "no room to blend" };
		if (bcombat_hop_takeover_frame == diag_frameNo) exitWith { "next frame" };
		bcombat_hop_takeover_frame = diag_frameNo;
		([_unit, _path select 0, (_plan get "stance") == "Up", _plan get "boxes"] call bcombat_fnc_hop_stop_ground) params ["_stop", "_legs"];
		_ground = _legs;
		_stop
	} else {
		["no room to blend", ""] select ([_unit, _path select 0, _moveOff] call bcombat_fnc_hop_can_join)
	};
	if (_whyNot != "") exitWith { createHashMapFromArray [["result", _whyNot]] };
	if (bcombat_dev_body && { bcombat_hop_house_ends || bcombat_hop_stride_check } && {
		!([_unit, _plan get "dest", _plan get "boxes", velocity _unit] call bcombat_fnc_hop_stride_clear)
	}) exitWith { createHashMapFromArray [["result", "obstacle"]] };
	// The task may have waited since the answer, including on a retry.
	// Refuse before the launch callback can take the movement order.
	private _bends = if ("route" in _plan && { "request" in _plan }) then { (_plan get "request") getOrDefault ["bends", []] } else { [] };
	if (_bends isNotEqualTo [] && { !([_unit, _bends] call bcombat_fnc_route_bends_free) }) exitWith {
		createHashMapFromArray [["result", "outside waypoint"]]
	};
	if (_onStart isNotEqualTo [] && { !((_onStart select 1) call (_onStart select 0)) }) exitWith {
		createHashMapFromArray [["result", "launch veto"]]
	};
	// MOVE off is what frees the soldier from the planner. PATH stays on: the run needs no more (VR probe), and a
	// mission that locks him with it, as garrison scripts do, stops the hop. TARGET and AUTOTARGET off keep standalone hops
	// from fighting engine target turns mid-run (already off for task_move_to_cover, so save_ai_state won't duplicate).
	// Speed 20 is above every gait, so it slows nobody. It marks the speed as bCombat's: contact cover accepts 20 during
	// a hop, and the restore leaves the speed alone if a mission has set another one meanwhile.
	[_unit, "bcombat_hop_ai_state", ["MOVE", "TARGET", "AUTOTARGET"], _speedCap < 0, 20] call bcombat_fnc_save_ai_state;
	if (_speedCap < 0) then { _unit forceSpeed 20; };
	_unit setUnitPosWeak (_plan get "stance");
	_unit setVariable ["bcombat_stance", _plan get "stance"];
	// The plan may have been made anew since the task chose it, and the cover's clean-up releases the stance on record.
	if ([_unit] call bcombat_fnc_cover_moving) then { [_unit, _plan get "stance"] call bcombat_fnc_cover_note_hop; };

	private _now = time;
	private _dist = _plan get "dist";
	private _legMoves = _plan get "legMoves";
	private _leg0Move = _legMoves select 0;
	private _leg0Dist = _unit distance2D (_path select 0);
	private _hop = createHashMapFromArray [
		["unit", _unit],
		["dest", _plan get "dest"],
		// The legs' end points, the corner point first on a corner hop; "leg" indexes the one being run.
		["path", _path],
		["legMoves", _legMoves],
		["switchDist", _plan getOrDefault ["switchDist", bcombat_hop_corner_switch]],
		["boxes", _plan getOrDefault ["boxes", []]],
		["leg", 0],
		["dist", _dist],
		["move", _leg0Move],
		["moveL", toLowerANSI _leg0Move],
		["moveOff", _moveOff],
		["stop", _plan get "stop"],
		["weapon", _plan get "weapon"],
		["stance", _plan get "stance"],
		["speed", _plan get "speed"],
		["slide", _plan get "slide"],
		["start", _now],
		["startFrame", diag_frameNo],
		// When the handler last ran.
		["tickAt", _now],
		["deadline", _now + bcombat_hop_start_time + 1.5 * _dist / (_plan get "speed") + 0.5],
		["animAt", -1],
		["runAt", -1],
		["progDist", _leg0Dist],
		["progT", _now],
		["minDist", _leg0Dist],
		["turnDir", getDir _unit],
		["turnAt", _now - diag_deltaTime],
		["clock", getUnitMovesInfo _unit],
		["stepAt", -1],
		["stepTime", 0],
		["nextCheck", 0],
		["lastPlay", -1],
		// What the soldier was doing, so that a new order given during the hop shows.
		["preCmd", currentCommand _unit],
		["preDest", (expectedDestination _unit) param [0, []]],
		["ownMoveDest", _ownMoveDest],
		["arrive", _arrive],
		["onEnd", _onEnd],
		["onEndRan", false],
		["braking", ""],
		["brakeAt", -1],
		["braked", false],
		["result", ""],
		["eh", -1],
		["pfh", -1]
	];
	if ("route" in _plan) then {
		if (_bends isNotEqualTo []) then { _hop set ["bends", _bends]; };
		{ _hop set _x; } forEach [["route", _plan get "route"], ["left", _dist], ["progDist", _dist], ["minDist", _dist], ["aimAt", _now + bcombat_hop_aim_interval]];
		[_unit, _hop] call bcombat_fnc_route_aim;
	};
	// "takeover" says how far he has come: "stop" until the first call of the steering, "slide", "turn", "run".
	if (_taken) then {
		{ _hop set _x; } forEach [["takeover", "stop"], ["haltAt", -1], ["turned", false], ["ground", _ground]];
	};
	if ("kneel" in _plan) then { _hop set ["kneel", true]; };
	if ("screen" in _plan) then { _hop set ["screen", _plan get "screen"]; };
	// He got a doMove of his own as the run began: the spot, and whether his plan has been seen on it.
	private _ordered = _plan getOrDefault ["ordered", []];
	if (_ordered isNotEqualTo []) then { _hop set ["ordered", [_ordered, false]]; };
	if (_taken || { "kneel" in _plan }) then { _hop set ["gaitStop", [_plan get "stop", _plan get "slide"]]; };
	_unit setVariable ["bcombat_hop", _hop];
	// Chain the run cycle only when the run animation itself completes (not intermediate idle/stance transitions,
	// which would otherwise stack redundant playMove entries in the queue). Never chain a brand-new stride right at
	// the finish line (on low-FPS servers, that extra stride causes ~1 m overshoot past the spot); brake instead.
	_hop set ["eh", _unit addEventHandler ["AnimDone", {
		params ["_u", ["_anim", ""]];
		private _h = _u getVariable "bcombat_hop";
		if (
			!isNil "_h" && { local _u }
			&& { (_h get "animAt") >= 0 }
			&& { (_h get "braking") == "" }
			&& { !([_u] call bcombat_fnc_body_claimed) }
			&& { toLowerANSI _anim == (_h get "moveL") }
		) then {
			private _p = _h get "path";
			private _d = _u distance2D (_p select -1);
			if ((_h get "leg") == (count _p) - 1 && { _d <= (_h get "slide") + 0.45 } && { !([_u, _h, _d, _h getOrDefault ["stride", 0]] call bcombat_fnc_hop_run_on) }) then {
				[_u, _h, "arrived"] call bcombat_fnc_hop_end;
			} else {
				_h set ["lastPlay", time];
				_u playMove (_h get "move");
			};
		};
	}]];
	// Give the first stride in the frame that disables MOVE. A frame without an animation request
	// can insert a standing stop and a crouch transition into an otherwise continuous sprint.
	if ("route" in _hop) then {
		[_unit, _hop, _hop get "aim", (_unit distance2D (_hop get "aim")) max 1.5, false, _now] call bcombat_fnc_hop_steer;
	} else {
		[_unit, _hop, _path select 0, _leg0Dist, count _path == 1, _now] call bcombat_fnc_hop_steer;
	};
	// Per frame and unscheduled: arrival and steering must not wait on a busy script scheduler, where the
	// prototype's 0.04 s loop overran the spot and lagged its look-ahead.
	_hop set ["pfh", [bcombat_fnc_hop_tick, 0, _hop] call CBA_fnc_addPerFrameHandler];
	_unit setVariable ["bcombat_debug_last_move", ["direct hop", _now]];
	[{ format ["bcombat_fnc_hop_start() - unit=%1 dist=%2 gait=%3 legs=%4", _hop get "unit", (_hop get "dist") toFixed 1, _hop get "stance", count (_hop get "path")] }, 30] call bcombat_fnc_debug;
	_hop
};

// True when a running hop has lost its handler: the handler has left no stamp for a second, or it should have ended the hop
// by now and has not. A live one cannot be a second late. CBA calls it in every frame, whatever becomes of the soldier, and
// it stamps before anything else. A long frame adds 0.1 s to this clock at most, a pause nothing.
// The second test is for a handler that runs and gets nowhere. By the deadline it begins to brake at the latest, and the
// longest settle comes after that.
bcombat_fnc_hop_silent = {
	params ["_hop"];
	(_hop get "result") == "" && {
		time - (_hop get "tickAt") > bcombat_hop_silent_margin
			|| { time >= (_hop get "deadline") + ([bcombat_hop_brake_max, bcombat_hop_kneel_max] select ("kneels" in _hop)) + bcombat_hop_silent_margin }
	}
};

bcombat_fnc_hop_tick = {
	params ["_hop", "_handle"];

	_hop set ["tickAt", time];
	private _unit = _hop get "unit";
	if ((_hop get "result") != "") exitWith { [_handle] call CBA_fnc_removePerFrameHandler; };
	if (isNull _unit || { !local _unit }) exitWith { [_unit, _hop, "remote", false, true] call bcombat_fnc_hop_end; };
	if (!alive _unit) exitWith { [_unit, _hop, "dead", false, true] call bcombat_fnc_hop_end; };
	// Not left to the throttled check: a framework plays its pose once, and the next stride or brake would replace it.
	if ([_unit] call bcombat_fnc_body_claimed) exitWith { [_unit, _hop, "not eligible", false, true] call bcombat_fnc_hop_end; };

	private _now = time;
	// Braking settle phase: MOVE stays off briefly while the stop animation decelerates over an unreplaced
	// MOVE/LEADER PLANNED path so Arma's path-follower never teleports the soldier back onto the stale spline.
	private _braking = _hop get "braking";
	if (_braking != "") exitWith {
		private _elapsed = _now - (_hop get "brakeAt");
		// Under an ATTACK Arma keeps its own path. Given MOVE back while he still goes down on one knee, one soldier in four
		// was set back 4 to 5 m onto it (VR probe). So he keeps still until he kneels.
		private _kneels = "kneels" in _hop
			&& { [_unit] call bcombat_fnc_in_engine_attack }
			&& { toLowerANSI (animationState _unit) find "amovpknl" != 0 };
		if (
			!([_unit] call bcombat_fnc_is_ai_unit)
			|| { !isNull objectParent _unit }
			|| { _elapsed >= ([bcombat_hop_brake_max, bcombat_hop_kneel_max] select _kneels) }
			|| { !_kneels && { _elapsed >= bcombat_hop_brake_min } && { vectorMagnitude (velocity _unit) < 0.25 } }
		) then {
			[_unit, _hop, _braking, false, true] call bcombat_fnc_hop_end;
		};
	};

	// His animation clock advances with each of his own steps.
	private _clock = getUnitMovesInfo _unit;
	private _stepAt = _hop get "stepAt";
	private _stepped = _clock isNotEqualTo (_hop get "clock") || { _stepAt >= 0 && { _now - _stepAt > 0.25 } };
	_hop set ["stepTime", if (!_stepped) then { 0 } else { if (_stepAt < 0) then { 0.1 } else { (_now - _stepAt) min 0.2 } }];
	if (_stepped) then {
		_hop set ["clock", _clock];
		_hop set ["stepAt", _now];
	};

	// Along a route the point to run to moves on ahead of him, and the legs with it. He turns towards it right after a
	// step, so it has to be the one for where that step has brought him.
	private _follow = "route" in _hop;
	if (_follow && { _stepped || { _now >= (_hop get "aimAt") } }) then {
		_hop set ["aimAt", _now + bcombat_hop_aim_interval];
		[_unit, _hop] call bcombat_fnc_route_aim;
	};
	private _path = _hop get "path";
	private _leg = _hop get "leg";
	private _dest = _path select _leg;
	private _dist = _unit distance2D _dest;
	if (_follow && { _leg < (count _path) - 1 }) then { _dist = _hop get "left"; };
	// A corner point: switch onto the next leg before the vertex without braking, or once passed close by.
	if (!_follow && { _leg < (count _path) - 1 && { _dist <= (_hop get "switchDist") || { _dist < 1.2 && { _dist > (_hop get "minDist") + 0.1 } } } }) then {
		_leg = _leg + 1;
		_hop set ["leg", _leg];
		_dest = _path select _leg;
		_dist = _unit distance2D _dest;
		_hop set ["minDist", _dist];
		_hop set ["progDist", _dist];
		_hop set ["progT", _now];
		private _prevMove = _hop get "move";
		private _nextMove = (_hop get "legMoves") select _leg;
		_hop set ["move", _nextMove];
		_hop set ["moveL", toLowerANSI _nextMove];
		if (_nextMove != _prevMove && { (_hop get "animAt") >= 0 }) then {
			[_unit, _hop, _dist, _now] call bcombat_fnc_hop_play;
			_hop set ["blendUntil", _now + 0.25];
		};
	};
	private _last = _leg == (count _path) - 1;
	// While a man who was taken over comes round, the spot may get farther away and the way ahead is not the line he faces.
	if !(_hop getOrDefault ["turned", true]) then {
		private _off = abs ((((_unit getDir _dest) - getDir _unit + 540) mod 360) - 180);
		if (_hop get "takeover" == "slide" || { _off > 15 }) then {
			{ _hop set _x; } forEach [["aim", _dest], ["minDist", _dist], ["progDist", _dist], ["progT", _now]];
		} else {
			_hop deleteAt "aim";
			_hop set ["turned", true];
		};
	};
	// Stop out of the stride he is in: the crouched stop asked of an upright runner carries him 2.1 m on, the upright one
	// 0.85 m, from a sprint 1.09 m.
	if ("gaitStop" in _hop) then {
		private _state = toLowerANSI (animationState _unit);
		private _stop = _hop get "gaitStop";
		if (_state find "amovperc" == 0 && { _state find "wrfl" >= 0 }) then {
			_stop = ["AmovPercMstpSrasWrflDnon", [0.85, 1.09] select (_state find "meva" >= 0)];
		};
		_hop set ["stop", _stop select 0];
		_hop set ["slide", _stop select 1];
	};
	private _minDist = _hop get "minDist";
	if (_dist < _minDist) then { _hop set ["minDist", _dist]; };

	// Aim the stop animation at the spot. Distant AI can advance a whole simulation step (~0.2 s)
	// between samples even at high frame rates. Start braking about two thirds of that step earlier.
	if (_last && { (_hop getOrDefault ["takeover", "run"]) != "slide" } && {
		private _step = ((_minDist - _dist) min ((_hop get "speed") * 0.2)) max 0;
		if (_step > 0) then { _hop set ["stride", _step]; };
		(_dist <= (_hop get "slide") + 0.65 * _step && { !([_unit, _hop, _dist, _step] call bcombat_fnc_hop_run_on) }) || { _dist < 1.2 && { _dist > _minDist + 0.1 } }
	}) exitWith {
		[_unit, _hop, "arrived"] call bcombat_fnc_hop_end;
	};

	// On a diagonal-to-forward blend the last diagonal step still carries the body towards
	// the corner. Steering it at the exit turns twice and aims the look-ahead into the wall.
	// Keep looking along that step until the forward run takes over (at most one slow AI tick).
	private _blending = _leg > 0 && { (_hop get "moveOff") != 0 };
	if (_blending && { _now >= (_hop getOrDefault ["blendUntil", -1]) || { animationState _unit == (_hop get "moveL") } }) then {
		_hop set ["moveOff", 0];
		_blending = false;
	};
	if (_follow) then {
		if (!_last || { _dist > 1.2 }) then {
			private _aim = _hop get "aim";
			[_unit, _hop, _aim, (_unit distance2D _aim) max 1.5, false, _now] call bcombat_fnc_hop_steer;
		};
	};
	if (!_blending && { !_follow }) then {
		[_unit, _hop, _dest, _dist, _last, _now] call bcombat_fnc_hop_steer;
	};

	if (_now < (_hop get "nextCheck")) exitWith {};
	_hop set ["nextCheck", _now + bcombat_hop_check_interval];
	private _why = [_unit, _hop, _dist, _dest, _last] call bcombat_fnc_hop_check;
	if (_why != "") then { [_unit, _hop, _why] call bcombat_fnc_hop_end; };
};

// The throttled checks of a running hop. Returns "" to go on, else why it must end.
bcombat_fnc_hop_check = {
	params ["_unit", "_hop", "_dist", "_target", "_last"];

	private _now = time;
	if !([_unit] call bcombat_fnc_is_ai_unit) exitWith { "not eligible" };
	if (!isNull objectParent _unit) exitWith { "vehicle" };
	// A hit to the legs mid-run hands the limp back to the engine instead of running on at full speed.
	if ([_unit] call bcombat_fnc_hop_wounded) exitWith { "wounded" };
	if (currentWeapon _unit != (_hop get "weapon")) exitWith { "weapon" };
	if !(_unit checkAIFeature "PATH") exitWith { "cannot reposition" };
	// The run of a man who was taken over is free from where he was expected to stand. Here he stands.
	if ((_hop getOrDefault ["takeover", ""]) == "turn" && { !("stands" in _hop) } && {
		_hop set ["stands", getPosASL _unit];
		([_unit, getPosASL _unit, _hop get "dest", (_hop get "stance") == "Up", _hop get "boxes", _hop get "ground"] call bcombat_fnc_hop_run_ground) != ""
	}) exitWith { "blocked" };

	if ([_unit, _hop] call bcombat_fnc_hop_order_replaced) exitWith { "order" };
	if ("bends" in _hop && { !([_unit, _hop get "bends", _hop get "leg"] call bcombat_fnc_route_bends_free) }) exitWith { "outside waypoint" };
	// After the question for an order: one that came in the same moment is kept only by a run that ends for it.
	if (isForcedWalk _unit) exitWith { "forced walk" };
	if (_now >= (_hop get "deadline")) exitWith { "timeout" };
	if (bcombat_dev_body && {
		if (bcombat_hop_stride_check) exitWith { _hop getOrDefault ["turnBlocked", false] };
		bcombat_hop_house_ends && {
			!([_unit, _hop get "dest", _hop get "boxes", velocity _unit] call bcombat_fnc_hop_stride_clear)
		}
	}) exitWith { "blocked" };
	private _arrive = _hop get "arrive";
	if (_last && { _arrive isNotEqualTo [] } && { (_hop get "animAt") >= 0 } && {
		_arrive params ["_arriveCode", ["_arriveArgs", []]];
		(([_unit] + _arriveArgs) call _arriveCode) isEqualTo true
	}) exitWith { "arrived" };

	private _state = toLowerANSI (animationState _unit);
	private _animAt = _hop get "animAt";
	// Once the requested stride owns the body, steer from the actual heading.
	if (_animAt >= 0 && { "turnDir" in _hop } && { _state == (_hop get "moveL") }) then { _hop deleteAt "turnDir"; };
	// Latch runAt only once actually in a run state, not on pre-hop sprint/dive velocity while transitioning from prone.
	if ((_hop get "runAt") < 0 && { _animAt >= 0 } && { _state find "mrun" >= 0 }) then {
		_hop set ["runAt", _now];
		_hop set ["progDist", _dist];
		_hop set ["progT", _now];
	};
	private _runAt = _hop get "runAt";
	// An animation the body cannot take (an action, a modded skeleton) would otherwise hold him here, MOVE off.
	if (_runAt < 0 && { _now - (_hop get "start") >= bcombat_hop_start_time }) exitWith { "no start" };
	// Track progress toward the current target (not any-direction movement, which sideways wall-sliding would reset).
	if (_runAt >= 0) then {
		if (_dist <= (_hop get "progDist") - 0.35) then {
			_hop set ["progDist", _dist];
			_hop set ["progT", _now];
		};
	};
	// Getting up from prone, which a stride asked for on the way down waits for, is no stall.
	private _stall = [bcombat_hop_stall_time, bcombat_hop_start_time] select (_state find "ppne" >= 0);
	// A soldier the engine held can take a moment longer to get into his stride.
	if ("route" in _hop && { (_hop get "progDist") >= (_hop get "dist") - 0.35 }) then { _stall = _stall max 2; };
	if (_runAt >= 0 && { _now - (_hop get "progT") >= _stall }) exitWith { "stalled" };
	if (_dist > (_hop get "minDist") + 1.0) exitWith { "overshoot" };

	// The run queue ran dry (a missed AnimDone): re-issue from a settled stop (never a transition), or at most
	// once every 1.5 s if still waiting to leave an idle animation before the run has started.
	private _isIdle = (_state select [0, 4]) == "aidl";
	if (
		_animAt >= 0
		&& {
			(_state find "mstp" >= 0 && { _state find "_" < 0 } && { _now - (_hop get "lastPlay") >= 0.5 })
			|| { _runAt < 0 && { _isIdle } && { _now - (_hop get "lastPlay") >= 1.5 } }
		}
	) then {
		_hop set ["lastPlay", _now];
		_unit playMove (_hop get "move");
	};

	// The path ahead along the soldier's actual heading (where root motion carries him, including mid-corner arcs):
	// catches squadmates/vehicles entering the path and lateral drift into ray-transparent walls without tripping
	// on the corner wall the instant leg 1 switches.
	if (_animAt < 0) exitWith { "" };
	private _ahead = (_hop get "slide") + 1.0;
	// A stop asked for shortly before his next step takes hold one step later. A man who was taken over or runs upright by
	// his own choice is watched over that length: 0.82 m crouched and 1.42 m upright.
	if ("gaitStop" in _hop) then { _ahead = [1.8, 2.4] select (_state find "amovperc" == 0); };
	private _look = ([_dist, _dist - 0.15] select _last) min _ahead;
	// Coming round a corner on a route he faces the wall for a moment: look only as far as he can still go that way.
	if ("aim" in _hop && { abs ((((_unit getDir (_hop get "aim")) - getDir _unit + 540) mod 360) - 180) > 15 }) then { _look = _look min 0.9; };
	if (_look <= 0.35) exitWith { "" };
	private _from = getPosASL _unit;
	private _dir = ((getDir _unit) + (_hop getOrDefault ["moveOff", 0]) + 360) mod 360;
	private _fwd = [sin _dir, cos _dir, 0];
	private _right = [cos _dir, -(sin _dir), 0];
	_ahead = _from vectorAdd (_fwd vectorMultiply _look);
	private _curTZ = getTerrainHeightASL _from;
	private _aheadTZ = getTerrainHeightASL _ahead;
	if (surfaceIsWater _ahead || { abs (_aheadTZ - _curTZ) > 0.45 * (_look max 1) }) exitWith { "terrain" };
	if ([_unit, _from, _ahead] call bcombat_fnc_hop_man_in_lane) exitWith { "blocked" };
	// Reuse the probe's collected Geometry boxes (zero extra spatial query) with body half-width (0.25 m).
	if !([_unit, _from, _ahead, 0.25, _hop get "boxes", true, "route" in _hop] call bcombat_fnc_hop_boxes_clear) exitWith { "blocked" };
	private _blocked = false;
	{
		private _s = _from vectorAdd (_right vectorMultiply _x);
		private _e = _ahead vectorAdd (_right vectorMultiply _x);
		{
			if ([[_s select 0, _s select 1, _curTZ + _x], [_e select 0, _e select 1, _aheadTZ + _x], _unit, !("route" in _hop)] call bcombat_fnc_hop_ray_blocked) exitWith { _blocked = true; };
		} forEach [0.35, 1.0];
		if (_blocked) exitWith {};
	} forEach [0, -0.25, 0.25];
	["", "blocked"] select _blocked
};

// True when a stop animation may be played on _unit: an AI on foot still in its body. Not for a player (Zeus
// remote control included), the incapacitated (the medical animation owns the body), a soldier a mission has made
// captive or locked in an animation, or one in a vehicle.
// _ownStride is for bcombat_fnc_hop_let_go alone, which knows that no pose has replaced bCombat's stride.
bcombat_fnc_hop_may_brake = {
	params ["_unit", ["_ownStride", false]];
	local _unit
		&& { alive _unit }
		&& { !isPlayer _unit }
		&& { isNull (remoteControlled _unit) }
		&& { isNull objectParent _unit }
		&& { lifeState _unit in ["HEALTHY", "INJURED"] }
		&& { _ownStride || { !([_unit] call bcombat_fnc_body_claimed) } }
};

// A soldier claimed in mid-run is left alone at first, because a stop animation would replace the pose a mission gives
// him. Without a pose his run cycle would go on by itself, 18 m for a captive and without end under an animation lock.
// So half a second later end it, but only if nothing else has started on his body.
// Arma takes up an animation order at the soldier's next update, up to 0.2 s later, and names it then in AnimChanged.
// Until then nothing shows it, and any stop erases it (VR probes). So a pose sent 0.3 to 0.5 s after the claim can still
// be lost. Frameworks send theirs together with the claim. switchMove raises no AnimChanged, but shows at once.
// Also when he has been attached to something or taken by a remote-control module meanwhile. Nothing would end the stride
// after his release, and a brake that waited for the release would replace a pose given to him then (VR probes).
bcombat_fnc_hop_let_go = {
	params ["_unit", "_hop"];

	private _left = [_hop get "moveL", false];
	_unit setVariable ["bcombat_hop_left", _left];
	private _eh = _unit addEventHandler ["AnimChanged", {
		params ["_unit", ["_anim", ""]];
		private _left = _unit getVariable ["bcombat_hop_left", []];
		if (_left isNotEqualTo [] && { toLowerANSI _anim != (_left select 0) }) then { _left set [1, true]; };
	}];
	[{
		params ["_unit", "_hop", "_left", "_eh"];
		if (isNull _unit) exitWith {};
		_unit removeEventHandler ["AnimChanged", _eh];
		if ((_unit getVariable ["bcombat_hop_left", []]) isEqualRef _left) then { _unit setVariable ["bcombat_hop_left", nil]; };
		_left params ["_stride", "_posed"];
		if (
			!_posed
			&& { !([_unit] call bcombat_fnc_hop_active) }
			&& { toLowerANSI (animationState _unit) == _stride }
			&& { [_unit, true] call bcombat_fnc_hop_may_brake }
		) then {
			_unit playMoveNow (_hop get "stop");
		};
	}, [_unit, _hop, _left, _eh], 0.5] call CBA_fnc_waitAndExecute;
};

// Ends _hop once: removes AnimDone, plays the brake animation if the hop started animating, holds MOVE off
// briefly while a running hop decelerates so Arma's path-follower cannot snap the soldier back onto a stale
// pre-hop MOVE or ATTACK spline (VR probes, December 2026: 1.8-6.5 m teleports without settle, including under
// ATTACK where doStop does not replace the active spline), then runs the caller's synchronous _onEnd handoff
// right BEFORE restoring MOVE. _immediate bypasses braking settle (preemption, locality loss, ineligibility,
// or once settling finishes).
bcombat_fnc_hop_end = {
	params ["_unit", "_hop", "_result", ["_brake", true], ["_immediate", false]];

	if ((_hop get "result") != "") exitWith {};
	if (!isNull _unit && { isNil { _hop get "endPos" } }) then {
		_hop set ["endPos", getPosASL _unit];
	};
	private _ehId = _hop get "eh";
	if (_ehId >= 0 && { !isNull _unit }) then {
		_unit removeEventHandler ["AnimDone", _ehId];
		_hop set ["eh", -1];
	};
	if (
		_brake
		&& { (_hop get "animAt") >= 0 }
		&& { !(_hop get "braked") }
		&& { [_unit] call bcombat_fnc_hop_may_brake }
	) then {
		_hop set ["braked", true];
		_unit playMoveNow (_hop get "stop");
	};

	if (!isNull _unit && { local _unit } && { alive _unit } && { (_hop get "animAt") >= 0 } && { !(_hop get "braked") } && { [_unit] call bcombat_fnc_body_claimed }) then {
		[_unit, _hop] call bcombat_fnc_hop_let_go;
	};

	private _needsSettle = !_immediate
		&& { !isNull _unit }
		&& { local _unit }
		&& { alive _unit }
		&& { (_hop get "braked") }
		&& { (_hop get "runAt") >= 0 }
		&& { !(_result in ["remote", "dead", "not eligible", "cannot reposition", "cover ended", "wounded", "vehicle"]) };
	if (_needsSettle) exitWith {
		_hop set ["braking", _result];
		_hop set ["brakeAt", time];
		// He ran upright by his own choice and ends on one knee. The kneel follows the stop he was just given. A mission's
		// order to stay up shows only here when bCombat's own last stance was "Up" as well: a weak one does not replace it.
		if (_result == "arrived" && { "kneel" in _hop }) then {
			_unit setUnitPosWeak "Middle";
			if (toUpper unitPos _unit == "MIDDLE") then {
				_hop set ["stance", "Middle"];
				_unit setVariable ["bcombat_stance", "Middle"];
				_unit playMove "AmovPknlMstpSrasWrflDnon";
				_hop set ["kneels", true];
				if ([_unit] call bcombat_fnc_cover_moving) then { [_unit, "Middle"] call bcombat_fnc_cover_note_hop; };
			};
		};
	};

	// An order that came during the run outlasts whatever ends it now: his arrival, a grenade, a wound, a permission taken from
	// him. Otherwise the hand-back, or the task after it, would put its own doMove or doStop over that order.
	// One he already brakes for stands even if he is seized or boards meanwhile. Only his plan, seen on the spot again, takes
	// it back: it was away for a moment and no order, and the walk takes him on. An ATTACK that hides the plan does not.
	if (!isNull _unit && { local _unit } && { alive _unit }) then {
		private _known = "order" in [_result, _hop get "braking"];
		private _back = _known && { [_unit, _hop] call bcombat_fnc_hop_plan_back };
		if (_back) exitWith { if (_result == "order") then { _result = "plan back"; }; };
		if (_known || { !(_result in ["not eligible", "cover ended", "vehicle"]) && { [_unit, _hop] call bcombat_fnc_hop_order_replaced } }) then {
			_result = "order";
			// Let go of him here, not when the task wakes. Whatever interrupts it first, a grenade for one, would take the order's
			// STOP or MOVE for the cover's own, and replace it.
			if ([_unit] call bcombat_fnc_cover_moving) then {
				[_unit, "move"] call bcombat_fnc_owner_release;
				[_unit] call bcombat_fnc_cover_blacklist_release;
			};
		};
	};

	private _onEnd = _hop get "onEnd";
	if (
		!(_hop get "onEndRan")
		&& { _onEnd isNotEqualTo [] }
		&& { !isNull _unit }
		&& { local _unit }
		&& { alive _unit }
		&& { !(_result in ["remote", "dead", "not eligible", "cannot reposition", "cover ended", "vehicle"]) }
	) then {
		_hop set ["onEndRan", true];
		_onEnd params ["_onEndCode", ["_onEndArgs", []]];
		([_unit, _result] + _onEndArgs) call _onEndCode;
	};

	_hop set ["result", _result];
	_hop set ["braking", ""];
	_hop set ["endedAt", time];
	if (!isNull _unit) then { _unit setVariable ["bcombat_hop", nil]; };
	private _pfh = _hop get "pfh";
	if (_pfh >= 0) then {
		[_pfh] call CBA_fnc_removePerFrameHandler;
		_hop set ["pfh", -1];
	};
	// A machine that lost the soldier keeps the snapshot, as for every machine-local override (unit.sqf).
	[_unit, "bcombat_hop_ai_state"] call bcombat_fnc_restore_ai_state;
	[{ format ["bcombat_fnc_hop_end() - unit=%1 result=%2 dist=%3", _unit, _result, if (isNull _unit) then { -1 } else { _unit distance2D (_hop get "dest") }] }, 30] call bcombat_fnc_debug;
};

// Ends the soldier's running hop, if any, with _why as its result. Unscheduled, so it cannot interleave with a frame
// of the hop. Always finalizes immediately so preemption, cleanup, and locality loss never leave MOVE locked.
bcombat_fnc_hop_stop = {
	if (canSuspend) exitWith { [bcombat_fnc_hop_stop, _this] call CBA_fnc_directCall };
	params [["_unit", objNull, [objNull]], ["_why", "stopped", [""]], ["_brake", true, [true]]];

	private _hop = _unit getVariable "bcombat_hop";
	if (isNil "_hop") exitWith {};
	[_unit, _hop, _why, _brake, true] call bcombat_fnc_hop_end;
};
