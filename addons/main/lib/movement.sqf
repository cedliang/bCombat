// ----------------------------------------
// bCombat Library: movement.sqf
// ----------------------------------------

// [muzzle height, eye height] above the floor per bCombat stance, for "can this soldier fire over its cover"
// probes. Measured in VR for a rifleman (B_Soldier_F, MX): FiredMan projectiles spawn 0.27 / 0.92 / 1.40 m
// up and eyePos sits at 0.38 / 1.05 / 1.53 m. The muzzle values keep a 0.1 m margin, so a round that would
// graze the top of the cover does not count as a clear shot.
bcombat_stance_heights = createHashMapFromArray [
	["Down", [0.17, 0.38]],
	["Middle", [0.82, 1.05]],
	["Up", [1.30, 1.53]]
];

bcombat_fnc_stance_get = {
	params [["_unit", objNull, [objNull]]];

	private _ret = "Up";
	switch (stance _unit) do {
		case "CROUCH": { _ret = "Middle"; };
		case "PRONE": { _ret = "Down"; };
	};

	_ret
};

bcombat_fnc_is_stopped = {
	params ["_unit"];

	if (isNull _unit) exitWith { false };

	// The fire task's pause is bCombat's only stop.
	_unit getVariable ["bcombat_fire_stopped", false] && { [_unit] call bcombat_fnc_has_task }
};

bcombat_fnc_fast_move = {
	params [["_unit", objNull, [objNull]]];

	if !([_unit] call bcombat_fnc_is_ai_unit) exitWith {};
	if !([_unit] call bcombat_fnc_can_reposition) exitWith {};

	if (
		behaviour _unit == "COMBAT"
		&& { currentCommand _unit == "MOVE" }
		&& { [_unit, bcombat_owner_prio_background, "stance"] call bcombat_fnc_owner_may_act }
		&& { (_unit getVariable ["bcombat_suppression_level", 0]) <= 25 }
	) then {
		private _dest = expectedDestination _unit;
		if (_dest isNotEqualTo []) then {
			private _destDist = _unit distance (_dest select 0);
			if (_destDist > 50 && { _destDist < 1000 }) then {
				if (
					(_unit getVariable ["bcombat_stance", ""]) == "Down"
					&& { time > (_unit getVariable ["bcombat_suppression_timeout_min", 0]) }
				) then {
					_unit setUnitPosWeak "AUTO";
					_unit setVariable ["bcombat_stance", nil];
				};
			};
		};
	};
};

bcombat_fnc_move_team = {
	if (canSuspend) exitWith { [bcombat_fnc_move_team, _this] call CBA_fnc_directCall };
	params ["_unit", "_pos", ["_enemy", objNull], ["_order", []], ["_seen", -1]];
	if (_order isEqualTo [] || { count _pos < 2 }) exitWith {};

	// Group command handlers can run inside doMove. Check each follower again afterwards.
	private _followers = [];
	{
		if (_x != _unit && { formLeader _x == _unit } && { [_x] call bcombat_fnc_in_formation }
			&& { [_x] call bcombat_fnc_can_search }) then {
			_followers pushBack [_x, [_x] call bcombat_fnc_order_snapshot];
		};
	} forEach units group _unit;

	private _sight = _unit getVariable ["bcombat_last_sight", []];
	if (_seen != (_sight param [2, -1]) || { [_unit, _enemy, _sight, time] call bcombat_fnc_chase_point isNotEqualTo _pos }) exitWith {};
	if !([_unit, _order, true] call bcombat_fnc_order_intact
		&& { [_unit, _enemy] call bcombat_fnc_chase_allowed }
		&& { _unit findNearestEnemy _unit == _enemy }
		&& { [_unit, _pos] call bcombat_fnc_can_chase_pos }
		&& { !([_unit, _enemy] call bcombat_fnc_is_visible) }) exitWith {};
	private _raw = _unit targetKnowledge _enemy;
	if (_raw param [7, true] || { !((_raw select 0) || { _raw select 1 }) }) exitWith {
		[_unit] call bcombat_fnc_reset_sight;
	};
	// CommandChanged may run synchronously. Spend the sight before issuing.
	_sight set [5, true];
	if (_unit distance2D _pos <= 2) exitWith {};
	[_unit, _pos, "chase", _enemy, _seen] call bcombat_fnc_search_move;
	_unit setVariable ["bcombat_debug_last_move", ["chase", time]];
	{
		_x params ["_follower", "_before"];
		if (currentCommand _unit == "STOP" || { !local _unit } || { !alive _unit }) exitWith {};
		// Arma can change formLeader inside the initiator's doMove even
		// when the follower still has exactly the same formation order.
		if (group _follower == group _unit
			&& { [_follower, _before, true] call bcombat_fnc_order_intact }
			&& { [_follower] call bcombat_fnc_in_formation }
			&& { [_follower] call bcombat_fnc_can_search }) then {
			_follower doFollow _unit;
			_follower setVariable ["bcombat_debug_last_move", ["follow chase", time]];
		};
	} forEach _followers;
};

