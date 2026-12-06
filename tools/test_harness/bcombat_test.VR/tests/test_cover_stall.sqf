// Regression tests for reactive cover-move stall recovery:
//   S1: Boxed/stalled reactive cover move aborts early ("stalled"), restores TARGET/AUTOTARGET & stance,
//       sets stall cooldown and quiet-retry; a stalled "stall_retry" does not chain another retry.
//   S2: Quiet retry waits while incoming fire continues, triggers "stall_retry" once fire pauses (>= 0.8 s),
//       and reaches shelter behind cover.
//   S3: Mission/engine locks (STOP, PATH, COVER), displacement >= 4 m, suppression_end, and non-reactive triggers
//       ("request") respect guards and clean up bcombat_cover_stall_retry.
//   S4: Normal 180-degree turn-and-run cover move completes with zero false-positive "stalled" aborts.

private _savedDetail = bcombat_degradation_distance;
private _savedAllowCover = bcombat_allow_cover;
private _savedAllowSmoke = bcombat_allow_smoke_grenades;
private _savedAllowFireBack = bcombat_allow_fire_back;
private _savedAllowSup = bcombat_allow_suppressive_fire;
private _savedFallback = bcombat_fnc_danger_fallback_may_stop;

bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_cover = true;
bcombat_allow_smoke_grenades = false;
bcombat_allow_fire_back = false;
bcombat_allow_suppressive_fire = false;
bcombat_fnc_danger_fallback_may_stop = { false };

private _cleanup = [];

// ============================================================================
// S1: Stalled reactive cover move aborts cleanly, restores AI state, arms one retry
// ============================================================================
private _s1Base = [4200, 5200, 0];
private _u1 = [west, _s1Base] call BCT_spawnUnit;
private _e1 = [east, _s1Base vectorAdd [0, 30, 0]] call BCT_spawnUnit;
_cleanup append [_u1, _e1];

_u1 allowDamage false;
_u1 allowFleeing 0;
(group _u1) setBehaviour "COMBAT";
(group _u1) setCombatMode "BLUE";
_e1 allowDamage false;
removeAllWeapons _e1;
_e1 disableAI "ALL";
(group _e1) setCombatMode "BLUE";

// Pin _u1 in place against a reachable open-ground destination so Arma keeps currentCommand == "MOVE"
// (never dropping the order as unreachable) while _u1 makes zero displacement and zero rotation,
// matching the exact frozen state of an engine Layer-1/2 hold deterministically under load.
_u1 setDir 0;
[[_u1, 8] call BCT_waitUnitInit, "S1 unit init"] call BCT_assertTrue;
[[_e1, 8] call BCT_waitUnitInit, "S1 enemy init"] call BCT_assertTrue;
_u1 reveal [_e1, 4];

[_u1, 45, time + 12, time + 20, time + 30] call bcombat_fnc_suppression_accumulate;
[_u1, 1, _e1] call bcombat_fnc_suppression_react;
_u1 setVariable ["bcombat_suppression_time", time];

private _pinState = [true, false]; // [keepUnderFire, spinInPlace]
private _pinPfh = [{
	(_this select 0) params ["_u", "_p", "_st"];
	if (isNull _u || { !alive _u }) exitWith { [_this select 1] call CBA_fnc_removePerFrameHandler; };
	_u setPosATL _p;
	_u setDir ([0, (time * 90) mod 360] select (_st select 1));
	_u setVelocity [0, 0, 0];
	if (_st select 0) then { _u setVariable ["bcombat_suppression_time", time]; };
}, 0, [_u1, _s1Base, _pinState]] call CBA_fnc_addPerFrameHandler;

private _s1Start = time;
private _s1Cover = [_s1Base vectorAdd [25, 0, 0], objNull, 2, createHashMap];
private _s1Started = [_u1, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [_s1Cover, _e1, "incoming fire"]] call bcombat_fnc_task_set;
[_s1Started, "S1 cover task should start"] call BCT_assertTrue;

private _s1Ended = [{ ([_u1] call bcombat_fnc_task_get_name) != "bcombat_fnc_task_move_to_cover" }, 6.5, 0.05] call BCT_waitUntil;
private _s1Elapsed = time - _s1Start;
[_s1Ended, format ["S1 stalled cover move should abort well before 10 s timeout (elapsed=%1)", _s1Elapsed toFixed 2]] call BCT_assertTrue;

