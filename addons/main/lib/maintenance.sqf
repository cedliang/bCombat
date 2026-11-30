// ----------------------------------------
// bCombat Tactical Maintenance Loop
// ----------------------------------------
// Periodic AI unstuck, formation, CQB radar, and stance/target maintenance helpers.
// The 3s maintenance tick remains ungated by bcombat_fnc_is_in_detail_range
// (only spawning CQB radar threads is gated on detail range).

bcombat_fnc_unstuck_unit = {
	params ["_unit"];

	if (
		[_unit] call bcombat_fnc_can_reposition
		&& { vectorMagnitude (velocity _unit) == 0 }
		&& { !([_unit] call bcombat_fnc_is_stopped) }
		&& { !([_unit] call bcombat_fnc_has_task) }
		&& { time >= (_unit getVariable ["bcombat_investigate_until", 0]) }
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
			if !(_destMode in ["LEADER PLANNED", "DoNotPlan"]) exitWith {};

			private _destDist = _unit distance _destPos;
			if (_destDist > 25) then {
				if (_destDist < 100000) then {
					private _stop = false;
					private _follow = objNull;

					scopeName "regroupLoop";

					{
						if (_unit == _x) then { _stop = true; };

						if (!_stop) then {
							private _otherExp = expectedDestination _x;
							if (count _otherExp > 0) then {
								private _p2 = _otherExp select 0;
								private _distUnit = _unit distance _x;

								if (
									_distUnit > 0
									&& { _distUnit < 25 }
									&& { (_x distance _p2) / _distUnit >= 3 }
								) then {
									_follow = _x;
									breakTo "regroupLoop";
								};
							};
						};
					} forEach units (group _unit);

					if (!isNull _follow) then {
						doStop _unit;
						_unit doFollow _follow;
					} else {
						_unit doMove _destPos;
					};
				} else {
					_unit doFollow (formationLeader _unit);
				};
			} else {
				if (unitReady _unit || { _destDist < 5 }) then {
					_unit doFollow (formationLeader _unit);
				};
			};
		};
	};
};

bcombat_fnc_try_chase_target = {
	params ["_unit", "_enemy"];

	if (
		bcombat_allow_targeting
		&& { [_unit] call bcombat_fnc_can_reposition }
		&& { canFire _unit }
		&& { (_unit getVariable ["bcombat_suppression_level", 0]) <= 25 }
		&& { random 100 > (_unit getVariable ["bcombat_suppression_level", 0]) }
		&& { damage _unit < 0.5 }
		&& { !([_unit] call bcombat_fnc_has_task) }
		&& { !([_unit] call bcombat_fnc_is_stopped) }
		&& { time >= (_unit getVariable ["bcombat_investigate_until", 0]) }
		&& { !([_unit] call bcombat_fnc_is_command_busy) }
	) then {
		private _target = assignedTarget _unit;

		if (
			!isNull _target
			&& { alive _target }
			&& { _enemy == _target }
			&& { !([_unit, _target] call bcombat_fnc_is_visible) }
		) then {
			private _pos = _unit getHideFrom _target;
			private _range = bcombat_targeting_max_distance select (combatMode _unit == "RED");
			if (
				_pos isNotEqualTo [0, 0, 0]
				&& { _unit distance2D _pos <= _range }
				&& { [_unit, _pos] call bcombat_fnc_unit_can_inspect_pos }
			) then {
				[_unit, [_pos select 0, _pos select 1, 0]] call bcombat_fnc_move_team;
			};
		};
	};
};

bcombat_fnc_release_urban_attack = {
	params ["_grp"];

	if (!local _grp) exitWith {};
	if (
		(_grp getVariable ["bcombat_urban_attack_override", ""]) == "disabled"
		&& { !attackEnabled _grp }
	) then {
		_grp enableAttack true;
	};
	_grp setVariable ["bcombat_urban_attack_override", nil, true];
};

bcombat_fnc_update_leader_attack = {
	params ["_unit"];

	if (_unit != leader _unit) exitWith {};
	private _grp = group _unit;
	if (isNull _grp || { !local _grp }) exitWith {};

	private _override = _grp getVariable ["bcombat_urban_attack_override", ""];
	if (
		!bcombat_enable || { !bcombat_allow_urban_attack_control }
		|| { !([_unit] call bcombat_fnc_is_ai_unit) }
		|| { behaviour _unit != "COMBAT" }
	) exitWith {
		if (_override != "") then {
			[_grp] call bcombat_fnc_release_urban_attack;
		};
		if (!bcombat_allow_urban_attack_control && { !isNil { _grp getVariable "bcombat_orig_attack_enabled" } }) then {
			_grp setVariable ["bcombat_orig_attack_enabled", nil, true];
		};
	};

	private _orig = _grp getVariable "bcombat_orig_attack_enabled";
	if (isNil "_orig") then {
		_orig = attackEnabled _grp;
		_grp setVariable ["bcombat_orig_attack_enabled", _orig, true];
	};

	if (count (_unit nearObjects ["House", 75]) < 4) exitWith {
		if (_override != "") then {
			[_grp] call bcombat_fnc_release_urban_attack;
		};
	};

	if (_override == "disabled" && { attackEnabled _grp }) exitWith {
		// The mission explicitly re-enabled attacks. Yield until the group leaves town.
		_grp setVariable ["bcombat_urban_attack_override", "released", true];
	};

	if (_orig && { _override == "" } && { attackEnabled _grp }) then {
		_grp setVariable ["bcombat_urban_attack_override", "disabled", true];
		_grp enableAttack false;
	};
};

