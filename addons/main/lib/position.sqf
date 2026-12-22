// ----------------------------------------
// bCombat Library: position.sqf
// ----------------------------------------
// Voluntary positioning. A rifleman who has lost sight of an enemy he saw himself, whether he holds cover or
// stands free in a halted squad, compares staying, recovering, a rise, an edge, resuming his duty and walking to
// a projected fighting position, in the marginal engagement points of bcombat_fnc_opening_choice. The trip runs
// as task_move_to_cover with the "position" trigger; its hold and hand-back are the cover activity's.

// Voluntary trips per obligation, and the reversal discount with view commitment. Also the controls for the
// disabled and no-memory comparisons.
bcombat_position_limit = 4;
bcombat_position_memory = true;
// Planning speed (m/s), seconds after arrival before an opening is usable, and seconds before the walk starts
// from each stance (VR, December 2026: about 5 s from prone, then 3 m/s in COMBAT).
bcombat_position_speed = 3.2;
bcombat_position_settle = 1;
bcombat_position_start = createHashMapFromArray [["Down", 5], ["Middle", 1], ["Up", 0]];
// The interval a position serves (s). A rise is one look; a fighting position serves the looks that follow it,
// so the trip's walking time is a share of a longer stretch than the memory a rise is priced with.
bcombat_position_window = 60;
// How long after the sighting (s) a view over its point stays worth reaching: as long as a Halt hold counts the
// threat live. A rise is priced over the shorter memory that permits firing at a remembered point; a position
// keeps its view after that permission lapses. Knowledge only, never permission to fire.
bcombat_position_relevance = 60;
// A sheltered walk recovers from suppression as staying put does. The conservative control turns this off.
bcombat_position_recovery = true;
// The drift bound around where an obligation began (m) while a waypoint is active; without one, the cover
// horizon. The circle never moves.
bcombat_position_route_drift = 20;
// Drift within this distance of the origin is free; each metre beyond it costs.
bcombat_position_drift_free = 20;
bcombat_position_drift_cost = 0.08;
// Each metre walked in the threat's view. At planning speed that is about 0.2 s of full exposure; a standing
// rise that gives up its whole screen costs 9 points for a look of a few seconds.
bcombat_position_crossing = 0.6;
// A long native path is less sure to end where it was aimed.
bcombat_position_far = 10;
bcombat_position_far_cost = 0.04;
// A personal sighting at least this old (s) at decision no longer justifies a trip.
bcombat_position_fix_age = 20;
// Search bounds: nearest objects, then the most laterally displaced; view-checked points; ray-checked finalists.
bcombat_position_objects = [6, 10];
bcombat_position_views = 24;
bcombat_position_finalists = 6;
// A trip priced along a straight, sheltered line: a native route that strays this far (m) from it is another
// route, unpriced and usually in the open, so the trip ends there.
bcombat_position_corridor = 5;
// After a trip lands, and again after its committed look begins, the threat it was chosen for stays current this
// long (s): the walk itself ages the soldier's knowledge, and the look is what refreshes it.
bcombat_position_look = 5;

// ---------- Perceived evidence ----------

// Keep the last personal sighting with its own time and point, through cover and loss of permission. A report,
// danger or the engine's later estimate never refreshes it. Knowledge only: it grants no permission to move or fire.
bcombat_fnc_position_note_fix = {
	params ["_unit", "_target", ["_raw", []]];
	if (isNull _target || { !local _unit }) exitWith {};
	if (_raw isEqualTo []) then { _raw = _unit targetKnowledge _target; };
	private _fix = [_unit, _raw, time] call bcombat_fnc_sight_fix;
	if (_fix isEqualTo []) exitWith {};
	private _store = _unit getVariable ["bcombat_position_fix", []];
	if ((_store param [0, objNull]) == _target && { (_store select 1) >= (_fix select 0) }) exitWith {};
	if (([_unit, _target] call bcombat_fnc_visibility) <= bcombat_visibility_threshold) exitWith {};
	_unit setVariable ["bcombat_position_fix", [_target, _fix select 0, _fix select 1, _fix select 2]];
};

