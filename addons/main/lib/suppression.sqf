// ----------------------------------------
// bCombat Library: suppression.sqf
// ----------------------------------------
// Incoming-bullet reactions, pure-SQF suppression PFH/recovery/stance helpers, and skill modulation.

bcombat_suppression_units = [];
bcombat_suppression_pfh = -1;
bcombat_lof_units = [];
bcombat_lof_pfh = -1;
bcombat_suppress_burst_units = [];
bcombat_suppress_burst_pfh = -1;
// Seconds an evasive "stay" posture (for example prone behind a low barrier) outlasts the last
// confirming close pass, before normal suppression posture (such as a crouch to fire over it) resumes.
bcombat_evasive_duck_hold = 3;
// The engine applies each setSkill twice: at once, and again two frames later. After writes in neighbouring frames the
// older value therefore shows again for a frame. On a client the second one comes back through the server, rounded to a
// step of 1/254 and later still: 0.38 s at the most with the server at 2 frames a second. bCombat remembers its writes
// for this many seconds, at most this many of them, and accepts half a step of rounding on a client. The server gives
// back the exact value.
bcombat_skill_echo_seconds = 2;
bcombat_skill_echo_max = 32;
bcombat_skill_echo_rounding = 0.0021;

bcombat_fnc_calc_bullet_penalty = {
	params [
		["_unit", objNull, [objNull]],
		["_shooter", objNull, [objNull]],
		["_cover", false, [false, ""]],
		["_dist", 0, [0]],
		["_ang", 0, [0]],
		["_hdiff", 0, [0]],
		["_proximity", -1, [0]], ["_evidence", false]
	];

	private _coverTier = if (_cover isEqualType "") then {
		_cover
	} else {
		["hard", "exposed"] select _cover
	};

	private _coverFactor = switch (_coverTier) do {
		case "hard": { 0.55 };
		case "soft": { 0.85 };
		default { 1.0 };
	};

	private _proxFactor = if (_proximity >= 0) then {
		0.25 + (3.45 / (1 + (0.85 * (_proximity min 12))))
	} else {
		1.0
	};

	private _penalty = (bcombat_penalty_bullet * _proxFactor) + ((_ang / 180) * bcombat_penalty_flanking);

	if ([_unit, _shooter, _evidence] call bcombat_fnc_knprec > 10) then {
		_penalty = _penalty + bcombat_penalty_enemy_unknown;
	};

	if (bcombat_allow_lowerground_penalty && { _dist > 0 }) then {
		_penalty = _penalty * (1 + (((_hdiff / _dist) min 1) max -0.5));
	};

	_penalty = _penalty * _coverFactor;

	(round (_penalty * (1 - (_unit getVariable ["bcombat_skill", skill _unit]))) min 100) max 1
};

bcombat_fnc_react_safe_ambush = {
	params [["_unit", objNull, [objNull]], ["_shooter", objNull, [objNull]], ["_deferReaction", false]];

	private _grp = group _unit;
	private _leader = leader _grp;
	if !(behaviour _leader in ["SAFE", "CARELESS"]) exitWith {};

	private _isCareless = behaviour _leader == "CARELESS";

	if ([_grp] call bcombat_fnc_group_can_escalate) then {
		[_grp, "COMBAT"] call bcombat_fnc_combat_order_note;
		_grp setBehaviour "COMBAT";
	};

	if (!_isCareless) then {
		// A mission can keep the group SAFE throughout a burst.
		private _until = _grp getVariable ["bcombat_ambush_until", 0];
		_grp setVariable ["bcombat_ambush_until", time + 30];
		if (time < _until) exitWith {};
		// Only the soldier under fire is suppressed. Squadmates are surprised, not shot at: they get alertness and
		// the same stance window, and keep their accuracy.
		{
			if (local _x) then {
				private _mid = time + 15 + random 15;
				private _max = time + 30 + random 30;
				switch (true) do {
					case (_x == _unit && { _deferReaction }): {
						[_x, bcombat_penalty_safe_mode, time, _mid, _max] call bcombat_fnc_suppression_accumulate;
					};
					case (_x == _unit): {
						[_x, 15, bcombat_penalty_safe_mode, time, _mid, _max, _shooter] call bcombat_fnc_fsm_trigger;
					};
					case (bcombat_alert_ambush > 0): {
						([_x, _shooter] call bcombat_fnc_get_threat_anchor) params ["_ok", "_anchorASL", "_error"];
						[_x, bcombat_alert_ambush, "ambush", [[], _anchorASL] select _ok, [-1, _error] select _ok] call bcombat_fnc_alert_raise;
						[_x, 15, 0, time, _mid, _max, _shooter] call bcombat_fnc_fsm_trigger;
					};
				};
			};
		} forEach units _grp;
	};
};

// A refusal and an ordinary empty result both return "". Only the latter
// allows a compatible return-fire response. Record early exits separately.
bcombat_fnc_cover_exit = {
	params ["_unit", "_trigger", "_reason", "_outcome", "_follow", "_allow"];
	_follow set [0, _allow];
	if (bcombat_action_record > 0) then { [_unit, _trigger, "not looked", _reason] call bcombat_fnc_action_count; };
	if (bcombat_debug_enable && { local _unit }) then {
		_unit setVariable ["bcombat_cover_decision", [time,_outcome,[],createHashMap,[],[_trigger,[],[],_reason,[0,0],_outcome]]];
		[{ format ["cover decision unit=%1 %2 %3 -> %4",_unit,_trigger,_reason,_outcome] },30] call bcombat_fnc_debug;
	};
	_outcome
};

