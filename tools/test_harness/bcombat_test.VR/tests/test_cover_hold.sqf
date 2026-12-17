// A cover hold ends on the threat, not on a timer (bcombat_fnc_cover_exit_reason, lib/task.sqf).
// The decision cases record a hold through the owner API and ask task_rejoin directly, each inside isNil so that
// the maintenance tick cannot decide between the set-up and the call. The live case runs a real cover move under
// sustained scripted fire.

private _savedDegrade = bcombat_degradation_distance;
private _savedDangerMax = bcombat_danger_max_distance;
private _savedWait = bcombat_cover_wait_for_cover;
private _savedExposed = bcombat_fnc_cover_rejoin_exposed;
private _savedSmoke = bcombat_allow_smoke_grenades;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;

private _base = [3600, 6400, 0];
private _grp = createGroup [west, true];
private _ldr = _grp createUnit ["B_Soldier_F", _base, [], 0, "NONE"];
private _sub = _grp createUnit ["B_Soldier_F", _base vectorAdd [6, 0, 0], [], 0, "NONE"];
private _mate = _grp createUnit ["B_Soldier_F", _base vectorAdd [-6, 0, 0], [], 0, "NONE"];
private _enemy = [east, _base vectorAdd [0, 60, 0]] call BCT_spawnUnit;
_enemy disableAI "ALL";
_enemy allowDamage false;
removeAllWeapons _enemy;
{
	_x allowDamage false;
	_x allowFleeing 0;
} forEach [_ldr, _sub, _mate];
_ldr disableAI "PATH";
_mate disableAI "PATH";
_grp setBehaviour "COMBAT";
_grp setCombatMode "BLUE";
private _cleanup = [_ldr, _sub, _mate, _enemy, _grp];
{ [_x, 8] call BCT_waitUnitInit; } forEach [_ldr, _sub, _mate, _enemy];
{ _x reveal [_enemy, 4]; } forEach [_ldr, _sub, _mate];

// The enemy stands in the open, so the soldier keeps seeing it: the threat is known and fresh.
private _fresh = [{
	([_sub, _enemy] call bcombat_fnc_get_target_knowledge) params ["_known", "_age"];
	_known && { _age >= 0 } && { _age < 2 }
}, 10, 0.1] call BCT_waitUntil;
[_fresh, "fixture: the soldier should perceive the enemy"] call BCT_assertTrue;

// Puts the soldier in bCombat's STOP with a hold that fled _threat. The minimum hold is over unless _holdUntil
// says otherwise. No incoming fire and no suppression unless the case sets them.
private _startHold = {
	// A holdUntil below 0 means the move is still under way, and the mission clock starts at 0 with the shard.
	params ["_threat", ["_holdUntil", time], ["_maxHold", time + 60], ["_anchor", _ldr], ["_priorMove", []]];
	[_sub] call bcombat_fnc_task_clear;
	if ([_sub, "move"] call bcombat_fnc_owner_holds) then { [_sub, "move"] call bcombat_fnc_owner_release; };
	doStop _sub;
	[{ currentCommand _sub == "STOP" }, 2, 0.05] call BCT_waitUntil;
	isNil {
		[_sub, _anchor, getPosATL _sub, _priorMove] call bcombat_fnc_cover_claim_move;
		[_sub, "move", ["STOP", getPosATL _sub]] call bcombat_fnc_owner_note_issued;
		[_sub, _holdUntil, _maxHold, 5, _threat] call bcombat_fnc_cover_hold_begin;
		_sub setVariable ["bcombat_suppression_time", -1e6];
		_sub setVariable ["bcombat_suppression_level", 0];
		_mate setVariable ["bcombat_fire_time", -1e6];
	};
};
// Asks task_rejoin with _setup applied in the same unscheduled step. Returns whether the hold still stands.
private _ask = {
	params [["_setup", {}]];
	private _holds = false;
	isNil {
		call _setup;
		[_sub] call bcombat_fnc_task_rejoin;
		_holds = [_sub, "move"] call bcombat_fnc_owner_holds;
	};
	_holds
};
private _lastRelease = { ([_sub, "released"] call BCT_ownerLastEntry) select [4, 2] };

