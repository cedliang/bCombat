// ----------------------------------------
// bCombat Library: unit.sqf
// ----------------------------------------

// Task and stop overrides are machine-local and may outlive a change of owner.
bcombat_fnc_save_ai_state = {
	params ["_unit", "_stateKey", "_features", ["_saveSpeed", false]];

	private _enabledFeatures = _features select { _unit checkAIFeature _x };
	private _state = [_enabledFeatures];
	if (_saveSpeed) then { _state pushBack (getForcedSpeed _unit); };
	_unit setVariable [_stateKey, _state];
	{ _unit disableAI _x; } forEach _enabledFeatures;
};

bcombat_fnc_restore_ai_state = {
	params ["_unit", "_stateKey"];

	// Keep the snapshot until this machine can write the engine state again.
	if (!local _unit) exitWith {};
	private _state = _unit getVariable [_stateKey, []];
	if (_state isEqualTo []) exitWith {};
	_unit setVariable [_stateKey, nil];
	if (!alive _unit) exitWith {};

	{ _unit enableAI _x; } forEach (_state select 0);
	if (count _state > 1) then { _unit forceSpeed (_state select 1); };
};

bcombat_fnc_unit_skill_set = {
	params [["_unit", objNull, [objNull]], ["_skill", 0.5, [0]]];

	if (isNull _unit || { !local _unit } || { isPlayer _unit }) exitWith {};

	if (isNil { _unit getVariable "bcombat_skill_orig" }) then {
		_unit setVariable ["bcombat_skill_orig", skill _unit, true];
	};

	private _courage = _unit skill "courage";
	_unit setSkill ((_skill * bcombat_skill_multiplier) ^ bcombat_skill_linearity);
	// Scalar setSkill can reset subskills, including mission-configured courage.
	if ((_unit skill "courage") != _courage) then {
		_unit setSkill ["courage", _courage];
	};

	private _k = _skill ^ 0.5;

	_unit setSkill ["Commanding", _k];
	_unit setSkill ["AimingSpeed", _k];

	if ([currentWeapon _unit] call bcombat_fnc_is_mgun) then {
		_unit setSkill ["aimingAccuracy", (_skill ^ 0.75)];
	};

	_unit setVariable ["bcombat_skill", _skill];
	_unit setVariable ["bcombat_skill_sh", _skill];
	_unit setVariable ["bcombat_skill_sd", _skill];
	_unit setVariable ["bcombat_skill_st", _skill];
	_unit setVariable ["bcombat_skill_cm", _skill];
	_unit setVariable ["bcombat_skill_ac", _unit skill "aimingAccuracy"];

	if (bcombat_debug_enable && { 2 in bcombat_debug_levels }) then {
		private _msg = format ["bcombat_fnc_unit_skill_set() - unit=%1, weapon=%2, exp=%3, general=%4, accuracy=%5, skill=%6,", _unit, primaryWeapon _unit, 0, _unit skill "general", _unit skill "aimingAccuracy", skill _unit];
		[_msg, 2] call bcombat_fnc_debug;
	};
};

bcombat_fnc_set_min_group_skill = {
	params [["_unit", objNull, [objNull]], ["_skill", 0, [0]]];

	if (isNull _unit || { !local _unit } || { isPlayer _unit }) exitWith {};

	if (
		[_unit] call bcombat_fnc_in_player_group
		&& { _skill > (_unit getVariable ["bcombat_skill", skill _unit]) }
	) then {
		[_unit, _skill] call bcombat_fnc_unit_skill_set;
		[_unit, _unit getVariable ["bcombat_suppression_level", 0]] call bcombat_fnc_suppression_apply_skills;
	} else {
		private _origSkill = _unit getVariable ["bcombat_skill_orig", skill _unit];
		if (
			!([_unit] call bcombat_fnc_in_player_group)
			&& { _origSkill < (_unit getVariable ["bcombat_skill", skill _unit]) }
		) then {
			[_unit, _origSkill] call bcombat_fnc_unit_skill_set;
			[_unit, _unit getVariable ["bcombat_suppression_level", 0]] call bcombat_fnc_suppression_apply_skills;
		};
	};
};

