// ----------------------------------------
// bCombat Library: halt.sqf
// ----------------------------------------
// Halt posture (what a soldier does when no movement command is given): once a squad has halted in combat, each
// soldier that stands in the open takes a position in cover near its formation slot, facing the threat it perceives,
// and holds it until the squad moves on. AI-led soldiers can keep a demonstrated opening without taking a hold.
// The leader searches around its own position. With
// bcombat_allow_player_group_halt_cover (default off) a player's squad does too, once the player has stood a
// while; the player itself is never moved. This file only decides
// when and where: the move, the stop, the hold and the hand-back are the cover activity's (task_move_to_cover, the
// cover hold in lib/owner.sqf and task_rejoin), and a halt hold's own releases live in bcombat_fnc_cover_exit_reason.

// Independent parts of Dev: Cover, for the town comparison.
bcombat_halt_squad_date = true;
bcombat_halt_own = true;
bcombat_halt_own_seconds = 5;
bcombat_halt_combat = true;
bcombat_halt_keep = true;
bcombat_halt_memory = true;
bcombat_halt_quiet_seconds = 10;

// The leader must have stood still with nowhere to go this long (s) before the squad counts as halted.
bcombat_halt_settle = 3;
// A player leader must have stood this long (s), and its halt lasts until it has walked this far (m) from
// where it stood: unlike an AI leader's, a player's standing still says little, and it shifts about while it waits.
bcombat_halt_player_settle = 10;
bcombat_halt_player_break = 3;
// How far from its slot (m) a member may take cover, and the leader from where it stands (the formation leash).
bcombat_halt_radius = [8, 6];
// The longest halt move (m). A member farther than its radius from its slot is not at its slot (the engine's formation
// may be placing it), and is left alone.
bcombat_halt_max_travel = 10;
// The shortest halt move (m). The engine can count a shorter doMove done before the soldier has left the open:
// two-metre moves in test_halt_cover ended as "move order dropped" short of the wall (verify the engine's threshold).
bcombat_halt_min_travel = 3;
// One cover search per soldier per this many seconds, whatever it finds.
bcombat_halt_retry = 12;
// No halt move against a threat closer than this (m): that close, moving is the riskier choice.
bcombat_halt_min_distance = 15;
// A halt move only answers a threat the soldier saw, or was endangered by, this recently (s). A soldier standing at
// its slot is often looking elsewhere, so its knowledge of a still enemy ages well past the cover hold's 10 s while in
// view.
bcombat_halt_threat_fresh = 30;
// Longest halt hold (s), for a member and for the leader. The squad is halted anyway, unlike under the cover hold's
// 30 s cap, and a member that reached the cap would only walk out to its slot and take the same cover again. The leader's is
// shorter: while it holds, its squad counts as halted, so its cap is the backstop for a halt that ended in a way the
// halt state cannot see (verify: whether a waypoint's timeout runs while its leader holds under STOP).
bcombat_halt_hold_max = [300, 120];
// A halt hold's threat counts as lost after this long (s) without a sighting or being endangered by it: at least
// bcombat_halt_threat_fresh more than the move asked, so a hold does not end as soon as it starts.
bcombat_halt_threat_memory = 60;

// A view can open and shut between two observations of the squad's
// focus. Veto on a recent personal date too, even without a line now.
// A heard shot can set that date: it can spare an attack, never buy one.
bcombat_fnc_halt_quiet = {
	params ["_unit"];
	(([_unit] call bcombat_fnc_squad_eyes) findIf {
		private _man = _x;
		([_man getVariable ["bcombat_position_sight", []], _man getVariable ["bcombat_last_sight", []]] findIf {
			_x isNotEqualTo [] && { (_x select 1) == group _man } && { time - (_x select 2) < bcombat_halt_quiet_seconds }
		}) >= 0 || {
			private _enemies = _man targets [true];
			_enemies pushBackUnique (getAttackTarget _man);
			_enemies = _enemies select { alive _x && { !captive _x } && { [_man, _x] call bcombat_fnc_is_enemy } };
			// Also keep the blind hold's veto on an older personal contact
			// down an open line while waiting for the engine sight retest.
			(_enemies findIf {
				private _ago = [_man, _x] call bcombat_fnc_blind_seen_ago;
				_ago >= 0 && { _ago < bcombat_halt_quiet_seconds }
			}) >= 0 || { [_man, _enemies] call bcombat_fnc_blind_in_view_of_his }
		}
	}) < 0
};

