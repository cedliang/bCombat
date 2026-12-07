// Direct hops (checkpoint roadmap C3): short straight moves driven by animation instead of the engine's movement
// planner. Under close fire the planner can hold a soldier in place whatever it is told (the Layer-2 hold, roadmap
// C3); an animation is not subject to it. An animation also sees nothing: it runs through walls, poles and
// squadmates (VR probes, December 2026). So a hop runs only over ground bcombat_fnc_hop_probe cleared, watches the
// path ahead while running, and brakes and hands back to the engine on anything unexpected.
//
// A hop is one straight leg, or two around a corner (a wall's end, a building's corner) when the straight line is
// blocked and a corner point clears both legs and the cut between them. The cover move (task_move_to_cover) uses hops
// three ways: the whole move when it is short and clear, a first leg out of the fire zone before a long doMove (the
// launch), and the last leg of a doMove that is held or under fire (the snap).
//
// Use: bcombat_fnc_hop_probe (a dry run, no side effects) -> bcombat_fnc_hop_start -> poll the record's "result"
// ("" while running) -> on anything but "arrived", the caller decides what the engine does next. A caller may pass
// its own arrival test to bcombat_fnc_hop_start; the hop then ends "arrived" as soon as that test holds (the cover
// task passes the test its doMove would end on), and otherwise on the spot.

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
// The run must begin within this many seconds of the start. Leaving an AI idle animation takes ~1.8-2.3 s (probe),
// stretching past 3 s under heavy server load.
bcombat_hop_start_time = 3.5;
// Once running, a hop that closes less than 0.35 m toward its current target in this many seconds has stalled.
bcombat_hop_stall_time = 1.2;
// Orders, eligibility, the path ahead and stalls are checked at this interval; arrival and steering every frame.
bcombat_hop_check_interval = 0.08;
// How long hop_end keeps MOVE/PATH off while braking over an unreplaced MOVE path so Arma's path-follower never
// snaps the soldier back onto the stale spline (VR probe, December 2026: 1.8-4.4 m teleport without settle).
bcombat_hop_brake_min = 0.35;
bcombat_hop_brake_max = 0.75;

