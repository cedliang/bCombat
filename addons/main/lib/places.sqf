// ----------------------------------------
// bCombat Library: places.sqf
// ----------------------------------------
// Cover to cover with no order (docs/plans/cover_to_cover.md). A soldier whose squad knows of an enemy and has nowhere to
// go asks whether a place near him is better to fight from than his own. His own place and the others are judged by one rule:
//
//   worth = what he can fight from it - what it leaves open to the enemies his squad knows - what it costs to get there
//
// Enemies are those a living member of his own squad has had in view inside bcombat_place_seen, at the place the squad
// believes them to be, and whoever last shot at him if his squad has a place for that one. Nothing here reads where an
// enemy is.
//
// A trip is offered in RED alone, behind the dev feature Cover: to a cover nearer the enemy, while a squadmate has an enemy in
// view or fires. The offer joins the options of bcombat_fnc_initiative_try. Nobody is told to go or to cover.
//
// The trace: at level 2 of the action records (lib/action.sqf) each sweep of such a soldier writes one PLACE line, and SPOT
// lines with the places near him about every six seconds. It gives no command and rolls no die.

// How long a sighting of his squad counts (s), and how many of its enemies are asked about each place, the latest first.
bcombat_place_seen = 30;
bcombat_place_enemies = 5;
// How many of them the way to a closer cover is asked against. It must be out of view of every one.
bcombat_place_watchers = 12;
// The longest trip (m) in YELLOW and in RED, and a leader's.
bcombat_place_trip = [15, 25];
bcombat_place_trip_leader = 6;
// How far from his leader (YELLOW) or from the nearest living squadmate (RED) a place may lie (m).
bcombat_place_spread = [25, 50];
// Nobody goes by himself nearer than this to a place an enemy is known at (m).
bcombat_place_near = 30;
// Places judged in one search, and slots looked at to find them.
bcombat_place_judged = [8, 24];

// Points. A place an enemy can be fought from is worth bcombat_place_fight for the first enemy it shows, half for the
// second, a quarter for the next. A forecast counts bcombat_place_doubt of a view he has, and the second number of that once
// his own place has shown nobody for bcombat_place_use seconds although it should. From a spot open to that enemy it is
// worth half.
bcombat_place_fight = 16;
bcombat_place_doubt = [0.6, 0.25];
bcombat_place_use = 12;
// What a place leaves open, for each enemy: nothing between them; he kneels behind something low and fires over it; hidden
// but for the head of a standing man; hidden standing. The worst counts in full, each further one half. The shares of the
// last three are measured (docs/research/position_replay.md).
bcombat_place_risk = 10;
bcombat_place_open = [2, 0.56, 0.2, 0.1];
// The same asked of two points beside the first enemy (degrees), since the next one is seldom where the last one was. A place
// in the middle of a wall covers from these and one just inside its end does not. Each counts this much of an enemy.
bcombat_place_sides = [25, 0.3];
// The trip: points for each second, and for each second in view of the first enemy on the way. The second number is a run's
// price against a man on one knee (measured), times points. Half where a squadmate is firing.
bcombat_place_second = 0.5;
bcombat_place_seen_second = 0.7;
bcombat_place_pace = 3.2;
// RED: points for each metre nearer to the nearest enemy.
bcombat_place_nearer = 0.45;

// The enemies his squad has had in view: [enemy, place of a standing man, place of a kneeling man, seconds since], the
// latest first. One answer serves the squad for a second.
bcombat_fnc_place_known = {
	params ["_unit"];
	private _group = group _unit;
	(_group getVariable ["bcombat_place_known", [-1e6, []]]) params ["_at", "_known"];
	if (time - _at < 1) exitWith { _known };
	private _order = [];
	{
		_x params ["", "_who", "", "", "", "_age"];
		if (isNull _who || { _age >= bcombat_place_seen } || { !alive _who } || { captive _who } || { !(_who isKindOf "CAManBase") }
			|| { !([_unit, _who] call bcombat_fnc_is_enemy) }) then { continue };
		_order pushBack [_age, count _order, _who];
	} forEach (_unit targetsQuery [objNull, sideUnknown, "", [], 0]);
	_order sort true;
	_known = [];
	{
		if (count _known >= bcombat_place_watchers) then { break };
		private _enemy = _x select 2;
		private _age = [_unit, _enemy] call bcombat_fnc_squad_view_age;
		if (_age < 0 || { _age >= bcombat_place_seen }) then { continue };
		private _place = [_unit, _enemy] call bcombat_fnc_place_of;
		if (_place isEqualTo []) then { continue };
		_known pushBack [_enemy, _place, _place vectorAdd [0, 0, -bcombat_blind_kneel_drop], _age];
	} forEach _order;
	private _ages = [];
	{ _ages pushBack [_x select 3, _forEachIndex]; } forEach _known;
	_ages sort true;
	_known = _ages apply { _known select (_x select 1) };
	_group setVariable ["bcombat_place_known", [time, _known]];
	_known
};

// Where his squad believes an enemy to be, as the eyes of a standing man, or [].
bcombat_fnc_place_of = {
	params ["_unit", "_enemy"];
	private _what = _unit targetKnowledge _enemy;
	([_unit, [_what select 0 || { _what select 1 }, 0, _what select 5, _what select 6]] call bcombat_fnc_anchor_from_knowledge) params ["_ok", "_place"];
	[[], _place] select _ok
};