// Ends the minimum hold, for a case that starts with one so the maintenance tick cannot decide before its ask.
private _go = { [_sub, time, time + 60] call bcombat_fnc_cover_hold_begin; };
// A hold on the way to an ordered move, with no leader to return to: once the fire pauses the soldier resumes the
// order (H12), so in H1-H3 the gate under test is the only thing that keeps the hold.
private _order = _base vectorAdd [6, -20, 0];

// H1. Incoming fire inside the quiet window keeps the hold.
[objNull, time + 60, time + 120, objNull, _order] call _startHold;
[[{ call _go; _sub setVariable ["bcombat_suppression_time", time - 1]; }] call _ask, "H1: fire 1 s ago should keep the hold"] call BCT_assertTrue;
[[{ _sub setVariable ["bcombat_suppression_time", -1e6]; }] call _ask, "H1: without the fire the order should resume"] call BCT_assertFalse;

// H2. Suppression above 25 keeps the hold.
[objNull, time + 60, time + 120, objNull, _order] call _startHold;
[[{ call _go; _sub setVariable ["bcombat_suppression_level", 40]; }] call _ask, "H2: suppression 40 should keep the hold"] call BCT_assertTrue;
[[{ _sub setVariable ["bcombat_suppression_level", 0]; }] call _ask, "H2: without the suppression the order should resume"] call BCT_assertFalse;

// H3. The minimum hold keeps it.
[objNull, time + 30, time + 120, objNull, _order] call _startHold;
[[] call _ask, "H3: the minimum hold should keep the hold"] call BCT_assertTrue;
[[_go] call _ask, "H3: after the minimum hold the order should resume"] call BCT_assertFalse;
[call _lastRelease, ["doMove prior move", "order resumed"], "H3: the release should resume the order"] call BCT_assertEqual;
_sub doFollow _ldr;

// H4. A threat still known, the leader in place: the soldier stays.
[_enemy] call _startHold;
[[] call _ask, "H4: a fresh threat with the leader in place should keep the hold"] call BCT_assertTrue;

// H5. With the fled threat gone, another enemy the soldier sees keeps it in cover too.
[objNull] call _startHold;
[[] call _ask, "H5: a fresh enemy other than the fled threat should keep the hold"] call BCT_assertTrue;

// H6. Covering fire alone does not send the soldier back while the leader has not moved off: there is nothing to
// rejoin, so it would only trade cover for open ground.
[_enemy] call _startHold;
[[{ _mate setVariable ["bcombat_fire_time", time - 1]; }] call _ask, "H6: covering fire with the leader in place should keep the hold"] call BCT_assertTrue;

// H8. The max hold ends it even under fire.
[_enemy, time, time] call _startHold;
[[{ _sub setVariable ["bcombat_suppression_time", time]; }] call _ask, "H8: the max hold should end the hold under fire"] call BCT_assertFalse;
[call _lastRelease, ["doFollow anchor", "max hold reached"], "H8: the release should name the max hold"] call BCT_assertEqual;

// H12. A soldier on its way to an ordered move, with no leader to return to, goes on once the fire has paused,
// even with the enemy in view: the order is its leash.
[_enemy, time + 60, time + 120, objNull, _order] call _startHold;
[[{ call _go; _sub setVariable ["bcombat_suppression_time", time - 1]; }] call _ask, "H12: the order should wait while the fire lasts"] call BCT_assertTrue;
[[{ _sub setVariable ["bcombat_suppression_time", -1e6]; }] call _ask, "H12: an ordered move should end the hold once the fire has paused"] call BCT_assertFalse;
[call _lastRelease, ["doMove prior move", "order resumed"], "H12: the release should resume the order"] call BCT_assertEqual;
_sub doFollow _ldr;