// Gaits: [stance, [[rifle Df, stop, Dfl, Dfr], [pistol Df, stop, Dfl, Dfr]], run speed m/s, stop slide m, capsule heights].
// Speeds and slides measured in VR (December 2026): the stop animation carries the soldier this far past the brake.
// Dfl/Dfr run at +-45 deg at the same speed as Df and natively InterpolateTo Df at 60 fps without per-frame setDir.
bcombat_hop_gaits = createHashMapFromArray [
	["crouch", ["Middle", [
		["AmovPknlMrunSrasWrflDf", "AmovPknlMstpSrasWrflDnon", "AmovPknlMrunSrasWrflDfl", "AmovPknlMrunSrasWrflDfr"],
		["AmovPknlMrunSrasWpstDf", "AmovPknlMstpSrasWpstDnon", "AmovPknlMrunSrasWpstDfl", "AmovPknlMrunSrasWpstDfr"]
	], 2.9, 0.6, [0.3, 0.8, 1.3]]],
	["upright", ["Up", [
		["AmovPercMrunSrasWrflDf", "AmovPercMstpSrasWrflDnon", "AmovPercMrunSrasWrflDfl", "AmovPercMrunSrasWrflDfr"],
		["AmovPercMrunSrasWpstDf", "AmovPercMstpSrasWpstDnon", "AmovPercMrunSrasWpstDfl", "AmovPercMrunSrasWpstDfr"]
	], 3.9, 0.85, [0.3, 0.8, 1.3, 1.7]]]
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

// True when a man other than _unit stands in the lane from _fromASL to _toASL (and _halfWidth past its end), _halfWidth
// either side of the line. Rays are not enough: a man who has gone prone lies under them (C3-3 missed one in 4 of 10
// runs), and an animation runs straight through a man.
bcombat_fnc_hop_man_in_lane = {
	params ["_unit", "_fromASL", "_toASL", ["_halfWidth", 0.6]];

	private _len = _fromASL distance2D _toASL;
	if (_len < 0.01) exitWith { false };
	private _fwd = [((_toASL select 0) - (_fromASL select 0)) / _len, ((_toASL select 1) - (_fromASL select 1)) / _len, 0];
	private _mid = [((_fromASL select 0) + (_toASL select 0)) / 2, ((_fromASL select 1) + (_toASL select 1)) / 2];
	private _men = _mid nearEntities [["CAManBase"], _len / 2 + _halfWidth * 2];
	(_men findIf {
		if (_x == _unit || { !alive _x }) then { false } else {
			private _rel = (getPosASL _x) vectorDiff _fromASL;
			private _along = (_rel select 0) * (_fwd select 0) + (_rel select 1) * (_fwd select 1);
			private _lat = (_rel select 0) * (_fwd select 1) - (_rel select 1) * (_fwd select 0);
			_along > 0 && { _along < _len + _halfWidth } && { abs _lat < _halfWidth }
		}
	}) >= 0
};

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

// True when an object's Geometry footprint, widened by _halfWidth, lies across the segment at body height. Rays alone
// are not enough: across a concrete wall's long faces (Land_CncWall4_F) GEOM, FIRE and VIEW rays at 0.8 m all pass
// through except over a 0.5 m strip, while its ends stop them, and a corner hop ran through its end (E2 probe,
// December 2026). A footprint over-approximates (a building's whole box), which only refuses more hops. Men are
// checked from their positions (bcombat_fnc_hop_man_in_lane); thin things a box test misses, rays catch.
bcombat_fnc_hop_boxes_clear = {
	params ["_unit", "_fromASL", "_toASL", ["_halfWidth", 0.4], ["_boxes", []], ["_hasBoxes", false]];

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
			_hit
		};
	}) < 0
};

// True when a GEOM surface crosses the segment, cast both ways: a ray finds only faces turned towards it.
bcombat_fnc_hop_ray_blocked = {
	params ["_a", "_b", "_unit"];
	(lineIntersectsSurfaces [_a, _b, _unit, objNull, true, 1, "GEOM", "NONE"]) isNotEqualTo []
		|| { (lineIntersectsSurfaces [_b, _a, _unit, objNull, true, 1, "GEOM", "NONE"]) isNotEqualTo [] }
};

