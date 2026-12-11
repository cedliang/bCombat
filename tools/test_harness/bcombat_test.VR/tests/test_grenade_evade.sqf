// Roadmap F2: an enemy hand grenade near a soldier lifts bCombat's pins and keeps bCombat off the soldier until it
// has gone off, so nothing bCombat does holds the soldier beside it (lib/grenade_evade.sqf). Grenade events go through the real
// Suppressed handler (bcombat_fnc_eh_suppressed) with a live grenade object far from anyone, so its fuse ends it.

private _savedDegrade = bcombat_degradation_distance;
private _savedSmoke = bcombat_allow_smoke_grenades;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;

private _base = [6400, 3600, 0];
private _grp = createGroup [west, true];
private _ldr = _grp createUnit ["B_Soldier_F", _base, [], 0, "NONE"];
private _sub = _grp createUnit ["B_Soldier_F", _base vectorAdd [6, 0, 0], [], 0, "NONE"];
private _enemy = [east, _base vectorAdd [0, 60, 0]] call BCT_spawnUnit;
private _friend = [west, _base vectorAdd [0, -60, 0]] call BCT_spawnUnit;
{ _x disableAI "ALL"; _x allowDamage false; removeAllWeapons _x; } forEach [_enemy, _friend];
{ _x allowDamage false; _x allowFleeing 0; } forEach [_ldr, _sub];
_ldr disableAI "PATH";
_grp setBehaviour "COMBAT";
_grp setCombatMode "BLUE";
{ [_x, 8] call BCT_waitUnitInit; } forEach [_ldr, _sub, _enemy, _friend];
{ _x reveal [_enemy, 4]; } forEach [_ldr, _sub];

// A live grenade thrown by _thrower, far from everyone (its fuse, not its blast, is what the test needs).
private _liveGrenade = {
	params ["_thrower", "_offset"];
	private _p = _base vectorAdd _offset;
	private _g = createVehicle ["GrenadeHand", _p, [], 0, "CAN_COLLIDE"];
	_g setPosATL _p;
	_g setShotParents [_thrower, _thrower];
	_g
};
private _grenadeEvent = {
	params ["_unit", "_grenade", "_thrower"];
	isNil { [_unit, 2.5, _thrower, _thrower, _grenade, typeOf _grenade] call bcombat_fnc_eh_suppressed; };
};

// --- G1: a friendly grenade changes nothing.
private _gFriendly = [_friend, [0, -400, 0]] call _liveGrenade;
[_sub, _gFriendly, _friend] call _grenadeEvent;
[[_sub] call bcombat_fnc_grenade_evading, "G1: a friendly grenade should not take bCombat off the soldier"] call BCT_assertFalse;
[[_sub, 0] call bcombat_fnc_owner_may_act, "G1: after a friendly grenade bCombat may still act"] call BCT_assertTrue;