// H13. The hand-back never follows a soldier in STOP: doFollow puts the follower under that soldier's STOP, and it
// stays stopped once that soldier moves on (VR probe, December 2026). The anchor is a squadmate standing in STOP.
doStop _mate;
[{ currentCommand _mate == "STOP" }, 2, 0.05] call BCT_waitUntil;
// H13a. The leader is free: the soldier follows the leader instead and leaves STOP.
[_enemy, time, time, _mate] call _startHold;
[[] call _ask, "H13a: the max hold should end the hold"] call BCT_assertFalse;
[(call _lastRelease) select 0, "doFollow leader", "H13a: with the anchor in STOP the soldier should follow the leader"] call BCT_assertEqual;
private _h13Free = [{ currentCommand _sub != "STOP" }, 3, 0.05] call BCT_waitUntil;
[_h13Free, format ["H13a: the soldier should leave STOP (cmd=%1 fl=%2)", currentCommand _sub, formationLeader _sub]] call BCT_assertTrue;
[formationLeader _sub, _ldr, "H13a: the soldier should follow the leader"] call BCT_assertEqual;
// H13b. The leader is stopped too: nobody is safe to follow, so the hold stands, and hands back once the leader is
// free.
doStop _ldr;
[{ currentCommand _ldr == "STOP" }, 2, 0.05] call BCT_waitUntil;
[_enemy, time, time, _mate] call _startHold;
[[] call _ask, "H13b: with everyone stopped the hold should stand"] call BCT_assertTrue;
[([_sub, "retained"] call BCT_ownerLastEntry) param [5, ""], "squad stopped", "H13b: the hold should name the stopped squad"] call BCT_assertEqual;
[currentCommand _sub, "STOP", "H13b: the soldier should keep bCombat's STOP"] call BCT_assertEqual;
_ldr doFollow _ldr;
private _ldrFree = [{ currentCommand _ldr != "STOP" }, 3, 0.05] call BCT_waitUntil;
[_ldrFree, format ["H13b fixture: the leader should leave STOP (cmd=%1)", currentCommand _ldr]] call BCT_assertTrue;
[[] call _ask, "H13b: with the leader free the hold should end"] call BCT_assertFalse;
[(call _lastRelease) select 0, "doFollow leader", "H13b: the soldier should follow the leader"] call BCT_assertEqual;
private _h13bFree = [{ currentCommand _sub != "STOP" }, 3, 0.05] call BCT_waitUntil;
[_h13bFree, format ["H13b: the soldier should leave STOP (cmd=%1)", currentCommand _sub]] call BCT_assertTrue;
_mate doFollow _ldr;
[{ currentCommand _mate != "STOP" }, 3, 0.05] call BCT_waitUntil;

// Distance alone must not break a new hold at 80 m. Beyond it the soldier rejoins
// even before the minimum hold ends. Use the actual member position to test the boundary.
[_enemy, time + 60, time + 120] call _startHold;
isNil {
	private _here = getPosATL _sub;
	_ldr setPosATL (_here vectorAdd [0, -80, 0]);
	[[] call _ask, "at 80 m a new cover hold should stand"] call BCT_assertTrue;
	_ldr setPosATL (_here vectorAdd [0, -81, 0]);
	[[] call _ask, "beyond 80 m a new cover hold should end"] call BCT_assertFalse;
	[call _lastRelease, ["doFollow anchor", "anchor too far"], "distance release must follow the anchor"] call BCT_assertEqual;
	_ldr setPosATL _base;
};

// H9. The leader moving off. Each case puts the leader back beside the squad, records the hold, then moves the
// leader 12 m south: more than 5 m farther than at arrival, well inside the 80 m leash.
private _leaderLeaves = {
	params ["_label"];
	_ldr setPosATL _base;
	sleep 0.3;
	// The minimum hold stands until the case's first ask (_go), so the maintenance tick does not decide first.
	[_enemy, time + 60] call _startHold;
	private _dist0 = ([_sub] call bcombat_fnc_cover_hold) param [7, -1];
	_ldr setPosATL (_base vectorAdd [0, -12, 0]);
	sleep 0.3;
	[_dist0 >= 0 && { _sub distance2D _ldr >= _dist0 + 5.5 } && { _sub distance2D _ldr < 20 }, format ["%1 fixture: the leader should have moved off (dist0=%2 dist=%3)", _label, _dist0, _sub distance2D _ldr]] call BCT_assertTrue;
};

// H9a. Way back in view of the threat, nobody covering: wait for cover first, then go.
["H9a"] call _leaderLeaves;
bcombat_fnc_cover_rejoin_exposed = { true };
bcombat_cover_wait_for_cover = 1.5;
[[_go] call _ask, "H9a: an exposed way back should first wait for cover"] call BCT_assertTrue;
[([_sub, "retained"] call BCT_ownerLastEntry) param [5, ""], "waiting for cover", "H9a: the wait should be logged"] call BCT_assertEqual;
[[] call _ask, "H9a: the hold should stand within the wait"] call BCT_assertTrue;
sleep 1.6;
[[] call _ask, "H9a: the wait should end with the leader moved off"] call BCT_assertFalse;
[call _lastRelease, ["doFollow anchor", "leader moved off"], "H9a: the release should name the leader moving off"] call BCT_assertEqual;

