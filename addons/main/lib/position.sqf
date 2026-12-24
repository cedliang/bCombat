// A fixed area limits drift across landings. Radius settings also cap
// each trip separately. The original owner keeps the smaller MOVE area.
// Zero removes the trip-count control. Each trip still needs new evidence.
bcombat_position_limit = 0;
bcombat_position_frame = -1;
bcombat_position_scans = 0;
bcombat_position_memory = true;

bcombat_fnc_position_area = {
	params ["_unit"];
	private _last = _unit getVariable ["bcombat_position_trip",[]];
	private _origin = if (_last isNotEqualTo [] && { _last select 0 == group _unit } && { time - (_last select 5) < 45 }) then {
		_last select 6
	} else { getPosATL _unit };
	private _bound = (selectMax bcombat_cover_radius) min 80;
	[_origin, _bound, _bound, 0, false]
};

// Price the protection left while using the proposed pose. A bare
// corner or a soft bush never receives a hard torso screen by proxy.
bcombat_fnc_position_screen = {
	params ["_unit","_to","_point","_target","_pose"];
	private _heights = switch (_pose) do {
		case "Down": { [0.25,0.32,0.40] };
		case "Middle": { [0.55,0.69,0.80] };
		default { [0.92,1.09,1.23] };
	};
	{ ([_to,_x,_point,_unit,_target] call bcombat_fnc_close_cover_probe) select 0 } count _heights
};

// Value the part of a 24 s engagement left after getting into place.
// Full shelter on the way only eliminates exposure. It never refunds
// distance. Uncertainty grows both before and during the walk.
bcombat_fnc_position_value = {
	params ["_age", "_metres", "_exposed", "_posture", "_short", "_reverse",
		["_screen", 1], ["_level",0], ["_delay",0], ["_progress",0], ["_terms",[]]];
	private _eta = 1 + _metres / 3.5 + _delay;
	private _use = (1 - _eta / 24) max 0;
	private _confidence = (1 - (_age + _eta) / bcombat_initiative_memory_seconds) max 0;
	private _angle = if (_posture == "") then { 0 } else { [30,34] select (_posture == "Middle") };
	private _parts = [
		_use * _angle * _confidence, _use * (3 + 2 * _screen),
		-(_use * (3 - _screen) * (0.8 + _level / 25)) * (parseNumber (_posture != "")),
		-1.5 - 0.06 * _metres, -(1.20 + _level * 0.015) * (_exposed max 0),
		[ -4,0 ] select _short, [0,-35] select _reverse, _progress
	];
	_terms append _parts;
	private _total = 0;
	{ _total = _total + _x; } forEach _parts;
	_total
};

bcombat_fnc_position_reversal = {
	params ["_unit","_pos","_episode"];
	if (!bcombat_position_memory) exitWith { false };
	private _near = { _pos distance2D (_this select 0) < 2.5 || { _pos distance2D (_this select 1) < 2.5 } };
	private _last = _unit getVariable ["bcombat_position_trip",[]];
	((_episode get "history") findIf { time - (_x select 2) < 25 && { _x call _near } }) >= 0
		|| { _last isNotEqualTo [] && { _last select 0 == group _unit && { time - (_last select 5) < 25 } }
			&& { (_last select [3,2]) call _near } }
};