// Native events compare short, hard-cover options. Explicit cover requests use the configured search radii.
// _trigger names the request in the decision log; it defaults to "incoming fire" or "request". _proximity is the
// pass distance of the incoming round (-1 unknown), which picks the move's intent.
bcombat_fnc_evasive_cover = {
	if (canSuspend) exitWith { [bcombat_fnc_evasive_cover, _this] call CBA_fnc_directCall };
	params ["_unit", "_shooter", ["_incoming", true], ["_requireBearing", false], ["_evidence", []], ["_trigger", ""], ["_proximity", -1], ["_oldPos", []], ["_follow", []]];

	if (_trigger == "") then { _trigger = ["request", "incoming fire"] select _incoming; };
	private _exit = {
		params ["_reason", ["_outcome",""], ["_allow",false]];
		[_unit,_trigger,_reason,_outcome,_follow,_allow] call bcombat_fnc_cover_exit
	};
	if (!([_unit] call bcombat_fnc_is_ai_unit) || { [_unit] call bcombat_fnc_is_command_busy }
		|| { [_unit] call bcombat_fnc_grenade_evading }) exitWith { ["unavailable"] call _exit };
	private _coverOn = bcombat_allow_cover && { _unit checkAIFeature "COVER" };
	// Older benchmark callers pass -1 here. Only a real opener supplies evidence.
	private _smoke = _incoming && { _trigger == "incoming fire" } && { bcombat_allow_smoke_grenades }
		&& { _evidence isEqualType [] && { _evidence isNotEqualTo [] } };
	if (!_coverOn && { !_smoke }) exitWith { ["cover off","",true] call _exit };
	if (_coverOn) then { _unit setVariable ["bcombat_cover_retry", nil]; };
	private _running = ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover";
	private _contactLeg = _running && { ([_unit, "trigger", ""] call bcombat_fnc_cover_field) == "contact" };
	if (_running && { !_contactLeg || { !_coverOn } }) exitWith { ["running",["","move"] select _incoming] call _exit };
	if (_contactLeg && {
		!local group _unit || { !([_unit] call bcombat_fnc_cover_moving) }
		|| { currentCommand _unit == "STOP" } || { [_unit] call bcombat_fnc_in_engine_attack }
		|| { !([_unit, [_unit] call bcombat_fnc_cover_target, false] call bcombat_fnc_owner_move_intact) }
	}) exitWith { ["lost contact order"] call _exit };

	private _s = [_unit, _shooter, _incoming, _trigger, _proximity, bcombat_task_prio_cover, _oldPos] call bcombat_fnc_cover_situation;
	if (!_coverOn) then { _s set ["search","disabled"]; };
	if (_smoke) then { _s set ["evidence", _evidence]; };
	private _baseASL = _s get "base";
	private _destination = _s get "destination";
	(_s get "anchor") params ["_placed", "_point"];
	private _recent = _unit getVariable ["bcombat_evasive_cover", []];
	if (_incoming && { _coverOn }) then { _unit setVariable ["bcombat_evasive_cover", nil]; };
	if (_requireBearing && { !_placed }) exitWith {
		if (_contactLeg) then { [_unit] call bcombat_fnc_task_clear; };
		["no anchor",["", "continue"] select (_s get "explicit")] call _exit
	};
	if (!_incoming && { (_s get "search") != "ready" }) exitWith { ["no search"] call _exit };

	// The one-second decision lifetime never slides. Confirm the winning height
	// with one ray so a lost wall or a changed bearing cannot preserve a stale duck.
	private _key = [_trigger, _s get "order", _s get "mode", _s get "intent", _s get "source", _s get "mission",
		_s get "contact", _s get "stance", _s get "duck", _s get "inMotion", _s get "explicit", _s get "action", _s get "raw"];
	_recent params [["_previous", ""], ["_previousShooter", objNull], ["_previousPos", []], ["_expires", 0], "", ["_previousDest", []], "", ["_oldKey", []], ["_oldPoint", []], ["_height", 0]];
	private _same = _coverOn && { _incoming } && { !_contactLeg } && { _trigger != "hit" } && { time < _expires }
		&& { _shooter == _previousShooter } && { _key isEqualTo _oldKey }
		&& { _destination isEqualTo _previousDest } && { _baseASL distance _previousPos <= 1.25 }
		&& { !_placed || { _oldPoint isNotEqualTo [] && { _point distance _oldPoint < 2 } } };
	if (_same && { _placed } && { _height > 0 } && { _previous in ["stay","continue"] } && {
		private _stay = _previous == "stay";
		private _protected = ([bcombat_cover_hard_low, bcombat_cover_hard_full] select (_height >= 1.45)) + bcombat_cover_stay_bonus;
		private _probe = if (_stay) then { _baseASL } else { AGLToASL _destination };
		(_stay || { _baseASL distance _probe > 1.2 && { _baseASL distance _probe <= 8 } })
			&& { (_s get "explicit") || { (_s get "search") != "ready" } || { _protected >= ([_s] call bcombat_fnc_cover_move_bound) } }
			&& { ([_probe, _height, _point, _unit, _shooter] call bcombat_fnc_close_cover_probe) select 0 }
	}) exitWith {
		if (_previous == "stay") then { _recent set [6, time + bcombat_evasive_duck_hold]; };
		_unit setVariable ["bcombat_evasive_cover", _recent];
		["protected cache",_previous,_previous == "stay"] call _exit
	};

	private _held = if (_coverOn) then { [_s] call bcombat_fnc_cover_held } else { [] };
	// Preserve a mandatory order even when the endpoint is exposed. Only a protected endpoint earns
	// the Continue posture exemption in stance_set.
	if (_incoming && { _s get "explicit" }) exitWith {
		if ((_held findIf { (_x select 0) == "continue" }) >= 0) then {
			_unit setVariable ["bcombat_evasive_cover", ["continue", _shooter, _baseASL, time + 1, "", _destination, 0, _key, _point, 1.45]];
		};
		["explicit","continue"] call _exit
	};

	if (_same && { _previous == "press" } && { (_s get "search") == "throttled" } && { _held isEqualTo [] }) exitWith {
		_unit setVariable ["bcombat_evasive_cover", _recent];
		["press cache","press",true] call _exit
	};
	private _search = _s get "search";
	if (_held isEqualTo [] && { _search != "ready" } && { !_smoke || { _search == "throttled" } || { _contactLeg } }) exitWith {
		if (_contactLeg) then { [_unit] call bcombat_fnc_task_clear; };
		[_search,"",true] call _exit
	};
	private _handle = (_unit getVariable ["bcombat_task",[]]) param [0,scriptNull];
	_s set ["orders", [_unit] call bcombat_fnc_order_snapshot];
	private _result = [_s, _held] call bcombat_fnc_cover_choose;
	// Probe budgets stand even if the executor yields before the first move.
	if ((_s get "search") == "ready") then { _unit setVariable ["bcombat_move_to_cover_checktime", time]; };
	if ("probe" in (_s getOrDefault ["smoke",[]])) then { _unit setVariable ["bcombat_smoke_grenades_checktime",time]; };
	_result params ["_best", "", "_available"];
	private _valid = {
		[_unit] call bcombat_fnc_is_ai_unit && { [_unit, _s get "orders", true] call bcombat_fnc_order_intact }
			&& { !([_unit] call bcombat_fnc_is_command_busy) } && { !([_unit] call bcombat_fnc_grenade_evading) }
			&& { _coverOn == (bcombat_allow_cover && { _unit checkAIFeature "COVER" }) }
			&& { ((_unit getVariable ["bcombat_task",[]]) param [0,scriptNull]) isEqualTo _handle }
	};
	private _yield = {
		_s set ["admission",_this];
		_follow set [0,false];
		if (bcombat_action_record > 0) then { [_unit, _trigger, "withdrawn", _this] call bcombat_fnc_action_count; };
		[_result,""] call bcombat_fnc_cover_decision_note;
		""
	};
	if !(call _valid) exitWith {
		[{ format ["cover stale order=%1 now=%2 task=%3 now=%4", _s get "orders", [_unit] call bcombat_fnc_order_snapshot,
			_s get "action", [_unit] call bcombat_fnc_task_get_name] },30] call bcombat_fnc_debug;
		"stale" call _yield
	};
	private _reason = "";
	if ((_best select 0) == "smoke") then {
		// _valid checked this order. No yield or commands since the proposal.
		_reason = [_unit,_shooter,_best select 2,true] call bcombat_fnc_smoke_admit;
		if (_reason in ["inventory","cooldown"] && { call _valid }) then {
			_s set ["admission","fallback " + _reason];
			_best = _s get "alternative";
			_reason = "";
		};
	};
	if (_reason != "") exitWith { _reason call _yield };
	_best params ["_choice", "", "_payload", "_posture"];
	private _outcome = _choice;
	if (bcombat_action_record > 0) then { [_unit, _trigger, _result, _best] call bcombat_fnc_action_offer; };
	if (_choice == "cover") then {
		_outcome = [_s, _payload] call bcombat_fnc_cover_dispatch;
		if (_outcome == "") then {
			_s set ["admission","move rejected"];
			if (bcombat_action_record > 0) then { [_unit, [_s, _payload] call bcombat_fnc_cover_dispatch_reason] call bcombat_fnc_action_refuse; };
			if (_contactLeg && { call _valid } && { ([_unit,"trigger",""] call bcombat_fnc_cover_field) == "contact" }
				&& { ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover" }) then {
				[_unit] call bcombat_fnc_task_clear;
			};
		};
	};
	if !(_choice in ["smoke","cover"]) then {
		if (_contactLeg) then {
			switch (_choice) do {
				case "continue": { [_unit, _trigger, _shooter, _point] call bcombat_fnc_task_adopt_cover; };
				case "stay": { [_unit, _trigger, _shooter] call bcombat_fnc_task_hold_here; };
				default { if (_incoming) then { [_unit] call bcombat_fnc_task_clear; }; };
			};
		};
		if (_choice == "stay") then {
			_unit setVariable ["bcombat_cover_meta", [_baseASL, _payload select 1, "hard", (_payload select 3) get "height", _point, time]];
			// Stay can win even when no run was allowed. A dominated search was allowed and needed no probes.
			if (bcombat_dev_body && { !_contactLeg } && { (_s get "search") in ["ready", "dominated"] }
				&& { [_unit, _s get "priority", "move"] call bcombat_fnc_owner_may_act }) then {
				private _heldHere = [_s, _payload, true] call bcombat_fnc_cover_dispatch;
				_s set ["admission", ["stay without hold", "holding here"] select (_heldHere == "stay")];
			};
		};
		if (_choice == "press") then {
			// Only declining a feasible move earns commitment.
			if (_available isEqualTo []) then { _outcome = ""; } else { _unit setVariable ["bcombat_cover_press_at", time]; };
		};
		if (_incoming && { _coverOn }) then {
			private _until = [0, time + bcombat_evasive_duck_hold] select (_choice == "stay");
			private _confirmed = if (_choice == "press") then { 0 } else { (_payload select 3) get "probeHeight" };
			_unit setVariable ["bcombat_evasive_cover", [_outcome, _shooter, _baseASL, time + 1, _posture, _destination, _until, _key, _point, _confirmed]];
		};
	};
	// Press with no destination still allows fire and means "carry on" to
	// diagnostics, despite the legacy empty return at the caller boundary.
	if (bcombat_debug_enable) then {
		_s set ["applied", [_outcome,"press"] select (_choice == "press")];
		if !("admission" in _s) then {
			_s set ["admission", ["retained","queued"] select (_choice in ["cover","smoke"])];
		};
	};
	_follow set [0, _choice in ["stay","press"]];
	[_result, _outcome] call bcombat_fnc_cover_decision_note;
	_outcome
};

// Revalidate the actual destination before making any commitment. Admission failure has no fallback move.
bcombat_fnc_cover_dispatch = {
	params ["_s", "_cover", ["_here", false]];
	private _unit = _s get "unit";
	private _priority = _s get "priority";
	private _shooter = _s get "enemy";
	private _trigger = _s get "trigger";
	private _position = _cover select 0;
	private _asl = AGLToASL _position;
	// Out of his corner he has his cover a step away (lib/corner.sqf).
	if ((_s get "incoming") && { ([_unit] + (_s get "anchor")) call bcombat_fnc_corner_duck }) exitWith { "" };
	if !([_unit, _position] call bcombat_fnc_can_move_to_cover
		&& { [_unit, _priority] call bcombat_fnc_owner_may_act }
		&& { !([group _unit, _asl] call bcombat_fnc_cover_is_reserved) }
		&& { !([_asl, _unit] call bcombat_fnc_cover_is_occupied) }) exitWith { "" };
	// Reserve now. Only a launched move publishes this original deadline.
	private _args = [_cover, _shooter, _trigger, -1, time + 10];
	private _stayOrder = if (_here) then { _s get "orders" } else { [] };
	if !([_unit, "bcombat_fnc_task_move_to_cover", _priority, _args, _stayOrder] call bcombat_fnc_task_set) exitWith { "" };

	private _ttl = [25, 45] select ((_cover select 2) == 1);
	[_unit, _cover select 0, _ttl] call bcombat_fnc_cover_blacklist_add;
	if (_here) exitWith { "stay" };
	"bcombat_stats_move_cover" call bcombat_fnc_increment_player_stat;
	"move"
};

// Why cover_dispatch just said no, for the action record. Asked only after a refusal and only while recording, with
// the same checks in the same order. cover_dispatch stays the only gate.
bcombat_fnc_cover_dispatch_reason = {
	params ["_s", "_cover"];
	private _unit = _s get "unit";
	private _position = _cover select 0;
	private _asl = AGLToASL _position;
	switch (true) do {
		case (!([_unit, _position] call bcombat_fnc_can_move_to_cover)): {
			private _why = [_unit, _position] call bcombat_fnc_describe_cover_block;
			[_why, "cannot move to cover"] select (_why == "")
		};
		case (!([_unit, _s get "priority"] call bcombat_fnc_owner_may_act)): { "may not act" };
		case ([group _unit, _asl] call bcombat_fnc_cover_is_reserved): { "place reserved" };
		case ([_asl, _unit] call bcombat_fnc_cover_is_occupied): { "place occupied" };
		case (([_unit] call bcombat_fnc_corner_state) == "back"): { "back to his corner" };
		default { "task refused" };
	}
};

// Backward-compatible explicit request. True only if a new cover move was queued.
bcombat_fnc_react_cover = {
	params [["_unit", objNull, [objNull]], ["_shooter", objNull, [objNull]]];

	([_unit, _shooter, false] call bcombat_fnc_evasive_cover) == "move"
};

bcombat_fnc_react_return_fire = {
	params [
		["_unit", objNull, [objNull]],
		["_shooter", objNull, [objNull]],
		["_visible", false, [false]],
		["_dist", 0, [0]],
		["_speed", 0, [0]],
		["_ang", 0, [0]],
		["_isSilenced", false, [false]]
	];

	if !(
		bcombat_allow_fire_back
		&& { !_isSilenced }
		&& { random 1 <= (_unit skill "general") }
		&& { !(fleeing _unit) }
		&& { !(captive _unit) }
		&& { canFire _unit }
		&& { _unit ammo (currentWeapon _unit) > 0 }
		&& { [_unit] call bcombat_fnc_may_open_fire }
		&& { _dist < ([_unit] call bcombat_fnc_weapon_max_range) }
		&& { time - (_unit getVariable ["bcombat_return_fire_checktime", 0]) > 1 }
		&& { !([_unit] call bcombat_fnc_is_command_busy) }
	) exitWith {};

	"bcombat_stats_incoming_bullets3" call bcombat_fnc_increment_player_stat;

	private _level = _unit getVariable ["bcombat_suppression_level", 0];

	if (
		_visible
		&& { _speed < 3.5 || { _dist < 50 } }
		&& { [_unit, _shooter] call bcombat_fnc_knprec < 2 }
		&& { isHidden _unit || { _level <= 35 } || { [currentWeapon _unit] call bcombat_fnc_is_mgun } }
		&& { _ang < 104 || { _speed == 0 } }
		&& { random 100 > _level }
	) then {
		_unit setVariable ["bcombat_return_fire_checktime", time];
		if !([_unit, _shooter, false] call bcombat_fnc_lof_can_dispatch) exitWith {
			"bcombat_stats_lof_blocked" call bcombat_fnc_increment_player_stat;
			[{ format ["lof return-fire-blocked unit=%1 enemy=%2 dist=%3", _unit, _shooter, _dist] }, 8] call bcombat_fnc_debug;
		};

		"bcombat_stats_return_fire" call bcombat_fnc_increment_player_stat;
		[_unit, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, [_shooter, 2]] call bcombat_fnc_task_set;

		if (bcombat_debug_enable && { 8 in bcombat_debug_levels }) then {
			private _msg = format ["bcombat_fnc_bullet_incoming() - RETURN FIRE: unit=%1, enemy=%2, distance=%3, angle=%4", _unit, _shooter, _dist, _ang];
			[_msg, 8] call bcombat_fnc_debug;
		};
	} else {
		if (
			bcombat_allow_suppressive_fire
			// Not alongside a reactive task or a burst still running; an initiative task is ended below.
			&& { [_unit, bcombat_owner_prio_reaction, "fire"] call bcombat_fnc_owner_may_act }
			// Hidden behind a corner his fire is held (lib/corner.sqf) and the burst would go into the wall. A throw stays open to him,
			// so this is no matter of the "fire" resource.
			&& { !([_unit] call bcombat_fnc_corner_down) }
			// An initiative fire task on this shooter already lays the same burst (task_fire_engage, mode 1).
			&& { !([_unit, _shooter] call bcombat_fnc_task_fires_at) }
			&& { _ang < 75 || { _speed == 0 } }
			&& { [_unit, _shooter] call bcombat_fnc_knprec < 10 }
			&& { _level <= 50 }
			&& { _dist > (bcombat_suppressive_fire_distance select 0) }
			&& { _dist < (bcombat_suppressive_fire_distance select 1) }
		) then {
			private _duration = if ([currentWeapon _unit] call bcombat_fnc_is_mgun) then {
				bcombat_suppressive_fire_duration select 1
			} else {
				bcombat_suppressive_fire_duration select 0
			};
			// Standalone suppression issues its own commands, so an initiative action steps aside first.
			[_unit] call bcombat_fnc_task_yield_initiative;
			if ([_unit, _shooter, _duration] call bcombat_fnc_suppress) then {
				"bcombat_stats_suppress" call bcombat_fnc_increment_player_stat;
			};
			_unit setVariable ["bcombat_return_fire_checktime", time];
		};
	};
};

bcombat_fnc_react_watch_six = {
	params [
		["_unit", objNull, [objNull]],
		["_shooter", objNull, [objNull]],
		["_isSilenced", false, [false]]
	];

	if (
		!bcombat_allow_fire_back_group
		|| { _isSilenced }
		|| { [_unit, _shooter] call bcombat_fnc_knprec >= 2 }
	) exitWith {};

	{
		if (
			local _x
			&& { !isPlayer _x }
			&& { _x != _unit }
			&& { _x != _shooter }
			&& { time - (_x getVariable ["bcombat_return_fire_checktime", 0]) > 1 }
			&& { !([_x] call bcombat_fnc_is_command_busy) }
			&& { !(captive _x) }
			&& { !(fleeing _x) }
			&& { canFire _x }
			&& { [_x] call bcombat_fnc_may_open_fire }
			&& { random 1 <= (_x skill "general") || { isPlayer (leader _x) } }
			&& { [_x] call bcombat_fnc_is_active }
			&& { _unit distance _x < bcombat_fire_back_group_max_friend_distance }
			&& { _x distance _shooter < bcombat_fire_back_group_max_enemy_distance }
			&& { _x distance _shooter < ([_x] call bcombat_fnc_weapon_max_range) }
			&& { (_x getVariable ["bcombat_suppression_level", 0]) <= 50 }
			&& { time - (_x getVariable ["bcombat_suppression_time", 1]) > bcombat_incoming_bullet_timeout }
			&& { !([_x] call bcombat_fnc_has_reactive_task) }
			&& { random 100 > (_x getVariable ["bcombat_suppression_level", 0]) }
			&& { _x ammo (currentWeapon _x) > 0 }
		) then {
			private _helperSpeed = vectorMagnitude (velocity _x);

			if (
				_helperSpeed < 3.5
				&& { [_x, _shooter] call bcombat_fnc_relativeDirTo < 60 || { _helperSpeed < 1 } }
				&& { [_x, _shooter] call bcombat_fnc_is_visible }
				&& { [_x, _shooter, false] call bcombat_fnc_lof_can_dispatch }
			) then {
				"bcombat_stats_watch_six" call bcombat_fnc_increment_player_stat;
				[_x, "bcombat_fnc_task_fire", bcombat_task_prio_watch_six, [_shooter, 1]] call bcombat_fnc_task_set;
				_x setVariable ["bcombat_return_fire_checktime", time];

				if (bcombat_debug_enable && { 8 in bcombat_debug_levels }) then {
					private _msg = format [
						"bcombat_fnc_bullet_incoming() - HELP: helper unit=%1, suppressed unit=%2, enemy=%3, distance=%4, angle=%5",
						_x,
						_unit,
						_shooter,
						_x distance _shooter,
						[_x, _shooter] call bcombat_fnc_relativeDirTo
					];
					[_msg, 8] call bcombat_fnc_debug;
				};
			};
		};
	} forEach units (group _unit);
};

// One close pass, from the Suppressed EH (the only bullet sensor). _proximity is the measured pass
// distance; a call without one is ignored. The first pass after bcombat_incoming_bullet_timeout opens a window:
// it accumulates suppression and runs the window's single reaction at once. A closer pass inside the same window
// (another round of the burst, or another shooter) only raises the penalty to the closer pass's.
bcombat_fnc_bullet_incoming = {
	if (canSuspend) exitWith { [bcombat_fnc_bullet_incoming, _this] call CBA_fnc_directCall };
	params [
		["_unit", objNull, [objNull]],
		["_shooter", objNull, [objNull]],
		["_dangerPos", [0, 0, 0], [[]]],
		["_proximity", -1, [0]],
		["_projectile", objNull, [objNull]]
	];

	if !(
		_proximity >= 0
		&& { [_unit] call bcombat_fnc_is_ai_unit }
		&& { [_unit] call bcombat_fnc_is_in_detail_range }
		&& { _unit != _shooter }
		&& { [_unit, _shooter] call bcombat_fnc_is_enemy }
	) exitWith {};

	"bcombat_stats_incoming_bullets1" call bcombat_fnc_increment_player_stat;

	private _dist = _unit distance _shooter;
	// Each round refreshes where the fire came from, before the window below reacts to it.
	if (!isNull _projectile) then { [_unit, _shooter, _projectile, _dist] call bcombat_fnc_fire_bearing_record; };
	private _penalty = 0;
	private _lastSupTime = _unit getVariable ["bcombat_suppression_time", -999];
	private _now = time;

	if (_now - _lastSupTime > bcombat_incoming_bullet_timeout) then {
		"bcombat_stats_incoming_bullets2" call bcombat_fnc_increment_player_stat;
		_unit setVariable ["bcombat_suppression_time", _now];
		_unit setVariable ["bcombat_suppression_threat", [_shooter, _now]];

		// Unified three-tier cover classification ("hard" FIRE-occluded, "soft" smoke/foliage, "exposed").
		([_unit, _shooter] call bcombat_fnc_classify_cover) params ["_coverTier", "_visible"];
		private _evidence = if (bcombat_allow_smoke_grenades && { _visible }) then { [] } else { false };
		private _speed = vectorMagnitude (velocity _unit);
		private _ang = [_unit, _shooter] call bcombat_fnc_relativeDirTo;
		private _hdiff = ((getPosASL _shooter) select 2) - ((getPosASL _unit) select 2);
		private _isSilenced = [_shooter, currentWeapon _shooter] call bcombat_fnc_weapon_is_silenced;

		_penalty = [_unit, _shooter, _coverTier, _dist, _ang, _hdiff, _proximity, _evidence] call bcombat_fnc_calc_bullet_penalty;

		private _levelBefore = _unit getVariable ["bcombat_suppression_level", 0];
		private _distant = _dist > bcombat_danger_distance && { _levelBefore < 10 };
		private _min = _now + (if (_distant) then { [5, 0] select (_speed > 3.5) } else { 5 + random 5 });
		private _mid = _now + 10 + (if (_distant) then { random 10 } else { random 5 });
		private _max = _now + 15 + random 15;
		private _suppressed = [_unit, _penalty, _min, _mid, _max] call bcombat_fnc_suppression_accumulate;
		// [time, shooter, proximity, levelBefore, levelAfterAccum, penalty, coverTier, ang, hdiff, suppressed]
		_unit setVariable [
			"bcombat_bullet_last_window",
			[_now, _shooter, _proximity, _levelBefore, _unit getVariable ["bcombat_suppression_level", 0], _penalty, _coverTier, _ang, _hdiff, _suppressed]
		];
		[_unit, _shooter, true] call bcombat_fnc_react_safe_ambush;
		if (_penalty > 5) then { [_unit, _shooter] call bcombat_fnc_danger; };

		[_unit, _shooter, _proximity, _dist, _ang, _suppressed, _visible, _speed, _isSilenced, _evidence] call bcombat_fnc_bullet_react;
	} else {
		private _win = _unit getVariable ["bcombat_bullet_last_window", []];
		if (count _win >= 10 && { (_win select 0) == _lastSupTime }) then {
			_win params [
				"", "_winShooter", "_winProx", "_levelBefore", "_levelAfterAccum", "_prevPenalty",
				"_coverTier", "_ang", "_hdiff", "_winSuppressed"
			];
			if (_winSuppressed && { _proximity < _winProx }) then {
				// The closer pass may come from another shooter: then cover, bearing and height are its own.
				if (_shooter != _winShooter) then {
					_coverTier = ([_unit, _shooter] call bcombat_fnc_classify_cover) select 0;
					_ang = [_unit, _shooter] call bcombat_fnc_relativeDirTo;
					_hdiff = ((getPosASL _shooter) select 2) - ((getPosASL _unit) select 2);
				};
				_penalty = [_unit, _shooter, _coverTier, _dist, _ang, _hdiff, _proximity] call bcombat_fnc_calc_bullet_penalty;
				if (_penalty > _prevPenalty) then {
					private _desiredAccum = ((ceil (_levelBefore + ((100 - _levelBefore) * _penalty / 100))) max 0) min 100;
					private _curLevel = _unit getVariable ["bcombat_suppression_level", 0];
					// Another event (a hit, an ambush) may have raised the level since: add only the difference.
					private _newLevel = if (_curLevel == _levelAfterAccum) then {
						_curLevel max _desiredAccum
					} else {
						(_curLevel + ((_desiredAccum - _levelAfterAccum) max 0)) min 100
					};
					_unit setVariable ["bcombat_suppression_level", _newLevel];
					[_unit, _newLevel] call bcombat_fnc_suppression;
					if (_penalty > 5 && { _prevPenalty <= 5 }) then {
						[_unit, _shooter] call bcombat_fnc_danger;
					};
					_win set [2, _proximity];
					_win set [4, _desiredAccum];
					_win set [5, _penalty];
				};
			};
		};
	};

	if (bcombat_debug_enable && { 9 in bcombat_debug_levels }) then {
		private _msg = format [
			"bcombat_fnc_bullet_incoming() - Unit=%1, shooter=%2, proximity=%3, distance=%4, penalty=%5, skill=%6",
			_unit,
			_shooter,
			_proximity,
			_dist,
			_penalty,
			_unit getVariable "bcombat_skill"
		];
		[_msg, 9] call bcombat_fnc_debug;
	};
};

// Compare the immediate responses once, then allow compatible follow-ups when the
// window opens.
bcombat_fnc_bullet_react = {
	params [
		["_unit", objNull, [objNull]],
		["_shooter", objNull, [objNull]],
		["_proximity", -1, [0]],
		["_dist", 0, [0]],
		["_ang", 0, [0]],
		["_suppressed", false, [false]],
		["_visible", false, [false]],
		["_speed", 0, [0]],
		["_isSilenced", false, [false]], ["_evidence", []]
	];

	if (isNull _unit || { isNull _shooter } || { !([_unit] call bcombat_fnc_is_ai_unit) }) exitWith {};

	if (alive _shooter) then {
		private _follow = [];
		[_unit, _shooter, true, false, _evidence, "", _proximity, [], _follow] call bcombat_fnc_evasive_cover;
		if (_follow param [0,false]) then {
			[_unit, _shooter, _visible, _dist, _speed, _ang, _isSilenced] call bcombat_fnc_react_return_fire;
		};
	};

	if (_suppressed) then { [_unit, 1, _shooter] call bcombat_fnc_suppression_react; };
	[_unit, _shooter, _isSilenced] call bcombat_fnc_react_watch_six;
};
bcombat_fnc_suppression_is_active = {
	params [["_unit", objNull, [objNull]]];

	!isNull _unit && { _unit getVariable ["bcombat_suppression_active", false] }
};

// Shared exit guard for pure-SQF suppression tracking.
bcombat_fnc_suppression_can_run = {
	params [["_unit", objNull, [objNull]]];

	!isNull _unit
		&& { alive _unit }
		&& { !isNil "bcombat_init_done" }
		&& { _unit checkAIFeature "SUPPRESSION" }
		&& { [_unit] call bcombat_fnc_is_ai_unit }
};

// Synchronous suppression step handler (invoked on trigger and on 1 Hz recovery ticks).
// Computes head visibility lazily ONLY on bullet/hit events (1, 11) so recovery ticks run zero raycasts.
bcombat_fnc_suppression_step = {
	params [
		["_unit", objNull, [objNull]],
		["_event", 0, [0]],
		["_enemy", objNull, [objNull]]
	];

	private _level = _unit getVariable ["bcombat_suppression_level", 0];
	private _timeoutMin = _unit getVariable ["bcombat_suppression_timeout_min", 0];
	private _timeoutMid = _unit getVariable ["bcombat_suppression_timeout_mid", 0];
	private _timeoutMax = _unit getVariable ["bcombat_suppression_timeout_max", 0];
	private _timeoutStanceAnim = _unit getVariable ["bcombat_suppression_stance_anim", -3];
	private _timeoutStanceWait = _unit getVariable ["bcombat_suppression_stance_wait", 0];
	private _priority = [_event] call bcombat_fnc_suppression_event_priority;
	private _previousPriority = _unit getVariable ["bcombat_suppression_stance_priority", 0];

	private _droppedPeek = false;
	if ((_event == 11 || { _level > 65 }) && { (_unit getVariable ["bcombat_peek_stance", ""]) != "" }) then {
		// The stance below cannot apply while leaned.
		[_unit, "suppressed"] call bcombat_fnc_lean_exit;
		_unit setVariable ["bcombat_peek_stance", nil];
		_droppedPeek = true;
	};

	if (
		[_unit] call bcombat_fnc_is_on_foot
		&& { _droppedPeek || { time >= _timeoutStanceWait } || { _priority >= _previousPriority } }
	) then {
		private _st = [_unit, _timeoutMin, _timeoutMid, _timeoutMax] call bcombat_fnc_stance_set;
		private _evasive = _unit getVariable ["bcombat_evasive_cover", []];
		private _maintainMove = (_evasive param [0, ""]) == "continue"
			&& { time < (_evasive param [3, 0]) };
		if (_droppedPeek && { _st == "" }) then {
			_st = [_unit] call bcombat_fnc_stance_get;
		};
		private _isHighEvent = _event in [1, 11];
		private _movingToCover = [_unit] call bcombat_fnc_cover_moving;
		private _hopping = [_unit] call bcombat_fnc_hop_active;
		private _throwing = ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_throw";

		if (_st != "" && { !_throwing }) then {
			if (_droppedPeek || { _isHighEvent } || { time > _timeoutStanceWait }) then {
				// Both forced animations below are rifle poses. A weaponless unit cannot hold one and stands up.
				if (
					!_movingToCover
					&& { !_hopping }
					&& { _isHighEvent }
					&& { _st == "Down" }
					&& { stance _unit != "PRONE" }
					&& { primaryWeapon _unit != "" } && { currentWeapon _unit == primaryWeapon _unit }
					&& { time - _timeoutStanceAnim > 5 }
					&& { !([_unit] call bcombat_fnc_body_claimed) }
					&& { !isNull _enemy }
					&& { [_unit, _enemy] call bcombat_fnc_is_visible_head }
				) then {
					_timeoutStanceAnim = time;
					_unit playMoveNow "AmovPpneMstpSrasWrflDnon";
				};

				// Re-asserting the same stance every tick mid-hop is wasted work on an animation-driven run.
				if (!([_unit] call bcombat_fnc_hop_active) || { (_unit getVariable ["bcombat_stance", ""]) != _st }) then {
					_unit setUnitPosWeak _st;
				};
				_unit setVariable ["bcombat_stance", _st];
				if (!_movingToCover) then {
					_timeoutStanceWait = time + 3;
					_unit setVariable ["bcombat_suppression_stance_priority", _priority];
				};
			};
		} else {
			if (
				!_movingToCover
				&& { !_hopping }
				&& { !_maintainMove }
				&& { !_throwing }
				&& { bcombat_allow_prone_rolls }
				&& { _isHighEvent }
				&& { !isPlayer _unit }
				&& { [_unit] call bcombat_fnc_can_reposition }
				&& { !([_unit, "move"] call bcombat_fnc_owner_holds) }
				&& { random 1 < bcombat_prone_roll_chance }
				&& { primaryWeapon _unit != "" } && { currentWeapon _unit == primaryWeapon _unit }
				&& { vectorMagnitude (velocity _unit) < 1 }
				&& { time - _timeoutStanceAnim > 3 }
				&& { stance _unit == "PRONE" }
				&& { !isNull _enemy }
				&& { [_unit, _enemy] call bcombat_fnc_is_visible_head }
			) then {
				// Never roll out from behind nearby hard cover or clip sideways into solid obstacles.
				private _rollAnchor = [_unit, _enemy] call bcombat_fnc_get_threat_anchor;
				private _inCover = (_rollAnchor select 0) && { ([_unit, _rollAnchor select 1, _enemy] call bcombat_fnc_unit_in_cover) select 0 };
				if (!_inCover) then {
					private _uASL = getPosASL _unit;
					private _originASL = [_uASL select 0, _uASL select 1, (_uASL select 2) + 0.30];
					private _fwd = vectorDir _unit;
					private _right = [_fwd select 1, -(_fwd select 0), 0];
					private _left = [-(_fwd select 1), _fwd select 0, 0];
					private _rightClear = !([_originASL vectorAdd (_right vectorMultiply 2.2), _originASL, _unit, _enemy] call bcombat_fnc_is_hard_occluded);
					private _leftClear = !([_originASL vectorAdd (_left vectorMultiply 2.2), _originASL, _unit, _enemy] call bcombat_fnc_is_hard_occluded);

					private _rollAnim = "";
					if (_leftClear && { _rightClear }) then {
						_rollAnim = ["amovppnemstpsraswrfldnon_amovppnemevaslowwrfldr", "amovppnemstpsraswrfldnon_amovppnemevaslowwrfldl"] select (random 1 > 0.5);
					} else {
						if (_leftClear) then { _rollAnim = "amovppnemstpsraswrfldnon_amovppnemevaslowwrfldl"; };
						if (_rightClear) then { _rollAnim = "amovppnemstpsraswrfldnon_amovppnemevaslowwrfldr"; };
					};

					if (_rollAnim != "") then {
						_timeoutStanceAnim = time;
						_unit playMoveNow _rollAnim;
						if (random 1 > 0.5) then {
							_unit playMove _rollAnim;
						};
					};
				};
			};
		};

		_unit setVariable ["bcombat_suppression_stance_anim", _timeoutStanceAnim];
		_unit setVariable ["bcombat_suppression_stance_wait", _timeoutStanceWait];

		if (bcombat_debug_enable && { 1 in bcombat_debug_levels }) then {
			private _msg = format [
				"[%1] suppression step - level=%2, event=%3, stance=%4, timeout=%5, enemy=%6, skill=%7",
				_unit,
				_level,
				_event,
				_st,
				_timeoutMax,
				_enemy,
				_unit getVariable "bcombat_skill"
			];
			[_msg, 1] call bcombat_fnc_debug;
		};

	};

	[_unit, _level] call bcombat_fnc_suppression;
};

// The suppression clock and the idle hold review share this weak request.
bcombat_fnc_suppression_request_stance = {
	params ["_unit", "_st"];
	if (!([_unit] call bcombat_fnc_hop_active) || { (_unit getVariable ["bcombat_stance", ""]) != _st }) then {
		_unit setUnitPosWeak _st;
	};
	_unit setVariable ["bcombat_stance", _st];
};

// Lightweight idle-cooldown stance refresh (runs when _level == 0 and time < timeout_max).
bcombat_fnc_suppression_refresh_stance = {
	params [
		["_unit", objNull, [objNull]],
		["_timeoutMin", 0, [0]],
		["_timeoutMid", 0, [0]],
		["_timeoutMax", 0, [0]],
		["_timeoutStanceWait", 0, [0]]
	];

	if ([_unit] call bcombat_fnc_is_on_foot && { time > _timeoutStanceWait }) then {
		private _st = [_unit, _timeoutMin, _timeoutMid, _timeoutMax] call bcombat_fnc_stance_set;
		if (_st != "") then {
			[_unit, _st] call bcombat_fnc_suppression_request_stance;
			if (!([_unit] call bcombat_fnc_cover_moving)) then {
				_timeoutStanceWait = time + 3;
			};
		};
	};

	_timeoutStanceWait
};

// True when nearby hard cover protects _unit's current posture from _threatASL. Full-height cover always does;
// low cover only does when the aim-height ray (the same ray incoming fire is classified with) is occluded,
// so a soldier standing behind a waist-high wall is exposed for both suppression and recovery.
bcombat_fnc_recovery_cover_protects = {
	params [["_unit", objNull, [objNull]], ["_threatASL", [], [[]]], ["_enemy", objNull, [objNull]]];

	([_unit, _threatASL, _enemy] call bcombat_fnc_unit_in_cover) params ["_inCover", "_fullHeight"];
	_inCover && { _fullHeight || { [_threatASL, aimPos _unit, _unit, _enemy] call bcombat_fnc_is_hard_occluded } }
};

// Evaluates cover-sensitive recovery multiplier from perceived threat context only (1.35 hard cover, 1.0 soft/unknown, 0.75 exposed).
bcombat_fnc_suppression_recovery_factor = {
	params [["_unit", objNull, [objNull]]];
	if (isNull _unit) exitWith { 1.0 };

	private _threatEnemy = objNull;
	private _threatASL = [];
	private _nearestInCover = nil;

	private _nearest = _unit findNearestEnemy _unit;
	if (!isNull _nearest && { alive _nearest }) then {
		private _nAnchor = [_unit, _nearest] call bcombat_fnc_get_threat_anchor;
		if (_nAnchor select 0) then {
			_threatEnemy = _nearest;
			_threatASL = _nAnchor select 1;
		};
	};

	private _retained = _unit getVariable ["bcombat_suppression_threat", []];
	if (count _retained >= 2) then {
		_retained params [["_rEnemy", objNull], ["_rTime", -999]];
		if (!isNull _rEnemy && { alive _rEnemy } && { (time - _rTime) <= 15 }) then {
			if (isNull _threatEnemy) then {
				private _rAnchor = [_unit, _rEnemy] call bcombat_fnc_get_threat_anchor;
				if (_rAnchor select 0) then {
					_threatEnemy = _rEnemy;
					_threatASL = _rAnchor select 1;
				};
			} else {
				if (_rEnemy != _threatEnemy) then {
					private _rAnchor = [_unit, _rEnemy] call bcombat_fnc_get_threat_anchor;
					if (_rAnchor select 0) then {
						private _rCov = [_unit, _rAnchor select 1, _rEnemy] call bcombat_fnc_recovery_cover_protects;
						if (!_rCov) then {
							_threatEnemy = _rEnemy;
							_threatASL = _rAnchor select 1;
							_nearestInCover = false;
						};
					};
				};
			};
		};
	};

	if (_threatASL isEqualTo []) then {
		private _meta = _unit getVariable ["bcombat_cover_meta", []];
		if (
			count _meta >= 6
			&& { time - (_meta select 5) <= 20 }
			&& { (getPosASL _unit) distance2D (_meta select 0) <= 2.5 }
			&& { (_meta select 4) isNotEqualTo [] }
		) then {
			_threatASL = _meta select 4;
		};
	};

	if (_threatASL isEqualTo []) exitWith { 1.0 };

	private _inHardCover = if (!isNil "_nearestInCover") then {
		_nearestInCover
	} else {
		[_unit, _threatASL, _threatEnemy] call bcombat_fnc_recovery_cover_protects
	};
	if (_inHardCover) exitWith { 1.35 };
	if (!isNull _threatEnemy && { !([_unit, _threatEnemy] call bcombat_fnc_is_visible) }) exitWith { 1.0 };
	0.75
};

// Returns [level, fractional carry, whole drop, unrounded recovery].
bcombat_fnc_recovery_step = {
	params ["_level", "_carry", "_rate", "_skill", "_damage", "_coverMult"];
	if (_rate <= 0 || { _level <= 0 }) exitWith { [_level, _carry, 0, 0] };
	private _proportional = _rate * ((100 - _level) / 100) * _skill * (1 - _damage / 2);
	private _raw = (_proportional max (_rate min 1)) * _coverMult;
	private _acc = _carry + _raw;
	private _drop = floor _acc;
	private _next = (_level - _drop) max 0;
	[_next, [0, _acc - _drop] select (_next > 0), _drop, _raw]
};

// Active suppression decay step (called ONLY while _level > 0).
bcombat_fnc_suppression_recover = {
	params [["_unit", objNull, [objNull]]];

	private _level = _unit getVariable ["bcombat_suppression_level", 0];
	if (_level <= 0) exitWith { 0 };
	if (bcombat_penalty_recovery <= 0) exitWith { _level };

	// Legacy pacing (proportional term floored at 1 point/s, so 100 -> 0 in ~100s at defaults), scaled only by
	// cover context. The floor tapers to 0 with the rate so bcombat_penalty_recovery == 0 freezes the level.
	private _coverMult = [_unit] call bcombat_fnc_suppression_recovery_factor;
	private _skill = _unit getVariable ["bcombat_skill", skill _unit];
	([_level, _unit getVariable ["bcombat_suppression_recover_rem", 0], bcombat_penalty_recovery, _skill, damage _unit, _coverMult]
		call bcombat_fnc_recovery_step) params ["_newLevel", "_carry", "_drop", "_raw"];
	_unit setVariable ["bcombat_suppression_level", _newLevel];
	_unit setVariable ["bcombat_suppression_recover_rem", _carry];

	if (bcombat_debug_enable && { 1 in bcombat_debug_levels }) then {
		private _msg = format ["[%1] suppression recovery - recovered %2 (raw=%5 cover=%6), was %3, now=%4", _unit, _drop, _level, _newLevel, _raw, _coverMult];
		[_msg, 1] call bcombat_fnc_debug;
	};

	_newLevel
};

// Applies composed aimingAccuracy and spotDistance for the given suppression level (0..100).
// Shared by bcombat_fnc_suppression (1s tick), maintenance.sqf (3s tick), locality setup, and suppression_end.
bcombat_fnc_suppression_apply_skills = {
	// A scheduled caller must not be cut between writing a skill and noting it down.
	if (canSuspend) exitWith { [bcombat_fnc_suppression_apply_skills, _this] call CBA_fnc_directCall };
	params [["_unit", objNull, [objNull]], ["_level", 0, [0]]];

	if (isNull _unit || { !local _unit } || { !alive _unit } || { isPlayer _unit }) exitWith {};

	private _baseAc = _unit getVariable "bcombat_skill_ac";
	private _baseSd = _unit getVariable "bcombat_skill_sd";
	if (isNil "_baseAc" || { isNil "_baseSd" }) exitWith {};

	// A skill the mission, Eden or Zeus changed since bCombat's last write becomes the new baseline. A value that matches
	// one of bCombat's recent writes is its own coming back (bcombat_skill_echo_seconds), not a change.
	// The list is edited in place: every call works on the same one.
	private _written = _unit getVariable ["bcombat_skill_applied", []];
	if (_written isNotEqualTo []) then {
		while { count _written > 1 && { time - (_written select 0 select 2) >= bcombat_skill_echo_seconds } } do { _written deleteAt 0; };
		private _tolerance = [bcombat_skill_echo_rounding, 0.0002] select isServer;
		private _curAc = _unit skill "aimingAccuracy";
		private _curSd = _unit skill "spotDistance";
		private _acChanged = _written findIf { abs (_curAc - (_x select 0)) <= _tolerance } < 0;
		private _sdChanged = _written findIf { abs (_curSd - (_x select 1)) <= _tolerance } < 0;
		if (_acChanged || _sdChanged) then {
			if (_acChanged) then { _baseAc = _curAc; _unit setVariable ["bcombat_skill_ac", _baseAc]; };
			if (_sdChanged) then { _baseSd = _curSd; _unit setVariable ["bcombat_skill_sd", _baseSd]; };
			// Republish so a new owner restores the mission's values, not the old ones.
			private _orig = +(_unit getVariable ["bcombat_skill_orig", []]);
			if (count _orig == count bcombat_skill_subskills) then {
				_orig set [bcombat_skill_subskills find "aimingAccuracy", _baseAc];
				_orig set [bcombat_skill_subskills find "spotDistance", _baseSd];
				_unit setVariable ["bcombat_skill_orig", _orig, true];
			};
		};
	};

	_level = (_level max 0) min 100;
	private _k = ((100 - _level) / 100) ^ 1.33;
	private _nativeSup = ((getSuppression _unit) max 0) min 1;
	private _kAc = 1 - ((1 - _k) * (1 - (0.5 * _nativeSup)));
	// spotDistance is not scaled for night or fog: the engine already models both.
	_unit setSkill ["aimingAccuracy", (_baseAc * _kAc) max (0.1 min _baseAc)];
	_unit setSkill ["spotDistance", (_baseSd * _k) max (0.1 min _baseSd)];
	_written pushBack [_unit skill "aimingAccuracy", _unit skill "spotDistance", time];
	if (count _written > bcombat_skill_echo_max) then { _written deleteAt 0; };
	_unit setVariable ["bcombat_skill_applied", _written];
};

bcombat_fnc_suppression_reset = {
	params ["_unit"];

	_unit setVariable ["bcombat_suppression_active", nil];
	_unit setVariable ["bcombat_suppression_level", 0];
	_unit setVariable ["bcombat_suppression_timeout_min", nil];
	_unit setVariable ["bcombat_suppression_timeout_mid", nil];
	_unit setVariable ["bcombat_suppression_timeout_max", nil];
	_unit setVariable ["bcombat_suppression_stance_anim", nil];
	_unit setVariable ["bcombat_suppression_stance_wait", nil];
	_unit setVariable ["bcombat_suppression_stance_priority", nil];
	_unit setVariable ["bcombat_suppression_next_recover", nil];
	_unit setVariable ["bcombat_suppression_next_stance", nil];
	_unit setVariable ["bcombat_suppression_recover_rem", nil];
	_unit setVariable ["bcombat_suppression_threat", nil];
	_unit setVariable ["bcombat_bullet_last_window", nil];
	_unit setVariable ["bcombat_evasive_cover", nil];
	_unit setVariable ["bcombat_fire_bearing", nil];
	_unit setVariable ["bcombat_fire_bearing_draws", nil];
};

bcombat_fnc_suppression_restore_stance = {
	params ["_unit"];
	_unit setUnitPosWeak "AUTO";
	_unit setVariable ["bcombat_stance", nil];
};

// Exit-safe cleanup invoked when suppression ends or unit becomes ineligible.
// Intentionally NOT gated on bcombat_fnc_is_ai_unit so exits caused by bcombat_enable = false,
// vehicle mount, captive, fleeing, or Zeus takeover still restore baseline skills and weak stance.
bcombat_fnc_suppression_end = {
	params [["_unit", objNull, [objNull]]];

	if (isNull _unit) exitWith {};

	if (bcombat_debug_enable && { 1 in bcombat_debug_levels }) then {
		private _msg = format ["[%1] suppression end", _unit];
		[_msg, 1] call bcombat_fnc_debug;
	};

	[_unit] call bcombat_fnc_suppression_reset;

	if (local _unit && { alive _unit } && { !isPlayer _unit }) then {
		[_unit, 0] call bcombat_fnc_suppression_apply_skills;
		if (!([_unit] call bcombat_fnc_cover_moving) && { !([_unit] call bcombat_fnc_hop_active) } && { (_unit getVariable ["bcombat_peek_stance", ""]) == "" }) then {
			if (bcombat_dev_cover && { bcombat_halt_combat } && { ([_unit] call bcombat_fnc_cover_halt_epoch) >= 0 }
				&& { [_unit] call bcombat_fnc_cover_review_stance }) exitWith {};
			[_unit] call bcombat_fnc_suppression_restore_stance;
		};
	};
};

bcombat_fnc_suppression = {
	params [["_unit", objNull, [objNull]], ["_level", 0, [0]]];

	if ([_unit] call bcombat_fnc_is_ai_unit) then {
		[_unit, _level] call bcombat_fnc_suppression_apply_skills;

		if (bcombat_debug_enable && { 9 in bcombat_debug_levels }) then {
			private _msg = format [
				"bcombat_fnc_suppression() - Unit=%1, suppression=%2, aimingAccuracy=[%3/%4], fleeing=%5",
				_unit,
				_level,
				_unit skill "aimingAccuracy",
				_unit getVariable "bcombat_skill_ac",
				fleeing _unit
			];
			[_msg, 9] call bcombat_fnc_debug;
		};
	};
};

bcombat_fnc_suppression_pfh_tick = {
	if (bcombat_suppression_units isEqualTo []) exitWith {
		if (bcombat_suppression_pfh != -1) then {
			[bcombat_suppression_pfh] call CBA_fnc_removePerFrameHandler;
			bcombat_suppression_pfh = -1;
		};
	};

	private _now = time;
	private _remaining = [];

	{
		private _unit = _x;
		if (isNull _unit || { !(_unit getVariable ["bcombat_suppression_active", false]) }) then {
			continue;
		};

		if !([_unit] call bcombat_fnc_suppression_can_run) then {
			[_unit] call bcombat_fnc_suppression_end;
			continue;
		};

		private _level = _unit getVariable ["bcombat_suppression_level", 0];
		private _timeoutMax = _unit getVariable ["bcombat_suppression_timeout_max", 0];

		if (_level <= 0 && { _now > _timeoutMax }) then {
			[_unit] call bcombat_fnc_suppression_end;
			continue;
		};

		if (_level > 0) then {
			private _nextRecover = _unit getVariable ["bcombat_suppression_next_recover", 0];
			if (_now >= _nextRecover) then {
				_level = [_unit] call bcombat_fnc_suppression_recover;
				[_unit, 0] call bcombat_fnc_suppression_step;
				_unit setVariable ["bcombat_suppression_next_recover", _now + 1];
				private _stanceWait = _unit getVariable ["bcombat_suppression_stance_wait", 0];
				_unit setVariable ["bcombat_suppression_next_stance", _stanceWait max (_now + 3)];

				if (_level <= 0 && { _now > _timeoutMax }) then {
					[_unit] call bcombat_fnc_suppression_end;
					continue;
				};
			};
		} else {
			private _nextStance = _unit getVariable ["bcombat_suppression_next_stance", 0];
			if (_now >= _nextStance) then {
				private _timeoutMin = _unit getVariable ["bcombat_suppression_timeout_min", 0];
				private _timeoutMid = _unit getVariable ["bcombat_suppression_timeout_mid", 0];
				private _stanceWait = _unit getVariable ["bcombat_suppression_stance_wait", 0];
				private _newWait = [_unit, _timeoutMin, _timeoutMid, _timeoutMax, _stanceWait] call bcombat_fnc_suppression_refresh_stance;
				_unit setVariable ["bcombat_suppression_stance_wait", _newWait];
				_unit setVariable ["bcombat_suppression_next_stance", _newWait max (_now + 3)];
			};
		};

		_remaining pushBack _unit;
	} forEach bcombat_suppression_units;

	bcombat_suppression_units = _remaining;

	if (_remaining isEqualTo [] && { bcombat_suppression_pfh != -1 }) then {
		[bcombat_suppression_pfh] call CBA_fnc_removePerFrameHandler;
		bcombat_suppression_pfh = -1;
	};
};

bcombat_fnc_suppression_ensure_pfh = {
	if (bcombat_suppression_pfh == -1 && { bcombat_suppression_units isNotEqualTo [] }) then {
		bcombat_suppression_pfh = [bcombat_fnc_suppression_pfh_tick, 0.1] call CBA_fnc_addPerFrameHandler;
	};
};

bcombat_fnc_lof_ensure_pfh = {
	if (bcombat_lof_pfh == -1 && { bcombat_lof_units isNotEqualTo [] }) then {
		bcombat_lof_pfh = [bcombat_fnc_lof_pfh_tick, 0.2] call CBA_fnc_addPerFrameHandler;
	};
};

// True while _unit may keep laying its bCombat-owned suppressive burst on _enemy.
// Shared by the always-on burst monitor and the opt-in LOF watcher.
bcombat_fnc_suppress_burst_owned = {
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]]];

	if (
		!bcombat_allow_suppressive_fire
		|| { isNull _enemy }
		|| { [_unit, _enemy] call bcombat_fnc_is_target_ignored }
		|| { !alive _enemy }
		|| { !([_unit] call bcombat_fnc_is_ai_unit) }
		|| { !canFire _unit }
		|| { !([_unit] call bcombat_fnc_may_open_fire) }
		|| { [_unit] call bcombat_fnc_is_command_busy }
	) exitWith { false };

	private _asg = assignedTarget _unit;
	if (!isNull _asg && { _asg != _enemy }) exitWith { false };

	!([_unit, _enemy] call bcombat_fnc_lof_is_protected)
		&& { isNull (objectParent _enemy) || { !([_unit, objectParent _enemy] call bcombat_fnc_lof_is_protected) } }
};