// True when no GEOM surface crosses a terrain-following capsule of rays across the shoulders (±0.3 m, 0.15 m spacing),
// at _heights above the ground, from _fromASL to _toASL. Legs longer than 4 m are split into terrain-hugging sub-segments
// so undulating ground (ditches, crests) never lets rays sail over low obstacles or dive underground.
bcombat_fnc_hop_capsule_clear = {
	params ["_unit", "_fromASL", "_toASL", "_heights", ["_boxes", []], ["_hasBoxes", false]];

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
				if ([[_ax, _ay, _az + _x], [_bx, _by, _bz + _x], _unit] call bcombat_fnc_hop_ray_blocked) exitWith { _blocked = true; };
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
	if (_final && { ((nearestObjects [ASLToAGL _toASL, ["CAManBase"], 0.8]) findIf { _x != _unit && { alive _x } }) >= 0 }) exitWith { "destination occupied" };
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
// point. Returns the point (ASL), or [] when none of the few tried clears. Bounded: at most 8 candidates get the full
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
		// Exact 45-deg bend offset so diagonal Dfl/Dfr -> Df corners run with zero mid-run setDir whenever clear.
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

// Dry run: may _unit hop to _destAGL now? Changes nothing. Returns a plan whose "why" is "" when the hop may start
// and names the obstacle otherwise. _gait "" picks one from the mission's stance order. _maxDist caps the hop's length
// (default bcombat_hop_max_dist); _corner false keeps it to one straight leg.
bcombat_fnc_hop_probe = {
	params [["_unit", objNull, [objNull]], ["_destAGL", [], [[]]], ["_gait", "", [""]], ["_maxDist", -1, [0]], ["_corner", true, [true]]];

	if (_maxDist < 0) then { _maxDist = bcombat_hop_max_dist; };
	private _plan = createHashMapFromArray [["why", ""]];
	private _why = call {
		if (!bcombat_allow_direct_hop) exitWith { "disabled" };
		if (isNull _unit || { _destAGL isEqualTo [] }) exitWith { "no position" };
		if (!local _unit) exitWith { "remote" };
		if !([_unit] call bcombat_fnc_is_ai_unit) exitWith { "not eligible" };
		if (!isNull objectParent _unit) exitWith { "vehicle" };
		if ([_unit] call bcombat_fnc_hop_active) exitWith { "already hopping" };
		// A hop switches off MOVE and PATH for its duration, so the soldier must be free to move at all.
		if !([_unit] call bcombat_fnc_can_reposition) exitWith { "cannot reposition" };
		if !(_unit checkAIFeature "ANIM") exitWith { "animation locked" };
		if (damage _unit >= 0.5 || { (_unit getHitPointDamage "hitLegs") >= 0.5 }) exitWith { "wounded" };

		// The mission's stance order: bCombat's own weak stance does not count.
		private _missionStance = toUpper (unitPos _unit);
		if (_missionStance == toUpper (_unit getVariable ["bcombat_stance", ""])) then { _missionStance = "AUTO"; };
		if (_missionStance == "DOWN") exitWith { "mission stance" };
		if (_gait == "") then { _gait = ["crouch", "upright"] select (_missionStance == "UP"); };
		private _spec = bcombat_hop_gaits getOrDefault [_gait, []];
		if (_spec isEqualTo []) exitWith { "no gait" };
		_spec params ["_stance", "_anims", "_speed", "_slide", "_heights"];

		// A mission speed cap below the gait's speed stays the mission's.
		private _cap = getForcedSpeed _unit;
		if (_cap >= 0 && { _cap < _speed }) exitWith { "speed cap" };

		private _weapon = currentWeapon _unit;
		private _pair = switch (true) do {
			case (_weapon != "" && { _weapon == primaryWeapon _unit }): { _anims select 0 };
			case (_weapon != "" && { _weapon == handgunWeapon _unit }): { _anims select 1 };
			default { [] };
		};
		if (_pair isEqualTo []) exitWith { "weapon" };

		// Only from a plain movement or idle state: an action (healing, a ladder, a mission animation) owns the body.
		private _state = toLowerANSI (animationState _unit);
		if !((_state select [0, 4]) in ["amov", "aidl"]) exitWith { "busy animation" };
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
		if (!([_pair select 0] call _animOk) || { !([_pair select 1] call _animOk) }) exitWith { "no animation" };

		private _fromASL = getPosASL _unit;
		private _toASL = AGLToASL _destAGL;
		private _straight = _fromASL distance2D _toASL;
		if (_straight < bcombat_hop_min_dist) exitWith { "too short" };
		if (_straight > _maxDist) exitWith { "too far" };
		// Collect obstacle boxes once for straight check, corner fallback, and live lookahead during the run.
		private _midAGL = ASLToAGL ((_fromASL vectorAdd _toASL) vectorMultiply 0.5);
		private _boxes = [_unit, _midAGL, _straight / 2 + ([8, 12] select _corner)] call bcombat_fnc_hop_boxes_collect;
		private _path = [_toASL];
		private _geo = [_unit, _toASL, _heights, _fromASL, true, _boxes, true] call bcombat_fnc_hop_path_clear;
		// A wall's end or a corner across the line: round it on two legs if a corner point clears.
		if (_corner && { _geo in ["obstacle", "low obstacle"] }) then {
			private _p = [_unit, _toASL, _heights, _maxDist, _boxes, true] call bcombat_fnc_hop_corner;
			if (_p isNotEqualTo []) then {
				_path = [_p, _toASL];
				_geo = "";
			};
		};
		if (_geo != "") exitWith { _geo };

		private _df = _pair select 0;
		private _legMoves = [_df];
		private _legOffs = [0];
		private _switchDist = bcombat_hop_corner_switch;
		// For 2-leg corners >= 28 deg, run leg 0 diagonally (Dfl/Dfr at +-45 deg) and natively InterpolateTo Df on leg 1:
		// eliminates or minimizes mid-run per-frame setDir calls that disrupt 60 fps client animation interpolation.
		if (count _path > 1) then {
			private _cp = _path select 0;
			private _signedTurn = (((_cp getDir _toASL) - (_fromASL getDir _cp) + 540) mod 360) - 180;
			private _diag = if (abs _signedTurn >= 28) then {
				[_pair param [2, ""], _pair param [3, ""]] select (_signedTurn < 0)
			} else { "" };
			if (_diag != "" && { [_diag] call _animOk }) then {
				_legMoves = [_diag, _df];
				_legOffs = [[-45, 45] select (_signedTurn < 0), 0];
				_switchDist = 0.65;
			} else {
				_legMoves = [_df, _df];
				_legOffs = [0, 0];
			};
		};

		private _total = 0;
		private _prev = _fromASL;
		{ _total = _total + (_prev distance2D _x); _prev = _x; } forEach _path;
		_plan set ["path", _path];
		_plan set ["legMoves", _legMoves];
		_plan set ["legOffs", _legOffs];
		_plan set ["switchDist", _switchDist];
		_plan set ["boxes", _boxes];
		_plan set ["maxDist", _maxDist];
		_plan set ["corner", _corner];
		_plan set ["dest", _toASL];
		_plan set ["from", _fromASL];
		_plan set ["at", time];
		_plan set ["gait", _gait];
		_plan set ["stance", _stance];
		_plan set ["move", _df];
		_plan set ["stop", _pair select 1];
		_plan set ["weapon", _weapon];
		_plan set ["speed", _speed];
		_plan set ["slide", _slide];
		_plan set ["dist", _total];
		""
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
				private _try = [_unit, ASLToAGL _p, "", _x + 0.05, false] call bcombat_fnc_hop_probe;
				if ((_try get "why") == "") then { _plan = _try; };
			};
		};
		if ((_plan get "why") == "") exitWith {};
	} forEach bcombat_hop_launch_dists;
	_plan
};

