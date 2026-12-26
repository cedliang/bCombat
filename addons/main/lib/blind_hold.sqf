// ----------------------------------------
// bCombat Library: blind_hold.sqf
// ----------------------------------------
// What a soldier who holds cover does about an enemy he does not see (docs/plans/blind_hold_return.md). Three parts.
//
// The squad's clock (bcombat_blind_squad_clock). A soldier's own targetKnowledge gives him the place of an enemy his squad has
// seen, but no time. The youngest sight time a living member of his own group holds dates it. Another squad's knowledge
// is never asked. The engine's own list (targetsQuery) keeps a dead member's date, so it only sorts and prefilters.
//
// The comparison (bcombat_blind_compare). While he is blind he weighs waiting, a look over or round his cover at a place his
// squad has seen an enemy at, and going back to his duty. They join the options of bcombat_fnc_initiative_try. Another
// module adds an option of its own through bcombat_blind_offers. It belongs to Initiative in Lulls (bcombat_allow_initiative).
//
// The trace: at level 2 of the action records (lib/action.sqf) each look the mod takes at a begun hold writes one HOLD
// line, and each comparison made for a holder one HTRY line. HOLD says why the hold ends or that it goes on, what he and
// his squad know of the enemy, whether the enemy's place is in view, what a rise or a step to the edge would show, and
// every rule that refuses them without the comparison, in the order the mod asks them. It gives no command, rolls no
// die and leaves no variable.
//
// All of it reads what the soldiers perceive, never where the enemy is.

// Script variables, no settings: the parts that a benchmark or a playtest may want to tell apart.
// A holder without a view weighs a look, waiting and going back.
if (isNil "bcombat_blind_compare") then { bcombat_blind_compare = true; };
// "Threat lost" does not end a hold while a living member of his squad has contact. Only together with the comparison, which is
// what ends such a hold.
if (isNil "bcombat_blind_squad_clock") then { bcombat_blind_squad_clock = true; };
// The look over or round his cover at a place that a squadmate has reported, alone. Off, he still weighs waiting, going back and what
// other modules offer, and his squad's sightings still date the enemies he knows of.
if (isNil "bcombat_blind_look") then { bcombat_blind_look = true; };
// More than one look at a sighting from one hold (docs/plans/look_on_memory.md), with bcombat_dev_body only.
if (isNil "bcombat_look_again") then { bcombat_look_again = true; };

bcombat_fnc_blind_allowed = { bcombat_blind_compare && { bcombat_allow_initiative } };

// Two heights for one place. bcombat_fnc_anchor_from_knowledge lifts it to 1.5 m above the ground at least, a standing
// man's eye. This much lower are the eyes of a man who kneels there.
bcombat_blind_kneel_drop = 0.45;

// Waiting is worth this much right after a squadmate's sighting and nothing once that is as old as a memory gets
// (bcombat_initiative_memory_seconds). It loses the price for each second he has been without a view, so that he does not
// sit behind a wall because his squad is busy: with the enemy in a squadmate's view all the time, going back wins after
// six seconds without one, if the rules of a quiet hold let him go.
bcombat_blind_wait_worth = 8;
bcombat_blind_wait_price = 0.4;
// Added while a look would show him something and only his own pause stands between him and it.
bcombat_blind_wait_soon = 3;
// Seconds after his own shot, the end of a task or a round near him before he looks. The ordinary lull is longer: it
// keeps initiative from interfering with a soldier whose own fire is working, and a blind one has none. After a round near
// him it is this short only while a squadmate has the enemy in view (the second number, seconds).
bcombat_blind_pause = 2;
bcombat_blind_in_view = 3;

// How long he looks over his cover while he sees nobody, unless a round close by or pressure sends him down, and how far
// the reported place may jump while he does (m, from one check to the next, about half a second: his look follows one that walks).
// Beyond 50 m Arma tests again whether a soldier sees a man who stands still
// only some 15 s after the last time, a rise included, and an enemy in cover shows himself now and then: a glance is lost.
bcombat_blind_look_seconds = 12;
bcombat_blind_look_drift = 8;
// How long he stays up at least once he sees the enemy, to bring the weapon to bear and fire.
bcombat_blind_fire_seconds = 6;

// Code of other modules, called with [_s, _blind] of bcombat_fnc_blind_offer. It pushes its options on (_s get "options")
// as [name, score, data, code], and the code is called with [_s, option] if that option wins.
bcombat_blind_offers = [];

// The men of his squad who see for him: neither unconscious nor captive.
bcombat_fnc_squad_eyes = {
	params ["_unit"];
	(units _unit) select { alive _x && { local _x } && { !captive _x } && { lifeState _x != "INCAPACITATED" } }
};

// Has he one of _enemies in view, as far as he knows himself: a line to the place where he takes him to be, and a sight of his own that
// is not older than a memory? Where the enemy really stands is not asked.
bcombat_fnc_blind_in_view_of_his = {
	params ["_unit", "_enemies"];
	(_enemies findIf {
		private _own = [_unit, _x] call bcombat_fnc_blind_sight_age;
		_own >= 0 && { _own < bcombat_initiative_memory_seconds }
			&& { ([_unit, "VIEW", _x] checkVisibility [eyePos _unit, (_unit targetKnowledge _x) select 6]) > bcombat_visibility_threshold }
	}) >= 0
};