// Ends the fire task's pause: restores the speed and TARGET it saved, and sends an overwatch member back to
// formation.
bcombat_fnc_stop_clear = {
	if (canSuspend) exitWith { [bcombat_fnc_stop_clear, _this] call CBA_fnc_directCall };
	params ["_unit"];

	if (isNull _unit) exitWith {};

	private _wasOverwatch = _unit getVariable ["bcombat_stop_overwatch", false];
	_unit setVariable ["bcombat_stop_overwatch", nil];

	[_unit, "bcombat_stop_ai_state"] call bcombat_fnc_restore_ai_state;
	if (_wasOverwatch && { [_unit] call bcombat_fnc_is_ai_unit } && { !([_unit, "move"] call bcombat_fnc_owner_holds) }) then {
		private _target = [_unit, formationLeader _unit] call bcombat_fnc_cover_handback_target;
		if (!isNull _target) then {
			_unit doFollow _target;
		};
	};
};

// Whether _unit has somewhere to go, so that a fire pause would hold it back. It is moving, or the
// engine has planned it a destination more than 5 m away: its formation slot as the squad walks on, a waypoint or an
// order. A member waiting for its formation reads its slot 0-2 m away, and a soldier in an engine attack reads a
// destination 0 m away, so neither counts (VR probe).
bcombat_fnc_is_on_the_move = {
	params [["_unit", objNull, [objNull]]];

	if (isNull _unit || { !isNull objectParent _unit }) exitWith { false };
	if (vectorMagnitude (velocity _unit) >= 1) exitWith { true };
	(expectedDestination _unit) params [["_dest", []], ["_mode", ""]];
	_mode in ["LEADER PLANNED", "LEADER DIRECT", "FORMATION PLANNED"]
		&& { _dest isEqualType [] }
		&& { count _dest >= 2 }
		&& { (_dest select [0, 2]) isNotEqualTo [0, 0] }
		&& { _unit distance2D _dest > 5 }
};

bcombat_fnc_unit_get_destination = {
	private _unit = if (_this isEqualType []) then { _this param [0, objNull, [objNull]] } else { _this };
	if (isNull _unit) exitWith { [[], 0] };

	private _expDest = expectedDestination _unit;
	if (_expDest isEqualTo []) exitWith { [[], 0] };

	private _pos = _expDest select 0;
	private _distance = _unit distance _pos;
	if (_distance > 99999) then { _distance = 0; };

	[_pos, _distance]
};

bcombat_fnc_unit_can_inspect_pos = {
	params [
		["_unit", objNull, [objNull]],
		["_pos", [], [[]]],
		["_wpdata", [], [[]]],
		["_waypointlessRadius", bcombat_investigate_max_distance, [0]]
	];

	if (isNull _unit || { count _pos < 2 }) exitWith { false };

	if (_wpdata isEqualTo []) then {
		_wpdata = (group _unit) call bcombat_fnc_group_get_waypoint;
	};
	_wpdata params ["_wpPos", "_wpRadius", "_wpType", "_done"];
	if (combatMode (group _unit) in ["GREEN", "BLUE"]) exitWith { false };
	if (_done) exitWith {
		bcombat_allow_waypointless_pursuit && { _unit distance2D _pos <= _waypointlessRadius }
	};

	if !(_wpType in ["MOVE", "SAD", "DESTROY"]) exitWith { false };
	if (_wpRadius > 0) exitWith { _pos distance2D _wpPos <= _wpRadius };

	private _range = bcombat_targeting_max_distance select (combatMode _unit == "RED");
	_pos distance2D _wpPos <= _range
		|| { _unit distance2D _pos <= _range && { (_pos distance2D _wpPos) <= ((_unit distance2D _wpPos) + 50) } }
};

bcombat_fnc_group_get_waypoint = {
	private _grp = if (_this isEqualType []) then { _this param [0, grpNull, [grpNull]] } else { _this };
	if (isNull _grp) exitWith { [[0, 0, 0], 0, "", true] };

	private _wps = waypoints _grp;
	private _n = currentWaypoint _grp;
	if (_n < 0 || { _n >= count _wps }) exitWith { [[0, 0, 0], 0, "", true] };
	private _wp = [_grp, _n];
	private _type = waypointType _wp;
	[waypointPosition _wp, waypointCompletionRadius _wp, _type, _type == ""]
};