// The enemies a place is judged against: the squad's latest, and whoever last shot at him.
bcombat_fnc_place_against = {
	params ["_unit"];
	private _list = ([_unit] call bcombat_fnc_place_known) select [0, bcombat_place_enemies];
	(_unit getVariable ["bcombat_suppression_threat", [objNull, -1e6]]) params ["_shooter", "_when"];
	private _age = time - _when;
	if (_age < bcombat_place_seen && { !isNull _shooter } && { alive _shooter } && { _list findIf { _x select 0 == _shooter } < 0 }
		&& { [_unit, _shooter] call bcombat_fnc_is_enemy }) then {
		private _place = [_unit, _shooter] call bcombat_fnc_place_of;
		if (_place isNotEqualTo []) then { _list pushBack [_shooter, _place, _place vectorAdd [0, 0, -bcombat_blind_kneel_drop], _age]; };
	};
	_list
};

// What one place is to him against each enemy, a number for each: 0 open and shows nothing, 1 open and shows the enemy,
// 2 low cover he can fire over kneeling, 3 cover he can fire over standing, 4 hidden while kneeling, 5 hidden standing.
bcombat_fnc_place_ask = {
	params ["_unit", "_pos", "_against", "_stances", "_blockers", "_range"];
	_against apply {
		_x params ["_enemy", "_at", "_low"];
		private _safe = [_at, _pos vectorAdd [0, 0, 0.6], _unit, _enemy] call bcombat_fnc_is_hard_occluded;
		private _pose = if (_pos distance2D _at > _range || { [_pos, _at, _blockers] call bcombat_fnc_cover_lane_blocked }) then { "" } else {
			[_unit, _pos, _low, _enemy, _stances, -1] call bcombat_fnc_cover_spot_engage_stance
		};
		if (!_safe) then { parseNumber (_pose != "") } else {
			switch (_pose) do {
				case "Middle": { 2 };
				case "Up": { 3 };
				default { [4, 5] select ([_at, _pos vectorAdd [0, 0, 1.3], _unit, _enemy] call bcombat_fnc_is_hard_occluded) };
			}
		}
	}
};

// How many of the two points beside the first enemy a place covers him from.
bcombat_fnc_place_ask_sides = {
	params ["_unit", "_pos", "_against"];
	private _at = (_against select 0) select 1;
	private _away = _pos distance2D _at;
	private _dir = _pos getDir _at;
	{
		private _side = _pos getPos [_away, _dir + _x];
		_side set [2, (getTerrainHeightASL _side) + 1.5];
		[_side, _pos vectorAdd [0, 0, 0.6], _unit, objNull] call bcombat_fnc_is_hard_occluded
	} count [bcombat_place_sides select 0, -(bcombat_place_sides select 0)]
};

// For the trace: the shortest step to either side of a place (m, up to 3) from which a kneeling man would see one of the first
// three enemies weighed, 0 for none. The step is where a wall ends, so he stands beside his cover there and not behind it.
// Returns [metres, which of those enemies, how many of the others weighed have a kneeling man in view there].
bcombat_fnc_place_ask_step = {
	params ["_unit", "_pos", "_against"];
	private _found = [0, -1, 0];
	{
		private _metres = _x;
		{
			_x params ["_enemy", "", "_low"];
			private _dir = _pos getDir _low;
			private _which = _forEachIndex;
			{
				private _to = _pos getPos [_metres, _dir + _x];
				_to set [2, _pos select 2];
				if (!lineIntersects [_pos vectorAdd [0, 0, 0.85], _to vectorAdd [0, 0, 0.85], _unit]
					&& { ([_unit, "VIEW", _enemy] checkVisibility [_to vectorAdd [0, 0, 1.05], _low]) > bcombat_visibility_threshold }) exitWith {
					private _others = _against select { _x select 0 != _enemy };
					_found = [_metres, _which, { !([_x select 1, _to vectorAdd [0, 0, 1.05], _unit, _x select 0] call bcombat_fnc_is_hard_occluded) } count _others];
				};
			} forEach [90, -90];
			if (_found select 0 > 0) then { break };
		} forEach (_against select [0, 3]);
		if (_found select 0 > 0) then { break };
	} forEach [1, 2, 3];
	_found
};

// Points of a place from these answers. _views are the seconds since he had each enemy in view from there (-1 for never),
// empty for a place he is not at. _blind is how long his place has shown him nobody. Returns [fight, risk].
bcombat_fnc_place_points = {
	params ["_answers", "_ages", "_sides", ["_views", []], ["_blind", 0]];
	private _fights = [];
	private _risks = [];
	{
		private _fresh = 1 - (_ages select _forEachIndex) / 45;
		if (_x in [1, 2, 3]) then {
			private _seen = _views param [_forEachIndex, -1];
			private _trust = switch (true) do {
				case (_seen >= 0 && { _seen < 3 }): { 1 };
				case (_views isNotEqualTo [] && { _blind >= bcombat_place_use }): { bcombat_place_doubt select 1 };
				default { bcombat_place_doubt select 0 };
			};
			_fights pushBack (_fresh * _trust * ([1, 0.5] select (_x == 1)));
		};
		_risks pushBack (_fresh * (bcombat_place_open select ([0, 0, 1, 1, 2, 3] select _x)));
	} forEach _answers;
	{ _x sort false; } forEach [_fights, _risks];
	private _fight = 0;
	{ _fight = _fight + _x * ([1, 0.5, 0.25] param [_forEachIndex, 0]); } forEach _fights;
	private _risk = (2 - _sides) * (bcombat_place_sides select 1) * (bcombat_place_open select 0);
	{ _risk = _risk + _x * ([0.5, 1] select (_forEachIndex == 0)); } forEach _risks;
	[bcombat_place_fight * _fight, bcombat_place_risk * _risk]
};