// An enemy a living member of his squad has had contact with inside bcombat_cover_threat_lost_age, _first if he is one,
// else objNull. A heard shot counts: it keeps the threat alive. Only where the comparison below can end the hold.
bcombat_fnc_squad_contact = {
	params ["_unit", ["_first", objNull]];
	if (!bcombat_blind_squad_clock || { !(call bcombat_fnc_blind_allowed) } || { currentCommand _unit != "STOP" } || { behaviour _unit != "COMBAT" }
		|| { !local group _unit } || { [_unit] call bcombat_fnc_is_player_led }
		|| { !([_unit] call bcombat_fnc_is_in_detail_range) } || { !bcombat_allow_cover } || { !([_unit] call bcombat_fnc_may_open_fire) }
		|| { !(_unit checkAIFeature "COVER") } || { !(_unit checkAIFeature "FIREWEAPON") } || { [_unit, ["TARGET", "AUTOTARGET"]] call bcombat_fnc_feature_locked }
		|| { !([_unit] call bcombat_fnc_can_move_to_cover) }) exitWith { objNull };
	private _members = [_unit] call bcombat_fnc_squad_eyes;
	private _known = {
		params ["_enemy"];
		_members findIf {
			private _age = [_x, _enemy] call bcombat_fnc_blind_sight_age;
			_age >= 0 && { _age < bcombat_cover_threat_lost_age }
		} >= 0
	};
	if (!isNull _first && { alive _first } && { [_unit, _first] call bcombat_fnc_is_enemy } && { [_first] call _known }) exitWith { _first };
	private _list = _unit targetsQuery [objNull, sideUnknown, "", [], 0];
	private _index = _list findIf {
		_x params ["", "_who", "", "", "", "_age"];
		_age < bcombat_cover_threat_lost_age && { !isNull _who } && { alive _who } && { _who isKindOf "CAManBase" }
			&& { [_unit, _who] call bcombat_fnc_is_enemy } && { [_who] call _known }
	};
	if (_index < 0) then { objNull } else { (_list select _index) select 1 }
};

// Seconds since a living member of the squad had _enemy in view, -1 for never. A sight time alone does not say so, since a
// heard shot sets it too: the member must have a line to the place now, or a stamp of the mod's own from when he had one.
bcombat_fnc_squad_view_age = {
	params ["_unit", "_enemy"];
	private _best = -1;
	{
		private _age = [_x, _enemy] call bcombat_fnc_blind_sight_age;
		if (_age < 0 || { _age >= bcombat_initiative_memory_seconds } || { _best >= 0 && { _best <= _age } }) then { continue };
		if (([_x, "VIEW", _enemy] checkVisibility [eyePos _x, (_x targetKnowledge _enemy) select 6]) > bcombat_visibility_threshold) then {
			_best = _age;
		} else {
			private _stamp = [_x, _enemy] call bcombat_fnc_blind_stamp_age;
			if (_stamp >= 0 && { _best < 0 || { _stamp < _best } }) then { _best = _stamp; };
		};
	} forEach ([_unit] call bcombat_fnc_squad_eyes);
	_best
};

// His knowledge of an enemy as if he had seen him at _sighting, for the questions an opening asks.
bcombat_fnc_blind_dated = {
	params ["_raw", "_sighting"];
	private _dated = +_raw;
	_dated set [1, true];
	_dated set [2, _sighting max (_raw select 2)];
	_dated
};

// Whether the look he is taking was chosen on a sighting of his squad and may go on against another assignment. It may as long as
// it could have been chosen under it: he does not have that enemy in view either.
bcombat_fnc_blind_looking = {
	params ["_unit", "_enemy"];
	private _state = _unit getVariable "bcombat_fire_state";
	!isNil "_state" && { call bcombat_fnc_blind_allowed } && { (_state get "enemy") == _enemy } && { ((_state getOrDefault ["opening", []]) param [4, -1]) >= 0 }
		&& { !([_unit, [assignedTarget _unit, getAttackTarget _unit] select { !isNull _x && { _x != _enemy } }] call bcombat_fnc_blind_in_view_of_his) }
};

// The perceived situation of a holder without a view: empty for everybody else. Asked on every sweep while he holds, which
// is also what runs his clock.
//   seconds   without a view of an enemy, since the first look at this hold
//   contact   age of his squad's youngest sight time, -1 for none
//   enemies   those his squad had contact with inside the memory of an initiative, the latest first, eight at most
bcombat_fnc_blind_situation = {
	params ["_unit"];
	private _none = createHashMap;
	private _hold = [_unit] call bcombat_fnc_cover_hold;
	if ((_hold param [3, -1]) < 0 || { currentCommand _unit != "STOP" } || { !([_unit] call bcombat_fnc_cover_owns_stop) }
		|| { !([_unit] call bcombat_fnc_cover_at_hold) }) exitWith { _none };
	private _members = [_unit] call bcombat_fnc_squad_eyes;
	private _order = [];
	private _enemies = [];
	private _sees = time - (_unit getVariable ["bcombat_fire_time", -1e6]) < bcombat_blind_pause;
	{
		_x params ["", "_who", "", "", "", "_listAge"];
		if (isNull _who || { _listAge >= bcombat_initiative_memory_seconds } || { !alive _who } || { captive _who }
			|| { !(_who isKindOf "CAManBase") } || { !([_unit, _who] call bcombat_fnc_is_enemy) }) then { continue };
		_order pushBack [_listAge, count _enemies];
		_enemies pushBack _who;
	} forEach (_unit targetsQuery [objNull, sideUnknown, "", [], 0]);
	_order sort true;
	private _known = [];
	private _contact = -1;
	{
		if (_sees || { count _known >= 8 }) exitWith {};
		private _enemy = _enemies select (_x select 1);
		private _own = [_unit, _enemy] call bcombat_fnc_blind_sight_age;
		if (_own >= 0 && { _own <= 1 } && { ([_unit, "VIEW", _enemy] checkVisibility [eyePos _unit, (_unit targetKnowledge _enemy) select 6]) > bcombat_visibility_threshold }) exitWith { _sees = true; };
		private _age = (_members apply { [_x, _enemy] call bcombat_fnc_blind_sight_age }) call bcombat_fnc_blind_youngest;
		if (_age < 0 || { _age >= bcombat_initiative_memory_seconds }) then { continue };
		if (_contact < 0 || { _age < _contact }) then { _contact = _age; };
		_known pushBack _enemy;
	} forEach _order;
	if (_sees) exitWith {
		[_unit, time] call bcombat_fnc_cover_note_blind;
		[_unit, time, -1] call bcombat_fnc_memory_note_eyes;
		_none
	};
	// A new hold takes over how long he had been without a view when he got there.
	private _from = [_unit, "blindFrom", 1e9] call bcombat_fnc_cover_field;
	if (_from > time) then {
		private _last = (_known apply { [_unit, _x] call bcombat_fnc_blind_stamp_age }) call bcombat_fnc_blind_youngest;
		_from = time - (_last max 0);
		[_unit, _from] call bcombat_fnc_cover_note_blind;
	};
	createHashMapFromArray [["seconds", time - _from], ["contact", _contact], ["enemies", _known], ["hold", _hold]]
};