// The area a soldier may reposition into for _intent, in inArea form, or [] for no bound beyond the caller's own
// search radius (one leash for every reposition: orders, then the formation slot or waypoint area, then initiative).
// - "hold" (the halt posture, lib/halt.sqf): around the soldier's formation slot, or the leader's own position, so the
//   squad keeps its shape and the way back is a few metres. The mission's waypoint area still bounds the spot through
//   can_move_to_cover.
// - "evade" and "fight": the mission's HOLD/SENTRY/GUARD waypoint area, except for a player-led soldier, whose
//   player's orders bound it instead.
bcombat_fnc_leash_area = {
	params [["_unit", objNull, [objNull]], ["_intent", "evade", [""]]];

	if (_intent == "hold") exitWith {
		private _isLeader = _unit == leader _unit;
		// A member following its formation reads its slot here (VR probe); a leader is its own slot. So is a member an
		// engine ATTACK took out of its slot: the attack put it where it stands.
		private _center = if (_isLeader || { [_unit] call bcombat_fnc_in_engine_attack }) then { getPosATL _unit } else { formationPosition _unit };
		// No slot for a moment (formationPosition is [] while the group is torn down or regrouped): no area.
		if (_center isEqualTo []) exitWith { [] };
		private _bound = bcombat_halt_radius select _isLeader;
		[_center, _bound, _bound, 0, false]
	};
	if ([_unit] call bcombat_fnc_is_player_led) exitWith { [] };
	((group _unit) call bcombat_fnc_group_get_waypoint) params ["_wpPos", "_radius", "_type"];
	if !(_type in ["HOLD", "SENTRY", "GUARD"]) exitWith { [] };
	private _bound = if (_radius > 0) then { _radius } else { (bcombat_cover_radius select 0) max (bcombat_cover_radius select 1) };
	[_wpPos, _bound, _bound, 0, false]
};

// The formation slot a cover search under fire should stay near (bcombat_cover_slot_weight), or [] for
// none: an AI-led member following its formation. A leader has no slot, a member with an order of its own is bounded
// by that order, and a player's soldiers by the player's orders. formationPosition is [] (or the origin) for a moment
// while the group is torn down or regrouped.
bcombat_fnc_cover_slot_anchor = {
	params [["_unit", objNull, [objNull]]];

	if (
		isNull _unit
		|| { _unit == leader _unit }
		|| { [_unit] call bcombat_fnc_is_player_led }
		|| { currentCommand _unit != "" && { !([_unit] call bcombat_fnc_in_formation) } }
	) exitWith { [] };
	private _slot = formationPosition _unit;
	if (count _slot < 2 || { (_slot select [0, 2]) isEqualTo [0, 0] }) exitWith { [] };
	_slot
};

// Where a soldier under fire is still bound to go, for the cover-ahead preference (bcombat_cover_route_weight), as
// [point AGL, "leader" or "follower"], or [] for none. Only an AI-led squad on a Move waypoint that its leader is
// actually walking: his own command is MOVE and Arma plans the leg to that waypoint (LEADER PLANNED within 3 m of
// it), so a mission doMove, a doStop, a HOLD or GUARD point or a player's order gives no duty. The leader is bound
// to the head of his squad on the way to the waypoint. A member following his formation is bound to his place in
// it, and only while that place lies nearer the waypoint than he does: it keeps him with the squad, and a member
// already ahead of his place gets no pull forward. Reads the soldier's own group only.
bcombat_cover_route_lead = 20;
bcombat_fnc_cover_route_duty = {
	params [["_unit", objNull, [objNull]]];

	if (!bcombat_allow_cover_ahead || { isNull _unit } || { [_unit] call bcombat_fnc_is_player_led }) exitWith { [] };
	private _leader = leader _unit;
	if (isNull _leader || { !alive _leader } || { !local _leader } || { isPlayer _leader }) exitWith { [] };
	((group _unit) call bcombat_fnc_group_get_waypoint) params ["_wpPos", "", "_type", "_done"];
	if (_done || { _type != "MOVE" }) exitWith { [] };
	if (currentCommand _leader != "MOVE") exitWith { [] };
	(expectedDestination _leader) params [["_plan", []], ["_mode", ""]];
	if (_mode != "LEADER PLANNED" || { count _plan < 2 } || { _plan distance2D _wpPos > 3 }) exitWith { [] };
	if (_unit == _leader) exitWith {
		// The head of his squad, not the waypoint itself: a point bcombat_cover_route_lead metres from the middle of
		// his men toward the waypoint, so cover ahead cannot carry him away from them.
		private _men = (units _unit) select { _x != _unit && { alive _x } && { isNull objectParent _x } };
		private _middle = getPosATL _unit;
		if (_men isNotEqualTo []) then {
			_middle = [0, 0, 0];
			{ _middle = _middle vectorAdd (getPosATL _x); } forEach _men;
			_middle = _middle vectorMultiply (1 / count _men);
		};
		private _way = _wpPos vectorDiff _middle;
		_way set [2, 0];
		private _reach = (vectorMagnitude _way) min bcombat_cover_route_lead;
		private _head = if (_reach < 0.5) then { +_wpPos } else { _middle vectorAdd ((vectorNormalized _way) vectorMultiply _reach) };
		_head set [2, 0];
		[_head, "leader"]
	};
	if !([_unit] call bcombat_fnc_in_formation) exitWith { [] };
	private _slot = formationPosition _unit;
	if (count _slot < 2 || { (_slot select [0, 2]) isEqualTo [0, 0] }) exitWith { [] };
	if (_slot distance2D _wpPos >= (_unit distance2D _wpPos) - 1) exitWith { [] };
	[_slot, "follower"]
};

