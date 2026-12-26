// ----------------------------------------
// bCombat Library: predicates.sqf
// ----------------------------------------

bcombat_player_positions = [];

bcombat_player_positions_until = -1;

bcombat_fnc_get_player_positions = {
	if (time < bcombat_player_positions_until) exitWith {
		bcombat_player_positions
	};

	private _positions = if (!isMultiplayer) then {
		if (!isNull player && { !(player isKindOf "VirtualMan_F") }) then {
			[getPosASL player]
		} else {
			[]
		}
	} else {
		private _res = [];
		{
			if (!(_x isKindOf "VirtualMan_F")) then {
				_res pushBack (getPosASL _x);
			};
		} forEach allPlayers;
		_res
	};

	bcombat_player_positions = _positions;
	bcombat_player_positions_until = time + bcombat_features_clock;
	_positions
};

bcombat_fnc_is_near_player = {
	params ["_unit", "_distance"];

	if (_distance < 0) exitWith { true };

	private _unitPos = getPosASL _unit;
	private _distanceSqr = _distance * _distance;

	((call bcombat_fnc_get_player_positions) findIf {
		_unitPos distanceSqr _x < _distanceSqr
	}) >= 0
};

bcombat_fnc_is_in_detail_range = {
	params ["_unit"];

	if (bcombat_degradation_distance < 0) exitWith { true };

	private _cache = _unit getVariable "bcombat_degradation_cache";
	if (
		isNil "_cache"
		|| { time >= (_cache select 1) }
		|| { (_cache select 2) != bcombat_degradation_distance }
	) then {
		private _inRange = [_unit, bcombat_degradation_distance] call bcombat_fnc_is_near_player;
		_cache = [_inRange, time + bcombat_features_clock, bcombat_degradation_distance];
		_unit setVariable ["bcombat_degradation_cache", _cache];
	};

	_cache select 0
};

// A subordinate can have a stricter fire order than the group.
bcombat_fnc_may_open_fire = {
	params ["_unit"];
	combatMode (group _unit) in ["YELLOW", "RED"] && { unitCombatMode _unit in ["YELLOW", "RED"] }
};

// True when the mission has locked _unit's FIREWEAPON. bCombat's own line-of-fire lock does not count: its
// snapshot records that FIREWEAPON was enabled before bCombat took it; a mission lock under it records nothing.
// Is one of these AI features off by somebody else's hand? What a fire task or its pause has switched off for itself is no lock.
bcombat_fnc_feature_locked = {
	params ["_unit", "_features"];
	(_features findIf {
		private _feature = _x;
		!(_unit checkAIFeature _feature)
			&& { ["bcombat_task_ai_state", "bcombat_stop_ai_state"] findIf { _feature in ((_unit getVariable [_x, [[]]]) select 0) } < 0 }
	}) >= 0
};

bcombat_fnc_fire_locked_by_mission = {
	params ["_unit"];
	!(_unit checkAIFeature "FIREWEAPON")
		&& { !("FIREWEAPON" in ((_unit getVariable ["bcombat_lof_ai_state", [[]]]) select 0)) }
};

bcombat_fnc_is_player_led = {
	params [["_unit", objNull, [objNull]]];
	!isNull _unit && { isPlayer (leader _unit) }
};

// True while the squad's leader is dead and Arma has not named the next one. Until it does, the engine takes no doMove,
// doStop or doFollow for any of the men, and an order given then is lost for good (docs/research/leaderless_squad.md).
bcombat_fnc_is_leaderless = {
	params ["_unit"];
	private _leader = leader _unit;
	!isNull _leader && { !alive _leader }
};

// True when cover must do without orders, so that hops carry the soldier there and a speed cap holds him
// (bcombat_fnc_cover_lock). A squad under a player keeps its own rules, also while that player is dead. With driven movement
// off nothing can carry him, and his cover is given up as Arma loses its orders.
bcombat_fnc_cover_unled = {
	params ["_unit"];
	bcombat_allow_driven_movement && { bcombat_leaderless_cover > 0 } && { [_unit] call bcombat_fnc_is_leaderless } && { !([_unit] call bcombat_fnc_is_player_led) }
};

// True when bCombat may assign an enemy target (doTarget) to _unit.
// Player-led AI require bcombat_allow_player_group_targeting, must not be externally stopped/locked,
// and never overwrite an alive assignedTarget (respecting explicit player ~2 Target orders).
bcombat_fnc_can_auto_target = {
	params [["_unit", objNull, [objNull]]];

	if (!bcombat_allow_targeting || { isNull _unit }) exitWith { false };
	if ([_unit] call bcombat_fnc_is_player_led) exitWith {
		bcombat_allow_player_group_targeting
			&& { [_unit] call bcombat_fnc_can_reposition }
			&& { private _cur = assignedTarget _unit; isNull _cur || { !alive _cur } }
	};
	true
};

// True when the mission's allowed sides, groups and units (all empty means everyone) include _unit.
bcombat_fnc_in_allowed_lists = {
	params [["_unit", objNull, [objNull]]];

	(bcombat_allowed_sides isEqualTo [] && { bcombat_allowed_groups isEqualTo [] } && { bcombat_allowed_units isEqualTo [] })
		|| { side _unit in bcombat_allowed_sides }
		|| { group _unit in bcombat_allowed_groups }
		|| { _unit in bcombat_allowed_units }
};

// True when bCombat is switched on for _unit: the master toggle and the mission's allowed lists. Unlike
// unconsciousness, captivity or a PATH lock, leaving this scope is not something the unit returns from by
// itself, so anything bCombat still holds on the unit is released at once (task_rejoin).
bcombat_fnc_in_scope = {
	params [["_unit", objNull, [objNull]]];

	bcombat_enable && { [_unit] call bcombat_fnc_in_allowed_lists }
};

// bCombat is on, unit is man, alive, local, non-civilian, initialized, and on foot.
// _ignoreScope skips the master toggle and the allowed lists, for code that releases what bCombat still holds.
bcombat_fnc_is_active = {
	params [["_unit", objNull, [objNull]], ["_ignoreScope", false, [false]]];

	if (isNull _unit) exitWith { false };

	(_ignoreScope || { bcombat_enable })
		&& { alive _unit }
		&& { local _unit }
		&& { isNull objectParent _unit }
		&& { side _unit != civilian }
		&& { simulationEnabled _unit }
		&& { !isNil "bcombat_init_done" }
		&& { _unit getVariable ["bcombat_init_done", false] }
		&& { _unit isKindOf "CAManBase" }
		&& { _ignoreScope || { [_unit] call bcombat_fnc_in_allowed_lists } }
};

bcombat_fnc_is_ai_unit = {
	params [["_unit", objNull, [objNull]], ["_ignoreScope", false, [false]]];

	[_unit, _ignoreScope] call bcombat_fnc_is_active
		&& { !isPlayer _unit }
		&& { !captive _unit }
		&& { !fleeing _unit }
		&& { lifeState _unit != "INCAPACITATED" }
		&& { isNull (remoteControlled _unit) }
		&& { isNull (_unit getVariable ["BIS_fnc_moduleRemoteControl_owner", objNull]) }
};

