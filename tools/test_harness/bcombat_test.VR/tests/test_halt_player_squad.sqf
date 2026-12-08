// Roadmap A10 (its first half, folded into A5): halt cover for a player's squad, behind
// bcombat_allow_player_group_halt_cover (default off). The harness has no real player, so the leader is an AI soldier that
// bcombat_fnc_is_player_led reports as a player (as test_phase2_cover_stance does), pinned with PATH and MOVE off and
// moved only by setPos. What a human leader does (how long it stands, how it shifts about) needs a playtest. The
// fixture is that leader and one member, BLUE so nobody fires, with an unarmed enemy 120 m north. Calls to halt_try
// run inside isNil, so the maintenance tick cannot act between a case's set-up and its call.

private _savedDegrade = bcombat_degradation_distance;
private _savedDangerMax = bcombat_danger_max_distance;
private _savedAllow = bcombat_allow_halt_cover;
private _savedPlayerHalt = bcombat_allow_player_group_halt_cover;
private _savedPlayerCover = bcombat_allow_player_group_cover;
private _savedSmoke = bcombat_allow_smoke_grenades;
private _savedInitiative = bcombat_allow_initiative;
private _origIsPlayerLed = bcombat_fnc_is_player_led;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
bcombat_allow_initiative = false;
bcombat_allow_player_group_cover = true;
// Off until the fixture has settled; _try turns halt cover on for its call only.
bcombat_allow_halt_cover = false;
bcombat_allow_player_group_halt_cover = false;

private _base = [6400, 3400, 0];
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
private _cleanup = [_ldr, _sub, _enemy, _grp, group _enemy];
{ [_x, 8] call BCT_waitUnitInit; } forEach [_ldr, _sub, _enemy];
// The "player": it stands where the case puts it, facing the enemy, and so does the formation.
{ _ldr disableAI _x; } forEach ["PATH", "MOVE"];
_ldr setDir 0;
_grp setFormDir 0;
BCT_fakePlayerLeader = _ldr;
bcombat_fnc_is_player_led = {
	params [["_u", objNull, [objNull]]];
	!isNull _u && { leader _u == BCT_fakePlayerLeader }
};
{ _x reveal [_enemy, 4]; } forEach [_ldr, _sub];
private _fresh = [{
	([_sub, _enemy] call bcombat_fnc_get_target_knowledge) params ["_known", "_age"];
	_known && { _age >= 0 } && { _age < 2 } && { ([_sub, _enemy] call bcombat_fnc_get_threat_anchor) select 0 }
}, 10, 0.1] call BCT_waitUntil;
[_fresh, "fixture: the member should perceive and place the enemy"] call BCT_assertTrue;

// P0. With the setting off a player's squad is never halted, however long the player stands.
sleep 4;
[([_grp] call bcombat_fnc_group_halt_state) select 0, "P0: with the setting off a player's squad should not count as halted"] call BCT_assertFalse;

// P1. With it on, the squad counts as halted once the player has stood bcombat_halt_player_settle seconds: not after
// the AI leader's 3 s.
bcombat_allow_player_group_halt_cover = true;
private _t1 = time;
[{ ([_grp] call bcombat_fnc_group_halt_state) params ["", "_e"]; _e >= 0 }, 2, 0.1] call BCT_waitUntil;
sleep 5;
[([_grp] call bcombat_fnc_group_halt_state) select 0, "P1: 5 s after the player stood the squad should not count as halted yet"] call BCT_assertFalse;
private _halted = [{ ([_grp] call bcombat_fnc_group_halt_state) select 0 }, 10, 0.2] call BCT_waitUntil;
[_halted, format ["P1: the squad should count as halted once the player has stood %1 s", bcombat_halt_player_settle]] call BCT_assertTrue;
[time - _t1 >= bcombat_halt_player_settle - 0.5, format ["P1: the halt should take the player's settle time (%1 s)", round (time - _t1)]] call BCT_assertTrue;

