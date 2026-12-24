// ----------------------------------------
// bCombat Tactical Maintenance Loop
// ----------------------------------------
// Periodic AI unstuck, formation and stance/target maintenance helpers.
// The 3s maintenance tick remains ungated by bcombat_fnc_is_in_detail_range.

bcombat_fnc_unstuck_unit = {
	if (canSuspend) exitWith { [bcombat_fnc_unstuck_unit, _this] call CBA_fnc_directCall };
	params ["_unit"];

	// A fresh mission MOVE can be motionless with the previous point still
	// readable. Neither that nor a stalled chase gives us the order to retry.
	if (currentCommand _unit != "" || { !([_unit] call bcombat_fnc_is_ai_unit) }
		|| { !local group _unit } || { [_unit] call bcombat_fnc_is_player_led }) exitWith {};

	if (
		[_unit] call bcombat_fnc_can_reposition
		&& { vectorMagnitude (velocity _unit) == 0 }
		&& { [_unit, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act }
		&& { _unit == formLeader _unit }
		&& { (_unit getVariable ["bcombat_suppression_level", 0]) <= 25 }
		&& { !([_unit] call bcombat_fnc_is_command_busy) }
	) then {
		private _assignedTarget = assignedTarget _unit;
		if (isNull _assignedTarget || { !([_unit, _assignedTarget] call bcombat_fnc_is_visible) }) then {
			private _expDest = expectedDestination _unit;
			if (count _expDest < 2) exitWith {};

			private _destPos = _expDest select 0;
			private _destMode = _expDest select 1;
			// A DoNotPlan point survives cancellation. Never replay it or
			// follow another soldier on the strength of that residue.
			if (_destMode != "LEADER PLANNED") exitWith {};

			private _destDist = _unit distance _destPos;
			if (_destDist > 25) then {
				if (_destDist < 100000) then {
					private _stop = false;
					private _follow = objNull;
					private _ldr = leader _unit;

					if (!isNull _ldr && { alive _ldr }) then {
						scopeName "regroupLoop";

						{
							if (_unit == _x) then { _stop = true; };

							if (
								!_stop
								&& { alive _x }
								&& { currentCommand _x != "STOP" }
								&& { ([_x] call bcombat_fnc_cover_hold) isEqualTo [] }
								&& { !([_x] call bcombat_fnc_cover_moving) }
							) then {
								private _otherExp = expectedDestination _x;
								if (count _otherExp > 0) then {
									private _p2 = _otherExp select 0;
									private _distUnit = _unit distance _x;

									if (
										_distUnit > 0
										&& { _distUnit < 25 }
										&& { (_x distance _p2) < 100000 }
										&& { (_x distance _p2) / _distUnit >= 3 }
									) then {
										_follow = _x;
										breakTo "regroupLoop";
									};
								};
							};
						} forEach units (group _unit);
					};

					if (!isNull _follow) then {
						_unit doFollow _follow;
					} else {
						_unit doMove _destPos;
					};
				} else {
					private _fl = [_unit, formationLeader _unit] call bcombat_fnc_cover_handback_target;
					if (!isNull _fl) then { _unit doFollow _fl; };
				};
			} else {
				if (unitReady _unit || { _destDist < 5 }) then {
					private _fl = [_unit, formationLeader _unit] call bcombat_fnc_cover_handback_target;
					if (!isNull _fl) then { _unit doFollow _fl; };
				};
			};
		};
	};
};

bcombat_fnc_can_chase_pos = {
	params ["_unit", "_pos"];
	if (!bcombat_allow_pursuit) exitWith { false };
	private _wp = (group _unit) call bcombat_fnc_group_get_waypoint;
	[_unit, _pos, _wp, bcombat_waypointless_pursuit_radius] call bcombat_fnc_unit_can_inspect_pos
		&& { (_wp select 3) || { _unit distance2D _pos <= (bcombat_targeting_max_distance select (combatMode _unit == "RED")) } }
};

// Permission to propose a destination comes only from this observation.
// A later engine position, error, danger time or boost cannot improve it.
bcombat_fnc_chase_point = {
	params ["_unit", "_enemy", "_sight", "_now"];
	if (count _sight != 6 || { isNull _enemy }) exitWith { [] };
	_sight params ["_actor", "_group", "_seen", "_point", "", "_spent"];
	if (_spent || { _actor != _enemy } || { group _unit != _group }
		|| { _seen <= 0 } || { _seen > _now } || { _now >= _seen + bcombat_target_memory_seconds }
		|| { count _point != 3 }) exitWith { [] };
	[_point select 0, _point select 1, 0]
};

bcombat_fnc_chase_allowed = {
	params ["_unit", "_target"];
	bcombat_allow_pursuit
		&& { !isNull _target && { alive _target } && { !captive _target } }
		&& { assignedTarget _unit == _target }
		// Let an active shooter cover a brief disappearance. Moving immediately
		// can cost the return opening even after the engine sees it again.
		&& { time - (_unit getVariable ["bcombat_fire_time", -1e6]) > 3 }
		&& { behaviour _unit == "COMBAT" }
		&& { [_unit] call bcombat_fnc_can_search }
		&& { [_unit, _target] call bcombat_fnc_is_enemy }
		&& { canFire _unit }
		&& { (_unit getVariable ["bcombat_suppression_level", 0]) <= 25 }
		&& { damage _unit < 0.5 }
};

bcombat_fnc_try_chase_target = {
	if (canSuspend) exitWith { [bcombat_fnc_try_chase_target, _this] call CBA_fnc_directCall };
	params ["_unit", "_enemy"];
	private _sight = _unit getVariable ["bcombat_last_sight", []];
	private _pos = [_unit, _enemy, _sight, time] call bcombat_fnc_chase_point;
	if (_pos isEqualTo [] || { !local _unit }) exitWith {};
	if (_unit distance2D _pos <= 2) exitWith { _sight set [5, true]; };
	if !([_unit, _enemy] call bcombat_fnc_chase_allowed) exitWith {};
	if ([_unit, _enemy] call bcombat_fnc_is_visible) exitWith {};
	if !([_unit, _pos] call bcombat_fnc_can_chase_pos) exitWith {};
	[_unit, _pos, _enemy, [_unit] call bcombat_fnc_order_snapshot, _sight select 2] call bcombat_fnc_move_team;
};

// A follower can still have a useful leg when the leader pauses.
// No saved destination or follow-up command survives this check.
//
// Long strides replace the renewal, except where they cannot act: while Arma's own alarm is up for the squad. There
// bcombat_alarm_renewal may bring it back, for every such follower (1) or only for one who stands still (2), because a new
// order can stop a man in his stride. Checked here, in one piece with the order, so that the two never share a soldier.
bcombat_fnc_try_refresh_formation = {
	params ["_unit"];
	private _beside = bcombat_allow_long_strides;
	if (_beside && { bcombat_alarm_renewal == 0 } && { !([bcombat_renewal_log_level] call bcombat_fnc_debug_on) }) exitWith { false };
	if (canSuspend) exitWith { [bcombat_fnc_try_refresh_formation, _this] call CBA_fnc_directCall };
	if (_beside && { !([_unit] call bcombat_fnc_squad_alarmed) || { !isNil { _unit getVariable "bcombat_stride" } } }) exitWith { false };

	private _refusal = [_unit] call bcombat_fnc_refresh_refusal;
	private _speed = vectorMagnitude velocity _unit;
	if (_refusal == "" && { _beside }) then {
		_refusal = switch (bcombat_alarm_renewal) do {
			case 1: { "" };
			case 2: { ["", "walking"] select (_speed > 0.3) };
			default { "off" };
		};
	};
	// Before the order, which can change his plan at once.
	[_unit, _refusal, _speed] call bcombat_fnc_renewal_note;
	if (_refusal != "") exitWith { false };
	_unit doFollow (leader _unit);
	true
};

// What the renewal decided and what became of the man, for the log alone (level 80). Each follower asked about leaves one
// line. Where the conditions held, ordered or not, he is watched for 15 s and leaves a second line:
//   order     "ordered", or what alone kept him from it: "walking" or "off"
//   speeds    every quarter of a second for 3 s, in dm/s, the first at the order
//   closer    metres nearer after 5 s to the place he was making for at the order, and moved, metres from where he was
//   reached   seconds until he was within 3 m of that place, again seconds until his next line of this kind, -1 for never
bcombat_renewal_log_level = 80;
bcombat_renewal_watched = [];
bcombat_renewal_pfh = -1;
bcombat_renewal_id = 0;

bcombat_fnc_renewal_note = {
	if !([bcombat_renewal_log_level] call bcombat_fnc_debug_on) exitWith {};
	params ["_unit", "_refusal", "_speed"];
	if (_refusal == "leads") exitWith {};
	private _held = _refusal in ["", "walking", "off"];
	[format ["renewal asked %1: %2", _unit, [_refusal, "held"] select _held], bcombat_renewal_log_level] call bcombat_fnc_debug;
	if (!_held) exitWith {};

	{ if ((_x get "unit") == _unit && { (_x get "again") < 0 }) then { _x set ["again", time - (_x get "at")] } } forEach bcombat_renewal_watched;
	bcombat_renewal_id = bcombat_renewal_id + 1;
	private _place = (expectedDestination _unit) select 0;
	bcombat_renewal_watched pushBack createHashMapFromArray [
		["id", bcombat_renewal_id], ["unit", _unit], ["name", str _unit], ["order", ["ordered", _refusal] select (_refusal != "")],
		["at", time], ["from", getPosATL _unit], ["place", _place], ["far", _unit distance2D _place],
		["speeds", [round (10 * _speed)]], ["closer", ""], ["moved", ""], ["reached", -1], ["again", -1],
		["leader", vectorMagnitude velocity leader _unit]
	];
	if (bcombat_renewal_pfh == -1) then {
		bcombat_renewal_pfh = [{ call bcombat_fnc_renewal_watch }, 0.25] call CBA_fnc_addPerFrameHandler;
	};
};

bcombat_fnc_renewal_watch = {
	{
		private _unit = _x get "unit";
		private _age = time - (_x get "at");
		private _end = switch (true) do {
			case (!alive _unit): { "died" };
			case (!local _unit): { "remote" };
			case (_age >= 15): { "watched" };
			default { "" };
		};
		if (_end == "") then {
			private _left = _unit distance2D (_x get "place");
			if (_age <= 3.1) then { (_x get "speeds") pushBack round (10 * vectorMagnitude velocity _unit) };
			if (_age >= 5 && { (_x get "closer") isEqualTo "" }) then {
				_x set ["closer", ((_x get "far") - _left) toFixed 1];
				_x set ["moved", (_unit distance2D (_x get "from")) toFixed 1];
			};
			if (_left <= 3 && { (_x get "reached") < 0 }) then { _x set ["reached", _age] };
		} else {
			[format ["renewal after id=%1 at=%2 who=%3 order=%4 far=%5 leader=%6 speeds=%7 closer=%8 moved=%9 reached=%10 again=%11 end=%12",
				_x get "id", (_x get "at") toFixed 2, ((_x get "name") splitString " ") joinString "_", _x get "order", (_x get "far") toFixed 1,
				(_x get "leader") toFixed 1, _x get "speeds", _x get "closer", _x get "moved", (_x get "reached") toFixed 1,
				(_x get "again") toFixed 1, _end], bcombat_renewal_log_level] call bcombat_fnc_debug;
			_x set ["done", true];
		};
	} forEach bcombat_renewal_watched;
	bcombat_renewal_watched = bcombat_renewal_watched select { !("done" in _x) };
	if (bcombat_renewal_watched isEqualTo []) then {
		[bcombat_renewal_pfh] call CBA_fnc_removePerFrameHandler;
		bcombat_renewal_pfh = -1;
	};
};

bcombat_fnc_try_combat_actions = {
	params ["_unit", "_enemy", ["_holdingCover", false], ["_releasedNow", false]];

	// A grenade preempts an initiative action through task_set; fast_move and formation keep their own gates.
	if ([_unit] call bcombat_fnc_has_reactive_task) exitWith {};

	private _throwGrenade = false;

	if (
		bcombat_allow_grenades
		&& { [_unit] call bcombat_fnc_may_open_fire }
		&& { !isNull _enemy }
		&& { _unit distance _enemy < (bcombat_grenades_distance select 1) }
		&& { ([_unit, "frag"] call bcombat_fnc_find_throwable_muzzle) != "" }
		&& { random 1 <= ((_unit skill "general") ^ 0.5) }
		&& { random 100 > (_unit getVariable ["bcombat_suppression_level", 0]) }
	) then {
		_throwGrenade = [_unit] call bcombat_fnc_handle_grenade;
	};

	if (_throwGrenade) exitWith {};
	private _action = "";
	if (!_releasedNow && { !isNull _enemy || { !isNull getAttackTarget _unit } }) then {
		_action = [_unit,_enemy,_holdingCover,false,true] call bcombat_fnc_initiative_try;
	};
	if (_action == "" && { !_holdingCover }) then {
		[_unit] call bcombat_fnc_fast_move;
		if (!_releasedNow) then { [_unit] call bcombat_fnc_try_refresh_formation; };
	};
};

bcombat_fnc_maintenance_tick = {
	{
		// Yield between soldiers, never between evaluation and issue.
		// The urgent event handlers never wait on a positioning search.
		if (canSuspend && { bcombat_position_frame == diag_frameNo && { bcombat_position_scans >= 2 } }) then { sleep 0.001; };
		private _unit = _x;
		if (!local _unit) then { continue };

		// Fallback init for units spawned while bcombat_enable was false
		if (
			alive _unit
			&& { !isPlayer _unit }
			&& { !(_unit isKindOf "VirtualMan_F") }
			&& { !(_unit getVariable ["bcombat_init_done", false]) }
		) then {
			[_unit] call bcombat_fnc_on_unit_init_post;
		};

		private _trip = _unit getVariable ["bcombat_position_trip",[]];
		if (_trip isNotEqualTo [] && { _trip select 0 != group _unit || { time - (_trip select 5) >= 45 } }) then {
			_unit setVariable ["bcombat_position_trip",nil];
		};
		private _observation = _unit getVariable ["bcombat_position_sight",[]];
		if (_observation isNotEqualTo [] && { _observation select 1 != group _unit
			|| { time - (_observation select 2) >= bcombat_initiative_memory_seconds }
			|| { !alive (_observation select 0) || { [_unit] call bcombat_fnc_is_player_led } } }) then {
			_unit setVariable ["bcombat_position_sight",nil];
		};
		if (bcombat_allow_pursuit && { !isNull assignedTarget _unit } || { !isNil { _unit getVariable "bcombat_last_sight" } }) then {
			[_unit] call bcombat_fnc_observe_focus;
		};

		if ([_unit] call bcombat_fnc_owner_has_peek) then {
			isNil { [_unit] call bcombat_fnc_owner_peek_intact; };
		};
		[_unit] call bcombat_fnc_lean_guard;
		[_unit] call bcombat_fnc_settle_ai_state;
		private _searchReleased = !isNil { _unit getVariable "bcombat_search_move" } && { [_unit] call bcombat_fnc_search_rejoin };
		if ([_unit] call bcombat_fnc_is_ai_unit) then {
			// Self-heal any orphaned LOF inhibit without a live watcher or when LOF safety is disabled.
			if (
				_unit getVariable ["bcombat_lof_blocked", false]
				&& {
					!bcombat_allow_lof_safety
						|| { isNil { _unit getVariable "bcombat_lof_watch" } }
						|| { !(_unit in bcombat_lof_units) }
						|| { bcombat_lof_pfh == -1 }
				}
			) then {
				_unit setVariable ["bcombat_lof_watch", nil];
				[_unit] call bcombat_fnc_lof_inhibit_clear;
				[{ format ["lof maintenance-heal unit=%1", _unit] }, 8] call bcombat_fnc_debug;
			};

			// Apply composed skills atomically so scheduled ticks cannot race unscheduled suppression_end.
			isNil {
				if ([_unit] call bcombat_fnc_is_ai_unit) then {
					[_unit, _unit getVariable ["bcombat_suppression_level", 0]] call bcombat_fnc_suppression_apply_skills;
				};
			};

			private _releasedNow = _searchReleased;
			if ([_unit, "move"] call bcombat_fnc_owner_holds) then {
				// A voluntary look must never buy time on a hold. A reactive
				// refresh can take over the task between scheduled statements.
				isNil {
					private _fire = _unit getVariable "bcombat_fire_state";
					private _review = [_unit, "review", []] call bcombat_fnc_cover_field;
					// A task can span the ordinary cap or a waypoint edit. Do
					// not give it a fresh interval when it lets go.
					if (_review isNotEqualTo [] && { [_unit] call bcombat_fnc_has_task } && {
						!([_unit, _review select 0] call bcombat_fnc_cover_duty_intact)
						|| { (_review select 1) == "" && { time >= (([_unit] call bcombat_fnc_cover_hold) param [4, 1e9]) } }
					}) then { [_unit] call bcombat_fnc_cover_spend_review; };
					if (!([_unit] call bcombat_fnc_has_task) || { !isNil "_fire" && { "opening" in _fire || { (_review param [1, ""]) != "" } } }
						|| { ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_peek" }) then {
						private _defer = [];
						[_unit,false,_defer] call bcombat_fnc_task_rejoin;
						if (_defer isNotEqualTo []) then {
							private _result = [_unit,_unit findNearestEnemy _unit,true,false,true,_defer select 0] call bcombat_fnc_initiative_try;
							// A missing or inadmissible option leaves the
							// original cause of release intact.
							if (_result == "") then { [_unit] call bcombat_fnc_task_rejoin; };
						};
						_releasedNow = !([_unit, "move"] call bcombat_fnc_owner_holds);
					};
				};
			};
			[_unit] call bcombat_fnc_scout_expire;

			if (behaviour _unit == "COMBAT") then {
				// A player's squad can opt into Halt alone. Give a fresh hand-back time to take effect.
				if ([_unit] call bcombat_fnc_is_player_led) then {
					if (bcombat_allow_player_group_halt_cover && { bcombat_allow_halt_cover } && { !_releasedNow }) then {
						[_unit, _unit findNearestEnemy _unit, [_unit, "move"] call bcombat_fnc_owner_holds] call bcombat_fnc_halt_try;
					};
					continue;
				};

				private _holdingCover = [_unit, "move"] call bcombat_fnc_owner_holds;
				private _enemy = _unit findNearestEnemy _unit;

				if (_unit == leader _unit) then { _unit call bcombat_fnc_cover_blacklist_purge; };
				[_unit, _enemy, _holdingCover, _releasedNow] call bcombat_fnc_try_combat_actions;
				if (!_releasedNow && { !_holdingCover } && { isNull _enemy }) then { [_unit] call bcombat_fnc_unstuck_unit; };
				// Last, because everything above needs him to read COMBAT. Whatever they started keeps him from planning.
				if (!_releasedNow) then { [_unit] call bcombat_fnc_stride_try; };
			};
		};
	} forEach (allUnits select { local _x });
};

// Releases cover holds on local units that bCombat no longer manages: bCombat switched off, or the unit dropped
// from the mission's allowed lists. maintenance_tick skips those units, so without this pass their STOP would
// last until bCombat took them back (invariant 3).
bcombat_fnc_maintenance_release_out_of_scope = {
	{
		if !([_x] call bcombat_fnc_in_scope) then {
			_x setVariable ["bcombat_position_sight",nil];
			_x setVariable ["bcombat_position_trip",nil];
			_x setVariable ["bcombat_position_next",nil];
		};
		if (!isNil { _x getVariable "bcombat_last_sight" } && { !([_x] call bcombat_fnc_in_scope) }) then {
			[_x] call bcombat_fnc_observe_focus;
		};
		if ([_x] call bcombat_fnc_owner_has_peek && { !([_x] call bcombat_fnc_in_scope) }) then {
			isNil { [_x] call bcombat_fnc_owner_forget_peek; };
		};
		if (!isNil { _x getVariable "bcombat_search_move" } && { !([_x] call bcombat_fnc_in_scope) }) then {
			_x setVariable ["bcombat_search_move", nil];
		};
		[_x] call bcombat_fnc_lean_guard;
		[_x] call bcombat_fnc_settle_ai_state;
		if (!isNil { _x getVariable "bcombat_cover_retry" } && { !([_x] call bcombat_fnc_in_scope) }) then {
			_x setVariable ["bcombat_cover_retry", nil];
		};
		if (
			[_x, "move"] call bcombat_fnc_owner_holds
			&& { !([_x] call bcombat_fnc_in_scope) }
			&& { !([_x] call bcombat_fnc_has_task) }
		) then {
			[_x] call bcombat_fnc_task_rejoin;
		};
	} forEach (allUnits select { local _x });
};

bcombat_fnc_maintenance_start = {
	if (!isNil "bcombat") exitWith {};
	bcombat = true;

	bcombat_maintenance_handle = [] spawn {
		while { true } do {
			if (bcombat_enable) then {
				call bcombat_fnc_maintenance_tick;
			};
			if (
				!bcombat_enable
				|| { bcombat_allowed_sides isNotEqualTo [] }
				|| { bcombat_allowed_groups isNotEqualTo [] }
				|| { bcombat_allowed_units isNotEqualTo [] }
			) then {
				call bcombat_fnc_maintenance_release_out_of_scope;
			};

			sleep bcombat_features_clock;
		};
	};
};
