// Compare outcomes over the next firing opportunity. The zero is
// staying put without a lane. A body screen matters especially during
// recovery. A shot here is worth more than a projected line out there.
bcombat_fnc_voluntary_shelter = {
	params ["_s","_kind","_cover","_epoch"];
	_cover params ["_pos","","","_meta"];
	private _unit = _s get "unit";
	private _from = _s get "from";
	private _to = AGLToASL _pos;
	private _point = _s get "point";
	private _metres = _from distance2D _to;
	private _exposed = ([_from,_to,_point,_unit,_s get "target"] call bcombat_fnc_cover_path_term) select 1;
	private _pose = _meta getOrDefault ["engage",""];
	private _screen = if (_meta get "class" == "hard") then {
		[_unit,_to,_point,_s get "target",[_pose,_s get "stance"] select (_pose == "")] call bcombat_fnc_position_screen
	} else { 0 };
	// Travel already pays for time, switching and every exposed
	// metre. Contact adds only the cost of breaking formation.
	private _cost = if (_kind == "contact") then { 0.10 * ([_s get "alert"] call bcombat_fnc_contact_cost) } else { 0 };
	private _age = _s get "seen";
	if (_age < 0) then { _age = 10 max (_s get "age"); };
	private _score = [_age,_metres,_exposed,_pose,true,false,_screen,_s get "level"] call bcombat_fnc_position_value;
	_score = _score - _cost;
	(_s get "options") pushBack [_kind,_score,_cover,_epoch];
};

// The independent pilot keeps its current-stance and moving-slot checks.
// Free long trips require a settled AI Halt with no active waypoint.
// A stale private MOVE, native ATTACK or owned STOP cannot admit one.
bcombat_fnc_voluntary_free = {
	params ["_s"];
	private _u = _s get "unit";
	private _target = _s get "target";
	private _seen = _s get "seen";
	if (_seen < 0 || { _s get "level" > 25 } || { _s get "distance" < bcombat_halt_min_distance }
		|| { !([_u,_target] call bcombat_fnc_position_free) }
		|| { time - (_u getVariable ["bcombat_fire_time",-1e6]) < 2 }
		|| { time - (_u getVariable ["bcombat_last_hit",-1e6]) < 2 }
		|| { time - (_u getVariable ["bcombat_suppression_time",-1e6]) < 2 }
		|| { time < (_u getVariable ["bcombat_position_next",-1]) }
		|| { !([_u,_target,_s get "stamp"] call bcombat_fnc_position_fresh) }
		|| { !([_u,bcombat_task_prio_initiative,"move"] call bcombat_fnc_owner_may_act) }) exitWith {};
	([group _u] call bcombat_fnc_group_halt_state) params ["_halted","_epoch"];
	if (!_halted) exitWith {};
	private _area = [_u] call bcombat_fnc_position_area;
	if !(_u inArea _area) exitWith {};
	private _episode = createHashMapFromArray [["area",_area],["history",[]],["epoch",_epoch]];
	private _stats = [];
	[_u,_target,_s get "point",_seen,_episode,_s get "options",_stats] call bcombat_fnc_position_moves;
	_s set ["probes",_stats];
	_s set ["freeSearch",time + 3 + (1 - (_s get "bold"))];
};

// Recheck at issue. Other soldiers can win a burst in the same sweep
// before any of their scheduled fire tasks has run.
bcombat_fnc_voluntary_burst_allowed = {
	params ["_unit", "_target", "_point", "_age"];
	private _dist = _unit distance2D _point;
	bcombat_allow_initiative && { bcombat_allow_suppressive_fire }
		&& { local group _unit && { !([_unit] call bcombat_fnc_is_player_led) } }
		&& { _unit checkAIFeature "FIREWEAPON" && { _unit checkAIFeature "TARGET" } }
		// A running fire task can own the AUTOTARGET lock itself.
		&& { _unit checkAIFeature "AUTOTARGET" || { "AUTOTARGET" in ((_unit getVariable ["bcombat_task_ai_state", [[]]]) select 0) } }
		&& { _age >= 0 && { _age < bcombat_target_memory_seconds } }
		&& { _dist > (bcombat_suppressive_fire_distance select 0) }
		&& { _dist < (bcombat_suppressive_fire_distance select 1) }
		&& { time - ((group _unit) getVariable ["bcombat_initiative_burst_time", -1e6]) > 4 }
		&& { currentWeapon _unit == primaryWeapon _unit && { _unit ammo currentWeapon _unit > 10 } }
		// Keep the last magazine for direct fire.
		&& { currentMagazine _unit in magazines _unit }
		&& { [_unit, _target] call bcombat_fnc_initiative_burst_allowed_at }
		&& { [_unit, _point, _target] call bcombat_fnc_initiative_burst_line_open }
};