// Retires _unit's owned burst for good: stops suppressFor, drops the burst record, prevents a LOF re-arm,
// and releases the task_fire hold that waits on the burst.
bcombat_fnc_suppress_burst_end = {
	params [["_unit", objNull, [objNull]], ["_reason", "", [""]]];

	if (isNull _unit) exitWith {};
	[_unit] call bcombat_fnc_lof_retire_suppress;

	private _watch = _unit getVariable "bcombat_lof_watch";
	if (!isNil "_watch" && { _watch isEqualType [] } && { count _watch >= 5 } && { _watch select 1 }) then {
		_watch set [1, false];
		_watch set [2, -1];
	};

	private _fState = _unit getVariable "bcombat_fire_state";
	if (!isNil "_fState") then { _fState set ["suppressActiveUntil", 0]; };

	[{ format ["suppress burst-end unit=%1 reason=%2 asg=%3", _unit, _reason, assignedTarget _unit] }, 40] call bcombat_fnc_debug;
};

// Owner-local 0.1s monitor for owned suppressive bursts. Runs whether or not LOF safety is enabled, so
// a reassigned target or withdrawn firing permission ends the burst promptly instead of at its deadline.
bcombat_fnc_suppress_burst_tick = {
	private _now = time;
	private _remaining = [];

	{
		private _unit = _x;
		if (isNull _unit) then { continue };
		private _burst = _unit getVariable "bcombat_suppress_burst";
		if (isNil "_burst") then { continue };
		if (!local _unit) then {
			_unit setVariable ["bcombat_suppress_burst", nil];
			continue;
		};

		_burst params ["_enemy", "_endTime"];
		if (_now >= _endTime) then {
			_unit setVariable ["bcombat_suppress_burst", nil];
			continue;
		};

		if !([_unit, _enemy] call bcombat_fnc_suppress_burst_owned) then {
			[_unit, "ownership"] call bcombat_fnc_suppress_burst_end;
			continue;
		};

		_remaining pushBack _unit;
	} forEach bcombat_suppress_burst_units;

	bcombat_suppress_burst_units = _remaining;
	if (_remaining isEqualTo [] && { bcombat_suppress_burst_pfh != -1 }) then {
		[bcombat_suppress_burst_pfh] call CBA_fnc_removePerFrameHandler;
		bcombat_suppress_burst_pfh = -1;
	};
};