// He rises to see, so no higher than his eyes need. Where a kneel shows a prone man the place he does not stand up for it, not even
// behind cover too high to fire over from one knee. Whether he stands up once he has seen the enemy is asked then (bcombat_fnc_opening_to_fire).
// Takes the rises of bcombat_fnc_cover_rises. A kneel that was refused for the weapon's sake is priced by what standing up shows of him.
bcombat_fnc_blind_rises = {
	params ["_unit", "_enemy", "_place", "_stance", "_rises"];
	private _up = _rises findIf { _x select 0 == "Up" };
	if (_stance != "Down" || { _up < 0 }) exitWith { _rises };
	if (_rises findIf { _x select 0 == "Middle" } < 0) exitWith {
		private _kneel = ([_unit] call bcombat_fnc_cover_peek_stances) select { _x select 0 == "Middle" };
		if (_kneel isEqualTo [] || { ([_unit, "VIEW", _enemy] checkVisibility [(getPosASL _unit) vectorAdd [0, 0, _kneel select 0 select 2], _place]) <= bcombat_visibility_threshold }) exitWith { _rises };
		_rises apply { if (_x select 0 == "Up") then { ["Middle", _x select 1, _x select 2] } else { _x } }
	};
	_rises select { _x select 0 != "Up" }
};

// After a look that showed nobody the next at the same sighting waits so many seconds from its end, twice as many after each further
// one. After so many in a row, over his cover or round its corner, this hold has no more. A sighting by his squad starts the count afresh.
bcombat_look_again_pause = 15;
bcombat_look_again_most = 3;

// Has he looked at this sighting enough for now? _memory: it is a look on memory, which counts by the hold and not by the enemy.
bcombat_fnc_look_spent = {
	params ["_unit", "_enemy", "_sighting", ["_memory", false]];
	private _looked = ([_unit, "looks", []] call bcombat_fnc_cover_field) findIf { _x select 0 == _enemy && { _sighting <= _x select 1 } } >= 0;
	if (!bcombat_dev_body || { !bcombat_look_again } || { !_looked && { !_memory } }) exitWith { _looked };
	([_unit, "empties", [0, -1e6]] call bcombat_fnc_cover_field) params ["_count", "_at"];
	if ((([_unit] call bcombat_fnc_memory_eyes) select 0) > _at) then { _count = 0; };
	_count >= bcombat_look_again_most || { time - _at < bcombat_look_again_pause * 2 ^ ((_count - 1) max 0) }
};

// The best look his spot offers: [score, enemy, place, pose, time of the sighting, whether he may take it now], or []. The
// place is where a kneeling man's eyes would be: a view over his wall of a standing man alone often shows nobody.
bcombat_fnc_blind_look = {
	params ["_s", "_blind"];
	private _unit = _s get "unit";
	private _level = _s get "level";
	private _bold = _s get "bold";
	private _stance = _s get "stance";
	private _why = switch (true) do {
		case (!bcombat_blind_look): { "switched off" };
		case (_stance == "Up"): { "standing" };
		case (_level > 30 + 30 * _bold): { "pressure" };
		case ([_unit, true] call bcombat_fnc_initiative_busy): { "busy" };
		case !([_unit] call bcombat_fnc_raise_in_cover_free): { "not free" };
		case !([_unit, bcombat_task_prio_initiative, "fire"] call bcombat_fnc_owner_may_act): { "owned" };
		case ((_unit getVariable ["bcombat_lean", []]) isNotEqualTo []): { "leaning" };
		default { "" };
	};
	// For the trace: the rule that refused him, or what became of each enemy.
	private _said = [_why];
	_blind set ["why", _said];
	if (_why != "") exitWith { [] };
	private _fired = _unit getVariable ["bcombat_fire_time", -1e6];
	private _shotAt = _unit getVariable ["bcombat_suppression_time", -1e6];
	(_unit getVariable ["bcombat_initiative", [-1e6, 0, ""]]) params ["_lastTry", "_fails"];
	if (_fired max _shotAt > _lastTry) then { _fails = 0; };
	_s set ["fails", _fails];
	private _lull = [_unit] call bcombat_fnc_initiative_lull;
	// The pause after his last attempt is the ordinary one, and grows with fruitless ones: no bobbing.
	private _rested = time - _lastTry >= _lull * (1 + (_fails min 2))
		&& { time - (_fired max (_unit getVariable ["bcombat_task_end_time", -1e6])) >= bcombat_blind_pause };
	private _quiet = time - _shotAt;
	_blind set ["rested", _rested && { _quiet >= _lull }];
	private _range = [_unit] call bcombat_fnc_weapon_max_range;
	private _best = [];
	{
		private _enemy = _x;
		private _assigned = [assignedTarget _unit, getAttackTarget _unit] select { !isNull _x && { _x != _enemy } };
		if !([_unit, _enemy, true] call bcombat_fnc_may_look_at) then { _said pushBack "not to be looked at"; continue };
		if ([_unit, _assigned] call bcombat_fnc_blind_in_view_of_his) then { _said pushBack "sees his target"; continue };
		private _view = [_unit, _enemy] call bcombat_fnc_squad_view_age;
		if (_view < 0) then { _said pushBack "no view in the squad"; continue };
		private _sighting = time - _view;
		if ([_unit, _enemy, _sighting] call bcombat_fnc_look_spent) then { _said pushBack "looked already"; continue };
		private _raw = [_unit targetKnowledge _enemy, _sighting] call bcombat_fnc_blind_dated;
		([_unit, [_raw, time] call bcombat_fnc_knowledge_from_raw] call bcombat_fnc_anchor_from_knowledge) params ["_known", "_place"];
		if (!_known || { _unit distance2D _place < 8 } || { _unit distance2D _place > _range }) then { _said pushBack "place refused"; continue };
		_place = _place vectorAdd [0, 0, -bcombat_blind_kneel_drop];
		([_unit, _enemy, _raw, _place, _stance] call bcombat_fnc_cover_rises) params ["_seen", "_age", "_rises"];
		if (_age < 0) then { _said pushBack "error"; continue };
		if (_seen) then { _said pushBack "place in view"; continue };
		if (_rises isEqualTo []) then { _said pushBack "nothing by a rise"; continue };
		_rises = [_unit, _enemy, _place, _stance, _rises] call bcombat_fnc_blind_rises;
		private _poses = (([_seen, _level, _bold, _age, _rises, false, [_unit, _enemy] call bcombat_fnc_position_check] call bcombat_fnc_opening_choice) select 1) select [2];
		private _pose = [_poses] call bcombat_fnc_utility_best;
		private _may = _rested && { _quiet >= _lull || { _quiet >= bcombat_blind_pause && { _view < bcombat_blind_in_view } } };
		_said pushBack (["not yet", "may look"] select _may);
		if (_best isEqualTo [] || { _may && { !(_best select 5) } } || { _may isEqualTo (_best select 5) && { _pose select 1 > (_best select 0) } }) then {
			_best = [_pose select 1, _enemy, _place, _pose select 0, _sighting, _may];
		};
	} forEach (_blind get "enemies");
	_best
};