// The price of a trip: [points, seconds, metres in view of the first two enemies].
bcombat_fnc_place_way = {
	params ["_unit", "_from", "_to", "_type", "_against", "_covered"];
	private _metres = _from distance2D _to;
	private _seconds = 1.5 + _metres / bcombat_place_pace + 0.6 * abs ((_to select 2) - (_from select 2)) + ([0, 2] select (_type == 1));
	// Nothing says that he can walk through a wall: a way round is longer.
	if (_type != 1 && { lineIntersects [_from vectorAdd [0, 0, 0.85], _to vectorAdd [0, 0, 0.85], _unit] }) then { _seconds = _seconds + 3; };
	private _seen = 0;
	{
		private _open = ([_from, _to, _x select 1, _unit, _x select 0, true] call bcombat_fnc_cover_path_term) select 1;
		_seen = _seen + _open * ([0.5, 1] select (_forEachIndex == 0));
	} forEach (_against select [0, 2]);
	[bcombat_place_second * _seconds + bcombat_place_seen_second * 1.7 * _seen / bcombat_place_pace * ([1, 0.5] select _covered), _seconds, _seen]
};

// Whether the whole straight way is out of view of every one of these enemies: hard cover at each of its samples.
bcombat_fnc_place_way_hidden = {
	params ["_unit", "_from", "_to", "_watchers"];
	_watchers findIf { (([_from, _to, _x select 1, _unit, _x select 0, true] call bcombat_fnc_cover_path_term) select 1) > 0.05 } < 0
};

// Whether a squadmate has fired in the last seconds.
bcombat_fnc_place_covered = {
	params ["_unit"];
	(units _unit) findIf { _x != _unit && { alive _x } && { time - (_x getVariable ["bcombat_fire_time", -1e6]) < 3 } } >= 0
};

// The slots worth judging within _reach of where he stands, at least _least metres nearer to the nearest enemy known:
// [distance from _from, number, slot, metres nearer]. Everything that is settled without a
// line test is settled here. _red and _leader pick the limits.
bcombat_fnc_place_slots = {
	params ["_unit", "_from", "_against", "_reach", "_red", "_left", ["_indoors", true], ["_least", -1e3]];
	private _point = (_against select 0) select 1;
	private _anchor = [true, _point];
	private _slots = [];
	private _here = getPosASL _unit;
	(bcombat_cover_radius apply { _x min _reach }) params ["_objects", "_houses"];
	if (!_indoors) then { _houses = 0; };
	private _pool = [_unit, (_against select 0) select 0, _objects, _houses, [getPosATL _unit, _reach, _reach, 0, false],
		[_anchor, _reach, [], _slots], [_here, _anchor], true] call bcombat_fnc_cover_collect;
	private _reservations = _pool param [3, []];
	private _mates = ((units _unit) select { _x != _unit && { alive _x } }) apply { getPosASL _x };
	private _leader = getPosASL leader _unit;
	private _isLeader = _unit == leader _unit;
	private _group = group _unit;
	private _places = _against apply { _x select 1 };
	private _now = selectMin (_places apply { _x distance2D _from });
	private _found = [];
	{
		_x params ["_to"];
		private _metres = _from distance2D _to;
		if (_metres < bcombat_halt_min_travel || { _metres > _reach }) then { continue };
		private _then = selectMin (_places apply { _x distance2D _to });
		if (_then < bcombat_place_near || { _now - _then < _least }) then { continue };
		if (!_isLeader) then {
			private _gap = if (_red && { _mates isNotEqualTo [] }) then { selectMin (_mates apply { _x distance2D _to }) } else { _leader distance2D _to };
			if (_gap > (bcombat_place_spread select _red)) then { continue };
		};
		if (_mates findIf { _x distance2D _to < 3 && { abs ((_x select 2) - (_to select 2)) < 2 } } >= 0) then { continue };
		if (_left findIf { (_x select 0) distance2D _to < 2.5 && { time - (_x select 1) < 45 } } >= 0) then { continue };
		if ([_group, _to, _reservations] call bcombat_fnc_cover_is_reserved) then { continue };
		_found pushBack [_metres, _forEachIndex, _x, _now - _then];
	} forEach _slots;
	_found sort true;
	[_found, _reservations]
};

