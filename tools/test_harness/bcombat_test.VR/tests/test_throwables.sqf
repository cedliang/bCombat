// Contract test for live throwable dispatch and cleanup.
// The throw keeps the rifle in hand (no swap to the Throw weapon), faces the target when the grenade leaves,
// and releases a mobile thrower promptly after the release instead of holding it for a fixed 2.5 s.

private _unit = [west, [2900, 2200, 0]] call BCT_spawnUnit;
private _target = [west, [2900, 2170, 0]] call BCT_spawnUnit;
_unit allowDamage false;
_target allowDamage false;
_target disableAI "ALL";
_unit disableAI "PATH";
_unit setDir 0;
_unit setUnitPos "UP";
(group _unit) setCombatMode "YELLOW";
(group _unit) setBehaviour "COMBAT";

private _initialized = [_unit, 4] call BCT_waitUnitInit;
[_initialized, "unit should initialize before live throwable tests"] call BCT_assertTrue;
call BCT_beginThrowControl;
private _post = getPosATL _unit;
private _rifle = primaryWeapon _unit;

private _savedDegrade = bcombat_degradation_distance;
bcombat_degradation_distance = -1;

{ _unit removeMagazines _x; } forEach ["HandGrenade", "MiniGrenade", "SmokeShell", "SmokeShellGreen", "SmokeShellRed", "SmokeShellBlue"];

// Each throw logs [time, magazine, |bearing to target|] when the grenade leaves the hand.
_unit setVariable ["BCT_throws", []];
_unit setVariable ["BCT_target", _target];
_unit addEventHandler ["FiredMan", {
	params ["_thrower", "_weapon", "_muzzle", "_mode", "_ammo", "_magazine"];
	if (_weapon == "Throw") then {
		private _bearing = abs ([_thrower, _thrower getVariable "BCT_target"] call bcombat_fnc_relativeDirTo_signed);
		(_thrower getVariable "BCT_throws") pushBack [time, _magazine, _bearing];
	};
}];
// Flags any frame in which the thrower holds the Throw weapon.
_unit setVariable ["BCT_heldThrow", false];
private _watch = [_unit] spawn {
	params ["_unit"];
	while { alive _unit } do {
		if (currentWeapon _unit == "Throw") then { _unit setVariable ["BCT_heldThrow", true]; };
		sleep 0.02;
	};
};

private _throwOf = {
	params ["_magazine"];
	private _i = (_unit getVariable "BCT_throws") findIf { (_x select 1) == _magazine };
	if (_i < 0) exitWith { [] };
	(_unit getVariable "BCT_throws") select _i
};

{
	_x params ["_throwType", "_magazine"];
	_unit addMagazine _magazine;
	_unit setUnitCombatMode "GREEN";
	if (_throwType == "frag") then {
		[[_unit, "bcombat_fnc_task_throw", bcombat_task_prio_throw, [_unit, _target, _throwType] call BCT_throwArgs] call bcombat_fnc_task_set, "individual hold fire should block fragmentation grenades"] call BCT_assertFalse;
		_unit setUnitCombatMode "YELLOW";
	};
	if (_throwType == "smoke") then {
		_unit enableAI "PATH";
		doStop _unit;
	};
	_unit setDir 0;
	private _started = [_unit, "bcombat_fnc_task_throw", bcombat_task_prio_throw, [_unit, _target, _throwType] call BCT_throwArgs] call bcombat_fnc_task_set;
	[_started, format ["%1 task should be accepted", _throwType]] call BCT_assertTrue;
	[{ !isNil { _unit getVariable "bcombat_throw_override" } }, 2, 0.02] call BCT_waitUntil;
	[_unit checkAIFeature "AUTOTARGET" && { _unit checkAIFeature "TARGET" }, "stationary throw should preserve targeting during the throw"] call BCT_assertTrue;
	// A freshly added magazine loads into its muzzle for about 3 s after selectThrowable.
	private _fired = [{ !((_magazine call _throwOf) isEqualTo []) }, 9, 0.02] call BCT_waitUntil;
	[_fired, format ["%1 task should fire %2 via FiredMan %3", _throwType, _magazine, [_unit] call BCT_ownerEntries]] call BCT_assertTrue;
	private _finished = [{ !([_unit] call bcombat_fnc_has_task) }, 4, 0.05] call BCT_waitUntil;
	[_finished, format ["%1 task should complete", _throwType]] call BCT_assertTrue;
	[_unit distance2D _post < 2, "defender should throw in place"] call BCT_assertTrue;
	if (_fired) then {
		[((_magazine call _throwOf) select 2) <= 30, format ["%1 throw should face the target from a 180-degree start (bearing %2)", _throwType, (_magazine call _throwOf) select 2]] call BCT_assertTrue;
	};
	[_unit getVariable "BCT_heldThrow", format ["%1 throw must keep the rifle in hand (no Throw weapon)", _throwType]] call BCT_assertFalse;
	[currentWeapon _unit, _rifle, format ["%1 throw should leave the rifle selected", _throwType]] call BCT_assertEqual;
	if (_throwType == "frag") then {
		[_unit checkAIFeature "PATH", "frag should preserve the mission PATH lock"] call BCT_assertFalse;
	} else {
		[currentCommand _unit, "STOP", "smoke should preserve the mission STOP"] call BCT_assertEqual;
	};
	private _clock = ["bcombat_grenade_time", "bcombat_smoke_grenade_time"] select (_throwType == "smoke");
	[!isNil { _unit getVariable _clock }, format ["%1 cooldown should start after FiredMan", _throwType]] call BCT_assertTrue;
	if (!_finished) then { [_unit] call bcombat_fnc_task_clear; };
	_unit removeMagazines _magazine;
} forEach [["frag", "MiniGrenade"], ["smoke", "SmokeShellRed"]];

