// ----------------------------------------
// bCombat Library: advance.sqf
// ----------------------------------------
// Advance under contact. In COMBAT Arma plans one short trip at a time and then waits, and while the squad's own alarm
// is up long strides cannot borrow AWARE, so a soldier on a live MOVE route can make very little ground with nothing
// ahead of him but open ground. Here a soldier of an AI-led squad who has gained no ground on that duty for a while is
// offered a protected position farther along it, in the shared voluntary comparison (bcombat_fnc_initiative_try),
// against staying, fighting from here and ordinary travel.
//
// The duty is the group's own: the live MOVE waypoint for a leader whose plan is that waypoint, the formation slot for
// a follower of such a leader. Nothing here creates, moves or completes a waypoint, and no order is replayed: the cover
// task carries the soldier and its ordinary release hands him back to the route (a leader follows himself) or to his
// leader (a follower).

// Seconds a leader and a follower must have spent on the duty without gaining a step toward the squad's waypoint
// before an offer. In COMBAT Arma moves a leader in short legs with short stops (median about 2 s each in
// bench_advance_contact), so no single stop is long: the stall is the rate. A step in this time is about 0.4 m/s.
bcombat_advance_stood = [10, 8];
bcombat_advance_step = 4;
// Least gain toward the duty point (m) for a leader and a follower, and the longest trip (m).
bcombat_advance_gain = [8, 4];
bcombat_advance_reach = 40;
// Half-width (m) of the lane searched toward the duty point, and how far past that point it runs. A leader's landing
// must also stay this close to his squad's middle.
bcombat_advance_slot = 10;
bcombat_advance_squad = 50;
// Seconds between two searches by one soldier, whatever they found.
bcombat_advance_retry = 4;
// Value of a metre gained along the duty, in the voluntary comparison's units (as for a positioning trip).
bcombat_advance_metre = 0.3;

// Seconds since he last gained a step toward the squad's waypoint while on its duty: [since, waypoint, distance then,
// last check]. The clock starts over when the waypoint moves, and when a check finds an order of somebody else's or
// no route duty (bcombat_fnc_advance_block). bCombat's own cover moves and holds keep it running: in a fight they are
// most of what stops a leader (bench_advance_contact), so the first lull after one can carry him on. A gap longer
// than any hold starts it over too.
bcombat_fnc_advance_stood_for = {
	params ["_unit", "_wpPos"];
	private _d = _unit distance2D _wpPos;
	private _clock = _unit getVariable ["bcombat_advance_since", []];
	if (_clock isEqualTo [] || { (_clock select 1) distance2D _wpPos > 3 } || { time - (_clock select 3) > 20 }
		|| { (_clock select 2) - _d >= bcombat_advance_step }) then {
		_clock = [time, _wpPos, _d, time];
		_unit setVariable ["bcombat_advance_since", _clock];
	};
	_clock set [3, time];
	time - (_clock select 0)
};

// [duty point AGL, is leader] or [] when the soldier owes no movement to the group's live MOVE route. A plan anywhere
// but the waypoint (a personal or script Move, a regroup) belongs to somebody else's order. A follower Arma has set on
// an attack of his own still owes his slot: his leader's route goes on without him. The bound does not end that
// attack (the cover move carries an attacking soldier by moveTo or a hop, as a halt does), it only moves where he
// fights it from.
bcombat_fnc_advance_duty = {
	params ["_unit"];
	private _grp = group _unit;
	private _leader = leader _grp;
	(_grp call bcombat_fnc_group_get_waypoint) params ["_goal", "", "_type", "_done"];
	if (_done || { _type != "MOVE" } || { isNull _leader } || { !alive _leader } || { !([_leader] call bcombat_fnc_cover_duty_ai) }
		|| { currentCommand _leader != "MOVE" }) exitWith { [] };
	(expectedDestination _leader) params [["_route", []], ["_routeMode", ""]];
	if (_routeMode != "LEADER PLANNED" || { count _route < 2 } || { _route distance2D _goal >= 3 }) exitWith { [] };
	if (_unit == _leader) exitWith { [_goal, true] };
	if (formLeader _unit != _leader || { formationLeader _unit != _leader }) exitWith { [] };
	if ([_unit] call bcombat_fnc_in_engine_attack) exitWith { [formationPosition _unit, false] };
	if !([_unit] call bcombat_fnc_in_formation) exitWith { [] };
	(expectedDestination _unit) params [["_slot", []], ["_mode", ""]];
	if (_mode != "FORMATION PLANNED" || { count _slot < 2 }) exitWith { [] };
	[_slot, false]
};

