// ----------------------------------------
// bCombat Library: blind_hold.sqf
// ----------------------------------------
// What a soldier who holds cover could do about an enemy he does not see (docs/plans/blind_hold_return.md).
//
// The trace: at level 2 of the action records (lib/action.sqf) each look at a begun hold writes one HOLD line, and each
// comparison made for a holder one HTRY line. HOLD says why the hold ends or that it goes on, what he and his squad know
// of the enemy, whether the enemy's place is in view, what a rise or a step to the edge would show, and every rule that
// refuses them today, in the order the mod asks them. The trace reads and writes lines. It gives no command, rolls no
// die and leaves no variable. It reads what the soldiers perceive, never where the enemy is.

// Two heights for one place. bcombat_fnc_anchor_from_knowledge lifts it to 1.5 m above the ground at least, a standing
// man's eye. This much lower are the eyes of a man who kneels there.
bcombat_blind_kneel_drop = 0.45;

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

// How long ago the soldier is known to have had _enemy in view, -1 for never: a line of sight stood behind the sight
// time. The stamps are those of bcombat_fnc_position_observe and bcombat_fnc_observe_focus, or a look made now.
bcombat_fnc_blind_view_age = {
	params ["_unit", "_enemy"];
	private _raw = _unit targetKnowledge _enemy;
	private _fix = [_unit, _raw, time] call bcombat_fnc_sight_fix;
	if (_fix isNotEqualTo [] && { ([_unit, "VIEW", _enemy] checkVisibility [eyePos _unit, _fix select 1]) > bcombat_visibility_threshold }) exitWith { time - (_fix select 0) };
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
bcombat_fnc_blind_offers = {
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

bcombat_fnc_blind_trace = {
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
	([_unit, _enemy, _squadAge, _stance] call bcombat_fnc_blind_offers) params ["_at", "_error", "_view", "_viewLow", "_rises", "_risesLow", "_step", "_stepLow"];
	private _bestOk = _at isNotEqualTo [];

	// Of the eight his squad had contact with last, within the memory of an initiative: how many he has in view, could see
	// by a rise, could see from the edge. In front of them the youngest sight time of all.
	private _dated = _enemies select { _x select 1 < bcombat_initiative_memory_seconds };
	private _shown = (_dated select [0, 8]) apply { [_unit, _x select 0, _x select 1, _stance] call bcombat_fnc_blind_offers };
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
		["not AI led", { !([_unit] call bcombat_fnc_is_ai_unit) || { [_unit] call bcombat_fnc_is_player_led } || { !local group _unit } }],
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
		["squad stopped", { ([_unit, "retained", ""] call bcombat_fnc_cover_field) == "squad stopped" }],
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
	params ["_unit", "_target", "_release", "_seen", "_source", "_options", "_winner", "_actual"];
	["HTRY", clientOwner, time, netId _unit, netId _target, _release, _seen, _source, _options apply { _x select [0, 2] }, _winner, _actual] call bcombat_fnc_action_write;
};