// Judges up to _count places of _found, near and far in turn: [distance, slot, answers, sides, way, nearer].
bcombat_fnc_place_judge = {
	params ["_unit", "_from", "_against", "_found", "_reservations", "_count", "_looked"];
	private _stances = [_unit] call bcombat_fnc_cover_peek_stances;
	private _range = [_unit] call bcombat_fnc_weapon_max_range;
	private _blockers = [_unit, 25 + bcombat_cover_fight_lane_length, _reservations] call bcombat_fnc_cover_lane_blockers;
	private _covered = [_unit] call bcombat_fnc_place_covered;
	private _first = _against select 0;
	private _gap = selectMin (_against apply { (_x select 1) distance2D _from });
	private _judged = [];
	private _n = count _found;
	private _budget = _n min _looked;
	for "_i" from 0 to (_budget - 1) do {
		private _j = if (_i mod 2 == 0) then { _i / 2 } else { _budget - 1 - floor (_i / 2) };
		(_found select round (_j * (_n - 1) / ((_budget - 1) max 1))) params ["_metres", "", "_slot"];
		_slot params ["_to", "", "_type"];
		// A place that leaves him open to the enemy he knows best is none.
		if !([_first select 1, _to vectorAdd [0, 0, 0.6], _unit, _first select 0] call bcombat_fnc_is_hard_occluded) then { continue };
		if (_type == 2 && { !([_to, _unit] call bcombat_fnc_cover_pos_clear) }) then { continue };
		private _answers = [_unit, _to, _against, _stances, _blockers, _range] call bcombat_fnc_place_ask;
		private _sides = [_unit, _to, _against] call bcombat_fnc_place_ask_sides;
		private _way = [_unit, _from, _to, _type, _against, _covered] call bcombat_fnc_place_way;
		_judged pushBack [_metres, _slot, _answers, _sides, _way, _gap - selectMin (_against apply { (_x select 1) distance2D _to })];
		if (count _judged >= _count) then { break };
	};
	_judged
};

// Why the question does not arise for him now, "" when it does.
bcombat_fnc_place_block = {
	params ["_unit", ["_travelling", false]];
	switch (true) do {
		case (!bcombat_allow_initiative || { !bcombat_allow_cover } || { !bcombat_allow_halt_cover }): { "switched off" };
		case !([_unit] call bcombat_fnc_is_ai_unit): { "ineligible" };
		case (!local group _unit || { [_unit] call bcombat_fnc_is_player_led }): { "not AI led" };
		case (behaviour _unit != "COMBAT"): { "not in combat" };
		case !(((group _unit) call bcombat_fnc_group_get_waypoint) select 3): { "on a route" };
		case (!_travelling && { [_unit] call bcombat_fnc_has_task }): { "task running" };
		case ([_unit] call bcombat_fnc_in_engine_attack): { "attack order" };
		case (currentCommand _unit == "STOP" && { !([_unit] call bcombat_fnc_cover_owns_stop) }): { "ordered to stop" };
		case !(currentCommand _unit in ["", "STOP"]): { "other command" };
		case (currentCommand _unit == "" && { !([_unit] call bcombat_fnc_search_order_free) }): { "private order" };
		case (currentCommand _unit == "STOP" && { ([_unit] call bcombat_fnc_cover_hold) param [2, []] isNotEqualTo [] }): { "came from an order" };
		case (bcombat_cover_mode != 1 && { _unit != leader _unit }): { "leaders only" };
		case !([_unit] call bcombat_fnc_can_move_to_cover): { "may not move" };
		case !([_unit] call bcombat_fnc_may_open_fire): { "hold fire" };
		case (["AUTOCOMBAT", "SUPPRESSION", "TARGET", "AUTOTARGET", "FIREWEAPON"] findIf { !(_unit checkAIFeature _x) } >= 0): { "AI lock" };
		case (getForcedSpeed _unit >= 0): { "speed cap" };
		case (!canFire _unit || { currentWeapon _unit != primaryWeapon _unit } || { _unit ammo currentWeapon _unit <= 0 }): { "cannot fire" };
		case !(toUpper unitPos _unit in ["AUTO", toUpper (_unit getVariable ["bcombat_stance", ""])]): { "stance ordered" };
		case ([_unit] call bcombat_fnc_grenade_evading || { [_unit] call bcombat_fnc_scout_active }): { "grenade or scout" };
		case !(([group _unit] call bcombat_fnc_group_halt_state) select 0): { "squad moving" };
		default { "" };
	}
};

// --- RED: from cover to cover ---

// Only a clear gain is worth a trip. In the common comparison such a trip starts from what waiting behind cover is worth at
// most (bcombat_blind_wait_worth), since his own place is already in its gain. A look, which costs no trip, usually beats it.
bcombat_place_margin = 2.5;
// The least a trip must bring him nearer (m), and the places judged for it out of those that promise most.
bcombat_place_closer = 5;
bcombat_place_shortlist = [3, 8];
bcombat_place_weighed = 4;
// Seconds between his searches, and after a trip. A trip that came to nothing makes the pause longer.
bcombat_place_search = 6;
bcombat_place_pause = 12;
// He waits while more than this share of his squadmates within 25 m is on the move.
bcombat_place_moving = 0.34;
// A squad keeps its answers about a spot this long (s).
bcombat_place_keep = 6;
// A search asks one place a frame, and a machine makes one search at a time. Its answer serves his next sweeps for this long (s).
bcombat_place_fresh = 5;
bcombat_place_running = [];

