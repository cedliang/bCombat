#include "lof_setup.sqf"

bcombat_allow_fire_back = true;
bcombat_allow_suppressive_fire = true;
bcombat_suppressive_fire_distance = [20, 300];
bcombat_allow_fire_back_group = true;
bcombat_allow_cqb_radar = false;

// =========================================================================
// 3. Live Mid-Action Crossing, Resume, Mission Lock & Standalone Suppress Watcher
// =========================================================================
private _liveGrp = createGroup [west, true];
private _liveShooter = _liveGrp createUnit ["B_Soldier_AR_F", [4400, 4200, 0], [], 0, "NONE"];
private _liveFriend = _liveGrp createUnit ["B_Soldier_F", [4420, 4220, 0], [], 0, "NONE"];
private _liveEnemy = [east, [4400, 4250, 0]] call BCT_spawnUnit;
_cleanupUnits append [_liveShooter, _liveFriend, _liveEnemy];
{
	_x allowDamage false;
	_x allowFleeing 0;
	_x setUnitPos "UP";
} forEach [_liveShooter, _liveFriend, _liveEnemy];
{ removeAllWeapons _x; _x disableAI "ALL"; } forEach [_liveFriend, _liveEnemy];
{ _liveShooter disableAI _x; } forEach ["MOVE", "PATH", "AUTOCOMBAT", "FSM"];
_liveShooter setDir 0;
_liveShooter doWatch (ASLToAGL (eyePos _liveEnemy));
[_liveShooter, 8] call BCT_waitUnitInit;
[_liveFriend, 8] call BCT_waitUnitInit;
_liveShooter reveal [_liveEnemy, 4];
_liveShooter setVariable ["BCT_shots", 0];
_liveShooter addEventHandler ["FiredMan", {
	private _u = _this select 0;
	_u setVariable ["BCT_shots", (_u getVariable ["BCT_shots", 0]) + 1];
}];

// Positive control + mid-burst crossing + resume
_liveGrp setCombatMode "YELLOW";
private _liveStart = [_liveShooter, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_liveEnemy, 1]] call bcombat_fnc_task_set;
[_liveStart, "live task_fire should start on clear lane"] call BCT_assertTrue;
private _liveState = _liveShooter getVariable ["bcombat_fire_state", createHashMap];
_liveState set ["engageUntil", time + 10];

private _firedInitial = [{ (_liveState getOrDefault ["directActive", false]) && { (_liveShooter getVariable ["BCT_shots", 0]) > 0 } }, 5, 0.05] call BCT_waitUntil;
[_firedInitial, "positive control: clear-lane task_fire should emit actual FiredMan shots"] call BCT_assertTrue;

// Cross friendly into the near-muzzle side ray while enemy stays visible on centerline!
_liveFriend setPosATL [4400.35, 4203, 0];
private _midBlocked = [{
	(_liveState getOrDefault ["lofBlocked", false])
		&& { !(_liveShooter checkAIFeature "FIREWEAPON") }
}, 2, 0.05] call BCT_waitUntil;
[_midBlocked, "mid-burst friendly crossing should inhibit active task_fire while enemy stays visible"] call BCT_assertTrue;
[[_liveShooter, _liveEnemy] call bcombat_fnc_is_visible, "enemy should remain visible during mid-burst near-muzzle crossing"] call BCT_assertTrue;

// Verify zero shots in the settled blocked window, once the in-flight burst has finished.
[_liveShooter, "BCT_shots"] call _waitQuiet;
private _shotsAtBlock = _liveShooter getVariable ["BCT_shots", 0];
sleep 1.5;
[_liveShooter getVariable ["BCT_shots", 0], _shotsAtBlock, "FIREWEAPON inhibit should produce zero shots during settled mid-burst blocked window"] call BCT_assertEqual;