// [age, pointASL, error, seen] of the soldier's own latest sighting of _target, or []. The retained fix while
// it is the latest; a later personal sighting the record missed falls back to the engine's precise estimate.
bcombat_fnc_position_evidence = {
	params ["_unit", "_target", ["_raw", []]];
	if (_raw isEqualTo []) then { _raw = _unit targetKnowledge _target; };
	[_unit, _target, _raw] call bcombat_fnc_position_note_fix;
	private _store = _unit getVariable ["bcombat_position_fix", []];
	private _seen = _raw param [2, -1];
	if (_store isNotEqualTo [] && { (_store select 0) == _target } && { (_store select 1) + 0.5 >= _seen }) exitWith {
		private _age = time - (_store select 1);
		if (_age < 0 || { _age >= bcombat_initiative_memory_seconds }) exitWith { [] };
		[_age, _store select 2, _store select 3, _store select 1]
	};
	private _age = [_unit, _raw] call bcombat_fnc_opening_age;
	if (_age < 0 || { !((_raw select 6) isEqualTypeArray [0, 0, 0]) }) exitWith { [] };
	[_age, +(_raw select 6), _raw select 5, _seen]
};

// ---------- Value ----------

// Named contributions of a trip in the marginal points of a rise. A function of the trip alone, never of how far
// the search looked. The opening is a rise delayed by the walk: the sighting ages through the journey, and the
// position serves only the time left after arrival. Recovery is earned only on the sheltered share of the walk,
// and never above what staying put earns, so distance never pays for itself.
bcombat_fnc_position_terms = {
	params ["_age", "_metres", "_exposed", "_posture", "_short", "_reverse", ["_screen", 3], ["_level", 0], ["_drift", 0], ["_recover", 0], ["_start", 0]];
	private _travel = _start + _metres / bcombat_position_speed + bcombat_position_settle;
	private _sure = (1 - (_age + _travel) / bcombat_position_relevance) max 0;
	private _left = (1 - _travel / bcombat_position_window) max 0;
	private _sheltered = [1 - ((_exposed / _metres) min 1), 1] select (_metres <= 0.1);
	[
		["opening", bcombat_cover_fight_engage_bonus * _sure * _left],
		["recovery", (_recover max 0) * _sheltered],
		["switch", -2],
		// Priced like a rise that gives up screened torso points.
		["exposed firing", -4 * ((3 - _screen) max 0) / 3],
		["crossing", -bcombat_position_crossing * _exposed * (1 + (_level max 0) / 25)],
		["standing", -(parseNumber (_posture == "Up"))],
		["short landing", [-3, 0] select _short],
		["reversal", [0, -14] select _reverse],
		["arrival", -bcombat_position_far_cost * ((_metres - bcombat_position_far) max 0)],
		["drift", -bcombat_position_drift_cost * ((_drift - bcombat_position_drift_free) max 0)]
	]
};

bcombat_fnc_position_value = {
	private _score = 0;
	{ _score = _score + (_x select 1); } forEach (_this call bcombat_fnc_position_terms);
	_score
};

// No trip of at least _metres can score more than this: sheltered, fully screened and within the free drift.
bcombat_fnc_position_bound = {
	params ["_age", "_metres", ["_level", 0], ["_recover", 0], ["_start", 0]];
	[_age, _metres, 0, "Middle", true, false, 3, _level, 0, _recover, _start] call bcombat_fnc_position_value
};

// Seconds before a walk from the soldier's current stance gets going.
bcombat_fnc_position_start = {
	params ["_unit"];
	bcombat_position_start getOrDefault [[_unit] call bcombat_fnc_stance_get, 0]
};

// What a sheltered walk keeps of staying put to recover: the price bcombat_fnc_opening_choice gives recovery.
bcombat_fnc_position_recover = {
	params ["_level", "_bold"];
	if (!bcombat_position_recovery) exitWith { 0 };
	_level * (0.4 - 0.2 * _bold)
};