bcombat_fnc_suppress_burst_ensure_pfh = {
	if (bcombat_suppress_burst_pfh == -1 && { bcombat_suppress_burst_units isNotEqualTo [] }) then {
		bcombat_suppress_burst_pfh = [bcombat_fnc_suppress_burst_tick, 0.1] call CBA_fnc_addPerFrameHandler;
	};
};

// Registers or updates the unit-owned LOF engagement monitor without resetting active inhibit state.
// Watch tuple: [_enemy, _isSuppress, _endTime, _directFired, _clearSince]
bcombat_fnc_lof_watch_set = {
	params [
		["_unit", objNull, [objNull]],
		["_enemy", objNull, [objNull]],
		["_isSuppress", false, [false]],
		["_endTime", -1, [0]],
		["_directFired", false, [false]],
		["_resetClear", false, [false]]
	];

	if (isNull _unit || { !local _unit } || { !alive _unit }) exitWith {};

	private _prev = _unit getVariable "bcombat_lof_watch";
	private _hasPrev = !isNil "_prev" && { _prev isEqualType [] } && { count _prev >= 5 };
	private _keepDirect = _directFired || { _hasPrev && { _prev select 3 } };
	private _clearSince = if (!_resetClear && { _hasPrev } && { _unit getVariable ["bcombat_lof_blocked", false] }) then {
		_prev select 4
	} else {
		-1
	};

	_unit setVariable ["bcombat_lof_watch", [_enemy, _isSuppress, _endTime, _keepDirect, _clearSince, -1]];
	bcombat_lof_units pushBackUnique _unit;
	call bcombat_fnc_lof_ensure_pfh;
};