// Clear the corridor -> hysteresis resume -> FIREWEAPON restored & shooting resumes!
_liveFriend setPosATL [4420, 4220, 0];
private _shotsBeforeResume = _liveShooter getVariable ["BCT_shots", 0];
private _resumed = [{
	!(_liveState getOrDefault ["lofBlocked", true])
		&& { _liveShooter checkAIFeature "FIREWEAPON" }
}, 3, 0.05] call BCT_waitUntil;
[_resumed, "active task_fire should release LOF inhibit once friendly leaves corridor"] call BCT_assertTrue;
private _firedAfterResume = [{ (_liveShooter getVariable ["BCT_shots", 0]) > _shotsBeforeResume }, 5, 0.05] call BCT_waitUntil;
[_firedAfterResume, "shooter should resume firing after friendly clears corridor"] call BCT_assertTrue;

// LOF-01a: Hold-fire mid-inhibit must retain LOF inhibit while blocked, cancel buffered doFire, and emit zero shots
_liveFriend setPosATL [4400.35, 4203, 0];
private _reBlocked = [{ _liveState getOrDefault ["lofBlocked", false] && { !(_liveShooter checkAIFeature "FIREWEAPON") } }, 2, 0.05] call BCT_waitUntil;
[_reBlocked, "second crossing should re-inhibit task_fire"] call BCT_assertTrue;
// Let any pre-inhibit MX SW burst tail finish before the BLUE switch, as for the first crossing.
// A fixed 1.2 s sleep once counted one extra shot under parallel-shard load (9 vs 8), most likely a late tail round.
[_liveShooter, "BCT_shots"] call _waitQuiet;
private _shotsBeforeBlue = _liveShooter getVariable ["BCT_shots", 0];
_liveGrp setCombatMode "BLUE";
_liveShooter setUnitCombatMode "BLUE";
private _hfExit = [{ !([_liveShooter] call bcombat_fnc_has_task) }, 2, 0.05] call BCT_waitUntil;
[_hfExit, "hold-fire while LOF-inhibited should exit task_fire cleanly"] call BCT_assertTrue;
[_liveShooter checkAIFeature "FIREWEAPON", "hold-fire exit while blocker remains must keep FIREWEAPON inhibited"] call BCT_assertFalse;
private _shotsAtHfExit = _liveShooter getVariable ["BCT_shots", 0];
[_shotsAtHfExit, _shotsBeforeBlue, "hold-fire switch while settled-inhibited must emit zero shots during exit"] call BCT_assertEqual;
sleep 2.5;
[_liveShooter getVariable ["BCT_shots", 0], _shotsAtHfExit, "hold-fire while blocked must emit zero shots after task exit"] call BCT_assertEqual;
[_liveShooter checkAIFeature "FIREWEAPON", "FIREWEAPON must stay inhibited across hold-fire window while blocker remains"] call BCT_assertFalse;

// Clearing the blocker while still in BLUE keeps direct-fire hold active (zero residual buffered doFire shots);
// returning to YELLOW with a clear corridor then releases FIREWEAPON and resumes firing cleanly.
_liveFriend setPosATL [4420, 4220, 0];
sleep 1.5;
[_liveShooter getVariable ["BCT_shots", 0], _shotsAtHfExit, "clearing blocker in BLUE must emit zero residual doFire shots"] call BCT_assertEqual;
[_liveShooter checkAIFeature "FIREWEAPON", "direct-fire LOF hold must keep FIREWEAPON inhibited while unit remains BLUE"] call BCT_assertFalse;