// Whether a squadmate covers him now: 0 nobody, 1 one has an enemy in view, 2 one has fired in the last 3 s.
bcombat_fnc_place_cover_given = {
	params ["_unit", "_against"];
	if ([_unit] call bcombat_fnc_place_covered) exitWith { 2 };
	private _mates = (units _unit) select { _x != _unit && { alive _x } && { local _x } };
	parseNumber ((_against findIf {
		private _enemy = _x select 0;
		_x select 3 <= 3 && { _mates findIf {
			private _age = [_x, _enemy] call bcombat_fnc_blind_sight_age;
			_age >= 0 && { _age <= 2 }
				&& { ([_x, "VIEW", _enemy] checkVisibility [eyePos _x, (_x targetKnowledge _enemy) select 6]) > bcombat_visibility_threshold }
		} >= 0 }
	}) >= 0)
};

// What keeps him from thinking of a trip now, "" for nothing.
bcombat_fnc_place_wait = {
	params ["_unit", "_state"];
	if (unitCombatMode _unit != "RED") exitWith { "not RED" };
	private _block = [_unit] call bcombat_fnc_place_block;
	if (_block != "") exitWith { _block };
	if (!alive leader _unit) exitWith { "no leader" };
	if (currentCommand _unit == "STOP" && { !([_unit] call bcombat_fnc_cover_at_hold) }) exitWith { "left his place" };
	private _trip = _state getOrDefault ["trip", []];
	if (_trip isNotEqualTo []) then {
		// The end of a trip is read once, when no task runs any more.
		_state deleteAt "trip";
		private _fails = [1 + (_state getOrDefault ["fails", 0]), 0] select (_unit distance2D (_trip select 0) < 3);
		_state set ["fails", _fails];
		_state set ["next", time + bcombat_place_pause * (1 + (_fails min 3))];
	};
	if ((_unit getVariable ["bcombat_suppression_level", 0]) > 25 || { time - (_unit getVariable ["bcombat_suppression_time", -1e6]) < 3 }
		|| { time - (_unit getVariable ["bcombat_last_hit", -1e6]) < 3 }) exitWith { "under fire" };
	if (time - (_unit getVariable ["bcombat_fire_time", -1e6]) < 2) exitWith { "firing" };
	private _near = (units _unit) select { _x != _unit && { alive _x } && { _x distance2D _unit <= 25 } };
	if ({ vectorMagnitude velocity _x > 1 || { [_x] call bcombat_fnc_cover_moving } } count _near > bcombat_place_moving * count _near) exitWith { "others moving" };
	["", "pause"] select (time < (_state getOrDefault ["next", -1]))
};

// What a spot is against these enemies, kept for the squad. [answers, sides].
bcombat_fnc_place_recall = {
	params ["_unit", "_pos", "_against", "_stances", "_range"];
	private _group = group _unit;
	private _book = _group getVariable ["bcombat_place_book", []];
	private _whom = _against apply { [_x select 0, (_x select 1) apply { round (_x / 2) }] };
	if (_book isEqualTo [] || { time - (_book select 0) >= bcombat_place_keep } || { (_book select 1) isNotEqualTo _whom }) then {
		_book = [time, _whom, createHashMap];
		_group setVariable ["bcombat_place_book", _book];
	};
	private _key = str (_pos apply { round (2 * _x) });
	private _said = (_book select 2) get _key;
	if (isNil "_said") then {
		_said = [[_unit, _pos, _against, _stances, [], _range] call bcombat_fnc_place_ask, [_unit, _pos, _against] call bcombat_fnc_place_ask_sides];
		(_book select 2) set [_key, _said];
	};
	_said
};

// A search for the best trip to a cover nearer to the enemy. This first step finds the places and asks nothing of them.
bcombat_fnc_place_search = {
	params ["_unit", "_against", "_state", "_given"];
	private _from = getPosASL _unit;
	private _reach = [bcombat_place_trip select 1, bcombat_place_trip_leader] select (_unit == leader _unit);
	private _left = (_state getOrDefault ["left", []]) select { time - (_x select 1) < 45 };
	_state set ["left", _left];
	_state deleteAt "answer";
	([_unit, _from, _against, _reach, true, _left, false, bcombat_place_closer min (_reach / 2)] call bcombat_fnc_place_slots) params ["_found"];
	private _ranked = _found apply {
		_x params ["_metres", "_number", "_slot", "_nearer"];
		[bcombat_place_second * _metres / bcombat_place_pace - bcombat_place_nearer * _nearer, _number, _nearer, _slot]
	};
	_ranked sort true;
	bcombat_place_running = [_unit, _state, _against, _from, _given, _ranked select [0, bcombat_place_shortlist select 1], [], 0, [], time, [0, 0], [_unit] call bcombat_fnc_place_known, 0];
	[bcombat_fnc_place_run] call CBA_fnc_execNextFrame;
};