_unit setUnitCombatMode "YELLOW";
// Release STOP from the smoke trial so the unit is mobile and receives the windup hold.
_unit doFollow _unit;
private _mobile = [{ [_unit] call bcombat_fnc_can_reposition }, 3, 0.05] call BCT_waitUntil;
[_mobile, "thrower should be mobile before the mobile-throw checks"] call BCT_assertTrue;

// A mobile thrower is held during the windup and released right after the grenade leaves the hand.
_unit addMagazine "HandGrenade";
_unit setDir 0;
_unit setVariable ["BCT_heldThrow", false];
private _mobileStarted = [_unit, "bcombat_fnc_task_throw", bcombat_task_prio_throw, [_target, "frag"]] call bcombat_fnc_task_set;
[_mobileStarted, "mobile frag task should be accepted"] call BCT_assertTrue;
private _held = [{ getForcedSpeed _unit == 0 }, 1, 0.02] call BCT_waitUntil;
[_held, "mobile thrower should be held during the windup"] call BCT_assertTrue;
private _mobileFired = [{ !(("HandGrenade" call _throwOf) isEqualTo []) }, 9, 0.02] call BCT_waitUntil;
[_mobileFired, "mobile frag should be thrown"] call BCT_assertTrue;
private _releasedAt = -1;
if ([{ !([_unit] call bcombat_fnc_has_task) }, 3, 0.02] call BCT_waitUntil) then { _releasedAt = time; };
private _firedAt = ("HandGrenade" call _throwOf) param [0, 1e9];
private _tail = _releasedAt - _firedAt;
diag_log format ["[BCOMBAT_TEST] INFO test_throwables mobile release tail=%1 s throws=%2", _tail, _unit getVariable "BCT_throws"];
[_releasedAt >= 0 && { _tail < 1.3 }, format ["mobile thrower should be released within 1.3 s of the throw, not 2.5 s (tail %1 s)", _tail]] call BCT_assertTrue;
[getForcedSpeed _unit, -1, "mobile thrower should get its speed back"] call BCT_assertEqual;
[_unit checkAIFeature "FSM" && { _unit checkAIFeature "TARGET" } && { _unit checkAIFeature "AUTOTARGET" }, "mobile thrower should get FSM and targeting back"] call BCT_assertTrue;
[_unit getVariable "BCT_heldThrow", "mobile throw must keep the rifle in hand (no Throw weapon)"] call BCT_assertFalse;