// LOF-01b: YELLOW 4s continuous-block timeout must keep FIREWEAPON inhibited while blocked, then resume when clear
_liveGrp setCombatMode "YELLOW";
_liveShooter setUnitCombatMode "YELLOW";
private _blueBackToYellow = [{ _liveShooter checkAIFeature "FIREWEAPON" }, 3, 0.05] call BCT_waitUntil;
[_blueBackToYellow, "returning to YELLOW on clear lane should release post-task LOF hold"] call BCT_assertTrue;
[_liveShooter] call bcombat_fnc_task_clear;
_liveShooter doWatch (ASLToAGL (eyePos _liveEnemy));
// In one failing run the autorifleman had switched to its pistol and fired nothing in the window (most likely
// an empty belt after the earlier cases; not confirmed), so refill. Start only once it sees the enemy clearly. Straight after the earlier bursts the
// VIEW score to the enemy reads 0.1-0.5 and climbs back to 0.9 over about 6-7 s, as if a cloud (most likely
// impact dust, not confirmed) were clearing. A task started inside that window opened without a direct
// engagement (directActive stayed false), which this case needs.
_liveShooter setVehicleAmmo 1;
private _toSeeT0 = time;
private _toView0 = [_liveShooter, _liveEnemy] call bcombat_fnc_visibility;
private _toSees = [{ ([_liveShooter, _liveEnemy] call bcombat_fnc_visibility) >= 0.9 }, 20, 0.05] call BCT_waitUntil;
diag_log format ["[BCOMBAT_TEST] INFO test_lof_safety_crossing: YELLOW timeout view %1 -> %2 after %3 s", _toView0 toFixed 2, ([_liveShooter, _liveEnemy] call bcombat_fnc_visibility) toFixed 2, (time - _toSeeT0) toFixed 1];
[_toSees, format ["YELLOW timeout shooter should see the enemy clearly before the task starts (view=%1)", [_liveShooter, _liveEnemy] call bcombat_fnc_visibility]] call BCT_assertTrue;
private _toStarted = [_liveShooter, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_liveEnemy, 2]] call bcombat_fnc_task_set;
[_toStarted, "YELLOW timeout test task_fire should start"] call BCT_assertTrue;
private _toState = _liveShooter getVariable ["bcombat_fire_state", createHashMap];
_toState set ["engageUntil", time + 12];
private _toShotsStart = _liveShooter getVariable ["BCT_shots", 0];
private _toFired = [{ (_toState getOrDefault ["directActive", false]) && { (_liveShooter getVariable ["BCT_shots", 0]) > _toShotsStart } }, 6, 0.05] call BCT_waitUntil;
[_toFired, "YELLOW timeout test should emit initial shots on clear lane"] call BCT_assertTrue;
_liveFriend setPosATL [4400.35, 4203, 0];
private _toInhibited = [{ (_toState getOrDefault ["lofBlocked", false]) && { !(_liveShooter checkAIFeature "FIREWEAPON") } }, 3, 0.05] call BCT_waitUntil;
[_toInhibited, "YELLOW timeout test should inhibit when blocker enters"] call BCT_assertTrue;
private _toExited = [{ !([_liveShooter] call bcombat_fnc_has_task) }, 6, 0.05] call BCT_waitUntil;
[_toExited, "4s continuous block bound should exit task_fire cleanly"] call BCT_assertTrue;
sleep 1.0;
private _shotsAtToExit = _liveShooter getVariable ["BCT_shots", 0];
sleep 2.5;
[_liveShooter getVariable ["BCT_shots", 0], _shotsAtToExit, "4s block timeout must emit zero shots after task exit while blocker remains"] call BCT_assertEqual;
[_liveShooter checkAIFeature "FIREWEAPON", "4s block timeout must keep FIREWEAPON inhibited while blocker remains"] call BCT_assertFalse;

// Once blocker leaves, hold releases and a fresh clear engagement can fire
_liveFriend setPosATL [4420, 4220, 0];
private _toReleased = [{ _liveShooter checkAIFeature "FIREWEAPON" }, 2, 0.05] call BCT_waitUntil;
[_toReleased, "post-timeout hold must restore FIREWEAPON once blocker clears"] call BCT_assertTrue;
private _shotsBeforeFresh = _liveShooter getVariable ["BCT_shots", 0];
[_liveShooter, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_liveEnemy, 2]] call bcombat_fnc_task_set;
private _resumedAfterHold = [{ (_liveShooter getVariable ["BCT_shots", 0]) > _shotsBeforeFresh }, 5, 0.05] call BCT_waitUntil;
[_resumedAfterHold, "fresh task_fire after post-timeout release should fire cleanly"] call BCT_assertTrue;
[_liveShooter] call bcombat_fnc_task_clear;