// True when a mission owns the soldier's body: he is captive, or a script has locked his animation, as those that
// pose a prisoner, a medic or a guard do. bCombat then plays no animation on him. Scripted animations ignore the lock,
// so the engine would not stop one.
bcombat_fnc_body_claimed = {
	params [["_unit", objNull, [objNull]]];

	captive _unit || { !(_unit checkAIFeature "ANIM") }
};

// True while he is attached to something, as a carried or dragged man is, or Zeus has his body.
bcombat_fnc_body_taken = {
	params [["_unit", objNull, [objNull]]];

	!isNull attachedTo _unit || { !isNull (_unit getVariable ["BIS_fnc_moduleRemoteControl_owner", objNull]) }
};

// True when a soldier is physically and mission-script permitted to reposition.
bcombat_fnc_can_reposition = {
	params [["_unit", objNull, [objNull]]];

	!isNull _unit
		&& { canMove _unit }
		&& { !(stopped _unit) }
		&& { _unit checkAIFeature "PATH" }
		// A standing soldier under an animation lock does not walk on an order (VR probe).
		&& { _unit checkAIFeature "ANIM" }
		// A direct hop switches this off while it runs (lib/hop.sqf). A mission lock set during those few seconds
		// cannot be told from the hop's own, so the hop's restore lifts it, unless ANIM is locked too (lib/unit.sqf).
		&& { _unit checkAIFeature "MOVE" || { [_unit] call bcombat_fnc_hop_active } }
		&& { !(_unit getVariable ["bcombat_garrisoned", false]) }
		&& {
			currentCommand _unit != "STOP"
			|| { [_unit, "move"] call bcombat_fnc_owner_holds }
			|| { [_unit] call bcombat_fnc_is_stopped }
		}
		&& { getForcedSpeed _unit != 0 }
};

// Names the first check of is_ai_unit, then of can_reposition, that _unit fails, or "" when both pass. For the
// decision log only: the two predicates stay the source of truth, and anything not named here is reported by
// their generic fallbacks.
bcombat_fnc_describe_ineligibility = {
	params [["_unit", objNull, [objNull]], ["_ignoreScope", false, [false]]];

	switch (true) do {
		case (isNull _unit): { "no unit" };
		case (!alive _unit): { "dead" };
		case (!local _unit): { "remote" };
		case (!_ignoreScope && { !([_unit] call bcombat_fnc_in_scope) }): { "out of scope" };
		case (!isNull objectParent _unit): { "in a vehicle" };
		case (isPlayer _unit): { "player" };
		case (captive _unit): { "captive" };
		case (fleeing _unit): { "fleeing" };
		case (lifeState _unit == "INCAPACITATED"): { "unconscious" };
		case (
			!isNull (remoteControlled _unit)
			|| { !isNull (_unit getVariable ["BIS_fnc_moduleRemoteControl_owner", objNull]) }
		): { "remote controlled" };
		case (!([_unit, _ignoreScope] call bcombat_fnc_is_ai_unit)): { "not eligible" };
		case (!canMove _unit): { "cannot move" };
		case (stopped _unit): { "stopped" };
		case (!(_unit checkAIFeature "PATH")): { "PATH lock" };
		case (!(_unit checkAIFeature "ANIM")): { "ANIM lock" };
		case (!(_unit checkAIFeature "MOVE")): { "MOVE lock" };
		case (_unit getVariable ["bcombat_garrisoned", false]): { "garrisoned" };
		case (
			currentCommand _unit == "STOP"
			&& { !([_unit, "move"] call bcombat_fnc_owner_holds) }
			&& { !([_unit] call bcombat_fnc_is_stopped) }
		): { "foreign STOP" };
		case (getForcedSpeed _unit == 0): { "speed lock" };
		case (!([_unit] call bcombat_fnc_can_reposition)): { "cannot reposition" };
		default { "" };
	}
};

// True when a unit/leader is permitted to escalate behaviour (SAFE/AWARE -> COMBAT).
bcombat_fnc_can_escalate = {
	params [["_unit", objNull, [objNull]]];

	!isNull _unit
		&& { alive _unit }
		&& { !isPlayer _unit }
		&& { _unit checkAIFeature "AUTOCOMBAT" }
		&& { behaviour _unit != "CARELESS" }
};

bcombat_fnc_group_can_escalate = {
	params ["_grp"];

	local _grp && { [leader _grp] call bcombat_fnc_can_escalate }
};

bcombat_fnc_is_enemy = {
	params [["_unit1", objNull, [objNull]], ["_unit2", objNull, [objNull]]];

	if (isNull _unit1 || { isNull _unit2 }) exitWith { false };

	(side _unit1) getFriend (side _unit2) < 0.6
};

// True when the unit's group was told to ignore _target (`ignoreTarget`, 2.18). targetKnowledge carries the
// flag as its 8th element (VR probe, December 2026); the engine also drops the group's knowledge of it.
bcombat_fnc_is_target_ignored = {
	params [["_unit", objNull, [objNull]], ["_target", objNull, [objNull]]];
	if (isNull _unit || { isNull _target }) exitWith { false };
	(_unit targetKnowledge _target) param [7, false]
};

// Attribution is permission to veto a directed action, never evidence of a location.
bcombat_fnc_search_source_allowed = {
	params ["_unit", "_source"];
	!isNull _source && { alive _source } && { !captive _source }
		&& { [_unit, _source] call bcombat_fnc_is_enemy }
		&& { !([_unit, _source] call bcombat_fnc_is_target_ignored) }
};

bcombat_fnc_is_friendly = {
	params [["_unit1", objNull, [objNull]], ["_unit2", objNull, [objNull]]];

	if (isNull _unit1 || { isNull _unit2 }) exitWith { false };

	(side _unit1) getFriend (side _unit2) >= 0.6
};

bcombat_fnc_in_formation = {
	params [["_unit", objNull, [objNull]]];

	if (isNull _unit) exitWith { false };

	private _expos = expectedDestination _unit;
	if (_expos isEqualTo []) exitWith { false };

	private _cmd = currentCommand _unit;
	private _planMode = _expos select 1;

	_unit != leader _unit
		&& { _unit != formLeader _unit }
		&& { !(isPlayer _unit) }
		&& { !(stopped _unit) }
		&& { [_unit] call bcombat_fnc_is_active }
		&& { _cmd in ["", "MOVE"] }
		&& { _planMode in ["DoNotPlanFormation", "FORMATION PLANNED"] }
};