// H9b. Covering fire during the wait lets the soldier go at once; fire 5 s old does not count.
["H9b"] call _leaderLeaves;
bcombat_cover_wait_for_cover = 30;
[[_go] call _ask, "H9b: an exposed way back should first wait for cover"] call BCT_assertTrue;
[[{ _mate setVariable ["bcombat_fire_time", time - 5]; }] call _ask, "H9b: fire 5 s ago should not cover the way back"] call BCT_assertTrue;
[[{ _mate setVariable ["bcombat_fire_time", time]; }] call _ask, "H9b: covering fire should end the wait"] call BCT_assertFalse;
[call _lastRelease, ["doFollow anchor", "covered"], "H9b: the release should name the covering fire"] call BCT_assertEqual;

// H9c. A way back out of the threat's view needs no wait.
["H9c"] call _leaderLeaves;
bcombat_fnc_cover_rejoin_exposed = { false };
[[_go] call _ask, "H9c: a hidden way back should end the hold at once"] call BCT_assertFalse;
[call _lastRelease, ["doFollow anchor", "leader moved off"], "H9c: the release should name the leader moving off"] call BCT_assertEqual;
bcombat_fnc_cover_rejoin_exposed = _savedExposed;
bcombat_cover_wait_for_cover = _savedWait;
_ldr setPosATL _base;

// H10. The exposure check itself: open VR ground is in the enemy's view; a tall wall between them hides the way.
[[_sub, _ldr, _enemy] call bcombat_fnc_cover_rejoin_exposed, "H10: a way back on open ground should be in view"] call BCT_assertTrue;
private _wall = createVehicle ["Land_CncWall4_F", _base vectorAdd [40, 50, 0], [], 0, "CAN_COLLIDE"];
_wall setDir 0;
_cleanup pushBack _wall;
private _probeAnchor = _grp createUnit ["B_Soldier_F", _base vectorAdd [40, 46, 0], [], 0, "NONE"];
private _probeFrom = _grp createUnit ["B_Soldier_F", _base vectorAdd [40, 44, 0], [], 0, "NONE"];
{
	_x disableAI "PATH";
	_x allowDamage false;
	_cleanup pushBack _x;
} forEach [_probeAnchor, _probeFrom];
_enemy setPosATL (_base vectorAdd [40, 60, 0]);
_probeFrom reveal [_enemy, 4];
private _perceived = [{ ([_probeFrom, _enemy] call bcombat_fnc_get_threat_anchor) select 0 }, 5, 0.1] call BCT_waitUntil;
[_perceived, "H10 fixture: the probe soldier should perceive the enemy"] call BCT_assertTrue;
[[_probeFrom, _probeAnchor, _enemy] call bcombat_fnc_cover_rejoin_exposed, "H10: a way back behind the wall should be hidden"] call BCT_assertFalse;

// H5b. No enemy left at all: quiet and unsuppressed, the soldier goes back to its leader.
deleteVehicle _enemy;
[{ isNull _enemy }, 3, 0.05] call BCT_waitUntil;
[objNull] call _startHold;
private _h5bState = [_sub findNearestEnemy _sub, [_sub] call bcombat_fnc_cover_hold, _sub getVariable ["bcombat_suppression_time", -1], _sub getVariable ["bcombat_suppression_level", -1], time];
[[] call _ask, format ["H5b: no threat should end the hold (state=%1)", _h5bState]] call BCT_assertFalse;
[call _lastRelease, ["doFollow anchor", "threat lost"], "H5b: the release should name the lost threat"] call BCT_assertEqual;
[{ currentCommand _sub != "STOP" }, 2, 0.05] call BCT_waitUntil;
[currentCommand _sub != "STOP", format ["H5b: the soldier should not keep the STOP (cmd=%1)", currentCommand _sub]] call BCT_assertTrue;

