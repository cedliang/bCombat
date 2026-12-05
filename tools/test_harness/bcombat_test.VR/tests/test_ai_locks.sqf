// Roadmap G1: bCombat respects disableAI "HEARING" and the group-level ignoreTarget.
private _base = [8200, 8200, 0];
private _listener = [east, _base] call BCT_spawnUnit;
private _shooter = [west, _base vectorAdd [0, 120, 0]] call BCT_spawnUnit;
private _units = [_listener, _shooter];
{ _x allowDamage false; _x disableAI "MOVE"; _x disableAI "FIREWEAPON"; } forEach _units;
[_listener] call BCT_waitUnitInit;
[_shooter] call BCT_waitUnitInit;

// 1. HEARING: a deaf leader gets nothing from a gunshot alert; a hearing one does.
private _savedReveal = bcombat_fnc_reveal;
private _savedInvestigate = bcombat_allow_investigate;
bcombat_allow_investigate = false;
BCT_locksRevealed = [];
bcombat_fnc_reveal = { BCT_locksRevealed pushBack (_this select 0); };

_listener disableAI "HEARING";
[_shooter, objNull, getPosATL _shooter, 300] call bcombat_fnc_soundalert;
[_listener in BCT_locksRevealed, "a leader with HEARING disabled should not react to a gunshot alert"] call BCT_assertFalse;

_listener enableAI "HEARING";
[_shooter, objNull, getPosATL _shooter, 300] call bcombat_fnc_soundalert;
[_listener in BCT_locksRevealed, "a leader with HEARING enabled should react to a gunshot alert"] call BCT_assertTrue;

bcombat_fnc_reveal = _savedReveal;
bcombat_allow_investigate = _savedInvestigate;

// 2. ignoreTarget: no fire or throw task, no standalone suppression and no reveal at an ignored target.
// FIREWEAPON back on, so the ignore order is the only reason left to refuse.
_listener enableAI "FIREWEAPON";
_listener reveal [_shooter, 4];
sleep 0.5;
[[_listener, _shooter] call bcombat_fnc_is_target_ignored, "a revealed target should not read as ignored"] call BCT_assertFalse;

(group _listener) ignoreTarget [_shooter, true];
sleep 0.5;
[[_listener, _shooter] call bcombat_fnc_is_target_ignored, "ignoreTarget should read as ignored"] call BCT_assertTrue;
[
	[_listener, "bcombat_fnc_task_fire", bcombat_task_prio_hit_return_fire, [_shooter, 2]] call bcombat_fnc_task_set,
	"task_set should refuse a fire task at an ignored target"
] call BCT_assertFalse;
[
	[_listener, "bcombat_fnc_task_throw", bcombat_task_prio_throw, [_shooter, "frag", ""]] call bcombat_fnc_task_set,
	"task_set should refuse a throw at an ignored target"
] call BCT_assertFalse;
[[_listener, _shooter, 5] call bcombat_fnc_suppress, "suppress should refuse an ignored target"] call BCT_assertFalse;

private _savedAllowReveal = bcombat_allow_reveal;
bcombat_allow_reveal = true;
[_listener, _shooter] call bcombat_fnc_reveal;
sleep 0.5;
[_listener knowsAbout _shooter, 0, "reveal should leave an ignored target unknown"] call BCT_assertEqual;
bcombat_allow_reveal = _savedAllowReveal;

// Lifting the order lets the soldier engage again.
(group _listener) ignoreTarget [_shooter, false];
_listener reveal [_shooter, 4];
sleep 0.5;
[[_listener, _shooter] call bcombat_fnc_is_target_ignored, "a lifted ignoreTarget should no longer read as ignored"] call BCT_assertFalse;
[
	[_listener, "bcombat_fnc_task_fire", bcombat_task_prio_hit_return_fire, [_shooter, 2]] call bcombat_fnc_task_set,
	"task_set should accept a fire task once the target is no longer ignored"
] call BCT_assertTrue;
[_listener] call bcombat_fnc_task_clear;

[_units] call BCT_cleanup;