// --- G2: a cover hold's STOP is handed back at once, and nothing new starts until the grenade has gone.
[_sub] call bcombat_fnc_task_clear;
doStop _sub;
[{ currentCommand _sub == "STOP" }, 3, 0.05] call BCT_waitUntil;
isNil {
	[_sub, _ldr, getPosATL _sub, []] call bcombat_fnc_cover_claim_move;
	[_sub, "move", ["STOP", getPosATL _sub]] call bcombat_fnc_owner_note_issued;
	[_sub, time + 30, time + 60, 5, _enemy] call bcombat_fnc_cover_hold_begin;
};
[[_sub, "move"] call bcombat_fnc_owner_holds, "G2 fixture: the soldier should hold cover"] call BCT_assertTrue;
private _g2 = [_enemy, [400, 0, 0]] call _liveGrenade;
[_sub, _g2, _enemy] call _grenadeEvent;
[[_sub] call bcombat_fnc_grenade_evading, "G2: an enemy grenade should take bCombat off the soldier"] call BCT_assertTrue;
[[_sub, "move"] call bcombat_fnc_owner_holds, "G2: the cover hold should end at once"] call BCT_assertFalse;
[([_sub, "released"] call BCT_ownerLastEntry) param [5, ""], "grenade", "G2: the decision log should name the grenade as the release"] call BCT_assertEqual;
private _unstopped = [{ currentCommand _sub != "STOP" }, 2, 0.05] call BCT_waitUntil;
[_unstopped, format ["G2: the soldier should not be left in bCombat's STOP (command=%1)", currentCommand _sub]] call BCT_assertTrue;
[[_sub, 100] call bcombat_fnc_owner_may_act, "G2: no bCombat action may start while the grenade is live"] call BCT_assertFalse;
[[_sub, "bcombat_fnc_task_fire", 100, [_enemy, 1]] call bcombat_fnc_task_set, "G2: task_set should refuse while the grenade is live"] call BCT_assertFalse;
// The same grenade reported again (a second Suppressed event) changes nothing.
[_sub, _g2, _enemy] call _grenadeEvent;
[count ([_sub, "evading"] call BCT_ownerEntries), 1, "G2: one grenade should be logged once"] call BCT_assertEqual;
private _gone = [{ isNull _g2 }, 10, 0.1] call BCT_waitUntil;
[_gone, "G2 fixture: the grenade should go off"] call BCT_assertTrue;
private _back = [{ !([_sub] call bcombat_fnc_grenade_evading) }, 2, 0.05] call BCT_waitUntil;
[_back, "G2: bCombat should take the soldier back shortly after the grenade has gone off"] call BCT_assertTrue;
[[_sub, 0] call bcombat_fnc_owner_may_act, "G2: after the grenade bCombat may act again"] call BCT_assertTrue;

// --- G3: a running task (a smoke throw's freeze: forceSpeed 0, FSM off) ends through the task system, and bCombat's
// own prone is lifted while a mission stance order would stay.
[_sub] call bcombat_fnc_task_clear;
_sub doFollow _ldr;
private _thrown = [_sub, "bcombat_fnc_task_throw", bcombat_task_prio_throw, [_enemy, "smoke"]] call bcombat_fnc_task_set;
private _frozen = _thrown && { [{ getForcedSpeed _sub == 0 }, 3, 0.05] call BCT_waitUntil };
if (_frozen) then {
	_sub setUnitPosWeak "DOWN";
	_sub setVariable ["bcombat_stance", "Down"];
	private _g3 = [_enemy, [-400, 0, 0]] call _liveGrenade;
	[_sub, _g3, _enemy] call _grenadeEvent;
	[[_sub] call bcombat_fnc_task_get_name, "", "G3: the throw should end"] call BCT_assertEqual;
	[getForcedSpeed _sub != 0, format ["G3: the throw's speed lock should be lifted (forcedSpeed=%1)", getForcedSpeed _sub]] call BCT_assertTrue;
	[_sub checkAIFeature "FSM", "G3: the throw's FSM lock should be lifted"] call BCT_assertTrue;
	[toUpper (unitPos _sub), "AUTO", "G3: bCombat's own prone should give way"] call BCT_assertEqual;
	deleteVehicle _g3;
} else {
	[_frozen, "G3 fixture: the throw should freeze the soldier"] call BCT_assertTrue;
};
_sub setVariable ["bcombat_grenade_evade", nil];

// --- G4: a mission stance order is not bCombat's to lift.
_sub setUnitPos "DOWN";
_sub setVariable ["bcombat_stance", nil];
private _g4 = [_enemy, [0, 400, 0]] call _liveGrenade;
[_sub, _g4, _enemy] call _grenadeEvent;
[toUpper (unitPos _sub), "DOWN", "G4: a mission's stance order should stay"] call BCT_assertEqual;
deleteVehicle _g4;
_sub setUnitPos "AUTO";
_sub setVariable ["bcombat_grenade_evade", nil];

bcombat_degradation_distance = _savedDegrade;
bcombat_allow_smoke_grenades = _savedSmoke;
[[_ldr, _sub, _enemy, _friend, _grp]] call BCT_cleanup;