// H11. Live: a real cover move under sustained close fire holds while the fire lasts, and releases once the
// threat is gone. A fresh squad with a low wall 4 m ahead of the subordinate and the enemy 60 m north.
private _lBase = _base vectorAdd [100, 0, 0];
private _lGrp = createGroup [west, true];
private _lLdr = _lGrp createUnit ["B_Soldier_F", _lBase, [], 0, "NONE"];
private _lSub = _lGrp createUnit ["B_Soldier_F", _lBase vectorAdd [4, 0, 0], [], 0, "NONE"];
private _lEnemy = [east, _lBase vectorAdd [4, 60, 0]] call BCT_spawnUnit;
_lEnemy disableAI "ALL";
_lEnemy allowDamage false;
removeAllWeapons _lEnemy;
{ _x allowDamage false; _x allowFleeing 0; } forEach [_lLdr, _lSub];
_lLdr disableAI "MOVE";
_lLdr disableAI "PATH";
_lGrp setBehaviour "COMBAT";
_lGrp setCombatMode "BLUE";
_cleanup append [_lLdr, _lSub, _lEnemy, _lGrp];
{ [_x, 8] call BCT_waitUnitInit; } forEach [_lLdr, _lSub, _lEnemy];
_lSub doFollow _lLdr;
[{ [_lSub] call bcombat_fnc_in_formation }, 3, 0.05] call BCT_waitUntil;
private _liveWall = createVehicle ["Land_Stone_8m_F", _lBase vectorAdd [4, 4.2, 0], [], 0, "CAN_COLLIDE"];
_liveWall setDir 0;
_cleanup pushBack _liveWall;
_lSub reveal [_lEnemy, 4];
// A short cover move: with a known enemy in view, a subordinate's longer moves often ran past the task's 10 s
// travel budget in this fixture.
private _started = [_lSub, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_lBase vectorAdd [4, 3, 0], objNull, 2], _lEnemy]] call bcombat_fnc_task_set;
[_started, "H11: the cover move should start"] call BCT_assertTrue;
private _held = [{ [_lSub, "move"] call bcombat_fnc_owner_holds && { (([_lSub] call bcombat_fnc_cover_hold) param [3, -1]) > 0 } }, 12, 0.1] call BCT_waitUntil;
[_held, format ["H11: the soldier should reach cover and hold (log=%1)", [_lSub] call BCT_ownerEntries]] call BCT_assertTrue;
// The 30 s cap would otherwise race the release under a loaded host: the case is about the threat, not the cap.
isNil { [_lSub, ([_lSub] call bcombat_fnc_cover_hold) param [3, time], time + 120] call bcombat_fnc_cover_hold_begin; };
private _releasesBefore = count ([_lSub, "released"] call BCT_ownerEntries);
private _fireEnd = time + 15;
while { time < _fireEnd } do {
	_lSub setVariable ["bcombat_suppression_time", -999];
	[_lSub, _lEnemy, getPosATL _lEnemy, 1] call bcombat_fnc_bullet_incoming;
	sleep 1.5;
};
// A new cover move from the hold is no release, so only released entries count.
[count ([_lSub, "released"] call BCT_ownerEntries) > _releasesBefore, format ["H11: the hold should stand through 15 s of fire (log=%1)", [_lSub] call BCT_ownerEntries]] call BCT_assertFalse;
[[_lSub, "move"] call bcombat_fnc_owner_holds, format ["H11: the soldier should still hold cover after the fire (log=%1)", [_lSub] call BCT_ownerEntries]] call BCT_assertTrue;
// The threat goes away. Suppression from 15 passes has to fall to 25 too, so this allows for its recovery.
deleteVehicle _lEnemy;
private _released = [{ !([_lSub, "move"] call bcombat_fnc_owner_holds) && { !([_lSub] call bcombat_fnc_has_task) } }, 30, 0.2] call BCT_waitUntil;
[_released, format ["H11: the hold should end once the threat is gone (log=%1)", [_lSub] call BCT_ownerEntries]] call BCT_assertTrue;
[([_lSub, "released"] call BCT_ownerLastEntry) select [4, 2], ["doFollow anchor", "threat lost"], "H11: the release should name the lost threat"] call BCT_assertEqual;
[{ currentCommand _lSub != "STOP" }, 2, 0.05] call BCT_waitUntil;
[currentCommand _lSub != "STOP", format ["H11: the soldier should not keep the STOP (cmd=%1)", currentCommand _lSub]] call BCT_assertTrue;