// Why the soldier gets no offer now, or "" when he does. The setting and scope first, then mission and player
// ownership, the duty, how long he has gone without progress on it, and last what can change from one moment to the
// next. The clock runs before those: a soldier who fires from where he stands is still not getting anywhere.
bcombat_fnc_advance_block = {
	params ["_unit", "_target"];
	if (!bcombat_allow_advance_bounds || { !bcombat_allow_cover } || { !bcombat_allow_initiative }) exitWith { "disabled" };
	if (!([_unit] call bcombat_fnc_is_ai_unit) || { !local group _unit }) exitWith { "not eligible" };
	if ([_unit] call bcombat_fnc_is_player_led) exitWith { _unit setVariable ["bcombat_advance_since", nil]; "player-led" };
	private _cmd = currentCommand _unit;
	if !(_cmd in ["", "MOVE"] || { _unit != leader _unit && { _cmd in bcombat_engine_attack_commands } }) exitWith {
		if !([_unit] call bcombat_fnc_cover_owns_stop) then { _unit setVariable ["bcombat_advance_since", nil]; };
		"command"
	};
	if (getForcedSpeed _unit >= 0 || { !([_unit] call bcombat_fnc_can_move_to_cover) }
		|| { ["AUTOCOMBAT", "SUPPRESSION", "COVER", "FIREWEAPON", "TARGET", "AUTOTARGET"] findIf { !(_unit checkAIFeature _x) } >= 0 }
		|| { toUpper unitPos _unit != "AUTO" && { toUpper unitPos _unit != toUpper (_unit getVariable ["bcombat_stance", ""]) } }) exitWith { "mission lock" };
	if !([_unit] call bcombat_fnc_may_open_fire) exitWith { _unit setVariable ["bcombat_advance_since", nil]; "hold fire" };
	if (isNull _target || { !alive _target } || { !([_unit, _target] call bcombat_fnc_is_enemy) }) exitWith { "no enemy" };
	private _duty = [_unit] call bcombat_fnc_advance_duty;
	if (_duty isEqualTo []) exitWith { _unit setVariable ["bcombat_advance_since", nil]; "no route duty" };
	_duty params ["_goal", "_leads"];
	if (_unit distance2D _goal < (bcombat_advance_gain select !_leads) + 2) exitWith { _unit setVariable ["bcombat_advance_since", nil]; "there" };
	private _stood = [_unit, ((group _unit) call bcombat_fnc_group_get_waypoint) select 0] call bcombat_fnc_advance_stood_for;
	if (vectorMagnitude velocity _unit >= 0.3) exitWith { "moving" };
	if (_stood < (bcombat_advance_stood select !_leads)) exitWith { "not stood long" };
	if (behaviour _unit != "COMBAT" || { !([_unit] call bcombat_fnc_is_in_detail_range) }) exitWith { "not in a fight" };
	if ([_unit] call bcombat_fnc_has_task || { !([_unit, bcombat_task_prio_initiative, "move"] call bcombat_fnc_owner_may_act) }
		|| { !isNil { _unit getVariable "bcombat_cover_retry" } }
		|| { [_unit] call bcombat_fnc_grenade_evading } || { [_unit] call bcombat_fnc_scout_active }) exitWith { "busy" };
	if ((_unit getVariable ["bcombat_suppression_level", 0]) > 25
		|| { time - (_unit getVariable ["bcombat_last_hit", -1e6]) < 2 }
		|| { time - (_unit getVariable ["bcombat_suppression_time", -1e6]) < 2 }) exitWith { "under fire" };
	if (time < (_unit getVariable ["bcombat_advance_next", -1])) exitWith { "searched lately" };
	""
};