// Without a screened firing slot, an opening just beyond the wall
// can still earn a crossing. Check the near side for a return screen
// and charge for the bare landing. No promise to return is issued.
bcombat_fnc_position_end = {
	params ["_unit","_target","_point","_age","_episode","_options","_blockers","_reservations","_stances"];
	private _from = getPosASL _unit;
	private _range = bcombat_cover_radius select 0;
	if (_range < 4 || { !(([_from,1.3,_point,_unit,_target] call bcombat_fnc_close_cover_probe) select 0) }) exitWith {};
	private _level = _unit getVariable ["bcombat_suppression_level",0];
	if (_level > 12 || { !(((group _unit) call bcombat_fnc_group_get_waypoint) select 3) }) exitWith {};
	private _dir = _unit getDir (ASLToAGL _point);
	private _area = _episode get "area";
	private _until = (_episode getOrDefault ["limits",[0,1e9]]) select 1;
	{
		private _side = _dir + _x;
		private _step = [sin _side,cos _side,0];
		private _inside = _from;
		for "_i" from 1 to ((ceil (_range / 3)) min 18) do {
			private _m = (3 * _i) min _range;
			private _to = _from vectorAdd (_step vectorMultiply _m);
			_to set [2,getTerrainHeightASL _to];
			if !(_to inArea _area) then { break };
			if (([_to,1.25,_point,_unit,_target] call bcombat_fnc_close_cover_probe) select 0) then {
				_inside = _to;
				continue
			};
			// Refine the first gap only. Walk just far enough past it
			// that a short stop could still give the eye a chance.
			for "_j" from 0 to 1 do {
				private _mid = (_to vectorAdd _inside) vectorMultiply 0.5;
				if (([_mid,1.25,_point,_unit,_target] call bcombat_fnc_close_cover_probe) select 0) then {
					_inside = _mid;
				} else { _to = _mid; };
			};
			_to = _to vectorAdd (_step vectorMultiply 1.1);
			_to set [2,getTerrainHeightASL _to];
			private _d = _from distance2D _to;
			private _eta = 1 + _d / 3.5;
			if (_d < bcombat_halt_min_travel || { !([_unit,_to] call bcombat_fnc_position_cohesive) } || { _d > _range } || { !(_to inArea _area) }
				|| { _eta + _age >= bcombat_initiative_memory_seconds || { time + _eta + 2 >= _until } }
				|| { surfaceIsWater _to } || { (surfaceNormal _to) select 2 < 0.7 }
				|| { [_to,_point,_blockers] call bcombat_fnc_cover_lane_blocked }
				|| { [group _unit,_to,_reservations] call bcombat_fnc_cover_is_reserved }
				|| { [_to,_unit] call bcombat_fnc_cover_is_occupied }
				|| { !([_to,_unit] call bcombat_fnc_cover_pos_clear) }
				|| { lineIntersects [_from vectorAdd [0,0,0.85],_to vectorAdd [0,0,0.85],_unit,_target] }) then { break };
			private _pose = [_unit,_to,_point,_target,_stances,-1] call bcombat_fnc_cover_spot_engage_stance;
			if (_pose == "" || { !([_inside,_unit] call bcombat_fnc_cover_pos_clear) }) then { break };
			private _exposed = 1.1 max (([_from,_to,_point,_unit,_target] call bcombat_fnc_cover_path_term) select 1);
			private _reverse = [_unit,_to,_episode] call bcombat_fnc_position_reversal;
			private _terms = [];
			private _score = [_age,_d,_exposed,_pose,true,_reverse,0,_level,0,-6,_terms] call bcombat_fnc_position_value;
			private _meta = createHashMapFromArray [
				["class","edge"], ["height","open"], ["threatASL",_point], ["intent","position"], ["engage",_pose],
				["score",_score], ["projection",[_eta,_exposed,0,_terms]], ["origin",_area select 0],
				["sighting",time - _age], ["epoch",_episode getOrDefault ["epoch",-1]], ["inside",_inside]
			];
			_options pushBack ["position",_score,[ASLToAGL _to,objNull,2,_meta]];
			break
		};
	} forEach [90,-90];
};