// H14a. Non-cover doFollow (stop_clear) must also never follow a stopped leader/anchor into STOP.
doStop _lLdr;
[{ currentCommand _lLdr == "STOP" }, 2, 0.05] call BCT_waitUntil;
_lSub setVariable ["bcombat_stop_overwatch", true];
[_lSub] call bcombat_fnc_stop_clear;
sleep 0.3;
[currentCommand _lSub != "STOP", format ["H14a: stop_clear must not follow a stopped leader into STOP (cmd=%1)", currentCommand _lSub]] call BCT_assertTrue;
_lLdr doFollow _lLdr;
[{ currentCommand _lLdr != "STOP" }, 3, 0.05] call BCT_waitUntil;

// H14b. An engine ATTACK stacked over bCombat's doStop does not clear the underlying STOP: bCombat keeps the
// claim across ATTACK and clears the buried STOP via doFollow so the soldier never strands in STOP after the fight.
private _aBase = _base vectorAdd [200, 0, 0];
private _aGrp = createGroup [west, true];
private _aEGrp = createGroup [east, true];
_cleanup append [_aGrp, _aEGrp];
private _aLdr = _aGrp createUnit ["B_Soldier_F", _aBase, [], 0, "NONE"];
private _aSub = _aGrp createUnit ["B_Soldier_F", _aBase vectorAdd [4, 0, 0], [], 0, "NONE"];
private _aEnm = _aEGrp createUnit ["O_Soldier_F", _aBase vectorAdd [4, 80, 0], [], 0, "NONE"];
_cleanup append [_aLdr, _aSub, _aEnm];
{ _x allowDamage false; _x allowFleeing 0; [_x, 8] call BCT_waitUnitInit; } forEach [_aLdr, _aSub, _aEnm];
removeAllWeapons _aEnm;
_aEnm disableAI "ALL";
_aGrp setBehaviour "COMBAT";
_aGrp setCombatMode "RED";
_aLdr disableAI "PATH";
// Hold cover under doStop, then reveal the enemy so the leader stacks ATTACK on top.
[_aSub, _aLdr, getPosATL _aSub, []] call bcombat_fnc_cover_claim_move;
isNil {
	doStop _aSub;
	[_aSub, "move", ["STOP", getPosATL _aSub]] call bcombat_fnc_owner_note_issued;
};
[_aSub, time + 1, time + 20, 1, _aEnm] call bcombat_fnc_cover_hold_begin;
[{ currentCommand _aSub == "STOP" }, 2, 0.05] call BCT_waitUntil;
_aGrp reveal [_aEnm, 4];
private _aAtk = [{ currentCommand _aSub in ["ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"] }, 8, 0.1] call BCT_waitUntil;
if (_aAtk) then {
	[[_aSub, "move"] call bcombat_fnc_owner_holds, format ["H14b: engine ATTACK over doStop must keep the cover hold claim (cmd=%1 log=%2)", currentCommand _aSub, [_aSub] call BCT_ownerEntries]] call BCT_assertTrue;
};
// Shorten the cap so task_rejoin releases via doFollow while ATTACK is still active, then kill the enemy.
isNil {
	if ([_aSub, "move"] call bcombat_fnc_owner_holds) then {
		[_aSub, time, time, 1, _aEnm] call bcombat_fnc_cover_hold_begin;
	};
	[_aSub] call bcombat_fnc_task_rejoin;
};
private _aRel = [{ !([_aSub, "move"] call bcombat_fnc_owner_holds) }, 10, 0.1] call BCT_waitUntil;
[_aRel, format ["H14b: cover hold under ATTACK should release on cap (log=%1)", [_aSub] call BCT_ownerEntries]] call BCT_assertTrue;
_aEnm allowDamage true;
_aEnm setDamage 1;
private _aClear = [{ !(currentCommand _aSub in ["STOP", "ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"]) }, 8, 0.1] call BCT_waitUntil;
[_aClear, format ["H14b: after enemy death no buried STOP may strand the soldier (cmd=%1 log=%2)", currentCommand _aSub, [_aSub] call BCT_ownerEntries]] call BCT_assertTrue;

[_cleanup] call BCT_cleanup;
bcombat_degradation_distance = _savedDegrade;
bcombat_danger_max_distance = _savedDangerMax;
bcombat_cover_wait_for_cover = _savedWait;
bcombat_fnc_cover_rejoin_exposed = _savedExposed;
bcombat_allow_smoke_grenades = _savedSmoke;
bcombat_player_positions_until = -1;