private _s1StallLogs = (_u1 getVariable ["bcombat_owner_log", []]) select {
	(_x select 1) == "cover" && { (_x select 2) == "abandoned" } && { (_x select 5) == "stalled" }
};
[count _s1StallLogs > 0, format ["S1 owner log should record abandoned/stalled (log=%1)", _u1 getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;
[_u1 checkAIFeature "TARGET" && { _u1 checkAIFeature "AUTOTARGET" }, "S1 TARGET and AUTOTARGET must be restored on stall abort"] call BCT_assertTrue;
[(_u1 getVariable ["bcombat_stance", ""]) != "Up", format ["S1 forced Up stance must be cleared on stall abort (stance=%1)", _u1 getVariable ["bcombat_stance", ""]]] call BCT_assertTrue;
[!isNil { _u1 getVariable "bcombat_cover_stall_retry" }, "S1 stalled reactive move should arm bcombat_cover_stall_retry"] call BCT_assertTrue;
[(_u1 getVariable ["bcombat_move_to_cover_checktime", -1]) > time, "S1 stall abort should set cover retry cooldown"] call BCT_assertTrue;

// S1b: A stalled "stall_retry" must abort as "stalled" without arming another chained retry.
_u1 setVariable ["bcombat_cover_stall_retry", nil];
private _s1bStarted = [_u1, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [_s1Cover, _e1, "stall_retry"]] call bcombat_fnc_task_set;
[_s1bStarted, "S1b stall_retry cover task should start"] call BCT_assertTrue;
private _s1bEnded = [{ ([_u1] call bcombat_fnc_task_get_name) != "bcombat_fnc_task_move_to_cover" }, 6.5, 0.05] call BCT_waitUntil;
[_s1bEnded, "S1b stalled retry should also abort early"] call BCT_assertTrue;
[isNil { _u1 getVariable "bcombat_cover_stall_retry" }, "S1b stalled stall_retry must not chain another quiet retry"] call BCT_assertTrue;

// S1c: Without active fire (e.g. single loose pass > 1.5 s ago), normal pathing startup must not stall-abort.
_pinState set [0, false];
_u1 setVariable ["bcombat_suppression_time", time - 5];
private _s1cStarted = [_u1, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [_s1Cover, _e1, "incoming fire"]] call bcombat_fnc_task_set;
[_s1cStarted, "S1c quiet-startup cover task should start"] call BCT_assertTrue;
sleep 2.4;
private _s1cStillRunning = ([_u1] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover";
[_u1] call bcombat_fnc_task_clear;
[_s1cStillRunning, "S1c cover move without active incoming fire must not falsely stall-abort"] call BCT_assertTrue;

// S1d: Spinning in place with zero translation under active fire (Layer-2 standing pirouette) must
// still abort via bcombat_cover_stall_turn_cap rather than resetting the stall clock forever.
_pinState set [0, true];
_pinState set [1, true];
_u1 setVariable ["bcombat_owner_log", []];
private _s1dStarted = [_u1, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [_s1Cover, _e1, "incoming fire"]] call bcombat_fnc_task_set;
[_s1dStarted, "S1d spinning-in-place cover task should start"] call BCT_assertTrue;
private _s1dEnded = [{ ([_u1] call bcombat_fnc_task_get_name) != "bcombat_fnc_task_move_to_cover" }, 6.5, 0.05] call BCT_waitUntil;
[_s1dEnded, "S1d spinning-in-place freeze should abort well before 10 s timeout"] call BCT_assertTrue;
private _s1dStalls = (_u1 getVariable ["bcombat_owner_log", []]) select {
	(_x select 1) == "cover" && { (_x select 2) == "abandoned" } && { (_x select 5) == "stalled" }
};
[count _s1dStalls > 0, format ["S1d owner log should record abandoned/stalled (log=%1)", _u1 getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;
_pinState set [1, false];

// S3 (non-reactive check using the same pinned unit): "request" trigger must not stall-abort even under active fire.
_pinState set [0, true];
_u1 setVariable ["bcombat_owner_log", []];
private _s3ReqStarted = [_u1, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [_s1Cover, _e1, "request"]] call bcombat_fnc_task_set;
[_s3ReqStarted, "S3 explicit request cover task should start"] call BCT_assertTrue;
sleep 2.4;
private _s3StillRunning = ([_u1] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_move_to_cover";
[_pinPfh] call CBA_fnc_removePerFrameHandler;
[_u1] call bcombat_fnc_task_clear;
[_s3StillRunning, "S3 explicit request cover move should not stall-abort under active fire"] call BCT_assertTrue;

// ============================================================================
// S2: Quiet retry waits during active fire, fires on quiet, and reaches cover
// ============================================================================
private _s2Base = [4350, 5200, 0];
private _u2 = [west, _s2Base] call BCT_spawnUnit;
private _e2 = [east, _s2Base vectorAdd [0, 25, 0]] call BCT_spawnUnit;
private _w2 = createVehicle ["Land_Stone_8m_F", _s2Base vectorAdd [6.0, -1.2, 0], [], 0, "CAN_COLLIDE"];
_w2 setDir 0;
_cleanup append [_u2, _e2, _w2];

_u2 allowDamage false;
_u2 allowFleeing 0;
_u2 setDir 0;
(group _u2) setBehaviour "COMBAT";
(group _u2) setCombatMode "BLUE";
_e2 allowDamage false;
removeAllWeapons _e2;
_e2 disableAI "ALL";
(group _e2) setCombatMode "BLUE";

[[_u2, 8] call BCT_waitUnitInit, "S2 unit init"] call BCT_assertTrue;
[[_e2, 8] call BCT_waitUnitInit, "S2 enemy init"] call BCT_assertTrue;
_u2 reveal [_e2, 4];

[_u2, 40, time + 12, time + 20, time + 30] call bcombat_fnc_suppression_accumulate;
[_u2, 1, _e2] call bcombat_fnc_suppression_react;
_u2 setVariable ["bcombat_suppression_time", time];
_u2 setVariable ["bcombat_move_to_cover_checktime", time + 8];
_u2 setVariable ["bcombat_owner_log", []];
_u2 setVariable ["bcombat_cover_stall_retry", [time + 0.5, time + 10, _e2, getPosATL _u2]];

// Simulate ongoing incoming fire for 0.9 s: quiet retry must hold off.
for "_k" from 1 to 6 do {
	_u2 setVariable ["bcombat_suppression_time", time];
	sleep 0.15;
};
[([_u2] call bcombat_fnc_task_get_name) != "bcombat_fnc_task_move_to_cover", "S2 quiet retry must not fire while incoming fire continues"] call BCT_assertTrue;
[!isNil { _u2 getVariable "bcombat_cover_stall_retry" }, "S2 quiet retry should remain pending during active fire"] call BCT_assertTrue;

// Stop refreshing suppression_time: once quiet >= 0.8 s, quiet retry should dispatch "stall_retry" cover.
private _s2Dispatched = [{
	private _logs = _u2 getVariable ["bcombat_owner_log", []];
	({ (_x select 1) == "cover" && { (_x select 3) == "stall_retry" } } count _logs) > 0
}, 3.5, 0.05] call BCT_waitUntil;
[_s2Dispatched, format ["S2 quiet retry should dispatch stall_retry cover after quiet window (log=%1)", _u2 getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;
[isNil { _u2 getVariable "bcombat_cover_stall_retry" }, "S2 quiet retry variable should be cleared once dispatched"] call BCT_assertTrue;

private _s2Protected = [{
	private _uASL = getPosASL _u2;
	[eyePos _e2, [_uASL select 0, _uASL select 1, (_uASL select 2) + 0.6], _u2, _e2] call bcombat_fnc_is_hard_occluded
}, 8.0, 0.1] call BCT_waitUntil;
[_s2Protected, "S2 soldier should reach hard cover after quiet retry"] call BCT_assertTrue;

// ============================================================================
// S3: Mission locks, displacement, and suppression_end clear pending retry
// ============================================================================
private _s3Base = [4450, 5200, 0];
private _u3 = [west, _s3Base] call BCT_spawnUnit;
_cleanup pushBack _u3;
_u3 allowDamage false;
_u3 allowFleeing 0;
(group _u3) setBehaviour "COMBAT";
(group _u3) setCombatMode "BLUE";
[[_u3, 8] call BCT_waitUnitInit, "S3 unit init"] call BCT_assertTrue;
_u3 reveal [_e2, 4];

private _armReady = {
	_u3 setVariable ["bcombat_suppression_time", time - 5];
	_u3 setVariable ["bcombat_cover_stall_retry", [time - 1, time + 10, _e2, getPosATL _u3]];
};

// Mission doStop
doStop _u3;
call _armReady;
[_u3, time] call bcombat_fnc_cover_stall_retry_tick;
[isNil { _u3 getVariable "bcombat_cover_stall_retry" }, "S3 mission STOP should clear pending quiet retry"] call BCT_assertTrue;
[([_u3] call bcombat_fnc_task_get_name) != "bcombat_fnc_task_move_to_cover", "S3 mission STOP must not start cover move"] call BCT_assertTrue;
_u3 doFollow _u3;

// PATH lock
_u3 disableAI "PATH";
call _armReady;
[_u3, time] call bcombat_fnc_cover_stall_retry_tick;
[isNil { _u3 getVariable "bcombat_cover_stall_retry" }, "S3 PATH lock should clear pending quiet retry"] call BCT_assertTrue;
_u3 enableAI "PATH";

// COVER lock
_u3 disableAI "COVER";
call _armReady;
[_u3, time] call bcombat_fnc_cover_stall_retry_tick;
[isNil { _u3 getVariable "bcombat_cover_stall_retry" }, "S3 COVER lock should clear pending quiet retry"] call BCT_assertTrue;
_u3 enableAI "COVER";

// Displaced >= 4 m from stall position
_u3 setVariable ["bcombat_suppression_time", time - 5];
_u3 setVariable ["bcombat_cover_stall_retry", [time - 1, time + 10, _e2, (getPosATL _u3) vectorAdd [6, 0, 0]]];
[_u3, time] call bcombat_fnc_cover_stall_retry_tick;
[isNil { _u3 getVariable "bcombat_cover_stall_retry" }, "S3 displacement >= 4 m should clear pending quiet retry"] call BCT_assertTrue;

// suppression_end cleanup
call _armReady;
[_u3] call bcombat_fnc_suppression_end;
[isNil { _u3 getVariable "bcombat_cover_stall_retry" }, "S3 suppression_end should clear bcombat_cover_stall_retry"] call BCT_assertTrue;

// ============================================================================
// S4: Zero false-positive stall abort on a normal 180-degree turn-and-run move
// ============================================================================
private _s4Base = [4550, 5200, 0];
private _u4 = [west, _s4Base] call BCT_spawnUnit;
private _e4 = [east, _s4Base vectorAdd [0, 30, 0]] call BCT_spawnUnit;
private _w4 = createVehicle ["Land_Stone_8m_F", _s4Base vectorAdd [6.0, -1.2, 0], [], 0, "CAN_COLLIDE"];
_w4 setDir 0;
_cleanup append [_u4, _e4, _w4];

_u4 allowDamage false;
_u4 allowFleeing 0;
_u4 setDir 270; // facing directly away from the wall to force a full 180-degree turn
(group _u4) setBehaviour "AWARE";
(group _u4) setCombatMode "BLUE";
_e4 allowDamage false;
removeAllWeapons _e4;
_e4 disableAI "ALL";
(group _e4) setCombatMode "BLUE";

[[_u4, 8] call BCT_waitUnitInit, "S4 unit init"] call BCT_assertTrue;
[[_e4, 8] call BCT_waitUnitInit, "S4 enemy init"] call BCT_assertTrue;
_u4 reveal [_e4, 4];

[_u4, _e4, getPosATL _e4, 0.5] call bcombat_fnc_bullet_incoming;

private _s4Arrived = [{
	private _logs = _u4 getVariable ["bcombat_owner_log", []];
	({ (_x select 1) == "cover" && { (_x select 2) in ["arrived", "holding"] } } count _logs) > 0
}, 9.0, 0.1] call BCT_waitUntil;
[_s4Arrived, format ["S4 180-deg turn cover move should arrive cleanly (log=%1)", _u4 getVariable ["bcombat_owner_log", []]]] call BCT_assertTrue;

private _s4Stalls = (_u4 getVariable ["bcombat_owner_log", []]) select {
	(_x select 1) == "cover" && { (_x select 5) == "stalled" }
};
[count _s4Stalls, 0, format ["S4 normal 180-deg turn cover move must have 0 false-positive stall aborts (log=%1)", _u4 getVariable ["bcombat_owner_log", []]]] call BCT_assertEqual;

[_cleanup] call BCT_cleanup;
bcombat_degradation_distance = _savedDetail;
bcombat_player_positions_until = -1;
bcombat_allow_cover = _savedAllowCover;
bcombat_allow_smoke_grenades = _savedAllowSmoke;
bcombat_allow_fire_back = _savedAllowFireBack;
bcombat_allow_suppressive_fire = _savedAllowSup;
bcombat_fnc_danger_fallback_may_stop = _savedFallback;