bcombat_fnc_try_cqb_radar = {
	params ["_unit", "_enemy"];

	if (
		!isNull _enemy
		&& { bcombat_cqb_radar }
		&& { [_unit] call bcombat_fnc_is_in_detail_range }
		&& { _unit distance _enemy < (bcombat_cqb_radar_max_distance * 1.1) }
		&& { random 1 <= (_unit skill "general") }
		&& { isNil { _unit getVariable "bcombat_cqb_lock" } }
	) then {
		isNil {
			_unit setVariable ["bcombat_cqb_lock", true];
			private _handle = [_unit, bcombat_cqb_radar_clock, bcombat_cqb_radar_max_distance, bcombat_cqb_radar_params] spawn bcombat_fnc_cqb;
			_unit setVariable ["bcombat_cqb_handle", _handle];
		};
	};
};

bcombat_fnc_try_combat_actions = {
	params ["_unit", "_enemy"];

	if ([_unit] call bcombat_fnc_has_task) exitWith {};

	private _throwGrenade = false;

	if (
		bcombat_allow_grenades
		&& { combatMode _unit in ["RED", "YELLOW"] }
		&& { !isNull _enemy }
		&& { _unit distance _enemy < (bcombat_grenades_distance select 1) }
		&& { ([_unit, "frag"] call bcombat_fnc_find_throwable_muzzle) != "" }
		&& { random 1 <= ((_unit skill "general") ^ 0.5) }
		&& { random 100 > (_unit getVariable ["bcombat_suppression_level", 0]) }
	) then {
		_throwGrenade = [_unit] call bcombat_fnc_handle_grenade;
	};

	if (!_throwGrenade) then {
		if (bcombat_allow_fast_move) then {
			[_unit] call bcombat_fnc_fast_move;
		};

		if (bcombat_allow_tightened_formation) then {
			[_unit] call bcombat_fnc_fall_into_formation;
		};
	};
};

bcombat_fnc_maintenance_tick = {
	{
		private _unit = _x;

		// Fallback init for units spawned while bcombat_enable was false
		if (
			alive _unit
			&& { !isPlayer _unit }
			&& { !(_unit isKindOf "VirtualMan_F") }
			&& { !(_unit getVariable ["bcombat_init_done", false]) }
		) then {
			[_unit] call bcombat_fnc_on_unit_init_post;
		};

		if ([_unit] call bcombat_fnc_is_ai_unit) then {
			[_unit, _unit getVariable ["bcombat_suppression_level", 0]] call bcombat_fnc_suppression_apply_skills;

			if (bcombat_skill_min_player_group > 0) then {
				[_unit, bcombat_skill_min_player_group] call bcombat_fnc_set_min_group_skill;
			};

			if (!isNil { _unit getVariable "bcombat_cover_handoff" }) then {
				if !([_unit] call bcombat_fnc_has_task) then { [_unit] call bcombat_fnc_task_rejoin; };
			};

			if (
				!(isPlayer (leader _unit))
				&& { behaviour _unit == "COMBAT" }
				&& { isNil { _unit getVariable "bcombat_cover_handoff" } }
			) then {
				[_unit] call bcombat_fnc_unstuck_unit;

				private _enemy = _unit findNearestEnemy _unit;

				[_unit, _enemy] call bcombat_fnc_try_chase_target;
				if (_unit == leader _unit) then { _unit call bcombat_fnc_cover_blacklist_purge; };
				[_unit, _enemy] call bcombat_fnc_try_cqb_radar;
				[_unit, _enemy] call bcombat_fnc_try_combat_actions;
			};
		};
	} forEach (allUnits select { local _x });
};

bcombat_fnc_urban_attack_tick = {
	{
		if (local _x && { !isNull leader _x }) then {
			[leader _x] call bcombat_fnc_update_leader_attack;
		};
	} forEach allGroups;
};

bcombat_fnc_maintenance_start = {
	if (!isNil "bcombat") exitWith {};
	bcombat = true;

	bcombat_maintenance_handle = [] spawn {
		while { true } do {
			if (bcombat_enable) then {
				call bcombat_fnc_maintenance_tick;
			};
			call bcombat_fnc_urban_attack_tick;

			sleep bcombat_features_clock;
		};
	};
};