// Starts a hop from a plan bcombat_fnc_hop_probe passed. A plan older than half a second, or one the soldier has
// moved away from, is probed again first (before entering unscheduled execution, so corner searches cannot stall a
// frame). Returns the hop record: the caller polls its "result", "" while the hop runs. A hop that could not start
// comes back with the reason already in "result".
// _arrive, [code, args], is the caller's own arrival test, run as ([unit] + args) call code with each throttled
// check: true ends the hop as "arrived" before the spot (a cover move stops once in cover, as its doMove would).
// _ownMoveDest, when given (snap from a running doMove), lets that move finish planning without looking like a new order.
// _onEnd, [code, args], runs unscheduled inside hop_finish right BEFORE MOVE/PATH are restored, as
// ([unit, result] + args) call code; returning true tells hop_finish the caller already replaced or stopped the
// unit's engine path (so no brake-settle wait is needed to prevent Arma's stale-spline snap).
bcombat_fnc_hop_start = {
	params [
		["_unit", objNull, [objNull]],
		["_plan", createHashMap, [createHashMap]],
		["_arrive", [], [[]]],
		["_ownMoveDest", [], [[]]],
		["_onEnd", [], [[]]]
	];

	if (
		(_plan getOrDefault ["why", "no plan"]) == ""
		&& { !isNull _unit }
		&& {
			private _age = time - (_plan get "at");
			private _moved = (getPosASL _unit) distance2D (_plan get "from");
			_age > 0.5 || { _moved > ([0.3, 0.65] select (_age <= 0.25)) }
		}
	) then {
		_plan = [_unit, ASLToAGL (_plan get "dest"), _plan get "gait", _plan get "maxDist", _plan get "corner"] call bcombat_fnc_hop_probe;
	};
	private _why = _plan getOrDefault ["why", "no plan"];
	if (_why != "") exitWith { createHashMapFromArray [["result", _why]] };
	if (canSuspend) exitWith { [bcombat_fnc_hop_start, [_unit, _plan, _arrive, _ownMoveDest, _onEnd]] call CBA_fnc_directCall };

	_why = switch (true) do {
		case (isNull _unit || { !local _unit }): { "remote" };
		case (!alive _unit): { "dead" };
		case ([_unit] call bcombat_fnc_hop_active): { "already hopping" };
		default { "" };
	};
	if (_why != "") exitWith { createHashMapFromArray [["result", _why]] };

	private _speedCap = getForcedSpeed _unit;
	// MOVE and PATH off is what frees the soldier from the planner; TARGET and AUTOTARGET off keep standalone hops
	// from fighting engine target turns mid-run (already off for task_move_to_cover, so save_ai_state won't duplicate).
	// Speed 20 keeps the vanilla danger fallback's Stop_to_fire from pinning him, as it does for the cover doMove.
	[_unit, "bcombat_hop_ai_state", ["MOVE", "PATH", "TARGET", "AUTOTARGET"], _speedCap < 0, 20] call bcombat_fnc_save_ai_state;
	if (_speedCap < 0) then { _unit forceSpeed 20; };
	_unit setUnitPosWeak (_plan get "stance");
	_unit setVariable ["bcombat_stance", _plan get "stance"];

	private _now = time;
	private _dist = _plan get "dist";
	private _path = _plan get "path";
	private _legMoves = _plan getOrDefault ["legMoves", [_plan get "move"]];
	private _legOffs = _plan getOrDefault ["legOffs", [0]];
	private _leg0Move = _legMoves select 0;
	private _leg0Dist = _unit distance2D (_path select 0);
	private _hop = createHashMapFromArray [
		["unit", _unit],
		["dest", _plan get "dest"],
		// The legs' end points, the corner point first on a corner hop; "leg" indexes the one being run.
		["path", _path],
		["legMoves", _legMoves],
		["legOffs", _legOffs],
		["switchDist", _plan getOrDefault ["switchDist", bcombat_hop_corner_switch]],
		["boxes", _plan getOrDefault ["boxes", []]],
		["leg", 0],
		["dist", _dist],
		["move", _leg0Move],
		["moveL", toLowerANSI _leg0Move],
		["moveOff", _legOffs select 0],
		["stop", _plan get "stop"],
		["weapon", _plan get "weapon"],
		["stance", _plan get "stance"],
		["speed", _plan get "speed"],
		["slide", _plan get "slide"],
		["start", _now],
		["deadline", _now + bcombat_hop_start_time + 1.5 * _dist / (_plan get "speed") + 0.5],
		["animAt", -1],
		["runAt", -1],
		["progDist", _leg0Dist],
		["progT", _now],
		["minDist", _leg0Dist],
		["aligned", false],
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
			&& { toLowerANSI _anim == (_h get "moveL") }
		) then {
			private _p = _h get "path";
			if ((_h get "leg") == (count _p) - 1 && { (_u distance2D (_p select -1)) <= (_h get "slide") + 0.45 }) then {
				[_u, _h, "arrived"] call bcombat_fnc_hop_end;
			} else {
				_h set ["lastPlay", time];
				_u playMove (_h get "move");
			};
		};
	}]];
	// Per frame and unscheduled: arrival and steering must not wait on a busy script scheduler, where the
	// prototype's 0.04 s loop overran the spot and lagged its look-ahead.
	_hop set ["pfh", [bcombat_fnc_hop_tick, 0, _hop] call CBA_fnc_addPerFrameHandler];
	_unit setVariable ["bcombat_debug_last_move", ["direct hop", _now]];
	[{ format ["bcombat_fnc_hop_start() - unit=%1 dist=%2 gait=%3 legs=%4", _hop get "unit", (_hop get "dist") toFixed 1, _hop get "stance", count (_hop get "path")] }, 30] call bcombat_fnc_debug;
	_hop
};