// The collector exposes raw slots before the reactive score or the
// one-point-per-object reduction. Spread the expensive checks across
// the full distance range, including the far end of a continuous wall.
bcombat_fnc_position_moves = {
	params ["_unit", "_target", "_point", "_age", "_episode", "_options", ["_stats",[]]];
	private _area = _episode get "area";
	private _from = getPosASL _unit;
	bcombat_cover_radius params ["_objects","_houses"];
	private _range = _objects max _houses;
	if (_range < bcombat_halt_min_travel) exitWith {};
	if (bcombat_position_frame != diag_frameNo) then {
		bcombat_position_frame = diag_frameNo;
		bcombat_position_scans = 0;
	};
	bcombat_position_scans = bcombat_position_scans + 1;
	private _anchor = [true, _point];
	private _slots = [];
	private _pool = [_unit, _target, _objects, _houses, _area, [_anchor, _range, [], _slots], [_from, _anchor], true] call bcombat_fnc_cover_collect;
	private _reservations = _pool select 3;
	private _stances = [_unit] call bcombat_fnc_cover_peek_stances;
	private _blockers = [_unit, _range + bcombat_cover_fight_lane_length, _reservations] call bcombat_fnc_cover_lane_blockers;
	private _level = _unit getVariable ["bcombat_suppression_level",0];
	private _until = (_episode getOrDefault ["limits",[0,1e9]]) select 1;
	private _ranked = [];
	{
		private _d = _from distance2D (_x select 0);
		if (_d >= bcombat_halt_min_travel) then { _ranked pushBack [_d,_forEachIndex]; };
	} forEach _slots;
	_ranked sort true;
	private _n = count _ranked;
	private _lanes = 0;
	private _paths = 0;
	private _checked = 0;
	private _budget = _n min 28;
	for "_i" from 0 to (_budget - 1) do {
		// Alternate near and far so ten cheap neighbours cannot
		// spend the entire path budget.
		private _j = if (_i mod 2 == 0) then { _i / 2 } else { _budget - 1 - floor (_i / 2) };
		(_ranked select round (_j * (_n - 1) / ((_budget - 1) max 1))) params ["_distance","_idx"];
		_checked = _checked + 1;
		(_slots select _idx) params ["_to","_obj","_type"];
		private _delay = 0.6 * abs ((_to select 2) - (_from select 2)) + ([0,2] select (_type == 1));
		private _eta = 1 + _distance / 3.5 + _delay;
		if (_age + _eta >= bcombat_initiative_memory_seconds || { time + _eta + 2 >= _until }) then { continue };
		if !([_unit,_to] call bcombat_fnc_position_cohesive) then { continue };
		if ([_to, _point, _blockers] call bcombat_fnc_cover_lane_blocked) then { continue };
		if !(([_to,0.60,_point,_unit,_target] call bcombat_fnc_close_cover_probe) select 0) then { continue };
		private _pose = [_unit, _to, _point, _target, _stances, -1] call bcombat_fnc_cover_spot_engage_stance;
		if (_pose == "") then { continue };
		_lanes = _lanes + 1;
		if ([group _unit,_to,_reservations] call bcombat_fnc_cover_is_reserved || { [_to,_unit] call bcombat_fnc_cover_is_occupied }
			|| { _type == 2 && { !([_to,_unit] call bcombat_fnc_cover_pos_clear) } }) then { continue };
		private _pos = ASLToAGL _to;
		// Short dashes brake close to the near end. A native long
		// approach can stop nearly a metre before the selected slot.
		private _near = _to vectorAdd ((vectorNormalized (_from vectorDiff _to)) vectorMultiply ([0.9,0.4] select (_distance <= bcombat_hop_max_dist)));
		private _short = ([_near, 0.60, _point, _unit, _target] call bcombat_fnc_close_cover_probe) select 0
			&& { ([_unit, _near, _point, _target, _stances, -1] call bcombat_fnc_cover_spot_engage_stance) != "" };
		private _screen = [_unit,_to,_point,_target,_pose] call bcombat_fnc_position_screen;
		private _exposed = ([_from, _to, _point, _unit, _target] call bcombat_fnc_cover_path_term) select 1;
		private _reverse = [_unit,_pos,_episode] call bcombat_fnc_position_reversal;
		// A straight line through a solid surface is a poor arrival
		// estimate. Leave doors and floors to native building travel.
		private _detour = _type == 2 && { lineIntersects [_from vectorAdd [0,0,0.85],_to vectorAdd [0,0,0.85],_unit,_target] };
		if (_detour) then { _delay = _delay + 3; _eta = _eta + 3; };
		if (_age + _eta >= bcombat_initiative_memory_seconds || { time + _eta + 2 >= _until }) then { continue };
		private _progress = 0;
		private _duty = _episode getOrDefault ["duty",[]];
		if (_duty isNotEqualTo [] && { !((_duty select 6) select 3) }) then {
			private _goal = (_duty select 6) select 0;
			_progress = 0.3 * ((_from distance2D _goal) - (_to distance2D _goal));
		};
		private _terms = [];
		private _score = [_age,_distance,_exposed,_pose,_short,_reverse,_screen,_level,_delay,_progress,_terms] call bcombat_fnc_position_value;
		private _meta = createHashMapFromArray [
			["class","hard"], ["height","low"], ["threatASL",_point], ["intent","position"], ["engage",_pose],
			["score",_score], ["projection",[_eta,_exposed,_screen,_terms]], ["origin",_area select 0],
			["sighting",time - _age], ["epoch",_episode getOrDefault ["epoch",-1]]
		];
		_options pushBack ["position", _score, [_pos, _obj, _type, _meta]];
		_paths = _paths + 1;
		if (_paths >= 10) then { break };
	};
	// Keep the bare edge as a last resort when there is no
	// protected firing slot. A corner does not screen the torso.
	if (_paths == 0) then {
		[_unit,_target,_point,_age,_episode,_options,_blockers,_reservations,_stances] call bcombat_fnc_position_end;
	};
	_stats append [_n,_checked,_lanes,_paths];
};