// The next frame of the search that runs, and the one after it until there is an answer.
bcombat_fnc_place_run = {
	if (bcombat_place_running isEqualTo []) exitWith {};
	private _clock = diag_tickTime;
	private _done = [bcombat_place_running] call bcombat_fnc_place_step;
	private _spent = bcombat_place_running select 10;
	private _seen = [count (bcombat_place_running select 11), bcombat_place_running select 12];
	_clock = 1000 * (diag_tickTime - _clock);
	_spent set [0, (_spent select 0) + _clock];
	_spent set [1, (_spent select 1) max _clock];
	if (!_done) exitWith { [bcombat_fnc_place_run] call CBA_fnc_execNextFrame; };
	bcombat_place_running params ["_unit", "_state", "_against", "_from", "_given", "", "", "", "_best"];
	bcombat_place_running = [];
	if (!alive _unit || { !local _unit }) exitWith {};
	if (bcombat_action_record > 0) then {
		[_unit, "closer cover", if (_best isEqualTo []) then { "nothing eligible" } else { ["lost", "won"] select (_best select 0 > bcombat_place_margin) },
			"", if (_best isEqualTo []) then { -1 } else { abs ((_best select 0) - bcombat_place_margin) }] call bcombat_fnc_action_count;
		["TRIP", clientOwner, time, netId _unit, _spent, _given, count _against, _seen, if (_best isEqualTo []) then { [] } else {
			[_best select 0, _from distance2D ((_best select 1) select 0), _best select 2, _best select 3, _best select 4]
		}] call bcombat_fnc_action_write;
	};
	if (_best isEqualTo [] || { _best select 0 <= bcombat_place_margin }) exitWith {};
	_state set ["answer", [time, _from, _best, _against]];
	[_unit] call bcombat_fnc_place_answered;
};

// Three seconds later the moment has passed for most, so he compares again at once, with every rule asked anew.
bcombat_fnc_place_answered = {
	params ["_unit"];
	if ([_unit] call bcombat_fnc_has_task) exitWith { "" };
	[_unit, _unit findNearestEnemy _unit, [_unit, "move"] call bcombat_fnc_owner_holds, false, true] call bcombat_fnc_initiative_try
};

// One frame's work of a search: first his own place, then one place after another. True when there is no more to ask. The best is
// [gain, slot, seconds, metres in view, metres nearer].
bcombat_fnc_place_step = {
	params ["_run"];
	_run params ["_unit", "_state", "_against", "_from", "_given", "_left", "_worth", "_judged", "_best", "_since", "", "_watchers", "_barred"];
	if (!alive _unit || { !local _unit } || { _left isEqualTo [] } || { _judged >= (bcombat_place_shortlist select 0) } || { time - _since > 2 }) exitWith { true };
	private _ages = _against apply { _x select 3 };
	private _stances = [_unit] call bcombat_fnc_cover_peek_stances;
	private _range = [_unit] call bcombat_fnc_weapon_max_range;
	if (_worth isEqualTo []) exitWith {
		private _views = _against apply { [_unit, _x select 0] call bcombat_fnc_blind_view_age };
		private _blind = _views call bcombat_fnc_blind_youngest;
		if (_blind < 0) then { _blind = 1e3; };
		private _landed = _unit getVariable ["bcombat_cover_meta", []];
		if (_landed isNotEqualTo [] && { (_landed select 0) distance2D _from < 3 }) then { _blind = _blind min (time - (_landed param [5, -1e6])); };
		private _here = [[_unit, _from, _against, _stances, [], _range] call bcombat_fnc_place_ask, _ages, [_unit, _from, _against] call bcombat_fnc_place_ask_sides, _views, _blind];
		_run set [6, _here call bcombat_fnc_place_points];
		false
	};
	(_left deleteAt 0) params ["", "", "_nearer", "_slot"];
	_slot params ["_to", "", "_type"];
	(_against select 0) params ["_enemy", "_at"];
	// The task asks the same when he arrives: something close by hides him from the enemy he knows best.
	if !(([_to, 0.6, _at, _unit, _enemy] call bcombat_fnc_close_cover_probe) select 0) exitWith { false };
	if ([_to, _unit] call bcombat_fnc_cover_is_occupied || { !([_to, _unit] call bcombat_fnc_cover_pos_clear) }) exitWith { false };
	// Nobody goes where an enemy his squad has had in view could see him on the way. Whoever last shot at him is one of those weighed.
	if !([_unit, _from, _to, _watchers + (_against select { private _who = _x select 0; _watchers findIf { _x select 0 == _who } < 0 })] call bcombat_fnc_place_way_hidden) exitWith {
		_run set [12, _barred + 1];
		false
	};
	_run set [7, _judged + 1];
	([_unit, _to, _against, _stances, _range] call bcombat_fnc_place_recall) params ["_answers", "_sides"];
	private _there = [_answers, _ages, _sides] call bcombat_fnc_place_points;
	([_unit, _from, _to, _type, _against, _given == 2] call bcombat_fnc_place_way) params ["_price", "_seconds", "_seen"];
	private _gain = (_there select 0) - (_there select 1) - (_worth select 0) + (_worth select 1) + bcombat_place_nearer * _nearer - _price;
	if (_best isEqualTo [] || { _gain > (_best select 0) }) then { _run set [8, [_gain, _slot, _seconds, _seen, _nearer]]; };
	false
};

