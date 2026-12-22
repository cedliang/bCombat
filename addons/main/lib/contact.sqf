// Voluntary cover on contact. Only maintenance can start it. The registry owns the walk and hold.
bcombat_contact_retry = 5;
bcombat_fnc_contact_cost = {
	params ["_alert"];
	15 + 10 * (1 - _alert / 100)
};

// During travel our own doMove replaces the formation command. Recheck the group and
// slot instead. Orders, current knowledge and the mission area still apply at every stage.
bcombat_fnc_contact_valid = {
	params ["_unit", "_enemy", ["_pos", []], ["_admitting", false]];
	private _grp = group _unit;
	private _leader = leader _grp;
	if !(
		bcombat_allow_contact_cover && { bcombat_cover_mode == 1 }
		&& { [_unit] call bcombat_fnc_is_ai_unit } && { [_unit] call bcombat_fnc_is_in_detail_range }
		&& { _unit != _leader && { alive _leader } && { !([_unit] call bcombat_fnc_is_player_led) } }
		&& { behaviour _unit == "COMBAT" } && { _unit checkAIFeature "AUTOCOMBAT" }
		&& { [_unit, _pos] call bcombat_fnc_can_move_to_cover }
		&& { !([_unit] call bcombat_fnc_in_engine_attack) }
		&& { [_unit] call bcombat_fnc_may_open_fire } && { !([_unit] call bcombat_fnc_fire_locked_by_mission) }
		&& { !([_unit] call bcombat_fnc_grenade_evading) }
	) exitWith { false };
	if (_admitting) then {
		currentCommand _unit != "STOP" && { [_unit] call bcombat_fnc_in_formation }
			&& { !([_unit] call bcombat_fnc_has_task) }
			&& { [_unit, bcombat_task_prio_initiative, "move"] call bcombat_fnc_owner_may_act }
			&& { isNil { _unit getVariable "bcombat_cover_retry" } }
			&& { !([_unit] call bcombat_fnc_is_stopped) }
			&& { (_unit getVariable ["bcombat_suppression_level", 0]) <= 25 }
			&& { time - (_unit getVariable ["bcombat_suppression_time", -1e6]) >= 2 }
			&& { time - (_unit getVariable ["bcombat_last_hit", -1e6]) >= 2 }
			&& { vectorMagnitude velocity _leader >= 0.5 }
			&& { !(([_grp] call bcombat_fnc_group_halt_state) select 0) }
	} else {
		// The hold can inherit a halt. Travel never advances the group's halt clock.
		_grp == ([_unit, "contactGroup", grpNull] call bcombat_fnc_cover_field)
	}
};

bcombat_fnc_contact_bounds = {
	params ["_unit", "_enemy", ["_pos", []]];
	private _area = [_unit, "hold"] call bcombat_fnc_leash_area;
	if (_area isEqualTo [] || { ((_area select 0) select [0,2]) isEqualTo [0,0] }) exitWith { false };
	if (_pos isNotEqualTo [] && { !(_pos inArea _area) }) exitWith { false };
	([_unit, _enemy] call bcombat_fnc_perceived_contact) params ["_valid", "", "_point", "_age", "_error"];
	if (!_valid) exitWith { false };
	private _range = _unit distance2D _point;
	_range >= bcombat_halt_min_distance && { _range <= ([_unit] call bcombat_fnc_weapon_max_range) }
		&& { [_age, _error, _range] call bcombat_fnc_precise_fix }
};

bcombat_fnc_contact_keep = {
	params ["_unit", "_enemy", "_pos", "_anchor"];
	!isNull _anchor && { alive _anchor } && { group _anchor == group _unit }
		&& { [_unit, _enemy, _pos] call bcombat_fnc_contact_valid }
		&& { [_unit, _enemy, _pos] call bcombat_fnc_contact_bounds }
};

bcombat_fnc_contact_try = {
	if (canSuspend) exitWith { [bcombat_fnc_contact_try, _this] call CBA_fnc_directCall };
	params ["_unit", "_enemy", ["_decision",createHashMap]];
	if (isNull _enemy || { time < (_unit getVariable ["bcombat_contact_next", -1]) }
		|| { !([_unit, _enemy, [], true] call bcombat_fnc_contact_valid) }
		|| { !([_unit, _enemy] call bcombat_fnc_contact_bounds) }) exitWith { "" };

	private _s = [_unit, _enemy, false, "contact", -1, bcombat_task_prio_initiative] call bcombat_fnc_cover_situation;
	if ((_s get "source") != "knowledge" || { _s get "explicit" } || { (_s get "stances") isEqualTo [] }) exitWith { "" };
	private _propose = "options" in _decision;
	if (_propose) then {
		_decision set ["contactSearch",time + bcombat_contact_retry];
	} else { _unit setVariable ["bcombat_contact_next", time + bcombat_contact_retry]; };
	// A low obstacle alone says nothing about protection in the current pose.
	if (_s get "inMotion" && { ([_s get "base", [_s get "stance"] call bcombat_fnc_cover_body_height, (_s get "anchor") select 1, _unit, _enemy] call bcombat_fnc_close_cover_probe) select 0 }) exitWith { "" };
	private _held = [_s] call bcombat_fnc_cover_held;
	if (_held findIf { (_x select 0) == "stay" } >= 0) exitWith { "" };
	private _result = [_s, _held] call bcombat_fnc_cover_choose;
	if (_propose) exitWith {
		// Preserve the moving pilot's hard current-pose and lane filters.
		// The old winner and Press score have no veto on a stationary action.
		{
			if (_x select 0 == "cover") then {
				[_decision,"contact",_x select 2,-1] call bcombat_fnc_voluntary_shelter;
			};
		} forEach (_result select 1);
		""
	};
	(_result select 0) params ["_choice", "", "_cover"];
	private _outcome = _choice;
	if (_choice == "cover") then {
		_outcome = "";
		private _pos = _cover select 0;
		if ([_unit, _enemy, _pos, true] call bcombat_fnc_contact_valid
			&& { [_unit, _enemy, _pos] call bcombat_fnc_contact_bounds }
			&& { [_unit, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_initiative, [_cover, _enemy, "contact", -1]] call bcombat_fnc_task_set }) then {
			[_unit, _pos, [25,45] select ((_cover select 2) == 1)] call bcombat_fnc_cover_blacklist_add;
			_outcome = "move";
		};
	};
	[_result, _outcome] call bcombat_fnc_cover_decision_note;
	_outcome
};