// Stops active LOF engagement monitoring. When _forceRelease is false (normal task exit),
// retains a bounded post-task watcher only while an outstanding bCombat direct-fire order is still LOF-inhibited.
bcombat_fnc_lof_watch_stop = {
	params [["_unit", objNull, [objNull]], ["_forceRelease", false, [false]]];

	if (isNull _unit) exitWith {};
	[_unit] call bcombat_fnc_lof_retire_suppress;

	private _watch = _unit getVariable "bcombat_lof_watch";
	private _hasDirectOrder = !isNil "_watch" && { _watch isEqualType [] } && { count _watch >= 5 } && { _watch select 3 };

	if (
		!_forceRelease
		&& { _hasDirectOrder }
		&& { _unit getVariable ["bcombat_lof_blocked", false] }
		&& { local _unit }
		&& { alive _unit }
		&& { bcombat_enable }
		&& { bcombat_allow_lof_safety }
		&& { [_unit] call bcombat_fnc_is_ai_unit }
	) exitWith {
		_watch set [1, false];
		_watch set [2, -1];
		if ((_watch param [5, -1]) < 0) then {
			_watch set [5, time + 6.0];
		};
		bcombat_lof_units pushBackUnique _unit;
		call bcombat_fnc_lof_ensure_pfh;
	};

	_unit setVariable ["bcombat_lof_watch", nil];
	[_unit] call bcombat_fnc_lof_inhibit_clear;
};