// [duty point AGL, is leader, seconds stood] when an offer is permitted, else [].
bcombat_fnc_advance_free = {
	params ["_unit", "_target"];
	if (([_unit, _target] call bcombat_fnc_advance_block) != "") exitWith { [] };
	([_unit] call bcombat_fnc_advance_duty) params ["_goal", "_leads"];
	[_goal, _leads, time - ((_unit getVariable "bcombat_advance_since") select 0)]
};

// Ordinary travel ("advance" in the comparison) to a soldier who has stood on his duty longer than his offer needs:
// Arma is not moving him, so carrying on is worth less the longer that lasts. Never below a quarter.
bcombat_fnc_advance_travel_value = {
	params ["_base", "_stood", "_wait"];
	_base * ((_wait / (_stood max _wait)) max 0.25)
};

// Offer protected landings along the duty. Each is a cover slot the soldier would be screened in, crouched, against
// the perceived threat, and closer to his duty point. Scored with the positioning value (lib/position.sqf), plus the
// metres gained. A firing pose earns the engagement part. Evaluation issues no command and takes no claim.
bcombat_fnc_advance_offer = {
	params ["_s"];
	private _unit = _s get "unit";
	private _target = _s get "target";
	private _point = _s get "point";
	if ((_s get "distance") < bcombat_halt_min_distance) exitWith {};
	private _duty = [_unit, _target] call bcombat_fnc_advance_free;
	if (_duty isEqualTo []) exitWith {};
	_duty params ["_goalAGL", "_leads", "_stood"];
	_s set ["advanceSearch", time + bcombat_advance_retry];
	// Only a soldier who has the offer learns that his ordinary travel has stalled.
	private _options = _s get "options";
	private _travel = _options findIf { (_x select 0) == "advance" };
	if (_travel >= 0) then {
		private _option = _options select _travel;
		_option set [1, [_option select 1, _stood, bcombat_advance_stood select !_leads] call bcombat_fnc_advance_travel_value];
	};
	if (bcombat_position_frame != diag_frameNo) then {
		bcombat_position_frame = diag_frameNo;
		bcombat_position_scans = 0;
	};
	bcombat_position_scans = bcombat_position_scans + 1;

	private _from = getPosASL _unit;
	// The run's exposure is charged against standing still. A soldier unscreened where he stands is in view for the
	// same seconds whether he runs or waits, so for him only the exposure beyond the run's own length counts.
	private _open = ([_unit, _from, _point, _target, _s get "stance"] call bcombat_fnc_position_screen) < 2;
	private _goal = AGLToASL _goalAGL;
	private _ahead = _from distance2D _goal;
	private _reach = (bcombat_advance_reach min (bcombat_cover_radius select 0)) min (_ahead + bcombat_advance_slot);
	if (_reach < bcombat_halt_min_travel) exitWith {};
	private _dir = _from getDir _goal;
	private _area = [_from getPos [_reach / 2, _dir], [bcombat_advance_slot, 2 * bcombat_advance_slot] select _leads, _reach / 2 + 2, _dir, true];
	private _squad = [];
	if (_leads) then {
		private _others = (units group _unit) select { alive _x && { _x != _unit } };
		if (_others isNotEqualTo []) then {
			private _sum = [0, 0, 0];
			{ _sum = _sum vectorAdd getPosATL _x; } forEach _others;
			_squad = _sum vectorMultiply (1 / count _others);
		};
	};
	private _slots = [];
	private _anchor = [true, _point];
	private _pool = [_unit, _target, _reach, 0, _area, [_anchor, _reach, [], _slots], [_from, _anchor], true] call bcombat_fnc_cover_collect;
	private _reservations = _pool param [3, []];
	private _stances = [_unit] call bcombat_fnc_cover_peek_stances;
	private _blockers = [_unit, _reach + bcombat_cover_fight_lane_length, _reservations] call bcombat_fnc_cover_lane_blockers;
	private _level = _unit getVariable ["bcombat_suppression_level", 0];
	private _age = _s get "seen";
	if (_age < 0) then { _age = 10 max (_s get "age"); };
	private _least = bcombat_advance_gain select !_leads;
	private _ranked = [];
	{
		_x params ["_to", "", "_type"];
		private _gain = _ahead - (_to distance2D _goal);
		private _d = _from distance2D _to;
		if (_type != 1 && { _gain >= _least } && { _d >= bcombat_halt_min_travel } && { _d <= _reach }) then {
			_ranked pushBack [-_gain, _forEachIndex];
		};
	} forEach _slots;
	_ranked sort true;
	private _checked = 0;
	private _offered = 0;
	{
		_x params ["_negGain", "_idx"];
		if (_checked >= 10 || { _offered >= 4 }) then { break };
		(_slots select _idx) params ["_to", "_obj", "_type"];
		private _pos = ASLToAGL _to;
		if (_squad isNotEqualTo [] && { _pos distance2D _squad > bcombat_advance_squad }) then { continue };
		if ([group _unit, _to, _reservations] call bcombat_fnc_cover_is_reserved || { [_to, _unit] call bcombat_fnc_cover_is_occupied }
			|| { _type == 2 && { !([_to, _unit] call bcombat_fnc_cover_pos_clear) } }) then { continue };
		_checked = _checked + 1;
		// Screened crouching, at two of the three torso heights. A firing slot alone is not protection.
		private _screen = [_unit, _to, _point, _target, "Middle"] call bcombat_fnc_position_screen;
		if (_screen < 2) then { continue };
		private _pose = [_unit, _to, _point, _target, _stances, -1] call bcombat_fnc_cover_spot_engage_stance;
		if (_pose != "" && { [_to, _point, _blockers] call bcombat_fnc_cover_lane_blocked }) then { _pose = ""; };
		if (_pose != "") then { _screen = [_unit, _to, _point, _target, _pose] call bcombat_fnc_position_screen; };
		private _d = _from distance2D _to;
		private _delay = 0.6 * abs ((_to select 2) - (_from select 2));
		// A wall in the straight line means going round it.
		if (lineIntersects [_from vectorAdd [0, 0, 0.85], _to vectorAdd [0, 0, 0.85], _unit, _obj]) then { _delay = _delay + 3; };
		private _exposed = ([_from, _to, _point, _unit, _target] call bcombat_fnc_cover_path_term) select 1;
		if (_open) then { _exposed = (_exposed - _d) max 0; };
		private _progress = bcombat_advance_metre * (-_negGain);
		private _terms = [];
		private _score = [_age, _d, _exposed, _pose, true, false, _screen, _level, _delay, _progress, _terms] call bcombat_fnc_position_value;
		private _meta = createHashMapFromArray [
			["class", "hard"], ["height", "low"], ["threatASL", _point], ["intent", "advance"], ["engage", _pose],
			["score", _score], ["projection", [1 + _d / 3.5 + _delay, _exposed, _screen, _terms]], ["gain", -_negGain]
		];
		_options pushBack ["bound", _score, [_pos, _obj, _type, _meta]];
		_offered = _offered + 1;
		[{ format ["advance offer unit=%1 score=%2 d=%3 gain=%4 exposed=%5 screen=%6 pose=%7 delay=%8 terms=%9",
			_unit, _score toFixed 1, _d toFixed 0, (-_negGain) toFixed 0, _exposed toFixed 1, _screen, _pose, _delay toFixed 1, _terms apply { _x toFixed 1 }] }, 30] call bcombat_fnc_debug;
	} forEach _ranked;
	_s set ["advanceProbes", [count _slots, count _ranked, _checked, _offered]];
	[{ format ["advance search unit=%1 leads=%2 stood=%3 ahead=%4 slots=%5 ranked=%6 checked=%7 offered=%8",
		_unit, _leads, _stood toFixed 1, _ahead toFixed 0, count _slots, count _ranked, _checked, _offered] }, 30] call bcombat_fnc_debug;
};

// The comparison and this commit run in one unscheduled call, and voluntary_commit has rechecked the order and the
// task slot. The executor revalidates the move at its own launch.
bcombat_fnc_advance_commit = {
	params ["_s", "_chosen"];
	private _unit = _s get "unit";
	private _cover = _chosen select 2;
	private _pos = _cover select 0;
	if !([_unit, _pos] call bcombat_fnc_can_move_to_cover) exitWith { "" };
	if !([_unit, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_initiative, [_cover, _s get "target", "advance", -1]] call bcombat_fnc_task_set) exitWith { "" };
	[_unit, _pos, 25] call bcombat_fnc_cover_blacklist_add;
	_unit setVariable ["bcombat_advance_since", nil];
	"bound"
};