// ATTACK can hide an order. The pulse may expose it only while the old
// duty still stands, and only on the same terms as a seated corner.
bcombat_fnc_halt_may_keep = {
	params ["_unit", "_hold", "_duty", "_epoch"];
	private _anchor = _hold select 0;
	bcombat_halt_keep && { _epoch >= 0 } && { time < (_hold select 4) && { (_hold select 8) < 0 } }
		&& { (_duty select 4) select 3 }
		&& { [_unit] call bcombat_fnc_halt_combat_allowed }
		&& { [_unit, _duty] call bcombat_fnc_can_pause_attack }
		&& { [_unit] call bcombat_fnc_corner_may_pulse }
		&& { !([_unit] call bcombat_fnc_has_task) && { (_hold select 2) isEqualTo [] } }
		&& { alive _anchor && { group _anchor == group _unit } }
		&& { (_hold select 7) < 0 || { (_unit distance2D _anchor) - (_hold select 7) < 5 } }
		&& { ([group _unit] call bcombat_fnc_group_halt_state) isEqualTo [true, _epoch] }
		&& { [_unit] call bcombat_fnc_halt_quiet }
};

// Only admission to shelter may use this bearing. memory_known owns all
// filters, including forgetTarget and the near limit. Trace an old bearing
// to its recorded endpoint for the solver, never invent a range or put
// a remembered point into target knowledge, fire or the renewal check.
bcombat_fnc_halt_memory_point = {
	params ["_unit", "_enemy"];
	if (!bcombat_halt_memory || { !bcombat_dev_body } || { !([_unit] call bcombat_fnc_halt_combat_allowed) }
		|| { !([_unit, _enemy] call bcombat_fnc_search_source_allowed) }) exitWith { [] };
	private _known = [_unit] call bcombat_fnc_memory_known;
	private _i = _known findIf { (_x select 0) == _enemy };
	if (_i < 0) exitWith { [] };
	(_known select _i) params ["", "_age", "", "_place", "_who"];
	if (_place isEqualTo []) then {
		{
			if ((_x select 0) == _enemy && { (_x select 3) == _who } && { time - (_x select 2) == _age }) exitWith {
				_place = +(_x select 1);
			};
		} forEach ((_unit getVariable ["bcombat_memory", []]) + ((group _unit) getVariable ["bcombat_memory", []]));
	};
	if (_place isEqualTo []) exitWith { [] };
	_place set [2, (_place select 2) max (getTerrainHeightASL _place + 1.5)];
	[_place, _age]
};

// An undated group report can justify shelter without giving him a personal
// sighting. Change only the age of this private defensive estimate.
bcombat_fnc_halt_knowledge = {
	params ["_unit", "_enemy", "_raw", "_now"];
	private _knowledge = [_raw, _now] call bcombat_fnc_knowledge_from_raw;
	// For shelter alone the place is enough. Keep the actual age and uncertainty.
	if ([_unit] call bcombat_fnc_halt_combat_allowed) exitWith {
		if (_raw param [7, false] || { captive _enemy } || { !([_unit, _enemy] call bcombat_fnc_is_enemy) }) exitWith { [false, -1, 1000, []] };
		if !(([_unit, _knowledge, true] call bcombat_fnc_anchor_from_knowledge) select 0) then {
			{
				if (_x == _unit) then { continue };
				private _other = _x targetKnowledge _enemy;
				if (_other param [7, false]) then { continue };
				private _report = [_other, _now] call bcombat_fnc_knowledge_from_raw;
				if (([_unit, _report, true] call bcombat_fnc_anchor_from_knowledge) select 0) exitWith { _knowledge = _report; };
			} forEach ([_unit] call bcombat_fnc_squad_eyes);
		};
		_knowledge
	};
	_knowledge params ["_known", "_age"];
	if (bcombat_dev_cover && { bcombat_halt_squad_date } && { _known }
		&& { _age < 0 || { _age >= bcombat_halt_threat_fresh } }
		&& { !(_raw param [7, false]) } && { alive _enemy && { !captive _enemy } }
		&& { [_unit, _enemy] call bcombat_fnc_is_enemy }) then {
		private _view = [_unit, _enemy] call bcombat_fnc_squad_view_age;
		if (_view >= 0 && { _view < bcombat_initiative_memory_seconds }) then { _knowledge set [1, _view]; };
	};
	_knowledge
};

