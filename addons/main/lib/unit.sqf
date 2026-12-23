// ----------------------------------------
// bCombat Library: unit.sqf
// ----------------------------------------

// Task, stop and hop overrides are machine-local and may outlive a change of owner.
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

bcombat_fnc_unit_setup_local = {
	params [["_unit", objNull, [objNull]]];

	if (
		isNull _unit
		|| { !local _unit }
		|| { !alive _unit }
		|| { isPlayer _unit }
		|| { _unit isKindOf "VirtualMan_F" }
	) exitWith {};

	[_unit] call bcombat_fnc_reset_sight;
	// Use the published baseline on locality gain, when current skills may still reflect suppression.
	// Forget this machine's last write: another owner has written the skills since.
	_unit setVariable ["bcombat_skill_applied", nil];
	private _baseline = [_unit] call bcombat_fnc_snapshot_unit_skills;
	_unit setVariable ["bcombat_skill", _unit getVariable "bcombat_skill_orig_scalar"];
	_unit setVariable ["bcombat_skill_ac", _baseline select (bcombat_skill_subskills find "aimingAccuracy")];
	_unit setVariable ["bcombat_skill_sd", _baseline select (bcombat_skill_subskills find "spotDistance")];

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
		_unit setVariable ["bcombat_last_sight", nil];
		_unit setVariable ["bcombat_position_sight", nil];
		_unit setVariable ["bcombat_position_trip", nil];
		_unit setVariable ["bcombat_position_next", nil];
		_unit setVariable ["bcombat_debug_last_move", nil];
		_unit setVariable ["bcombat_debug_danger_state", nil];
		// Like a speed cap, the old owner's weak pose can return with
		// locality. Save only our own tag, never a command or a target.
		private _peek = _unit getVariable ["bcombat_peek_stance", ""];
		if (_peek != "" && { _peek == (_unit getVariable ["bcombat_stance", ""]) }) then {
			_unit setVariable ["bcombat_peek_restore", _peek];
		};
		[_unit] call bcombat_fnc_task_clear;
		// No brake on a soldier this machine no longer moves; bcombat_hop_ai_state stays for a return, as below.
		[_unit, "remote", false] call bcombat_fnc_hop_stop;
		_unit setVariable ["bcombat_route", nil];
		[_unit] call bcombat_fnc_stride_lost;
		[_unit] call bcombat_fnc_suppression_reset;
		_unit setVariable ["bcombat_degradation_cache", nil];
		_unit setVariable ["bcombat_init_done", nil];
		[_unit] call bcombat_fnc_cover_blacklist_release;
		[_unit] call bcombat_fnc_owner_clear;
		[group _unit, _unit] call bcombat_fnc_owner_unwatch_group;
		_unit setVariable ["bcombat_cover_meta", nil];
		_unit setVariable ["bcombat_cover_decision", nil];
		_unit setVariable ["bcombat_throw_override", nil];
		_unit setVariable ["bcombat_smoke_grenades_checktime", nil];
		_unit setVariable ["bcombat_cover_retry", nil];
		_unit setVariable ["bcombat_peek_stance", nil];
		_unit setVariable ["bcombat_fire_state", nil];
		_unit setVariable ["bcombat_fire_stopped", nil];
		_unit setVariable ["bcombat_task_end_time", nil];
		_unit setVariable ["bcombat_initiative", nil];
		_unit setVariable ["bcombat_covering_next", nil];
		_unit setVariable ["bcombat_covering_point", nil];
		_unit setVariable ["bcombat_alert", nil];
		_unit setVariable ["bcombat_alert_gunfire_window", nil];
		_unit setVariable ["bcombat_grenade_evade", nil];
		_unit setVariable ["bcombat_halt_next", nil];
		_unit setVariable ["bcombat_contact_next", nil];
		_unit setVariable ["bcombat_last_hit", nil];
		_unit setVariable ["bcombat_peek_move", nil];
		_unit setVariable ["bcombat_peek_watch", nil];
		// disableAI "FIREWEAPON" is machine-local (matching task/stop AI state), so keep bcombat_lof_ai_state
		// on the departing owner for round-trip restoration without touching the new owner's independent flags.
		_unit setVariable ["bcombat_lof_watch", nil];
		_unit setVariable ["bcombat_lof_blocked", nil];
		_unit setVariable ["bcombat_lof_blocked_since", nil];
		_unit setVariable ["bcombat_lof_suppress_until", nil];
		_unit setVariable ["bcombat_suppress_burst", nil];
		_unit setVariable ["bcombat_lof_sidestep_until", nil];
		_unit setVariable ["bcombat_lof_sidestep_active", nil];
	};

	// Gained locality
	[_unit, "bcombat_cover_pause"] call bcombat_fnc_restore_ai_state;
	[_unit] call bcombat_fnc_reset_sight;
	[_unit, "bcombat_stop_ai_state"] call bcombat_fnc_restore_ai_state;
	[_unit, "bcombat_task_ai_state"] call bcombat_fnc_restore_ai_state;
	[_unit, "bcombat_lof_ai_state"] call bcombat_fnc_restore_ai_state;
	[_unit, "bcombat_hop_ai_state"] call bcombat_fnc_restore_ai_state;
	private _peek = _unit getVariable ["bcombat_peek_restore", ""];
	if (_peek != "") then {
		_unit setVariable ["bcombat_peek_restore", nil];
		if (local _unit && { alive _unit } && { !isPlayer _unit } && { toUpper unitPos _unit == toUpper _peek }) then {
			_unit setUnitPosWeak "AUTO";
		};
	};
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
