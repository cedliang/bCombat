private _base = [6200, 2200, 0];
#include "halt_setup.sqf"
#include "halt_return.sqf"
#include "halt_try.sqf"
private _subHome = getPosATL _sub;
// L1. The leader takes cover near where it stands and holds there too, as its own slot. The member is pinned so only
// the leader can move.
_sub disableAI "PATH";
[{ unitReady _ldr && { vectorMagnitude (velocity _ldr) < 0.2 } }, 30, 0.2] call BCT_waitUntil;
private _halted = [{ ([_grp] call bcombat_fnc_group_halt_state) select 0 }, 15, 0.2] call BCT_waitUntil;
[_halted, "L1 fixture: the squad should be halted"] call BCT_assertTrue;
// Start the leader settled in a crouch, as it is when the case runs first in a mission. A leader still getting up from
// prone (stance already reads CROUCH) sets off at a walk, and the engine then completes its doMove 1.5-1.8 m short, at
// the wall's open end, so the move ends "move order dropped"; from a settled crouch it goes at a run and bCombat stops
// it in the lee (December 2026; a known cover arrival defect, not the halt posture's). The case's setup hands the weak
// stance back to the engine in the same frame as the halt attempt, so no stance order remains.
_ldr setUnitPosWeak "Middle";
private _crouched = [{
	private _anim = animationState _ldr;
	stance _ldr == "CROUCH" && { (_anim select [0, 12]) == "amovpknlmstp" } && { (_anim find "ppne") < 0 } && { (_anim find "slow") < 0 }
}, 8, 0.1] call BCT_waitUntil;
[_crouched, format ["L1 fixture: the leader should settle in a crouch (stance %1, animation %2)", stance _ldr, animationState _ldr]] call BCT_assertTrue;
private _ldrWall = createVehicle ["Land_Stone_8m_F", (getPosATL _ldr) vectorAdd [-8, 3, 0], [], 0, "CAN_COLLIDE"];
_ldrWall setDir 0;
_walls pushBack _ldrWall;
_cleanup pushBack _ldrWall;
_ldr reveal [_enemy, 4];
[{ ([_ldr, _enemy] call bcombat_fnc_get_threat_anchor) select 0 }, 5, 0.1] call BCT_waitUntil;
sleep 0.5;
private _ldrThreat = ([_ldr, _enemy] call bcombat_fnc_get_threat_anchor) select 1;
[([_ldr, _ldrThreat, _enemy] call bcombat_fnc_unit_in_cover) select 0, "L1 fixture: the leader should stand in the open"] call BCT_assertFalse;
private _ldrPos0 = getPosATL _ldr;
private _moved = [{ _ldr setUnitPosWeak "AUTO"; }, _ldr] call _try;
[_moved, "move", "L1: a halted leader in the open should take cover near where it stands"] call BCT_assertEqual;
private _held = [{ [_ldr, "move"] call bcombat_fnc_owner_holds && { !([_ldr] call bcombat_fnc_has_task) } && { currentCommand _ldr == "STOP" } }, 15, 0.1] call BCT_waitUntil;
[_held, format ["L1: the leader should hold at its cover (last entry %1)", [_ldr] call BCT_ownerLastEntry]] call BCT_assertTrue;
[(([_ldr] call bcombat_fnc_cover_hold) param [0, objNull]) == _ldr, "L1: the leader should be its own anchor"] call BCT_assertTrue;
[_ldr distance2D _ldrPos0 <= 6.5, format ["L1: the leader's cover should be within 6 m (%1 m)", round (_ldr distance2D _ldrPos0)]] call BCT_assertTrue;
[([_grp] call bcombat_fnc_group_halt_state) select 0, "L1: a leader holding in cover should keep the squad halted"] call BCT_assertTrue;

// R4. A new waypoint ends the leader's hold, and the leader goes on.
private _wp2 = _grp addWaypoint [_ldrPos0 vectorAdd [0, -40, 0], 0];
_wp2 setWaypointType "MOVE";
_grp setCurrentWaypoint _wp2;
private _gone = [{ !([_ldr, "move"] call bcombat_fnc_owner_holds) }, 8, 0.1] call BCT_waitUntil;
private _rel = [_ldr, "released"] call BCT_ownerLastEntry;
[_gone && { (_rel param [5, ""]) == "squad moving" }, format ["R4: a new waypoint should end the leader's hold (last entry %1)", [_ldr] call BCT_ownerLastEntry]] call BCT_assertTrue;
private _goes = [{ currentCommand _ldr == "MOVE" || { vectorMagnitude (velocity _ldr) > 0.5 } }, 8, 0.1] call BCT_waitUntil;
[_goes, format ["R4: the leader should take up its waypoint (command %1)", currentCommand _ldr]] call BCT_assertTrue;


#include "halt_cleanup.sqf"