// No focus of his own. Ask for an enemy from his squad's knowledge for Halt only.
bcombat_fnc_halt_enemy = {
	params ["_unit"];
	private _enemy = objNull;
	{
		private _known = _x findNearestEnemy _x;
		if ([_unit, _known] call bcombat_fnc_search_source_allowed) exitWith { _enemy = _known; };
	} forEach ([_unit] call bcombat_fnc_squad_eyes);
	if (isNull _enemy) then {
		{
			if ([_unit, _x] call bcombat_fnc_search_source_allowed) exitWith { _enemy = _x; };
		} forEach (_unit targets [true]);
	};
	_enemy
};

bcombat_fnc_halt_duty = {
	params ["_unit"];
	[group _unit, leader _unit, currentWaypoint group _unit, (group _unit) call bcombat_fnc_group_get_waypoint]
};

// Maintenance alone starts a watch and asks for a move. Between sweeps a
// short walk or a task can start and finish at the same place. Invalidate
// this observation only, even if he has since changed owner and come back.
bcombat_fnc_halt_watch = {
	if (canSuspend) exitWith { [bcombat_fnc_halt_watch, _this] call CBA_fnc_directCall };
	params ["_unit", "_free"];
	if (!local _unit) exitWith {};
	private _old = _unit getVariable ["bcombat_halt_still", []];
	if (!_free || { !([_unit] call bcombat_fnc_own_halt_free) }
		|| { !([_unit, bcombat_task_prio_initiative, "move"] call bcombat_fnc_owner_may_act) }) exitWith {
		if (_old isNotEqualTo []) then { _unit setVariable ["bcombat_halt_still", nil]; };
	};
	private _duty = [_unit] call bcombat_fnc_halt_duty;
	if (_old isEqualTo [] || { _old select 3 isNotEqualTo _duty }
		|| { bcombat_maintenance_pass - (_old select 2) > 1 }
		|| { _unit distance2D (_old select 1) >= 0.5 }) then {
		private _watch = [time, getPosATL _unit, bcombat_maintenance_pass, _duty];
		_unit setVariable ["bcombat_halt_still", _watch];
		[{
			params ["_unit", "_watch"];
			!local _unit || { !alive _unit } || { !bcombat_enable || { !bcombat_dev_cover || { !bcombat_halt_own } } }
				|| { !((_unit getVariable ["bcombat_halt_still", []]) isEqualRef _watch) }
				|| { vectorMagnitude velocity _unit >= 0.5 || { [_unit] call bcombat_fnc_has_task } }
				|| { currentCommand _unit == "STOP" || { behaviour _unit != "COMBAT" } }
				|| { bcombat_maintenance_pass - (_watch select 2) > 1 }
		}, {
			params ["_unit", "_watch"];
			if (local _unit && { (_unit getVariable ["bcombat_halt_still", []]) isEqualRef _watch }) then {
				_unit setVariable ["bcombat_halt_still", nil];
			};
		}, [_unit, _watch]] call CBA_fnc_waitUntilAndExecute;
	} else {
		_old set [2, bcombat_maintenance_pass];
	};
};

