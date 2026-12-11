// ----------------------------------------
// bCombat Library: halt.sqf
// ----------------------------------------
// Halt posture (roadmap A5, the "no movement command" answer of §2.4): once a squad has halted in combat, each
// soldier that stands in the open takes a position in cover near its formation slot, facing the threat it perceives,
// and holds it until the squad moves on. The leader does the same around its own position. With
// bcombat_allow_player_group_halt_cover (roadmap A10, default off) a player's squad does too, once the player has stood a
// while; the player itself is never moved. This file only decides
// when and where: the move, the stop, the hold and the hand-back are the cover activity's (task_move_to_cover, the A8
// hold in lib/owner.sqf and task_rejoin), and a halt hold's own releases live in bcombat_fnc_cover_exit_reason.

// The leader must have stood still with nowhere to go this long (s) before the squad counts as halted.
bcombat_halt_settle = 3;
// A player leader (roadmap A10) must have stood this long (s), and its halt lasts until it has walked this far (m) from
// where it stood: unlike an AI leader's, a player's standing still says little, and it shifts about while it waits.
bcombat_halt_player_settle = 10;
bcombat_halt_player_break = 3;
// How far from its slot (m) a member may take cover, and the leader from where it stands (§2.4 rule 4).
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
// its slot is often looking elsewhere, so its knowledge of a still enemy ages well past A8's 10 s while in view.
bcombat_halt_threat_fresh = 30;
// Longest halt hold (s), for a member and for the leader. The squad is halted anyway, unlike under A8's 30 s cap, and
// a member that reached the cap would only walk out to its slot and take the same cover again. The leader's is
// shorter: while it holds, its squad counts as halted, so its cap is the backstop for a halt that ended in a way the
// halt state cannot see (verify: whether a waypoint's timeout runs while its leader holds under STOP).
bcombat_halt_hold_max = [300, 120];
// A halt hold's threat counts as lost after this long (s) without a sighting or being endangered by it: at least
// bcombat_halt_threat_fresh more than the move asked, so a hold does not end as soon as it starts.
bcombat_halt_threat_memory = 60;