// The farthest trip whose bound still beats _best, at most the cover horizon, or -1 for none. The bound falls
// with distance, so the cut removes only trips that could not win.
bcombat_fnc_position_reach = {
	params ["_age", "_best", ["_level", 0], ["_recover", 0], ["_start", 0]];
	private _horizon = bcombat_cover_radius select 0;
	if (_age < 0 || { _horizon < bcombat_halt_min_travel }
		|| { ([_age, bcombat_halt_min_travel, _level, _recover, _start] call bcombat_fnc_position_bound) <= _best }) exitWith { -1 };
	if (([_age, _horizon, _level, _recover, _start] call bcombat_fnc_position_bound) > _best) exitWith { _horizon };
	private _lo = bcombat_halt_min_travel;
	private _hi = _horizon;
	for "_i" from 1 to 10 do {
		private _mid = (_lo + _hi) / 2;
		if (([_age, _mid, _level, _recover, _start] call bcombat_fnc_position_bound) > _best) then { _lo = _mid; } else { _hi = _mid; };
	};
	_lo
};

// ---------- Permission ----------

// The fixed circle an obligation may drift in, around where it began: the cover horizon for a group without an
// active waypoint, at most bcombat_position_route_drift while one is active.
bcombat_fnc_position_area = {
	params ["_unit", "_origin"];
	private _horizon = bcombat_cover_radius select 0;
	private _wp = (group _unit) call bcombat_fnc_group_get_waypoint;
	private _radius = [_horizon min bcombat_position_route_drift, _horizon] select (_wp select 3);
	[_origin, _radius, _radius, 0, false]
};

// Where an obligation begins: the formation slot of a member, else where the soldier stands.
bcombat_fnc_position_origin = {
	params ["_unit"];
	private _leash = [_unit, "hold"] call bcombat_fnc_leash_area;
	if (_leash isEqualTo []) exitWith { getPosATL _unit };
	_leash select 0
};

// ---------- Search ----------

// Hard objects within reach: the nearest few, then those most displaced across the line to the sighting, where
// an angle round the obstacle in front is likeliest. Bounded whatever the scenery. Buildings stay with cover.
bcombat_fnc_position_objects = {
	params ["_fromASL", "_point", "_reach"];
	private _p = ASLToAGL _fromASL;
	private _r = _reach + 4;
	private _objs = [];
	{
		if (damage _x < 1) then { _objs pushBackUnique _x; };
	} forEach (nearestTerrainObjects [_p, ["ROCK", "ROCKS", "WALL", "FENCE", "HIDE"], _r, false, true]);
	{
		if (alive _x && { (_x buildingPos 0) isEqualTo [0, 0, 0] }) then { _objs pushBackUnique _x; };
	} forEach (_p nearObjects ["Static", _r]);
	{
		if (!alive _x) then { _objs pushBackUnique _x; };
	} forEach (nearestObjects [_p, ["LandVehicle", "Air"], _r]);
	{
		if (!(_x isKindOf "WeaponHolder") && { !(_x isKindOf "WeaponHolderSimulated") }) then { _objs pushBackUnique _x; };
	} forEach (_p nearObjects ["ThingX", _r]);
	private _axis = _point vectorDiff _fromASL;
	_axis set [2, 0];
	_axis = vectorNormalized _axis;
	private _rated = _objs apply {
		private _rel = (getPosASL _x) vectorDiff _fromASL;
		_rel set [2, 0];
		[vectorMagnitude _rel, abs (((_rel select 0) * (_axis select 1)) - ((_rel select 1) * (_axis select 0))), _x]
	};
	_rated sort true;
	bcombat_position_objects params ["_near", "_wide"];
	private _list = (_rated select [0, _near]) apply { _x select 2 };
	private _rest = (_rated select [_near]) apply { [-(_x select 1), _x select 2] };
	_rest sort true;
	_list append ((_rest select [0, _wide]) apply { _x select 1 });
	_list
};