bcombat_fnc_halt_own_ready = {
	params ["_unit"];
	private _watch = _unit getVariable ["bcombat_halt_still", []];
	_watch isNotEqualTo [] && { (_watch select 2) == bcombat_maintenance_pass }
		&& { time - (_watch select 0) >= bcombat_halt_own_seconds }
		&& { _unit distance2D (_watch select 1) < 0.5 }
		&& { [_unit] call bcombat_fnc_own_halt_free }
		&& { (_watch select 3) isEqualTo ([_unit] call bcombat_fnc_halt_duty) }
};

// voluntary_commit has checked the order and charged the search. Its ordinary
// Halt branch sends him on a walk. A hold here can use either a settled
// group or a personal halt. Both need the same epoch as at the search.
bcombat_fnc_halt_own_commit = {
	params ["_s", "_chosen"];
	private _unit = _s get "unit";
	private _epoch = _s get "ownEpoch";
	private _here = "haltHere" in _s;
	private _groupHalt = _s getOrDefault ["haltHere", false];
	private _cover = _chosen select 2;
	private _pos = _cover select 0;
	if (([_unit] call bcombat_fnc_halt_block) != "" || { !_groupHalt && { !([_unit] call bcombat_fnc_halt_own_ready) } }
		|| { private _state = [group _unit] call bcombat_fnc_group_halt_state;
			(_state select 1) != _epoch || { _groupHalt && { !(_state select 0) } } }
		|| { !([_unit, _pos] call bcombat_fnc_can_move_to_cover) }) exitWith { "" };
	if (_here) exitWith { [_unit, _cover, _s get "target", _epoch, _s get "order"] call bcombat_fnc_halt_here };
	if !([_unit, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_initiative, [_cover, _s get "target", "halt", _epoch]] call bcombat_fnc_task_set) exitWith { "" };
	[_unit, _pos, [25, 45] select ((_cover select 2) == 1)] call bcombat_fnc_cover_blacklist_add;
	[{ format ["halt personal unit=%1 epoch=%2", _unit, _epoch] }, 4] call bcombat_fnc_debug;
	"halt"
};

bcombat_fnc_halt_here = {
	params ["_unit", "_cover", "_enemy", "_epoch", "_order"];
	private _at = getPosASL _unit;
	if (_at distance2D (AGLToASL (_cover select 0)) > 0.1 || { [group _unit, _at] call bcombat_fnc_cover_is_reserved }
		|| { [_at, _unit] call bcombat_fnc_cover_is_occupied }) exitWith { "" };
	if !([_unit, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_initiative, [_cover, _enemy, "halt", _epoch], _order] call bcombat_fnc_task_set) exitWith { "" };
	[_unit, _cover select 0] call bcombat_fnc_cover_blacklist_add;
	"halt"
};

// The ordinary comparison ends before halt_try for a missing date or
// place. Only shelter may use an older place or the squad's estimate.
bcombat_fnc_halt_sweep = {
	if (canSuspend) exitWith { [bcombat_fnc_halt_sweep, _this] call CBA_fnc_directCall };
	params ["_unit", "_enemy"];
	private _raw = [];
	private _combat = [_unit] call bcombat_fnc_halt_combat_allowed;
	if (!bcombat_dev_cover || { !bcombat_halt_squad_date && { !_combat } } || { !bcombat_allow_halt_cover }
		|| { !isNull ([_unit, _enemy, _raw] call bcombat_fnc_initiative_target) && {
			!_combat || { ([_unit, [_raw, time] call bcombat_fnc_knowledge_from_raw] call bcombat_fnc_anchor_from_knowledge) select 0 }
		} }) exitWith {
		[_unit, _enemy, false, false, true] call bcombat_fnc_initiative_try
	};
	if ((_raw isEqualTo [] && { !_combat }) || { _raw param [7, false] } || { !local group _unit }
		|| { [_unit] call bcombat_fnc_is_player_led }
		|| { currentCommand _unit == "MOVE" && { !([_unit] call bcombat_fnc_in_formation) } }) exitWith { "" };
	// initiative_target returned the knowledge but not the rejected object.
	private _target = getAttackTarget _unit;
	if (isNull _target || { !alive _target } || { !([_unit, _target] call bcombat_fnc_is_enemy) }) then { _target = _enemy; };
	private _options = [];
	private _s = createHashMapFromArray [["raw", _raw], ["options", _options], ["report", true]];
	[_unit, _target, false, _s] call bcombat_fnc_halt_try;
	if !("haltSearch" in _s) exitWith { "" };
	if ("haltMemory" in _s && { (([_unit, _s get "target"] call bcombat_fnc_halt_memory_point) param [0, []]) isNotEqualTo (_s get "point") }) exitWith { "" };
	private _choice = [_options] call bcombat_fnc_utility_best;
	private _actual = [_s, _choice] call bcombat_fnc_voluntary_commit;
	[{ format ["position unit=%1 source=squad age=%2 offers=%3 winner=%4 actual=%5", _unit, _s get "age",
		_options apply { _x select [0,2] }, _choice select 0, _actual] }, 30] call bcombat_fnc_debug;
	_actual
};