// The latest memories he asks for a look, and how far from the place, of the error, he tries to every side when no rise shows the place.
bcombat_look_memory_cues = 3;
bcombat_look_memory_aside = 0.5;
// The best look at where an enemy was seen longer ago than a report lasts, when no report is worth one: the form of bcombat_fnc_blind_look
// and the share of a report's worth it has. The refusals of bcombat_fnc_blind_look hold for it, which has run before.
bcombat_fnc_blind_recall = {
	params ["_s", "_blind"];
	private _said = _blind get "why";
	if (!(call bcombat_fnc_look_memory_on) || { (_said select 0) != "" }) exitWith { [] };
	private _unit = _s get "unit";
	if ([_unit, [assignedTarget _unit, getAttackTarget _unit] select { !isNull _x }] call bcombat_fnc_blind_in_view_of_his) exitWith { [] };
	private _stance = _s get "stance";
	private _from = getPosASL _unit;
	private _range = [_unit] call bcombat_fnc_weapon_max_range;
	private _best = [];
	private _asked = 0;
	{
		_x params ["_enemy", "_age", "", "_place"];
		if (_asked >= bcombat_look_memory_cues) exitWith {};
		if (_age < bcombat_initiative_memory_seconds || { _unit distance2D _place > _range }) then { continue };
		private _sighting = time - _age;
		if (!([_unit, _enemy, _sighting] call bcombat_fnc_may_look_memory) || { [_unit, _enemy, _sighting, true] call bcombat_fnc_look_spent }) then { _said pushBack "memory spent"; continue };
		private _share = [_unit, _age] call bcombat_fnc_memory_worth;
		if (_share <= 0) then { _said pushBack "squad has just looked"; continue };
		_asked = _asked + 1;
		private _aside = bcombat_look_memory_aside * (_age call bcombat_fnc_memory_error);
		private _bearing = _from getDir _place;
		private _found = false;
		{
			_x params ["_metres", "_turn"];
			private _at = _place getPos [_metres, _bearing + _turn];
			_at set [2, ((_place select 2) max ((getTerrainHeightASL _at) + 1.5)) - bcombat_blind_kneel_drop];
			// He would come up with his back to it.
			if ([_unit, ASLToAGL _at] call bcombat_fnc_relativeDirTo >= 90) then { continue };
			([_unit, _enemy, [], _at, _stance, _age] call bcombat_fnc_cover_rises) params ["_seen", "", "_rises"];
			// Nothing to rise for where he looks at the place already.
			if (_seen) exitWith {};
			if (_rises isEqualTo []) then { continue };
			_rises = [_unit, _enemy, _at, _stance, _rises] call bcombat_fnc_blind_rises;
			private _pose = [(([false, _s get "level", _s get "bold", _age, _rises, false, false, _share] call bcombat_fnc_opening_choice) select 1) select [2]] call bcombat_fnc_utility_best;
			private _may = (_blind get "rested") && { _pose select 1 > 0 };
			_found = true;
			if (_best isEqualTo [] || { _may && { !(_best select 5) } } || { _may isEqualTo (_best select 5) && { _pose select 1 > (_best select 0) } }) then {
				_best = [_pose select 1, _enemy, _at, _pose select 0, _sighting, _may, _share];
			};
			break;
		} forEach ([[0, 0]] + ([[], [[_aside, 90], [_aside, -90], [_aside, 180], [_aside, 0]]] select (_aside > 2)));
		_said pushBack (["no rise to a memory", "memory"] select _found);
	} forEach ([_unit, _from, true] call bcombat_fnc_memory_known);
	_best
};

// Whether he may go back to his duty now, by the rules that let a quiet hold end (bcombat_fnc_cover_exit_reason). The hold of
// a halted squad keeps its own.
bcombat_fnc_blind_may_leave = {
	params ["_unit", "_hold"];
	_hold params ["_anchor", "", "_priorMove", "_holdUntil", "", "_quiet", "", "", "_waitUntil"];
	time >= _holdUntil && { _waitUntil < 0 }
		&& { (_unit getVariable ["bcombat_suppression_level", 0]) <= 25 }
		&& { time - (_unit getVariable ["bcombat_suppression_time", -1e6]) >= _quiet }
		&& { ([_unit] call bcombat_fnc_cover_halt_epoch) < 0 }
		// The player's hold keeps its existing release rules, just as it keeps its own threat clock.
		&& { !bcombat_dev_body || { !([_unit] call bcombat_fnc_is_player_led) } }
		&& { ([_unit, "retained", ""] call bcombat_fnc_cover_field) != "squad stopped" }
		&& { _priorMove isNotEqualTo [] || { !isNull ([_unit, _anchor] call bcombat_fnc_cover_handback_target) } }
};

