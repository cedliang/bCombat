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

// Called before searching and again before committing a scheduled search.
// A new task, fire or mission order can arrive during the geometry work.
bcombat_fnc_halt_block = {
	params ["_unit"];
	if (!bcombat_allow_halt_cover || { !([_unit] call bcombat_fnc_is_ai_unit) } || { behaviour _unit != "COMBAT" }) exitWith { "ineligible" };
	if (!bcombat_allow_player_group_halt_cover && { [_unit] call bcombat_fnc_is_player_led }) exitWith { "player setting" };
	if ([_unit] call bcombat_fnc_has_task || { !([_unit, bcombat_task_prio_initiative, "move"] call bcombat_fnc_owner_may_act) }) exitWith { "busy" };
	if (vectorMagnitude (velocity _unit) >= 0.5) exitWith { "moving" };
	if ((_unit getVariable ["bcombat_suppression_level", 0]) > 25 || { time - (_unit getVariable ["bcombat_suppression_time", -1e6]) < 2 }) exitWith { "under fire" };
	if !([_unit] call bcombat_fnc_is_in_detail_range) exitWith { "outside detail" };

	// Orders precede formation. A stationary engine ATTACK may still seek
	// cover, including a player's Engage. The executor keeps that order.
	if (_unit == leader _unit && { !([_unit] call bcombat_fnc_is_player_led) }) exitWith { "" };
	if (bcombat_cover_mode == 1 && { currentCommand _unit == "" || { [_unit] call bcombat_fnc_in_formation } || { [_unit] call bcombat_fnc_in_engine_attack } }) exitWith { "" };
	"ordered"
};

// Maintenance asks after combat actions and before initiative. "move" means
// admission only. An unclaimed soldier can still act or receive a new order.
bcombat_fnc_halt_try = {
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]], ["_holdingCover", false, [false]], ["_decision", createHashMap]];

	if (!bcombat_allow_halt_cover || { _holdingCover } || { time < (_unit getVariable ["bcombat_halt_next", -1]) }) exitWith { "" };
	if (([_unit] call bcombat_fnc_halt_block) != "") exitWith { "" };
	private _grp = group _unit;
	([_grp] call bcombat_fnc_group_halt_state) params ["_halted", "_epoch"];
	if (!_halted || { !([_unit] call bcombat_fnc_can_move_to_cover) }) exitWith { "" };

	// One sample dates the ordinary defensive anchor and the distinct personal
	// sight evidence. A recent danger timestamp cannot refresh a sighting.
	private _threat = _enemy;
	if (isNull _threat || { !alive _threat } || { !([_unit, _threat] call bcombat_fnc_is_enemy) }) exitWith { "" };
	private _order = [_unit] call bcombat_fnc_order_snapshot;
	private _now = time;
	private _propose = "options" in _decision;
	private _raw = if (_propose) then { _decision get "raw" } else { _unit targetKnowledge _threat };
	private _knowledge = [_raw, _now] call bcombat_fnc_knowledge_from_raw;
	_knowledge params ["_known", "_age"];
	if (!_known || { _age < 0 } || { _age >= bcombat_halt_threat_fresh }) exitWith { "" };
	private _anchor = [_unit, _knowledge] call bcombat_fnc_anchor_from_knowledge;
	if (_propose) then { _anchor set [1,_decision get "point"]; };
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
	if (isNil "_cover") exitWith {
		[{ format ["halt no move unit=%1 threat=%2 reach=%3 close=%4", _unit, _threat, _reach, _here] }, 4] call bcombat_fnc_debug;
		""
	};

	if (_propose) exitWith {
		private _pos = _cover select 0;
		private _metres = _unit distance2D _pos;
		if (_metres >= bcombat_halt_min_travel && { _metres <= bcombat_halt_max_travel }
			&& { _metres <= (bcombat_cover_radius select ((_cover select 2) == 1)) }
			&& { [_unit,_pos] call bcombat_fnc_can_move_to_cover }) then {
			[_decision,"halt",_cover,_epoch] call bcombat_fnc_voluntary_shelter;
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
			case (([_grp] call bcombat_fnc_group_halt_state) isNotEqualTo [true, _epoch]): { "halt ended" };
			case (!alive _threat || { !([_unit, _threat] call bcombat_fnc_is_enemy) } || { time - _now + _age >= bcombat_halt_threat_fresh }
				|| { time != _now && { (_unit findNearestEnemy _unit) != _threat } }): { "threat changed" };
			case (_travel > bcombat_halt_max_travel || { _travel < bcombat_halt_min_travel }): { "travel" };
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