// Called before searching and again before committing a scheduled search.
// A new task, fire or mission order can arrive during the geometry work.
bcombat_fnc_halt_block = {
	params ["_unit", ["_renew", false]];
	if (!bcombat_allow_halt_cover || { !([_unit] call bcombat_fnc_is_ai_unit) } || { behaviour _unit != "COMBAT" }) exitWith { "ineligible" };
	if (!bcombat_allow_player_group_halt_cover && { [_unit] call bcombat_fnc_is_player_led }) exitWith { "player setting" };
	if ([_unit] call bcombat_fnc_has_task || { !([_unit, bcombat_task_prio_initiative, ["move", ""] select _renew] call bcombat_fnc_owner_may_act) }) exitWith { "busy" };
	if (vectorMagnitude (velocity _unit) >= 0.5) exitWith { "moving" };
	if ((_unit getVariable ["bcombat_suppression_level", 0]) > 25 || { time - (_unit getVariable ["bcombat_suppression_time", -1e6]) < 2 }) exitWith { "under fire" };
	if !([_unit] call bcombat_fnc_is_in_detail_range) exitWith { "outside detail" };
	if (_renew) exitWith {
		["no free hold", ""] select (currentCommand _unit == "STOP" && { [_unit] call bcombat_fnc_cover_owns_stop }
			&& { _unit == leader _unit || { bcombat_cover_mode == 1 } }
			&& { [_unit] call bcombat_fnc_cover_at_hold } && { !([_unit] call bcombat_fnc_cover_locked) }
			&& { !([_unit] call bcombat_fnc_scout_active) } && { !([_unit] call bcombat_fnc_hop_active) })
	};

	// Orders precede formation. A stationary engine ATTACK may still seek
	// cover, including a player's Engage. The executor keeps that order.
	if (_unit == leader _unit && { !([_unit] call bcombat_fnc_is_player_led) }) exitWith { "" };
	if (bcombat_cover_mode == 1 && { currentCommand _unit == "" || { [_unit] call bcombat_fnc_in_formation } || { [_unit] call bcombat_fnc_in_engine_attack } }) exitWith { "" };
	"ordered"
};