// Ground points in the lee of _obj against _threatASL: both ends and the middle of a wall, or the far side of a
// compact object. The box rules of bcombat_fnc_cover_eval_outdoor. Geometry only.
bcombat_fnc_position_points = {
	params ["_obj", "_threatASL"];
	if (isNull _obj || { (toLower ((getModelInfo _obj) param [1, ""])) find "\bush\" >= 0 }) exitWith { [] };
	private _bbox = boundingBoxReal [_obj, "FireGeometry"];
	_bbox params ["_bMin", "_bMax"];
	if (((_bMax select 0) - (_bMin select 0)) <= 0.01 || { ((_bMax select 1) - (_bMin select 1)) <= 0.01 }
		|| { ((_bMax select 2) - (_bMin select 2)) <= 0.01 }) then {
		_bbox = boundingBoxReal _obj;
		_bMin = _bbox select 0;
		_bMax = _bbox select 1;
	};
	private _dx = (_bMax select 0) - (_bMin select 0);
	private _dy = (_bMax select 1) - (_bMin select 1);
	if (_dx <= 0.05 || { _dy <= 0.05 } || { ((_bMax select 2) - (_bMin select 2)) <= 0.05 }) exitWith { [] };
	private _cx = ((_bMin select 0) + (_bMax select 0)) * 0.5;
	private _cy = ((_bMin select 1) + (_bMax select 1)) * 0.5;
	private _hx = _dx * 0.5;
	private _hy = _dy * 0.5;
	private _top = _obj modelToWorldWorld [_cx, _cy, _bMax select 2];
	private _bottom = _obj modelToWorldWorld [_cx, _cy, _bMin select 2];
	private _ground = getTerrainHeightASL _top;
	if (((_bottom select 2) - _ground) > 0.6 || { ((_top select 2) - _ground) < 0.65 } || { ((_top select 2) - _ground) >= 30 }) exitWith { [] };
	private _minDim = _dx min _dy;
	private _maxDim = _dx max _dy;
	private _long = _maxDim >= 2 && { _maxDim / (_minDim max 0.05) >= 2 };
	if (_long && { _minDim < 0.12 } || { !_long && { _minDim < 0.3 || { _maxDim < 0.45 } } }) exitWith { [] };
	private _threat = _obj worldToModel (ASLToAGL _threatASL);
	private _model = [];
	if (_long) then {
		private _alongX = _dx >= _dy;
		private _half = [_hx, _hy] select _alongX;
		private _extent = [_hy, _hx] select _alongX;
		// The ordinary solver's end margins: a walk in from beyond the end stops up to a metre short.
		private _inset = (_extent - ([0.55, 1.5] select (_maxDim >= 5))) max 0;
		private _side = if (_alongX) then { [1, -1] select ((_threat select 1) > _cy) } else { [1, -1] select ((_threat select 0) > _cx) };
		private _off = _side * (_half + 0.85);
		{
			_model pushBack ([[_cx + _off, _cy + _x], [_cx + _x, _cy + _off]] select _alongX);
		} forEach ([0, _inset, -_inset] select { _x == 0 || { _inset >= 0.8 } });
	} else {
		private _ax = _cx - (_threat select 0);
		private _ay = _cy - (_threat select 1);
		private _len = sqrt (_ax * _ax + _ay * _ay);
		if (_len < 0.01) exitWith {};
		_ax = _ax / _len;
		_ay = _ay / _len;
		private _exit = (_hx / ((abs _ax) max 0.001)) min (_hy / ((abs _ay) max 0.001)) min 8;
		_model pushBack [_cx + _ax * (_exit + 0.85), _cy + _ay * (_exit + 0.85)];
	};
	_model apply {
		private _asl = _obj modelToWorldWorld [_x select 0, _x select 1, _bMin select 2];
		_asl set [2, getTerrainHeightASL _asl];
		_asl
	}
};

// Torso points a hard screen within the opening range would cover at _pose on _toASL. A projection: it never
// earns protection at the actual landing, which the executor and the next look check again.
bcombat_fnc_position_screen = {
	params ["_unit", "_target", "_toASL", "_point", "_pose"];
	private _eye = (bcombat_stance_heights get _pose) select 1;
	{
		private _body = _toASL vectorAdd [0, 0, _eye * _x];
		([_point, _body, _unit, _target] call bcombat_fnc_hard_occlusion_hit) params ["_hit", "_at"];
		_hit && { _at isNotEqualTo [] } && { (_body distance2D _at) <= bcombat_cover_opening_range }
	} count [0.6, 0.78, 0.9]
};

// Price fighting positions out to _reach into _options. Evaluation only: no command, claim, reservation or
// cooldown. _stats receives the operation counts.
bcombat_fnc_position_moves = {
	params ["_unit", "_target", "_point", "_age", "_episode", "_options", ["_reach", -1], ["_level", 0], ["_stats", createHashMap], ["_recover", 0]];
	if (_reach < 0) then { _reach = bcombat_cover_radius select 0; };
	if (_reach < bcombat_halt_min_travel) exitWith {};
	private _start = diag_tickTime;
	private _area = _episode get "area";
	private _origin = _area select 0;
	private _from = getPosASL _unit;
	private _grp = group _unit;
	private _reservations = [_grp] call bcombat_fnc_cover_blacklist_purge;
	private _blockers = [_unit, _reach + bcombat_cover_fight_lane_length, _reservations] call bcombat_fnc_cover_lane_blockers;
	private _stances = [_unit] call bcombat_fnc_cover_peek_stances;
	if (_stances isEqualTo []) exitWith {};
	private _eyeTop = 0;
	{ _eyeTop = _eyeTop max (_x select 2); } forEach _stances;
	private _best = ([_options] call bcombat_fnc_utility_best) param [1, -1e9];
	private _history = _episode getOrDefault ["history", []];
	private _rise = [_unit] call bcombat_fnc_position_start;
	private _objects = [_from, _point, _reach] call bcombat_fnc_position_objects;
	private _pool = [];
	{
		private _obj = _x;
		{
			private _d = _from distance2D _x;
			if (_d < bcombat_halt_min_travel || { _d > _reach }
				|| { !((ASLToAGL _x) inArea _area) }
				|| { surfaceIsWater _x } || { ((surfaceNormal _x) select 2) < 0.7 }
				|| { ([_age, _d, _level, _recover, _rise] call bcombat_fnc_position_bound) <= _best }
				|| { [_grp, _x, _reservations] call bcombat_fnc_cover_is_reserved }
				|| { [_x, _point, _blockers] call bcombat_fnc_cover_lane_blocked }) then { continue };
			_pool pushBack [_d, _x, _obj];
		} forEach ([_obj, _point] call bcombat_fnc_position_points);
	} forEach _objects;
	// One VIEW ray per point from the highest permitted eye before any further cost.
	private _viewed = [];
	{
		if (([_unit, "VIEW", _target] checkVisibility [(_x select 1) vectorAdd [0, 0, _eyeTop], _point]) > bcombat_visibility_threshold) then {
			_viewed pushBack _x;
		};
	} forEach (_pool select [0, bcombat_position_views]);
	_viewed sort true;
	private _finalists = 0;
	private _offered = 0;
	{
		if (_finalists >= bcombat_position_finalists) then { break };
		_x params ["_d", "_to", "_obj"];
		if ([_to, _unit] call bcombat_fnc_cover_is_occupied || { !([_to, _unit] call bcombat_fnc_cover_pos_clear) }) then { continue };
		// Every landing still needs a hard screen at the body's lowest height, like any cover spot.
		if !(([_to, 0.60, _point, _unit, _target] call bcombat_fnc_close_cover_probe) select 0) then { continue };
		_finalists = _finalists + 1;
		private _pose = [_unit, _to, _point, _target, _stances, -1] call bcombat_fnc_cover_spot_engage_stance;
		if (_pose == "") then { continue };
		private _screen = [_unit, _target, _to, _point, _pose] call bcombat_fnc_position_screen;
		private _near = _to vectorAdd ((vectorNormalized (_from vectorDiff _to)) vectorMultiply 0.9);
		private _short = ([_near, 0.60, _point, _unit, _target] call bcombat_fnc_close_cover_probe) select 0
			&& { ([_unit, _near, _point, _target, _stances, -1] call bcombat_fnc_cover_spot_engage_stance) != "" };
		// A straight line through an obstacle goes round it: assume a longer walk, all of it in the open.
		private _metres = _d;
		private _exposed = ([_from, _to, _point, _unit, _target] call bcombat_fnc_cover_path_term) select 1;
		private _detour = (lineIntersectsSurfaces [_from vectorAdd [0, 0, 0.7], _to vectorAdd [0, 0, 0.7], _unit, objNull, true, 1, "GEOM", "NONE"]) isNotEqualTo [];
		if (_detour) then {
			_metres = 1.5 * _d;
			_exposed = _metres;
		};
		private _reverse = bcombat_position_memory && { _history findIf {
			time - (_x select 2) < 25 && { _to distance2D (_x select 0) < 2.5 || { _to distance2D (_x select 1) < 2.5 } }
		} >= 0 };
		private _terms = [_age, _metres, _exposed, _pose, _short, _reverse, _screen, _level, _origin distance2D _to, _recover, _rise] call bcombat_fnc_position_terms;
		private _score = 0;
		{ _score = _score + (_x select 1); } forEach _terms;
		private _full = ([_to, 1.35, _point, _unit, _target] call bcombat_fnc_close_cover_probe) select 0;
		private _meta = createHashMapFromArray [
			["class", "hard"], ["height", ["low", "full"] select _full], ["threatASL", _point], ["engage", _pose],
			["intent", "position"], ["score", _score], ["parts", _terms], ["screen", _screen], ["detour", _detour]
		];
		_offered = _offered + 1;
		_options pushBack ["position", _score, [ASLToAGL _to, _obj, 2, _meta]];
	} forEach _viewed;
	_stats set ["objects", count _objects];
	_stats set ["points", count _pool];
	_stats set ["views", count _viewed];
	_stats set ["finalists", _finalists];
	_stats set ["offered", _offered];
	_stats set ["ms", 1000 * (diag_tickTime - _start)];
};

// ---------- Comparison ----------

// One comparison for a held rifleman. Adds the trip and the return to the marginal scores of a rise or edge
// already in _options. An ordinary release still takes precedence in task_rejoin.
bcombat_fnc_position_compare = {
	params ["_unit", "_target", "_point", "_age", "_level", "_bold", "_options", "_episode"];
	private _hold = [_unit] call bcombat_fnc_cover_hold;
	private _duty = _episode get "duty";
	private _route = !((_duty select 6) select 3);
	private _gap = if ((_hold select 7) < 0) then { 0 } else { (_unit distance2D (_hold select 0)) - (_hold select 7) };
	if (time >= (_hold select 3) && { _level <= 25 } && { _route || { _gap > 2 } }) then {
		_options pushBack ["resume", 2 + ((_gap max 0) min 5) + ((_age max 0) min 12) * 0.3];
	};
	if (bcombat_position_memory && { "view" in _episode }) then {
		(_episode get "view") params ["_enemy", "_where", "_pose", "_when", "_angle"];
		if (_target == _enemy && { _unit distance2D _where < 1 } && { _angle distance2D _point < 2 }
			&& { ([_unit] call bcombat_fnc_stance_get) == _pose } && { time - _when < 5 }) then {
			_options pushBack ["continue", 10 - (time - _when)];
		};
	};
	private _best = ([_options] call bcombat_fnc_utility_best) select 1;
	private _recover = [_level, _bold] call bcombat_fnc_position_recover;
	private _reach = -1;
	if ((_episode get "legs") < bcombat_position_limit && { time + 5 < (_hold select 4) }
		&& { _level <= 25 } && { _age >= 0 && { _age < bcombat_position_fix_age } }) then {
		_reach = [_age, _best, _level, _recover, [_unit] call bcombat_fnc_position_start] call bcombat_fnc_position_reach;
	};
	private _stats = createHashMap;
	if (_reach > 0) then {
		[_unit, _target, _point, _age, _episode, _options, _reach, _level, _stats, _recover] call bcombat_fnc_position_moves;
	};
	private _winner = [_options] call bcombat_fnc_utility_best;
	_episode set ["last", [time, _age, _level, _reach > 0, _options apply { _x select [0, 2] }, _winner select 0, _reach, _stats]];
	_episode set ["next", time + 2.5 + (1 - _bold)];
	[{ format ["position held unit=%1 target=%2 decision=%3", _unit, _target, _episode get "last"] }, 30] call bcombat_fnc_debug;
	_winner
};

// Open the record of a trip that starts free, before its task exists, so the executor checks it from the first
// step. A cleanup that leaves no claim retires it again (bcombat_fnc_cover_end_move).
bcombat_fnc_position_open = {
	params ["_unit", "_epoch"];
	private _group = group _unit;
	private _leader = leader _unit;
	private _anchor = _unit;
	if (_unit != _leader) then {
		private _fl = formationLeader _unit;
		_anchor = [_leader, _fl] select (!isNull _fl && { alive _fl } && { _fl != _unit } && { group _fl == _group });
	};
	private _quiet = [_unit] call bcombat_fnc_cover_quiet_window;
	private _cap = [bcombat_cover_hold_max_anchor, bcombat_halt_hold_max select (_unit == _leader)] select (_epoch >= 0);
	private _wp = _group call bcombat_fnc_group_get_waypoint;
	private _episode = createHashMapFromArray [
		["duty", [_group, _leader, _anchor, false, currentWaypoint _group, count waypoints _group, _wp]],
		["area", [_unit, [_unit] call bcombat_fnc_position_origin] call bcombat_fnc_position_area],
		["legs", 0], ["history", +(_unit getVariable ["bcombat_position_history", []])],
		["limits", [time + _quiet, time + _cap, _quiet, [-1, _unit distance2D _anchor] select (_anchor != _unit)]],
		["anchorAt", getPosATL _anchor], ["free", true]
	];
	(([_unit] call bcombat_fnc_owner_record) get "cover") set ["episode", _episode];
	_episode
};

// The same comparison for a free rifleman where Halt Cover could move him. Runs in the maintenance pass before
// chase and Halt, so neither takes the slot without this choice. Returns "position" when a trip was admitted.
bcombat_fnc_position_free_try = {
	if (canSuspend) exitWith { [bcombat_fnc_position_free_try, _this] call CBA_fnc_directCall };
	params ["_unit", "_enemy"];
	if (time < (_unit getVariable ["bcombat_position_next", -1])) exitWith { "" };
	// A record no task or hold carries any more is spent.
	private _record = _unit getVariable "bcombat_owner";
	if (!isNil "_record" && { "episode" in (_record get "cover") } && { !("move" in (_record get "claims")) }
		&& { !([_unit] call bcombat_fnc_has_task) }) then {
		(_record get "cover") deleteAt "episode";
		[_unit, _record] call bcombat_fnc_owner_compact;
	};
	if (!([_unit] call bcombat_fnc_position_free_permitted)
		|| { time - (_unit getVariable ["bcombat_fire_time", -1e6]) < 2 }
		|| { time - (_unit getVariable ["bcombat_suppression_time", -1e6]) < 2 }) exitWith { "" };
	private _level = _unit getVariable ["bcombat_suppression_level", 0];
	if (_level > 25) exitWith { "" };
	private _raw = [];
	private _target = [_unit, _enemy, _raw] call bcombat_fnc_initiative_target;
	if (isNull _target || { captive _target } || { !([_unit, _target] call bcombat_fnc_is_enemy) }
		|| { [_unit, _target] call bcombat_fnc_is_target_ignored }
		|| { !([_unit, _target] call bcombat_fnc_initiative_burst_allowed_at) }) exitWith { "" };
	private _fix = [_unit, _target, _raw] call bcombat_fnc_position_evidence;
	if (_fix isEqualTo []) exitWith { "" };
	_fix params ["_age", "_point", "_error", "_seen"];
	private _dist = _unit distance2D _point;
	if (_age >= bcombat_position_fix_age || { _error > 2 } || { _dist < bcombat_halt_min_distance }
		|| { _dist > ([_unit] call bcombat_fnc_weapon_max_range) }) exitWith { "" };
	private _bold = [_unit] call bcombat_fnc_initiative_disposition;
	_unit setVariable ["bcombat_position_next", time + 2.5 + (1 - _bold)];
	// A clear eye line keeps him where he is: the engine and initiative engage from here.
	if (([_unit, "VIEW", _target] checkVisibility [eyePos _unit, _point]) > bcombat_visibility_threshold) exitWith { "" };
	private _stance = [_unit] call bcombat_fnc_stance_get;
	private _rises = ([_unit, _target, _raw, _point, _stance] call bcombat_fnc_cover_rises) select 2;
	([false, _level, _bold, _age, _rises, false] call bcombat_fnc_opening_choice) params ["", "_options"];
	([group _unit] call bcombat_fnc_group_halt_state) params ["", "_epoch"];
	private _probe = createHashMapFromArray [
		["area", [_unit, [_unit] call bcombat_fnc_position_origin] call bcombat_fnc_position_area],
		["history", _unit getVariable ["bcombat_position_history", []]]
	];
	private _best = ([_options] call bcombat_fnc_utility_best) select 1;
	private _recover = [_level, _bold] call bcombat_fnc_position_recover;
	private _reach = [_age, _best, _level, _recover, [_unit] call bcombat_fnc_position_start] call bcombat_fnc_position_reach;
	private _stats = createHashMap;
	if (_reach > 0) then {
		[_unit, _target, _point, _age, _probe, _options, _reach, _level, _stats, _recover] call bcombat_fnc_position_moves;
	};
	private _winner = [_options] call bcombat_fnc_utility_best;
	private _last = [time, _age, _level, _reach > 0, _options apply { _x select [0, 2] }, _winner select 0, _reach, _stats];
	_unit setVariable ["bcombat_position_review", _last];
	[{ format ["position free unit=%1 target=%2 decision=%3", _unit, _target, _last] }, 30] call bcombat_fnc_debug;
	// A winning rise is left to the ordinary initiative lull, which fires from one step up.
	if ((_winner select 0) != "position") exitWith { "" };
	private _cover = _winner select 2;
	(_cover select 3) set ["fixSeen", _seen];
	private _episode = [_unit, _epoch] call bcombat_fnc_position_open;
	if !([_unit, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_initiative, [_cover, _target, "position", _epoch]] call bcombat_fnc_task_set) exitWith {
		private _now = _unit getVariable "bcombat_owner";
		if (!isNil "_now" && { ((_now get "cover") getOrDefault ["episode", createHashMap]) isEqualRef _episode }) then {
			(_now get "cover") deleteAt "episode";
			[_unit, _now] call bcombat_fnc_owner_compact;
		};
		""
	};
	[_unit, _cover select 0, 6, true] call bcombat_fnc_cover_blacklist_add;
	"position"
};

// ---------- Executor checks ----------

// Recheck the moving parts at first issue. A replacement, renewed fire or a newer sighting elsewhere leaves the
// earlier STOP, or the free soldier, with its original owner.
bcombat_fnc_position_launch = {
	params ["_unit", "_target", "_cover"];
	private _episode = [_unit, "episode", createHashMap] call bcombat_fnc_cover_field;
	private _pos = _cover select 0;
	private _permitted = if (([_unit] call bcombat_fnc_cover_hold) isNotEqualTo []) then {
		[_unit, _target, _episode, _pos] call bcombat_fnc_position_permitted
	} else {
		_episode getOrDefault ["free", false] && { [_unit, true] call bcombat_fnc_position_free_permitted }
			&& { [_unit, _episode] call bcombat_fnc_position_intact } && { _pos inArea (_episode get "area") }
	};
	if (!_permitted
		|| { time + 4 >= ((_episode get "limits") select 1) }
		|| { (_unit getVariable ["bcombat_suppression_level", 0]) > 25 }
		|| { time - (_unit getVariable ["bcombat_suppression_time", -1e6]) < 2 }
		|| { [_unit, _target] call bcombat_fnc_is_target_ignored }) exitWith { false };
	private _meta = _cover select 3;
	private _fix = [_unit, _target] call bcombat_fnc_position_evidence;
	// The same sighting, or a newer one near the point the choice was made against.
	_fix isNotEqualTo [] && { (_fix select 0) < bcombat_position_fix_age }
		&& { (_fix select 1) distance2D (_meta get "threatASL") < 2 }
		&& { (_fix select 3) + 0.5 >= (_meta getOrDefault ["fixSeen", -1]) }
};

// Give the selected opening a prompt chance before the next maintenance
// sweep. This wake-up carries no authority past its exact local landing.
bcombat_fnc_position_landing = {
	params ["_unit", "_hold", "_target"];
	if (!local _unit || { !([_unit] call bcombat_fnc_is_ai_unit) } || { [_unit] call bcombat_fnc_has_task }
		|| { !(([_unit] call bcombat_fnc_cover_hold) isEqualRef _hold) }) exitWith {};
	[_unit] call bcombat_fnc_task_rejoin;
	if (([_unit] call bcombat_fnc_cover_hold) isEqualRef _hold) then {
		[_unit, _target, true] call bcombat_fnc_initiative_try;
	};
};