// A throw cut after forceWeaponFire but before the grenade leaves the hand (e.g. a grenade-evade clear) still
// gets the throw distance and starts the cooldown: the override survives the cleanup until FiredMan.
_unit addMagazine "HandGrenade";
private _cutStarted = [_unit, "bcombat_fnc_task_throw", bcombat_task_prio_throw, [_target, "frag"]] call bcombat_fnc_task_set;
[_cutStarted, "frag task for the cut-throw case should be accepted"] call BCT_assertTrue;
private _issued = [{ ((_unit getVariable ["bcombat_throw_override", []]) param [3, -1]) >= 0 }, 9, 0.01] call BCT_waitUntil;
[_issued, "cut-throw case should reach forceWeaponFire"] call BCT_assertTrue;
private _cutThrows = count (_unit getVariable "BCT_throws");
sleep 0.2;
private _cutAt = time;
[_unit] call bcombat_fnc_task_clear;
private _cutFired = [{ count (_unit getVariable "BCT_throws") > _cutThrows }, 3, 0.02] call BCT_waitUntil;
if (_cutFired) then {
	[(_unit getVariable ["bcombat_grenade_time", -1]) >= _cutAt, "a throw cut after forceWeaponFire should still start the frag cooldown"] call BCT_assertTrue;
} else {
	diag_log "[BCOMBAT_TEST] INFO test_throwables: the engine dropped the cut throw; override deadline checked only";
};
private _cutCleared = [{ isNil { _unit getVariable "bcombat_throw_override" } }, 3, 0.05] call BCT_waitUntil;
[_cutCleared, "the kept override should be gone after FiredMan or its deadline"] call BCT_assertTrue;
_unit removeMagazines "HandGrenade";

// A throw that cannot happen (its magazine is gone) releases the soldier within the windup cap.
_unit addMagazine "HandGrenade";
private _failStarted = [_unit, "bcombat_fnc_task_throw", bcombat_task_prio_throw, [_target, "frag"]] call bcombat_fnc_task_set;
[_failStarted, "frag task for the failed-throw case should be accepted"] call BCT_assertTrue;
[{ !isNil { _unit getVariable "bcombat_throw_override" } }, 2, 0.02] call BCT_waitUntil;
private _throwsBefore = count (_unit getVariable "BCT_throws");
_unit removeMagazines "HandGrenade";
private _failReleased = [{ !([_unit] call bcombat_fnc_has_task) }, 8, 0.05] call BCT_waitUntil;
[_failReleased, "a throw without its magazine should release the soldier"] call BCT_assertTrue;
[count (_unit getVariable "BCT_throws"), _throwsBefore, "a throw without its magazine must not fire"] call BCT_assertEqual;
[getForcedSpeed _unit, -1, "a failed throw should restore the speed"] call BCT_assertEqual;
[isNil { _unit getVariable "bcombat_throw_override" }, "a failed throw should clear the override"] call BCT_assertTrue;
[currentWeapon _unit, _rifle, "a failed throw should leave the rifle selected"] call BCT_assertEqual;

// Model a same-owner Zeus takeover between dispatch and scheduled execution.
_unit addMagazine "MiniGrenade";
private _firedBeforeTakeover = count (_unit getVariable "BCT_throws");
private _clockBeforeTakeover = _unit getVariable ["bcombat_grenade_time", -1];
private _startedBeforeTakeover = false;
isNil {
	_startedBeforeTakeover = [_unit, "bcombat_fnc_task_throw", bcombat_task_prio_throw, [_target, "frag"]] call bcombat_fnc_task_set;
	_unit setVariable ["BIS_fnc_moduleRemoteControl_owner", _unit];
};
[_startedBeforeTakeover, "frag task should be accepted before takeover"] call BCT_assertTrue;
private _actedDuringTakeover = [{ getForcedSpeed _unit == 0 }, 1, 0.02] call BCT_waitUntil;
[_actedDuringTakeover, "queued frag task must not force a stop once Zeus owns control"] call BCT_assertFalse;
private _released = [{ !([_unit] call bcombat_fnc_has_task) }, 4, 0.05] call BCT_waitUntil;
[_released, "queued frag task should exit on takeover"] call BCT_assertTrue;
[count (_unit getVariable "BCT_throws"), _firedBeforeTakeover, "queued frag task must not fire once Zeus owns control"] call BCT_assertEqual;
[_unit getVariable ["bcombat_grenade_time", -1], _clockBeforeTakeover, "canceled throw must preserve the previous frag cooldown"] call BCT_assertEqual;
_unit setVariable ["BIS_fnc_moduleRemoteControl_owner", nil];
[_unit] call bcombat_fnc_task_clear;

terminate _watch;
// The throw controls saved the setting before this test changed it, so they restore last.
bcombat_degradation_distance = _savedDegrade;
call BCT_endThrowControl;
[[_unit, _target]] call BCT_cleanup;
