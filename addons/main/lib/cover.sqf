// ----------------------------------------
// bCombat Library: cover.sqf
// ----------------------------------------
// Threat-directional cover solver, occlusion-scored building cover,
// and atomic floor-aware spatial cover reservations.

// Every finalist keeps its protection. A verified firing opportunity adds 15 points,
// reduced by the 10 points full-height protection already received.
bcombat_cover_fight_full_discount = 10;
bcombat_cover_fight_engage_bonus = 15;
// At most this many finalists get the engage check (a FIRE ray and a VIEW check per stance).
bcombat_cover_fight_finalists = 4;
// Dev Cover. A place from which he can work an edge is still a blind
// place for the stance resolver. Only a confirmed opportunity earns points.
bcombat_cover_corner_worth = true;
bcombat_cover_end_spots = true;
bcombat_cover_corner_fire = false;
bcombat_cover_corner_fire_share = 0.6;
bcombat_cover_corner_finalists = 2;
bcombat_cover_corner_bonus = 8;
bcombat_cover_lane_bonus = 5;
// A pass this close (m) or closer, or of unknown distance, is a close crack: the soldier evades.
bcombat_cover_fight_min_pass = 3;
// A non-enemy soldier within this width (m) of the first stretch of the line of fire rules a fight spot out.
bcombat_cover_fight_lane_width = 1.5;
bcombat_cover_fight_lane_length = 50;
// Only someone within this height (m) of the spot's floor counts: a squadmate on the street below a first-floor
// window is not in that window's line of fire.
bcombat_cover_fight_lane_height = 2;
// Under fire, a formation member's spot costs this many points per metre it lies farther than
// bcombat_cover_slot_free from the member's formation slot (bcombat_fnc_cover_slot_anchor). A tie-breaker toward the
// squad, not a leash: a much better spot far out still wins.
bcombat_cover_slot_weight = 0.25;
bcombat_cover_slot_free = 8;

// The intent of a cover move that answers incoming fire. "fight" only under loose fire from a threat the soldier can
// place: not a hit, the pass measured more than bcombat_cover_fight_min_pass away, suppression at most 25 (the cover
// hold's line for badly suppressed) and free to fire. bCombat's own line-of-fire lock does not count: a new spot with its
// own clear lane is the answer to it. Anything else keeps "evade", a pass of unknown distance included.
bcombat_fnc_cover_reactive_intent = {
	params ["_unit", "_hasAnchor", ["_proximity", -1], ["_trigger", ""], ["_suppression", -1]];
	if (_suppression < 0) then { _suppression = _unit getVariable ["bcombat_suppression_level", 0]; };

	if (
		_hasAnchor
		&& { _trigger != "hit" }
		&& { _proximity > bcombat_cover_fight_min_pass }
		&& { _suppression <= 25 }
		&& { [_unit] call bcombat_fnc_may_open_fire }
		&& { !([_unit] call bcombat_fnc_fire_locked_by_mission) }
	) exitWith { "fight" };
	"evade"
};

