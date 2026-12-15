private _base = [6200, 2600, 0];
#include "halt_setup.sqf"
private _halted = false;
private _settled = false;
#include "halt_wall.sqf"
// M1. The member takes cover behind the wall, inside the leash, and holds there. _try puts it back on its slot first:
// the engine's formation may have walked it to the wall meanwhile (its own cover search in COMBAT).
_halted = [{ ([_grp] call bcombat_fnc_group_halt_state) select 0 }, 10, 0.2] call BCT_waitUntil;
[_halted, "M1 fixture: the squad should be halted"] call BCT_assertTrue;
// As before M2: _try's setPos does not stop a walk the engine has begun, and a moving member is no halt case (it
// walked at 2.2 m/s in the full suite, where this case followed another test's fight with no guard cases between).
private _still = [{ currentCommand _sub == "" && { vectorMagnitude (velocity _sub) < 0.2 } }, 15, 0.2] call BCT_waitUntil;
[_still, format ["M1 fixture: the member should stand still (command %1, %2 m/s)", currentCommand _sub, (vectorMagnitude velocity _sub) toFixed 1]] call BCT_assertTrue;
_sub setVariable ["bcombat_move_to_cover_checktime", 1234];
private _moved = [] call _try;
[_moved, "move", "M1: a halted member in the open should take cover near its slot"] call BCT_assertEqual;
private _req = [_sub, "requested"] call BCT_ownerLastEntry;
[_req param [3, ""], "halt", "M1: the request should name the halt trigger"] call BCT_assertEqual;
private _held = [{ ([_sub, "holding"] call BCT_ownerLastEntry) isNotEqualTo [] && { [_sub, "move"] call bcombat_fnc_owner_holds } }, 15, 0.1] call BCT_waitUntil;
[_held, format ["M1: the member should hold at its cover (last entry %1)", [_sub] call BCT_ownerLastEntry]] call BCT_assertTrue;
[_sub getVariable "bcombat_move_to_cover_checktime",1234,"halt leaves the reactive deadline alone"] call BCT_assertEqual;
// The destination is in the wall's lee. The soldier itself may stop up to 1 m short of it, at the edge of the lee:
// task_move_to_cover's arrival tolerance, a known cover-hold lead, not the halt posture's choice.
private _dest = ([_sub] call bcombat_fnc_cover_hold) param [1, []];
[_dest isNotEqualTo [] && { ([AGLToASL _dest, 0.6, _threatASL, _sub, _enemy] call bcombat_fnc_close_cover_probe) select 0 }, format ["M1: the cover should be in the wall's lee (%1, wall %2)", _dest, getPosATL _wall]] call BCT_assertTrue;
[_dest isNotEqualTo [] && { _sub distance2D _dest <= 2.3 }, format ["M1: the member should stand at its cover (%1 m off)", if (_dest isEqualTo []) then { -1 } else { _sub distance2D _dest }]] call BCT_assertTrue;
[_sub distance2D _slot <= 8.5, format ["M1: the cover should be within the leash (%1 m from the slot)", round (_sub distance2D _slot)]] call BCT_assertTrue;
private _hold = [_sub] call bcombat_fnc_cover_hold;
[_hold param [0, objNull], _ldr, "M1: the member's anchor should be its leader"] call BCT_assertEqual;
[((_hold param [4, 0]) - time) > 60, format ["M1: a halt hold should outlast a cover hold's 30 s cap (%1 s left)", round ((_hold param [4, 0]) - time)]] call BCT_assertTrue;
[[_sub] call bcombat_fnc_cover_halt_epoch, ([_grp] call bcombat_fnc_group_halt_state) select 1, "M1: the hold should record the squad's halt epoch"] call BCT_assertEqual;

// R1. Held past the quiet window, with the enemy in view and the squad halted, the member stays.
sleep 7;
isNil { [_sub] call bcombat_fnc_task_rejoin; };
[[_sub, "move"] call bcombat_fnc_owner_holds, format ["R1: the hold should stand while the squad is halted (last entry %1)", [_sub] call BCT_ownerLastEntry]] call BCT_assertTrue;

// R2. "combat over": the squad leaves COMBAT. AUTOCOMBAT off, or the engine takes it straight back to COMBAT.
{ _x disableAI "AUTOCOMBAT"; } forEach [_ldr, _sub];
_grp setBehaviour "AWARE";
private _aware = [{ behaviour _sub == "AWARE" }, 3, 0.05] call BCT_waitUntil;
[_aware, format ["R2 fixture: the member should leave COMBAT (behaviour %1)", behaviour _sub]] call BCT_assertTrue;
isNil { [_sub] call bcombat_fnc_task_rejoin; };
private _rel = [_sub, "released"] call BCT_ownerLastEntry;
[_rel param [5, ""], "combat over", format ["R2: leaving COMBAT should end a halt hold (last entry %1)", [_sub] call BCT_ownerLastEntry]] call BCT_assertEqual;
_grp setBehaviour "COMBAT";
{ _x enableAI "AUTOCOMBAT"; } forEach [_ldr, _sub];

// M2. Back on its slot, the member takes cover again; R3: the leader moving off ends the hold at once.
[{ currentCommand _sub == "" && { vectorMagnitude (velocity _sub) < 0.2 } }, 15, 0.2] call BCT_waitUntil;
[{ ([_grp] call bcombat_fnc_group_halt_state) select 0 }, 10, 0.2] call BCT_waitUntil;
_moved = [] call _try;
[_moved, "move", format ["M2: the member should take cover again (at %1 m from the slot)", round (_sub distance2D _slot)]] call BCT_assertEqual;
_held = [{ [_sub, "move"] call bcombat_fnc_owner_holds && { !([_sub] call bcombat_fnc_has_task) } }, 15, 0.1] call BCT_waitUntil;
[_held, "M2: the member should hold again"] call BCT_assertTrue;
_ldr enableAI "PATH";
// Under load the engine now and then drops a leader's doMove at once (command JOIN, then none, "DoNotPlan"; December
// 2026), and a leader that never moves never ends the halt. Give the order again until the leader is on its way.
private _ldrAway = getPosATL _ldr vectorAdd [0, -20, 0];
private _ldrGoing = [{
	if (currentCommand _ldr != "MOVE") then { _ldr doMove _ldrAway; };
	sleep 0.5;
	currentCommand _ldr == "MOVE" || { vectorMagnitude (velocity _ldr) > 0.5 }
}, 5, 0] call BCT_waitUntil;
[_ldrGoing, format ["R3 fixture: the leader should take up its move (command %1, %2)", currentCommand _ldr, expectedDestination _ldr]] call BCT_assertTrue;
private _gone = [{ !([_sub, "move"] call bcombat_fnc_owner_holds) }, 8, 0.1] call BCT_waitUntil;
_rel = [_sub, "released"] call BCT_ownerLastEntry;
[_gone && { (_rel param [5, ""]) == "squad moving" }, format ["R3: the squad moving off should end the hold (last entry %1)", [_sub] call BCT_ownerLastEntry]] call BCT_assertTrue;
[_rel param [4, ""], "doFollow anchor", "R3: the member should rejoin its leader"] call BCT_assertEqual;

#include "halt_cleanup.sqf"