bcombat_fnc_position_fresh = {
	params ["_unit", "_target", "_stamp"];
	private _trip = _unit getVariable ["bcombat_position_trip",[]];
	if (_trip isEqualTo [] || { _trip select 0 != group _unit }) exitWith { true };
	if (_trip select 1 == _target) exitWith { _stamp > (_trip select 2) + 0.1 };
	((_trip param [7,[]]) findIf { _x select 0 == _target && { _stamp <= (_x select 1) + 0.1 } }) < 0
};

// Carry only the time of each previously used sighting, never a hidden
// target position. Changing focus and back cannot buy another journey.
bcombat_fnc_position_depart = {
	params ["_unit","_target","_pos","_meta"];
	private _old = _unit getVariable ["bcombat_position_trip",[]];
	private _spent = [];
	if (_old isNotEqualTo [] && { _old select 0 == group _unit }) then {
		_spent = (_old param [7,[]]) + [[_old select 1,_old select 2]];
		_spent = _spent select { alive (_x select 0) && { _x select 0 != _target }
			&& { time - (_x select 1) < bcombat_initiative_memory_seconds } };
	};
	_unit setVariable ["bcombat_position_trip",[group _unit,_target,_meta get "sighting",getPosATL _unit,_pos,time,_meta get "origin",_spent]];
};

bcombat_fnc_position_compare = {
	params ["_unit", "_target", "_point", "_age", "_level", "_bold", "_options", "_episode"];
	private _hold = [_unit] call bcombat_fnc_cover_hold;
	private _duty = _episode get "duty";
	private _route = !((_duty select 6) select 3);
	private _gap = if ((_hold select 7) < 0) then { 0 } else { (_unit distance2D (_hold select 0)) - (_hold select 7) };
	if (time >= (_hold select 3) && { _level <= 25 } && { _route || { _gap > 2 } }) then {
		_options pushBack ["resume", 4 + ((_gap max 0) min 7) + (_age min 12) * 0.3];
	};
	if (bcombat_position_memory && { "view" in _episode }) then {
		(_episode get "view") params ["_enemy", "_where", "_pose", "_when", "_angle"];
		if (_target == _enemy && { _unit distance2D _where < 1 } && { _angle distance2D _point < 2 }
			&& { ([_unit] call bcombat_fnc_stance_get) == _pose } && { time - _when < 5 }) then {
			_options pushBack ["continue", 18 - 2 * (time - _when)];
		};
	};
	private _search = (bcombat_position_limit == 0 || { (_episode get "legs") < bcombat_position_limit }) && { time + 4 < (_hold select 4) }
		&& { _level <= 25 && { _age >= 0 } && { _age < bcombat_initiative_memory_seconds - 1 } }
		&& { [_unit,_target,time - _age] call bcombat_fnc_position_fresh };
	private _stats = [];
	if (_search) then {
		[_unit, _target, _point, _age, _episode, _options, _stats] call bcombat_fnc_position_moves;
	};
	private _winner = [_options] call bcombat_fnc_utility_best;
	_episode set ["last", [time, _age, _level, _search, _options apply { _x select [0,2] }, _winner select 0, _stats]];
	_episode set ["next", time + 2.5 + (1 - _bold)];
	[{ format ["position unit=%1 target=%2 decision=%3", _unit, _target, _episode get "last"] }, 30] call bcombat_fnc_debug;
	_winner
};