// Auto-stopping 0.2s owner-local PFH monitoring active direct/suppressive fire orders and blocked holds.
bcombat_fnc_lof_pfh_tick = {
	if (bcombat_lof_units isEqualTo []) exitWith {
		if (bcombat_lof_pfh != -1) then {
			[bcombat_lof_pfh] call CBA_fnc_removePerFrameHandler;
			bcombat_lof_pfh = -1;
		};
	};

	private _now = time;
	private _remaining = [];

	{
		private _unit = _x;
		if (isNull _unit) then { continue };
		private _watch = _unit getVariable "bcombat_lof_watch";
		if (isNil "_watch" || { !(_watch isEqualType []) } || { count _watch < 5 }) then {
			if (local _unit && { _unit getVariable ["bcombat_lof_blocked", false] }) then {
				[_unit] call bcombat_fnc_lof_inhibit_clear;
			};
			continue;
		};

		if (!local _unit) then {
			_unit setVariable ["bcombat_lof_watch", nil];
			continue;
		};

		if (
			!alive _unit
			|| { isPlayer _unit }
			|| { !bcombat_enable }
			|| { !bcombat_allow_lof_safety }
			|| { !([_unit] call bcombat_fnc_is_ai_unit) }
		) then {
			if (!bcombat_allow_lof_safety && { alive _unit } && { [_unit] call bcombat_fnc_is_ai_unit }) then {
				_unit setVariable ["bcombat_lof_watch", nil];
				[_unit] call bcombat_fnc_lof_inhibit_clear;
			} else {
				[_unit, true] call bcombat_fnc_lof_watch_stop;
			};
			continue;
		};

		_watch params ["_enemy", "_isSuppress", "_endTime", "_directFired", "_clearSince"];
		private _fState = _unit getVariable "bcombat_fire_state";
		private _inFireTask = !isNil "_fState" && { ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire" };
		if (_inFireTask && { _fState getOrDefault ["sidestepActive", false] }) then {
			_remaining pushBack _unit;
			continue;
		};

		private _wasBlocked = _unit getVariable ["bcombat_lof_blocked", false];
		private _mayFire = [_unit] call bcombat_fnc_may_open_fire;

		// 1. Active suppressFor lifecycle & target-memory expiry retirement
		private _supASL = [];
		if (_isSuppress && { _endTime > 0 }) then {
			private _supValid = false;
			if (_now < _endTime && { [_unit, _enemy] call bcombat_fnc_suppress_burst_owned }) then {
				([_unit, _enemy, true] call bcombat_fnc_lof_resolve_endpoint) params ["_v", "_asl"];
				_supValid = _v;
				_supASL = _asl;
			};
			if (!_supValid) then {
				[_unit] call bcombat_fnc_lof_retire_suppress;
				_isSuppress = false;
				_endTime = -1;
				_watch set [1, false];
				_watch set [2, -1];
				if (_inFireTask) then { _fState set ["suppressActiveUntil", 0]; };
				if (!_directFired && { _wasBlocked }) then {
					[_unit] call bcombat_fnc_lof_inhibit_clear;
					_wasBlocked = false;
					_watch set [4, -1];
				};
				if (!_wasBlocked && { !_inFireTask }) then {
					_unit setVariable ["bcombat_lof_watch", nil];
					continue;
				};
			};
		};

		if (!_inFireTask && { !_isSuppress || { _endTime <= 0 } } && { !_wasBlocked || { !_directFired } }) then {
			_unit setVariable ["bcombat_lof_watch", nil];
			if (_wasBlocked) then {
				[_unit] call bcombat_fnc_lof_inhibit_clear;
			};
			continue;
		};

		// Bounded post-task hold: release if timeout expires, watched target becomes protected, or unit moves on to a new order/target.
		if (!_inFireTask && { !_isSuppress || { _endTime <= 0 } } && { _wasBlocked } && { _directFired } && { _mayFire }) then {
			private _postUntil = _watch param [5, -1];
			private _postRelease = (_postUntil > 0 && { _now >= _postUntil })
				|| {
					!isNull _enemy && { alive _enemy } && {
						([_unit, _enemy] call bcombat_fnc_lof_is_protected)
							|| { !isNull (objectParent _enemy) && { [_unit, objectParent _enemy] call bcombat_fnc_lof_is_protected } }
					}
				}
				|| {
					private _cmd = currentCommand _unit;
					private _atk = getAttackTarget _unit;
					private _asg = assignedTarget _unit;
					(_cmd in ["MOVE", "ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"] && { _atk != _enemy } && { _asg != _enemy })
						|| { !isNull _asg && { _asg != _enemy } && { alive _asg } }
				};
			if (_postRelease) then {
				if (!isNull _enemy && { alive _enemy }) then {
					[_unit, _enemy] call bcombat_fnc_lof_cancel_fire_order;
				};
				_unit setVariable ["bcombat_lof_watch", nil];
				[_unit] call bcombat_fnc_lof_inhibit_clear;
				[{ format ["lof post-task-release unit=%1 enemy=%2 cmd=%3 atk=%4 asg=%5", _unit, _enemy, currentCommand _unit, getAttackTarget _unit, assignedTarget _unit] }, 8] call bcombat_fnc_debug;
				continue;
			};
		};

		// 2. Ray evaluation (direct, hidden-direct, suppression, post-task hold, resolved alternate getAttackTarget for suppress)
		private _clear = true;
		private _blockers = [];
		private _reason = "";
		private _checkedTarget = _enemy;
		private _wantBlockers = _inFireTask
			&& { !_isSuppress }
			&& { bcombat_allow_lof_sidestep }
			&& { !(_fState getOrDefault ["sidestepAttempted", false]) };

		if (_isSuppress && { _endTime > 0 }) then {
			([_unit, _supASL, true, _enemy] call bcombat_fnc_lof_eval) params ["_c", "_b", "_r"];
			_clear = _c;
			_blockers = _b;
			_reason = _r;
			if (_clear && { !([_unit, _enemy, true] call bcombat_fnc_lof_is_attack_target_clear) }) then {
				_clear = false;
				_reason = "alternate_attack_target";
				_checkedTarget = getAttackTarget _unit;
			};
		} else {
			if (!isNull _enemy && { alive _enemy }) then {
				private _vis = if (_inFireTask) then { _fState getOrDefault ["visible", false] } else { [_unit, _enemy] call bcombat_fnc_is_visible };
				if (_vis) then {
					([_unit, _enemy, false, _enemy, _wantBlockers] call bcombat_fnc_lof_eval) params ["_c", "_b", "_r"];
					_clear = _c;
					_blockers = _b;
					_reason = _r;
				} else {
					private _targeted = (getAttackTarget _unit) == _enemy || { (assignedTarget _unit) == _enemy };
					if (_directFired || { _targeted }) then {
						([_unit, _enemy, true, false] call bcombat_fnc_lof_resolve_endpoint) params ["_mValid", "_mASL"];
						if (_mValid) then {
							([_unit, _mASL, false, _enemy] call bcombat_fnc_lof_eval) params ["_c", "_b", "_r"];
							_clear = _c;
							_blockers = _b;
							_reason = _r;
						};
					};
				};
			};
			if (_clear && { _wasBlocked } && { _directFired } && { !_mayFire } && { !isNull _enemy } && { alive _enemy }) then {
				_clear = false;
			};
		};

		// 3. Unified inhibit / 0.2s clear-hysteresis transition
		if (!_clear) then {
			[_unit] call bcombat_fnc_lof_inhibit_set;
			if (!_wasBlocked) then {
				[{ format ["lof watch-blocked unit=%1 target=%2 suppress=%3 reason=%4 blockers=%5", _unit, _checkedTarget, _isSuppress, _reason, _blockers] }, 8] call bcombat_fnc_debug;
			};
			[_unit] call bcombat_fnc_peek_clear;
			_watch set [4, -1];
			if (_wantBlockers && { _inFireTask } && { _fState getOrDefault ["visible", false] }) then {
				[_unit, _fState, _blockers] call bcombat_fnc_task_fire_try_sidestep;
			};
		} else {
			if (_wasBlocked) then {
				if (_clearSince < 0) then {
					_watch set [4, _now];
				} else {
					if ((_now - _clearSince) >= 0.2) then {
						[_unit] call bcombat_fnc_lof_inhibit_clear;
						_watch set [4, -1];
						if (_isSuppress && { _endTime > _now }) then {
							private _rem = _endTime - _now;
							if (_rem > 0.1 && { _supASL isNotEqualTo [] }) then {
								_unit suppressFor _rem;
								_unit setVariable ["bcombat_lof_suppress_until", _endTime];
							};
						} else {
							if (_inFireTask && { _fState getOrDefault ["visible", false] }) then {
								[_unit, _fState] call bcombat_fnc_task_fire_engage;
							};
						};
						if (!_inFireTask && { !_isSuppress || { _endTime <= _now } }) then {
							_unit setVariable ["bcombat_lof_watch", nil];
							continue;
						};
					};
				};
			};
		};

		_remaining pushBack _unit;
	} forEach bcombat_lof_units;

	bcombat_lof_units = _remaining;
	if (_remaining isEqualTo [] && { bcombat_lof_pfh != -1 }) then {
		[bcombat_lof_pfh] call CBA_fnc_removePerFrameHandler;
		bcombat_lof_pfh = -1;
	};
};

bcombat_fnc_suppress = {
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]], ["_duration", -1, [0]]];

	if (!([_unit] call bcombat_fnc_is_ai_unit) || { isNull _enemy } || { !canFire _unit }
		|| { !([_unit] call bcombat_fnc_may_open_fire) } || { [_unit] call bcombat_fnc_is_command_busy }
		|| { [_unit, _enemy] call bcombat_fnc_is_target_ignored }
	) exitWith { false };

	if (_duration < 0) then {
		_duration = bcombat_suppressive_fire_duration select ([currentWeapon _unit] call bcombat_fnc_is_mgun);
	};
	if (_duration <= 0) exitWith { false };

	if (
		([_unit, _enemy] call bcombat_fnc_lof_is_protected)
		|| { !isNull (objectParent _enemy) && { [_unit, objectParent _enemy] call bcombat_fnc_lof_is_protected } }
	) exitWith { false };

	private _assigned = assignedTarget _unit;
	if (!isNull _assigned && { _assigned != _enemy }) exitWith { false };

	private _knowledge = [_unit, _enemy] call bcombat_fnc_get_target_knowledge;
	_knowledge params ["_known", "_age", "_error", "_posASL"];
	private _fresh = _known && { _age >= 0 && _age < bcombat_target_memory_seconds };
	[{ format ["perception suppress unit=%1 enemy=%2 fresh=%3 age=%4 error=%5 posASL=%6", _unit, _enemy, _fresh, _age, _error, _posASL] }, 3] call bcombat_fnc_debug;
	if (!_fresh) exitWith { false };

	private _visible = [_unit, _enemy] call bcombat_fnc_is_visible;
	private _targetASL = if (_visible) then {
		aimPos _enemy
	} else {
		if (_posASL isEqualTo [] || { _posASL isEqualTo [0, 0, 0] }) then {
			[]
		} else {
			[_posASL select 0, _posASL select 1, (_posASL select 2) max ((getTerrainHeightASL _posASL) + 1.0)]
		}
	};

	if (_targetASL isEqualTo []) exitWith { false };

	if !([_unit, _targetASL, true, _enemy] call bcombat_fnc_is_lof_clear) exitWith {
		"bcombat_stats_lof_blocked" call bcombat_fnc_increment_player_stat;
		[{ format ["lof suppress-blocked unit=%1 enemy=%2 visible=%3", _unit, _enemy, _visible] }, 8] call bcombat_fnc_debug;
		false
	};

	// suppressFor takes no target operand: if engine attack target differs and is resolved, verify its ray is clear.
	if !([_unit, _enemy, true] call bcombat_fnc_lof_is_attack_target_clear) exitWith {
		"bcombat_stats_lof_blocked" call bcombat_fnc_increment_player_stat;
		[{ format ["lof suppress-attackTarget-blocked unit=%1 enemy=%2 attackTarget=%3", _unit, _enemy, getAttackTarget _unit] }, 8] call bcombat_fnc_debug;
		false
	};

	// A matching assignment already supplies focus. A position watch would
	// erase it. Recheck after the safety probes in case an order changed.
	_assigned = assignedTarget _unit;
	if ((!isNull _assigned && { _assigned != _enemy }) || { [_unit, _enemy] call bcombat_fnc_is_target_ignored }) exitWith { false };
	if (isNull _assigned) then {
		if (_visible && { [_unit] call bcombat_fnc_can_auto_target }) then {
			_unit doTarget _enemy;
		} else {
			_unit doWatch (ASLToAGL _targetASL);
		};
	};

	private _endTime = time + _duration;
	_unit setVariable ["bcombat_lof_suppress_until", _endTime];
	_unit suppressFor _duration;

	_unit setVariable ["bcombat_suppress_burst", [_enemy, _endTime]];
	bcombat_suppress_burst_units pushBackUnique _unit;
	call bcombat_fnc_suppress_burst_ensure_pfh;

	if (
		bcombat_allow_lof_safety
		&& {
			_duration > 0.2
			|| { _unit getVariable ["bcombat_lof_blocked", false] }
			|| { ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire" }
		}
	) then {
		[_unit, _enemy, true, _endTime, false, false] call bcombat_fnc_lof_watch_set;
	};

	[{ format ["bcombat_fnc_suppress() - unit=%1, enemy=%2, duration=%3", _unit, _enemy, _duration] }, 40] call bcombat_fnc_debug;
	true
};

