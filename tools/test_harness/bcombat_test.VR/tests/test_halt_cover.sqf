// Roadmap A5: the halt posture (lib/halt.sqf). Once a squad has halted in combat, a soldier in the open takes cover
// near its formation slot (the leader near where it stands) and holds it until the squad moves on. The fixture is a
// leader and one member, BLUE so nobody fires, with an unarmed enemy 120 m north in the open. Walls are placed
// relative to the member's slot once the squad has settled. Calls to halt_try run inside isNil, so the maintenance
// tick cannot act between a case's set-up and its call.

private _savedDegrade = bcombat_degradation_distance;
private _savedDangerMax = bcombat_danger_max_distance;
private _savedAllow = bcombat_allow_halt_cover;
private _savedMode = bcombat_cover_mode;
private _savedSmoke = bcombat_allow_smoke_grenades;
private _savedInitiative = bcombat_allow_initiative;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
// The initiative layer would add peeks and bursts from the holds; this test is about the posture alone.
bcombat_allow_initiative = false;
// Off until the fixture has settled, so the maintenance tick does not move anyone before the walls stand.
bcombat_allow_halt_cover = false;

private _base = [6200, 3000, 0];
private _grp = createGroup [west, true];
private _ldr = _grp createUnit ["B_Soldier_F", _base, [], 0, "NONE"];
private _sub = _grp createUnit ["B_Soldier_F", _base vectorAdd [5, -5, 0], [], 0, "NONE"];
private _enemy = [east, _base vectorAdd [0, 120, 0]] call BCT_spawnUnit;
_enemy disableAI "ALL";
_enemy allowDamage false;
removeAllWeapons _enemy;
{
	_x allowDamage false;
	_x allowFleeing 0;
} forEach [_ldr, _sub];
_grp setBehaviour "COMBAT";
_grp setCombatMode "BLUE";
private _walls = [];
private _cleanup = [_ldr, _sub, _enemy, _grp, group _enemy];
{ [_x, 8] call BCT_waitUnitInit; } forEach [_ldr, _sub, _enemy];
{ _x reveal [_enemy, 4]; } forEach [_ldr, _sub];

private _fresh = [{
	([_sub, _enemy] call bcombat_fnc_get_target_knowledge) params ["_known", "_age"];
	_known && { _age >= 0 } && { _age < 2 } && { ([_sub, _enemy] call bcombat_fnc_get_threat_anchor) select 0 }
}, 10, 0.1] call BCT_waitUntil;
[_fresh, "fixture: the member should perceive and place the enemy"] call BCT_assertTrue;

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
_halted = [{ ([_grp] call bcombat_fnc_group_halt_state) select 0 }, 15, 0.2] call BCT_waitUntil;
[_halted, "G1: a squad that reached its HOLD waypoint should count as halted"] call BCT_assertTrue;
deleteWaypoint _wp;

// The leader stays put from here on, so only the member can take a halt move. It faces the enemy, and so does the
// formation: a leader that turned round later would swing the member's slot to the other side of it.
_ldr disableAI "PATH";
_ldr setDir 0;
_grp setFormDir 0;
_settled = [{
	vectorMagnitude (velocity _sub) < 0.2 && { currentCommand _sub == "" }
}, 20, 0.2] call BCT_waitUntil;
[_settled, "fixture: the member should settle near its slot again"] call BCT_assertTrue;
// Members in COMBAT stand a few metres off their slots (the engine's formation spreads them); put this one on its slot,
// so the walls below stand where the case expects relative to it.
// It can stand well off its slot (15 to 20 m in this fixture), and one setPos does not always take on a soldier the
// engine is about to walk, so place it until it stays.
private _slot = formationPosition _sub;
private _placed = [{
	_sub setPosATL _slot;
	sleep 0.5;
	_sub distance2D _slot < 1
}, 10, 0] call BCT_waitUntil;
[_placed, format ["fixture: the member should stay on its slot (%1 m off)", _sub distance2D _slot]] call BCT_assertTrue;
private _subHome = getPosATL _sub;

// A tall wall square to the enemy, its middle 7 m east and 3 m north of the slot: the member stands in the open 3 m
// beyond its end, and its lee is inside the 8 m leash and at least the 3 m shortest halt move away.
private _wall = createVehicle ["Land_Stone_8m_F", _slot vectorAdd [7, 3, 0], [], 0, "CAN_COLLIDE"];
_wall setDir 0;
_walls pushBack _wall;
_cleanup pushBack _wall;
sleep 0.5;
private _threatASL = ([_sub, _enemy] call bcombat_fnc_get_threat_anchor) select 1;
[([_sub, _threatASL, _enemy] call bcombat_fnc_unit_in_cover) select 0, "fixture: the member should stand in the open"] call BCT_assertFalse;

