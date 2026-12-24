// Candidate remedies, tried in the probe only. They wrap bCombat's functions; nothing here is part of the mod. A soldier's
// variable CUA_change picks one ("pulse" or "again", see lanes.sqf), or CUA_default for everybody.
// SQF hands the caller's _unit and _pos down to bcombat_fnc_cover_reissue_due, which does not take them.
CUA_travel = bcombat_fnc_cover_travel;
bcombat_fnc_cover_travel = {
	params ["_unit", "_pos"];
	if ((_unit getVariable ["CUA_change", missionNamespace getVariable ["CUA_default", ""]]) == "pulse" && { !canSuspend } && { [_unit] call bcombat_fnc_in_engine_attack }) then {
		if ([_unit, _pos] call bcombat_fnc_can_interrupt_attack) then {
			private _below = [_unit] call bcombat_fnc_attack_pulse;
			(_unit getVariable ["CUA_events", []]) pushBack [time, "pulse", [_below, currentCommand _unit]];
		} else {
			(_unit getVariable ["CUA_events", []]) pushBack [time, "pulse refused", []];
		};
	};
	_this call CUA_travel
};
CUA_due = bcombat_fnc_cover_reissue_due;
bcombat_fnc_cover_reissue_due = {
	if (isNil "_unit" || { (_unit getVariable ["CUA_change", missionNamespace getVariable ["CUA_default", ""]]) != "again" }) exitWith { _this call CUA_due };
	private _plan = (expectedDestination _unit) param [0, [0, 0, 0]];
	if (_plan distance2D _pos <= 2.5) exitWith { false };
	(_unit getVariable ["CUA_events", []]) pushBack [time, "again", []];
	true
};