// True once the soldier is in the posture he peeks in: the peek stance, or the settled lean (lib/lean.sqf).
bcombat_fnc_peek_reached = {
	params ["_unit"];
	private _peek = _unit getVariable ["bcombat_peek_stance", ""];
	if (_peek == "") exitWith { false };
	if ([_peek] call bcombat_fnc_lean_is_pose) exitWith { animationState _unit == ((bcombat_lean_poses get _peek) select 4) };
	([_unit] call bcombat_fnc_stance_get) == _peek
};

// Clears any active firing-peek posture override and immediately restores suppression or default stance.
bcombat_fnc_peek_clear = {
	params [["_unit", objNull, [objNull]]];
	if (isNull _unit) exitWith {};

	private _wasPeek = _unit getVariable ["bcombat_peek_stance", ""];
	if (_wasPeek == "") exitWith {};
	_unit setVariable ["bcombat_peek_stance", nil];
	// A lean never changed the stance request: restoring the pose is all there is to undo.
	if ([_wasPeek] call bcombat_fnc_lean_is_pose) exitWith { [_unit, "peek clear"] call bcombat_fnc_lean_exit; };

	if (!local _unit || { !alive _unit } || { isPlayer _unit }) exitWith {
		// A stale weak-stance tag could disguise a mission order on return.
		if ((_unit getVariable ["bcombat_stance", ""]) == _wasPeek) then { _unit setVariable ["bcombat_stance", nil]; };
	};
	if ([_unit] call bcombat_fnc_cover_moving || { [_unit] call bcombat_fnc_hop_active }) exitWith {};

	if ([_unit] call bcombat_fnc_suppression_is_active) then {
		private _tMin = _unit getVariable ["bcombat_suppression_timeout_min", 0];
		private _tMid = _unit getVariable ["bcombat_suppression_timeout_mid", 0];
		private _tMax = _unit getVariable ["bcombat_suppression_timeout_max", 0];
		private _st = [_unit, _tMin, _tMid, _tMax] call bcombat_fnc_stance_set;
		if (_st == "") then { _st = [_unit] call bcombat_fnc_stance_get; };
		if (_st != "") then {
			_unit setUnitPosWeak _st;
			_unit setVariable ["bcombat_stance", _st];
		};
	} else {
		if ((_unit getVariable ["bcombat_stance", ""]) == _wasPeek) then {
			_unit setUnitPosWeak "AUTO";
			_unit setVariable ["bcombat_stance", nil];
		};
	};

	[{ format ["peek clear unit=%1 was=%2", _unit, _wasPeek] }, 7] call bcombat_fnc_debug;
};