// The setting stays off between calls, so only these calls start halt moves; the tick still runs every hold's release.
private _try = {
	params [["_setup", {}], ["_unit", _sub], ["_threat", _enemy], ["_allow", true]];
	private _ret = "";
	isNil {
		bcombat_allow_halt_cover = _allow;
		_unit setVariable ["bcombat_halt_next", nil];
		// Every member case starts on the slot, in the open, wherever the engine's formation walked it meanwhile.
		if (_unit == _sub) then { _sub setPosATL _subHome; };
		call _setup;
		_ret = [_unit, _threat, false] call bcombat_fnc_halt_try;
		bcombat_allow_halt_cover = false;
	};
	_ret
};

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

// M1. The member takes cover behind the wall, inside the leash, and holds there. _try puts it back on its slot first:
// the engine's formation may have walked it to the wall meanwhile (its own cover search in COMBAT).
_halted = [{ ([_grp] call bcombat_fnc_group_halt_state) select 0 }, 10, 0.2] call BCT_waitUntil;
[_halted, "M1 fixture: the squad should be halted"] call BCT_assertTrue;
private _moved = [] call _try;
[_moved, "move", "M1: a halted member in the open should take cover near its slot"] call BCT_assertEqual;
private _req = [_sub, "requested"] call BCT_ownerLastEntry;
[_req param [3, ""], "halt", "M1: the request should name the halt trigger"] call BCT_assertEqual;
private _held = [{ ([_sub, "holding"] call BCT_ownerLastEntry) isNotEqualTo [] && { [_sub, "move"] call bcombat_fnc_owner_holds } }, 15, 0.1] call BCT_waitUntil;
[_held, format ["M1: the member should hold at its cover (last entry %1)", [_sub] call BCT_ownerLastEntry]] call BCT_assertTrue;
// The destination is in the wall's lee. The soldier itself may stop up to 1 m short of it, at the edge of the lee:
// task_move_to_cover's arrival tolerance, a known A8 lead, not the halt posture's choice.
private _dest = ([_sub] call bcombat_fnc_cover_hold) param [1, []];
[_dest isNotEqualTo [] && { ([AGLToASL _dest, 0.6, _threatASL, _sub, _enemy] call bcombat_fnc_close_cover_probe) select 0 }, format ["M1: the cover should be in the wall's lee (%1, wall %2)", _dest, getPosATL _wall]] call BCT_assertTrue;
[_dest isNotEqualTo [] && { _sub distance2D _dest <= 2.3 }, format ["M1: the member should stand at its cover (%1 m off)", if (_dest isEqualTo []) then { -1 } else { _sub distance2D _dest }]] call BCT_assertTrue;
[_sub distance2D _slot <= 8.5, format ["M1: the cover should be within the leash (%1 m from the slot)", round (_sub distance2D _slot)]] call BCT_assertTrue;
private _hold = [_sub] call bcombat_fnc_cover_hold;
[_hold param [0, objNull], _ldr, "M1: the member's anchor should be its leader"] call BCT_assertEqual;
[((_hold param [4, 0]) - time) > 60, format ["M1: a halt hold should outlast A8's 30 s cap (%1 s left)", round ((_hold param [4, 0]) - time)]] call BCT_assertTrue;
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
_ldr doMove (getPosATL _ldr vectorAdd [0, -20, 0]);
private _gone = [{ !([_sub, "move"] call bcombat_fnc_owner_holds) }, 8, 0.1] call BCT_waitUntil;
_rel = [_sub, "released"] call BCT_ownerLastEntry;
[_gone && { (_rel param [5, ""]) == "squad moving" }, format ["R3: the squad moving off should end the hold (last entry %1)", [_sub] call BCT_ownerLastEntry]] call BCT_assertTrue;
[_rel param [4, ""], "doFollow anchor", "R3: the member should rejoin its leader"] call BCT_assertEqual;