// A first STOP needs an order to return to. A MOVE before its plan settles, or an ATTACK over an unknown
// order, cannot supply one safely. There is no travel leg here to uncover it.
bcombat_fnc_cover_stay_free = {
	params ["_unit", "_order", ["_halt", false]];
	private _enabled = if (_halt) then { [_unit] call bcombat_fnc_halt_combat_allowed } else { bcombat_dev_body };
	if (!_enabled || { _halt && { [_unit] call bcombat_fnc_halt_on_march } }
		|| { !local group _unit } || { !([_unit] call bcombat_fnc_is_ai_unit) }
		|| { !([_unit, _order, true] call bcombat_fnc_order_intact) } || { !alive leader _unit }) exitWith { false };
	// A halted leader can return to his own slot. Never stop a private move to take a halt in place.
	if (currentCommand _unit == "") exitWith { _halt || { _unit != leader _unit } };
	if (currentCommand _unit != "MOVE") exitWith { false };
	if ([_unit] call bcombat_fnc_in_formation) exitWith { true };
	if (_halt) exitWith { false };
	(_order select 3) params [["_point", []], ["_mode", ""]];
	!(_mode in ["", "DoNotPlan", "DoNotPlanFormation"]) && { count _point >= 2 } && { (_point select [0, 2]) isNotEqualTo [0, 0] }
};

// [planned XY, matches the editable MOVE], or [] for incomparable plans.
// A direct follower can leave for cover at any time. Even alone, a self-led
// AI returns to the route on a match, including a coincident private Move.
bcombat_fnc_cover_waypoint_alignment = {
	params ["_unit", "_plan", ["_waypoint", []]];

	if ((_plan param [1, ""]) != "LEADER PLANNED" || { formLeader _unit != _unit } || { formationLeader _unit != _unit }
		|| { [_unit] call bcombat_fnc_is_player_led }) exitWith { [] };
	private _planned = _plan select 0;
	if (count _planned < 2) exitWith { [] };
	if (_waypoint isEqualTo []) then { _waypoint = group _unit call bcombat_fnc_group_get_waypoint; };
	_waypoint params ["_goal", "", "_kind"];
	private _matches = _kind == "MOVE" && { _planned distance2D _goal < 0.1 };
	[_planned select [0, 2], _matches]
};

// A Zeus-controlled reference can still be an AI-led group's leader or
// a member's movement anchor. This veto is only for discretionary time.
bcombat_fnc_cover_duty_ai = {
	params ["_unit"];
	!isPlayer _unit && { isNull (remoteControlled _unit) }
		&& { isNull (_unit getVariable ["BIS_fnc_moduleRemoteControl_owner", objNull]) }
};

// A discretionary delay needs more evidence than the fallback used to clear STOP.
// Take the snapshot before borrowing movement. Never infer a duty from STOP itself.
bcombat_fnc_cover_duty = {
	params ["_unit", "_shared"];
	private _group = group _unit;
	if (!local _group || { !([leader _unit] call bcombat_fnc_cover_duty_ai) }
		|| { !isNil { _unit getVariable "bcombat_search_move" } }
		|| { [_unit] call bcombat_fnc_owner_has_peek }) exitWith { [] };
	private _wp = _group call bcombat_fnc_group_get_waypoint;
	if ((_wp select 2) != "MOVE" && { _shared || { !(_wp select 3) } }) exitWith { [] };
	private _anchor = objNull;
	if (!_shared) then {
		if ([_unit] call bcombat_fnc_in_formation && { formationLeader _unit == formLeader _unit }) then {
			_anchor = formationLeader _unit;
		};
	};
	if (!_shared && { isNull _anchor || { !([_anchor] call bcombat_fnc_cover_duty_ai) } }) exitWith { [] };
	[_group, leader _unit, _anchor, _shared, currentWaypoint _group, count waypoints _group, _wp]
};

bcombat_fnc_cover_duty_intact = {
	params ["_unit", "_duty"];
	_duty params ["_group", "_leader", "_anchor", "_shared", "_index", "_count", "_wp"];
	local _group && { group _unit == _group } && { leader _unit == _leader }
		&& { alive _leader && { local _leader } && { [_leader] call bcombat_fnc_cover_duty_ai } }
		&& { _shared || { alive _anchor && { local _anchor } && { group _anchor == _group }
			&& { _anchor == _leader || { [_anchor] call bcombat_fnc_cover_duty_ai } } } }
		&& { currentWaypoint _group == _index && { count waypoints _group == _count } }
		&& { (_group call bcombat_fnc_group_get_waypoint) isEqualTo _wp }
};