// Adds what a blind holder can do to the options of the comparison: wait, look, go back, and what other modules offer.
bcombat_fnc_blind_offer = {
	params ["_s", "_blind"];
	private _unit = _s get "unit";
	private _options = _s get "options";
	private _hold = _blind get "hold";
	private _seconds = _blind get "seconds";
	private _contact = _blind get "contact";
	private _look = [_s, _blind] call bcombat_fnc_blind_look;
	private _may = _look isNotEqualTo [] && { _look select 5 };
	private _recall = if (_may) then { [] } else { [_s, _blind] call bcombat_fnc_blind_recall };
	if (_recall isNotEqualTo [] && { _recall select 5 }) then { _look = _recall; _may = true; };
	if (_may) then { _options pushBack ["look", _look select 0, (_look select [1, 4]) + (_look select [6, 1]), bcombat_fnc_blind_look_commit]; };
	private _own = count _options;
	{ [_s, _blind] call _x; } forEach bcombat_blind_offers;
	// Something to be had at once, by a look or by what another module offers: there is nothing to wait for.
	_may = _may || { count _options > _own };
	if (!_may) then {
		private _worth = if (_contact < 0) then { 0 } else { bcombat_blind_wait_worth * (1 - _contact / bcombat_initiative_memory_seconds) };
		_options pushBack ["stay", _worth - bcombat_blind_wait_price * _seconds + ([0, bcombat_blind_wait_soon] select (_look isNotEqualTo []))];
	};
	// Looking at the place without seeing anybody pays less the longer it lasts, like any waiting.
	(_options select 0) set [1, (_options select 0 select 1) - bcombat_blind_wait_price * _seconds];
	if ([_unit, _hold] call bcombat_fnc_blind_may_leave) then {
		// Calm enough to go is calm enough: what is left of his suppression no longer pays for staying.
		{ if (_x select 0 == "recover") then { _x set [1, 0]; }; } forEach _options;
		private _gap = if ((_hold select 7) < 0) then { 0 } else { (_unit distance2D (_hold select 0)) - (_hold select 7) };
		// The terms of the going back in bcombat_fnc_position_compare. The time without a view counts for leaving a place that
		// has nothing to show. With something to be had now it has.
		_options pushBack ["resume", 4 + ((_gap max 0) min 7) + ([0.3 * (_seconds min 12), 0] select _may)];
		// He does not go a moment before a look on memory is worth its price, unless his squad has moved on.
		if (!_may && { _recall isNotEqualTo [] }) then {
			{ if (_x select 0 == "stay") then { _x set [1, (_x select 1) max bcombat_blind_wait_worth]; }; } forEach _options;
		};
	};
};

bcombat_fnc_blind_look_commit = {
	params ["_s", "_chosen"];
	(_chosen select 2) params ["_enemy", "_place", "_pose", "_sighting", ["_share", -1]];
	private _unit = _s get "unit";
	private _did = [_unit, _enemy, _place, _s get "stance", _s getOrDefault ["fails", 0], ["blind", "memory"] select (_share >= 0), _pose, [], _sighting, _share] call bcombat_fnc_opening_commit;
	if (_did == "fire") then { (_unit getVariable "bcombat_fire_state") set ["engageUntil", time + bcombat_blind_look_seconds]; };
	_did
};

// The comparison of a holder who has no contact of his own to weigh anything else about.
bcombat_fnc_blind_try = {
	params ["_unit", "_blind", "_release"];
	if (count _blind == 0) exitWith { "" };
	private _level = _unit getVariable ["bcombat_suppression_level", 0];
	private _bold = [_unit] call bcombat_fnc_initiative_disposition;
	private _options = [["continue", 0], ["recover", _level * (0.4 - 0.2 * _bold)]];
	if (_release != "") then { _options pushBack ["resume", 4]; };
	private _s = createHashMapFromArray [
		["unit", _unit], ["target", objNull], ["point", []], ["release", _release], ["held", true], ["level", _level], ["bold", _bold],
		["order", [_unit] call bcombat_fnc_order_snapshot], ["options", _options], ["stance", [_unit] call bcombat_fnc_stance_get], ["trigger", "blind"]
	];
	[_s, _blind] call bcombat_fnc_blind_offer;
	private _choice = [_options] call bcombat_fnc_utility_best;
	private _actual = [_s, _choice] call bcombat_fnc_voluntary_commit;
	if (bcombat_action_record > 1) then {
		[_unit, objNull, _release, _blind get "contact", "squad", _options, _choice select 0, _actual, _blind] call bcombat_fnc_blind_trace_try;
	};
	_actual
};

// Names of the rules that say yes, in order. Each entry is [name, code].
bcombat_fnc_blind_refused = {
	params ["_rules"];
	(_rules select { call (_x select 1) }) apply { _x select 0 }
};

// How long ago each soldier's own knowledge dates a sight of _enemy, -1 for never. A heard shot counts as one here.
bcombat_fnc_blind_sight_age = {
	params ["_unit", "_enemy"];
	(_unit targetKnowledge _enemy) params ["", "_personal", "_seen"];
	[-1, time - _seen] select (_personal && { _seen > 0 })
};

