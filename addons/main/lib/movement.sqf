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

bcombat_fnc_fall_into_formation = {
	params [["_unit", objNull, [objNull]]];

	if !([_unit] call bcombat_fnc_is_ai_unit) exitWith {};

	private _leader = formLeader _unit;

	if (
		[_unit] call bcombat_fnc_can_reposition
		&& { _unit != _leader }
		&& { [_unit] call bcombat_fnc_in_formation }
		&& { [_unit, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act }
	) then {
		private _dest = expectedDestination _unit;
		if (_dest isNotEqualTo []) then {
			private _pos = _dest select 0;
			if (_unit distance _pos > bcombat_tightened_formation_max_distance) then {
				_unit doWatch objNull;
				_unit doFollow _leader;
			};
		};
	};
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

bcombat_fnc_lookat = {
	params ["_unit1", "_unit2", "_minang", "_force"];

	if (isNull _unit2 || { !([_unit1] call bcombat_fnc_is_ai_unit) }) exitWith {};

	_unit1 doWatch _unit2;

	if (
		_force
		&& { isNil { _unit1 getVariable "bcombat_rotating" } }
		&& { !(isPlayer _unit1) }
	) then {
		_unit1 setVariable ["bcombat_rotating", true];

		private _ang = [_unit1, _unit2] call bcombat_fnc_relativeDirTo_signed;
		private _dir = direction _unit1;
		private _step = 12;
		private _dt = 0.03;

		if (stance _unit1 == "PRONE") then {
			_step = 6;
		};

		if (abs _ang > _minang) then {
			private _steps = ceil ((abs _ang) / _step);
			_step = round (_ang * 10 / _steps) / 10;

			for "_n" from 1 to _steps do {
				if (isNull _unit2 || { !([_unit1] call bcombat_fnc_is_ai_unit) }) exitWith {};
				_unit1 setDir (_dir + _n * _step);
				sleep _dt;
			};
		};

		if (!isNull _unit1) then {
			_unit1 setVariable ["bcombat_rotating", nil];
		};
	} else {
		if (vectorMagnitude (velocity _unit1) == 0) then {
			_unit1 lookAt _unit2;
		};
	};
};

bcombat_fnc_move_team = {
	params [["_unit", objNull, [objNull]], ["_pos", [], [[]]]];

	if (isNull _unit || { !local _unit } || { !alive _unit } || { !([_unit] call bcombat_fnc_can_reposition) } || { count _pos < 2 }) exitWith {};

	// Snapshot formation membership before doMove can change the engine's plan.
	private _followers = (units group _unit) select {
		_x != _unit && { formLeader _x == _unit }
			&& { [_x] call bcombat_fnc_is_ai_unit }
			&& { [_x] call bcombat_fnc_can_reposition }
			&& { currentCommand _x == "" || { [_x] call bcombat_fnc_in_formation } }
			&& { [_x, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act }
	};

	_unit doMove _pos;
	_unit setVariable ["bcombat_debug_last_move", ["chase", time]];
	{
		_x doFollow _unit;
		_x setVariable ["bcombat_debug_last_move", ["follow chase", time]];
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
		private _ldr = leader _unit;
		if (!isNull _ldr && { alive _ldr }) then {
			private _fl = formationLeader _unit;
			private _target = [_ldr, _fl] select (!isNull _fl && { alive _fl } && { _fl != _unit });
			_unit doFollow _target;
		};
	};
};

// Roadmap C1: whether _unit has somewhere to go, so that a fire pause would hold it back. It is moving, or the
// engine has planned it a destination more than 5 m away: its formation slot as the squad walks on, a waypoint or an
// order. A member waiting for its formation reads its slot 0-2 m away, and a soldier in an engine attack reads a
// destination 0 m away, so neither counts (C1's probe).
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
		bcombat_allow_waypointless_chase && { _unit distance2D _pos <= _waypointlessRadius }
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
// search radius (roadmap A5: one leash for every reposition, after §2.4's hierarchy).
// - "hold" (the halt posture, lib/halt.sqf): around the soldier's formation slot, or the leader's own position, so the
//   squad keeps its shape and the way back is a few metres. The mission's waypoint area still bounds the spot through
//   can_move_to_cover.
// - "evade" and "fight": the mission's HOLD/SENTRY/GUARD waypoint area, except for a player-led soldier, whose
//   player's orders bound it instead.
bcombat_fnc_leash_area = {
	params [["_unit", objNull, [objNull]], ["_intent", "evade", [""]]];

	if (_intent == "hold") exitWith {
		private _isLeader = _unit == leader _unit;
		// A member following its formation reads its slot here (A5's probe); a leader is its own slot.
		private _center = if (_isLeader) then { getPosATL _unit } else { formationPosition _unit };
		private _bound = bcombat_halt_radius select _isLeader;
		[_center, _bound, _bound, 0, false]
	};
	if ([_unit] call bcombat_fnc_is_player_led) exitWith { [] };
	((group _unit) call bcombat_fnc_group_get_waypoint) params ["_wpPos", "_radius", "_type"];
	if !(_type in ["HOLD", "SENTRY", "GUARD"]) exitWith { [] };
	private _bound = if (_radius > 0) then { _radius } else { (bcombat_cover_radius select 0) max (bcombat_cover_radius select 1) };
	[_wpPos, _bound, _bound, 0, false]
};

// Roadmap A5: whether _grp has halted, as [halted, epoch]. Halted: its leader is local, alive and on foot, and an AI
// leader has stood still (below 0.5 m/s) with nowhere to go for bcombat_halt_settle seconds. Nowhere to go is unitReady, any
// STOP (a mission doStop halts the squad too) or the brief JOIN of a leader following itself; a leader walking to a
// waypoint reads not ready through every pause of the walk (A5's probe). bCombat moving or holding the leader in cover
// is not the squad moving off either. The epoch goes up whenever the halt breaks: the leader stops being still, or
// the current waypoint changes (index, count or position), so a hold taken during one halt can tell that the squad has
// moved on since.
// A player leader (roadmap A10, only with bcombat_player_squad_halt_cover) is still from the moment it stands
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
				bcombat_player_squad_halt_cover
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
				(unitReady _ldr || { currentCommand _ldr in ["STOP", "JOIN"] })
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

bcombat_fnc_can_move_to_cover = {
	params ["_unit", ["_pos", []]];

	if !(
		bcombat_allow_cover
		&& { [_unit] call bcombat_fnc_can_reposition }
		&& { _unit checkAIFeature "COVER" }
		&& { !([_unit] call bcombat_fnc_is_command_busy) }
	) exitWith { false };

	if ([_unit] call bcombat_fnc_is_player_led) exitWith {
		if (!bcombat_allow_player_group_cover) exitWith { false };
		private _cmd = currentCommand _unit;
		(expectedDestination _unit) params [["_planned", []], ["_planMode", ""]];
		private _hasPlanPos = _planned isEqualType [] && { count _planned >= 2 } && { (_planned select [0, 2]) isNotEqualTo [0, 0] };
		private _playerOrderFree = _unit != leader _unit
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
			};
		_playerOrderFree || { [_unit, "move"] call bcombat_fnc_owner_holds }
	};

	((group _unit) call bcombat_fnc_group_get_waypoint) params ["_wpPos", "_radius", "_type", "_done"];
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

// Roadmap C3 (prototype): animation-driven short clear outdoor cover hops, falling back to doMove
// whenever geometry, terrain, weapon, lock, or mid-hop clearance checks fail.
bcombat_allow_direct_hop = true;
bcombat_direct_hop_min_dist = 1.5;
bcombat_direct_hop_max_dist = 8.0;
bcombat_direct_hop_arrive_dist = 0.55;
bcombat_direct_hop_max_time = 6.5;
bcombat_direct_hop_stall_time = 1.2;

bcombat_fnc_direct_hop_active = {
	params [["_unit", objNull, [objNull]]];

	!isNull _unit
		&& { !isNil { _unit getVariable "bcombat_c3_hop" } }
		&& { [_unit] call bcombat_fnc_has_task }
};

// Returns [animMove, animStop, weaponClass] if _unit may take _cover via C3 direct hop, else [].
bcombat_fnc_direct_hop_anims = {
	params [["_unit", objNull, [objNull]], ["_pos", [], [[]]], ["_cover", [], [[]]]];

	if (!bcombat_allow_direct_hop || { isNull _unit } || { _pos isEqualTo [] }) exitWith { [] };
	if ((_cover param [2, 2]) == 1) exitWith { [] }; // Indoor cover stays on doMove.
	if (damage _unit >= 0.5 || { (_unit getHitPointDamage "hitLegs") >= 0.5 }) exitWith { [] };
	if (!(_unit checkAIFeature "MOVE") || { !(_unit checkAIFeature "PATH") }) exitWith { [] };

	// Respect strong mission prone orders; do not lift a pinned/ordered DOWN unit into crouch-run.
	private _missionStance = toUpper (unitPos _unit);
	if (_missionStance == "DOWN" && { _missionStance != toUpper (_unit getVariable ["bcombat_stance", ""]) }) exitWith { [] };

	private _curWep = currentWeapon _unit;
	private _anims = switch (true) do {
		case (_curWep != "" && { _curWep == primaryWeapon _unit }): {
			["AmovPknlMrunSrasWrflDf", "AmovPknlMstpSrasWrflDnon", _curWep]
		};
		case (_curWep != "" && { _curWep == handgunWeapon _unit }): {
			["AmovPknlMrunSrasWpstDf", "AmovPknlMstpSrasWpstDnon", _curWep]
		};
		default { [] };
	};
	if (_anims isEqualTo []) exitWith { [] };

	if !([_unit, _pos] call bcombat_fnc_direct_hop_clear) exitWith { [] };
	_anims
};

// Ends an active C3 direct hop on every exit path: removes AnimDone EH, optionally plays stop anim,
// and restores ONLY the MOVE/PATH features that C3 saved. Unscheduled so cleanup cannot interleave.
bcombat_fnc_direct_hop_stop = {
	if (canSuspend) exitWith { [bcombat_fnc_direct_hop_stop, _this] call CBA_fnc_directCall };
	params [["_unit", objNull, [objNull]], ["_playStopAnim", true, [true]]];

	if (isNull _unit) exitWith {};

	private _hop = _unit getVariable "bcombat_c3_hop";
	if (!isNil "_hop") then {
		// Clear variable first so AnimDone cannot fire inside playMoveNow below.
		_unit setVariable ["bcombat_c3_hop", nil];
		_hop params ["", ["_animStop", ""], ["_ehId", -1], ["_steerPfh", -1]];
		if (_ehId >= 0) then {
			_unit removeEventHandler ["AnimDone", _ehId];
		};
		if (_steerPfh >= 0) then {
			[_steerPfh] call CBA_fnc_removePerFrameHandler;
		};
		if (_playStopAnim && { local _unit } && { alive _unit } && { _animStop != "" }) then {
			_unit playMoveNow _animStop;
		};
	};
	[_unit, "bcombat_c3_ai_state"] call bcombat_fnc_restore_ai_state;
};