// This permission belongs to an established body position only. A STOP
// retained for cleanup, a new order or a competing speed owner vetoes it.
bcombat_fnc_can_pause_attack = {
	params ["_unit", "_duty"];
	_duty params ["_group", "_leader", "_index", "_count", "_wp"];
	[_unit] call bcombat_fnc_is_ai_unit && { [_unit] call bcombat_fnc_cover_owns_stop }
		&& { [_unit] call bcombat_fnc_cover_at_hold }
		&& { local _group && { group _unit == _group && { leader _unit == _leader } } }
		&& { alive _leader && { local _leader } && { [_leader] call bcombat_fnc_cover_duty_ai } }
		&& { _unit == _leader || { bcombat_cover_mode == 1 } }
		&& { !([_unit] call bcombat_fnc_is_player_led) && { [_unit] call bcombat_fnc_may_open_fire } }
		&& { !([_unit] call bcombat_fnc_cover_moving) && { !([_unit] call bcombat_fnc_grenade_evading) } }
		&& { ([_unit, "retained", ""] call bcombat_fnc_cover_field) == "" }
		&& { bcombat_allow_cover && { [_unit] call bcombat_fnc_can_reposition } }
		&& { currentCommand _unit == "STOP" || { [_unit] call bcombat_fnc_in_engine_attack } }
		&& { !([_unit] call bcombat_fnc_has_task) || { ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire" } }
		&& { isNil { _unit getVariable "bcombat_stop_ai_state" } && { (_unit getVariable ["bcombat_lean", []]) isEqualTo [] } }
		&& { behaviour _unit == "COMBAT" && { [_unit] call bcombat_fnc_is_in_detail_range } }
		&& { currentWaypoint _group == _index && { count waypoints _group == _count } && { (_group call bcombat_fnc_group_get_waypoint) isEqualTo _wp } }
		&& { ["COVER","AUTOCOMBAT","SUPPRESSION","FIREWEAPON","TARGET","AUTOTARGET"] findIf { !(_unit checkAIFeature _x) } < 0 }
};

bcombat_fnc_can_extend_cover = {
	params ["_unit"];
	bcombat_allow_cover && { _unit == leader _unit || { bcombat_cover_mode == 1 } }
		&& { [_unit] call bcombat_fnc_is_ai_unit && { [_unit] call bcombat_fnc_can_reposition } }
		&& { currentCommand _unit == "STOP" && { [_unit] call bcombat_fnc_cover_owns_stop } }
		&& { [_unit] call bcombat_fnc_cover_at_hold }
		&& { !([_unit] call bcombat_fnc_cover_stop_pending) && { !([_unit] call bcombat_fnc_cover_moving) } }
		&& { !([_unit] call bcombat_fnc_has_task) && { !([_unit] call bcombat_fnc_is_stopped) } }
		&& { behaviour _unit == "COMBAT" && { getForcedSpeed _unit < 0 && { vectorMagnitude velocity _unit < 0.5 } } }
		&& { [_unit] call bcombat_fnc_is_in_detail_range && { [_unit] call bcombat_fnc_may_open_fire } }
		&& { !(_unit getVariable ["bcombat_lof_blocked", false]) && { time >= (_unit getVariable ["bcombat_lof_suppress_until", 0]) } }
		&& { (_unit getVariable ["bcombat_lean", []]) isEqualTo [] }
		&& { ["COVER","AUTOCOMBAT","SUPPRESSION","FIREWEAPON","TARGET","AUTOTARGET"] findIf { !(_unit checkAIFeature _x) } < 0 }
};

// A target assignment can outlast the opening. Keep a shooter on the
// sector until both recent personal sight and the perceived lane are gone.
bcombat_fnc_formation_engaged = {
	params ["_unit"];
	if (!isNull getAttackTarget _unit || { time - (_unit getVariable ["bcombat_fire_time", -1e6]) <= 3 }
		|| { !([_unit, bcombat_owner_prio_background, "fire"] call bcombat_fnc_owner_may_act) }) exitWith { true };
	private _target = assignedTarget _unit;
	if (isNull _target) exitWith { false };
	private _raw = _unit targetKnowledge _target;
	if ((_raw param [2, -1]) > 0 && { time - (_raw select 2) <= 3 }) exitWith { true };
	private _knowledge = [_raw, time] call bcombat_fnc_knowledge_from_raw;
	([_unit, _knowledge] call bcombat_fnc_anchor_from_knowledge) params ["_known", "_point"];
	!_known || { ([_unit, "VIEW", _target] checkVisibility [eyePos _unit, _point]) > bcombat_visibility_threshold }
};

// Renew only an existing native formation plan. A personal MOVE can have
// the same command and endpoint, and a waypoint edit can precede replanning.
bcombat_fnc_can_refresh_formation = {
	params [["_unit", objNull, [objNull]]];

	if (isNull _unit || { currentCommand _unit != "MOVE" }) exitWith { false };
	private _leader = leader _unit;
	if (_unit == _leader || { isNull _leader } || { !local group _unit }
		|| { formLeader _unit != _leader } || { formationLeader _unit != _leader }
		|| { currentCommand _leader != "MOVE" }
		|| { (_unit getVariable ["bcombat_suppression_level", 0]) > 25 }) exitWith { false };

	(expectedDestination _unit) params [["_slot", []], ["_mode", ""]];
	if (_mode != "FORMATION PLANNED" || { count _slot < 2 } || { _unit distance2D _slot <= 8 }) exitWith { false };
	if (([_unit, _leader] findIf {
		behaviour _x != "COMBAT" || { getForcedSpeed _x >= 0 } || { !(_x checkAIFeature "AUTOCOMBAT") }
			|| { !([_x] call bcombat_fnc_is_ai_unit) } || { !([_x] call bcombat_fnc_can_reposition) }
			|| { !([_x, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act) }
	}) >= 0) exitWith { false };

	private _plan = expectedDestination _leader;
	if ((_plan param [1, ""]) != "LEADER PLANNED") exitWith { false };
	(group _unit call bcombat_fnc_group_get_waypoint) params ["_goal", "_radius", "_kind"];
	if (_kind != "MOVE" || { _goal distance2D (_plan select 0) >= 3 }
		|| { _leader distance2D _goal <= (40 max _radius) }) exitWith { false };

	// Keep the moving leader's long leg through a bend. During a pause
	// or on a shorter leg require actual room ahead along this live route.
	private _long = vectorMagnitude velocity _leader > 1 && { _unit distance2D _slot > 20 };
	(_long || { (_unit distance2D _goal) - (_slot distance2D _goal) > 5 })
		&& { !([_unit] call bcombat_fnc_formation_engaged) }
};

bcombat_fnc_is_on_foot = {
	params [["_unit", objNull, [objNull]]];
	!isNull _unit && { isNull objectParent _unit } && { alive _unit } && { _unit isKindOf "CAManBase" }
};

// The commands an engine ATTACK reads as. Probe (December 2026, VR, bCombat off): while a subordinate
// reads one of these, doMove, doStop + doMove, commandMove, doFollow + doMove and setDestination do not move it and
// leave currentCommand on ATTACK; only moveTo and a direct hop (MOVE off) carry it somewhere.
// Only "ATTACK" has been seen in play. "ATTACK AND FIRE" stands in the 2.22 server's table of command names;
// "ATTACKFIRE" is the wiki's name and is not in that binary. Both stay: a name that never comes costs nothing.
bcombat_engine_attack_commands = ["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"];
// The commands that can lie under a hold at cover: its own STOP, and an engine ATTACK over it.
bcombat_engine_stop_attack_commands = ["STOP"] + bcombat_engine_attack_commands;

bcombat_fnc_in_engine_attack = {
	params [["_unit", objNull, [objNull]]];
	currentCommand _unit in bcombat_engine_attack_commands
};

// Only an AI-led reactive trip can interrupt engagement. TARGET and
// AUTOTARGET must have been free when this task borrowed them.
// _ownCap: also under the speed cap this task set itself, while it is still set.
bcombat_fnc_can_interrupt_attack = {
	params ["_unit", "_pos", ["_ownCap", false]];
	private _saved = (_unit getVariable ["bcombat_task_ai_state", [[]]]) select 0;
	private _waypoint = group _unit call bcombat_fnc_group_get_waypoint;
	private _leader = leader _unit;
	local group _unit && { [_unit] call bcombat_fnc_is_ai_unit }
		&& { alive _leader && { local _leader } && { [_leader] call bcombat_fnc_cover_duty_ai } }
		&& { _unit == _leader || { bcombat_cover_mode == 1 } }
		&& { !([_unit] call bcombat_fnc_is_player_led) && { [_unit] call bcombat_fnc_may_open_fire } }
		&& { [_unit, _pos, _waypoint] call bcombat_fnc_can_move_to_cover }
		&& { _waypoint select 3 || { (_waypoint select 2) in ["MOVE", "SAD", "DESTROY"] } }
		&& { [_unit] call bcombat_fnc_is_in_detail_range && { !([_unit] call bcombat_fnc_grenade_evading) } }
		&& { "TARGET" in _saved && { "AUTOTARGET" in _saved } }
		&& { ["AUTOCOMBAT", "SUPPRESSION", "FIREWEAPON"] findIf { !(_unit checkAIFeature _x) } < 0 }
		&& { getForcedSpeed _unit < 0 || { getForcedSpeed _unit == 20 && { [_unit] call bcombat_fnc_hop_active }
			&& { ((_unit getVariable ["bcombat_hop_ai_state", []]) param [2, -1]) == 20 } }
			|| { _ownCap && { getForcedSpeed _unit == ((_unit getVariable ["bcombat_task_ai_state", []]) param [2, -1]) } } }
};

bcombat_fnc_is_command_busy = {
	params [["_unit", objNull, [objNull]], ["_includeMove", false, [false]]];

	if (isNull _unit) exitWith { false };

	private _cmd = currentCommand _unit;
	if (_includeMove && { _cmd == "MOVE" }) exitWith { true };

	_cmd in ["HIDE", "HEAL", "HEAL SELF", "REPAIR", "REFUEL", "REARM", "SUPPORT", "GET IN", "GET OUT"]
};

// In a player's squad only our own STOP permits a routine. Never borrow an Engage over it.
bcombat_fnc_player_hold_free = {
	params ["_unit"];
	bcombat_dev_body && { bcombat_allow_player_group_cover } && { _unit != leader _unit }
		&& { currentCommand _unit == "STOP" } && { [_unit] call bcombat_fnc_cover_owns_stop }
		&& { !([_unit] call bcombat_fnc_cover_locked) }
};

// The blind exception below is for Arma's assignments. Keep a player's live target even out of sight.
bcombat_fnc_player_target_free = {
	params ["_unit", "_enemy"];
	private _given = assignedTarget _unit;
	isNull _given || { !alive _given } || { _given == _enemy }
};

// A STOP claim can coexist with ATTACK and with actual travel. A look
// borrows neither movement nor permission to interrupt a different target.
bcombat_fnc_may_raise_in_cover = {
	params ["_unit", "_enemy", ["_walking", false]];
	[_unit, _walking] call bcombat_fnc_raise_in_cover_free && { [_unit, _enemy] call bcombat_fnc_may_look_at }
};

// The half that asks about the target. A blind look (lib/blind_hold.sqf) was chosen because he does not see the target
// he was given, so while it runs another assignment does not end it.
bcombat_fnc_may_look_at = {
	params ["_unit", "_enemy", ["_blind", false]];
	private _assigned = assignedTarget _unit;
	private _focus = getAttackTarget _unit;
	if (bcombat_dev_body && { [_unit] call bcombat_fnc_is_player_led } && { !([_unit, _enemy] call bcombat_fnc_player_target_free) }) exitWith { false };
	(isNull _assigned || { _assigned == _enemy } || { _blind } || { [_unit, _enemy] call bcombat_fnc_blind_looking })
		&& { isNull _focus || { _focus == _enemy } || { _blind } || { [_unit, _enemy] call bcombat_fnc_blind_looking } }
		&& { alive _enemy && { [_unit, _enemy] call bcombat_fnc_is_enemy } }
		&& { !([_unit, _enemy] call bcombat_fnc_is_target_ignored) }
		&& { !([_unit, _enemy] call bcombat_fnc_lof_is_protected) }
};

// The same for a look at where an enemy was seen (docs/plans/look_on_memory.md). The enemy himself is not asked: he may be dead or
// gone, unknown to the soldier. The look may go on as long as the memory stands (bcombat_fnc_memory_known, bcombat_fnc_memory_death).
bcombat_fnc_may_look_memory = {
	params ["_unit", "_enemy", "_sighting"];
	if (!(call bcombat_fnc_look_memory_on) || { [_unit] call bcombat_fnc_is_player_led && { !([_unit, _enemy] call bcombat_fnc_player_target_free) } }) exitWith { false };
	([_unit, getPosASL _unit, true] call bcombat_fnc_memory_known) findIf { (_x select 0) == _enemy && { time - (_x select 1) > _sighting - 0.1 } } >= 0
};

// The half that asks about him, his hold and his orders.
bcombat_fnc_raise_in_cover_free = {
	params ["_unit", ["_walking", false]];
	private _hold = [_unit] call bcombat_fnc_cover_hold;
	bcombat_allow_initiative && { bcombat_allow_cover }
		&& { [_unit] call bcombat_fnc_is_ai_unit } && { local group _unit }
		&& { !([_unit] call bcombat_fnc_is_player_led) || { [_unit] call bcombat_fnc_player_hold_free } }
		&& { behaviour _unit == "COMBAT" }
		&& { currentCommand _unit in ["STOP", "ATTACK"] }
		&& { (_hold param [3, -1]) >= 0 && { time < (_hold select 4) || {
			currentCommand _unit == "STOP" && { [_unit, _hold] call bcombat_fnc_cover_extra_time }
		} } }
		&& { (_hold param [8, -1]) < 0 }
		&& { [_unit] call bcombat_fnc_cover_owns_stop }
		&& { [_unit] call bcombat_fnc_cover_at_hold }
		// Nobody safe to follow can prevent hand-back before the cap. The cap itself still stands.
		&& { bcombat_dev_body || { ([_unit, "retained", ""] call bcombat_fnc_cover_field) != "squad stopped" } }
		&& { _walking || { vectorMagnitude velocity _unit < 0.5 } }
		&& { [_unit] call bcombat_fnc_can_reposition }
		&& { [_unit] call bcombat_fnc_may_open_fire }
		&& { !([_unit] call bcombat_fnc_grenade_evading) }
		&& { _unit checkAIFeature "COVER" && { _unit checkAIFeature "FIREWEAPON" } }
		&& { _unit checkAIFeature "TARGET" }
		&& { _unit checkAIFeature "AUTOTARGET" || { "AUTOTARGET" in ((_unit getVariable ["bcombat_task_ai_state", [[]]]) select 0) } }
		&& { toUpper unitPos _unit in ["AUTO", toUpper (_unit getVariable ["bcombat_stance", ""])] }
};

// The leader's own STOP can make the squad look settled on an unfinished march.
bcombat_fnc_halt_on_march = {
	params ["_unit"];
	_unit == leader _unit && { ((group _unit call bcombat_fnc_group_get_waypoint) select 2) in ["MOVE", "SAD", "DESTROY"] }
};

// Keep the old defensive policy under hold fire, including the old threat clock.
bcombat_fnc_halt_combat_allowed = {
	params ["_unit"];
	bcombat_dev_cover && { bcombat_halt_combat } && { bcombat_allow_halt_cover }
		&& { bcombat_allow_player_group_halt_cover || { !([_unit] call bcombat_fnc_is_player_led) } }
		&& { [_unit] call bcombat_fnc_may_open_fire } && { !([_unit] call bcombat_fnc_fire_locked_by_mission) }
};

// Only borrow a free soldier. A private MOVE or a mission area stays
// with its issuer. An engine attack keeps Halt's normal slot and orders.
bcombat_fnc_own_halt_free = {
	params ["_unit"];
	bcombat_dev_cover && { bcombat_halt_own && { bcombat_allow_halt_cover } }
		&& { [_unit] call bcombat_fnc_is_ai_unit && { behaviour _unit == "COMBAT" } }
		&& { local group _unit && { !([_unit] call bcombat_fnc_is_player_led) } }
		&& { alive leader _unit && { local leader _unit } && { [leader _unit] call bcombat_fnc_cover_duty_ai } }
		&& { vectorMagnitude velocity _unit < 0.5 && { !([_unit] call bcombat_fnc_has_task) } }
		&& { currentCommand _unit == "" || { [_unit] call bcombat_fnc_in_formation } || { [_unit] call bcombat_fnc_in_engine_attack } }
		&& { ((group _unit call bcombat_fnc_group_get_waypoint) select 2) in ["", "MOVE"] }
		&& { getForcedSpeed _unit < 0 && { [_unit] call bcombat_fnc_can_move_to_cover } }
		&& { [_unit] call bcombat_fnc_is_in_detail_range }
};

// A low-level walk cannot rely on unitReady. An owned STOP is
// unready even at rest. Require a settled Halt without a movement duty.
bcombat_fnc_edge_permitted = {
	params ["_unit", "_enemy", "_hold"];
	private _leader = leader _unit;
	private _group = group _unit;
	private _epoch = [_unit] call bcombat_fnc_cover_halt_epoch;
	_epoch >= 0 && { bcombat_allow_halt_cover }
		&& { [_unit] call bcombat_fnc_cover_owns_stop && { currentCommand _unit == "STOP" } }
		&& { ([_unit] call bcombat_fnc_cover_hold) isEqualRef _hold }
		&& { (_hold param [4, -1]) > time && { (_hold param [8, -1]) < 0 } }
		&& { _hold select 6 == _enemy && { _hold select 2 isEqualTo [] } }
		&& { _hold select 0 == _leader && { alive _leader } && { local _leader } }
		&& { _unit == _leader || { bcombat_cover_mode == 1 && { [_leader] call bcombat_fnc_is_ai_unit } } }
		&& { (_group call bcombat_fnc_group_get_waypoint) select 3 }
		&& { ([_group] call bcombat_fnc_group_halt_state) isEqualTo [true, _epoch] }
		&& { [_unit] call bcombat_fnc_can_move_to_cover }
		&& { !([_unit] call bcombat_fnc_scout_active) && { !([_unit] call bcombat_fnc_hop_active) } }
		&& { !([_unit] call bcombat_fnc_cover_moving) }
		&& { _unit checkAIFeature "ANIM" && { _unit checkAIFeature "AUTOTARGET" } }
		&& { canFire _unit && { currentWeapon _unit == primaryWeapon _unit } && { _unit ammo currentWeapon _unit > 0 } }
		&& { !(_unit getVariable ["bcombat_lof_blocked", false]) }
		&& { time >= (_unit getVariable ["bcombat_lof_suppress_until", 0]) }
};

// True when a wound keeps _unit from a direct hop, before its start and while it runs. A hop plays the run of a man
// with sound legs, so it may not carry a soldier whom Arma lets limp: that begins at leg damage 0.5.
// Nothing else refuses him. Overall damage slows the run a hop plays as it slows Arma's own, a fifth
// at 0.97, and up to there he reached his cover in every lane and sooner than on foot (bench_wounded_hop).
bcombat_fnc_hop_wounded = {
	params ["_unit"];

	!canMove _unit
		|| { (_unit getHitPointDamage "hitLegs") >= 0.5 }
};

// A dry run can yield before the first animation request. Recheck these permissions at the
// actual handover as well. Returns [refusal] or ["", mission stance, weapon].
bcombat_fnc_hop_eligibility = {
	params ["_unit"];

	if (!bcombat_allow_driven_movement) exitWith { ["disabled"] };
	if (isNull _unit || { !local _unit }) exitWith { ["remote"] };
	if (!alive _unit) exitWith { ["dead"] };
	if !([_unit] call bcombat_fnc_is_ai_unit) exitWith { ["not eligible"] };
	if ([_unit] call bcombat_fnc_hop_active) exitWith { ["already hopping"] };
	if !(_unit checkAIFeature "ANIM") exitWith { ["animation locked"] };
	if !([_unit] call bcombat_fnc_can_reposition) exitWith { ["cannot reposition"] };
	if ([_unit] call bcombat_fnc_hop_wounded) exitWith { ["wounded"] };
	// Arma walks him upright and crouched. A driven run would not.
	if (isForcedWalk _unit) exitWith { ["forced walk"] };

	private _stance = toUpper (unitPos _unit);
	if (_stance == toUpper (_unit getVariable ["bcombat_stance", ""])) then { _stance = "AUTO"; };
	if (_stance == "DOWN") exitWith { ["mission stance"] };
	private _weapon = currentWeapon _unit;
	if (_weapon == "" || { !(_weapon in [primaryWeapon _unit, handgunWeapon _unit]) }) exitWith { ["weapon"] };
	// A ladder, action or mission animation owns the body.
	if !((toLowerANSI (animationState _unit) select [0, 4]) in ["amov", "aidl"]) exitWith { ["busy animation"] };
	["", _stance, _weapon]
};

// A moving soldier carries the old stride into the new animation. A sudden change of gait
// or direction can take him well outside the cleared lane. Leave the turn to the engine.
bcombat_fnc_hop_can_join = {
	params ["_unit", "_to", "_offset"];

	private _velocity = velocity _unit;
	private _speed = vectorMagnitude _velocity;
	if (_speed < bcombat_hop_moving_speed) exitWith { true };
	// Leave one second of travel for the old stride to blend into the run and brake.
	// On a shorter approach a sprint can carry the soldier through the stop.
	if (_offset != 0 || { _unit distance2D _to <= _speed }) exitWith { false };
	private _bearing = _unit getDir _to;
	// Estimate lateral travel through the turn as radius * (1 - cos angle). Allow a
	// wider turn at a jog than at a sprint. Check both facing and actual motion.
	private _alignment = cos (_bearing - getDir _unit) min cos (_bearing - ([0, 0, 0] getDir _velocity));
	private _radius = _speed / (bcombat_hop_turn_rate * pi / 180);
	_alignment >= 0.5 && { _radius * (1 - _alignment) <= 0.35 }
};

// May a hop to _toASL take a moving soldier over, that is stop him itself, turn him meanwhile and run?
// Only for a spot well beside or behind his motion. With the spot ahead Arma's own walk is there first, and
// bcombat_fnc_hop_can_join never admits a man this one admits. The stop was measured with the rifle raised, out of a run,
// and he has to be on his feet and in one posture. A man who lowers his rifle or walks stops too differently to say where.
// Without a leader the arrival's doStop is lost, so he is taken over only where the speed cap holds him instead.
// The ground of the stop is another question (bcombat_fnc_hop_stop_ground).
bcombat_fnc_hop_takeover_wanted = {
	params ["_unit", "_toASL"];

	if (!bcombat_hop_takeover) exitWith { false };
	private _velocity = velocity _unit;
	if (vectorMagnitude _velocity < bcombat_hop_moving_speed) exitWith { false };
	private _heading = [0, 0, 0] getDir _velocity;
	if (cos ((_unit getDir _toASL) - _heading) > cos bcombat_hop_takeover_bearing + 0.0001) exitWith { false };
	if (cos (getDir _unit - _heading) < 0.7) exitWith { false };
	if (currentWeapon _unit != primaryWeapon _unit) exitWith { false };
	private _anim = toLowerANSI (animationState _unit);
	if (_anim select [0, 5] != "amovp" || { _anim find "sraswrfl" < 0 } || { _anim find "ppne" >= 0 } || { _anim find "mwlk" >= 0 }) exitWith { false };
	// Upright at the tactical pace: Arma passes through it in the first moments of a run, and there one stop in thirteen
	// carried him out of the checked ground, by up to 1.25 m. Whoever keeps to that pace mostly has a speed cap.
	if (_anim find "percmtac" >= 0) exitWith { false };
	// "amovperc..._amovpknl...": on his way from one posture into another.
	private _into = _anim find "_amovp";
	if (_into >= 0 && { _anim select [4, 4] != _anim select [_into + 5, 4] }) exitWith { false };
	// A crouched man who is faster than his stride, or not yet as fast as a crouched sprint, is often getting up, which
	// nothing else shows. In the other strides a wound makes him slower.
	(getUnitMovesInfo _unit) params ["", "", "_cycle", "", "_travel"];
	private _more = if (_cycle > 0) then { vectorMagnitude _velocity - vectorMagnitude _travel / _cycle } else { 0 };
	if (_anim find "amovpknl" == 0 && { _more > 0.3 || { _more < -0.3 && { _anim find "meva" >= 0 } } }) exitWith { false };
	!([_unit] call bcombat_fnc_is_leaderless) || { [_unit] call bcombat_fnc_cover_unled }
};

// May _unit's first hop to cover start in the upright run? Only from standing upright with his rifle in
// hand, idle or not. The crouched run costs him half a second on the way down, and it is slower. One who is already on his
// way into another posture has paid for it.
bcombat_fnc_hop_upright_wanted = {
	params ["_unit"];

	if (!bcombat_hop_upright_start) exitWith { false };
	if (vectorMagnitude velocity _unit >= bcombat_hop_moving_speed || { currentWeapon _unit != primaryWeapon _unit }) exitWith { false };
	private _anim = toLowerANSI (animationState _unit);
	if !(_anim select [0, 8] in ["amovperc", "aidlperc"] && { _anim find "wrfl" >= 0 }) exitWith { false };
	private _into = _anim find "_amovp";
	_into < 0 || { _anim select [_into + 5, 4] == "perc" }
};

// True while his plan is the one of the doMove he got to _spot.
bcombat_fnc_hop_plan_on_spot = {
	params ["_unit", "_spot"];
	(expectedDestination _unit) params [["_pos", []], ["_mode", ""]];
	currentCommand _unit == "MOVE" && { _mode == "LEADER PLANNED" } && { count _pos >= 2 } && { _pos distance2D _spot <= 2 }
};

// True if a run that brakes for an order has the plan of its own doMove again: it was away for a moment, and nobody gave one.
bcombat_fnc_hop_plan_back = {
	params ["_unit", "_hop"];
	"ordered" in _hop && { [_unit, _hop get "ordered" select 0] call bcombat_fnc_hop_plan_on_spot }
};

// A hop temporarily has MOVE off. Check the order it inherited both in flight and after braking.
// A new engine ATTACK can stack over cover and the snapped doMove may finish planning during the hop.
bcombat_fnc_hop_order_replaced = {
	params ["_unit", "_hop"];

	if ([_unit] call bcombat_fnc_is_command_busy) exitWith { true };
	private _cmd = currentCommand _unit;
	// A run that began with a doMove to the spot. The plan of that move stands until somebody gives him another order.
	// It shows after two frames as a rule and up to twenty among houses, so half a second alone says nothing at a low frame rate.
	if ("ordered" in _hop) exitWith {
		private _ordered = _hop get "ordered";
		_ordered params ["_spot", "_seen"];
		if (_cmd == "STOP") exitWith { true };
		if (_cmd in bcombat_engine_attack_commands) exitWith { false };
		if ([_unit, _spot] call bcombat_fnc_hop_plan_on_spot) exitWith { _ordered set [1, true]; false };
		(expectedDestination _unit) params [["_pos", []], ["_mode", ""]];
		_seen || { _cmd == "MOVE" && { _mode == "LEADER PLANNED" } && { count _pos >= 2 } } || { time - (_hop get "start") > 0.5 && { diag_frameNo - (_hop get "startFrame") > 20 } }
	};
	private _preCmd = _hop get "preCmd";
	if (_cmd == "STOP" && { _preCmd != "STOP" }) exitWith { true };
	// The cover's own move is gone well before its end: doFollow, or whoever else took it away. With MOVE off the
	// engine plans nothing in its place, so no destination shows it (VR probe).
	if (
		_cmd in ["", "FOLLOW"] && { _preCmd == "MOVE" } && { (_hop get "ownMoveDest") isNotEqualTo [] }
		&& { _unit distance2D (_hop get "dest") > 3 }
	) exitWith { true };
	if (_cmd != "MOVE" && { _preCmd != "STOP" }) exitWith { false };
	(expectedDestination _unit) params [["_pos", []], ["_mode", ""]];
	if (_preCmd == "STOP" && { _mode == "FORMATION PLANNED" }) exitWith { true };
	if (_cmd != "MOVE") exitWith { false };
	if (_preCmd != "MOVE") exitWith { true };
	private _preDest = _hop get "preDest";
	private _ownMove = _hop get "ownMoveDest";
	_mode != "DoNotPlan" && { _preDest isNotEqualTo [] } && { _pos isNotEqualTo [] }
		&& { _pos distance2D _preDest > 2 }
		&& { _ownMove isEqualTo [] || { _pos distance2D _ownMove > 2 } }
};

// A background search has no authority to replace even an unsettled MOVE.
// A real formation follower can still accompany its leader. A DoNotPlan
// point with no command can be residue from an already completed order.
bcombat_fnc_search_order_free = {
	params ["_unit"];
	if ([_unit] call bcombat_fnc_in_formation) exitWith { true };
	currentCommand _unit == ""
		&& { ((expectedDestination _unit) param [1, ""]) in ["", "DoNotPlan"] }
		// An appended MOVE can reuse the completed index before the leader
		// reports a command. The group already owns that leader's travel.
		&& { _unit != leader _unit || { ((group _unit) call bcombat_fnc_group_get_waypoint) select 2 != "MOVE" } }
};

bcombat_fnc_can_search = {
	params ["_unit"];
	[_unit] call bcombat_fnc_is_ai_unit
		&& { local group _unit }
		&& { alive leader _unit }
		&& { !([_unit] call bcombat_fnc_is_player_led) }
		&& { [_unit] call bcombat_fnc_may_open_fire }
		&& { [_unit] call bcombat_fnc_search_order_free }
		&& { [_unit] call bcombat_fnc_can_reposition }
		&& { [_unit, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act }
};

// The original area never follows the rifleman. A transfer also needs a
// valid objective throughout the trip, including while the hop owns PATH.
bcombat_fnc_position_intact = {
	params ["_unit", "_episode", ["_firstLeg", false], ["_renew", false]];
	// A free Halt captures its duty on issue and its hold clock on arrival.
	!isNil "_episode" && { "duty" in _episode }
		&& { if ("limits" in _episode) then { _renew || { time < ((_episode get "limits") select 1) } } else {
			_firstLeg && { ([_unit] call bcombat_fnc_cover_halt_epoch) >= 0 }
		} }
		&& { [_unit, _episode get "duty"] call bcombat_fnc_cover_duty_intact }
		&& { !([_unit] call bcombat_fnc_is_player_led) }
		&& { _unit == leader _unit || { bcombat_cover_mode == 1 } }
		&& { bcombat_allow_initiative && { bcombat_allow_cover } }
		&& {
			private _epoch = [_unit] call bcombat_fnc_cover_halt_epoch;
			_epoch < 0 || { bcombat_allow_halt_cover && { ([group _unit] call bcombat_fnc_group_halt_state) isEqualTo [true, _epoch] } }
		}
};

// The hop handoff runs outside the travel script. Require the very same
// task and move claim before either can issue another leg. TARGET and
// AUTOTARGET are off under the travel task's own snapshot.
bcombat_fnc_position_travel_intact = {
	params ["_unit", "_target", "_pos", "_guard"];
	_guard params ["_handle", "_hold", "_firstLeg", "_from", "_building"];
	if (isNull _handle || { !([_unit] call bcombat_fnc_is_ai_unit) }
		|| { ((_unit getVariable ["bcombat_task", []]) param [0, scriptNull]) isNotEqualTo _handle }
		|| { !([_unit, "move"] call bcombat_fnc_owner_holds) }
		|| { ([_unit] call bcombat_fnc_cover_target) isNotEqualTo _pos }
		|| { !(([_unit] call bcombat_fnc_cover_hold) isEqualRef _hold) }) exitWith { false };
	private _episode = [_unit, "episode", createHashMap] call bcombat_fnc_cover_field;
	[_unit, _episode, _firstLeg] call bcombat_fnc_position_intact
		&& { [_unit] call bcombat_fnc_may_open_fire }
		&& { _unit checkAIFeature "AUTOCOMBAT" && { _unit checkAIFeature "FIREWEAPON" } && { _unit checkAIFeature "SUPPRESSION" } }
		&& { getForcedSpeed _unit < 0 || { getForcedSpeed _unit == 20 } }
		&& { _from distance2D _pos <= (bcombat_cover_radius select _building) }
		&& { _unit distance2D ((_episode get "area") select 0) <= ((selectMax bcombat_cover_radius) min 80) + 1 }
		&& { _unit distance2D _pos < (_from distance2D _pos) + 8 }
		&& { [_unit, _target] call bcombat_fnc_search_source_allowed }
};

// Only long outdoor trips were priced along a straight line. A building
// may require going around a wall to reach its entrance.
bcombat_fnc_position_diverted = {
	params ["_from", "_to", "_here"];
	private _line = _to vectorDiff _from;
	_line set [2, 0];
	private _length2 = _line vectorDotProduct _line;
	if (_length2 <= 100) exitWith { false };
	private _delta = _here vectorDiff _from;
	_delta set [2, 0];
	private _along = (((_delta vectorDotProduct _line) / _length2) max 0) min 1;
	_delta vectorDistance (_line vectorMultiply _along) > 5
};

// At launch the task has the registry slot but the old STOP still stands.
bcombat_fnc_position_permitted = {
	params ["_unit", "_target", "_episode", ["_pos", []]];
	private _hold = [_unit] call bcombat_fnc_cover_hold;
	[_unit, _episode] call bcombat_fnc_position_intact
		&& { (_hold param [4, -1]) > time && { (_hold param [8, -1]) < 0 } }
		&& { currentCommand _unit == "STOP" && { !([_unit] call bcombat_fnc_cover_stop_pending) } }
		&& { [_unit, _target] call bcombat_fnc_may_raise_in_cover }
		&& { [_unit, _pos] call bcombat_fnc_can_move_to_cover }
		&& { [_unit] call bcombat_fnc_is_in_detail_range }
		&& { (_unit getVariable ["bcombat_lean", []]) isEqualTo [] }
		&& { getForcedSpeed _unit < 0 && { !([_unit] call bcombat_fnc_scout_active) } }
		&& { ([_unit, "retained", ""] call bcombat_fnc_cover_field) == "" }
		&& { _unit checkAIFeature "SUPPRESSION" && { _unit checkAIFeature "AUTOCOMBAT" } }
		&& { canFire _unit && { currentWeapon _unit == primaryWeapon _unit && { _unit ammo currentWeapon _unit > 0 } } }
		&& { !(_unit getVariable ["bcombat_lof_blocked", false]) && { time >= (_unit getVariable ["bcombat_lof_suppress_until", 0]) } }
		&& { _unit inArea (_episode get "area") && { _pos isEqualTo [] || { _pos inArea (_episode get "area") } } }
};

// Only borrow a free soldier from a settled AI halt with no active
// mission waypoint. In particular an advancing formation is ineligible.
bcombat_fnc_position_free = {
	params ["_unit","_target"];
	bcombat_allow_halt_cover && { bcombat_allow_initiative && { bcombat_allow_cover } }
		&& { [_unit] call bcombat_fnc_is_ai_unit && { local group _unit } }
		&& { !([_unit] call bcombat_fnc_is_player_led) }
		&& { currentCommand _unit == "" && { unitReady _unit } }
		&& { [_unit] call bcombat_fnc_search_order_free }
		&& { ((group _unit) call bcombat_fnc_group_get_waypoint) select 3 }
		&& { _unit == leader _unit || { bcombat_cover_mode == 1 } }
		&& { getForcedSpeed _unit < 0 && { [_unit] call bcombat_fnc_can_move_to_cover } }
		&& { _unit checkAIFeature "AUTOCOMBAT" && { _unit checkAIFeature "SUPPRESSION" } }
		&& { _unit checkAIFeature "TARGET" && { _unit checkAIFeature "AUTOTARGET" } }
		&& { _unit checkAIFeature "FIREWEAPON" && { [_unit] call bcombat_fnc_may_open_fire } }
		&& { !([_unit] call bcombat_fnc_grenade_evading) && { !([_unit] call bcombat_fnc_scout_active) } }
		&& { !(_unit getVariable ["bcombat_lof_blocked",false]) && { time >= (_unit getVariable ["bcombat_lof_suppress_until",0]) } }
		&& { canFire _unit && { currentWeapon _unit == primaryWeapon _unit && { _unit ammo currentWeapon _unit > 0 } } }
		&& { isNull assignedTarget _unit || { assignedTarget _unit == _target } }
		&& { isNull getAttackTarget _unit || { getAttackTarget _unit == _target } }
		&& { alive _target && { [_unit,_target] call bcombat_fnc_is_enemy } }
		&& { !([_unit,_target] call bcombat_fnc_lof_is_protected) }
		&& { toUpper unitPos _unit in ["AUTO",toUpper (_unit getVariable ["bcombat_stance",""])] }
		&& { isNil { _unit getVariable "bcombat_cover_retry" } }
};

// Don't buy a trip which would immediately hit the hold's 80 m exit.
bcombat_fnc_position_cohesive = {
	params ["_unit","_point"];
	private _anchor = ([_unit] call bcombat_fnc_cover_hold) param [0,leader _unit];
	isNull _anchor || { _anchor == _unit || { _anchor distance2D _point <= 80 } }
};