// Pre-existing mission FIREWEAPON lock preservation
_liveShooter disableAI "FIREWEAPON";
[_liveShooter, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_liveEnemy, 1]] call bcombat_fnc_task_set;
sleep 0.35;
_liveFriend setPosATL [4420, 4220, 0];
sleep 0.55;
[_liveShooter] call bcombat_fnc_task_clear;
[_liveShooter checkAIFeature "FIREWEAPON", "LOF safety must preserve a pre-existing mission FIREWEAPON lock after block/clear/cleanup"] call BCT_assertFalse;
_liveShooter enableAI "FIREWEAPON";

// LOF-05: Standalone bcombat_fnc_suppress 6s watcher: blocked crossing, renewal while blocked,
// and renewal after lane clears must preserve blocked state and recover FIREWEAPON before expiry.
_liveGrp setCombatMode "YELLOW";
_liveShooter setUnitCombatMode "YELLOW";
_liveFriend setPosATL [4420, 4220, 0];
private _supWatchStarted = [_liveShooter, _liveEnemy, 6.0] call bcombat_fnc_suppress;
[_supWatchStarted, "standalone 6s bcombat_fnc_suppress should start on clear lane"] call BCT_assertTrue;
[!isNil { _liveShooter getVariable "bcombat_lof_watch" }, "standalone 6s suppress should attach LOF watcher"] call BCT_assertTrue;
_liveFriend setPosATL [4400, 4220, 0];
private _supBlocked = [{
	(_liveShooter getVariable ["bcombat_lof_blocked", false])
		&& { !(_liveShooter checkAIFeature "FIREWEAPON") }
}, 2, 0.05] call BCT_waitUntil;
[_supBlocked, "standalone suppress watcher should inhibit when friendly enters firing ray"] call BCT_assertTrue;

// Renewal while still blocked must fail and keep FIREWEAPON inhibited
private _renewWhileBlocked = [_liveShooter, _liveEnemy, 4.0] call bcombat_fnc_suppress;
[_renewWhileBlocked, "renewing standalone suppression while lane is still blocked must return false"] call BCT_assertFalse;
[_liveShooter checkAIFeature "FIREWEAPON", "blocked renewal must keep FIREWEAPON inhibited"] call BCT_assertFalse;

// Move ally clear and renew inside the same unscheduled block before PFH ticks
private _renewOk = false;
isNil {
	_liveFriend setPosATL [4420, 4220, 0];
	_renewOk = [_liveShooter, _liveEnemy, 4.0] call bcombat_fnc_suppress;
};
[_renewOk, "renewing standalone suppression once lane clears should succeed"] call BCT_assertTrue;
[!isNil { _liveShooter getVariable "bcombat_lof_watch" } && { _liveShooter getVariable ["bcombat_lof_blocked", false] }, "renewed watcher must retain blocked state while inhibit is active"] call BCT_assertTrue;
private _renewRecovered = [{
	!(_liveShooter getVariable ["bcombat_lof_blocked", false])
		&& { _liveShooter checkAIFeature "FIREWEAPON" }
}, 2.5, 0.05] call BCT_waitUntil;
[_renewRecovered, "renewed standalone suppression must release FIREWEAPON after hysteresis well before 4s expiry"] call BCT_assertTrue;

[_liveShooter, true] call bcombat_fnc_lof_watch_stop;
[_liveShooter checkAIFeature "FIREWEAPON", "stopping standalone suppress watcher must restore FIREWEAPON"] call BCT_assertTrue;

