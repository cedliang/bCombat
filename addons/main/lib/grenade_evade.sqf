// ----------------------------------------
// bCombat Library: grenade_evade.sqf
// ----------------------------------------
// Never pin a soldier next to a live grenade. An enemy hand grenade landing near a soldier (the
// Suppressed EH, within the ammo's suppressionRadiusGrenadeClose) ends everything bCombat holds the soldier with: the
// running task (a fire pause's forceSpeed 0, a throw's freeze, a cover move, a peek), a direct hop, a cover hold's
// STOP and bCombat's own stance. Until the grenade has gone off, bCombat starts nothing on the soldier
// (bcombat_fnc_owner_may_act), so the engine has the soldier: formation, orders and any evasion of its own.
// bCombat issues no move of its own. A VR probe (December 2026) saw no engine evasion move on 2.22, with or without
// bCombat's danger FSM; a soldier freed here goes back to its formation slot. Moving away from the grenade on purpose
// is a cost term for the cover score (lib/utility.sqf), not a separate move.

// Longest time bCombat stays off a soldier for one grenade; the grenade's own fuse normally ends it sooner.
bcombat_grenade_evade_max = 8;
// How long bCombat stays off after the grenade has gone, so a reaction does not start inside the blast frame.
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

// True while bCombat stays off _unit for a grenade near it. The record is [grenades, until, goneAt]: every live
// enemy grenade reported near the soldier, the hard limit, and when the last of them went off (-1 while one is live).
bcombat_fnc_grenade_evading = {
	params [["_unit", objNull, [objNull]]];

	private _evade = _unit getVariable "bcombat_grenade_evade";
	if (isNil "_evade") exitWith { false };
	_evade params ["_grenades", "_until", "_goneAt"];
	if (_goneAt < 0 && { _grenades findIf { !isNull _x } < 0 }) then {
		_goneAt = time;
		_evade set [2, time];
	};
	private _active = time < _until && { _goneAt < 0 || { time - _goneAt < bcombat_grenade_evade_after } };
	if (!_active) then { _unit setVariable ["bcombat_grenade_evade", nil]; };
	_active
};

// Whom a soldier freed from bCombat's STOP beside a grenade follows: the usual hand-back target, else the leader even
// when it stands stopped, else itself. Under a stopped leader the engine goes on reporting STOP for the member (VR,
// December 2026), but it is the leader's halt then, not a bCombat claim.
bcombat_fnc_grenade_follow_target = {
	params [["_unit", objNull, [objNull]]];

	private _follow = [_unit, formationLeader _unit] call bcombat_fnc_cover_handback_target;
	if (isNull _follow) then {
		private _ldr = leader _unit;
		_follow = [_unit, _ldr] select (alive _ldr && { group _ldr == group _unit });
	};
	_follow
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

	// Each grenade counts until it has gone off, so a second one never shortens the wait for the first.
	private _first = !([_unit] call bcombat_fnc_grenade_evading);
	private _grenades = if (_first) then { [] } else { ((_unit getVariable "bcombat_grenade_evade") select 0) select { !isNull _x } };
	if (_grenade in _grenades) exitWith {};
	_grenades pushBack _grenade;
	_unit setVariable ["bcombat_grenade_evade", [_grenades, time + bcombat_grenade_evade_max, -1]];

	// Everything below hands the soldier back to the engine; owner_may_act now refuses bCombat's own actions.
	[_unit, "grenade"] call bcombat_fnc_hop_stop;
	// The running task's cleanup (if any) lifts its pins, stop_clear ends a fire pause and task_rejoin ends a cover
	// hold ("grenade", task.sqf). With no task running, task_clear does only the last two.
	[_unit, scriptNull, false, "grenade"] call bcombat_fnc_task_clear;
	// A stance bCombat set (a suppression crouch or prone) gives way; a mission's stance order stays.
	if ((_unit getVariable ["bcombat_stance", ""]) != "" && { toUpper (unitPos _unit) == toUpper (_unit getVariable ["bcombat_stance", ""]) }) then {
		_unit setUnitPosWeak "AUTO";
		_unit setVariable ["bcombat_stance", nil];
	};
	[_unit, "grenade"] call bcombat_fnc_lean_exit;
	_unit setVariable ["bcombat_peek_stance", nil];

	if (_first) then {
		[_unit, "grenade", "evading", "none", format ["%1 m", (round (_distance * 10)) / 10]] call bcombat_fnc_owner_log;
	};
};
