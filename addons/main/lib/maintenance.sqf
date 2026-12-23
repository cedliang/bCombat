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

// Measurement build only, never merge. bcombat_debug_leader_resume: 0 off, 1 doMove to his planned point, 2 doFollow
// himself, which names no destination and leaves the route with the group. Unlike v1.25's recovery it touches nobody
// but the squad's leader, and only on the group's own live MOVE waypoint.
bcombat_fnc_leader_resume_uid = {
	params ["_who"];
	if (isNull _who) then { -1 } else { _who getVariable ["BTF_uid", -1] }
};

// Who leads whose formation: [uid, formLeader's uid] per living member in group order.
bcombat_fnc_leader_resume_forms = {
	params ["_grp"];
	((units _grp) select { alive _x }) apply { [[_x] call bcombat_fnc_leader_resume_uid, [formLeader _x] call bcombat_fnc_leader_resume_uid] }
};

bcombat_fnc_leader_resume_time = { (round ((time - (missionNamespace getVariable ["BTF_t0", 0])) * 100)) / 100 };

bcombat_fnc_leader_resume = {
	if (canSuspend) exitWith { [bcombat_fnc_leader_resume, _this] call CBA_fnc_directCall };
	params ["_unit"];

	if (_unit != leader _unit || { formLeader _unit != _unit } || { currentCommand _unit != "MOVE" }
		|| { !([_unit] call bcombat_fnc_is_ai_unit) } || { !local group _unit } || { [_unit] call bcombat_fnc_is_player_led }
		|| { [_unit] call bcombat_fnc_has_task } || { !([_unit] call bcombat_fnc_can_reposition) }
		|| { vectorMagnitude velocity _unit != 0 } || { (_unit getVariable ["bcombat_suppression_level", 0]) > 25 }
		|| { !([_unit, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act) }) exitWith {};
	private _target = assignedTarget _unit;
	if (!isNull _target && { [_unit, _target] call bcombat_fnc_is_visible }) exitWith {};

	(expectedDestination _unit) params [["_plan", []], ["_mode", ""]];
	((group _unit) call bcombat_fnc_group_get_waypoint) params ["_goal", "", "_type"];
	if (_mode != "LEADER PLANNED" || { _type != "MOVE" } || { _plan distance2D _goal > 10 } || { _unit distance _plan <= 25 }) exitWith {};

	private _dist = _unit distance _plan;
	private _before = [group _unit] call bcombat_fnc_leader_resume_forms;
	private _what = "move";
	if (bcombat_debug_leader_resume == 1) then { _unit doMove _plan; } else { _unit doFollow _unit; _what = "follow"; };
	private _uid = [_unit] call bcombat_fnc_leader_resume_uid;
	diag_log format ["leader resume issue %1", str [
		call bcombat_fnc_leader_resume_time, _uid, _what, [_uid, -1] select (_what == "move"), round _dist, _mode, "MOVE", 1,
		_before apply { _x select 1 }, ([group _unit] call bcombat_fnc_leader_resume_forms) apply { _x select 1 }
	]];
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
bcombat_fnc_try_refresh_formation = {
	if (canSuspend) exitWith { [bcombat_fnc_try_refresh_formation, _this] call CBA_fnc_directCall };
	params ["_unit"];
	if !([_unit] call bcombat_fnc_can_refresh_formation) exitWith { false };
	_unit doFollow (leader _unit);
	true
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
		if (!_releasedNow && { !bcombat_allow_long_strides }) then { [_unit] call bcombat_fnc_try_refresh_formation; };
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

				if (bcombat_debug_leader_resume > 0 && { _unit == leader _unit }) then {
					diag_log format ["leader resume forms %1", str [call bcombat_fnc_leader_resume_time, [group _unit] call bcombat_fnc_leader_resume_forms]];
					if (!_releasedNow && { !_holdingCover }) then { [_unit] call bcombat_fnc_leader_resume; };
				};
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
