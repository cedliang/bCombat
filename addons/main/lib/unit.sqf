// ----------------------------------------
// bCombat Library: unit.sqf
// ----------------------------------------

// Task and stop overrides are machine-local and may outlive a change of owner.
bcombat_fnc_save_ai_state = {
	params ["_unit", "_stateKey", "_features", ["_saveSpeed", false], ["_forcedSpeed", -1]];

	private _enabledFeatures = _features select { _unit checkAIFeature _x };
	private _state = [_enabledFeatures];
	if (_saveSpeed) then {
		_state pushBack (getForcedSpeed _unit);
		if (_forcedSpeed >= 0) then { _state pushBack _forcedSpeed; };
	};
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
	if (count _state > 1 && { count _state < 3 || { getForcedSpeed _unit == (_state select 2) } }) then {
		_unit forceSpeed (_state select 1);
	};
};

bcombat_skill_subskills = [
	"aimingAccuracy",
	"aimingShake",
	"aimingSpeed",
	"spotDistance",
	"spotTime",
	"courage",
	"reloadSpeed",
	"commanding",
	"general"
];

bcombat_fnc_snapshot_unit_skills = {
	params [["_unit", objNull, [objNull]]];

	if (isNull _unit) exitWith { [] };

	private _orig = _unit getVariable "bcombat_skill_orig";
	if (!isNil "_orig" && { _orig isEqualType [] } && { count _orig == count bcombat_skill_subskills }) exitWith {
		if (isNil { _unit getVariable "bcombat_skill_orig_scalar" }) then {
			_unit setVariable ["bcombat_skill_orig_scalar", skill _unit, true];
		};
		_orig
	};

	private _snapshot = bcombat_skill_subskills apply { _unit skill _x };
	_unit setVariable ["bcombat_skill_orig", _snapshot, true];
	_unit setVariable ["bcombat_skill_orig_scalar", skill _unit, true];
	_snapshot
};

bcombat_fnc_unit_skill_set = {
	params [["_unit", objNull, [objNull]], ["_skill", -1, [0]]];

	if (isNull _unit || { !local _unit } || { isPlayer _unit }) exitWith {};

	private _snapshot = [_unit] call bcombat_fnc_snapshot_unit_skills;
	private _origScalar = _unit getVariable ["bcombat_skill_orig_scalar", skill _unit];
	if (_skill < 0) then {
		_skill = _origScalar;
	};

	private _ratio = if (_origScalar > 0) then { _skill / _origScalar } else { 1 };
	private _isIdentity = (abs (_ratio - 1) < 0.0001)
		&& { abs (bcombat_skill_multiplier - 1) < 0.0001 }
		&& { abs (bcombat_skill_linearity - 1) < 0.0001 };

	{
		if (_x != "courage") then {
			private _baseVal = _snapshot param [_forEachIndex, _origScalar];
			private _targetVal = if (_isIdentity) then {
				_baseVal
			} else {
				private _scaledBase = if (_origScalar > 0) then { _baseVal * _ratio } else { _baseVal max _skill };
				(((_scaledBase * bcombat_skill_multiplier) max 0) ^ bcombat_skill_linearity) min 1
			};

			if (abs ((_unit skill _x) - _targetVal) > 0.0001) then {
				_unit setSkill [_x, _targetVal];
			};
		};
	} forEach bcombat_skill_subskills;

	_unit setVariable ["bcombat_skill", _skill];
	_unit setVariable ["bcombat_skill_sd", _unit skill "spotDistance"];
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
		private _origSkill = _unit getVariable ["bcombat_skill_orig_scalar", skill _unit];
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

	private _origSkill = _unit getVariable ["bcombat_skill_orig_scalar", skill _unit];
	[_unit, _origSkill] call bcombat_fnc_unit_skill_set;

	[_unit] call bcombat_fnc_suppression_reset;
	_unit setVariable ["bcombat_init_done", true];

	if (currentWeapon _unit == "Throw" && { primaryWeapon _unit != "" }) then {
		_unit selectWeapon (primaryWeapon _unit);
	};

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
		[_unit] call bcombat_fnc_snapshot_unit_skills;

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
		_unit setVariable ["bcombat_debug_last_move", nil];
		_unit setVariable ["bcombat_debug_cover_stop", nil];
		_unit setVariable ["bcombat_debug_danger_state", nil];
		[_unit] call bcombat_fnc_task_clear;
		private _cqb = _unit getVariable ["bcombat_cqb_handle", scriptNull];
		if (!scriptDone _cqb) then { terminate _cqb; };
		_unit setVariable ["bcombat_cqb_handle", nil];
		_unit setVariable ["bcombat_cqb_lock", nil];
		[_unit] call bcombat_fnc_suppression_reset;
		_unit setVariable ["bcombat_degradation_cache", nil];
		_unit setVariable ["bcombat_init_done", nil];
		[_unit] call bcombat_fnc_cover_blacklist_release;
		_unit setVariable ["bcombat_cover_pos", nil];
		_unit setVariable ["bcombat_cover_move", nil];
		_unit setVariable ["bcombat_cover_handoff", nil];
		_unit setVariable ["bcombat_cover_meta", nil];
		_unit setVariable ["bcombat_peek_stance", nil];
		_unit setVariable ["bcombat_fire_state", nil];
		_unit setVariable ["bcombat_fire_stopped", nil];
		_unit setVariable ["bcombat_investigate_until", nil];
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