// Has he seen _enemy himself just now? A look on a squadmate's sighting names him the enemy as his target only then: a clear line to
// where the enemy really stands is not his knowledge. While he fires, a man who drops out of sight stays his target for some seconds.
// The sight time is his own alone. The flag beside it, that he knows the man, comes some 1.5 s later, after he could have fired.
bcombat_blind_sighted_seconds = 1;
bcombat_fnc_blind_seen_ago = {
	params ["_unit", "_enemy"];
	private _seen = (_unit targetKnowledge _enemy) select 2;
	[-1, time - _seen] select (_seen > 0)
};
bcombat_fnc_blind_sighted = {
	params ["_unit", "_enemy", "_firing"];
	private _ago = [_unit, _enemy] call bcombat_fnc_blind_seen_ago;
	_ago >= 0 && { _ago <= ([bcombat_blind_sighted_seconds, bcombat_blind_fire_seconds] select _firing) }
};

// How long ago the soldier is known to have had _enemy in view, -1 for never: a line of sight stood behind the sight
// time. The stamps are those of bcombat_fnc_position_observe and bcombat_fnc_observe_focus, or a look made now.
bcombat_fnc_blind_view_age = {
	params ["_unit", "_enemy"];
	private _raw = _unit targetKnowledge _enemy;
	private _fix = [_unit, _raw, time] call bcombat_fnc_sight_fix;
	if (_fix isNotEqualTo [] && { ([_unit, "VIEW", _enemy] checkVisibility [eyePos _unit, _fix select 1]) > bcombat_visibility_threshold }) exitWith { time - (_fix select 0) };
	[_unit, _enemy] call bcombat_fnc_blind_stamp_age
};

// The same by the mod's own stamps alone.
bcombat_fnc_blind_stamp_age = {
	params ["_unit", "_enemy"];
	private _at = -1;
	{
		if ((_x param [0, objNull]) == _enemy && { (_x param [1, grpNull]) == group _unit }) then { _at = _at max (_x param [2, -1]); };
	} forEach [_unit getVariable ["bcombat_position_sight", []], _unit getVariable ["bcombat_last_sight", []]];
	[-1, time - _at] select (_at >= 0)
};

// The youngest of a list of ages, -1 when none is known.
bcombat_fnc_blind_youngest = {
	private _known = _this select { _x >= 0 };
	if (_known isEqualTo []) then { -1 } else { selectMin _known }
};

// What his spot shows of one enemy's place, whatever the rules say: [place or [], error, view of it now, of a man who
// kneels there, rises and leans that would show it, the same for the kneeling man, length of the step to the edge that
// would, the same]. The questions are the mod's own, asked as if the sight time of _age seconds were his.
bcombat_fnc_blind_place_shown = {
	params ["_unit", "_enemy", "_age", "_stance"];
	private _what = _unit targetKnowledge _enemy;
	// As if new: his own old sight time would refuse a fresh report of his squad.
	([_unit, [_what select 0 || { _what select 1 }, 0, _what select 5, _what select 6]] call bcombat_fnc_anchor_from_knowledge) params ["_ok", "_at", "_error"];
	if (!_ok) exitWith { [[], _error, 0, 0, [], [], 0, 0] };
	private _points = [_at, _at vectorAdd [0, 0, -bcombat_blind_kneel_drop]];
	private _dated = +_what;
	{ _dated set _x; } forEach [[1, true], [2, time - _age], [5, 0]];
	[_at, _error] + (_points apply { [_unit, "VIEW", _enemy] checkVisibility [eyePos _unit, _x] }) + (_points apply {
		if (_stance == "Up") then { [] } else { ([_unit, _enemy, _dated, _x, _stance] call bcombat_fnc_cover_rises) select 2 }
	}) + (_points apply {
		private _spot = [_unit, _x, _enemy, 1.8 min (bcombat_cover_radius select 0), true] call bcombat_fnc_cover_find_peek_pos;
		if (_spot isEqualTo []) then { 0 } else { _unit distance2D (_spot select 0) }
	})
};