// L1. The leader takes cover near where it stands and holds there too, as its own slot. The member is pinned so only
// the leader can move.
_sub disableAI "PATH";
[{ unitReady _ldr && { vectorMagnitude (velocity _ldr) < 0.2 } }, 30, 0.2] call BCT_waitUntil;
_halted = [{ ([_grp] call bcombat_fnc_group_halt_state) select 0 }, 15, 0.2] call BCT_waitUntil;
[_halted, "L1 fixture: the squad should be halted"] call BCT_assertTrue;
private _ldrWall = createVehicle ["Land_Stone_8m_F", (getPosATL _ldr) vectorAdd [-7, 3, 0], [], 0, "CAN_COLLIDE"];
_ldrWall setDir 0;
_walls pushBack _ldrWall;
_cleanup pushBack _ldrWall;
_ldr reveal [_enemy, 4];
[{ ([_ldr, _enemy] call bcombat_fnc_get_threat_anchor) select 0 }, 5, 0.1] call BCT_waitUntil;
sleep 0.5;
private _ldrThreat = ([_ldr, _enemy] call bcombat_fnc_get_threat_anchor) select 1;
[([_ldr, _ldrThreat, _enemy] call bcombat_fnc_unit_in_cover) select 0, "L1 fixture: the leader should stand in the open"] call BCT_assertFalse;
private _ldrPos0 = getPosATL _ldr;
_moved = [{}, _ldr] call _try;
[_moved, "move", "L1: a halted leader in the open should take cover near where it stands"] call BCT_assertEqual;
_held = [{ [_ldr, "move"] call bcombat_fnc_owner_holds && { !([_ldr] call bcombat_fnc_has_task) } && { currentCommand _ldr == "STOP" } }, 15, 0.1] call BCT_waitUntil;
[_held, format ["L1: the leader should hold at its cover (last entry %1)", [_ldr] call BCT_ownerLastEntry]] call BCT_assertTrue;
[(([_ldr] call bcombat_fnc_cover_hold) param [0, objNull]) == _ldr, "L1: the leader should be its own anchor"] call BCT_assertTrue;
[_ldr distance2D _ldrPos0 <= 6.5, format ["L1: the leader's cover should be within 6 m (%1 m)", round (_ldr distance2D _ldrPos0)]] call BCT_assertTrue;
[([_grp] call bcombat_fnc_group_halt_state) select 0, "L1: a leader holding in cover should keep the squad halted"] call BCT_assertTrue;

// R4. A new waypoint ends the leader's hold, and the leader goes on.
private _wp2 = _grp addWaypoint [_ldrPos0 vectorAdd [0, -40, 0], 0];
_wp2 setWaypointType "MOVE";
_grp setCurrentWaypoint _wp2;
_gone = [{ !([_ldr, "move"] call bcombat_fnc_owner_holds) }, 8, 0.1] call BCT_waitUntil;
_rel = [_ldr, "released"] call BCT_ownerLastEntry;
[_gone && { (_rel param [5, ""]) == "squad moving" }, format ["R4: a new waypoint should end the leader's hold (last entry %1)", [_ldr] call BCT_ownerLastEntry]] call BCT_assertTrue;
private _goes = [{ currentCommand _ldr == "MOVE" || { vectorMagnitude (velocity _ldr) > 0.5 } }, 8, 0.1] call BCT_waitUntil;
[_goes, format ["R4: the leader should take up its waypoint (command %1)", currentCommand _ldr]] call BCT_assertTrue;

// S1. The solver's "hold" intent re-ranks like A1's "fight": with a tall wall and a low one both in the leash, it
// takes the low one it can fire from, where "evade" takes the tall one.
private _sBase = _base vectorAdd [60, 0, 0];
private _sTall = createVehicle ["Land_Stone_8m_F", _sBase vectorAdd [-5, 3, 0], [], 0, "CAN_COLLIDE"];
private _sLow = createVehicle ["Land_BagFence_Long_F", _sBase vectorAdd [5, 3, 0], [], 0, "CAN_COLLIDE"];
{ _x setDir 0; } forEach [_sTall, _sLow];
_cleanup append [_sTall, _sLow];
private _solo = [west, _sBase] call BCT_spawnUnit;
_solo allowDamage false;
group _solo setBehaviour "COMBAT";
_cleanup append [_solo, group _solo];
[_solo, 8] call BCT_waitUnitInit;
private _sEnemy = [east, _sBase vectorAdd [0, 120, 0]] call BCT_spawnUnit;
_sEnemy disableAI "ALL";
removeAllWeapons _sEnemy;
_sEnemy allowDamage false;
_cleanup append [_sEnemy, group _sEnemy];
_solo reveal [_sEnemy, 4];
[{ ([_solo, _sEnemy] call bcombat_fnc_get_threat_anchor) select 0 }, 8, 0.1] call BCT_waitUntil;
private _sArea = [_sBase, 8, 8, 0, false];
private _pick = {
	params ["_intent"];
	_solo setPosATL _sBase;
	private _ret = [_solo, _sEnemy, [10, 10], _sArea, [], _intent] call bcombat_fnc_find_cover_pos;
	if (isNil "_ret") exitWith { "nil" };
	[["low", "tall"] select (((_ret select 0) distance2D _sTall) < ((_ret select 0) distance2D _sLow)), (_ret select 3) getOrDefault ["intent", ""]]
};
[["evade"] call _pick, ["tall", "evade"], "S1: evade should take the tall wall"] call BCT_assertEqual;
[["hold"] call _pick, ["low", "hold"], "S1: hold should take the low wall it can fire from"] call BCT_assertEqual;
// The leash: a wall farther than the area reaches is never a candidate.
private _farArea = [_sBase vectorAdd [0, -20, 0], 8, 8, 0, false];
_solo setPosATL (_sBase vectorAdd [0, -20, 0]);
private _far = [_solo, _sEnemy, [30, 30], _farArea, [], "hold"] call bcombat_fnc_find_cover_pos;
[isNil "_far" || { ((_far select 0) distance2D (_sBase vectorAdd [0, -20, 0])) <= 8.5 }, "S1: no spot outside the leash should be taken"] call BCT_assertTrue;

