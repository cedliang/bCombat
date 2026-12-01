// Contract test for live throwable dispatch and cleanup.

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
private _post = getPosATL _unit;

private _savedDegrade = bcombat_degradation_distance;
bcombat_degradation_distance = -1;

{ _unit removeMagazines _x; } forEach ["HandGrenade", "MiniGrenade", "SmokeShell", "SmokeShellGreen", "SmokeShellRed"];

_unit setVariable ["BCT_throwMagazines", []];
_unit addEventHandler ["FiredMan", {
	params ["_thrower", "_weapon", "_muzzle", "_mode", "_ammo", "_magazine"];
	if (_weapon == "Throw") then {
		(_thrower getVariable "BCT_throwMagazines") pushBack _magazine;
	};
}];

{
	_x params ["_throwType", "_magazine"];
	_unit addMagazine _magazine;
	_unit setUnitCombatMode "GREEN";
	if (_throwType == "frag") then {
		[[_unit, "bcombat_fnc_task_throw", bcombat_task_prio_throw, [_target, _throwType]] call bcombat_fnc_task_set, "individual hold fire should block fragmentation grenades"] call BCT_assertFalse;
		_unit setUnitCombatMode "YELLOW";
	};
	if (_throwType == "smoke") then {
		_unit enableAI "PATH";
		doStop _unit;
	};
	private _started = [_unit, "bcombat_fnc_task_throw", bcombat_task_prio_throw, [_target, _throwType]] call bcombat_fnc_task_set;
	[_started, format ["%1 task should be accepted", _throwType]] call BCT_assertTrue;
	[{ currentWeapon _unit == "Throw" }, 2, 0.02] call BCT_waitUntil;
	[_unit checkAIFeature "AUTOTARGET" && { _unit checkAIFeature "TARGET" }, "stationary throw should preserve targeting during the throw"] call BCT_assertTrue;
	// Freshly added magazines can take several seconds to reload into the Throw muzzle.
	private _fired = [{ _magazine in (_unit getVariable "BCT_throwMagazines") }, 9, 0.02] call BCT_waitUntil;
	[_fired, format ["%1 task should fire %2 via FiredMan", _throwType, _magazine]] call BCT_assertTrue;
	private _finished = [{ !([_unit] call bcombat_fnc_has_task) }, 4, 0.05] call BCT_waitUntil;
	[_finished, format ["%1 task should complete", _throwType]] call BCT_assertTrue;
	[_unit distance2D _post < 2, "defender should throw in place"] call BCT_assertTrue;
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
// Release STOP from the smoke trial so the unit is mobile and would actually receive forceSpeed 0 without takeover.
_unit doFollow _unit;
private _mobileBeforeTakeover = [{ [_unit] call bcombat_fnc_can_reposition }, 3, 0.05] call BCT_waitUntil;
[_mobileBeforeTakeover, "thrower should be mobile before Zeus takeover check"] call BCT_assertTrue;

// Model a same-owner Zeus takeover between dispatch and scheduled execution.
_unit addMagazine "MiniGrenade";
private _firedBeforeTakeover = count (_unit getVariable "BCT_throwMagazines");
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
[count (_unit getVariable "BCT_throwMagazines"), _firedBeforeTakeover, "queued frag task must not fire once Zeus owns control"] call BCT_assertEqual;
[_unit getVariable ["bcombat_grenade_time", -1], _clockBeforeTakeover, "canceled throw must preserve the previous frag cooldown"] call BCT_assertEqual;
_unit setVariable ["BIS_fnc_moduleRemoteControl_owner", nil];
[_unit] call bcombat_fnc_task_clear;

bcombat_degradation_distance = _savedDegrade;
[[_unit, _target]] call BCT_cleanup;