// The trace asks rules that keep a clock of their own: when the squad halted, whether players are near, when a grenade was gone. What
// they note down on being asked is put back, so that a fight that is traced goes as it would have gone.
bcombat_fnc_blind_trace = {
	params ["_unit"];
	private _group = group _unit;
	private _halt = _group getVariable "bcombat_halt";
	private _range = _unit getVariable "bcombat_degradation_cache";
	private _players = [bcombat_player_positions, bcombat_player_positions_until];
	private _grenade = _unit getVariable "bcombat_grenade_evade";
	if (!isNil "_grenade") then { _grenade = +_grenade; };
	_this call bcombat_fnc_blind_trace_write;
	_group setVariable ["bcombat_halt", if (isNil "_halt") then { nil } else { _halt }];
	_unit setVariable ["bcombat_degradation_cache", if (isNil "_range") then { nil } else { _range }];
	bcombat_player_positions = _players select 0;
	bcombat_player_positions_until = _players select 1;
	_unit setVariable ["bcombat_grenade_evade", if (isNil "_grenade") then { nil } else { _grenade }];
};
bcombat_fnc_blind_trace_write = {
	params ["_unit", "_hold", "_moment", "_anchor", "_episode"];
	private _members = (units _unit) select { alive _x && { local _x } };
	private _stance = [_unit] call bcombat_fnc_stance_get;

	// The enemies the engine gives him a place for, each with the youngest sight time in his squad, the latest first.
	// The engine's list carries an age of its own, which the trace sets beside the members' sight times.
	private _enemies = [];
	private _order = [];
	{
		_x params ["", "_who", "", "", "", "_listAge"];
		if (isNull _who || { !alive _who } || { captive _who } || { !(_who isKindOf "CAManBase") }
			|| { !([_unit, _who] call bcombat_fnc_is_enemy) }) then { continue };
		private _squad = (_members apply { [_x, _who] call bcombat_fnc_blind_sight_age }) call bcombat_fnc_blind_youngest;
		if (_squad < 0 || { _squad >= 60 }) then { continue };
		_order pushBack [_squad, count _enemies];
		_enemies pushBack [_who, _squad, _listAge];
	} forEach (_unit targetsQuery [objNull, sideUnknown, "", [], 0]);
	_order sort true;
	_enemies = _order apply { _enemies select (_x select 1) };

	// The rest of the line is about the threat of the hold, or the nearest enemy where his squad has lost that one.
	private _threat = _hold param [6, objNull];
	private _index = _enemies findIf { _x select 0 == _threat };
	if (_index < 0 && { _enemies isNotEqualTo [] }) then {
		private _gaps = _enemies apply { _unit distance2D (_unit getHideFrom (_x select 0)) };
		_index = _gaps find (selectMin _gaps);
	};
	(_enemies param [_index max 0, [objNull, -1, -1]]) params ["_enemy", "_squadAge", "_listAge"];
	([_unit, _enemy, _squadAge, _stance] call bcombat_fnc_blind_place_shown) params ["_at", "_error", "_view", "_viewLow", "_rises", "_risesLow", "_step", "_stepLow"];
	private _bestOk = _at isNotEqualTo [];

	// Of the eight his squad had contact with last, within the memory of an initiative: how many he has in view, could see
	// by a rise, could see from the edge. In front of them the youngest sight time of all.
	private _dated = _enemies select { _x select 1 < bcombat_initiative_memory_seconds };
	private _shown = (_dated select [0, 8]) apply { [_unit, _x select 0, _x select 1, _stance] call bcombat_fnc_blind_place_shown };
	private _hidden = _shown select { _x select 2 <= bcombat_visibility_threshold };
	private _counts = [(_enemies param [0, [objNull, -1]]) select 1, count _dated, count _shown - count _hidden, { _x select 4 isNotEqualTo [] } count _hidden, { _x select 6 > 0 } count _hidden];

	// Whom the mod would act against today (bcombat_fnc_initiative_target without its age limit).
	private _today = getAttackTarget _unit;
	if (isNull _today || { !alive _today } || { !([_unit, _today] call bcombat_fnc_is_enemy) }) then { _today = _unit findNearestEnemy _unit; };
	if (!isNull _today && { !alive _today }) then { _today = objNull; };
	private _raw = if (isNull _today) then { [false, false, -1, -1, sideUnknown, 1000, [], false] } else { _unit targetKnowledge _today };
	private _knowledge = [_raw, time] call bcombat_fnc_knowledge_from_raw;
	private _contact = _knowledge select 1;
	([_unit, _knowledge] call bcombat_fnc_anchor_from_knowledge) params ["_todayOk", "_todayAt"];

	private _level = _unit getVariable ["bcombat_suppression_level", 0];
	private _bold = _unit getVariable ["bcombat_disposition", 0.5];
	private _fired = time - (_unit getVariable ["bcombat_fire_time", -1e6]);
	private _shotAt = time - (_unit getVariable ["bcombat_suppression_time", -1e6]);
	private _tasked = time - (_unit getVariable ["bcombat_task_end_time", -1e6]);
	(_unit getVariable ["bcombat_initiative", [-1e6, 0, ""]]) params ["_lastTry", "_fails"];
	if ((_fired min _shotAt) < time - _lastTry) then { _fails = 0; };
	private _lull = bcombat_initiative_lull * (1.5 - _bold);
	// A fresh landing is looked at before the lull is over (bcombat_fnc_initiative_offer).
	private _early = currentCommand _unit == "STOP" && { time >= (_episode getOrDefault ["next", 1e10]) } && { (_fired min _shotAt) >= 2 };

	private _looks = [_unit, "looks", []] call bcombat_fnc_cover_field;
	private _assigned = assignedTarget _unit;
	private _focus = getAttackTarget _unit;
	private _muzzle = _todayOk && { [_unit, _todayAt, (bcombat_stance_heights get _stance) select 0, _today, bcombat_cover_opening_range] call bcombat_fnc_muzzle_probe_clear };
	private _rise = [[
		["switched off", { !bcombat_allow_initiative || { !bcombat_allow_cover } }],
		["not AI led", { !([_unit] call bcombat_fnc_is_ai_unit) || { [_unit] call bcombat_fnc_is_player_led && { !([_unit] call bcombat_fnc_player_hold_free) } } || { !local group _unit } }],
		["not in combat", { behaviour _unit != "COMBAT" }],
		["task running", { [_unit] call bcombat_fnc_has_task }],
		["far from players", { !([_unit] call bcombat_fnc_is_in_detail_range) }],
		["no enemy near", { isNull _today }],
		["never had contact", { !isNull _today && { _contact < 0 } }],
		["contact too old", { _contact >= bcombat_initiative_memory_seconds }],
		["place refused", { !isNull _today && { !_todayOk } }],
		["distance", { _todayOk && { _unit distance2D _todayAt < 8 || { _unit distance2D _todayAt > ([_unit] call bcombat_fnc_weapon_max_range) } } }],
		["ordered", { [_unit, true] call bcombat_fnc_is_command_busy || { !(currentCommand _unit in ["", "STOP", "ATTACK"]) } }],
		["moving", { vectorMagnitude velocity _unit >= 0.5 }],
		["cannot fire", { !canFire _unit || { (_unit ammo currentWeapon _unit) <= 0 } }],
		["hold fire", { !([_unit] call bcombat_fnc_may_open_fire) }],
		["AI lock", { ["FIREWEAPON", "TARGET", "AUTOTARGET", "COVER"] findIf { !(_unit checkAIFeature _x) } >= 0 || { !([_unit] call bcombat_fnc_can_reposition) } }],
		["friend in the line", { _unit getVariable ["bcombat_lof_blocked", false] || { time < (_unit getVariable ["bcombat_lof_suppress_until", 0]) } }],
		["pressure", { _level > 30 + 30 * _bold }],
		["fired lately", { !_early && { _fired < _lull } }],
		["shot at lately", { !_early && { _shotAt < _lull } }],
		["task ended lately", { !_early && { _tasked < _lull } }],
		["tried lately", { !_early && { time - _lastTry < _lull * (1 + (_fails min 2)) } }],
		["muzzle clear", { _muzzle }],
		["hold is over", { time >= (_hold param [4, -1]) && { !([_unit, _hold] call bcombat_fnc_cover_extra_time) } }],
		["waiting for cover", { (_hold param [8, -1]) >= 0 }],
		["left his place", { !([_unit] call bcombat_fnc_cover_owns_stop) || { !([_unit] call bcombat_fnc_cover_at_hold) } }],
		["squad stopped", { !bcombat_dev_body && { ([_unit, "retained", ""] call bcombat_fnc_cover_field) == "squad stopped" } }],
		["grenade", { [_unit] call bcombat_fnc_grenade_evading }],
		["stance ordered", { !(toUpper unitPos _unit in ["AUTO", toUpper (_unit getVariable ["bcombat_stance", ""])]) }],
		["another target", { !isNull _today && { (!isNull _assigned && { _assigned != _today }) || { !isNull _focus && { _focus != _today } } } }],
		["target ignored", { _raw param [7, false] }],
		["leaning", { (_unit getVariable ["bcombat_lean", []]) isNotEqualTo [] }],
		["standing", { _stance == "Up" }],
		["looked already", { _looks findIf { _x select 0 == _today && { (_raw select 2) <= (_x select 1) } } >= 0 }],
		["not his own sight", { !isNull _today && { !(_raw select 1) || { (_raw select 2) <= 0 } } }],
		["sight too old", { (_raw select 1) && { (_raw select 2) > 0 } && { time - (_raw select 2) >= bcombat_initiative_memory_seconds } }],
		["error", { !isNull _today && { (_raw select 5) > 2 } }]
	]] call bcombat_fnc_blind_refused;

	private _halt = [_unit] call bcombat_fnc_cover_halt_epoch;
	private _waypoint = group _unit call bcombat_fnc_group_get_waypoint;
	private _leader = leader _unit;
	// The rules a step to the edge has of its own, beyond a rise's (bcombat_fnc_edge_permitted, bcombat_fnc_initiative_edge).
	private _edge = [[
		["no halt", { _halt < 0 || { !bcombat_allow_halt_cover } }],
		["squad moved on", { _halt >= 0 && { ([group _unit] call bcombat_fnc_group_halt_state) isNotEqualTo [true, _halt] } }],
		["on a route", { !(_waypoint select 3) }],
		["came from an order", { (_hold select 2) isNotEqualTo [] }],
		["not the threat he fled", { (_hold param [6, objNull]) != _today }],
		["not anchored on the leader", { (_hold select 0) != _leader || { !alive _leader } || { !local _leader } }],
		["not kneeling", { animationState _unit != "amovpknlmstpsraswrfldnon" }],
		["walked already", { [_unit, "edge", false] call bcombat_fnc_cover_field }],
		["hold nearly over", { time + 4 >= (_hold param [4, -1]) }],
		["too near", { _todayOk && { _unit distance2D _todayAt < bcombat_halt_min_distance } }]
	]] call bcombat_fnc_blind_refused;

	private _age = { params ["_since"]; [-1, time - _since] select (_since > 0) };
	["HOLD", clientOwner, time, netId _unit, _moment, [
		[_unit, "trigger", ""] call bcombat_fnc_cover_field, parseNumber (_halt >= 0), parseNumber (_waypoint select 3), parseNumber (_unit == _leader),
		parseNumber (count _episode > 0), (_hold param [4, -1]) - time,
		if (isNull _anchor || { (_hold param [7, -1]) < 0 }) then { "na" } else { (_unit distance2D _anchor) - (_hold select 7) }
	], [
		_stance, _level, _shotAt min 999, _fired min 999, currentCommand _unit, [_unit] call bcombat_fnc_task_get_name,
		(_enemies apply { [_unit, _x select 0] call bcombat_fnc_blind_view_age }) call bcombat_fnc_blind_youngest
	], [
		netId _today, [_raw select 2] call _age, [_raw select 3] call _age,
		netId _enemy, [_unit, _enemy] call bcombat_fnc_blind_sight_age, _squadAge, _listAge,
		(_members apply { [_x, _enemy] call bcombat_fnc_blind_view_age }) call bcombat_fnc_blind_youngest,
		_error, parseNumber _bestOk, if (_bestOk) then { _unit distance2D _at } else { "na" }
	], _counts, [_view, _viewLow], [_rise, _rises, _risesLow], [_edge, _step, _stepLow]] call bcombat_fnc_action_write;
};

