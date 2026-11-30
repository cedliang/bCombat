// An unarmed target lets us count scripted shots without provoking native self-defence.
private _leader = [west, [2800, 3000, 0]] call BCT_spawnUnit;
private _group = group _leader;
private _soldier = _group createUnit ["B_Soldier_F", [2805, 3000, 0], [], 0, "NONE"];
private _target = [east, [2805, 3050, 0]] call BCT_spawnUnit;
{
	removeAllWeapons _x;
	_x disableAI "ALL";
} forEach [_leader, _target];
_target allowDamage false;
_soldier disableAI "MOVE";
_soldier disableAI "AUTOCOMBAT";
_soldier disableAI "AUTOTARGET";
_soldier setDir (_soldier getDir _target);
_group setCombatMode "YELLOW";
_soldier setUnitCombatMode "GREEN";
[[_soldier] call BCT_waitUnitInit, "rifleman should initialize"] call BCT_assertTrue;
_soldier setVariable ["BCT_fired", false];
_soldier addEventHandler ["FiredMan", { (_this select 0) setVariable ["BCT_fired", true]; }];
_soldier reveal [_target, 4];

private _returnFire = [_soldier, "bcombat_fnc_task_fire", bcombat_task_prio_hit_return_fire, [_target, 2]];
{
	_soldier setUnitCombatMode _x;
	[_returnFire call bcombat_fnc_task_set, format ["individual %1 should block scripted return fire", _x]] call BCT_assertFalse;
} forEach ["BLUE", "WHITE", "GREEN"];
sleep 5;
[_soldier getVariable "BCT_fired", "rifleman on hold fire should fire no shots"] call BCT_assertFalse;
[unitCombatMode _soldier, "GREEN", "individual hold-fire order should persist"] call BCT_assertEqual;
[combatMode _group, "YELLOW", "group should remain on open fire"] call BCT_assertEqual;

_soldier setUnitCombatMode "YELLOW";
[_returnFire call bcombat_fnc_task_set, "lifting individual hold fire should permit the same task"] call BCT_assertTrue;
[{ _soldier getVariable "BCT_fired" }, 5, 0.05] call BCT_waitUntil;
[_soldier getVariable "BCT_fired", "rifleman should fire once released"] call BCT_assertTrue;
[[_target, _soldier, _leader]] call BCT_cleanup;