// Whether _grp has halted, as [halted, epoch]. Halted: its leader is local, alive and on foot, and an AI
// leader has stood still (below 0.5 m/s) with nowhere to go for bcombat_halt_settle seconds. Nowhere to go is unitReady, any
// STOP (a mission doStop halts the squad too) or the brief JOIN of a leader following itself; a leader walking to a
// waypoint reads not ready through every pause of the walk (VR probe). An engine ATTACK the leader stands in counts
// as nowhere to go too: the settle time tells a stalled attack from a pause. bCombat moving or holding the leader in cover
// is not the squad moving off either. The epoch goes up whenever the halt breaks: the leader stops being still, or
// the current waypoint changes (index, count or position), so a hold taken during one halt can tell that the squad has
// moved on since.
// A player leader (only with bcombat_allow_player_group_halt_cover) is still from the moment it stands
// (below 0.5 m/s) until it has walked bcombat_halt_player_break metres from where it stood, and the squad counts as
// halted after bcombat_halt_player_settle seconds of that: a player stands still for many reasons, and shifts about
// while it waits. With the setting off a player's group is never halted.
// The record ([since, epoch, waypoint, where the leader stood] in bcombat_halt) is machine-local and updated by
// every call.
bcombat_fnc_group_halt_state = {
	params [["_grp", grpNull, [grpNull]]];

	if (isNull _grp) exitWith { [false, -1] };
	(_grp getVariable ["bcombat_halt", [-1, 0, [], []]]) params ["_since", "_epoch", "_wp", ["_stood", []]];
	private _ldr = leader _grp;
	private _player = [_ldr] call bcombat_fnc_is_player_led;
	private _n = currentWaypoint _grp;
	private _wps = waypoints _grp;
	private _wpNow = [_n, count _wps, [[], waypointPosition [_grp, _n]] select (_n >= 0 && { _n < count _wps })];
	private _still = !isNull _ldr
		&& { alive _ldr }
		&& { local _ldr }
		&& { isNull objectParent _ldr }
		&& {
			if (_player) exitWith {
				bcombat_allow_player_group_halt_cover
				&& {
					if (_since >= 0 && { _stood isNotEqualTo [] }) then {
						_ldr distance2D _stood < bcombat_halt_player_break
					} else {
						vectorMagnitude (velocity _ldr) < 0.5
					}
				}
			};
			[_ldr, "move"] call bcombat_fnc_owner_holds
			|| { [_ldr] call bcombat_fnc_cover_moving }
			|| {
				// An engine ATTACK the leader stands still in (a stalled attack) halts the squad as well.
				(unitReady _ldr || { currentCommand _ldr in ["STOP", "JOIN"] } || { [_ldr] call bcombat_fnc_in_engine_attack })
				&& { vectorMagnitude (velocity _ldr) < 0.5 }
			}
		};
	private _broken = _wpNow isNotEqualTo _wp || { !_still && { _since >= 0 } };
	if (_broken) then { _epoch = _epoch + 1; };
	if (!_still) then {
		_since = -1;
		_stood = [];
	} else {
		if (_since < 0 || { _broken }) then {
			_since = time;
			_stood = getPosATL _ldr;
		};
	};
	_grp setVariable ["bcombat_halt", [_since, _epoch, _wpNow, _stood]];
	private _settle = [bcombat_halt_settle, bcombat_halt_player_settle] select _player;
	[_still && { time - _since >= _settle }, _epoch]
};