// What a comparison for a holder offered, chose and did (bcombat_fnc_initiative_try).
bcombat_fnc_blind_trace_try = {
	params ["_unit", "_target", "_release", "_seen", "_source", "_options", "_winner", "_actual", ["_blind", createHashMap]];
	["HTRY", clientOwner, time, netId _unit, netId _target, _release, _seen, _source, _options apply { _x select [0, 2] }, _winner, _actual,
		(_blind getOrDefault ["seconds", "na"]), _blind getOrDefault ["why", []]] call bcombat_fnc_action_write;
};

// For the overlay (bcombat_fnc_routine_register): a look that rests on a squadmate's sighting, from the choice until the fire
// task ends, and the place the sighting names. "seen" once he has the man in view himself, which is when he is named his target.
["look on a report", {
	params ["_unit"];
	if (([_unit] call bcombat_fnc_task_get_name) != "bcombat_fnc_task_fire") exitWith { [] };
	private _state = _unit getVariable ["bcombat_fire_state", createHashMap];
	(_state getOrDefault ["opening", []]) params ["", "", ["_point", []], "", ["_sighting", -1]];
	if (_sighting < 0) exitWith { [] };
	private _enemy = _state getOrDefault ["enemy", objNull];
	private _step = "rising";
	if ([_unit] call bcombat_fnc_peek_reached) then {
		_step = ["up, not seen", "seen"] select (!isNull _enemy && { [_unit, _enemy, _state getOrDefault ["visible", false]] call bcombat_fnc_blind_sighted });
	};
	[_step, [[], [[ASLToAGL _point, ["reported", "remembered"] select (_state call bcombat_fnc_opening_recalls)]]] select (_point isNotEqualTo [])]
}] call bcombat_fnc_routine_register;