// Adds a trip to the options of a comparison (bcombat_fnc_initiative_try) if a search has found one since his last sweep, or
// begins a search.
bcombat_fnc_place_offer = {
	params ["_s"];
	if (!bcombat_dev_cover || { "placed" in _s }) exitWith {};
	_s set ["placed", true];
	private _unit = _s get "unit";
	private _state = _unit getVariable "bcombat_place";
	if (isNil "_state") then { _state = createHashMap; _unit setVariable ["bcombat_place", _state]; };
	private _why = [_unit, _state] call bcombat_fnc_place_wait;
	if (_why == "not RED") exitWith {};
	(_state getOrDefault ["answer", [-1e6, [0, 0, 0]]]) params ["_at", "_from", "_best", "_whom"];
	private _answered = time - _at <= bcombat_place_fresh && { _from distance2D getPosASL _unit < 1 };
	if (_answered && { _why == "pause" }) then { _why = ""; };
	private _against = [];
	private _given = 0;
	if (_why == "") then {
		_against = ([_unit] call bcombat_fnc_place_against) select [0, bcombat_place_weighed];
		_given = if (_against isEqualTo []) then { 0 } else { [_unit, _against] call bcombat_fnc_place_cover_given };
		_why = switch (true) do {
			case (_against isEqualTo []): { "no enemy known" };
			// A working shot is not left.
			case (_s getOrDefault ["working", false] && { (_s getOrDefault ["distance", 0]) <= 100 }): { "a working shot" };
			case (_given == 0): { "nobody covers" };
			case (!_answered && { bcombat_place_running isNotEqualTo [] }): { "another search" };
			default { "" };
		};
	};
	if (_why != "") exitWith { if (bcombat_action_record > 0) then { [_unit, "closer cover", "not looked", _why] call bcombat_fnc_action_count; }; };
	if (_answered) exitWith {
		_state deleteAt "answer";
		(_s get "options") pushBack ["closer", bcombat_blind_wait_worth + (_best select 0), [_best, _whom select 0], bcombat_fnc_place_go];
	};
	_state set ["next", time + bcombat_place_search];
	private _clock = diag_tickTime;
	[_unit, _against, _state, _given] call bcombat_fnc_place_search;
	_clock = 1000 * (diag_tickTime - _clock);
	bcombat_place_running set [10, [_clock, _clock]];
};
bcombat_blind_offers pushBack { params ["_s"]; [_s] call bcombat_fnc_place_offer; };

// He goes. The move belongs to the cover activity in the halt's keeping, like the better position of a halted soldier.
bcombat_fnc_place_go = {
	params ["_s", "_chosen"];
	(_chosen select 2) params ["_best", "_known"];
	_best params ["_gain", "_slot", "_seconds", "_seen"];
	_slot params ["_to", "_object", "_type"];
	_known params ["_enemy", "_at", "", "_age"];
	private _unit = _s get "unit";
	private _pos = ASLToAGL _to;
	([group _unit] call bcombat_fnc_group_halt_state) params ["_halted", "_epoch"];
	if (!_halted || { !([_unit, _pos] call bcombat_fnc_can_move_to_cover) }
		|| { !([_unit, "move"] call bcombat_fnc_owner_holds) && { !([_unit, bcombat_task_prio_initiative, "move"] call bcombat_fnc_owner_may_act) } }) exitWith { "" };
	private _meta = createHashMapFromArray [
		["class", "hard"], ["height", "full"], ["threatASL", _at], ["intent", "closer"], ["engage", ""], ["score", _gain],
		["projection", [_seconds, _seen, 0, []]], ["origin", getPosATL _unit], ["sighting", time - _age], ["epoch", _epoch],
		["closer", true], ["trigger", "closer cover"]
	];
	private _left = getPosASL _unit;
	// The walk takes over the hold's anchor, and a dead one ends it at the first step.
	private _hold = [_unit] call bcombat_fnc_cover_hold;
	if (_hold isNotEqualTo [] && { !isNull (_hold select 0) } && { !alive (_hold select 0) || { group (_hold select 0) != group _unit } }) then {
		_hold set [0, leader _unit];
	};
	if !([_unit, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_initiative, [[_pos, _object, _type, _meta], _enemy, "halt", _epoch]] call bcombat_fnc_task_set) exitWith { "" };
	[_unit, _pos, 25] call bcombat_fnc_cover_blacklist_add;
	private _state = _unit getVariable ["bcombat_place", createHashMap];
	(_state getOrDefault ["left", [], true]) pushBack [_left, time];
	_state set ["trip", [_pos, time]];
	"closer"
};

// Asked again when the trip starts, a frame or more after the choice.
bcombat_fnc_place_launch = {
	params ["_unit", "_cover"];
	private _meta = _cover select 3;
	private _to = AGLToASL (_cover select 0);
	bcombat_dev_cover && { unitCombatMode _unit == "RED" } && { ([_unit, true] call bcombat_fnc_place_block) == "" }
		&& { [_unit] call bcombat_fnc_is_in_detail_range }
		&& { ([group _unit] call bcombat_fnc_group_halt_state) isEqualTo [true, _meta get "epoch"] }
		&& { (_unit getVariable ["bcombat_suppression_level", 0]) <= 25 }
		&& { time - (_unit getVariable ["bcombat_suppression_time", -1e6]) >= 2 && { time - (_unit getVariable ["bcombat_last_hit", -1e6]) >= 2 } }
		&& { (([_unit] call bcombat_fnc_place_against) findIf { (_x select 1) distance2D _to < bcombat_place_near }) < 0 }
};