// MOVE can change before expectedDestination settles, including in the scheduler gap.
// Its third field can change on successive reads without a new order. Compare point and mode only.
bcombat_fnc_order_snapshot = {
	params ["_unit"];
	private _cmd = currentCommand _unit;
	[group _unit, leader _unit, _cmd, if (_cmd == "MOVE") then { (expectedDestination _unit) select [0,2] } else { [] },
		[_unit] call bcombat_fnc_is_player_led, assignedTarget _unit]
};

bcombat_fnc_order_intact = {
	params ["_unit", "_before", ["_strict", false]];
	_before params ["_group", "_leader", "_old", "_dest", "_player", "_target"];
	if (group _unit != _group || { leader _unit != _leader } || { _player != ([_unit] call bcombat_fnc_is_player_led) }) exitWith { false };
	private _cmd = currentCommand _unit;
	if (_strict && { _cmd != _old || { !(isNull _target && { isNull assignedTarget _unit }) && { assignedTarget _unit != _target } } }) exitWith { false };
	if (_cmd != "MOVE") exitWith { true };
	if (!_strict && { [_unit] call bcombat_fnc_in_formation }) exitWith { true };
	_old == "MOVE" && { ((expectedDestination _unit) select [0,2]) isEqualTo _dest }
};

bcombat_fnc_player_order_free = {
	params ["_unit"];
	private _cmd = currentCommand _unit;
	(expectedDestination _unit) params [["_planned", []], ["_planMode", ""]];
	private _hasPlanPos = _planned isEqualType [] && { count _planned >= 2 } && { (_planned select [0, 2]) isNotEqualTo [0, 0] };
	_unit != leader _unit
		&& { !(stopped _unit) }
		&& {
			_cmd in ["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE", "FIRE"]
				|| {
					_unit != formLeader _unit
						&& {
							(_cmd == "" && { _planMode in ["DoNotPlanFormation", "FORMATION PLANNED"] || { _planMode == "DoNotPlan" && { _hasPlanPos } } })
								|| { _cmd == "MOVE" && { _planMode in ["DoNotPlanFormation", "FORMATION PLANNED"] } }
						}
				}
		}
};

bcombat_fnc_can_move_to_cover = {
	params ["_unit", ["_pos", []], ["_waypoint", []]];

	if !(
		bcombat_allow_cover
		&& { [_unit] call bcombat_fnc_can_reposition }
		&& { _unit checkAIFeature "COVER" }
		&& { !([_unit] call bcombat_fnc_is_command_busy) }
	) exitWith { false };

	if ([_unit] call bcombat_fnc_is_player_led) exitWith {
		if (!bcombat_allow_player_group_cover) exitWith { false };
		private _playerOrderFree = [_unit] call bcombat_fnc_player_order_free;
		_playerOrderFree || { [_unit, "move"] call bcombat_fnc_owner_holds }
	};

	if (_waypoint isEqualTo []) then { _waypoint = group _unit call bcombat_fnc_group_get_waypoint; };
	_waypoint params ["_wpPos", "_radius", "_type", "_done"];
	if (_done) exitWith { true };
	if (_type in ["MOVE", "SAD", "DESTROY"]) exitWith { true };

	if !(_type in ["HOLD", "SENTRY", "GUARD"]) exitWith { false };
	private _bound = if (_radius > 0) then { _radius } else { (bcombat_cover_radius select 0) max (bcombat_cover_radius select 1) };
	_pos isEqualTo [] || { _pos distance2D _wpPos <= _bound }
};

// Names the first can_move_to_cover check that fails for _unit, or "" when it passes. For the decision log only.
bcombat_fnc_describe_cover_block = {
	params ["_unit", ["_pos", []]];

	if (!bcombat_allow_cover) exitWith { "cover setting off" };
	if !([_unit] call bcombat_fnc_can_reposition) exitWith { [_unit] call bcombat_fnc_describe_ineligibility };
	if !(_unit checkAIFeature "COVER") exitWith { "COVER lock" };
	if ([_unit] call bcombat_fnc_is_command_busy) exitWith { "busy command" };
	if ([_unit, _pos] call bcombat_fnc_can_move_to_cover) exitWith { "" };
	["outside the waypoint area", "player orders"] select ([_unit] call bcombat_fnc_is_player_led)
};