// Where people stand who must not be in a fight spot's line of fire, as 2D ASL positions: every living non-enemy
// soldier (any group, civilians included) within _range of _unit, and where groupmates now moving to cover are
// heading (their reservations). One query per solve; the lane test itself is plain geometry.
bcombat_fnc_cover_lane_blockers = {
	params ["_unit", "_range", "_reservations"];

	private _blockers = [];
	{
		if (_x != _unit && { alive _x } && { !([_unit, _x] call bcombat_fnc_is_enemy) }) then {
			_blockers pushBack (getPosASL _x);
		};
	} forEach (_unit nearEntities ["CAManBase", _range]);
	{
		_x params ["_posASL", "", ["_owner", objNull]];
		if (
			!isNull _owner && { _owner != _unit }
			&& { ([_owner] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover" }
		) then {
			_blockers pushBack _posASL;
		};
	} forEach _reservations;
	_blockers
};

// True when one of _blockers stands in the first stretch of the line of fire from _posASL toward _threatASL: more
// than 1 m out, within bcombat_cover_fight_lane_length, within bcombat_cover_fight_lane_width of the line and within
// bcombat_cover_fight_lane_height of the spot's floor.
bcombat_fnc_cover_lane_blocked = {
	params ["_posASL", "_threatASL", "_blockers"];

	private _dir = _threatASL vectorDiff _posASL;
	_dir set [2, 0];
	private _len = (vectorMagnitude _dir) min bcombat_cover_fight_lane_length;
	if (_len < 1) exitWith { false };
	_dir = vectorNormalized _dir;
	(_blockers findIf {
		private _rel = _x vectorDiff _posASL;
		private _dz = abs (_rel select 2);
		_rel set [2, 0];
		private _along = _rel vectorDotProduct _dir;
		_dz <= bcombat_cover_fight_lane_height
			&& { _along > 1 }
			&& { _along < _len }
			&& { (vectorMagnitude (_rel vectorDiff (_dir vectorMultiply _along))) < bcombat_cover_fight_lane_width }
	}) >= 0
};

// Height a voluntary move must protect without asking for a new posture.
bcombat_fnc_cover_body_height = {
	params ["_stance"];
	switch (_stance) do {
		case "PRONE": { 0.35 };
		case "CROUCH": { 1.0 };
		default { 1.45 };
	}
};

// Probes for occupiable hard cover at one height. Terrain can protect without a nearby object.
bcombat_fnc_close_cover_probe = {
	params ["_baseASL", "_height", "_threatASL", "_unit", "_enemy"];

	private _probe = _baseASL vectorAdd [0, 0, _height];
	([_threatASL, _probe, _unit, _enemy] call bcombat_fnc_hard_occlusion_hit) params ["_blocked", "_hitPos", "_hitObj"];
	if (!_blocked) exitWith { [false, objNull, -1] };
	if (isNull _hitObj) exitWith { [true, objNull, 0] };

	private _hitDist = _baseASL distance2D _hitPos;
	if (_hitDist <= 3) exitWith { [true, _hitObj, _hitDist] };

	private _insideHouse = false;
	if (_hitObj isKindOf "House") then {
		(boundingBoxReal _hitObj) params ["_mn", "_mx"];
		private _rel = _hitObj worldToModel (ASLToAGL _baseASL);
		_insideHouse =
			(_rel select 0) >= (_mn select 0) && { (_rel select 0) <= (_mx select 0) }
			&& { (_rel select 1) >= (_mn select 1) } && { (_rel select 1) <= (_mx select 1) }
			&& { (_rel select 2) >= ((_mn select 2) - 0.5) } && { (_rel select 2) <= (_mx select 2) };
	};
	[_insideHouse, [objNull, _hitObj] select _insideHouse, _hitDist]
};

// Returns [_inHardCover, _fullHeight, _coverObj, _hitDist].
bcombat_fnc_unit_in_cover = {
	params [
		["_unit", objNull, [objNull]],
		["_threatASL", [], [[]]],
		["_enemy", objNull, [objNull]]
	];

	if (isNull _unit || { _threatASL isEqualTo [] }) exitWith { [false, false, objNull, -1] };

	private _baseASL = getPosASL _unit;
	([_baseASL, 0.60, _threatASL, _unit, _enemy] call bcombat_fnc_close_cover_probe) params ["_blockedLow", "_hitObj", "_hitDist"];
	if (!_blockedLow) exitWith { [false, false, objNull, _hitDist] };

	private _fullHeight = [_threatASL, _baseASL vectorAdd [0, 0, 1.35], _unit, _enemy] call bcombat_fnc_is_hard_occluded;
	[true, _fullHeight, _hitObj, _hitDist]
};

// A free soldier can be screened beyond close cover while still seeing round an
// edge. This local limit is only for evidence of use, never arrival or a hold.
bcombat_cover_opening_range = 8;

// Actual torso samples for Halt. A vertical offset estimates what a rise
// could give up. Never treat a projected sample as an observed opening.
bcombat_fnc_torso_screen_hits = {
	params ["_unit", "_enemy", "_point", ["_offsetZ", 0]];
	private _hits = [];
	{
		private _offset = _unit selectionPosition [_x, "HitPoints"];
		if (_offset isEqualTo [0, 0, 0]) exitWith {};
		private _body = _unit modelToWorldWorld _offset;
		if (_offsetZ != 0) then { _body set [2, (_body select 2) + _offsetZ]; };
		([_point, _body, _unit, _enemy] call bcombat_fnc_hard_occlusion_hit) params ["_hit", "_pos"];
		// A terrain fallback with no measured intersection cannot establish proximity.
		private _distance = if (_hit) then { _body distance2D _pos } else { -1 };
		_hits pushBack _distance;
	} forEach ["pelvis", "spine2", "spine3"];
	_hits
};

// Returns [reason, VIEW or -1 if unmeasured, torso hit distances (-1 for a miss)].
// No scan, true target position, pose change or assumption of a safe firing lane.
bcombat_fnc_cover_opening = {
	params ["_unit", "_enemy", "_raw", "_point", "_lowHit"];
	if (_lowHit <= 0 || { _lowHit > bcombat_cover_opening_range }) exitWith { ["no local low screen", -1, []] };
	if (([_unit, _raw, time] call bcombat_fnc_sight_fix) isEqualTo []) exitWith { ["no fresh personal fix", -1, []] };
	private _view = [_unit, "VIEW", _enemy] checkVisibility [eyePos _unit, _point];
	if (_view <= bcombat_visibility_threshold) exitWith { ["blocked view", _view, []] };

	private _hits = [_unit, _enemy, _point] call bcombat_fnc_torso_screen_hits;
	if (count _hits < 3) exitWith { ["unknown torso", _view, _hits] };
	if (_hits findIf { _x <= 0 || { _x > bcombat_cover_opening_range } } >= 0) exitWith { ["incomplete screen", _view, _hits] };
	["working", _view, _hits]
};

// A personal estimate can justify looking even after sight_fix expired.
// Danger, group knowledge and hypothetical sight cannot refresh its clock.
bcombat_fnc_opening_age = {
	params ["_unit", "_raw"];
	_raw params ["", "_personal", "_seen", "", "_side", "_error", "", "_ignored"];
	private _age = time - _seen;
	if (!_personal || { _ignored } || { _seen <= 0 } || { _side == sideUnknown }
		|| { side _unit getFriend _side >= 0.6 }
		|| { _age < 0 || { _age >= bcombat_initiative_memory_seconds } }
		|| { _error < 0 || { _error > 2 } }) exitWith { -1 };

	_age
};

// Return [eye line to estimate, personal age, feasible rises and leans with screening, probe bound].
bcombat_fnc_cover_rises = {
	params ["_unit", "_enemy", "_raw", "_point", "_stance"];
	private _age = [_unit, _raw] call bcombat_fnc_opening_age;
	if (_age < 0) exitWith { [false, -1, [], 0] };
	private _view = [_unit, "VIEW", _enemy];
	if (_view checkVisibility [eyePos _unit, _point] > bcombat_visibility_threshold) exitWith {
		[true, _age, [], 1]
	};
	private _base = getPosASL _unit;
	private _probes = 1;
	private _rises = [];
	private _screen = -1;
	private _eyeNow = (bcombat_stance_heights get _stance) select 1;
	private _countScreen = {
		private _hits = [_unit, _enemy, _point, _this] call bcombat_fnc_torso_screen_hits;
		_probes = _probes + 3;
		if (count _hits < 3) exitWith { -1 };
		{ _x > 0 && { _x <= bcombat_cover_opening_range } } count _hits
	};
	{
		_x params ["_pose", "_muzzle", "_eye"];
		if (_pose == _stance) then { continue };
		_probes = _probes + 1;
		if !([_unit, _point, _muzzle, _enemy, bcombat_cover_opening_range] call bcombat_fnc_muzzle_probe_clear) then { continue };
		_probes = _probes + 1;
		if (_view checkVisibility [_base vectorAdd [0, 0, _eye], _point] <= bcombat_visibility_threshold) then { continue };
		// Only pay for body rays once the new pose can actually help.
		if (_screen < 0) then { _screen = 0 call _countScreen; };
		private _projected = (_eye - _eyeNow) call _countScreen;
		_rises pushBack [_pose, _screen, _projected];
	} forEach ([_unit] call bcombat_fnc_cover_peek_stances);
	// A lean keeps the kneel and moves the eye and body sideways (lib/lean.sqf).
	([_unit, _enemy, _point, _stance, _screen, _age] call bcombat_fnc_cover_leans) params ["_leans", "_leanProbes"];
	_probes = _probes + _leanProbes;
	if (_leans isNotEqualTo [] && { _screen < 0 }) then {
		_screen = 0 call _countScreen;
		{ _x set [1, _screen]; } forEach _leans;
	};
	_rises append _leans;
	[false, _age, _rises, _probes]
};

// Incoming moves require hard protection at the destination itself.
bcombat_fnc_cover_destination_protected = {
	params ["_posASL", "_height", "_threatASL", "_unit", "_enemy", "_requireClose"];

	if (_requireClose) exitWith {
		([_posASL, _height, _threatASL, _unit, _enemy] call bcombat_fnc_close_cover_probe) select 0
	};
	[_threatASL, _posASL vectorAdd [0, 0, _height], _unit, _enemy] call bcombat_fnc_is_hard_occluded
};

// The slot cost of a candidate at _pos (2D), for a search with formation slot _formSlot ([] for none):
// bcombat_cover_slot_weight per metre past bcombat_cover_slot_free. A plain term of bcombat_fnc_cover_score.
bcombat_fnc_cover_slot_cost = {
	params ["_pos", "_formSlot"];
	if (_formSlot isEqualTo []) exitWith { 0 };
	bcombat_cover_slot_weight * (((_pos distance2D _formSlot) - bcombat_cover_slot_free) max 0)
};

// The direction term's constants. With advance drive d (0-1, bcombat_fnc_cover_drive), the cost per
// metre a candidate lies closer to the threat is scaled by (1 - d); along the soldier's heading, a candidate earns
// d * bcombat_cover_forward_weight per metre gained (up to bcombat_cover_forward_cap metres) and costs
// d * bcombat_cover_back_weight per metre lost. At d = 0 the term is the old "-2 per metre closer".
bcombat_cover_soft = 18;
bcombat_cover_hard_low = 45;
bcombat_cover_hard_full = 55;
bcombat_cover_approach_bonus = 8;
bcombat_cover_closer_weight = 2.0;
bcombat_cover_forward_weight = 1.0;
bcombat_cover_forward_cap = 10;
bcombat_cover_back_weight = 1.5;

// Unified utility score shared across outdoor hard/soft cover, building slots, and terrain defilade: the sum of named
// terms. _ctx is the search context [_formSlot, _drive, _headASL] ([] for none): the formation slot for the slot cost,
// and the advance drive with the heading it pulls toward for the direction term. Pass a
// hashmap as _terms to receive each term by name (for the decision log; bcombat_fnc_find_cover_pos fills the winner's).
// A term too costly for every candidate belongs in find_cover_pos's finalist stage: the path term
// (bcombat_fnc_cover_path_term) is one.
bcombat_fnc_cover_score = {
	params [
		"_unitASL",
		"_candASL",
		"_threatASL",
		"_hasAnchor",
		"_class",
		"_heightClass",
		["_isBuilding", false],
		["_extraBonus", 0],
		["_incoming", false],
		["_ctx", []],
		["_terms", 0]
	];
	_ctx params [["_formSlot", []], ["_drive", 0], ["_headASL", []]];

	private _base = if (_class == "hard") then {
		[bcombat_cover_hard_low, bcombat_cover_hard_full] select (_heightClass == "full")
	} else {
		bcombat_cover_soft
	};
	private _travelDist = _unitASL distance2D _candASL;
	private _deltaZ = abs ((_candASL select 2) - (_unitASL select 2));
	private _verticalWeight = [0.5, 4.0] select _isBuilding;
	private _advanceDist = if (_hasAnchor) then {
		((_unitASL distance2D _threatASL) - (_candASL distance2D _threatASL)) max 0
	} else {
		0
	};
	private _direction = -bcombat_cover_closer_weight * (1 - _drive) * _advanceDist;
	if (_drive > 0 && { _headASL isNotEqualTo [] }) then {
		private _progress = (_unitASL distance2D _headASL) - (_candASL distance2D _headASL);
		_direction = _direction + _drive * ([
			bcombat_cover_back_weight * _progress,
			bcombat_cover_forward_weight * (_progress min bcombat_cover_forward_cap)
		] select (_progress > 0));
	};

	private _extraExposure = if (_incoming) then { 1.5 * ((_travelDist - 14) max 0) } else { 0 };
	private _vertical = _verticalWeight * _deltaZ;
	private _slot = [_candASL, _formSlot] call bcombat_fnc_cover_slot_cost;
	if !(_terms isEqualType 0) then {
		private _values = [_base, _extraBonus, -_travelDist, -_extraExposure, _direction, -_vertical, -_slot];
		if (_terms isEqualType []) then {
			_terms append _values;
		} else {
			[_values, _terms] call bcombat_fnc_cover_terms;
		};
	};
	_base + _extraBonus - _travelDist - _extraExposure + _direction - _vertical - _slot
};

// Keep the cheap terms compact through the geometry loops. Expand only the shortlist.
bcombat_fnc_cover_terms = {
	params ["_values", ["_terms", createHashMap]];
	{ _terms set [_x, _values select _forEachIndex]; } forEach ["base", "bonus", "travel", "exposure", "direction", "vertical", "slot"];
	_terms
};

// The path term: how sheltered the run to a spot is. The travel term prices every metre as if run in the open; the path
// term gives back bcombat_cover_path_shelter points for each metre of the run hidden from the threat by hard cover, so
// a run behind a wall scores better than the same run across open ground, which scores as before. Where a run ends,
// nearer the threat or not, is the direction term's. Too costly for every candidate (a ray per sample), so
// bcombat_fnc_find_cover_pos prices its best few finalists only (bcombat_cover_path_finalists). A run shorter than
// bcombat_cover_path_min is not priced: the outdoor evaluator's sheltered-approach bonus covers its last metre.
// The give-back never exceeds the travel term, but with an advance drive a sheltered forward run can net a few points
// (at most bcombat_cover_forward_cap x bcombat_cover_path_shelter) above the protection and arrival bonuses.
bcombat_cover_path_shelter = 0.6;
bcombat_cover_path_min = 3;
bcombat_cover_path_step = 4;
bcombat_cover_path_samples = 6;
// A soldier runs to cover standing (task_move_to_cover's stance), so a low wall does not shelter the run.
bcombat_cover_path_height = 1.2;
bcombat_cover_path_finalists = 4;

// [path term, exposed metres] of the straight run from _unitASL to _candASL against the perceived threat at
// _threatASL: one sample every bcombat_cover_path_step m or so (at most bcombat_cover_path_samples), each standing for
// its share of the run, tested for hard cover toward the threat at bcombat_cover_path_height. The straight line
// misjudges a run that must go round an obstacle (the engine's path bends where this one does not).
bcombat_fnc_cover_path_term = {
	params ["_unitASL", "_candASL", "_threatASL", "_unit", "_enemy", ["_includeShort",false]];

	private _len = _unitASL distance2D _candASL;
	if (_len <= 0 || { !_includeShort && { _len < bcombat_cover_path_min } }) exitWith { [0, 0] };
	private _n = (ceil (_len / bcombat_cover_path_step)) min bcombat_cover_path_samples;
	private _share = _len / _n;
	private _run = _candASL vectorDiff _unitASL;
	private _sheltered = 0;
	for "_i" from 0 to (_n - 1) do {
		private _ptASL = _unitASL vectorAdd (_run vectorMultiply ((_i + 0.5) / _n));
		// Above the line between the two floors, or the ground where that line dips under it.
		_ptASL set [2, ((_ptASL select 2) max (getTerrainHeightASL _ptASL)) + bcombat_cover_path_height];
		if ([_threatASL, _ptASL, _unit, _enemy] call bcombat_fnc_is_hard_occluded) then { _sheltered = _sheltered + _share; };
	};
	[bcombat_cover_path_shelter * _sheltered, _len - _sheltered]
};

// Atomic purge of expired or dead/remote-owner spatial reservations on a group.
// A remote place can read the same valid claims without maintaining the list.
// Storage format: [[_posASL, _expiryTime, _ownerUnit], ...]
bcombat_fnc_cover_blacklist_purge = {
	private _target = if (_this isEqualType []) then { _this param [0, grpNull] } else { _this };
	private _write = !(_this isEqualType []) || { _this param [1, true] };
	private _grp = if (_target isEqualType grpNull) then { _target } else { group _target };

	if (isNull _grp) exitWith { [] };

	private _result = [];
	isNil {
		private _now = time;
		private _array = _grp getVariable ["bcombat_cover_blacklist", []];
		if (_array isNotEqualTo []) then {
			private _filtered = [];
			{
				if (_x isEqualType [] && { count _x >= 2 }) then {
					_x params ["_posASL", "_expiry", ["_owner", objNull]];
					private _ownerValid = isNull _owner || { alive _owner && { local _owner } && { group _owner == _grp } };
					if (_expiry >= _now && { _ownerValid } && { _posASL isEqualType [] } && { count _posASL >= 3 }) then {
						_filtered pushBack [_posASL, _expiry, _owner];
					};
				};
			} forEach _array;
			if (_write) then { _grp setVariable ["bcombat_cover_blacklist", _filtered]; };
			_result = _filtered;
		};
	};

	_result
};

// Atomically registers a floor-aware 3D ASL reservation for a unit (replacing any prior reservation owned by that unit).
// Accepts _posAGL (matching buildingPos / find_cover_pos[0]) and stores ASL internally.
// A held peek adds its temporary footprint alongside the original reservation.
bcombat_fnc_cover_blacklist_add = {
	params ["_unitOrGroup", "_posAGL", ["_ttl", 25, [0]], ["_retain", false]];

	private _owner = if (_unitOrGroup isEqualType objNull) then { _unitOrGroup } else { objNull };
	private _grp = if (_unitOrGroup isEqualType grpNull) then { _unitOrGroup } else { group _unitOrGroup };
	if (isNull _grp || { !(_posAGL isEqualType []) } || { count _posAGL < 2 }) exitWith { [] };

	private _posASL = AGLToASL _posAGL;
	private _result = [];
	isNil {
		private _array = [_grp] call bcombat_fnc_cover_blacklist_purge;
		if (!isNull _owner && { !_retain }) then {
			_array = _array select { (_x param [2, objNull]) != _owner };
		};
		_array pushBack [_posASL, time + _ttl, _owner];
		_grp setVariable ["bcombat_cover_blacklist", _array];
		_result = _array;
	};

	_result
};

// Atomically releases any active cover reservation owned by _unit, or with _onlyASL only the one at that position.
bcombat_fnc_cover_blacklist_release = {
	params [["_unit", objNull, [objNull]], ["_onlyASL", [], [[]]]];

	if (isNull _unit) exitWith {};
	private _grp = group _unit;
	if (isNull _grp) exitWith {};

	isNil {
		private _array = _grp getVariable ["bcombat_cover_blacklist", []];
		if (_array isNotEqualTo []) then {
			private _filtered = _array select {
				(_x param [2, objNull]) != _unit
					|| { _onlyASL isNotEqualTo [] && { ((_x select 0) distanceSqr _onlyASL) > 0.01 } }
			};
			if (count _filtered != count _array) then {
				_grp setVariable ["bcombat_cover_blacklist", _filtered];
			};
		};
	};
};

// True when any active group reservation sits within 3D distanceSqr < 3.0 (~1.73m, separating stacked floors).
bcombat_fnc_cover_is_reserved = {
	params ["_grp", "_posASL", "_reservations"];

	if (isNil "_reservations") then {
		_reservations = [_grp] call bcombat_fnc_cover_blacklist_purge;
	};
	(_reservations findIf { (_posASL distanceSqr (_x select 0)) < 3.0 }) >= 0
};

// True when another living soldier physically occupies the 3D position (respecting separate building floors).
bcombat_fnc_cover_is_occupied = {
	params ["_posASL", ["_ignoreUnit", objNull, [objNull]]];

	private _posAGL = ASLToAGL _posASL;
	((_posAGL nearEntities ["CAManBase", 2.0]) findIf {
		_x != _ignoreUnit
			&& { alive _x }
			&& { (_posASL distanceSqr (getPosASL _x)) < 2.25 }
	}) >= 0
};

// Verifies standing space at _posASL is clear of overlapping solid GEOM obstacles within soldier radius (0.45m).
bcombat_fnc_cover_pos_clear = {
	params ["_posASL", ["_ignoreUnit", objNull, [objNull]]];

	private _x = _posASL select 0;
	private _y = _posASL select 1;
	private _z = (_posASL select 2) + 0.60;
	private _clear = true;

	{
		_x params ["_a", "_b"];
		private _hits = lineIntersectsSurfaces [_a, _b, _ignoreUnit, objNull, true, 4, "GEOM", "NONE"];
		if ((_hits findIf {
			private _o = _x select 2;
			private _p = _x select 3;
			(!isNull _o || { !isNull _p })
				&& { !(_o isKindOf "CAManBase") && { !(_p isKindOf "CAManBase") } }
		}) >= 0) exitWith {
			_clear = false;
		};
	} forEach [
		[[_x - 0.45, _y, _z], [_x + 0.45, _y, _z]],
		[[_x, _y - 0.45, _z], [_x, _y + 0.45, _z]]
	];

	_clear
};

// Internal scored evaluator for enterable House buildingPos slots.
// Returns nil or [_bestPosAGL, _bestScore, _bestHeightClass, _bestLow], where _bestLow is the best "low" slot (one
// the threat could see a standing soldier at, such as a window) as [_posAGL, _score], or [] when there is none.
bcombat_fnc_building_position_eval = {
	params [
		["_building", objNull, [objNull]],
		["_unit", objNull, [objNull]],
		["_enemy", objNull, [objNull]],
		["_area", [], [[]]],
		["_threatInfo", [], [[]]],
		["_reservations", [], [[]]],
		["_maxTravel", 0, [0]],
		["_ctx", [], [[]]]
	];

	if (isNull _building || { isNull _unit }) exitWith { nil };

	private _positions = _building buildingPos -1;
	if (_positions isEqualTo []) exitWith { nil };

	if (_threatInfo isEqualTo []) then {
		_threatInfo = [_unit, _enemy] call bcombat_fnc_get_threat_anchor;
	};
	_threatInfo params ["_hasAnchor", "_threatASL"];

	private _grp = group _unit;
	private _unitASL = getPosASL _unit;
	private _bestScore = 0;
	private _bestResult = nil;
	private _bestLow = [];

	{
		private _slotAGL = _x;
		if (_area isNotEqualTo [] && { !(_slotAGL inArea _area) }) then { continue; };

		private _slotASL = AGLToASL _slotAGL;
		private _travelSqr = _unitASL distanceSqr _slotASL;
		if (_travelSqr < 1.44 || { _maxTravel > 0 && { _travelSqr > _maxTravel ^ 2 } }) then { continue; };
		if ([_grp, _slotASL, _reservations] call bcombat_fnc_cover_is_reserved) then { continue; };
		if ([_slotASL, _unit] call bcombat_fnc_cover_is_occupied) then { continue; };

		private _heightClass = "full";
		private _extraBonus = 0;

		if (_hasAnchor) then {
			if !([_slotASL, 0.85, _threatASL, _unit, _enemy, _maxTravel > 0] call bcombat_fnc_cover_destination_protected) then { continue; };
			private _hardHigh = [_slotASL, 1.35, _threatASL, _unit, _enemy, _maxTravel > 0] call bcombat_fnc_cover_destination_protected;
			_heightClass = ["low", "full"] select _hardHigh;
		} else {
			// Without a known threat direction, prefer roofed interior rooms over open balconies/rooftops.
			private _roofHits = lineIntersectsSurfaces [
				[_slotASL select 0, _slotASL select 1, (_slotASL select 2) + 0.5],
				[_slotASL select 0, _slotASL select 1, (_slotASL select 2) + 6.0],
				_unit,
				objNull,
				true,
				1,
				"FIRE",
				"NONE"
			];
			if (_roofHits isNotEqualTo []) then { _extraBonus = 10; };
		};

		private _parts = [];
		private _score = [_unitASL, _slotASL, _threatASL, _hasAnchor, "hard", _heightClass, true, _extraBonus, _maxTravel > 0, _ctx, _parts] call bcombat_fnc_cover_score;
		if (_score > _bestScore) then {
			_bestScore = _score;
			_bestResult = [_slotAGL, _score, _heightClass, _parts];
		};
		if (_heightClass == "low" && { _score > (_bestLow param [1, 0]) }) then {
			_bestLow = [_slotAGL, _score, _parts];
		};
	} forEach _positions;

	if (isNil "_bestResult") exitWith { nil };
	_bestResult insert [3, [_bestLow]];
	_bestResult
};

// Public building cover query (preserves legacy return: best _posAGL or nil).
bcombat_fnc_building_position = {
	params [
		["_building", objNull, [objNull]],
		["_unit", objNull, [objNull]],
		["_enemy", objNull, [objNull]],
		["_area", [], [[]]]
	];

	private _reservations = [group _unit] call bcombat_fnc_cover_blacklist_purge;
	private _eval = [_building, _unit, _enemy, _area, [], _reservations] call bcombat_fnc_building_position_eval;
	if (isNil "_eval") exitWith { nil };
	_eval select 0
};

// The finalists for one outdoor obstacle, each [score, [posAGL, object, 2, meta]].
bcombat_fnc_cover_eval_outdoor = {
	params [
		"_obj",
		"_isHardSource",
		"_unit",
		"_enemy",
		"_unitASL",
		"_threatASL",
		"_hasAnchor",
		"_area",
		"_grp",
		"_reservations",
		["_maxTravel", 0],
		["_ctx", []], ["_slots", false], ["_ends", false]
	];

	if (isNull _obj) exitWith { [] };

	private _bbox = boundingBoxReal [_obj, "FireGeometry"];
	_bbox params ["_bMin", "_bMax"];
	private _dx = (_bMax select 0) - (_bMin select 0);
	private _dy = (_bMax select 1) - (_bMin select 1);
	private _dz = (_bMax select 2) - (_bMin select 2);

	if (_dx <= 0.01 || { _dy <= 0.01 } || { _dz <= 0.01 }) then {
		_bbox = boundingBoxReal _obj;
		_bbox params ["_vMin", "_vMax"];
		_bMin = _vMin;
		_bMax = _vMax;
		_dx = (_bMax select 0) - (_bMin select 0);
		_dy = (_bMax select 1) - (_bMin select 1);
		_dz = (_bMax select 2) - (_bMin select 2);
	};

	if (_dx <= 0.05 || { _dy <= 0.05 } || { _dz <= 0.05 }) exitWith { [] };

	private _cx = ((_bMin select 0) + (_bMax select 0)) * 0.5;
	private _cy = ((_bMin select 1) + (_bMax select 1)) * 0.5;
	private _hx = _dx * 0.5;
	private _hy = _dy * 0.5;
	private _minDim = _dx min _dy;
	private _maxDim = _dx max _dy;

	private _topASL = _obj modelToWorldWorld [_cx, _cy, _bMax select 2];
	private _botASL = _obj modelToWorldWorld [_cx, _cy, _bMin select 2];
	private _groundZ = getTerrainHeightASL _topASL;
	private _exposedHeight = (_topASL select 2) - _groundZ;
	private _bottomClearance = ((_botASL select 2) - _groundZ) max 0;

	if (_bottomClearance > 0.6 || { _exposedHeight < 0.65 } || { _exposedHeight >= 30 }) exitWith { [] };

	private _isElongated = _maxDim >= 2.0 && { (_maxDim / (_minDim max 0.05)) >= 2.0 };
	if (_isElongated && { _minDim < 0.12 }) exitWith { [] };
	if (!_isElongated && { _minDim < 0.30 || { _maxDim < 0.45 } }) exitWith { [] };

	// Check model path so vegetation bushes placed outside nearestTerrainObjects never get hard-cover credit.
	private _isBushModel = (toLower ((getModelInfo _obj) param [1, ""])) find "\bush\" >= 0;
	private _allowHard = _isHardSource && { !_isBushModel };
	if (!_hasAnchor && { !_allowHard }) exitWith { [] };

	// Generate candidate leeward ASL points (up to 3 slots for elongated walls / large rocks so squadmates can share cover).
	private _candidatePoints = [];
	private _tips = [];
	_ends = _ends && { _allowHard && { _hasAnchor } && { _maxDim >= 3 } && { _isElongated } };
	// A soldier walking in from beyond a wall's end stops up to a metre short of its destination, so a spot just inside
	// the end leaves it at the edge of the lee or in the open (seen in halt and cover-hold testing). Keep spots on a
	// long wall 1.5 m in from its ends.
	private _endMargin = [0.55, 1.5] select (_maxDim >= 5);
	// For long voluntary fire lanes sample the centre and both protected
	// ends as well as the approach. Keep reactive enumeration unchanged.
	private _addAngles = {
		params ["_axis","_middle","_extent"];
		{
			private _sample = _x;
			if ((_axis findIf { abs (_x - _sample) < 0.6 }) < 0) then { _axis pushBack _sample; };
		} forEach [_middle, _middle - _extent, _middle + _extent];
	};

	if (_isElongated) then {
		private _unitModel = _obj worldToModel (ASLToAGL _unitASL);
		private _threatModel = if (_hasAnchor) then { _obj worldToModel (ASLToAGL _threatASL) } else { [] };

		if (_dx >= _dy) then {
			private _inset = (_hx - _endMargin) max 0;
			private _anchorX = ((_unitModel select 0) max (_cx - _inset)) min (_cx + _inset);
			private _side = if (_hasAnchor) then {
				[1, -1] select ((_threatModel select 1) > _cy)
			} else {
				[-1, 1] select ((_unitModel select 1) >= _cy)
			};
			private _leeY = _cy + _side * (_hy + 0.85);
			if (_ends) then {
				_tips = ([_cx - _inset, _cx + _inset]) apply { _obj modelToWorldWorld [_x, _leeY, _bMin select 2] };
			};

			private _xs = [_anchorX];
			if (_maxDim >= 5 && { _slots isEqualType [] }) then { [_xs,_cx,_inset] call _addAngles; };
			if (_dx >= 3.0) then {
				{
					private _sx = (_x max (_cx - _inset)) min (_cx + _inset);
					if ((_xs findIf { abs (_x - _sx) < 0.8 }) == -1) then { _xs pushBack _sx; };
				} forEach [_anchorX + 2.0, _anchorX - 2.0];
			};

			{
				private _ptASL = _obj modelToWorldWorld [_x, _leeY, _bMin select 2];
				_ptASL set [2, getTerrainHeightASL _ptASL];
				_candidatePoints pushBack _ptASL;
			} forEach _xs;

			// Also consider stepping behind the far end when incoming fire runs along the wall's long axis.
			if (_hasAnchor) then {
				private _endSide = [1, -1] select ((_threatModel select 0) > _cx);
				private _endASL = _obj modelToWorldWorld [_cx + _endSide * (_hx + 0.85), _cy, _bMin select 2];
				_endASL set [2, getTerrainHeightASL _endASL];
				_candidatePoints pushBack _endASL;
			};
		} else {
			private _inset = (_hy - _endMargin) max 0;
			private _anchorY = ((_unitModel select 1) max (_cy - _inset)) min (_cy + _inset);
			private _side = if (_hasAnchor) then {
				[1, -1] select ((_threatModel select 0) > _cx)
			} else {
				[-1, 1] select ((_unitModel select 0) >= _cx)
			};
			private _leeX = _cx + _side * (_hx + 0.85);
			if (_ends) then {
				_tips = ([_cy - _inset, _cy + _inset]) apply { _obj modelToWorldWorld [_leeX, _x, _bMin select 2] };
			};

			private _ys = [_anchorY];
			if (_maxDim >= 5 && { _slots isEqualType [] }) then { [_ys,_cy,_inset] call _addAngles; };
			if (_dy >= 3.0) then {
				{
					private _sy = (_x max (_cy - _inset)) min (_cy + _inset);
					if ((_ys findIf { abs (_x - _sy) < 0.8 }) == -1) then { _ys pushBack _sy; };
				} forEach [_anchorY + 2.0, _anchorY - 2.0];
			};

			{
				private _ptASL = _obj modelToWorldWorld [_leeX, _x, _bMin select 2];
				_ptASL set [2, getTerrainHeightASL _ptASL];
				_candidatePoints pushBack _ptASL;
			} forEach _ys;

			if (_hasAnchor) then {
				private _endSide = [1, -1] select ((_threatModel select 1) > _cy);
				private _endASL = _obj modelToWorldWorld [_cx, _cy + _endSide * (_hy + 0.85), _bMin select 2];
				_endASL set [2, getTerrainHeightASL _endASL];
				_candidatePoints pushBack _endASL;
			};
		};
	} else {
		private _objCenterASL = _obj modelToWorldWorld [_cx, _cy, _bMin select 2];
		private _vec = if (_hasAnchor) then {
			[(_objCenterASL select 0) - (_threatASL select 0), (_objCenterASL select 1) - (_threatASL select 1), 0]
		} else {
			[(_unitASL select 0) - (_objCenterASL select 0), (_unitASL select 1) - (_objCenterASL select 1), 0]
		};
		if ((vectorMagnitude _vec) < 0.01) then { _vec = [1, 0, 0]; };
		private _baseDir = vectorNormalized _vec;

		private _angles = if (_maxDim >= 2.5) then { [0, 30, -30] } else { [0] };
		{
			private _ca = cos _x;
			private _sa = sin _x;
			private _bx = _baseDir select 0;
			private _by = _baseDir select 1;
			private _dir2D = [_bx * _ca - _by * _sa, _bx * _sa + _by * _ca, 0];

			private _p0 = _obj worldToModel (ASLToAGL _objCenterASL);
			private _p1 = _obj worldToModel (ASLToAGL (_objCenterASL vectorAdd _dir2D));
			private _ld = _p1 vectorDiff _p0;
			private _lx = abs (_ld select 0);
			private _ly = abs (_ld select 1);
			private _boxExit = if (_lx > 0.001 && { _ly > 0.001 }) then {
				(_hx / _lx) min (_hy / _ly)
			} else {
				if (_lx > 0.001) then { _hx / _lx } else { _hy / (_ly max 0.001) }
			};
			_boxExit = (_boxExit max 0.25) min 8.0;

			private _ptASL = _objCenterASL vectorAdd (_dir2D vectorMultiply (_boxExit + 0.85));
			_ptASL set [2, getTerrainHeightASL _ptASL];
			_candidatePoints pushBack _ptASL;
		} forEach _angles;
	};

	// Retain the old winner in its old order even where a new point
	// scores higher. The same point can already be among the ordinary samples.
	private _ordinary = count _candidatePoints;
	{
		_x set [2, getTerrainHeightASL _x];
		_candidatePoints pushBackUnique _x;
	} forEach _tips;
	private _bestScore = 0;
	private _bestCandidate = [];
	private _end = [];

	{
		private _candASL = _x;
		if (surfaceIsWater _candASL) then { continue; };
		if (((surfaceNormal _candASL) select 2) < 0.70) then { continue; };

		private _candAGL = ASLToAGL _candASL;
		if (_area isNotEqualTo [] && { !(_candAGL inArea _area) }) then { continue; };
		if (_unitASL distance2D _candASL < 1.2 || { _maxTravel > 0 && { _unitASL distance _candASL > _maxTravel } }) then { continue; };
		// A voluntary trip has its own time and exposure model. Preserve
		// alternate slots before the reactive score can discard the object.
		if (_slots isEqualType []) then {
			if (_allowHard) then { _slots pushBack [_candASL, _obj, 2]; };
			continue
		};
		if ([_grp, _candASL, _reservations] call bcombat_fnc_cover_is_reserved) then { continue; };
		if ([_candASL, _unit] call bcombat_fnc_cover_is_occupied) then { continue; };
		if !([_candASL, _unit] call bcombat_fnc_cover_pos_clear) then { continue; };

		private _class = "";
		private _heightClass = "low";
		private _approachBonus = 0;

		if (_hasAnchor) then {
			if (_allowHard && { [_candASL, 0.60, _threatASL, _unit, _enemy, _maxTravel > 0] call bcombat_fnc_cover_destination_protected }) then {
				_class = "hard";
				private _hardHigh = [_candASL, 1.35, _threatASL, _unit, _enemy, _maxTravel > 0] call bcombat_fnc_cover_destination_protected;
				_heightClass = ["low", "full"] select _hardHigh;
				if (_maxTravel > 0) then {
					// Arma can finish a move short of the exact coordinates. Favor a slot
					// that already shields the approach inside the task's arrival tolerance.
					private _approach = _candASL vectorAdd (vectorNormalized (_unitASL vectorDiff _candASL));
					_approach set [2, getTerrainHeightASL _approach];
					if ([_approach, 0.60, _threatASL, _unit, _enemy, true] call bcombat_fnc_cover_destination_protected) then {
						_approachBonus = bcombat_cover_approach_bonus;
					};
				};
			} else {
				if (_maxTravel > 0) then { continue; };
				private _viewHits = lineIntersectsSurfaces [_candASL vectorAdd [0, 0, 0.60], _threatASL, _unit, _enemy, true, 1, "VIEW", "NONE"];
				if (_viewHits isNotEqualTo []) then {
					_class = "soft";
					_heightClass = "low";
				};
			};
		} else {
			_class = "hard";
			_heightClass = ["low", "full"] select (_exposedHeight >= 1.45);
		};

		if (_class == "") then { continue; };

		private _parts = [];
		private _score = [_unitASL, _candASL, _threatASL, _hasAnchor, _class, _heightClass, false, _approachBonus, _maxTravel > 0, _ctx, _parts] call bcombat_fnc_cover_score;
		private _best = _forEachIndex < _ordinary && { _score > _bestScore };
		private _tip = _ends && { _class == "hard" && { _candASL in _tips } && { _score > (_end param [0, 0]) }
			&& { _unitASL distance2D _candASL >= bcombat_halt_min_travel }
			&& { _unitASL distance2D _candASL <= (bcombat_halt_max_travel min (bcombat_cover_radius select 0)) }
			&& { [_unit, _candAGL] call bcombat_fnc_can_move_to_cover } };
		if (_best || _tip) then {
			private _meta = createHashMapFromArray [
				["class", _class],
				["height", _heightClass],
				["threatASL", _threatASL],
				["score", _score], ["parts", _parts]
			];
			private _candidate = [_score, [_candAGL, _obj, 2, _meta]];
			if (_best) then { _bestScore = _score; _bestCandidate = _candidate; };
			if (_tip) then { _end = _candidate; };
		};
	} forEach _candidatePoints;

	private _results = [];
	if (_bestCandidate isNotEqualTo []) then { _results pushBack _bestCandidate; };
	if (_end isNotEqualTo [] && { !(_end isEqualRef _bestCandidate) }) then {
		((_end select 1) select 3) set ["endSpot", true];
		_results pushBack _end;
	};
	_results
};

// Short radial reverse-slope / ditch defilade fallback in open terrain using fast terrainIntersectASL.
bcombat_fnc_cover_find_defilade = {
	params ["_unit", "_unitASL", "_threatASL", "_r1", "_area", "_grp", "_reservations", ["_maxTravel", 0], ["_ctx", []]];

	private _vec = [(_unitASL select 0) - (_threatASL select 0), (_unitASL select 1) - (_threatASL select 1), 0];
	if ((vectorMagnitude _vec) < 0.01) exitWith { nil };
	private _awayDir = vectorNormalized _vec;

	private _samples = [
		[0, 9 min _r1],
		[45, 9 min _r1],
		[-45, 9 min _r1],
		[90, 9 min _r1],
		[-90, 9 min _r1],
		[0, 14 min _r1],
		[60, 14 min _r1],
		[-60, 14 min _r1]
	];

	private _bestScore = 0;
	private _bestCandidate = nil;

	{
		_x params ["_ang", "_dist"];
		if (_dist < 4) then { continue; };

		private _ca = cos _ang;
		private _sa = sin _ang;
		private _ax = _awayDir select 0;
		private _ay = _awayDir select 1;
		private _dir2D = [_ax * _ca - _ay * _sa, _ax * _sa + _ay * _ca, 0];

		private _candASL = _unitASL vectorAdd (_dir2D vectorMultiply _dist);
		_candASL set [2, getTerrainHeightASL _candASL];

		if (_maxTravel > 0 && { _unitASL distance _candASL > _maxTravel }) then { continue; };

		// Flat ground offers no defilade. Reject it before checking occupancy
		// and standing clearance at each of the eight sample points.
		private _candLowASL = [_candASL select 0, _candASL select 1, (_candASL select 2) + 0.60];
		if !(terrainIntersectASL [_candLowASL, _threatASL]) then { continue; };

		if (surfaceIsWater _candASL) then { continue; };
		if (((surfaceNormal _candASL) select 2) < 0.75) then { continue; };

		private _candAGL = ASLToAGL _candASL;
		if (_area isNotEqualTo [] && { !(_candAGL inArea _area) }) then { continue; };
		if ([_grp, _candASL, _reservations] call bcombat_fnc_cover_is_reserved) then { continue; };
		if ([_candASL, _unit] call bcombat_fnc_cover_is_occupied) then { continue; };
		if !([_candASL, _unit] call bcombat_fnc_cover_pos_clear) then { continue; };

		private _candHighASL = [_candASL select 0, _candASL select 1, (_candASL select 2) + 1.35];
		private _heightClass = ["low", "full"] select (terrainIntersectASL [_candHighASL, _threatASL]);
		private _parts = [];
		private _score = [_unitASL, _candASL, _threatASL, true, "hard", _heightClass, false, 0, _maxTravel > 0, _ctx, _parts] call bcombat_fnc_cover_score;

		if (_score > _bestScore) then {
			_bestScore = _score;
			private _meta = createHashMapFromArray [
				["class", "hard"],
				["height", _heightClass],
				["threatASL", _threatASL],
				["score", _score], ["parts", _parts]
			];
			_bestCandidate = [_candAGL, objNull, 2, _meta, _score];
		};
	} forEach _samples;

	if (isNil "_bestCandidate") exitWith { nil };
	_bestCandidate
};

// Threat-directional cover solver unifying buildings, outdoor hard/soft cover, and terrain defilade.
// Destination-only queries share the reactive decision’s bounded measurements and final comparison.
// Returns nil or [_posAGL, _obj, _kind, _meta] where _kind is 1 (building slot) or 2 (outdoor/terrain); _meta
// names the intent and the stance the soldier could fire from there ("" if none, or not checked), and, with a threat
// anchor, the winner's score by named term ("terms", see bcombat_fnc_cover_score).
// _incoming is [] for a request, or [_threatInfo, _maxTravel, _ctx] for a reaction to incoming fire, where _ctx is
// bcombat_fnc_cover_score's search context [_formSlot, _drive, _headASL].
// A destination request can supply [baseASL, anchor, hereOut]. The initially empty hereOut receives
// unit_in_cover's result, including the low hit distance even when the obstruction is beyond close cover.
// Every evaluator's best lands in _finalists before path and engagement checks: checks too costly for every candidate (the
// fight engage check and the path term) run on those few only.
bcombat_fnc_find_cover_pos = {
	params [
		["_unit", objNull, [objNull]],
		["_enemy", objNull, [objNull]],
		["_dist", [40, 25], [[]]],
		["_area", [], [[]]],
		["_incoming", [], [[]]],
		["_intent", "evade", [""]],
		["_snapshot", [], [[]]]
	];

	if (isNull _unit) exitWith { nil };
	_dist params [["_r1", 40, [0]], ["_r2", 0, [0]]];
	if (_r1 <= 0 && { _r2 <= 0 }) exitWith { nil };

	// Omitting the optional output must never opt a destination request out of the veto.
	if (count _snapshot == 2) then { _snapshot = [_snapshot select 0, _snapshot select 1, []]; };
	private _ends = bcombat_dev_cover && { bcombat_cover_end_spots && { _intent == "hold" }
		&& { [_unit] call bcombat_fnc_may_open_fire } && { !([_unit] call bcombat_fnc_fire_locked_by_mission) } };
	private _pool = [_unit, _enemy, _r1, _r2, _area, _incoming, _snapshot, false, _ends] call bcombat_fnc_cover_collect;
	if (_pool isEqualTo []) exitWith { nil };
	private _stances = if (_intent in ["fight", "hold"] && { [_unit] call bcombat_fnc_may_open_fire } && { !([_unit] call bcombat_fnc_fire_locked_by_mission) }) then {
		[_unit] call bcombat_fnc_cover_peek_stances
	} else { [] };
	private _options = [];
	[_unit, _enemy, _intent, _pool, _options, _stances] call bcombat_fnc_cover_evaluate;
	private _winner = [_options] call bcombat_fnc_utility_best;
	if (_winner isEqualTo []) exitWith { nil };
	_winner select 2
};

// Geometry is shared by destination-only requests and decisions with alternatives.
bcombat_fnc_cover_collect = {
	params ["_unit", "_enemy", "_r1", "_r2", "_area", "_incoming", ["_snapshot", []], ["_obstaclesOnly", false], ["_ends", false]];
	private _grp = group _unit;
	private _p = getPosATL _unit;
	private _unitASL = if (_snapshot isEqualTo []) then { getPosASL _unit } else { _snapshot select 0 };
	_incoming params [["_threatInfo", []], ["_maxTravel", 0], ["_ctx", []]];
	if (_snapshot isNotEqualTo []) then { _threatInfo = _snapshot select 1; };
	if (_threatInfo isEqualTo []) then {
		_threatInfo = [_unit, _enemy] call bcombat_fnc_get_threat_anchor;
	};
	_threatInfo params ["_hasAnchor", "_threatASL"];
	private _slots = _incoming param [3, false];
	private _project = _slots isEqualType [];
	private _outdoorReach = _r1 min _maxTravel;
	private _buildingReach = _r2 min _maxTravel;

	// Two-element snapshots have already compared the current position. An ordinary
	// destination request still needs the close-cover veto when it supplies an anchor.
	private _hereOut = _snapshot param [2, false];
	private _curCover = if (_hasAnchor && { _incoming isEqualTo [] } && { _snapshot isEqualTo [] || { _hereOut isEqualType [] } }) then {
		[_unit, _threatASL, _enemy] call bcombat_fnc_unit_in_cover
	} else {
		[false, false, objNull, -1]
	};
	if (_hereOut isEqualType []) then { _hereOut append _curCover; };
	if (_curCover select 0) exitWith {
		if (bcombat_debug_enable && { 30 in bcombat_debug_levels }) then {
			[format ["bcombat_fnc_find_cover_pos() - ALREADY IN COVER: unit = %1, obj = %2", _unit, _curCover select 2], 30] call bcombat_fnc_debug;
		};
		[]
	};

	private _reservations = [_grp] call bcombat_fnc_cover_blacklist_purge;
	private _bestScore = 0;
	// Every evaluator's best (and each house's best low slot), as [score, result], in enumeration order.
	private _finalists = [];

	// 1. Enterable buildings (bounded to nearest 4 houses).
	if (_r2 > 0) then {
		private _houses = (nearestObjects [_p, ["House"], _r2]) select {
			alive _x && { ((_x buildingPos 0) select 0) != 0 }
		};
		if (count _houses > 4) then { _houses resize 4; };

		{
			if (_project) then {
				private _house = _x;
				private _positions = _house buildingPos -1;
				private _step = (count _positions / 6) max 1;
				for "_i" from 0 to ((count _positions - 1) min 5) do {
					private _slot = _positions select floor (_i * _step);
					if (_slot inArea _area && { _unitASL distance (AGLToASL _slot) <= _buildingReach }) then {
						_slots pushBack [AGLToASL _slot, _house, 1];
					};
				};
				continue
			};
			private _eval = [_x, _unit, _enemy, _area, _threatInfo, _reservations, _buildingReach, _ctx] call bcombat_fnc_building_position_eval;
			if (!isNil "_eval") then {
				_eval params ["_slotAGL", "_score", "_heightClass", "_bestLow", "_parts"];
				private _house = _x;
				private _slotRet = {
					params ["_posAGL", "_slotScore", "_slotHeight", "_values"];
					[_posAGL, _house, 1, createHashMapFromArray [
						["class", "hard"],
						["height", _slotHeight],
						["threatASL", _threatASL],
						["score", _slotScore], ["parts", _values]
					]]
				};
				private _ret = [_slotAGL, _score, _heightClass, _parts] call _slotRet;
				_finalists pushBack [_score, _ret];
				// A window slot is where a soldier inside can fire from, so fight sees it even when an inner room wins.
				if (_bestLow isNotEqualTo [] && { _heightClass == "full" }) then {
					_finalists pushBack [_bestLow select 1, [_bestLow select 0, _bestLow select 1, "low", _bestLow select 2] call _slotRet];
				};
				if (_score > _bestScore) then {
					_bestScore = _score;
				};
			};
		} forEach _houses;
	};

	// 2. Outdoor hard obstacles + placed cover + wrecks + soft bushes.
	if (_r1 > 0) then {
		// Deduplicate by true object identity (pushBackUnique), never hashValue (which collides for netId 0:0 / SP objects).
		private _hardObjs = [];

		{
			if (damage _x < 1) then { _hardObjs pushBackUnique _x; };
		} forEach (nearestTerrainObjects [_p, ["ROCK", "ROCKS", "WALL", "FENCE", "TREE", "SMALL TREE", "HIDE"], _r1, true]);

		{
			if (alive _x && { !(_x isKindOf "House") || { ((_x buildingPos 0) select 0) == 0 } }) then {
				_hardObjs pushBackUnique _x;
			};
		} forEach (_p nearObjects ["Static", _r1]);

		{
			if (!alive _x) then { _hardObjs pushBackUnique _x; };
		} forEach (nearestObjects [_p, ["LandVehicle", "Air"], _r1]);

		{
			if (!(_x isKindOf "WeaponHolder") && { !(_x isKindOf "WeaponHolderSimulated") }) then {
				_hardObjs pushBackUnique _x;
			};
		} forEach (_p nearObjects ["ThingX", _r1]);

		private _hardList = _hardObjs apply { [_unitASL distanceSqr (getPosASL _x), _x] };
		_hardList sort true;
		if (count _hardList > 16) then {
			if (_project) then {
				// Keep four neighbours, then sample through the outermost object.
				private _step = (count _hardList - 5) / 11;
				private _sample = _hardList select [0,4];
				for "_i" from 0 to 11 do { _sample pushBack (_hardList select (4 + round (_i * _step))); };
				_hardList = _sample;
			} else { _hardList resize 16; };
		};

		{
			private _eval = [_x select 1, true, _unit, _enemy, _unitASL, _threatASL, _hasAnchor, _area, _grp, _reservations, _outdoorReach, _ctx, _slots, _ends] call bcombat_fnc_cover_eval_outdoor;
			{ _bestScore = _bestScore max (_x select 0); } forEach _eval;
			_finalists append _eval;
		} forEach _hardList;

		// Soft terrain bushes (only evaluated when threat direction is known and no close hard cover already won comfortably).
		if (_maxTravel == 0 && { _hasAnchor } && { _bestScore < 18 }) then {
			private _bushes = nearestTerrainObjects [_p, ["BUSH"], _r1 min 20, true];
			if (count _bushes > 6) then { _bushes resize 6; };
			{
				private _eval = [_x, false, _unit, _enemy, _unitASL, _threatASL, _hasAnchor, _area, _grp, _reservations, _outdoorReach, _ctx] call bcombat_fnc_cover_eval_outdoor;
				{ _bestScore = _bestScore max (_x select 0); } forEach _eval;
				_finalists append _eval;
			} forEach _bushes;
		};

		// 3. Terrain defilade fallback in open terrain when no nearby hard cover scored well.
		if (!_obstaclesOnly && { _hasAnchor && { _bestScore < 30 } }) then {
			private _defilade = [_unit, _unitASL, _threatASL, _r1, _area, _grp, _reservations, _outdoorReach, _ctx] call bcombat_fnc_cover_find_defilade;
			if (!isNil "_defilade") then {
				private _ret = [_defilade select 0, _defilade select 1, _defilade select 2, _defilade select 3];
				_finalists pushBack [_defilade select 4, _ret];
				if ((_defilade select 4) > _bestScore) then {
					_bestScore = _defilade select 4;
				};
			};
		};
	};

	[_unitASL, _threatInfo, _r1 max _r2, _reservations, _finalists]
};

// After the stance and route budgets, only a blind hard place that can
// still win gets a look. Keep the order of the original upper bounds and
// the original enumeration for ties. Both looks share one frame.
bcombat_fnc_cover_price_corners = {
	if (canSuspend) exitWith { [bcombat_fnc_cover_price_corners, _this] call CBA_fnc_directCall };
	params ["_unit", "_point", "_options", "_order", "_fire"];
	if (bcombat_corner_frame == diag_frameNo || { !([_unit] call bcombat_fnc_is_in_detail_range) }) exitWith {};
	private _limit = [bcombat_cover_corner_finalists min 2, 1] select _fire;
	private _ceiling = bcombat_cover_corner_bonus max bcombat_cover_lane_bonus;
	if (_fire) then { _ceiling = round (_ceiling * bcombat_cover_corner_fire_share); };
	private _best = [_options] call bcombat_fnc_utility_best;
	private _leader = _options findIf { _x isEqualRef _best };
	if (_fire && { (_best select 0) != "cover" }) exitWith {};
	private _looks = 0;
	private _ownFrame = -1;
	{
		if (_looks >= _limit) then { break };
		private _index = -(_x select 1);
		// Under fire only a challenger can change the destination.
		if (_fire && { _index == _leader }) then { continue };
		private _option = _options select _index;
		if ((_option select 0) != "cover") then { continue };
		private _max = (_option select 1) + _ceiling;
		if (_max < (_best select 1) || { _max == (_best select 1) && { _index > _leader } }) then { continue };
		private _cover = _option select 2;
		private _meta = _cover select 3;
		if ((_meta get "class") != "hard" || { !((_meta get "engageStatus") in ["blind", "blocked"]) }) then { continue };
		private _pos = _cover select 0;
		private _len = _unit distance2D _pos;
		if (!_fire && { _len < bcombat_halt_min_travel || { _len > (bcombat_halt_max_travel min (bcombat_cover_radius select ((_cover select 2) == 1))) } }) then { continue };
		private _foot = AGLToASL _pos;
		if (abs ((_foot select 2) - getTerrainHeightASL _pos) > 0.35) then { continue };
		private _kind = [_unit, _foot, _point, _ownFrame] call bcombat_fnc_corner_place;
		_ownFrame = diag_frameNo;
		_looks = _looks + 1;
		if (_kind == "") then { continue };
		private _value = [bcombat_cover_lane_bonus, bcombat_cover_corner_bonus] select (_kind == "fight");
		if (_fire) then { _value = round (_value * bcombat_cover_corner_fire_share); };
		_meta set ["corner", _kind];
		(_meta get "terms") set ["corner", _value];
		_option set [1, (_option select 1) + _value];
		_meta set ["score", _option select 1];
		if ((_option select 1) > (_best select 1) || { (_option select 1) == (_best select 1) && { _index < _leader } }) then {
			_best = _option;
			_leader = _index;
		};
	} forEach _order;
};

// Options are [kind, score, cover tuple, proposed posture]. The tuple's meta holds named terms,
// measurement status and engagement stance. Press has no destination. Never sort the options themselves,
// as their order is the tie rule. Return the two independent counts for the decision record.
bcombat_fnc_cover_evaluate = {
	params ["_unit", "_enemy", "_intent", "_pool", "_options", "_stances", ["_switchCost", 0], ["_requireEngage", false], ["_defer", false]];
	_pool params ["_unitASL", "_threatInfo", "_range", "_reservations", "_finalists"];
	_threatInfo params ["_hasAnchor", "_threatASL"];
	{
		_x params ["_score", "_ret"];
		private _meta = _ret select 3;
		_meta set ["terms", [_meta deleteAt "parts"] call bcombat_fnc_cover_terms];
		if (_switchCost > 0) then { (_meta get "terms") set ["switch", -_switchCost]; };
		_options pushBack ["cover", _score - _switchCost, _ret, ""];
	} forEach _finalists;

	private _fight = _hasAnchor && { _stances isNotEqualTo [] } && { _intent in ["fight", "hold"] };
	private _underFire = _intent == "fight";
	private _corners = bcombat_dev_cover && { _fight && { !_requireEngage }
		&& { [bcombat_cover_corner_worth, bcombat_cover_corner_fire] select _underFire } };
	private _bonus = 0;
	if (_corners) then {
		_bonus = bcombat_cover_corner_bonus max bcombat_cover_lane_bonus;
		if (_underFire) then { _bonus = round (_bonus * bcombat_cover_corner_fire_share); };
	};
	private _order = [];
	private _first = -1;
	private _firstBound = -1;
	private _cheap = -1e6;
	{
		_x params ["_kind", "_score", "_ret"];
		if (_kind == "press") then { continue };
		private _meta = _ret select 3;
		private _terms = _meta get "terms";
		_meta set ["intent", _intent];
		_meta set ["engage", ""];
		_meta set ["path", []];
		_terms set ["path", 0];
		_terms set ["engage", 0];
		private _len = _unitASL distance2D (_ret select 0);
		private _route = _kind == "cover" && { _hasAnchor } && { _len >= bcombat_cover_path_min };
		private _pathStatus = if (_kind == "cover") then { ["no anchor", "short"] select _hasAnchor } else { "no detour" };
		_meta set ["routeStatus", [_pathStatus, "budget"] select _route];
		_meta set ["engageStatus", ["ineligible", "budget"] select _fight];
		if (!_route && { !_fight }) then { continue };
		private _full = (_meta get "class") == "hard" && { (_meta get "height") == "full" };
		private _gain = [0, bcombat_cover_fight_engage_bonus - ([0, bcombat_cover_fight_full_discount] select _full)] select _fight;
		private _ceiling = _gain;
		if (_corners && { _kind == "cover" && { (_meta get "class") == "hard" } }) then {
			_ceiling = _gain max _bonus;
		};
		private _bound = _score + _ceiling + ([0, _len * bcombat_cover_path_shelter] select _route);
		_order pushBack [_bound, -_forEachIndex, _gain, _ceiling];
		if (_route && { _score > _cheap }) then {
			_first = _forEachIndex;
			_firstBound = count _order - 1;
			_cheap = _score;
		};
	} forEach _options;

	private _priced = 0;
	private _checked = 0;
	private _measure = {
		params ["_option"];
		private _ret = _option select 2;
		private _meta = _ret select 3;
		private _path = [_unitASL, AGLToASL (_ret select 0), _threatASL, _unit, _enemy] call bcombat_fnc_cover_path_term;
		_priced = _priced + 1;
		_meta set ["routeStatus", "sampled"];
		_meta set ["path", _path];
		(_meta get "terms") set ["path", _path select 0];
		_option set [1, (_option select 1) + (_path select 0)];
	};
	// Protect the best cheap route from speculative long runs. An unmeasured route still competes.
	if (_first >= 0 && { bcombat_cover_path_finalists > 0 }) then {
		private _opt = _options select _first;
		[_opt] call _measure;
		private _entry = _order select _firstBound;
		_entry set [0, (_opt select 1) + (_entry select 3)];
	};
	// Contact moves only qualify after a clear engagement check. A blind candidate
	// must never prune the remaining opportunities. Keep equal bounds for stable ties.
	private _best = -1e6;
	{
		if (!_requireEngage || { (_x select 0) != "cover" }) then { _best = _best max (_x select 1); };
	} forEach _options;
	// Without destinations, the best held option or Press may already be
	// certain to win. Check every rival's ceiling, including an earlier tie.
	// No bonus is recorded for an engagement we did not measure.
	if (_finalists isEqualTo [] && { _order isNotEqualTo [] }) then {
		private _leaderIndex = _options findIf { (_x select 1) == _best };
		private _canChange = _order findIf {
			_x params ["_ceiling", "_negIndex"];
			private _index = -_negIndex;
			_index != _leaderIndex && { _ceiling > _best || { _ceiling == _best && { _index < _leaderIndex } } }
		};
		if (_canChange < 0) then {
			{
				private _meta = ((_options select (-(_x select 1))) select 2) select 3;
				_meta set ["engageStatus", "unneeded"];
			} forEach _order;
			_order = [];
		};
	};
	_order sort false;
	private _blockers = [];
	private _loaded = false;
	{
		_x params ["_bound", "_negIndex", "_gain"];
		if (_bound < _best) then { break };
		private _option = _options select (-_negIndex);
		private _ret = _option select 2;
		private _meta = _ret select 3;
		if (_priced < bcombat_cover_path_finalists && { (_meta get "routeStatus") == "budget" }) then {
			[_option] call _measure;
			if (!_requireEngage) then { _best = _best max (_option select 1); };
		};
		if (!_fight || { _checked >= bcombat_cover_fight_finalists }) then { continue };
		if (!_loaded) then {
			_loaded = true;
			_blockers = [_unit, (_range max 8) + bcombat_cover_fight_lane_length, _reservations] call bcombat_fnc_cover_lane_blockers;
		};
		private _pos = AGLToASL (_ret select 0);
		if ([_pos, _threatASL, _blockers] call bcombat_fnc_cover_lane_blocked) then {
			_meta set ["engageStatus", "blocked"];
			continue
		};
		_checked = _checked + 1;
		private _stance = [_unit, _pos, _threatASL, _enemy, _stances, -1] call bcombat_fnc_cover_spot_engage_stance;
		_meta set ["engageStatus", ["blind", "clear"] select (_stance != "")];
		if (_stance == "") then { continue };
		_meta set ["engage", _stance];
		(_meta get "terms") set ["engage", _gain];
		_option set [1, (_option select 1) + _gain];
		_best = _best max (_option select 1);
	} forEach _order;
	{
		if ((_x select 0) != "press") then { ((_x select 2) select 3) set ["score", _x select 1]; };
	} forEach _options;
	if (_corners && { _finalists isNotEqualTo [] }) then {
		private _places = [_unit, _threatASL, _options, _order, _underFire];
		if (_defer isEqualType []) then { _defer append _places; } else { _places call bcombat_fnc_cover_price_corners; };
	};
	[_priced, _checked]
};

// The peek stances a soldier may use, as [stance, muzzle height, eye height]: crouch, then stand, unless a mission
// stance order narrows them. A mission stance order outranks the preferred peek stance.
bcombat_fnc_cover_peek_stances = {
	params ["_unit"];

	private _missionStance = toUpper (unitPos _unit);
	private _stances = ["Middle", "Up"] apply { [_x] + (bcombat_stance_heights get _x) };
	if (_missionStance != "AUTO" && { _missionStance != toUpper (_unit getVariable ["bcombat_stance", ""]) }) then {
		_stances = _stances select { toUpper (_x select 0) == _missionStance };
	};
	_stances
};

// The first of _stances from which a soldier standing at _posASL could fire at _threatASL: its muzzle clears a
// hard-cover probe toward the threat (_probeDist m, or the whole line when negative) and its eye sees it. "" when
// none can. _threatASL is a perceived position.
bcombat_fnc_cover_spot_engage_stance = {
	params ["_unit", "_posASL", "_threatASL", "_enemy", "_stances", ["_probeDist", 2.5]];

	private _toThreat = vectorNormalized (_threatASL vectorDiff _posASL);
	private _result = "";
	{
		_x params ["_stance", "_muzzleZ", "_eyeZ"];
		private _muzzleASL = _posASL vectorAdd [0, 0, _muzzleZ];
		private _probeEnd = if (_probeDist < 0) then { _threatASL } else { _muzzleASL vectorAdd (_toThreat vectorMultiply _probeDist) };
		if ([_probeEnd, _muzzleASL, _unit, _enemy] call bcombat_fnc_is_hard_occluded) then { continue };
		if (([_unit, "VIEW", _enemy] checkVisibility [_posASL vectorAdd [0, 0, _eyeZ], _threatASL]) <= bcombat_visibility_threshold) then { continue };
		_result = _stance;
		break;
	} forEach _stances;
	_result
};

// A held crouched rifleman can use the tested right opening only. Price
// travel to a narrow band at the end of the same nearby obstacle. Arma
// often settles about half a metre short of a short lateral moveTo. Require
// shelter there and an opening just beyond it. Never depend on an exact stop.
bcombat_fnc_cover_edge_distance = {
	params ["_unit", "_enemy", "_base", "_point", "_right"];
	([_base, 1.35, _point, _unit, _enemy] call bcombat_fnc_close_cover_probe) params ["_full", "_wall"];
	if (!_full || { isNull _wall }) exitWith { 0 };
	private _screened = {
		private _at = _base vectorAdd (_right vectorMultiply _this);
		([_at, 0.82, _point, _unit, _enemy] call bcombat_fnc_close_cover_probe) select 1 == _wall
	};
	if !(0.85 call _screened) exitWith { 0 };
	if !(1.1 call _screened) exitWith { 1.5 };
	if (1.2 call _screened && { !(1.45 call _screened) }) exitWith { 1.8 };
	0
};

// Initiative peek shift: the nearest spot a few metres along the soldier's line of cover, at right
// angles to the perceived threat, from which a crouching (else standing) soldier would see that position.
// Rays only: floor support, standing room, a straight walk, a clear muzzle and eye-to-anchor visibility.
// _threatASL comes from bcombat_fnc_get_threat_anchor, so the search never reads the enemy's true position.
// Returns [_posAGL, _stance] or [].
bcombat_fnc_cover_find_peek_pos = {
	params [
		["_unit", objNull, [objNull]],
		["_threatASL", [], [[]]],
		["_enemy", objNull, [objNull]],
		["_maxShift", 6, [0]],
		["_held", false, [false]]
	];

	if (isNull _unit || { _threatASL isEqualTo [] }) exitWith { [] };

	private _unitASL = getPosASL _unit;
	private _to2D = [(_threatASL select 0) - (_unitASL select 0), (_threatASL select 1) - (_unitASL select 1), 0];
	private _len2D = vectorMagnitude _to2D;
	if (_len2D < 5) exitWith { [] };
	private _fwd = _to2D vectorMultiply (1 / _len2D);
	private _right = [_fwd select 1, -(_fwd select 0), 0];

	private _steps = [1.5, 3, 4.5, 6];
	private _directions = [_right, _right vectorMultiply -1];
	private _stances = [_unit] call bcombat_fnc_cover_peek_stances;
	if (_held) then {
		_steps = [[_unit, _enemy, _unitASL, _threatASL, _right] call bcombat_fnc_cover_edge_distance];
		_directions = [_right];
		_stances = _stances select { _x select 0 == "Middle" };
	};
	if (_stances isEqualTo [] || { _steps select 0 == 0 }) exitWith { [] };

	private _grp = group _unit;
	private _reservations = [_grp] call bcombat_fnc_cover_blacklist_purge;
	if (_held) then {
		// Keep a still-reserved starting position for the entire leg.
		private _existing = _reservations findIf {
			_x select 2 == _unit && { _x select 1 >= time + 4 } && { _unitASL distanceSqr (_x select 0) < 3 }
				&& { (_x select 0) distance (AGLToASL (([_unit] call bcombat_fnc_cover_hold) select 1)) < 0.1 }
		};
		if (_existing < 0) then { _steps = []; };
		_reservations = _reservations select { _x select 2 != _unit };
	};
	private _uz = _unitASL select 2;
	private _travelFromASL = _unitASL vectorAdd [0, 0, 0.6];
	private _result = [];

	{
		private _shift = _x;
		if (_shift > _maxShift) then { continue };
		{
			private _cand = _unitASL vectorAdd (_x vectorMultiply _shift);
			_cand params ["_cx", "_cy"];
			if (surfaceIsWater [_cx, _cy]) then { continue };

			private _down = lineIntersectsSurfaces [[_cx, _cy, _uz + 0.8], [_cx, _cy, _uz - 1.2], _unit, objNull, true, 1, "GEOM", "FIRE"];
			private _floorZ = if (_down isNotEqualTo []) then { ((_down select 0) select 0) select 2 } else { getTerrainHeightASL [_cx, _cy] };
			// Terrain may rise or fall 0.6 m over the shift. An object surface that far from the feet is the top
			// of a sandbag row, barrier or crate, not a floor (a building floor sits level with the soldier).
			private _onObject = _down isNotEqualTo [] && { !isNull ((_down select 0) select 2) || { !isNull ((_down select 0) select 3) } };
			if (abs (_floorZ - _uz) > ([0.6, 0.3] select _onObject)) then { continue };

			private _candASL = [_cx, _cy, _floorZ];
			if !([_candASL, _unit] call bcombat_fnc_cover_pos_clear) then { continue };
			if ([_candASL, _unit] call bcombat_fnc_cover_is_occupied) then { continue };
			if ([_grp, _candASL, _reservations] call bcombat_fnc_cover_is_reserved) then { continue };
			if ([_candASL vectorAdd [0, 0, 0.6], _travelFromASL, _unit, _enemy] call bcombat_fnc_is_hard_occluded) then { continue };

			if (_held) then {
				private _mid = _unitASL vectorAdd ((_candASL vectorDiff _unitASL) vectorMultiply 0.5);
				if (abs (_floorZ - _uz) > 0.15
					|| { [_grp, _mid, _reservations] call bcombat_fnc_cover_is_reserved }
					|| { [_mid, _unit] call bcombat_fnc_cover_is_occupied }
					|| { !([_mid, _unit] call bcombat_fnc_cover_pos_clear) }
					|| { [_candASL vectorAdd [0, 0, 1.1], _unitASL vectorAdd [0, 0, 1.1], _unit, _enemy] call bcombat_fnc_is_hard_occluded }) then { continue };
			};
			private _stance = [_unit, _candASL, _threatASL, _enemy, _stances, [2.5, -1] select _held] call bcombat_fnc_cover_spot_engage_stance;
			if (_stance != "") then {
				_result = [ASLToAGL _candASL, _stance];
				break;
			};
		} forEach _directions;
		if (_result isNotEqualTo []) then { break };
	} forEach _steps;

	_result
};