bcombat_fnc_voluntary_commit = {
	params ["_s","_chosen"];
	private _unit = _s get "unit";
	private _target = _s get "target";
	private _options = _s get "options";
	private _fails = _s getOrDefault ["fails",0];
	private _held = _s get "held";
	private _point = _s get "point";
	_chosen params ["_winner","","","_own"];
	if (!([_unit] call bcombat_fnc_is_ai_unit) || { !local group _unit }
		|| { !([_unit,_s get "order",true] call bcombat_fnc_order_intact) }
		|| { [_unit] call bcombat_fnc_has_task }) exitWith { "" };
	// Charge the work, never an action cooldown for an unselected offer.
	{
		_x params ["_key","_clock"];
		if (_key in _s) then { _unit setVariable [_clock,_s get _key]; };
	} forEach [["haltSearch","bcombat_halt_next"],["freeSearch","bcombat_position_next"],["contactSearch","bcombat_contact_next"]];
	// An option can bring the code that carries it out (bcombat_fnc_blind_offer).
	if (!isNil "_own" && { _own isEqualType {} }) exitWith { [_s,_chosen] call _own };
	if (_winner in ["continue","stay","recover","advance"]) exitWith {
		// Remember a completed, fruitless lull only. A blocked held check
		// or a valuable current action is not a failed initiative attempt.
		if (_s getOrDefault ["fruitless",false] && { count _options <= 2 }) then {
			_unit setVariable ["bcombat_initiative",[time,_fails + 1,""]];
		};
		""
	};
	if (_winner == "resume") exitWith {
		[_unit,(_s get "release") == ""] call bcombat_fnc_task_rejoin;
		["resume",""] select ([_unit,"move"] call bcombat_fnc_owner_holds)
	};
	if (_winner == "chase") exitWith {
		[_unit,_target] call bcombat_fnc_try_chase_target;
		["","chase"] select ((_unit getVariable ["bcombat_debug_last_move",[]]) isEqualTo ["chase",time])
	};
	if (_winner in ["position","halt","contact"]) exitWith {
		private _cover = _chosen select 2;
		private _pos = _cover select 0;
		private _epoch = _chosen param [3,-1];
		private _trigger = _winner;
		if (_winner == "position") then {
			if (_held) then { _epoch = [_unit] call bcombat_fnc_cover_halt_epoch; } else {
				_epoch = (_cover select 3) get "epoch";
				_trigger = "halt";
			};
		};
		if (_trigger == "halt" && { ([_unit] call bcombat_fnc_halt_block) != ""
			|| { ([group _unit] call bcombat_fnc_group_halt_state) isNotEqualTo [true,_epoch] } }) exitWith { "" };
		if (_trigger == "contact" && { !([_unit,_target,_pos,true] call bcombat_fnc_contact_valid)
			|| { !([_unit,_target,_pos] call bcombat_fnc_contact_bounds) } }) exitWith { "" };
		if !([_unit,_pos] call bcombat_fnc_can_move_to_cover) exitWith { "" };
		if !([_unit,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_initiative,[_cover,_target,_trigger,_epoch]] call bcombat_fnc_task_set) exitWith { "" };
		[_unit,_pos,if (_held) then {6} else { [25,45] select (_cover select 2 == 1) },_held] call bcombat_fnc_cover_blacklist_add;
		_winner
	};
	if (_winner in ["fire","suppress"]) exitWith {
		if !([_unit,"bcombat_fnc_task_fire",bcombat_task_prio_initiative,[_target,1,[],_winner == "suppress"]] call bcombat_fnc_task_set) exitWith { "" };
		_unit setVariable ["bcombat_initiative",[time,_fails + 1,_winner]];
		_winner
	};
	if (_winner == "shift") exitWith {
		(_chosen select 2) params ["_pos","_pose"];
		if !([_unit,"bcombat_fnc_task_peek",bcombat_task_prio_initiative,[_pos,_target,_pose,_point]] call bcombat_fnc_task_set) exitWith { "" };
		[_unit,_pos,12] call bcombat_fnc_cover_blacklist_add;
		_unit setVariable ["bcombat_initiative",[time,_fails + 1,"shift"]];
		"shift"
	};
	if (_winner == "handback") exitWith {
		if !([_unit,false] call bcombat_fnc_initiative_can_handback) exitWith { "" };
		_unit doTarget _target;
		_unit setVariable ["bcombat_initiative",[time,_fails + 1,"handback"]];
		"handback"
	};
	[_unit,_target,_point,_s get "stance",_fails,_s get "trigger",_winner,_s getOrDefault ["edge",[]]] call bcombat_fnc_opening_commit
};