// The original order and distance to the leader still apply. A break in the
// squad halt, even during a personal halt, cannot earn another interval.
bcombat_fnc_halt_renew = {
	params ["_unit", "_hold"];
	private _epoch = [_unit] call bcombat_fnc_cover_halt_epoch;
	if (_epoch < 0 || { !([_unit] call bcombat_fnc_halt_combat_allowed) }
		|| { !local group _unit || { ([_unit, true] call bcombat_fnc_halt_block) != "" } }
		|| { (_hold select 8) >= 0 || { (_hold select 2) isNotEqualTo [] } }
		|| { ([group _unit] call bcombat_fnc_group_halt_state) isNotEqualTo [true, _epoch] }
		|| { !([_unit, getPosATL _unit] call bcombat_fnc_can_move_to_cover) }) exitWith { false };
	// His own STOP makes the leader look settled. It cannot extend an unfinished march.
	if (_unit == leader _unit && { ((group _unit call bcombat_fnc_group_get_waypoint) select 2) in ["MOVE", "SAD", "DESTROY"] }) exitWith { false };
	private _area = [_unit, "hold"] call bcombat_fnc_leash_area;
	if (_area isEqualTo [] || { !(_unit inArea _area) }) exitWith { false };
	private _enemy = _hold select 6;
	if !([_unit, _enemy] call bcombat_fnc_search_source_allowed) then { _enemy = [_unit] call bcombat_fnc_halt_enemy; };
	if (isNull _enemy) exitWith { false };
	private _k = [_unit, _enemy, _unit targetKnowledge _enemy, time] call bcombat_fnc_halt_knowledge;
	([_unit, _k, true] call bcombat_fnc_anchor_from_knowledge) params ["_known", "_point"];
	if (!_known || { _unit distance2D _point < bcombat_halt_min_distance }
		|| { _unit distance2D _point > ([_unit] call bcombat_fnc_weapon_max_range) }
		|| { !(([_unit, _point, _enemy] call bcombat_fnc_unit_in_cover) select 0) }) exitWith { false };
	private _cap = time + (bcombat_halt_hold_max select (_unit == leader _unit));
	if !([_unit, _hold select 3, _cap, -1, _enemy, _point] call bcombat_fnc_cover_hold_begin) exitWith { false };
	[_unit, "cover", "renewed", "none", "still halted in combat"] call bcombat_fnc_owner_log;
	true
};