bcombat_fnc_unit_setup_local = {
	params [["_unit", objNull, [objNull]]];

	if (
		isNull _unit
		|| { !local _unit }
		|| { !alive _unit }
		|| { isPlayer _unit }
		|| { _unit isKindOf "VirtualMan_F" }
	) exitWith {};

	if (!bcombat_allow_fatigue) then {
		_unit enableFatigue false;
	};

	private _origSkill = _unit getVariable ["bcombat_skill_orig", skill _unit];
	[_unit, _origSkill] call bcombat_fnc_unit_skill_set;

	[_unit] call bcombat_fnc_suppression_reset;
	_unit setVariable ["bcombat_init_done", true];

	[_unit, 0] call bcombat_fnc_suppression_apply_skills;
};

bcombat_fnc_on_unit_init_post = {
	params [["_unit", objNull, [objNull]]];

	if (
		isNull _unit
		|| { !bcombat_enable }
		|| { !local _unit }
		|| { !alive _unit }
		|| { isPlayer _unit }
		|| { _unit isKindOf "VirtualMan_F" }
	) exitWith {};

	if (isNil { _unit getVariable "bcombat_initialized" }) then {
		if (isNil { _unit getVariable "bcombat_skill_orig" }) then {
			_unit setVariable ["bcombat_skill_orig", skill _unit, true];
		};

		private _isEligibleCombatant =
			side _unit != civilian
			&& {
				(
					count bcombat_allowed_sides == 0
					&& { count bcombat_allowed_groups == 0 }
					&& { count bcombat_allowed_units == 0 }
				)
				|| { side _unit in bcombat_allowed_sides }
				|| { group _unit in bcombat_allowed_groups }
				|| { _unit in bcombat_allowed_units }
			};

		if (_isEligibleCombatant) then {
			if (bcombat_remove_nvgoggles) then {
				[_unit] call bcombat_fnc_remove_nvg;
			};

			if (bcombat_allow_grenades && { bcombat_grenades_additional_number > 0 }) then {
				for "_n" from 1 to bcombat_grenades_additional_number do {
					_unit addMagazine "HandGrenade";
				};
			};

			if (bcombat_allow_smoke_grenades && { bcombat_smoke_grenades_additional_number > 0 }) then {
				for "_n" from 1 to bcombat_smoke_grenades_additional_number do {
					_unit addMagazine "SmokeShell";
				};
			};
		};

		_unit setVariable ["bcombat_initialized", true, true];
	};

	[_unit] call bcombat_fnc_unit_setup_local;
};

bcombat_fnc_on_unit_local = {
	params [["_unit", objNull, [objNull]], ["_isLocal", false, [false]]];

	if (isNull _unit || { _unit isKindOf "VirtualMan_F" }) exitWith {};

	if (!_isLocal) exitWith {
		// Lost locality: cancel local handles and clear transient local state
		// without executing AL/EG unit mutations on the now-remote unit.
		[_unit] call bcombat_fnc_task_clear;
		private _cqb = _unit getVariable ["bcombat_cqb_handle", scriptNull];
		if (!scriptDone _cqb) then { terminate _cqb; };
		_unit setVariable ["bcombat_cqb_handle", nil];
		_unit setVariable ["bcombat_cqb_lock", nil];
		[_unit] call bcombat_fnc_suppression_reset;
		_unit setVariable ["bcombat_degradation_cache", nil];
		_unit setVariable ["bcombat_init_done", nil];
	};

	// Gained locality
	[_unit, "bcombat_stop_ai_state"] call bcombat_fnc_restore_ai_state;
	[_unit, "bcombat_task_ai_state"] call bcombat_fnc_restore_ai_state;
	if (!bcombat_enable || { !alive _unit } || { isPlayer _unit }) exitWith {};

	if (isNil { _unit getVariable "bcombat_initialized" }) then {
		[_unit] call bcombat_fnc_on_unit_init_post;
	} else {
		[_unit] call bcombat_fnc_unit_setup_local;
	};
};

bcombat_fnc_unit_initialize = {
	private _unit = if (_this isEqualType []) then { _this param [0, objNull, [objNull]] } else { _this };
	[_unit] call bcombat_fnc_on_unit_init_post;
};

bcombat_fnc_remove_nvg = {
	private _unit = if (_this isEqualType []) then { _this param [0, objNull, [objNull]] } else { _this };

	if (isNull _unit || { !local _unit } || { isPlayer _unit }) exitWith {};

	private _nvg = hmd _unit;
	if (_nvg != "") then {
		_unit unlinkItem _nvg;
	};
};