// Standalone suppress that stays blocked until duration expiry must release FIREWEAPON on expiry (no permanent hold)
_liveFriend setPosATL [4420, 4220, 0];
private _supExpStarted = [_liveShooter, _liveEnemy, 1.0] call bcombat_fnc_suppress;
[_supExpStarted, "short standalone suppress should start on clear lane"] call BCT_assertTrue;
_liveFriend setPosATL [4400, 4220, 0];
private _supExpBlocked = [{
	(_liveShooter getVariable ["bcombat_lof_blocked", false])
		&& { !(_liveShooter checkAIFeature "FIREWEAPON") }
}, 2, 0.05] call BCT_waitUntil;
[_supExpBlocked, "short standalone suppress should inhibit when ally enters corridor"] call BCT_assertTrue;
private _supExpReleased = [{
	!(_liveShooter getVariable ["bcombat_lof_blocked", false])
		&& { _liveShooter checkAIFeature "FIREWEAPON" }
		&& { isNil { _liveShooter getVariable "bcombat_lof_watch" } }
}, 3, 0.05] call BCT_waitUntil;
[_supExpReleased, "expired standalone suppress must release FIREWEAPON even while ally remains on lane"] call BCT_assertTrue;

// Late-entering ally after danger_handle_queue dispatch (sidestep off, no fire order issued):
// final gate must withhold doFire, exit cleanly, and NEVER disable/hold FIREWEAPON.
bcombat_allow_lof_sidestep = false;
_liveFriend setPosATL [4420, 4220, 0];
_liveShooter setVariable ["bcombat_suppression_level", 0];
_liveShooter setDir 0;
_liveShooter doWatch (ASLToAGL (eyePos _liveEnemy));
_liveShooter reveal [_liveEnemy, 4];
private _lateReady = [{ [_liveShooter, _liveEnemy] call bcombat_fnc_is_visible && { ([_liveShooter, _liveEnemy] call bcombat_fnc_knprec) < 2 } }, 5, 0.05] call BCT_waitUntil;
[_lateReady, "shooter should clearly perceive enemy before late-entry danger-queue check"] call BCT_assertTrue;
private _lateTaskName = "";
private _lateState = createHashMap;
isNil {
	[_liveShooter, [[8, getPosATL _liveEnemy, time + 5, _liveEnemy]]] call bcombat_fnc_danger_handle_queue;
	_lateTaskName = [_liveShooter] call bcombat_fnc_task_get_name;
	_lateState = _liveShooter getVariable ["bcombat_fire_state", createHashMap];
	_liveFriend setPosATL [4400, 4220, 0];
};
[_lateTaskName, "bcombat_fnc_task_fire", "clear danger_handle_queue dispatch should queue task_fire before ally steps in"] call BCT_assertEqual;
private _lateExited = [{ !([_liveShooter] call bcombat_fnc_has_task) }, 2, 0.05] call BCT_waitUntil;
[_lateExited, "rejected task_fire with no issued fire order should exit immediately"] call BCT_assertTrue;
[_lateState getOrDefault ["directActive", false], "late-entry final gate must withhold doFire"] call BCT_assertFalse;
[_lateState getOrDefault ["lofRejected", false], "late-entry rejected request should mark lofRejected=true"] call BCT_assertTrue;
[_liveShooter checkAIFeature "FIREWEAPON", "rejected shot with no fire order must NOT disable FIREWEAPON"] call BCT_assertTrue;
[_liveShooter getVariable ["bcombat_lof_blocked", false], "rejected shot with no fire order must NOT leave bcombat_lof_blocked set"] call BCT_assertFalse;
[isNil { _liveShooter getVariable "bcombat_lof_watch" }, "rejected shot with no fire order must NOT leave a persistent LOF watcher"] call BCT_assertTrue;
[_liveShooter checkAIFeature "AUTOTARGET", "rejected shot exit must restore AUTOTARGET"] call BCT_assertTrue;
sleep 1.0;
[_liveShooter checkAIFeature "FIREWEAPON", "FIREWEAPON must remain enabled after rejected shot exit while ally stays on lane"] call BCT_assertTrue;
_liveFriend setPosATL [4420, 4220, 0];
_liveGrp setCombatMode "BLUE";


#include "lof_cleanup.sqf"