// Synchronous so a launch or order cannot slip between two rival
// proposals. Expensive trips have a separate per-frame admission budget.
bcombat_fnc_initiative_try = {
	if (canSuspend) exitWith { [bcombat_fnc_initiative_try,_this] call CBA_fnc_directCall };
	params ["_unit","_enemy",["_holdingCover",false],["_struck",false],["_sweep",false],["_release",""]];
	if ((!bcombat_allow_initiative && { !_sweep }) || { !([_unit] call bcombat_fnc_is_ai_unit) }
		|| { behaviour _unit != "COMBAT" }
		|| { [_unit] call bcombat_fnc_has_task } || { !local group _unit }) exitWith { "" };
	// A player's holder may take a look or a corner. Never open the rest of initiative to his squad.
	if ([_unit] call bcombat_fnc_is_player_led) exitWith {
		if (!_holdingCover || { !_sweep } || { _struck } || { _release != "" } || { !([_unit] call bcombat_fnc_player_hold_free) }
			|| { !(call bcombat_fnc_blind_allowed) } || { !([_unit] call bcombat_fnc_is_in_detail_range) }) exitWith { "" };
		[_unit, [_unit] call bcombat_fnc_blind_situation, ""] call bcombat_fnc_blind_try
	};
	if (_sweep && { !([_unit] call bcombat_fnc_is_in_detail_range) }) exitWith { "" };
	// A holder without a view brings his squad's sightings into the same comparison.
	private _blind = if (_holdingCover && { call bcombat_fnc_blind_allowed } && { !_struck }) then { [_unit] call bcombat_fnc_blind_situation } else { createHashMap };
	private _raw = [];
	private _target = [_unit,_enemy,_raw] call bcombat_fnc_initiative_target;
	if (isNull _target || { !([_unit,_target] call bcombat_fnc_is_enemy) } || { captive _target }) exitWith { [_unit,_blind,_release] call bcombat_fnc_blind_try };
	private _knowledge = [_raw,time] call bcombat_fnc_knowledge_from_raw;
	([_unit,_knowledge] call bcombat_fnc_anchor_from_knowledge) params ["_valid","_anchor"];
	if (!_valid) exitWith { [_unit,_blind,_release] call bcombat_fnc_blind_try };
	[_unit,_target,_raw] call bcombat_fnc_position_observe;
	([_unit,_target,_raw,_anchor] call bcombat_fnc_position_evidence) params ["_seen","_point","_stamp","_source"];
	private _from = getPosASL _unit;
	private _distance = _from distance2D _point;
	private _level = _unit getVariable ["bcombat_suppression_level",0];
	private _bold = [_unit] call bcombat_fnc_initiative_disposition;
	private _options = [["continue",0],["recover",_level * (0.4 - 0.2 * _bold)]];
	private _s = createHashMapFromArray [
		["unit",_unit], ["target",_target], ["raw",_raw], ["release",_release], ["source",_source], ["point",_point], ["from",_from], ["distance",_distance],
		["order",[_unit] call bcombat_fnc_order_snapshot], ["held",_holdingCover], ["level",_level], ["bold",_bold],
		["seen",_seen], ["age",_knowledge select 1], ["stamp",_stamp], ["options",_options],
		["stance",[_unit] call bcombat_fnc_stance_get], ["alert",[_unit] call bcombat_fnc_alertness], ["trigger",["initiative","struck"] select _struck]
	];
	if (_release != "") then { _options pushBack ["resume",4]; };
	private _view = ([_unit,"VIEW",_target] checkVisibility [eyePos _unit,_point]) > bcombat_visibility_threshold;
	private _working = _view && { ([_unit,_raw,time] call bcombat_fnc_sight_fix) isNotEqualTo [] }
		&& { [_unit,_point,_target] call bcombat_fnc_initiative_burst_line_open };
	_s set ["working",_working];
	if (_view && { !_working } && { _seen >= 0 } && { !_struck }) then {
		(_options select 0) set [1, 6 * (1 - _seen / bcombat_initiative_memory_seconds)];
	};
	if (_working && { !_struck }) then {
		private _hits = [_unit,_target,_point] call bcombat_fnc_torso_screen_hits;
		private _screen = { _x > 0 && { _x <= bcombat_cover_opening_range } } count _hits;
		(_options select 0) set [1,13 + 4 * _screen + ([0,5] select (time - (_unit getVariable ["bcombat_fire_time",-1e6]) < 3))];
	};
	if (_sweep && { !_holdingCover }) then {
		if (currentCommand _unit == "MOVE") then { _options pushBack ["advance", 6 + 4 * _bold]; };
		if (bcombat_allow_halt_cover && { currentCommand _unit != "MOVE" || { [_unit] call bcombat_fnc_in_formation } }) then { [_unit,_target,false,_s] call bcombat_fnc_halt_try; };
		if (bcombat_allow_contact_cover) then { [_unit,_target,_s] call bcombat_fnc_contact_try; };
		if (bcombat_allow_pursuit && { _target == _enemy }) then {
			private _sight = _unit getVariable ["bcombat_last_sight",[]];
			private _pos = [_unit,_target,_sight,time] call bcombat_fnc_chase_point;
			// A different action can reach the remembered point first.
			if (_pos isNotEqualTo [] && { _unit distance2D _pos <= 2 }) then { _sight set [5,true]; };
			if (!_working && { _pos isNotEqualTo [] } && { !(_sight select 5) }
				&& { [_unit,_target] call bcombat_fnc_chase_allowed }
				&& { [_unit,_pos] call bcombat_fnc_can_chase_pos }
				&& { !([_unit,_target] call bcombat_fnc_is_visible) }) then {
				private _cost = 0.04 * ((_unit distance2D _pos) min 120);
				_options pushBack ["chase",10 + _bold - 0.45 * (time - (_sight select 2)) - _cost];
			};
		};
	};
	if (bcombat_allow_initiative && { _distance >= 8 } && { _distance <= ([_unit] call bcombat_fnc_weapon_max_range) }) then {
		[_s,_struck,_sweep] call bcombat_fnc_initiative_offer;
	};
	if ("episode" in _s) then {
		[_unit,_target,_point,_seen,_level,_bold,_options,_s get "episode"] call bcombat_fnc_position_compare;
	};
	if (count _blind > 0) then { [_s,_blind] call bcombat_fnc_blind_offer; };
	private _choice = [_options] call bcombat_fnc_utility_best;
	private _actual = [_s,_choice] call bcombat_fnc_voluntary_commit;
	if (bcombat_action_record > 1 && { _holdingCover }) then {
		[_unit,_target,_release,_seen,_source,_options,_choice select 0,_actual,_blind] call bcombat_fnc_blind_trace_try;
	};
	[{ format ["position unit=%1 source=%2 age=%3 offers=%4 winner=%5 actual=%6",_unit,_source,_seen,
		_options apply { _x select [0,2] },_choice select 0,_actual] },30] call bcombat_fnc_debug;
	_actual
};