bcombat_fnc_hop_tick = {
	params ["_hop", "_handle"];

	private _unit = _hop get "unit";
	if ((_hop get "result") != "") exitWith { [_handle] call CBA_fnc_removePerFrameHandler; };
	if (isNull _unit || { !local _unit }) exitWith { [_unit, _hop, "remote", false, true] call bcombat_fnc_hop_end; };
	if (!alive _unit) exitWith { [_unit, _hop, "dead", false, true] call bcombat_fnc_hop_end; };

	private _now = time;
	// Braking settle phase: MOVE/PATH stay off briefly while the stop animation decelerates over an unreplaced
	// MOVE/LEADER PLANNED path so Arma's path-follower never teleports the soldier back onto the stale spline.
	private _braking = _hop get "braking";
	if (_braking != "") exitWith {
		private _elapsed = _now - (_hop get "brakeAt");
		if (
			!([_unit] call bcombat_fnc_is_ai_unit)
			|| { !isNull objectParent _unit }
			|| { _elapsed >= bcombat_hop_brake_max }
			|| { _elapsed >= bcombat_hop_brake_min && { vectorMagnitude (velocity _unit) < 0.25 } }
		) then {
			[_unit, _hop, _braking, false, true] call bcombat_fnc_hop_end;
		};
	};

	private _path = _hop get "path";
	private _leg = _hop get "leg";
	private _dest = _path select _leg;
	private _dist = _unit distance2D _dest;
	// A corner point: switch onto the next leg before the vertex without braking, or once passed close by.
	// On diagonal Dfl/Dfr -> Df corners, InterpolateTo shifts travel direction by 45 deg natively at 60 fps,
	// keeping aligned=true (zero setDir calls) whenever the residual heading error stays within the 8 deg dead band.
	if (_leg < (count _path) - 1 && { _dist <= (_hop get "switchDist") || { _dist < 1.2 && { _dist > (_hop get "minDist") + 0.1 } } }) then {
		_leg = _leg + 1;
		_hop set ["leg", _leg];
		_dest = _path select _leg;
		_dist = _unit distance2D _dest;
		_hop set ["minDist", _dist];
		_hop set ["progDist", _dist];
		_hop set ["progT", _now];
		private _prevMove = _hop get "move";
		private _nextMove = (_hop get "legMoves") select _leg;
		private _nextOff = (_hop get "legOffs") select _leg;
		_hop set ["move", _nextMove];
		_hop set ["moveL", toLowerANSI _nextMove];
		_hop set ["moveOff", _nextOff];
		if (_nextMove != _prevMove && { (_hop get "animAt") >= 0 }) then {
			_hop set ["lastPlay", _now];
			_unit playMoveNow _nextMove;
			if (_dist > 3.5) then { _unit playMove _nextMove; };
		};
		private _remDiff = ((((_unit getDir _dest) - _nextOff) - (getDir _unit) + 540) mod 360) - 180;
		if (abs _remDiff > 8) then { _hop set ["aligned", false]; };
	};
	private _last = _leg == (count _path) - 1;
	private _minDist = (_hop get "minDist") min _dist;
	_hop set ["minDist", _minDist];

	// Brake one slide (plus half a frame of travel at low server FPS) short so the stop animation ends on the spot;
	// brake too once he has passed it close by. A caller's arrival test (bcombat_fnc_hop_check) usually ends the hop first.
	private _brakeDist = (_hop get "slide") + (_hop get "speed") * (diag_deltaTime min 0.12) * 0.5;
	if (_last && { _dist <= _brakeDist || { _dist < 1.2 && { _dist > _minDist + 0.1 } } }) exitWith {
		[_unit, _hop, "arrived"] call bcombat_fnc_hop_end;
	};

	// Steer body heading to (destDir - moveOff) with a 2/8 deg dead band so setDir is never called once aligned.
	// On straight legs and ~45 deg diagonal corners, aligned stays true for the entire run (full 60 fps interpolation).
	private _diff = ((((_unit getDir _dest) - (_hop get "moveOff")) - (getDir _unit) + 540) mod 360) - 180;
	private _moving = vectorMagnitude (velocity _unit) >= 1.2;
	if ((_hop get "animAt") < 0 || { _dist > ([1.0, 1.2] select _last) }) then {
		if (_hop get "aligned") then {
			if (abs _diff > 8) then { _hop set ["aligned", false]; };
		} else {
			if (abs _diff <= 2 || { (_hop get "animAt") < 0 && { _moving } && { abs _diff <= 8 } }) then {
				_hop set ["aligned", true];
			} else {
				private _turnRate = [420, 170] select ((_hop get "runAt") >= 0);
				private _maxStep = (_turnRate * (diag_deltaTime min 0.05)) max 0.5;
				_unit setDir ((getDir _unit) + ((_diff min _maxStep) max -_maxStep));
			};
		};
	};
	// While stationary, wait until dead-on aligned (<= 2 deg) so setDir never overlaps the launch stride;
	// if already moving (snap), start at <= 35 deg and avoid resetting an already-playing identical run cycle.
	private _startCone = [2, 35] select _moving;
	if ((_hop get "animAt") < 0 && { abs _diff <= _startCone }) then {
		_hop set ["animAt", _now];
		_hop set ["lastPlay", _now];
		private _curState = toLowerANSI (animationState _unit);
		if (_moving && { _curState find "mrun" >= 0 }) then {
			_hop set ["runAt", _now];
			_hop set ["progDist", _dist];
			_hop set ["progT", _now];
		};
		private _move = _hop get "move";
		if (_curState == (_hop get "moveL")) then {
			_unit playMove _move;
		} else {
			_unit playMoveNow _move;
			// Pre-queue one cycle ahead on legs > 3.5 m so the queue never empties at the 1.6 s AnimDone boundary.
			if (_dist > 3.5) then { _unit playMove _move; };
		};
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
	if (!canMove _unit || { damage _unit >= 0.5 } || { (_unit getHitPointDamage "hitLegs") >= 0.5 }) exitWith { "wounded" };
	if (currentWeapon _unit != (_hop get "weapon")) exitWith { "weapon" };

	// A new order: a STOP, a move elsewhere, a hand-back to the formation, or a busy command (get in, heal...).
	// Engine ATTACK* is NOT treated as an external order: group leaders assign ATTACK constantly in COMBAT/RED,
	// and aborting cover hops on ATTACK slams the brakes mid-open-field (see command_ownership.md §4.9).
	private _cmd = currentCommand _unit;
	(expectedDestination _unit) params [["_extPos", []], ["_extMode", ""]];
	private _preCmd = _hop get "preCmd";
	private _preDest = _hop get "preDest";
	private _ownMoveDest = _hop get "ownMoveDest";
	if (
		[_unit] call bcombat_fnc_is_command_busy
		|| { _preCmd != "STOP" && { _cmd == "STOP" } }
		|| { _preCmd == "STOP" && { _extMode == "FORMATION PLANNED" } }
		|| {
			_cmd == "MOVE" && {
				_preCmd != "MOVE" || {
					_extMode != "DoNotPlan"
						&& { _preDest isNotEqualTo [] }
						&& { _extPos isNotEqualTo [] }
						&& { _extPos distance2D _preDest > 2 }
						&& { _ownMoveDest isEqualTo [] || { _extPos distance2D _ownMoveDest > 2 } }
				}
			}
		}
	) exitWith { "order" };
	if (_now >= (_hop get "deadline")) exitWith { "timeout" };
	private _arrive = _hop get "arrive";
	if (_last && { _arrive isNotEqualTo [] } && { (_hop get "animAt") >= 0 } && {
		_arrive params ["_arriveCode", ["_arriveArgs", []]];
		(([_unit] + _arriveArgs) call _arriveCode) isEqualTo true
	}) exitWith { "arrived" };

	private _state = toLowerANSI (animationState _unit);
	private _animAt = _hop get "animAt";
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
	if (_runAt >= 0 && { _now - (_hop get "progT") >= bcombat_hop_stall_time }) exitWith { "stalled" };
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
	private _look = ([_dist, _dist - 0.15] select _last) min ((_hop get "slide") + 1.0);
	if (_look <= 0.35) exitWith { "" };
	private _from = getPosASL _unit;
	private _dir = ((getDir _unit) + (_hop getOrDefault ["moveOff", 0]) + 360) mod 360;
	private _fwd = [sin _dir, cos _dir, 0];
	private _right = [cos _dir, -(sin _dir), 0];
	private _ahead = _from vectorAdd (_fwd vectorMultiply _look);
	private _curTZ = getTerrainHeightASL _from;
	private _aheadTZ = getTerrainHeightASL _ahead;
	if (surfaceIsWater _ahead || { abs (_aheadTZ - _curTZ) > 0.45 * (_look max 1) }) exitWith { "terrain" };
	if ([_unit, _from, _ahead] call bcombat_fnc_hop_man_in_lane) exitWith { "blocked" };
	// Reuse the probe's collected Geometry boxes (zero extra spatial query) with body half-width (0.25 m).
	if !([_unit, _from, _ahead, 0.25, _hop get "boxes", true] call bcombat_fnc_hop_boxes_clear) exitWith { "blocked" };
	private _blocked = false;
	{
		private _s = _from vectorAdd (_right vectorMultiply _x);
		private _e = _ahead vectorAdd (_right vectorMultiply _x);
		{
			if ([[_s select 0, _s select 1, _curTZ + _x], [_e select 0, _e select 1, _aheadTZ + _x], _unit] call bcombat_fnc_hop_ray_blocked) exitWith { _blocked = true; };
		} forEach [0.35, 1.0];
		if (_blocked) exitWith {};
	} forEach [0, -0.25, 0.25];
	["", "blocked"] select _blocked
};

// True when a stop animation may be played on _unit: an AI on foot still in its body. Not for a player (Zeus
// remote control included), the incapacitated (the medical animation owns the body), or one in a vehicle.
bcombat_fnc_hop_may_brake = {
	params ["_unit"];
	local _unit
		&& { alive _unit }
		&& { !isPlayer _unit }
		&& { isNull (remoteControlled _unit) }
		&& { isNull objectParent _unit }
		&& { lifeState _unit in ["HEALTHY", "INJURED"] }
};

// Ends _hop once: removes AnimDone, plays the brake animation if the hop started animating, holds MOVE/PATH off
// briefly while a running hop decelerates so Arma's path-follower cannot snap the soldier back onto a stale
// pre-hop MOVE or ATTACK spline (VR probes, December 2026: 1.8-6.5 m teleports without settle, including under
// ATTACK where doStop does not replace the active spline), then runs the caller's synchronous _onEnd handoff
// right BEFORE restoring MOVE/PATH. _immediate bypasses braking settle (preemption, locality loss, ineligibility,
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
// of the hop. Always finalizes immediately so preemption, cleanup, and locality loss never leave MOVE/PATH locked.
bcombat_fnc_hop_stop = {
	if (canSuspend) exitWith { [bcombat_fnc_hop_stop, _this] call CBA_fnc_directCall };
	params [["_unit", objNull, [objNull]], ["_why", "stopped", [""]], ["_brake", true, [true]]];

	private _hop = _unit getVariable "bcombat_hop";
	if (isNil "_hop") exitWith {};
	[_unit, _hop, _why, _brake, true] call bcombat_fnc_hop_end;
};