// The member on its slot, in the open, with a tall wall's lee a few metres off (as in test_halt_cover).
private _settled = [{ vectorMagnitude (velocity _sub) < 0.2 && { currentCommand _sub == "" } }, 20, 0.2] call BCT_waitUntil;
[_settled, "fixture: the member should settle near its slot"] call BCT_assertTrue;
private _slot = formationPosition _sub;
private _placed = [{
	_sub setPosATL _slot;
	sleep 0.5;
	_sub distance2D _slot < 1
}, 10, 0] call BCT_waitUntil;
[_placed, format ["fixture: the member should stay on its slot (%1 m off)", _sub distance2D _slot]] call BCT_assertTrue;
private _subHome = getPosATL _sub;
private _wall = createVehicle ["Land_Stone_8m_F", _slot vectorAdd [7, 3, 0], [], 0, "CAN_COLLIDE"];
_wall setDir 0;
_cleanup pushBack _wall;
// A wall beside the "player" too, which an AI leader would take (test_halt_cover L1).
private _ldrWall = createVehicle ["Land_Stone_8m_F", (getPosATL _ldr) vectorAdd [-7, 3, 0], [], 0, "CAN_COLLIDE"];
_ldrWall setDir 0;
_cleanup pushBack _ldrWall;
sleep 0.5;
private _threatASL = ([_sub, _enemy] call bcombat_fnc_get_threat_anchor) select 1;
[([_sub, _threatASL, _enemy] call bcombat_fnc_unit_in_cover) select 0, "fixture: the member should stand in the open"] call BCT_assertFalse;

private _try = {
	params [["_setup", {}], ["_unit", _sub]];
	private _ret = "";
	isNil {
		bcombat_allow_halt_cover = true;
		_unit setVariable ["bcombat_halt_next", nil];
		if (_unit == _sub) then { _sub setPosATL _subHome; };
		call _setup;
		_ret = [_unit, _enemy, false] call bcombat_fnc_halt_try;
		bcombat_allow_halt_cover = false;
	};
	_ret
};

// G. Guards: the player is never moved; a member under the player's STOP or with player-led cover off stays.
_halted = [{ ([_grp] call bcombat_fnc_group_halt_state) select 0 }, 12, 0.2] call BCT_waitUntil;
[_halted, "G fixture: the squad should be halted"] call BCT_assertTrue;
[[{}, _ldr] call _try, "", "G: the player itself should never take a halt move"] call BCT_assertEqual;
[[{ bcombat_allow_player_group_halt_cover = false; }] call _try, "", "G: with the setting off the member should stay"] call BCT_assertEqual;
bcombat_allow_player_group_halt_cover = true;
[[{ bcombat_allow_player_group_cover = false; }] call _try, "", "G: with player-led cover off the member should stay"] call BCT_assertEqual;
bcombat_allow_player_group_cover = true;
// The player's STOP is the last case: after a doFollow next to its slot a member reads plan DoNotPlan, which
// can_move_to_cover's player-led rule takes for a post the player sent it to, so it would block the cases below.

// M. The member takes cover behind its wall and holds, anchored to the player.
private _moved = [] call _try;
[_moved, "move", "M: a member of a halted player's squad in the open should take cover near its slot"] call BCT_assertEqual;
private _held = [{ [_sub, "move"] call bcombat_fnc_owner_holds && { !([_sub] call bcombat_fnc_has_task) } }, 15, 0.1] call BCT_waitUntil;
[_held, format ["M: the member should hold at its cover (last entry %1)", [_sub] call BCT_ownerLastEntry]] call BCT_assertTrue;
private _hold = [_sub] call bcombat_fnc_cover_hold;
[_hold param [0, objNull], _ldr, "M: the member's anchor should be the player"] call BCT_assertEqual;
[_sub distance2D _slot <= 8.5, format ["M: the cover should be within the leash (%1 m from the slot)", round (_sub distance2D _slot)]] call BCT_assertTrue;
[([_sub] call bcombat_fnc_cover_halt_epoch) >= 0, "M: the hold should be a halt hold"] call BCT_assertTrue;