// Recheck the moving parts at first issue. A replacement, renewed fire or
// a changed bearing leaves the earlier STOP with its original owner.
bcombat_fnc_position_launch = {
	params ["_unit", "_target", "_cover"];
	if ("closer" in (_cover select 3)) exitWith { [_unit, _cover] call bcombat_fnc_place_launch };
	private _episode = [_unit, "episode", createHashMap] call bcombat_fnc_cover_field;
	private _meta = _cover select 3;
	private _epoch = _meta getOrDefault ["epoch",-1];
	private _eta = (_meta getOrDefault ["projection",[4]]) select 0;
	private _ok = if (_epoch >= 0) then {
		[_unit,_target] call bcombat_fnc_position_free
			&& { ([group _unit] call bcombat_fnc_group_halt_state) isEqualTo [true,_epoch] }
			&& { (_cover select 0) inArea ([_unit] call bcombat_fnc_position_area) }
	} else {
		[_unit,_target,_episode,_cover select 0] call bcombat_fnc_position_permitted
			&& { time + _eta + 2 < ((_episode get "limits") select 1) }
	};
	if (!_ok || { !([_unit] call bcombat_fnc_is_in_detail_range) }
		|| { !([_unit,_cover select 0] call bcombat_fnc_position_cohesive) }
		|| { _unit distance2D (_cover select 0) > (bcombat_cover_radius select ((_cover select 2) == 1)) }
		|| { time - (_unit getVariable ["bcombat_fire_time",-1e6]) < 2 }
		|| { time - (_unit getVariable ["bcombat_last_hit",-1e6]) < 2 }
		|| { (_unit getVariable ["bcombat_suppression_level", 0]) > 25 }
		|| { time - (_unit getVariable ["bcombat_suppression_time", -1e6]) < 2 }
		|| { ([_unit, _target] call bcombat_fnc_is_target_ignored) }) exitWith { false };
	private _raw = _unit targetKnowledge _target;
	[_unit,_target,_raw] call bcombat_fnc_position_observe;
	private _anchor = [_unit,[_raw,time] call bcombat_fnc_knowledge_from_raw] call bcombat_fnc_anchor_from_knowledge;
	if !(_anchor select 0) exitWith { false };
	([_unit,_target,_raw,_anchor select 1] call bcombat_fnc_position_evidence) params ["_age","_point","_stamp"];
	if (_age < 0 || { _age + _eta >= bcombat_initiative_memory_seconds }
		|| { _point distance2D (_meta get "threatASL") >= 2 }
		|| { !([_unit,_target,_stamp] call bcombat_fnc_position_fresh) }) exitWith { false };
	_meta set ["sighting",_stamp];
	true
};


// A forecast is worth one prompt attempt to check the real opening.
// Both comparison and execution require the same recent physical landing.
bcombat_fnc_position_check = {
	params ["_unit","_target"];
	private _trip = _unit getVariable ["bcombat_position_trip",[]];
	private _meta = _unit getVariable ["bcombat_cover_meta",[]];
	_trip isNotEqualTo [] && { _trip select 0 == group _unit && { _trip select 1 == _target } }
		&& { _unit distance2D (_trip select 4) < 1.6 }
		&& { time - (_meta param [5,-1e6]) < 5 && { (_meta select 5) >= (_trip select 5) } }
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