// Only the local screen matters. Another wall down the lane can hide the
// enemy without stopping the soldier from looking over his own cover.
bcombat_fnc_halt_stance = {
	params ["_unit", "_point"];
	if (currentCommand _unit != "STOP" || { !([_unit] call bcombat_fnc_cover_owns_stop) }
		|| { !([_unit] call bcombat_fnc_cover_at_hold) || { !([_unit] call bcombat_fnc_can_reposition) } }
		|| { !bcombat_allow_cover || { behaviour _unit != "COMBAT" } }
		|| { !(_unit checkAIFeature "SUPPRESSION") || { !(_unit checkAIFeature "COVER") } }
		|| { !([_unit] call bcombat_fnc_is_in_detail_range) }
		|| { vectorMagnitude velocity _unit >= 0.5 }) exitWith { "" };
	private _hold = [_unit] call bcombat_fnc_cover_hold;
	if (time >= (_hold select 4) || { (_hold select 8) >= 0 }) exitWith { "" };
	private _enemy = _hold select 6;
	private _clear = {
		[_unit, _point, (bcombat_stance_heights get _this) select 1, _enemy, 3] call bcombat_fnc_muzzle_probe_clear
	};
	if ("Down" call _clear) exitWith {
		// A slit below the screen can already give the prone man a view.
		["Down", ""] select ([_unit, _point, 0.60, _enemy, 3] call bcombat_fnc_muzzle_probe_clear)
	};
	if !("Middle" call _clear) exitWith { "" };
	if (time - (_unit getVariable ["bcombat_suppression_time", -1e6]) < bcombat_halt_quiet_seconds
		|| { (_unit getVariable ["bcombat_suppression_level", 0]) > 0 || { getSuppression _unit > 0 } }
		|| { !([_unit] call bcombat_fnc_halt_combat_allowed) }) exitWith { "Down" };
	"Middle"
};

bcombat_fnc_stance_set = {
	params [
		["_unit", objNull, [objNull]],
		["_timeout_min", 0, [0]],
		["_timeout_mid", 0, [0]],
		["_timeout_max", 0, [0]],
		["_haltReview", false]
	];

	if (
		!([_unit] call bcombat_fnc_is_ai_unit)
		|| { ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_throw" }
		// An enemy grenade is near: no bCombat stance until it has gone off.
		|| { [_unit] call bcombat_fnc_grenade_evading }
	) exitWith { "" };

	private _stance = [_unit] call bcombat_fnc_stance_get;
	private _speed = vectorMagnitude (velocity _unit);
	private _st = "";
	private _time = time;
	private _peek = _unit getVariable ["bcombat_peek_stance", ""];
	private _point = if (bcombat_dev_cover && { bcombat_halt_combat }) then { [_unit, "haltPoint", []] call bcombat_fnc_cover_field } else { [] };
	if (_point isNotEqualTo [] && { !(toUpperANSI unitPos _unit in ["AUTO", toUpperANSI (_unit getVariable ["bcombat_stance", ""])]) }) exitWith { "" };
	(_unit getVariable ["bcombat_evasive_cover", []]) params [
		["_choice", ""], "_coverShooter", ["_coverASL", []], ["_coverUntil", 0], ["_duck", ""], ["_protectedDest", []], ["_duckUntil", 0]
	];

	switch (true) do {
		// A direct hop holds its gait's stance: anything else would fight its animation.
		case ([_unit] call bcombat_fnc_hop_active): {
			_st = [_unit] call bcombat_fnc_hop_stance;
		};

		// The corner routine and its steps are measured on the knee.
		case ([_unit] call bcombat_fnc_corner_seated): { _st = "Middle"; };

		// move to cover stance override: keep the hop's gait stance across the gap between hop_end
		// and task_move_to_cover waking up, and keep the requested moveStance ("Middle" on short post-launch runs).
		case (
			[_unit] call bcombat_fnc_cover_moving
			&& { ([_unit, "trigger", ""] call bcombat_fnc_cover_field) != "contact" }
		): {
			_st = if ([_unit, "inHop", false] call bcombat_fnc_cover_field) then {
				[_unit, "hopStance", "Up"] call bcombat_fnc_cover_field
			} else {
				[_unit, "moveStance", "Up"] call bcombat_fnc_cover_field
			};
		};

		// Active-fire peek posture (held while firing under moderate suppression <= 65)
		case (
			_peek != ""
			&& { (_unit getVariable ["bcombat_suppression_level", 0]) <= 65 }
			&& { ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire" }
		): {
			// A lean holds the kneel it started from.
			_st = [_peek, "Middle"] select ([_peek] call bcombat_fnc_lean_is_pose);
		};

		case (
			_choice == "continue" && { _time < _coverUntil }
			&& { ((expectedDestination _unit) param [0, []]) isEqualTo _protectedDest }
		): {};
		case (
			_choice == "stay" && { _duck != "" } && { _time < _duckUntil }
			&& { currentCommand _unit != "MOVE" } && { _speed < 1.5 }
			&& { (getPosASL _unit) distance _coverASL <= 1.25 }
			&& { _unit checkAIFeature "COVER" } && { bcombat_allow_cover }
			&& { !([_unit] call bcombat_fnc_is_command_busy) }
			&& { unitPos _unit == "AUTO" || { toUpper (unitPos _unit) == toUpper (_unit getVariable ["bcombat_stance", ""]) } }
		): {
			_st = _duck;
		};

		case (_point isNotEqualTo [] && { _st = [_unit, _point] call bcombat_fnc_halt_stance; _st != "" }): {};
		case (_haltReview): {};

		case (_time > _timeout_mid && { _speed >= 2.75 }): { // sprint
			_st = "Up";
		};

		case (_time > _timeout_mid && { _stance in ["Middle", "Down", "Up"] && { unitPos _unit != "Auto" } }): {
			_st = "Middle";
		};

		case (_time > _timeout_min && { _speed >= 0.8 }): {
			_st = "Middle";
		};

		case (_time < _timeout_min): {
			if ((getPosATL _unit) select 2 > 0.25) then {
				_st = "Middle";
			} else {
				private _enemy = _unit findNearestEnemy _unit;

				if (!(isNull _enemy) && { _unit distance _enemy < bcombat_stance_prone_min_distance }) then {
					_st = "Middle";
				} else {
					// Low-cover prone guard: stay crouched behind low cover/walls/crests where the prone muzzle is blocked.
					private _threatASL = [];
					if (!isNull _enemy) then {
						private _anchor = [_unit, _enemy] call bcombat_fnc_get_threat_anchor;
						if (_anchor select 0) then { _threatASL = _anchor select 1; };
					};
					if (_threatASL isEqualTo []) then {
						private _meta = _unit getVariable ["bcombat_cover_meta", []];
						if (
							count _meta >= 6
							&& { time - (_meta select 5) <= 20 }
							&& { (getPosASL _unit) distance2D (_meta select 0) <= 2.5 }
						) then {
							_threatASL = _meta select 4;
						};
					};

					private _proneClear = [_unit, _threatASL, (bcombat_stance_heights get "Down") select 0, _enemy, 2.5] call bcombat_fnc_muzzle_probe_clear;
					_st = ["Middle", "Down"] select _proneClear;
				};
			};
		};

		case (_time < _timeout_max): {
			_st = "Middle";
		};

		case (_time > _timeout_max): {
			_st = "Auto";
		};
	};

	if (bcombat_debug_enable && { 7 in bcombat_debug_levels }) then {
		private _msg = format [
			"bcombat_fnc_stance_set() - unit=%1, stance=%2 (is=%5), current h=%3, speed=%4",
			_unit,
			_st,
			((aimPos _unit) select 2) - ((getPosASL _unit) select 2),
			_speed,
			_stance
		];
		[_msg, 7] call bcombat_fnc_debug;
	};

	// Skip a redundant command. A different explicit posture still needs correcting while the body
	// has not left the wanted stance yet, for example prone units already rising to a crouch.
	if (!_haltReview && { _st == _stance && { toUpper (unitPos _unit) in [toUpper _st, "AUTO"] } }) then {
		_st = "";
	};

	_st
};