// S. The player shifting about (2 m) keeps the halt and the hold.
private _epoch = ([_grp] call bcombat_fnc_group_halt_state) select 1;
private _ldrPos0 = getPosATL _ldr;
_ldr setPosATL (_ldrPos0 vectorAdd [2, 0, 0]);
sleep 4;
isNil { [_sub] call bcombat_fnc_task_rejoin; };
[(([_grp] call bcombat_fnc_group_halt_state) select 1) == _epoch, "S: a player shifting 2 m should not break the halt"] call BCT_assertTrue;
[[_sub, "move"] call bcombat_fnc_owner_holds, format ["S: the hold should stand while the player shifts about (last entry %1)", [_sub] call BCT_ownerLastEntry]] call BCT_assertTrue;

// R. The player walking off (5 m from where it stood) ends the hold: "squad moving", and the member follows.
_ldr setPosATL (_ldrPos0 vectorAdd [0, -5, 0]);
private _gone = [{ !([_sub, "move"] call bcombat_fnc_owner_holds) }, 8, 0.1] call BCT_waitUntil;
private _rel = [_sub, "released"] call BCT_ownerLastEntry;
[_gone && { (_rel param [5, ""]) == "squad moving" }, format ["R: the player walking off should end the hold (last entry %1)", [_sub] call BCT_ownerLastEntry]] call BCT_assertTrue;
[_rel param [4, ""], "doFollow anchor", "R: the member should rejoin the player"] call BCT_assertEqual;

// O. Turning the setting off ends a halt hold the same way. The player goes back where it stood, so the member's slot
// and its wall are where they were.
_ldr setPosATL _ldrPos0;
_settled = [{ currentCommand _sub == "" && { vectorMagnitude (velocity _sub) < 0.2 } }, 15, 0.2] call BCT_waitUntil;
_halted = [{ ([_grp] call bcombat_fnc_group_halt_state) select 0 }, 15, 0.2] call BCT_waitUntil;
[_settled && _halted, "O fixture: the squad should be halted again with the member settled"] call BCT_assertTrue;
_moved = [] call _try;
[_moved, "move", "O: the member should take cover again once the player has stood again"] call BCT_assertEqual;
_held = [{ [_sub, "move"] call bcombat_fnc_owner_holds && { !([_sub] call bcombat_fnc_has_task) } }, 15, 0.1] call BCT_waitUntil;
[_held, "O: the member should hold again"] call BCT_assertTrue;
bcombat_allow_player_group_halt_cover = false;
_gone = [{ !([_sub, "move"] call bcombat_fnc_owner_holds) }, 8, 0.1] call BCT_waitUntil;
_rel = [_sub, "released"] call BCT_ownerLastEntry;
[_gone && { (_rel param [5, ""]) == "squad moving" }, format ["O: turning the setting off should end a halt hold (last entry %1)", [_sub] call BCT_ownerLastEntry]] call BCT_assertTrue;

// G (last). A member the player told to stop stays.
_settled = [{ currentCommand _sub == "" && { vectorMagnitude (velocity _sub) < 0.2 } }, 15, 0.2] call BCT_waitUntil;
bcombat_allow_player_group_halt_cover = true;
_halted = [{ ([_grp] call bcombat_fnc_group_halt_state) select 0 }, 15, 0.2] call BCT_waitUntil;
[_settled && _halted, "G fixture: the squad should be halted again with the member settled"] call BCT_assertTrue;
[[{ doStop _sub; }] call _try, "", "G: a member the player told to stop should stay"] call BCT_assertEqual;

bcombat_fnc_is_player_led = _origIsPlayerLed;
BCT_fakePlayerLeader = nil;
bcombat_allow_halt_cover = _savedAllow;
bcombat_allow_player_group_halt_cover = _savedPlayerHalt;
bcombat_allow_player_group_cover = _savedPlayerCover;
bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_allow_initiative = _savedInitiative;
bcombat_degradation_distance = _savedDegrade;
bcombat_danger_max_distance = _savedDangerMax;
[_cleanup] call BCT_cleanup;