// Maintenance asks after combat actions and before initiative. "move" means
// admission only. An unclaimed soldier can still act or receive a new order.
bcombat_fnc_halt_try = {
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]], ["_holdingCover", false, [false]], ["_decision", createHashMap]];

	if (!bcombat_allow_halt_cover || { _holdingCover } || { time < (_unit getVariable ["bcombat_halt_next", -1]) }) exitWith { "" };
	if (([_unit] call bcombat_fnc_halt_block) != "") exitWith { "" };
	private _grp = group _unit;
	([_grp] call bcombat_fnc_group_halt_state) params ["_halted", "_epoch"];
	if (!_halted && { !(bcombat_dev_cover && { [_unit] call bcombat_fnc_halt_own_ready }) }) exitWith { "" };
	if !([_unit] call bcombat_fnc_can_move_to_cover) exitWith { "" };

	// One sample dates the ordinary defensive anchor and the distinct personal
	// sight evidence. A recent danger timestamp cannot refresh a sighting.
	private _combat = [_unit] call bcombat_fnc_halt_combat_allowed;
	private _squad = isNull _enemy && { _combat };
	private _threat = if (_squad) then { [_unit] call bcombat_fnc_halt_enemy } else { _enemy };
	if (isNull _threat || { !alive _threat } || { !([_unit, _threat] call bcombat_fnc_is_enemy) }) exitWith { "" };
	private _order = [_unit] call bcombat_fnc_order_snapshot;
	private _now = time;
	private _propose = "options" in _decision;
	private _raw = if (_propose && { !_squad }) then { _decision get "raw" } else { _unit targetKnowledge _threat };
	private _knowledge = [_unit, _threat, _raw, _now] call bcombat_fnc_halt_knowledge;
	_knowledge params ["_known", "_age"];
	if (!_known || { !_combat && { _age < 0 || { _age >= bcombat_halt_threat_fresh } } }) exitWith { "" };
	private _anchor = [_unit, _knowledge, _combat] call bcombat_fnc_anchor_from_knowledge;
	private _report = _decision getOrDefault ["report", false];
	private _memory = _combat && { !(_anchor select 0) } && { !_propose || { _report } } && { bcombat_halt_memory };
	if (_memory) then {
		private _old = [_unit, _threat] call bcombat_fnc_halt_memory_point;
		if (_old isNotEqualTo []) then {
			_anchor = [true, _old select 0];
			_age = _old select 1;
			if (_report) then { _decision set ["haltMemory", true]; };
		};
	};
	if (_propose && { !_report }) then { _anchor set [1,_decision get "point"]; };
	_anchor params ["_hasAnchor", "_threatASL"];
	if (!_hasAnchor) exitWith { "" };
	private _base = getPosASL _unit;
	private _dist = _base distance2D _threatASL;
	if (_dist < bcombat_halt_min_distance || { _dist > ([_unit] call bcombat_fnc_weapon_max_range) }) exitWith { "" };

	private _area = [_unit, "hold"] call bcombat_fnc_leash_area;
	if (_area isEqualTo []) exitWith { "" };
	private _gap = _unit distance2D (_area select 0);
	if (_gap > (_area select 1)) exitWith { "" };
	if (!local _unit) exitWith { "" };
	if (_report) then {
		// The same alternatives and tie order as initiative_try with no
		// demonstrated sight of his own. A report cannot buy a shot.
		private _level = _unit getVariable ["bcombat_suppression_level", 0];
		private _bold = [_unit] call bcombat_fnc_initiative_disposition;
		private _options = _decision get "options";
		_options append [["continue",0], ["recover",_level * (0.4 - 0.2 * _bold)]];
		if (currentCommand _unit == "MOVE") then { _options pushBack ["advance", 6 + 4 * _bold]; };
		_decision set ["unit", _unit];
		_decision set ["target", _threat];
		_decision set ["order", _order];
		_decision set ["held", false];
		_decision set ["from", _base];
		_decision set ["point", _threatASL];
		_decision set ["level", _level];
		_decision set ["age", [_age, bcombat_initiative_memory_seconds] select (_age < 0)];
		_decision set ["seen", -1];
		_decision set ["stance", [_unit] call bcombat_fnc_stance_get];
	};
	private _deadline = time + bcombat_halt_retry;
	if (_propose) then { _decision set ["haltSearch",_deadline]; } else { _unit setVariable ["bcombat_halt_next", _deadline]; };
	// Objects are found by their centre, so search a few metres past the reach:
	// a wall whose middle is farther off can still have its lee inside the leash.
	private _reach = ((_gap + (_area select 1)) min bcombat_halt_max_travel) + 5;
	private _intent = ["evade", "hold"] select (
		[_unit] call bcombat_fnc_may_open_fire && { !([_unit] call bcombat_fnc_fire_locked_by_mission) }
	);
	private _here = [];
	private _radius = bcombat_cover_radius apply { _x min _reach };
	private _cover = [_unit, _threat, _radius, _area, [], _intent, [_base, _anchor, _here]] call bcombat_fnc_find_cover_pos;
	private _stay = _combat && { _here param [0, false] };
	if (_stay) then {
		private _meta = createHashMapFromArray [["class", "hard"], ["height", ["low", "full"] select (_here select 1)], ["threatASL", _threatASL]];
		_cover = [ASLToAGL _base, _here select 2, 0, _meta];
	};
	if (isNil "_cover") exitWith {
		[{ format ["halt no move unit=%1 threat=%2 reach=%3 close=%4", _unit, _threat, _reach, _here] }, 4] call bcombat_fnc_debug;
		""
	};

	if (_propose) exitWith {
		if (_stay) exitWith {
			if ([_unit, _order, true] call bcombat_fnc_cover_stay_free) then {
				_decision set ["ownEpoch", _epoch];
				_decision set ["haltHere", _halted];
				[_decision, "halt", _cover, bcombat_fnc_halt_own_commit] call bcombat_fnc_voluntary_shelter;
			};
			""
		};
		private _pos = _cover select 0;
		private _metres = _unit distance2D _pos;
		if (_metres >= bcombat_halt_min_travel && { _metres <= bcombat_halt_max_travel }
			&& { _metres <= (bcombat_cover_radius select ((_cover select 2) == 1)) }
			&& { [_unit,_pos] call bcombat_fnc_can_move_to_cover }) then {
			if (_halted) then {
				[_decision,"halt",_cover,_epoch] call bcombat_fnc_voluntary_shelter;
			} else {
				_decision set ["ownEpoch", _epoch];
				[_decision,"halt",_cover,bcombat_fnc_halt_own_commit] call bcombat_fnc_voluntary_shelter;
			};
		};
		""
	};

	private _result = "";
	isNil {
		private _pos = _cover select 0;
		private _travel = _unit distance2D _pos;
		private _block = [_unit] call bcombat_fnc_halt_block;
		private _reason = switch (true) do {
			case (_block != ""): { _block };
			// Losing locality clears the search delay, even if the soldier returns.
			case ((_unit getVariable ["bcombat_halt_next", -1]) != _deadline): { "search superseded" };
			case (!local _grp || { !([_unit, _order, true] call bcombat_fnc_order_intact) }): { "new order" };
			case (([_grp] call bcombat_fnc_group_halt_state) isNotEqualTo [_halted, _epoch]): { "halt ended" };
			case (!_halted && { !([_unit] call bcombat_fnc_halt_own_ready) }): { "soldier moved" };
			case (!alive _threat || { !([_unit, _threat] call bcombat_fnc_is_enemy) }
				|| { _memory && { (([_unit, _threat] call bcombat_fnc_halt_memory_point) param [0, []]) isNotEqualTo _threatASL } }
				|| { !_combat && { time - _now + _age >= bcombat_halt_threat_fresh } }
				|| { _combat && { !([_unit] call bcombat_fnc_halt_combat_allowed) || { [_unit, _threat] call bcombat_fnc_is_target_ignored } } }
				|| { time != _now && { (if (_squad) then { [_unit] call bcombat_fnc_halt_enemy } else { _unit findNearestEnemy _unit }) != _threat } }): { "threat changed" };
			case (!_stay && { _travel > bcombat_halt_max_travel || { _travel < bcombat_halt_min_travel } }): { "travel" };
			case (!([_unit, _pos] call bcombat_fnc_can_move_to_cover)): { "destination blocked" };
			case (time != _now && {
				private _leash = [_unit, "hold"] call bcombat_fnc_leash_area;
				_leash isEqualTo [] || { !(_pos inArea _leash) } || { !(_unit inArea _leash) }
			}): { "slot changed" };
			default { "" };
		};
		if (_reason != "") exitWith {
			[{ format ["halt no move unit=%1 threat=%2 reason=%3", _unit, _threat, _reason] }, 4] call bcombat_fnc_debug;
		};

		if (_stay) exitWith { _result = [_unit, _cover, _threat, _epoch, _order] call bcombat_fnc_halt_here; };
		// Preserve the player path. A live ATTACK is observational only until its
		// own controls pass, regardless of which enemy the soldier was assigned.
		private _continue = false;
		if !(_order select 4) then {
			private _attack = [_unit] call bcombat_fnc_in_engine_attack;
			if (!_attack || { bcombat_debug_enable && { 4 in bcombat_debug_levels } }) then {
				private _score = (_cover select 3) get "score";
				private _low = _here param [3, -1];
				([_unit, _threat, _raw, _threatASL, _low, _score] call bcombat_fnc_halt_choice) params ["_winner", "_credit", "_read"];
				_continue = !_attack && { _winner == "continue" };
				[{
					format ["halt choice unit=%1 threat=%2 age=%3 group=%4 personal=%5 sightAge=%6 error=%7 ignored=%8 stance=%9 low=%10 read=%11 here=%12 move=%13 winner=%14 attack=%15 action=%16",
						_unit, _threat, _age, _raw select 0, _raw select 1, if (_raw select 2 > 0) then { time - (_raw select 2) } else { -1 },
						_raw select 5, _raw select 7, stance _unit, _low, _read, _credit, _score, _winner, _attack, ["request", "continue"] select _continue]
				}, 4] call bcombat_fnc_debug;
			};
		};
		if (_continue) exitWith {};
		if !([_unit, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_initiative, [_cover, _threat, "halt", _epoch]] call bcombat_fnc_task_set) exitWith {
			[{ format ["halt admission refused unit=%1 threat=%2", _unit, _threat] }, 4] call bcombat_fnc_debug;
		};
		[_unit, _pos, [25, 45] select ((_cover select 2) == 1)] call bcombat_fnc_cover_blacklist_add;
		_result = "move";
	};
	_result
};