// The maintenance tick asks this for every local AI soldier in COMBAT, after the combat actions and before the
// initiative layer. Returns "move" when it started a cover move, else "".
// In a player's squad (roadmap A10) the player's orders lead: a soldier with an order of its own keeps it (below, and
// can_move_to_cover's player-led rules: no STOP, no Move to a post, no busy order), and a new order ends its hold
// (the CommandChanged release). It needs bcombat_allow_player_group_cover as well, as player-led cover always does.
bcombat_fnc_halt_try = {
	params [["_unit", objNull, [objNull]], ["_enemy", objNull, [objNull]], ["_holdingCover", false, [false]]];

	if (!bcombat_allow_halt_cover || { _holdingCover } || { time < (_unit getVariable ["bcombat_halt_next", -1]) }) exitWith { "" };
	// Busy, ordered, moving or under fire: something else owns the soldier. Under fire that is evasive cover.
	if !(
		[_unit] call bcombat_fnc_is_ai_unit
		&& { behaviour _unit == "COMBAT" }
		&& { bcombat_allow_player_group_halt_cover || { !([_unit] call bcombat_fnc_is_player_led) } }
		&& { !([_unit] call bcombat_fnc_has_task) }
		&& { [_unit, bcombat_task_prio_initiative, "move"] call bcombat_fnc_owner_may_act }
		&& { vectorMagnitude (velocity _unit) < 0.5 }
		&& { (_unit getVariable ["bcombat_suppression_level", 0]) <= 25 }
		&& { time - (_unit getVariable ["bcombat_suppression_time", -1e6]) >= 2 }
		&& { [_unit] call bcombat_fnc_is_in_detail_range }
	) exitWith { "" };

	private _grp = group _unit;
	// Orders > formation > initiative: a member with an order of its own (a doMove, a STOP) keeps it. One with no
	// command follows its formation, whether or not the engine is planning a step to its slot just now.
	// Roadmap A12: an engine ATTACK that has left the member standing (still, above) in a halted squad is a stalled
	// attack, not an order to stand in the open; the cover move leaves the ATTACK underneath, and it resumes after. That
	// holds in a player's squad too, where the ATTACK may be the player's Engage order: cover goes first.
	// A player's squad: never its leader (bCombat does not move the player; with a real player is_ai_unit says so too).
	if !(
		(_unit == leader _grp && { !([_unit] call bcombat_fnc_is_player_led) })
		|| { bcombat_cover_mode == 1 && { currentCommand _unit == "" || { [_unit] call bcombat_fnc_in_formation } || { [_unit] call bcombat_fnc_in_engine_attack } } }
	) exitWith { "" };
	([_grp] call bcombat_fnc_group_halt_state) params ["_halted", "_epoch"];
	if (!_halted || { !([_unit] call bcombat_fnc_can_move_to_cover) }) exitWith { "" };

	// The nearest enemy the soldier perceives (the tick's findNearestEnemy), fresh and placeable, since the spot is
	// chosen against it.
	private _threat = _enemy;
	if (isNull _threat || { !alive _threat } || { !([_unit, _threat] call bcombat_fnc_is_enemy) }) exitWith { "" };
	([_unit, _threat] call bcombat_fnc_get_target_knowledge) params ["_known", "_age"];
	if (!_known || { _age < 0 } || { _age >= bcombat_halt_threat_fresh }) exitWith { "" };
	([_unit, _threat] call bcombat_fnc_get_threat_anchor) params ["_hasAnchor", "_threatASL"];
	if (!_hasAnchor) exitWith { "" };
	private _dist = (getPosASL _unit) distance2D _threatASL;
	if (_dist < bcombat_halt_min_distance || { _dist > ([_unit] call bcombat_fnc_weapon_max_range) }) exitWith { "" };

	private _area = [_unit, "hold"] call bcombat_fnc_leash_area;
	if (_area isEqualTo []) exitWith { "" };
	private _gap = _unit distance2D (_area select 0);
	if (_gap > (_area select 1)) exitWith { "" };
	_unit setVariable ["bcombat_halt_next", time + bcombat_halt_retry];
	// Objects are found by their centre, so search a few metres past the reach: a wall whose middle is farther off can
	// still have its lee inside the leash. The leash filters the spots themselves.
	private _reach = ((_gap + (_area select 1)) min bcombat_halt_max_travel) + 5;
	// A spot to fire from means nothing to a soldier that may not fire: it takes the most protected one.
	private _intent = ["evade", "hold"] select (
		[_unit] call bcombat_fnc_may_open_fire && { !([_unit] call bcombat_fnc_fire_locked_by_mission) }
	);
	// Nothing when the soldier is in cover against the threat already, wherever the engine's formation put it.
	private _cover = [_unit, _threat, [_reach, _reach], _area, [], _intent] call bcombat_fnc_find_cover_pos;
	// The leash keeps the spot near the slot; a mission's HOLD, GUARD or SENTRY area bounds it as well.
	if (
		isNil "_cover"
		|| { _unit distance2D (_cover select 0) > bcombat_halt_max_travel }
		|| { _unit distance2D (_cover select 0) < bcombat_halt_min_travel }
		|| { !([_unit, _cover select 0] call bcombat_fnc_can_move_to_cover) }
	) exitWith {
		[{ format ["A5 halt no move unit=%1 threat=%2 reach=%3", _unit, _threat, round _reach] }, 4] call bcombat_fnc_debug;
		""
	};
	if !([_unit, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_initiative, [_cover, _threat, "halt", _epoch]] call bcombat_fnc_task_set) exitWith { "" };
	[_unit, _cover select 0, [25, 45] select ((_cover select 2) == 1)] call bcombat_fnc_cover_blacklist_add;
	"move"
};
