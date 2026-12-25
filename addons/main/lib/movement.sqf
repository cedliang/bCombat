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
			[_follower] call bcombat_fnc_order_own;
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
			[_unit] call bcombat_fnc_order_own;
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

// --- An order that ends the fire pause ---

// An order that is not bCombat's own ends the fire pause at once, and no pause is taken while it stands. False brings
// back the pause that outlasts an order, for a comparison only.
bcombat_order_ends_pause = true;
// Seconds an order reading stays good for without a shot or a fire task. An order found standing after that was
// there before the fight, and the pause rules take it as they always did.
bcombat_order_memory = 10;
// Seconds until an order bCombat gave him itself shows in his command and plan. Whatever he reads meanwhile is its doing.
bcombat_order_settle = 0.5;

// What the soldier has been told to do: [group, is leader, waypoint, kind, point].
// waypoint is [index, count, position, type], or [] without one or under a player.
// kind: "attack" (Arma's own), "own" (a STOP bCombat gave; with a point when a moveTo runs under it), "stop", a busy
// command, "move" (a plan of his own, with its point), "unplanned" (a MOVE whose plan is still to come, which can take
// seconds), "route" (on the group's waypoint), "formation" or "".
bcombat_fnc_order_reading = {
	params ["_unit"];
	private _group = group _unit;
	private _leads = _unit == leader _unit;
	private _wp = [];
	if !([_unit] call bcombat_fnc_is_player_led) then {
		private _wps = waypoints _group;
		private _n = currentWaypoint _group;
		if (_n >= 0 && { _n < count _wps }) then {
			private _type = waypointType [_group, _n];
			if (_type != "") then { _wp = [_n, count _wps, waypointPosition [_group, _n], _type]; };
		};
	};
	private _cmd = currentCommand _unit;
	(expectedDestination _unit) params [["_plan", []], ["_mode", ""]];
	private _personal = _mode in ["LEADER PLANNED", "LEADER DIRECT"] && { count _plan >= 2 };
	private _point = [];
	private _kind = switch (true) do {
		case (_cmd in bcombat_engine_attack_commands): { "attack" };
		case (_cmd == "STOP"): {
			if !([_unit] call bcombat_fnc_cover_owns_stop) exitWith { "stop" };
			if (_personal) then { _point = _plan select [0, 2]; };
			"own"
		};
		case ([_unit] call bcombat_fnc_is_command_busy): { _cmd };
		default {
			if (_mode in ["DoNotPlanFormation", "FORMATION PLANNED"]) exitWith { "formation" };
			if (!_personal) exitWith { ["", "unplanned"] select (_cmd == "MOVE") };
			// Arma splits a formation in a fight and lets a member lead himself to the squad's waypoint or on his leader's
			// way (VR, December 2026). Under some waypoints it sends the leader about by itself.
			if (
				_wp isNotEqualTo [] && { _plan distance2D (_wp select 2) < 1 || { _leads && { (_wp select 3) in ["SAD", "GUARD", "DESTROY"] } } }
				|| { !_leads && { _plan distance2D ((expectedDestination leader _unit) select 0) < 1 } }
			) exitWith { "route" };
			_point = _plan select [0, 2];
			"move"
		};
	};
	[_group, _leads, _wp, _kind, _point]
};

// Why _now holds an order that _before did not, or "". Two readings of _unit.
// A leader takes every new current waypoint for an order. A member takes one the squad was given, not the squad
// reaching the next of its route: Arma then sends the whole squad on, and overwatch is what the pause is for.
// The same point ordered twice cannot be told apart.
bcombat_fnc_order_new = {
	params ["_unit", "_before", "_now"];
	_before params ["_group", "", "_wp", "_kind", "_point"];
	_now params ["_groupNow", "_leads", "_wpNow", "_kindNow", "_pointNow"];
	if (_groupNow != _group) exitWith { "group" };
	if (_wpNow isNotEqualTo [] && { _wpNow isNotEqualTo _wp }
		&& { (_wpNow select [2, 2]) isNotEqualTo (_wp select [2, 2]) }
		&& { _leads || { _wp isEqualTo [] } || { (_wpNow select 0) == (_wp select 0) } || { (_wpNow select 1) != (_wp select 1) } }) exitWith { "waypoint" };
	// The plan under an ATTACK is Arma's and a STOP lies buried there, so what comes to light after it may be old. So may
	// the plan of a MOVE he had already.
	if (_kind in ["attack", "unplanned"]) exitWith { "" };
	switch (_kindNow) do {
		case "attack"; case "unplanned"; case "route"; case "": { "" };
		// A point within 3 m never stands as an order (bcombat_fnc_order_check), and bCombat's own walk to the end of a cover
		// (bcombat_fnc_owner_edge_move) leaves one behind.
		case "own": {
			["", "moveto"] select (_kind == "own" && { _pointNow isNotEqualTo [] } && { _unit distance2D _pointNow > 3 }
				&& { _point isEqualTo [] || { _pointNow distance2D _point > 0.1 } })
		};
		case "move": { ["move", ""] select (_kind == "move" && { _pointNow distance2D _point < 0.1 }) };
		// Called back before he got there. One who has arrived falls in by himself.
		case "formation": { ["", "formation"] select (_kind == "stop" || { _kind == "move" && { _unit distance2D _point > 5 } }) };
		default { ["", toLower _kindNow] select (_kindNow != _kind) };
	}
};