// T1. A halt hold keeps a threat for 60 s, where an ordinary hold counts it lost after 10 s. The enemy is moved far
// out of sight after the reveal, so the soldier's knowledge of it ages from the reveal.
private _tBase = _base vectorAdd [-80, 0, 0];
private _tGrp = createGroup [west, true];
private _tLdr = _tGrp createUnit ["B_Soldier_F", _tBase, [], 0, "NONE"];
private _tSub = _tGrp createUnit ["B_Soldier_F", _tBase vectorAdd [4, -4, 0], [], 0, "NONE"];
{ _x allowDamage false; } forEach [_tLdr, _tSub];
// The leader is pinned; the soldier may move, or its hold would be kept as "PATH lock" whatever the threat.
_tLdr disableAI "PATH";
_tGrp setBehaviour "COMBAT";
_tGrp setCombatMode "BLUE";
private _tEnemy = [east, _tBase vectorAdd [0, 80, 0]] call BCT_spawnUnit;
_tEnemy disableAI "ALL";
removeAllWeapons _tEnemy;
_tEnemy allowDamage false;
_cleanup append [_tLdr, _tSub, _tGrp, _tEnemy, group _tEnemy];
{ [_x, 8] call BCT_waitUnitInit; } forEach [_tLdr, _tSub, _tEnemy];
_tSub reveal [_tEnemy, 4];
// Out of sight for good: the soldier's knowledge keeps the reveal's position and time and ages from there.
sleep 0.5;
_tEnemy setPosATL (_tBase vectorAdd [0, 1400, 0]);
private _aged = [{
	([_tSub, _tEnemy] call bcombat_fnc_get_target_knowledge) params ["_known", "_age"];
	_known && { _age >= bcombat_cover_threat_lost_age + 1 }
}, 25, 0.5] call BCT_waitUntil;
[_aged, "T1 fixture: the soldier's knowledge of the hidden enemy should age past 10 s"] call BCT_assertTrue;
private _tAsk = {
	params ["_epoch"];
	private _holds = false;
	isNil {
		[_tSub] call bcombat_fnc_task_clear;
		if ([_tSub, "move"] call bcombat_fnc_owner_holds) then { [_tSub, "move"] call bcombat_fnc_owner_release; };
		[_tSub, getPosATL _tSub, ["direct", "halt"] select (_epoch >= 0), _epoch] call bcombat_fnc_cover_begin;
		[_tSub, _tLdr, getPosATL _tSub, []] call bcombat_fnc_cover_claim_move;
		[_tSub] call bcombat_fnc_cover_end_move;
		[_tSub, time - 1, time + 60, 1, _tEnemy] call bcombat_fnc_cover_hold_begin;
		_tSub setVariable ["bcombat_suppression_time", -1e6];
		_tSub setVariable ["bcombat_suppression_level", 0];
		[_tSub] call bcombat_fnc_task_rejoin;
		_holds = [_tSub, "move"] call bcombat_fnc_owner_holds;
	};
	_holds
};
doStop _tSub;
[{ currentCommand _tSub == "STOP" }, 2, 0.05] call BCT_waitUntil;
private _tEpoch = ([_tGrp] call bcombat_fnc_group_halt_state) select 1;
[[_tEpoch] call _tAsk, format ["T1: a halt hold should keep a threat seen 11 s ago (last entry %1)", [_tSub] call BCT_ownerLastEntry]] call BCT_assertTrue;
doStop _tSub;
[{ currentCommand _tSub == "STOP" }, 2, 0.05] call BCT_waitUntil;
[[-1] call _tAsk, "T1: an ordinary hold should count the same threat lost"] call BCT_assertFalse;
[([_tSub, "released"] call BCT_ownerLastEntry) param [5, ""], "threat lost", "T1: the ordinary hold should end as threat lost"] call BCT_assertEqual;

bcombat_allow_halt_cover = _savedAllow;
bcombat_cover_mode = _savedMode;
bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_allow_initiative = _savedInitiative;
bcombat_degradation_distance = _savedDegrade;
bcombat_danger_max_distance = _savedDangerMax;
[_cleanup] call BCT_cleanup;
