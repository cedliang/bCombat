// ----------------------------------------
// bCombat Library: grenade_evade.sqf
// ----------------------------------------
// Roadmap F2: coexist with 2.22's native grenade evasion. An enemy hand grenade landing near a soldier (the
// Suppressed EH, within the ammo's suppressionRadiusGrenadeClose) ends everything bCombat pins him with: the running
// task (a fire pause's forceSpeed 0, a throw's freeze, a cover move, a peek), a direct hop, a cover hold's STOP and
// bCombat's own stance. Until the grenade has gone off, bCombat starts nothing on him (bcombat_fnc_owner_may_act),
// so the engine's own evasion runs unopposed. bCombat issues no move of its own.

// Longest time bCombat stays off a soldier for one grenade; the grenade's own fuse normally ends it sooner.
bcombat_grenade_evade_max = 8;
// How long bCombat stays off after the grenade has gone, so the engine's evasion can finish its step.
bcombat_grenade_evade_after = 0.5;

bcombat_fnc_is_hand_grenade_ammo = {
	params [["_ammoClass", "", [""]]];

	if (_ammoClass == "") exitWith { false };
	private _cached = bcombat_cache_hand_grenade get _ammoClass;
	if (!isNil "_cached") exitWith { _cached };
	private _is = _ammoClass isKindOf ["GrenadeHand", configFile >> "CfgAmmo"];
	bcombat_cache_hand_grenade set [_ammoClass, _is];
	_is
};
bcombat_cache_hand_grenade = createHashMap;

// True while bCombat stays off _unit for a grenade near it.
bcombat_fnc_grenade_evading = {
	params [["_unit", objNull, [objNull]]];

	private _evade = _unit getVariable "bcombat_grenade_evade";
	if (isNil "_evade") exitWith { false };
	_evade params ["_grenade", "_until", "_goneAt"];
	if (isNull _grenade && { _goneAt < 0 }) then {
		_goneAt = time;
		_evade set [2, time];
	};
	private _active = time < _until && { !isNull _grenade || { time - _goneAt < bcombat_grenade_evade_after } };
	if (!_active) then { _unit setVariable ["bcombat_grenade_evade", nil]; };
	_active
};

// The Suppressed EH's hand-grenade branch. _thrower is the resolved shooter.
bcombat_fnc_grenade_evade = {
	if (canSuspend) exitWith { [bcombat_fnc_grenade_evade, _this] call CBA_fnc_directCall };
	params [["_unit", objNull, [objNull]], ["_grenade", objNull, [objNull]], ["_thrower", objNull, [objNull]], ["_distance", -1, [0]]];

	if (
		isNull _unit || { !local _unit } || { !alive _unit }
		|| { isNull _grenade }
		|| { !([_unit] call bcombat_fnc_is_ai_unit) }
		|| { !([_unit, _thrower] call bcombat_fnc_is_enemy) }
	) exitWith {};

	private _known = _unit getVariable "bcombat_grenade_evade";
	private _first = isNil "_known" || { !([_unit] call bcombat_fnc_grenade_evading) };
	if (!_first && { (_known select 0) isEqualTo _grenade }) exitWith {};
	_unit setVariable ["bcombat_grenade_evade", [_grenade, time + bcombat_grenade_evade_max, -1]];

	// Everything below hands the soldier back to the engine; owner_may_act now refuses bCombat's own actions.
	[_unit, "grenade"] call bcombat_fnc_hop_stop;
	// The running task's cleanup lifts its pins; task_rejoin then ends a cover hold ("grenade", task.sqf).
	if (!isNil { _unit getVariable "bcombat_task" }) then {
		[_unit, scriptNull, false, "grenade"] call bcombat_fnc_task_clear;
	} else {
		[_unit] call bcombat_fnc_stop_clear;
		[_unit] call bcombat_fnc_task_rejoin;
	};
	// A stance bCombat set (a suppression crouch or prone) gives way; a mission's stance order stays.
	if ((_unit getVariable ["bcombat_stance", ""]) != "" && { toUpper (unitPos _unit) == toUpper (_unit getVariable ["bcombat_stance", ""]) }) then {
		_unit setUnitPosWeak "AUTO";
		_unit setVariable ["bcombat_stance", nil];
	};
	_unit setVariable ["bcombat_peek_stance", nil];

	if (_first) then {
		[_unit, "grenade", "evading", "none", format ["%1 m", (round (_distance * 10)) / 10]] call bcombat_fnc_owner_log;
	};
};