// Remembers what the soldier is told to do, for the next look. A fire task keeps it up to date, and his own shots
// (event_handlers.sqf) begin it: an order that comes between two fire tasks counts too.
bcombat_fnc_order_note = {
	params ["_unit"];
	private _seen = _unit getVariable ["bcombat_order_seen", []];
	if (time < _unit getVariable ["bcombat_order_settled", 0]) exitWith {};
	if (_seen isEqualTo [] || { time - (_seen select 0) > bcombat_order_memory }) exitWith {
		_unit setVariable ["bcombat_order_seen", [time, [_unit] call bcombat_fnc_order_reading]];
	};
	_seen set [0, time];
};

// bCombat has just given him an order of its own: begin anew, so that it does not count as somebody else's.
bcombat_fnc_order_own = {
	params ["_unit"];
	_unit setVariable ["bcombat_order_seen", nil];
	_unit setVariable ["bcombat_order_settled", time + bcombat_order_settle];
};

// Looks for a new order and returns whether one given in this fight still stands: [new order or "", stands].
bcombat_fnc_order_check = {
	if (canSuspend) exitWith { [bcombat_fnc_order_check, _this] call CBA_fnc_directCall };
	params ["_unit"];
	if (!bcombat_order_ends_pause) exitWith { ["", false] };
	private _seen = _unit getVariable ["bcombat_order_seen", []];
	private _now = [_unit] call bcombat_fnc_order_reading;
	_now params ["", "_leads", "_wp", "_kind", "_point"];
	private _known = _seen isNotEqualTo [] && { time - (_seen select 0) <= bcombat_order_memory }
		&& { time >= _unit getVariable ["bcombat_order_settled", 0] };
	private _new = if (_known) then { [_unit, _seen select 1, _now] call bcombat_fnc_order_new } else { "" };
	// While an ATTACK covers his orders, or a plan is to come, keep what was there before.
	if (!_known || { _new != "" } || { !(_kind in ["attack", "unplanned"]) }) then { _seen = [time, _now]; } else { _seen set [0, time]; };
	_unit setVariable ["bcombat_order_seen", _seen];
	if (_new != "") then {
		_unit setVariable ["bcombat_order_given", [_new, _point, _wp select [2, 2]]];
		[{ format ["order given in a fight unit=%1 order=%2 at=%3", _unit, _new, [_point, _wp] select (_new == "waypoint")] }, 6] call bcombat_fnc_debug;
	};
	private _given = _unit getVariable ["bcombat_order_given", []];
	if (_given isEqualTo []) exitWith { [_new, false] };
	_given params ["_order", "_to", "_wpTo"];
	private _stands = _kind == "attack" || { _kind == "own" && { _order != "moveto" } } || {
		switch (_order) do {
			case "move": { (_kind == "unplanned" || { _kind == "move" && { _point distance2D _to < 0.1 } }) && { _unit distance2D _to > 3 } };
			case "moveto": { _kind == "own" && { _point isNotEqualTo [] } && { _point distance2D _to < 0.1 } && { _unit distance2D _to > 3 } };
			// A member follows his leader: the squad's new waypoint ends the pause he is in and leaves him the squad's overwatch.
			case "waypoint": { _leads && { _wp isNotEqualTo [] } && { (_wp select [2, 2]) isEqualTo _wpTo } && { _unit distance2D (_wpTo select 0) > 5 } };
			case "formation": {
				private _slot = formationPosition _unit;
				_kind in ["formation", "unplanned"] && { count _slot >= 2 } && { _unit distance2D _slot > 10 }
			};
			default { toLower _kind == _order };
		}
	};
	if (!_stands) then { _unit setVariable ["bcombat_order_given", nil]; };
	[_new, _stands]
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
