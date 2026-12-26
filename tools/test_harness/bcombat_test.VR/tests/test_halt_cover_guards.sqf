private _base = [6200, 3000, 0];
#include "halt_setup.sqf"
// G1. Halt detection: the squad stands, so it is halted once the leader has stood still for the settle time.
private _halted = [{ ([_grp] call bcombat_fnc_group_halt_state) select 0 }, 12, 0.2] call BCT_waitUntil;
[_halted, "G1: a waypointless squad standing still should count as halted"] call BCT_assertTrue;
private _settled = [{
	vectorMagnitude (velocity _sub) < 0.2 && { currentCommand _sub == "" }
}, 15, 0.2] call BCT_waitUntil;
[_settled, format ["fixture: the member should settle near its slot (gap %1 m, command %2)", round ((formationPosition _sub) distance2D _sub), currentCommand _sub]] call BCT_assertTrue;
private _epoch0 = ([_grp] call bcombat_fnc_group_halt_state) select 1;
private _ldrHome = getPosATL _ldr;
_ldr doMove (_ldrHome vectorAdd [0, -12, 0]);
private _broke = [{ (([_grp] call bcombat_fnc_group_halt_state) select 1) > _epoch0 }, 3, 0.05] call BCT_waitUntil;
[_broke, "G1: a leader that moves off should break the halt"] call BCT_assertTrue;
[([_grp] call bcombat_fnc_group_halt_state) select 0, "G1: a moving squad should not count as halted"] call BCT_assertFalse;
_halted = [{ ([_grp] call bcombat_fnc_group_halt_state) select 0 }, 25, 0.2] call BCT_waitUntil;
[_halted, "G1: the squad should count as halted again once the leader has arrived"] call BCT_assertTrue;
private _epoch1 = ([_grp] call bcombat_fnc_group_halt_state) select 1;
private _wp = _grp addWaypoint [getPosATL _ldr, 0];
_wp setWaypointType "HOLD";
private _wpEpoch = ([_grp] call bcombat_fnc_group_halt_state) select 1;
[_wpEpoch > _epoch1, "G1: a new waypoint should break the halt"] call BCT_assertTrue;
_halted = [{ ([_grp] call bcombat_fnc_group_halt_state) select 0 }, 25, 0.2] call BCT_waitUntil;
[_halted, "G1: a squad that reached its HOLD waypoint should count as halted"] call BCT_assertTrue;
deleteWaypoint _wp;

#include "halt_wall.sqf"
// Guards: each would otherwise move the member (M1 shows it does with none of them).
[[{}, _sub, _enemy, false] call _try, "", "G2: the setting off should keep the member in place"] call BCT_assertEqual;
bcombat_cover_mode = 0;
[[] call _try, "", "G2: cover for leaders only should keep the member in place"] call BCT_assertEqual;
bcombat_cover_mode = _savedMode;
[[{ _sub setVariable ["bcombat_suppression_time", time - 1]; }] call _try, "", "G2: fire a second ago should leave the member to evasive cover"] call BCT_assertEqual;
_sub setVariable ["bcombat_suppression_time", -1e6];
[[{ _sub disableAI "PATH"; }] call _try, "", "G2: a PATH lock should keep the member in place"] call BCT_assertEqual;
_sub enableAI "PATH";
private _hidden = [east, _base vectorAdd [0, 1500, 0]] call BCT_spawnUnit;
_hidden disableAI "ALL";
removeAllWeapons _hidden;
_cleanup append [_hidden, group _hidden];
[[{}, _sub, _hidden] call _try, "", "G2: an enemy the member does not know should not move it"] call BCT_assertEqual;
private _close = [east, _subHome vectorAdd [0, 10, 0]] call BCT_spawnUnit;
_close disableAI "ALL";
removeAllWeapons _close;
_close allowDamage false;
_cleanup append [_close, group _close];
_sub reveal [_close, 4];
[{ ([_sub, _close] call bcombat_fnc_get_threat_anchor) select 0 }, 5, 0.1] call BCT_waitUntil;
[[{}, _sub, _close] call _try, "", "G2: an enemy 10 m away should not move the member"] call BCT_assertEqual;
deleteVehicle _close;
// An order of its own: a doMove takes the member out of its formation (asked before it has started walking).
[[{ _sub doMove (_subHome vectorAdd [0, -30, 0]); }] call _try, "", "G2: a member with an order of its own should keep it"] call BCT_assertEqual;
_sub doFollow _ldr;
_settled = [{ currentCommand _sub == "" && { vectorMagnitude (velocity _sub) < 0.2 } }, 10, 0.2] call BCT_waitUntil;
[_settled, "fixture: the member should follow its formation again"] call BCT_assertTrue;

// W1. A mission's HOLD area bounds the spot too: with a 2 m HOLD waypoint where the leader stands, the wall's lee is
// out of bounds and the member stays. The leader needs PATH to complete a waypoint, even one where it stands.
_ldr enableAI "PATH";
private _wpHold = _grp addWaypoint [getPosATL _ldr, 0];
_wpHold setWaypointType "HOLD";
_wpHold setWaypointCompletionRadius 2;
_grp setCurrentWaypoint _wpHold;
_halted = [{ ([_grp] call bcombat_fnc_group_halt_state) select 0 }, 15, 0.2] call BCT_waitUntil;
[_halted, "W1 fixture: the squad should be halted at its HOLD waypoint"] call BCT_assertTrue;
[[] call _try, "", "W1: a spot outside the mission's HOLD area should keep the member in place"] call BCT_assertEqual;
deleteWaypoint _wpHold;
_halted = [{ ([_grp] call bcombat_fnc_group_halt_state) select 0 }, 15, 0.2] call BCT_waitUntil;
[_halted, "W1 fixture: the squad should be halted again without the waypoint"] call BCT_assertTrue;
_ldr disableAI "PATH";
_ldr setDir 0;
_grp setFormDir 0;
_settled = [{ currentCommand _sub == "" && { vectorMagnitude (velocity _sub) < 0.2 } }, 10, 0.2] call BCT_waitUntil;
[_settled, "W1 fixture: the member should follow its formation again"] call BCT_assertTrue;


#include "halt_own.sqf"
#include "halt_cleanup.sqf"