// Whether the place he has come to covers him: from the enemy he went by, or the latest one his squad knows of now. The trip was for
// the ground, so it does not end because that enemy has died on the way.
bcombat_fnc_place_landed = {
	params ["_unit", "_enemy", "_point"];
	private _known = [_unit] call bcombat_fnc_place_against;
	if (!alive _enemy && { _known isNotEqualTo [] }) then { _enemy = _known select 0 select 0; _point = _known select 0 select 1; };
	([getPosASL _unit, 0.6, _point, _unit, _enemy] call bcombat_fnc_close_cover_probe) select 0
};

// --- The trace ---

// Seconds he has stood within a metre of one spot, and since when he has seen nobody, kept for the trace alone.
bcombat_fnc_place_trace = {
	params ["_unit"];
	if (canSuspend) exitWith { [bcombat_fnc_place_trace, _this] call CBA_fnc_directCall };
	if (!local group _unit || { [_unit] call bcombat_fnc_is_player_led } || { !([_unit] call bcombat_fnc_is_ai_unit) }) exitWith {};
	if !(((group _unit) call bcombat_fnc_group_get_waypoint) select 3) exitWith {};
	private _from = getPosASL _unit;
	private _state = _unit getVariable "bcombat_place_trace";
	if (isNil "_state") then {
		_state = createHashMapFromArray [["at", _from], ["since", time], ["next", -1], ["paper", []]];
		_unit setVariable ["bcombat_place_trace", _state];
	};
	if ((_state get "at") distance2D _from > 1) then { _state set ["at", _from]; _state set ["since", time]; };
	private _block = [_unit] call bcombat_fnc_place_block;
	private _against = [_unit] call bcombat_fnc_place_against;
	private _views = _against apply { [_unit, _x select 0] call bcombat_fnc_blind_view_age };
	private _red = unitCombatMode _unit == "RED";
	private _mates = (units _unit) select { _x != _unit && { alive _x } };
	private _suppressed = time - (_unit getVariable ["bcombat_suppression_time", -1e6]);
	private _fired = time - (_unit getVariable ["bcombat_fire_time", -1e6]);
	private _here = [];
	private _places = [];
	private _clock = [0, 0, 0];
	if (_against isNotEqualTo []) then {
		private _start = diag_tickTime;
		private _reservations = [group _unit] call bcombat_fnc_cover_blacklist_purge;
		private _stances = [_unit] call bcombat_fnc_cover_peek_stances;
		private _range = [_unit] call bcombat_fnc_weapon_max_range;
		private _blockers = [_unit, bcombat_cover_fight_lane_length, _reservations] call bcombat_fnc_cover_lane_blockers;
		_here = [[_unit, _from, _against, _stances, _blockers, _range] call bcombat_fnc_place_ask, [_unit, _from, _against] call bcombat_fnc_place_ask_sides,
			[_unit, _from, _against] call bcombat_fnc_place_ask_step];
		_clock set [0, 1000 * (diag_tickTime - _start)];
		if (_block in ["", "attack order", "squad moving", "private order"] && { time >= (_state get "next") }) then {
			_state set ["next", time + 5.5];
			_start = diag_tickTime;
			([_unit, _from, _against, bcombat_place_trip select 1, _red, []] call bcombat_fnc_place_slots) params ["_found", "_reserved"];
			_clock set [1, 1000 * (diag_tickTime - _start)];
			_start = diag_tickTime;
			// Twice the places of a search, so that both lengths of trip have theirs.
			{
				_x params ["_low", "_high"];
				_places append ([_unit, _from, _against, _found select { _x select 0 > _low && { _x select 0 <= _high } }, _reserved,
					bcombat_place_judged select 0, bcombat_place_judged select 1] call bcombat_fnc_place_judge);
			} forEach [[0, bcombat_place_trip select 0], bcombat_place_trip];
			_clock set [2, 1000 * (diag_tickTime - _start)];
		};
	};
	["PLACE", clientOwner, time, netId _unit, [
		parseNumber _red, parseNumber (_unit == leader _unit), currentCommand _unit, [_unit] call bcombat_fnc_stance_get,
		_unit getVariable ["bcombat_suppression_level", 0], _suppressed min 999, _fired min 999, time - (_state get "since"),
		_unit distance2D leader _unit, if (_mates isEqualTo []) then { -1 } else { selectMin (_mates apply { _x distance2D _unit }) },
		parseNumber ([_unit] call bcombat_fnc_place_covered)
	], _block, _from select [0, 2], _against apply { [netId (_x select 0), _x select 3, (_x select 1) distance2D _from] }, _views, _here, count _places, _clock
	] call bcombat_fnc_action_write;
	// A line of the log ends after some 1000 characters.
	for "_i" from 0 to (count _places - 1) step 6 do {
		["SPOT", clientOwner, time, netId _unit, (_places select [_i, 6]) apply {
			_x params ["_metres", "_slot", "_answers", "_sides", "_way", "_nearer"];
			[_metres, (_slot select 0) select [0, 2], _slot select 2, _answers, _sides, _way, _nearer, [_unit, _slot select 0, _against] call bcombat_fnc_place_ask_step]
		}] call bcombat_fnc_action_write;
	};
};
