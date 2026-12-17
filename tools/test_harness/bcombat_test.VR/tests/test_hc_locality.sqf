// Baseline contract test: Headless Client locality handoff (skips cleanly when HC1 is not connected).

// Wait briefly in case HC1 is still finishing initial loopback connect.
private _hcReady = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 8, 0.25] call BCT_waitUntil;

if (!_hcReady) exitWith {
	["HC1 not connected"] call BCT_skip;
};

private _hcOwner = owner HC1;

// Probe HC1 directly to verify role detection, headless debug defaults, synced CBA Settings,
// and headless bcombat_stats HashMap telemetry.
BCT_hcProbeResult = nil;
[{
	private _origDev = bcombat_dev_mode;
	bcombat_dev_mode = true;
	bcombat_stats deleteAt "bcombat_stats_hc_probe";
	"bcombat_stats_hc_probe" call bcombat_fnc_increment_player_stat;
	private _hcStatVal = bcombat_stats getOrDefault ["bcombat_stats_hc_probe", 0];
	bcombat_stats deleteAt "bcombat_stats_hc_probe";
	bcombat_dev_mode = _origDev;

	BCT_hcProbeResult = [
		!isNil "bcombat_init_done" && { bcombat_init_done },
		call bcombat_fnc_get_role,
		bcombat_debug_enable,
		bcombat_debug_chat,
		bcombat_smoke_grenades_distance,
		bcombat_smoke_grenades_timeout,
		bcombat_stats isEqualType createHashMap,
		_hcStatVal
	];
	publicVariableServer "BCT_hcProbeResult";
}] remoteExec ["call", _hcOwner];

private _probeReceived = [{ !isNil "BCT_hcProbeResult" }, 8, 0.1] call BCT_waitUntil;
[_probeReceived, "HC1 should respond to settings/role probe"] call BCT_assertTrue;
if (_probeReceived) then {
	BCT_hcProbeResult params [
		"_hcInitDone",
		"_hcRole",
		"_hcDebugEnable",
		"_hcDebugChat",
		"_hcSmokeDist",
		"_hcSmokeTimeout",
		"_hcStatsMap",
		"_hcStatVal"
	];
	[_hcInitDone, "bcombat_init_done should be true on HC1"] call BCT_assertTrue;
	[_hcRole, "HC", "bcombat_fnc_get_role should return HC on Headless Client"] call BCT_assertEqual;
	[_hcDebugEnable, "bcombat_debug_enable should default to true on HC1"] call BCT_assertTrue;
	[_hcDebugChat, "bcombat_debug_chat should be false on HC1"] call BCT_assertFalse;
	[_hcSmokeDist, [75, 250, 0], "bcombat_smoke_grenades_distance should be [75, 250, 0] on HC1"] call BCT_assertEqual;
	[_hcSmokeTimeout, [30, 10], "bcombat_smoke_grenades_timeout should be [30, 10] on HC1"] call BCT_assertEqual;
	[_hcStatsMap, "bcombat_stats should be a HashMap on HC1"] call BCT_assertTrue;
	[_hcStatVal, 1, "bcombat_fnc_increment_player_stat should increment bcombat_stats on HC1 without player errors"] call BCT_assertEqual;
};
BCT_hcProbeResult = nil;

call compile preprocessFileLineNumbers "tests\evidence_helpers.sqf";
// The old owner's authority to stop an initiative step or discard
// its point on a cover claim must also die with local observation.
private _peekPair = [[6200,6350,0]] call BCT_screened;
_peekPair params ["_peeker","_peekTarget"];
private _peekGroup = group _peeker;
_peekGroup setCombatMode "BLUE";
_peeker disableAI "AUTOTARGET";
[[{ local _peekGroup && { leader _peekGroup == _peeker } && { currentCommand _peeker == "" }
	&& { [_peeker] call bcombat_fnc_initiative_shift_free } },4] call BCT_waitUntil,"free to peek before transfer"] call BCT_assertTrue;
[[_peeker,"bcombat_fnc_task_peek",bcombat_task_prio_initiative,[[6200,6310,0],_peekTarget,"Middle",eyePos _peekTarget]] call bcombat_fnc_task_set,
	"peek scheduled"] call BCT_assertTrue;
[[{ [_peeker] call bcombat_fnc_owner_has_peek && { currentCommand _peeker == "MOVE" }
	&& { (expectedDestination _peeker) select 1 == "LEADER PLANNED" }
	&& { ((expectedDestination _peeker) select 0) distance2D [6200,6310,0] < 0.1 } },3,0.02] call BCT_waitUntil,
	format ["local peek issued before transfer %1", [currentCommand _peeker, expectedDestination _peeker,
		[_peeker] call bcombat_fnc_order_snapshot,[_peeker] call BCT_ownerEntries]]] call BCT_assertTrue;
[_peekGroup setGroupOwner _hcOwner,"transfer walking peeker"] call BCT_assertTrue;
[[{ !local _peeker && { owner _peeker == _hcOwner } && { !([_peeker] call bcombat_fnc_owner_has_peek) }
	&& { isNil { _peekGroup getVariable "bcombat_origin_watch" } } },10] call BCT_waitUntil,
	"old owner drops the peek and its watch"] call BCT_assertTrue;
BCT_hcPeekClean = nil;
[[_peeker],{
	params ["_u"];
	BCT_hcPeekClean = local _u && { !([_u] call bcombat_fnc_owner_has_peek) };
	publicVariableServer "BCT_hcPeekClean";
}] remoteExec ["call",_hcOwner];
[[{ !isNil "BCT_hcPeekClean" && { BCT_hcPeekClean } },8] call BCT_waitUntil,"HC inherits no peek evidence"] call BCT_assertTrue;
BCT_hcPeekClean = nil;
[_peekGroup setGroupOwner 2,"return walking peeker"] call BCT_assertTrue;
[[{ local _peeker && { _peeker getVariable ["bcombat_init_done",false] } },10] call BCT_waitUntil,"peeker returned"] call BCT_assertTrue;
[[_peeker] call bcombat_fnc_owner_has_peek,"no evidence on return"] call BCT_assertFalse;
[_peekPair] call BCT_cleanup;
call BCT_endEvidence;

private _unit = [west, [2500, 2000, 0]] call BCT_spawnUnit;
private _initialized = [_unit, 8] call BCT_waitUnitInit;

[_initialized, "unit should initialize on server before HC transfer"] call BCT_assertTrue;
[local _unit, "unit should initially be local to server"] call BCT_assertTrue;
[_unit getVariable ["bcombat_initialized", false], "bcombat_initialized should be true on server before HC transfer"] call BCT_assertTrue;

private _origSkill = _unit getVariable "bcombat_skill_orig";
private _baseAc = _unit getVariable "bcombat_skill_ac";
private _origMags = count (magazines _unit);
_unit setSkill ["courage", 0.2];
private _missionCourage = _unit skill "courage";

// Suppress the unit and start a firing pause on Server before handing off to HC1.
private _triggered = [_unit, 1, 80, time + 20, time + 25, time + 30, objNull] call bcombat_fnc_fsm_trigger;
[_triggered, "bcombat_fnc_fsm_trigger should activate suppression on server before transfer"] call BCT_assertTrue;
private _suppressedOnServer = [{ (_unit skill "aimingAccuracy") < (_baseAc - 0.05) }, 3, 0.05] call BCT_waitUntil;
[_suppressedOnServer, "unit should be suppressed on server before HC transfer"] call BCT_assertTrue;

// Use a real fire task so the round trip can detect leaked AI feature flags.
private _watchTarget = [east, [2500, 2110, 0]] call BCT_spawnUnit;
_watchTarget disableAI "ALL";
(group _unit) setCombatMode "YELLOW";
private _taskStarted = [_unit, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_watchTarget, 1]] call bcombat_fnc_task_set;
[_taskStarted, "fire task should start on server before transfer"] call BCT_assertTrue;
private _fireHandle = (_unit getVariable ["bcombat_task", [scriptNull]]) select 0;
private _taskApplied = [{ !(_unit checkAIFeature "AUTOTARGET") }, 3, 0.02] call BCT_waitUntil;
[_taskApplied, "fire task should disable AUTOTARGET before transfer"] call BCT_assertTrue;

[{
	_unit getVariable ["bcombat_fire_stopped", false]
}, 3, 0.02] call BCT_waitUntil;
[_unit getVariable ["bcombat_fire_stopped", false], "the fire task should own the firing pause before transfer"] call BCT_assertTrue;
[getForcedSpeed _unit, 0, "stop should apply an engine speed cap before transfer"] call BCT_assertEqual;

private _speedSnapshot = _unit getVariable ["bcombat_stop_ai_state", []];
[_speedSnapshot param [1, -2], -1, "the interrupted pause should have captured unrestricted movement"] call BCT_assertEqual;
[_unit, [2510, 2005, 0], 30] call bcombat_fnc_cover_blacklist_add;
_unit setVariable ["bcombat_cover_meta", [getPosASL _unit, objNull, "hard", "low", [2500, 2110, 6.5], time]];
_unit setVariable ["bcombat_peek_stance", "Up"];
// An owner record that nothing but locality loss clears: no hold for task_rejoin to release, no move to end.
_unit setVariable ["bcombat_owner", createHashMapFromArray [["claims", createHashMap], ["cover", createHashMapFromArray [["probe", true]]]]];
_unit setVariable ["bcombat_owner_log", [[time, "cover", "probe", "", "none", ""]]];
private _grp = group _unit;
private _transferIssued = false;
isNil {
	// Leave the active pause for the Local EH to clear and prevent fresh engagements on either owner.
	_grp setCombatMode "BLUE";
	_watchTarget setCaptive true;
	_unit setVariable ["bcombat_last_sight",[_watchTarget,_grp,time,eyePos _watchTarget,1,false]];
	_transferIssued = _grp setGroupOwner _hcOwner;
};
[_transferIssued, "setGroupOwner to HC1 should return true"] call BCT_assertTrue;

private _transferred = [{ !isNull _unit && { !local _unit } && { owner _unit == _hcOwner } }, 10, 0.1] call BCT_waitUntil;
[_transferred, "unit locality should transfer to HC1"] call BCT_assertTrue;
[alive _unit, "unit should remain alive after HC transfer"] call BCT_assertTrue;

// Old owner (Server) must cancel local task/stop handles and exit pure-SQF suppression cleanly.
private _oldOwnerCleaned = [{
	!([_unit] call bcombat_fnc_has_task)
	&& { !([_unit] call bcombat_fnc_is_stopped) }
	&& { scriptDone _fireHandle }
	&& { !([_unit] call bcombat_fnc_suppression_is_active) }
}, 5, 0.05] call BCT_waitUntil;
[_oldOwnerCleaned, "server should clear task, stop, and suppression state upon losing locality"] call BCT_assertTrue;
[isNil {_unit getVariable "bcombat_last_sight"},"departing server discards personal observation"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_init_done" }, "server should clear local bcombat_init_done upon losing locality"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_cover_meta" }, "server should clear local bcombat_cover_meta upon losing locality"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_peek_stance" }, "server should clear local bcombat_peek_stance upon losing locality"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_owner" }, "server should drop the local owner record upon losing locality"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_owner_log" }, "server should drop the local decision log upon losing locality"] call BCT_assertTrue;
[(_grp getVariable ["bcombat_cover_blacklist", []]), [], "server should release local unit cover reservations upon losing locality"] call BCT_assertEqual;

// Exercise the overlay's real request/reply path without a graphical client.
private _savedDevMode = bcombat_dev_mode;
bcombat_dev_mode = true;
_unit setVariable ["bcombat_debug_sample", nil];
["bcombat_debug_sample_request", [_watchTarget, [_unit]], _unit] call CBA_fnc_targetEvent;
private _sampleReceived = [{ !isNil { _unit getVariable "bcombat_debug_sample" } }, 3, 0.05] call BCT_waitUntil;
[_sampleReceived, "viewer should receive the HC owner's overhead sample"] call BCT_assertTrue;
if (_sampleReceived) then {
	private _sample = (_unit getVariable "bcombat_debug_sample") select 1;
	[(_sample select 1) find "task idle | FSM " >= 0, "overhead sample should report the cleared task and danger FSM"] call BCT_assertTrue;
};
bcombat_dev_mode = _savedDevMode;

// Probe HC1 (new owner) to verify locality-gain contract.
BCT_hcUnitProbe = nil;
[[_unit], {
	params ["_u"];
	private _deadline = diag_tickTime + 4;
	waitUntil {
		diag_tickTime >= _deadline
		|| { local _u && { _u getVariable ["bcombat_init_done", false] } }
	};
	BCT_hcUnitProbe = [
		local _u,
		_u getVariable ["bcombat_initialized", false],
		_u getVariable ["bcombat_init_done", false],
		_u getVariable ["bcombat_skill_orig", -1],
		_u skill "aimingAccuracy",
		_u getVariable ["bcombat_suppression_level", -1],
		count (magazines _u),
		[_u] call bcombat_fnc_is_ai_unit,
		_u checkAIFeature "AUTOTARGET",
		getForcedSpeed _u,
		_u skill "courage",
		(_u getVariable ["bcombat_last_sight",[]]) param [3,[]]
	];
	_u setVariable ["bcombat_last_sight",[_u,group _u,time,eyePos _u,1,true]];
	publicVariableServer "BCT_hcUnitProbe";
}] remoteExec ["spawn", _hcOwner];

private _hcUnitReceived = [{ !isNil "BCT_hcUnitProbe" }, 8, 0.1] call BCT_waitUntil;
[_hcUnitReceived, "HC1 should report unit state after locality transfer"] call BCT_assertTrue;
if (_hcUnitReceived) then {
	[BCT_hcUnitProbe select 11,[],"HC starts without server point"] call BCT_assertEqual;
	BCT_hcUnitProbe params [
		"_hcLocal",
		"_hcInitialized",
		"_hcInitDone",
		"_hcOrigSkill",
		"_hcAc",
		"_hcSupLevel",
		"_hcMags",
		"_hcIsAi",
		"_hcAutoTarget",
		"_hcForcedSpeed",
		"_hcCourage"
	];
	[_hcLocal, "unit should be local on HC1"] call BCT_assertTrue;
	[_hcInitialized, "public bcombat_initialized should remain true on HC1"] call BCT_assertTrue;
	[_hcInitDone, "HC1 Local EH should complete local setup (bcombat_init_done=true)"] call BCT_assertTrue;
	[_hcOrigSkill isEqualType [] && { count _hcOrigSkill == 9 }, format ["public bcombat_skill_orig array should survive Server -> HC1 transfer (got %1)", _hcOrigSkill]] call BCT_assertTrue;
	if (_hcOrigSkill isEqualType [] && { count _hcOrigSkill == count _origSkill }) then {
		{
			[_x, _origSkill select _forEachIndex, 0.001, format ["bcombat_skill_orig[%1] should survive Server -> HC1 transfer", _forEachIndex]] call BCT_assertNear;
		} forEach _hcOrigSkill;
	};
	[_hcAc, _baseAc, 0.005, "HC1 Local EH should restore clean baseline aimingAccuracy from bcombat_skill_orig"] call BCT_assertNear;
	[_hcSupLevel, 0, "HC1 Local EH should reset local bcombat_suppression_level to 0"] call BCT_assertEqual;
	[_hcMags, _origMags, "HC1 must not duplicate one-time loadout mutations on locality gain"] call BCT_assertEqual;
	[_hcIsAi, "unit should pass bcombat_fnc_is_ai_unit on HC1"] call BCT_assertTrue;
	[_hcAutoTarget, "interrupted Server fire task must not leave AUTOTARGET disabled on HC1"] call BCT_assertTrue;
	[_hcForcedSpeed, -1, "interrupted Server stop must not leave a speed cap on HC1"] call BCT_assertEqual;
	[_hcCourage, _missionCourage, 0.005, "locality setup on HC1 should preserve mission-configured courage"] call BCT_assertNear;
};
BCT_hcUnitProbe = nil;

// Round-trip transfer back: HC1 -> Server (owner 2).
private _returnIssued = _grp setGroupOwner 2;
[_returnIssued, "setGroupOwner back to server (2) should return true"] call BCT_assertTrue;

private _returned = [{ !isNull _unit && { local _unit } && { _unit getVariable ["bcombat_init_done", false] } }, 10, 0.1] call BCT_waitUntil;
[_returned, "unit should transfer back to server and re-run local setup cleanly"] call BCT_assertTrue;
[_unit getVariable ["bcombat_initialized", false], "bcombat_initialized should remain true after HC1 -> Server return"] call BCT_assertTrue;
[(_unit getVariable ["bcombat_last_sight",[]]) param [3,[]],[],"returning owner cannot inherit or resurrect a point"] call BCT_assertEqual;
private _retOrigSkill = _unit getVariable ["bcombat_skill_orig", []];
[_retOrigSkill isEqualType [] && { count _retOrigSkill == 9 }, "bcombat_skill_orig should remain a 9-element array after round-trip"] call BCT_assertTrue;
if (_retOrigSkill isEqualType [] && { count _retOrigSkill == count _origSkill }) then {
	{
		[_x, _origSkill select _forEachIndex, 0.001, format ["bcombat_skill_orig[%1] should remain intact after round-trip", _forEachIndex]] call BCT_assertNear;
	} forEach _retOrigSkill;
};
[_unit skill "aimingAccuracy", _baseAc, 0.005, "baseline aimingAccuracy should be restored on Server after round-trip"] call BCT_assertNear;
[[_unit] call bcombat_fnc_is_ai_unit, "unit should pass bcombat_fnc_is_ai_unit on Server after round-trip"] call BCT_assertTrue;
[_unit checkAIFeature "AUTOTARGET", "interrupted fire task must restore AUTOTARGET on the Server after round-trip"] call BCT_assertTrue;
[getForcedSpeed _unit, -1, "interrupted stop must restore normal speed on the Server after round-trip"] call BCT_assertEqual;

sleep 0.25;
[getForcedSpeed _unit, -1, "speed restoration should survive engine updates after locality returns"] call BCT_assertEqual;

// A real search may outlast its reservation. Neither the first hand-off
// nor the return may transfer (or resurrect) authority over that Move.
private _searcher = [west,[1900,1500,0]] call BCT_spawnUnit;
private _searchGroup = group _searcher;
_searchGroup setCombatMode "YELLOW";
_searchGroup enableAttack false;
private _sound = [east,[1900,6100,0]] call BCT_spawnUnit;
_sound disableAI "ALL";
[[_searcher,8] call BCT_waitUnitInit,"local scout ready"] call BCT_assertTrue;
[_searcher,[1900,1650,0],0,_sound] call bcombat_fnc_investigate;
[!isNil { _searcher getVariable "bcombat_search_move" },"live scout before transfer"] call BCT_assertTrue;
[_searchGroup setGroupOwner _hcOwner,"transfer scout to HC"] call BCT_assertTrue;
[[{ !local _searcher && { owner _searcher == _hcOwner } },10] call BCT_waitUntil,"HC owns scout"] call BCT_assertTrue;
[isNil { _searcher getVariable "bcombat_search_move" },"server forgets scout order"] call BCT_assertTrue;
[[{ isNil { _searchGroup getVariable "bcombat_origin_watch" } },5] call BCT_waitUntil,"server drops group search watches"] call BCT_assertTrue;
BCT_hcSearchClean = nil;
[[_searcher], {
	params ["_u"];
	BCT_hcSearchClean = local _u && { isNil { _u getVariable "bcombat_search_move" } };
	publicVariableServer "BCT_hcSearchClean";
}] remoteExec ["call",_hcOwner];
[[{ !isNil "BCT_hcSearchClean" },8] call BCT_waitUntil,"HC checked the search"] call BCT_assertTrue;
[missionNamespace getVariable ["BCT_hcSearchClean",false],"HC inherits no search origin"] call BCT_assertTrue;
BCT_hcSearchClean = nil;
[_searchGroup setGroupOwner 2,"return scout to server"] call BCT_assertTrue;
[[{ local _searcher && { _searcher getVariable ["bcombat_init_done",false] } },10] call BCT_waitUntil,
	"scout returned to server"] call BCT_assertTrue;
[isNil { _searcher getVariable "bcombat_search_move" },"old search cannot resume on reacquisition"] call BCT_assertTrue;
[[_searcher,_sound]] call BCT_cleanup;

// LOF HC locality contract:
// Transferring a unit to HC1 while LOF-inhibited must clear old-owner state, never leak a permanent
// FIREWEAPON lock onto HC1, and HC1 must still detect a Server-owned (remote) friendly blocker.
private _savedLofSafety = bcombat_allow_lof_safety;
bcombat_allow_lof_safety = true;
publicVariable "bcombat_allow_lof_safety";
private _lofAlly = [west, [2530, 2030, 0]] call BCT_spawnUnit;
_lofAlly allowDamage false;
removeAllWeapons _lofAlly;
_lofAlly disableAI "ALL";
_lofAlly setUnitPos "UP";
_watchTarget setPosATL [2500, 2080, 0];
_watchTarget setCaptive false;
_unit setPosATL [2500, 2000, 0];
_unit setDir (_unit getDir _watchTarget);
_unit doWatch (ASLToAGL (eyePos _watchTarget));
_unit reveal [_watchTarget, 4];
_grp setCombatMode "YELLOW";

private _lofStarted = [_unit, "bcombat_fnc_task_fire", bcombat_task_prio_fire_normal, [_watchTarget, 1]] call bcombat_fnc_task_set;
[_lofStarted, "LOF HC test fire task should start on server"] call BCT_assertTrue;
private _lofState = _unit getVariable ["bcombat_fire_state", createHashMap];
_lofState set ["engageUntil", time + 10];
private _lofEngaged = [{ _lofState getOrDefault ["directActive", false] }, 3, 0.05] call BCT_waitUntil;
[_lofEngaged, "LOF HC test fire task should issue direct fire on clear lane before ally enters"] call BCT_assertTrue;
_lofAlly setPosATL [2500, 2030, 0];
private _lofInhibited = [{
	(_unit getVariable ["bcombat_lof_blocked", false])
		&& { !(_unit checkAIFeature "FIREWEAPON") }
}, 3, 0.05] call BCT_waitUntil;
[_lofInhibited, "LOF fire task should enter LOF-inhibited state before HC transfer"] call BCT_assertTrue;

private _lofTransfer = false;
isNil {
	_grp setCombatMode "BLUE";
	_lofTransfer = _grp setGroupOwner _hcOwner;
};
[_lofTransfer, "setGroupOwner to HC1 while LOF-inhibited should return true"] call BCT_assertTrue;

private _lofTransferred = [{ !local _unit && { owner _unit == _hcOwner } }, 10, 0.1] call BCT_waitUntil;
[_lofTransferred, "unit should transfer to HC1 while LOF-inhibited"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_lof_blocked" }, "old owner should clear bcombat_lof_blocked on locality loss"] call BCT_assertTrue;

BCT_hcLofProbe = nil;
[[_unit, _watchTarget], {
	params ["_u", "_t"];
	private _deadline = diag_tickTime + 4;
	waitUntil {
		diag_tickTime >= _deadline
		|| { bcombat_allow_lof_safety && { local _u } && { _u getVariable ["bcombat_init_done", false] } && { _u checkAIFeature "FIREWEAPON" } }
	};
	BCT_hcLofProbe = [
		_u checkAIFeature "FIREWEAPON",
		[_u, _t, false, _t] call bcombat_fnc_is_lof_clear
	];
	publicVariableServer "BCT_hcLofProbe";
}] remoteExec ["spawn", _hcOwner];

private _hcLofRec = [{ !isNil "BCT_hcLofProbe" }, 8, 0.1] call BCT_waitUntil;
[_hcLofRec, "HC1 should respond to LOF probe"] call BCT_assertTrue;
if (_hcLofRec) then {
	BCT_hcLofProbe params ["_hcFireWeapon", "_hcClearWithRemoteAlly"];
	[_hcFireWeapon, "HC1 must not inherit a leaked FIREWEAPON lock after mid-inhibit transfer"] call BCT_assertTrue;
	[_hcClearWithRemoteAlly, "HC1 LOF check must detect a Server-owned remote friendly on the firing line"] call BCT_assertFalse;
};
BCT_hcLofProbe = nil;

// Move the Server-owned ally clear of the lane and confirm HC1 sees a clear corridor.
_lofAlly setPosATL [2530, 2030, 0];
sleep 0.3;
[[_unit, _watchTarget], {
	params ["_u", "_t"];
	private _deadline = diag_tickTime + 3;
	waitUntil {
		diag_tickTime >= _deadline || { [_u, _t, false, _t] call bcombat_fnc_is_lof_clear }
	};
	BCT_hcLofProbe = [_u, _t, false, _t] call bcombat_fnc_is_lof_clear;
	publicVariableServer "BCT_hcLofProbe";
}] remoteExec ["spawn", _hcOwner];
private _hcLofClearRec = [{ !isNil "BCT_hcLofProbe" }, 8, 0.1] call BCT_waitUntil;
[_hcLofClearRec && { BCT_hcLofProbe }, "HC1 LOF check should clear once remote Server-owned ally moves aside"] call BCT_assertTrue;
BCT_hcLofProbe = nil;

private _lofReturn = _grp setGroupOwner 2;
[_lofReturn, "setGroupOwner back to server after LOF HC check should return true"] call BCT_assertTrue;
private _lofReturned = [{ local _unit && { _unit getVariable ["bcombat_init_done", false] } }, 10, 0.1] call BCT_waitUntil;
[_lofReturned, "unit should return to server after LOF HC check"] call BCT_assertTrue;
[_unit checkAIFeature "FIREWEAPON", "FIREWEAPON should remain enabled on Server after LOF round-trip"] call BCT_assertTrue;

// LOF-04: Machine-local FIREWEAPON locks on HC1 must survive Server inhibit + round-trip without override
private _ctrlGrp = createGroup [west, true];
private _ctrlUnit = _ctrlGrp createUnit ["B_Soldier_F", [2505, 2000, 0], [], 0, "NONE"];
_ctrlUnit allowDamage false;
_ctrlUnit allowFleeing 0;
_ctrlGrp setCombatMode "BLUE";
[_ctrlUnit, 8] call BCT_waitUnitInit;

[_grp setGroupOwner _hcOwner, "LOF-04 transfer _unit to HC1 should return true"] call BCT_assertTrue;
[_ctrlGrp setGroupOwner _hcOwner, "LOF-04 transfer _ctrlUnit to HC1 should return true"] call BCT_assertTrue;
private _bothOnHc = [{
	!local _unit && { owner _unit == _hcOwner }
		&& { !local _ctrlUnit } && { owner _ctrlUnit == _hcOwner }
}, 10, 0.1] call BCT_waitUntil;
[_bothOnHc, "LOF-04 both units should arrive on HC1"] call BCT_assertTrue;

BCT_hcLockProbe = nil;
[[_unit, _ctrlUnit], {
	params ["_u", "_c"];
	private _deadline = diag_tickTime + 5;
	waitUntil { diag_tickTime >= _deadline || { local _u && { local _c } && { _u getVariable ["bcombat_init_done", false] } && { _c getVariable ["bcombat_init_done", false] } } };
	_u disableAI "FIREWEAPON";
	_c disableAI "FIREWEAPON";
	BCT_hcLockProbe = [_u checkAIFeature "FIREWEAPON", _c checkAIFeature "FIREWEAPON"];
	publicVariableServer "BCT_hcLockProbe";
}] remoteExec ["spawn", _hcOwner];
private _hcLocked = [{ !isNil "BCT_hcLockProbe" }, 8, 0.1] call BCT_waitUntil;
[_hcLocked && { BCT_hcLockProbe isEqualTo [false, false] }, format ["LOF-04 HC1 mission FIREWEAPON locks should apply on both units (got %1)", BCT_hcLockProbe]] call BCT_assertTrue;
BCT_hcLockProbe = nil;

[_grp setGroupOwner 2, "LOF-04 return _unit to Server should return true"] call BCT_assertTrue;
[_ctrlGrp setGroupOwner 2, "LOF-04 return _ctrlUnit to Server should return true"] call BCT_assertTrue;
private _bothOnSrv = [{ local _unit && { local _ctrlUnit } }, 10, 0.1] call BCT_waitUntil;
[_bothOnSrv, "LOF-04 both units should return to Server"] call BCT_assertTrue;
[_unit checkAIFeature "FIREWEAPON", "LOF-04 _unit FIREWEAPON should be enabled on Server before inhibit"] call BCT_assertTrue;
[_ctrlUnit checkAIFeature "FIREWEAPON", "LOF-04 _ctrlUnit FIREWEAPON should be enabled on Server"] call BCT_assertTrue;

[_unit] call bcombat_fnc_lof_inhibit_set;
[_unit checkAIFeature "FIREWEAPON", "LOF-04 Server inhibit should disable FIREWEAPON on _unit"] call BCT_assertFalse;

[_grp setGroupOwner _hcOwner, "LOF-04 return _unit to HC1 while inhibited should return true"] call BCT_assertTrue;
[_ctrlGrp setGroupOwner _hcOwner, "LOF-04 return _ctrlUnit to HC1 should return true"] call BCT_assertTrue;
private _bothBackHc = [{
	!local _unit && { owner _unit == _hcOwner }
		&& { !local _ctrlUnit } && { owner _ctrlUnit == _hcOwner }
}, 10, 0.1] call BCT_waitUntil;
[_bothBackHc, "LOF-04 both units should return to HC1"] call BCT_assertTrue;

BCT_hcLockProbe = nil;
[[_unit, _ctrlUnit], {
	params ["_u", "_c"];
	private _deadline = diag_tickTime + 5;
	waitUntil { diag_tickTime >= _deadline || { local _u && { local _c } && { _u getVariable ["bcombat_init_done", false] } && { _c getVariable ["bcombat_init_done", false] } } };
	sleep 0.25;
	BCT_hcLockProbe = [_u checkAIFeature "FIREWEAPON", _c checkAIFeature "FIREWEAPON"];
	_u enableAI "FIREWEAPON";
	_c enableAI "FIREWEAPON";
	publicVariableServer "BCT_hcLockProbe";
}] remoteExec ["spawn", _hcOwner];
private _hcPreserved = [{ !isNil "BCT_hcLockProbe" }, 8, 0.1] call BCT_waitUntil;
[_hcPreserved && { BCT_hcLockProbe isEqualTo [false, false] }, format ["LOF-04 returning LOF-inhibited unit to HC1 must NOT override HC1 mission FIREWEAPON locks (got %1)", BCT_hcLockProbe]] call BCT_assertTrue;
BCT_hcLockProbe = nil;

[_grp setGroupOwner 2, "LOF-04 return _unit to Server for cleanup"] call BCT_assertTrue;
[_ctrlGrp setGroupOwner 2, "LOF-04 return _ctrlUnit to Server for cleanup"] call BCT_assertTrue;
[{ local _unit && { local _ctrlUnit } }, 10, 0.1] call BCT_waitUntil;
[_unit] call bcombat_fnc_lof_inhibit_clear;
[_unit checkAIFeature "FIREWEAPON", "LOF-04 Server round-trip should restore _unit FIREWEAPON cleanly"] call BCT_assertTrue;

// Suppression HC locality contract:
// 1) Transient suppression variables must be cleared on locality loss.
// 2) Cross-owner Suppressed delivery (HC shooter -> Server receiver, Server shooter -> HC receiver)
//    must elevate suppression on the receiver's owner machine.
private _t9SavedDegrade = bcombat_degradation_distance;
bcombat_degradation_distance = -1;
publicVariable "bcombat_degradation_distance";
bcombat_player_positions_until = -1;

_unit setVariable ["bcombat_suppression_recover_rem", 0.75];
_unit setVariable ["bcombat_suppression_threat", [_watchTarget, time]];
_unit setVariable ["bcombat_bullet_last_window", [time, _watchTarget, 0.5, 0, 2, 2, "exposed", 35, 0, 0, true]];
_unit setVariable ["bcombat_fire_bearing", [time, getPosASL _unit, [0, 1, 0], _watchTarget, 0, 5, 100]];
_unit setVariable ["bcombat_fire_bearing_draws", [[_watchTarget, 0, 1]]];
_unit setVariable ["bcombat_contact_next", time + 5];
_unit setVariable ["bcombat_last_hit", time];
_unit setVariable ["bcombat_cover_retry", [time + 2, time + 4, _grp, _watchTarget, "hit", []]];
[_grp setGroupOwner _hcOwner, "suppression transfer _unit to HC1 should return true"] call BCT_assertTrue;
private _t9OnHc = [{ !local _unit && { owner _unit == _hcOwner } }, 10, 0.1] call BCT_waitUntil;
[_t9OnHc, "suppression _unit should arrive on HC1"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_contact_next" } && { isNil { _unit getVariable "bcombat_last_hit" } }, "Local contact cooldowns must not survive transfer"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_cover_retry" }, "Loss of locality must cancel pending movement feedback"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_suppression_recover_rem" }, "old owner should clear bcombat_suppression_recover_rem on locality loss"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_suppression_threat" }, "old owner should clear bcombat_suppression_threat on locality loss"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_bullet_last_window" }, "old owner should clear bcombat_bullet_last_window on locality loss"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_fire_bearing" }, "old owner should clear bcombat_fire_bearing on locality loss (fire bearing)"] call BCT_assertTrue;
[isNil { _unit getVariable "bcombat_fire_bearing_draws" }, "old owner should clear bcombat_fire_bearing_draws on locality loss (fire bearing)"] call BCT_assertTrue;

// Cross-owner Suppressed delivery: HC1 shooter (_unit) -> Server receiver (_t9SrvRecv),
// and Server shooter (_t9SrvRecv) -> HC1 receiver (_unit).
private _t9SrvGrp = createGroup [east, true];
private _t9SrvRecv = _t9SrvGrp createUnit ["O_Soldier_F", [2500, 2035, 0], [], 0, "NONE"];
_t9SrvRecv allowDamage false;
_t9SrvRecv allowFleeing 0;
_t9SrvRecv disableAI "MOVE";
_t9SrvRecv disableAI "TARGET";
_t9SrvRecv disableAI "AUTOTARGET";
_t9SrvRecv setUnitPos "UP";
_t9SrvGrp setCombatMode "BLUE";
[_t9SrvRecv, 8] call BCT_waitUnitInit;
_t9SrvRecv setVariable ["bcombat_suppression_level", 0];
_t9SrvRecv setVariable ["bcombat_suppression_time", -999];

BCT_t9SrvSupHits = 0;
_t9SrvRecv addEventHandler ["Suppressed", {
	params ["_u", "_dist", "_sh", "_inst", "_ao", "_ac"];
	if (local _u && { _dist >= 0 }) then { BCT_t9SrvSupHits = BCT_t9SrvSupHits + 1; };
}];

[[_unit, _t9SrvRecv], {
	params ["_hcU", "_srvU"];
	private _deadline = diag_tickTime + 5;
	waitUntil { diag_tickTime >= _deadline || { local _hcU && { _hcU getVariable ["bcombat_init_done", false] } } };
	bcombat_player_positions_until = -1;
	_hcU allowDamage false;
	_hcU allowFleeing 0;
	_hcU enableAI "ALL";
	_hcU disableAI "MOVE";
	_hcU disableAI "TARGET";
	_hcU disableAI "AUTOTARGET";
	_hcU setUnitPos "UP";
	_hcU setBehaviour "COMBAT";
	(group _hcU) setCombatMode "BLUE";
	_hcU setPosATL [2500, 2000, 0];
	private _aim = [2500.6, 2045, 1.3];
	_hcU setDir (_hcU getDir _aim);
	_hcU doWatch _aim;
	sleep 0.8;
	private _w = primaryWeapon _hcU;
	private _m = (getArray (configFile >> "CfgWeapons" >> _w >> "modes")) param [0, "Single"];
	if (_m == "this") then { _m = _w; };
	private _aimDeadline = diag_tickTime + 2.0;
	private _dirToAim = vectorNormalized ((ATLToASL _aim) vectorDiff (eyePos _hcU));
	waitUntil {
		diag_tickTime >= _aimDeadline || { (_dirToAim vectorCos (_hcU weaponDirection _w)) > 0.99 }
	};
	for "_i" from 1 to 6 do {
		_hcU forceWeaponFire [_w, _m];
		sleep 0.2;
	};
}] remoteExec ["spawn", _hcOwner];

private _hcToSrvDelivered = [{ BCT_t9SrvSupHits > 0 && { (_t9SrvRecv getVariable ["bcombat_suppression_level", 0]) > 0 } }, 8, 0.1] call BCT_waitUntil;
[_hcToSrvDelivered, format ["HC shooter firing past Server receiver should trigger Suppressed and elevate suppression (hits=%1 lvl=%2)", BCT_t9SrvSupHits, _t9SrvRecv getVariable ["bcombat_suppression_level", 0]]] call BCT_assertTrue;

// Reverse direction: Server shooter (_t9SrvRecv) firing past HC1 receiver (_unit).
BCT_t9HcSupProbe = nil;
[[_unit], {
	params ["_hcU"];
	_hcU allowFleeing 0;
	_hcU setVariable ["bcombat_suppression_level", 0];
	_hcU setVariable ["bcombat_suppression_time", -999];
	private _eh = _hcU addEventHandler ["Suppressed", {
		params ["_u", "_dist"];
		if (local _u && { _dist >= 0 }) then { _u setVariable ["BCT_t9HcSupHits", (_u getVariable ["BCT_t9HcSupHits", 0]) + 1]; };
	}];
	_hcU setVariable ["BCT_t9HcSupEh", _eh];
	_hcU setVariable ["BCT_t9HcSupHits", 0];
}] remoteExec ["call", _hcOwner];
sleep 0.2;

_t9SrvRecv setPosATL [2500, 2035, 0];
_t9SrvRecv setBehaviour "COMBAT";
private _revAim = [2500.6, 1990, 1.3];
_t9SrvRecv setDir (_t9SrvRecv getDir _revAim);
_t9SrvRecv doWatch _revAim;
sleep 0.8;
private _sw = primaryWeapon _t9SrvRecv;
private _sm = (getArray (configFile >> "CfgWeapons" >> _sw >> "modes")) param [0, "Single"];
if (_sm == "this") then { _sm = _sw; };
[{
	private _dirToRev = vectorNormalized ((ATLToASL _revAim) vectorDiff (eyePos _t9SrvRecv));
	(_dirToRev vectorCos (_t9SrvRecv weaponDirection _sw)) > 0.99
}, 2.0, 0.1] call BCT_waitUntil;
for "_i" from 1 to 6 do {
	_t9SrvRecv forceWeaponFire [_sw, _sm];
	sleep 0.2;
};
sleep 0.4;

[[_unit, _t9SrvRecv], {
	params ["_hcU", "_srvShooter"];
	private _eh = _hcU getVariable ["BCT_t9HcSupEh", -1];
	if (_eh >= 0) then { _hcU removeEventHandler ["Suppressed", _eh]; };
	// The HC's own copy of the server's round gives the HC-local soldier a fire bearing.
	private _bearing = [_hcU, _srvShooter] call bcombat_fnc_get_fire_bearing;
	private _azErr = 180;
	if (_bearing select 0) then {
		_azErr = abs ((_hcU getDir (_bearing select 1)) - (_hcU getDir _srvShooter));
		_azErr = _azErr min (360 - _azErr);
	};
	BCT_t9HcSupProbe = [
		_hcU getVariable ["BCT_t9HcSupHits", 0], _hcU getVariable ["bcombat_suppression_level", 0],
		_bearing select 0, _azErr, (_hcU getVariable ["bcombat_fire_bearing", []]) param [5, -1]
	];
	publicVariableServer "BCT_t9HcSupProbe";
}] remoteExec ["call", _hcOwner];

private _srvToHcRec = [{ !isNil "BCT_t9HcSupProbe" }, 6, 0.1] call BCT_waitUntil;
[_srvToHcRec, "HC1 should report reverse cross-owner Suppressed probe"] call BCT_assertTrue;
if (_srvToHcRec) then {
	BCT_t9HcSupProbe params ["_hcSupHits", "_hcSupLvl", "_hcBearing", "_hcBearingErr", "_hcSpread"];
	[_hcSupHits > 0 && { _hcSupLvl > 0 }, format ["Server shooter firing past HC receiver should trigger Suppressed and elevate suppression (hits=%1 lvl=%2)", _hcSupHits, _hcSupLvl]] call BCT_assertTrue;
	[_hcBearing && { _hcBearingErr <= _hcSpread + 2 }, format ["fire bearing: the HC receiver should record a fire bearing toward the server shooter (has=%1 off=%2 spread=%3)", _hcBearing, _hcBearingErr, _hcSpread]] call BCT_assertTrue;
};
BCT_t9HcSupProbe = nil;
BCT_t9SrvSupHits = nil;

[_grp setGroupOwner 2, "suppression return _unit to Server for cleanup"] call BCT_assertTrue;
[{ local _unit }, 10, 0.1] call BCT_waitUntil;
bcombat_degradation_distance = _t9SavedDegrade;
publicVariable "bcombat_degradation_distance";
bcombat_player_positions_until = -1;

bcombat_allow_lof_safety = _savedLofSafety;
publicVariable "bcombat_allow_lof_safety";

// Transfer after the cover route check but before the first stride. Hold only
// this scheduled probe open until Local cancels the pending task.
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
private _pendingUnit = [west, [7100, 1610, 0]] call BCT_spawnUnit;
private _pendingGroup = group _pendingUnit;
private _untouched = [west, [7100, 1760, 0]] call BCT_spawnUnit;
[[_untouched] call BCT_waitUnitInit, "transfer control initialized"] call BCT_assertTrue;
[[_pendingUnit] call BCT_waitUnitInit, "pending cover initialized"] call BCT_assertTrue;
call BCT_beginCoverLaunch;
_pendingUnit setVariable ["bcombat_move_to_cover_checktime",1234];
[[_pendingUnit, "whole", "transfer", {
	params ["_u", "", "_plan"];
	_u setVariable ["BCT_coverPaused", canSuspend && { (_plan get "why") == "" }];
	private _deadline = diag_tickTime + 35;
	if (canSuspend) then { waitUntil { !local _u || { diag_tickTime >= _deadline } }; };
},true] call BCT_submitCoverLaunch, "pending cover accepted"] call BCT_assertTrue;
[[{ _pendingUnit getVariable ["BCT_coverPaused", false] }, 4, 0.05] call BCT_waitUntil, "cover probe paused before issue"] call BCT_assertTrue;
private _pendingHandle = (_pendingUnit getVariable ["bcombat_task", []]) param [0, scriptNull];
[[_pendingUnit, "move"] call bcombat_fnc_owner_holds, "pending cover has no travel claim"] call BCT_assertFalse;
[_pendingGroup setGroupOwner _hcOwner, "transfer pending cover to HC1"] call BCT_assertTrue;
[(group _untouched) setGroupOwner _hcOwner, "transfer control to HC1"] call BCT_assertTrue;
[[{ !local _pendingUnit && { owner _pendingUnit == _hcOwner } && { scriptDone _pendingHandle } }, 30, 0.05] call BCT_waitUntil, "old pending script ended on transfer"] call BCT_assertTrue;
call BCT_endCoverLaunch;
[_pendingGroup getVariable ["bcombat_cover_blacklist", []], [], "reservation cleared on transfer"] call BCT_assertEqual;
{
	[isNil { _pendingUnit getVariable _x }, "server cleared " + _x] call BCT_assertTrue;
} forEach ["bcombat_task", "bcombat_owner", "bcombat_stance", "bcombat_task_ai_state", "bcombat_hop_ai_state", "bcombat_hop"];
BCT_pendingTransfer = nil;
[[_pendingUnit, _untouched], {
	params ["_u", "_control"];
	private _actors = [_u, _control];
	private _deadline = diag_tickTime + 10;
	waitUntil { _actors findIf { !local _x || { !local group _x } || { !(_x getVariable ["bcombat_init_done", false]) } } < 0 || { diag_tickTime >= _deadline } };
	private _at = diag_frameNo;
	waitUntil { diag_frameNo > _at + 3 };
	private _free = local _u && { isNil { _u getVariable "bcombat_move_to_cover_checktime" } }
		&& { isNil { _u getVariable "bcombat_owner" } } && { !([_u] call bcombat_fnc_has_task) }
		&& { !([_u] call bcombat_fnc_hop_active) } && { getForcedSpeed _u == -1 }
		&& { (["TARGET", "AUTOTARGET", "PATH", "MOVE"] findIf { !(_u checkAIFeature _x) }) < 0 };
	private _pose = toUpper unitPos _u;
	private _sample = { _actors apply { [local _x, local group _x, getPosATL _x, currentCommand _x, expectedDestination _x] } };
	private _before = call _sample;
	{ if (local _x) then { _x doMove ((getPosATL _x) vectorAdd [-50, 0, 0]); }; } forEach _actors;
	private _issued = call _sample;
	_deadline = diag_tickTime + 12;
	waitUntil { _actors findIf { (getPosATL _x select 0) >= 7097 } < 0 || { diag_tickTime >= _deadline } };
	BCT_pendingTransfer = [_free, _actors findIf { (getPosATL _x select 0) >= 7097 } < 0, _pose, _before, _issued, call _sample];
	publicVariableServer "BCT_pendingTransfer";
}] remoteExec ["spawn", _hcOwner];
[[{ !isNil "BCT_pendingTransfer" }, 25, 0.1] call BCT_waitUntil, "HC1 reported pending cover transfer"] call BCT_assertTrue;
if (!isNil "BCT_pendingTransfer") then {
	diag_log format ["[BCOMBAT_TEST] INFO pending cover and untouched control on HC1 %1", BCT_pendingTransfer];
	[BCT_pendingTransfer select [0, 3], [true, true, "AUTO"], "HC1 had no stale launch and both units progressed west"] call BCT_assertEqual;
};
BCT_pendingTransfer = nil;
// A Local callback can see the unit before its group has caught up. Even
// an otherwise eligible actor must decline new work during that interval.
private _gainProbe = _pendingUnit addEventHandler ["Local", {
	params ["_u", "_here"];
	if (!_here || { local group _u }) exitWith {};
	// The class Local handler can still be waiting. Run normal unit setup
	// first so its initialization guard cannot mask a missing group check.
	if !(_u getVariable ["bcombat_init_done",false]) then { [_u] call bcombat_fnc_unit_setup_local; };
	private _spot = (getPosATL _u) vectorAdd [19,0,0];
	private _eligible = [_u] call bcombat_fnc_is_ai_unit && { [_u,_spot] call bcombat_fnc_can_move_to_cover };
	private _ok = [_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,[[_spot,objNull,0]]] call bcombat_fnc_task_set;
	diag_log format ["[BCOMBAT_TEST] INFO cover transfer unit ahead of group, eligible %1 admitted %2", _eligible, _ok];
	[_eligible, "unit ready before group locality"] call BCT_assertTrue;
	[_ok, "no admission before group locality"] call BCT_assertFalse;
}];
[_pendingGroup setGroupOwner 2, "return pending cover to server"] call BCT_assertTrue;
[(group _untouched) setGroupOwner 2, "return transfer control"] call BCT_assertTrue;
[[{ local _untouched && { local _pendingUnit } && { _pendingUnit getVariable ["bcombat_init_done", false] } }, 15, 0.1] call BCT_waitUntil, "pending cover returned"] call BCT_assertTrue;
_pendingUnit removeEventHandler ["Local", _gainProbe];
[_pendingUnit getVariable ["bcombat_move_to_cover_checktime",-1],1234,"round trip kept the prior local stamp only"] call BCT_assertEqual;
[isNil { _pendingUnit getVariable "bcombat_task" }, "no task revived on return"] call BCT_assertTrue;
[toUpper unitPos _pendingUnit, "AUTO", "no pending travel posture after round trip"] call BCT_assertEqual;
[[_pendingUnit, _pendingGroup, _untouched]] call BCT_cleanup;

// Ownership: a cover move and a cover hold handed to HC1 mid-way. The departing machine must drop its owner record
// without commands. HC1 starts with no record, so what it does with the engine's command is recorded, not
// asserted: a STOP that HC1 keeps indefinitely would be a defect for its own commit.
private _coverCleanup = [];
private _pendingCover = [];
{
	_x params ["_phase", "_baseX", "_coverDist"];
	private _cGrp = createGroup [west, true];
	private _cLdr = _cGrp createUnit ["B_Soldier_F", [_baseX, 2300, 0], [], 0, "NONE"];
	private _cSub = _cGrp createUnit ["B_Soldier_F", [_baseX + 4, 2300, 0], [], 0, "NONE"];
	_coverCleanup append [_cLdr, _cSub, _cGrp];
	{ _x allowDamage false; } forEach [_cLdr, _cSub];
	_cLdr disableAI "MOVE";
	_cLdr disableAI "PATH";
	_cGrp setBehaviour "COMBAT";
	_cGrp setCombatMode "BLUE";
	{ [_x, 8] call BCT_waitUnitInit; } forEach [_cLdr, _cSub];
	_cSub doFollow _cLdr;
	[{ [_cSub] call bcombat_fnc_in_formation }, 3, 0.05] call BCT_waitUntil;

	private _coverPos = [_baseX + 4, 2300 + _coverDist, 0];
	private _started = [_cSub, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_coverPos, objNull, 2]]] call bcombat_fnc_task_set;
	[_started, format ["cover %1: task_move_to_cover should dispatch on the server", _phase]] call BCT_assertTrue;
	private _ready = if (_phase == "moving") then {
		[{
			[_cSub] call bcombat_fnc_cover_moving
			&& { [_cSub, "move"] call bcombat_fnc_owner_holds }
			&& { currentCommand _cSub == "MOVE" }
		}, 5, 0.05] call BCT_waitUntil
	} else {
		[{
			!([_cSub] call bcombat_fnc_has_task)
			&& { currentCommand _cSub == "STOP" }
			&& { (([_cSub] call bcombat_fnc_cover_hold) param [3, -1]) > 0 }
		}, 15, 0.05] call BCT_waitUntil
	};
	[_ready, format ["cover %1: the server should reach the phase before transfer (cmd=%2 record=%3)", _phase, currentCommand _cSub, _cSub getVariable ["bcombat_owner", "NIL"]]] call BCT_assertTrue;

	if (_ready) then {
		// A transfer takes several seconds here (6-16 s seen), longer than a 3-6 s hold, so stretch the hold.
		if (_phase == "holding") then {
			[_cSub, time + 60, time + 60] call bcombat_fnc_cover_hold_begin;
		};
		private _cmdBefore = currentCommand _cSub;
		private _tTransfer = time;
		private _phaseAtFlip = false;
		[_cGrp setGroupOwner _hcOwner, format ["cover %1: setGroupOwner to HC1 should return true", _phase]] call BCT_assertTrue;
		private _onHc = [{
			if (local _cSub) then {
				_phaseAtFlip = if (_phase == "moving") then {
					[_cSub] call bcombat_fnc_cover_moving && { currentCommand _cSub == "MOVE" }
				} else {
					!([_cSub] call bcombat_fnc_cover_moving) && { currentCommand _cSub == "STOP" } && { [_cSub, "move"] call bcombat_fnc_owner_holds }
				};
			};
			!local _cSub && { owner _cSub == _hcOwner }
		}, 30, 0.1] call BCT_waitUntil;
		_tTransfer = time - _tTransfer;
		[_onHc, format ["cover %1: the subordinate should transfer to HC1 (waited %2 s)", _phase, _tTransfer toFixed 1]] call BCT_assertTrue;
		[_phaseAtFlip, format ["cover %1: the server should still be in the phase when locality moves (cmd=%2)", _phase, currentCommand _cSub]] call BCT_assertTrue;
		private _dropped = [{
			isNil { _cSub getVariable "bcombat_owner" } && { !([_cSub] call bcombat_fnc_has_task) }
		}, 5, 0.05] call BCT_waitUntil;
		[_dropped, format ["cover %1: the server should drop its owner record and task upon losing locality (record=%2)", _phase, _cSub getVariable ["bcombat_owner", "NIL"]]] call BCT_assertTrue;
		// The hold's STOP had the group watched on the server; a group that comes back must be watched afresh.
		if (_phase == "holding") then {
			[[{ isNil { _cGrp getVariable "bcombat_owner_watch" } }, 5, 0.05] call BCT_waitUntil, "cover holding: the server should stop watching the group it gave away"] call BCT_assertTrue;
		};

		private _reply = "BCT_hcCoverProbe_" + _phase;
		missionNamespace setVariable [_reply, nil];
		_pendingCover pushBack [_reply, _phase, _cmdBefore, _tTransfer, _cGrp, _cSub, diag_tickTime + 22];
		[[_cSub, _coverPos, _reply], {
			params ["_u", "_dest", "_reply"];
			private _deadline = diag_tickTime + 4;
			waitUntil { diag_tickTime >= _deadline || { local _u && { _u getVariable ["bcombat_init_done", false] } } };
			private _cmdOnArrival = currentCommand _u;
			private _stopFor = 0;
			private _t0 = time;
			private _end = time + 12;
			while { time < _end } do {
				if (currentCommand _u == "STOP") then { _stopFor = time - _t0; };
				sleep 0.25;
			};
			missionNamespace setVariable [_reply, [
				local _u,
				isNil { _u getVariable "bcombat_owner" },
				_cmdOnArrival,
				_stopFor,
				currentCommand _u,
				(getPosATL _u) distance2D _dest
			]];
			publicVariableServer _reply;
		}] remoteExec ["spawn", _hcOwner];
	};
} forEach [
	["moving", 2600, 60],
	["holding", 2700, 8]
];

// Leave both groups on HC1 for the full observation. The next transfer can overlap the first probe.
{
	_x params ["_reply", "_phase", "_cmdBefore", "_tTransfer", "_cGrp", "_cSub", "_deadline"];
	private _probed = [{ !isNil { missionNamespace getVariable _reply } }, (_deadline - diag_tickTime) max 0.2, 0.1] call BCT_waitUntil;
	[_probed, format ["cover %1: HC1 should report the transferred soldier", _phase]] call BCT_assertTrue;
	if (_probed) then {
		(missionNamespace getVariable _reply) params ["_hcLocal", "_hcNoRecord", "_hcCmdOnArrival", "_hcStopFor", "_hcCmdEnd", "_hcDistCover"];
		[_hcLocal, format ["cover %1: the subordinate should be local on HC1", _phase]] call BCT_assertTrue;
		[_hcNoRecord, format ["cover %1: HC1 should start without an owner record", _phase]] call BCT_assertTrue;
		diag_log format [
			"[BCOMBAT_TEST] INFO test_hc_locality: cover %1 transferred to HC1 in %7 s: server cmd=%2, HC1 cmd on arrival=%3, last STOP seen %4 s after arrival (window 12 s), cmd at end=%5, %6 m from cover",
			_phase, _cmdBefore, _hcCmdOnArrival, _hcStopFor toFixed 2, _hcCmdEnd, _hcDistCover toFixed 1, _tTransfer toFixed 1
		];
	};
	missionNamespace setVariable [_reply, nil];
	_cGrp setGroupOwner 2;
	[{ local _cSub }, 10, 0.1] call BCT_waitUntil;
} forEach _pendingCover;

// A direct hop handed to HC1 mid-run. Overrides are taken as machine-local (unit.sqf): the server keeps its
// snapshot, HC1 must find the soldier free to move, and the server gives MOVE, PATH and speed back on return. A
// transfer takes 6-16 s and a hop about 3, so the soldier is pinned (attached, he runs on the spot) and the start
// and stall windows stretched.
private _savedHopAllow = bcombat_allow_direct_hop;
private _savedHopStart = bcombat_hop_start_time;
private _savedHopStall = bcombat_hop_stall_time;
bcombat_allow_direct_hop = true;
bcombat_hop_start_time = 90;
bcombat_hop_stall_time = 90;
private _hGrp = createGroup [west, true];
private _hU = _hGrp createUnit ["B_Soldier_F", [2800, 2300, 0], [], 0, "NONE"];
private _hPin = createVehicle ["Land_HelipadEmpty_F", [2800, 2300, 0], [], 0, "CAN_COLLIDE"];
_hU allowDamage false;
_hGrp setBehaviour "AWARE";
_hGrp setCombatMode "BLUE";
[[_hU, 8] call BCT_waitUnitInit, "hop transfer: unit init"] call BCT_assertTrue;
_hU setDir 90;
private _hHop = [_hU, [_hU, (getPosATL _hU) vectorAdd [7, 0, 0]] call bcombat_fnc_hop_probe] call bcombat_fnc_hop_start;
[_hHop get "result", "", "hop transfer: the hop should start on the server"] call BCT_assertEqual;
_hU attachTo [_hPin];
if ((_hHop get "result") == "") then {
	[_hGrp setGroupOwner _hcOwner, "hop transfer: setGroupOwner to HC1 should return true"] call BCT_assertTrue;
	private _hAtFlip = false;
	private _hOnHc = [{
		if (local _hU) then { _hAtFlip = [_hU] call bcombat_fnc_hop_active; };
		!local _hU && { owner _hU == _hcOwner }
	}, 30, 0.1] call BCT_waitUntil;
	[_hOnHc, "hop transfer: the soldier should move to HC1"] call BCT_assertTrue;
	[_hAtFlip, format ["hop transfer: the hop should still run when locality moves (result=%1)", _hHop get "result"]] call BCT_assertTrue;
	private _hEnded = [{ (_hHop get "result") != "" }, 3, 0.05] call BCT_waitUntil;
	[_hEnded && { (_hHop get "result") == "remote" }, format ["hop transfer: the server should end the hop as remote (result=%1)", _hHop get "result"]] call BCT_assertTrue;
	[!isNil { _hU getVariable "bcombat_hop_ai_state" }, "hop transfer: the server must keep its snapshot while HC1 owns the soldier"] call BCT_assertTrue;

	BCT_hcHopProbe = nil;
	[[_hU], {
		params ["_u"];
		private _deadline = diag_tickTime + 4;
		waitUntil { diag_tickTime >= _deadline || { local _u && { _u getVariable ["bcombat_init_done", false] } } };
		BCT_hcHopProbe = [local _u, _u checkAIFeature "MOVE", _u checkAIFeature "PATH", getForcedSpeed _u, isNil { _u getVariable "bcombat_hop" }];
		publicVariableServer "BCT_hcHopProbe";
	}] remoteExec ["spawn", _hcOwner];
	private _hProbed = [{ !isNil "BCT_hcHopProbe" }, 10, 0.1] call BCT_waitUntil;
	[_hProbed, "hop transfer: HC1 should report the soldier"] call BCT_assertTrue;
	if (_hProbed) then {
		BCT_hcHopProbe params ["_hcLocal", "_hcMove", "_hcPath", "_hcSpeed", "_hcNoHop"];
		diag_log format ["[BCOMBAT_TEST] INFO test_hc_locality: hop transfer, HC1 sees local=%1 MOVE=%2 PATH=%3 speed=%4 noHop=%5", _hcLocal, _hcMove, _hcPath, _hcSpeed, _hcNoHop];
		[_hcLocal, "hop transfer: the soldier should be local on HC1"] call BCT_assertTrue;
		[_hcMove && { _hcPath }, "hop transfer: HC1 must find MOVE and PATH on (the server's disableAI stays on the server)"] call BCT_assertTrue;
		[_hcSpeed, -1, "hop transfer: HC1 must find no speed override"] call BCT_assertEqual;
		[_hcNoHop, "hop transfer: HC1 must not find a hop record"] call BCT_assertTrue;
	};
	BCT_hcHopProbe = nil;

	[_hGrp setGroupOwner 2, "hop transfer: setGroupOwner back to the server should return true"] call BCT_assertTrue;
	[[{ local _hU }, 30, 0.1] call BCT_waitUntil, "hop transfer: the soldier should come back to the server"] call BCT_assertTrue;
	private _hRestored = [{
		_hU checkAIFeature "MOVE" && { _hU checkAIFeature "PATH" } && { isNil { _hU getVariable "bcombat_hop_ai_state" } } && { getForcedSpeed _hU == -1 }
	}, 5, 0.05] call BCT_waitUntil;
	[_hRestored, format ["hop transfer: the server should give MOVE, PATH and speed back on return (MOVE=%1 PATH=%2 speed=%3 snapshot=%4)", _hU checkAIFeature "MOVE", _hU checkAIFeature "PATH", getForcedSpeed _hU, _hU getVariable ["bcombat_hop_ai_state", "nil"]]] call BCT_assertTrue;
};
detach _hU;
[[_hU, _hPin, _hGrp]] call BCT_cleanup;
bcombat_allow_direct_hop = _savedHopAllow;
bcombat_hop_start_time = _savedHopStart;
bcombat_hop_stall_time = _savedHopStall;

// A new order ends a cover hold through CommandChanged, a group event that HC1 must add and handle
// for its own groups. HC1 creates a soldier and records a hold as the cover task leaves one on arrival: bCombat's
// STOP, then the claim, the STOP noted under it, and the hold times. HC1 then stops the soldier again, as an HC-side
// mission script would (a doStop issued on the server does nothing to a soldier local to HC1).
// test_ownership covers a real cover move on the server.
BCT_hcOrderProbe = nil;
[[], {
	private _grp = createGroup [west, true];
	private _ldr = _grp createUnit ["B_Soldier_F", [2800, 2300, 0], [], 0, "NONE"];
	private _sub = _grp createUnit ["B_Soldier_F", [2804, 2300, 0], [], 0, "NONE"];
	{ _x allowDamage false; } forEach [_ldr, _sub];
	_ldr disableAI "MOVE";
	_ldr disableAI "PATH";
	_grp setBehaviour "COMBAT";
	_grp setCombatMode "BLUE";
	private _d = diag_tickTime + 8;
	waitUntil { sleep 0.1; diag_tickTime >= _d || { ([_ldr, _sub] findIf { !(_x getVariable ["bcombat_init_done", false]) }) < 0 } };
	doStop _sub;
	_d = diag_tickTime + 3;
	waitUntil { sleep 0.05; diag_tickTime >= _d || { currentCommand _sub == "STOP" } };
	[_sub, _ldr, getPosATL _sub, []] call bcombat_fnc_cover_claim_move;
	[_sub, "move", ["STOP", getPosATL _sub]] call bcombat_fnc_owner_note_issued;
	[_sub, time + 60, time + 60] call bcombat_fnc_cover_hold_begin;
	private _holding = [_sub, "move"] call bcombat_fnc_owner_holds && { currentCommand _sub == "STOP" };
	// Past the frames in which bCombat's own STOP fires CommandChanged.
	sleep 0.5;
	doStop _sub;
	_d = diag_tickTime + 3;
	waitUntil { sleep 0.05; diag_tickTime >= _d || { !([_sub, "move"] call bcombat_fnc_owner_holds) } };
	sleep 0.3;
	BCT_hcOrderProbe = [
		local _sub,
		_holding,
		!isNil { _grp getVariable "bcombat_owner_watch" },
		!([_sub, "move"] call bcombat_fnc_owner_holds),
		([_sub] call bcombat_fnc_owner_log_last) select [2, 4],
		currentCommand _sub
	];
	publicVariableServer "BCT_hcOrderProbe";
	{ deleteVehicle _x; } forEach [_ldr, _sub];
}] remoteExec ["spawn", _hcOwner];

private _hcOrderProbed = [{ !isNil "BCT_hcOrderProbe" }, 20, 0.1] call BCT_waitUntil;
[_hcOrderProbed, "new order: HC1 should report its soldier"] call BCT_assertTrue;
if (_hcOrderProbed) then {
	BCT_hcOrderProbe params ["_hcLocal", "_hcHolding", "_hcWatching", "_hcReleased", "_hcEntry", "_hcCmd"];
	[_hcLocal, "new order: the soldier should be local on HC1"] call BCT_assertTrue;
	[_hcHolding, "new order: the soldier should hold cover on HC1 before the new STOP"] call BCT_assertTrue;
	[_hcWatching, "new order: HC1 should watch the soldier's group for new orders"] call BCT_assertTrue;
	[_hcReleased, format ["new order: HC1 should end the hold at once (entry=%1 cmd=%2)", _hcEntry, _hcCmd]] call BCT_assertTrue;
	[_hcEntry, ["released", "", "none", "new order"], "new order: HC1's log should record the release without a command"] call BCT_assertEqual;
	[_hcCmd, "STOP", "new order: the new STOP should stand on HC1"] call BCT_assertEqual;
};
BCT_hcOrderProbe = nil;

[[_unit, _ctrlUnit, _watchTarget, _lofAlly, _t9SrvRecv, _t9SrvGrp] + _coverCleanup] call BCT_cleanup;

// Hold the animation at load, then transfer a real smoke task. The departing
// machine must retire its callback data and restore only its own state on return.
private _smoker = [west,[1910,3700,0]] call BCT_spawnUnit;
private _dummy = [west,[1910,3820,0]] call BCT_spawnUnit;
_dummy disableAI "ALL";
[[_smoker] call BCT_waitUnitInit,"smoke transfer ready"] call BCT_assertTrue;
_smoker addMagazine "SmokeShell";
private _sg = group _smoker;
call BCT_beginThrowControl;
private _loadedBefore = bcombat_fnc_throw_loaded;
bcombat_fnc_throw_loaded = { false };
[[_smoker,"bcombat_fnc_task_throw",bcombat_task_prio_throw,[_smoker,_dummy,"smoke"] call BCT_throwArgs] call bcombat_fnc_task_set,"transfer task"] call BCT_assertTrue;
[[{ getForcedSpeed _smoker == 0 },3,0.02] call BCT_waitUntil,"smoke windup before handoff"] call BCT_assertTrue;
[_sg setGroupOwner _hcOwner,"transfer windup to HC"] call BCT_assertTrue;
[[{ !local _smoker && { owner _smoker == _hcOwner } },10,0.05] call BCT_waitUntil,"HC gained smoke unit"] call BCT_assertTrue;
bcombat_fnc_throw_loaded = _loadedBefore;
call BCT_endThrowControl;
[isNil { _smoker getVariable "bcombat_task" } && { isNil { _smoker getVariable "bcombat_throw_override" } },"old owner retired smoke"] call BCT_assertTrue;
[_sg setGroupOwner 2,"return smoke unit"] call BCT_assertTrue;
[[{ local _smoker && { _smoker getVariable ["bcombat_init_done",false] } },10,0.05] call BCT_waitUntil,"smoke unit back"] call BCT_assertTrue;
[getForcedSpeed _smoker,-1,"round trip restores speed"] call BCT_assertEqual;
[_smoker checkAIFeature "FSM" && { _smoker checkAIFeature "TARGET" } && { _smoker checkAIFeature "AUTOTARGET" },"round trip restores targeting"] call BCT_assertTrue;
[isNil { _smoker getVariable "bcombat_smoke_grenade_time" },"canceled windup did not fire"] call BCT_assertTrue;
[[_smoker,_dummy]] call BCT_cleanup;

// In flight, the engine can carry a walk across machines. The evidence and
// authority to originate a second walk must not travel with it.
call compile preprocessFileLineNumbers "tests\evidence_helpers.sqf";
private _lost = [[6520,6100,0],105] call BCT_screened;
_lost params ["_pursuer","_subject","_screen"];
_screen setPosATL [6520,6160,0];
_pursuer reveal [_subject,4];
_pursuer doTarget _subject;
[[{ assignedTarget _pursuer == _subject && {_pursuer findNearestEnemy _pursuer == _subject} },4] call BCT_waitUntil,"known remote handoff subject"] call BCT_assertTrue;
_pursuer setVariable ["bcombat_last_sight",[_subject,group _pursuer,time,ATLToASL [6520,6140,1],1,false]];
[_pursuer,_subject] call bcombat_fnc_try_chase_target;
[[{currentCommand _pursuer == "MOVE" && {(_pursuer distance2D [6520,6100,0]) > 0.4}},8] call BCT_waitUntil,"search moving before transfer"] call BCT_assertTrue;
private _pg = group _pursuer;
[_pg setGroupOwner _hcOwner,"send walking observer to HC"] call BCT_assertTrue;
[[{!local _pursuer && {owner _pursuer == _hcOwner}},10] call BCT_waitUntil,"HC received walking observer"] call BCT_assertTrue;
[isNil {_pursuer getVariable "bcombat_last_sight"},"lost owner clears spent observation"] call BCT_assertTrue;
BCT_searchTransfer = nil;
[[_pursuer,_subject],{
	params ["_u","_e"];
	private _until = time+6;
	waitUntil {time >= _until || {local _u && {local group _u} && {_u getVariable ["bcombat_init_done",false]}}};
	private _start = getPosATL _u;
	sleep 3.5;
	[_u,_e] call bcombat_fnc_try_chase_target;
	BCT_searchTransfer = [local _u && {local group _u},(_u getVariable ["bcombat_last_sight",[]]) param [3,[]],
		(_u getVariable ["bcombat_debug_last_move",[]]) param [0,""],currentCommand _u,_u distance2D _start,_u targetKnowledge _e];
	publicVariableServer "BCT_searchTransfer";
}] remoteExec ["spawn",_hcOwner];
private _reply = [{!isNil "BCT_searchTransfer"},12] call BCT_waitUntil;
[_reply,"HC search report received"] call BCT_assertTrue;
if (_reply) then {
	diag_log text format ["contact transfer %1",BCT_searchTransfer];
	[BCT_searchTransfer select [0,3],[true,[],""],"no local evidence or new order on HC"] call BCT_assertEqual;
};
BCT_searchTransfer = nil;
[_pg setGroupOwner 2,"return walking observer"] call BCT_assertTrue;
[[{local _pursuer && {_pursuer getVariable ["bcombat_init_done",false]}},10] call BCT_waitUntil,"walking observer returned"] call BCT_assertTrue;
[(_pursuer getVariable ["bcombat_last_sight",[]]) param [3,[]],[],"returning observer needs new sight"] call BCT_assertEqual;
[_lost] call BCT_cleanup;
call BCT_endEvidence;

// Cover-hold peek and posture-inspection state must drop cleanly on locality transfer and round trip.
private _hpBase = [6750, 6100, 0];
private _hpGrp = createGroup [west, true];
private _hpLdr = _hpGrp createUnit ["B_Soldier_F", _hpBase vectorAdd [-6, -4, 0], [], 0, "NONE"];
private _hpUnit = _hpGrp createUnit ["B_Soldier_F", _hpBase vectorAdd [0, -1.15, 0], [], 0, "NONE"];
private _hpEnemy = [east, _hpBase vectorAdd [0, 75, 0]] call BCT_spawnUnit;
private _hpFence = createVehicle ["Land_BagFence_Long_F", _hpBase, [], 0, "CAN_COLLIDE"];
_hpFence setDir 0;
_hpFence setPosATL _hpBase;
{ _x allowDamage false; _x allowFleeing 0; _x disableAI "AUTOCOMBAT"; } forEach [_hpLdr, _hpUnit];
_hpLdr disableAI "ALL";
_hpUnit disableAI "PATH";
_hpUnit setPosATL (_hpBase vectorAdd [0, -1.15, 0]);
_hpUnit setDir 0;
_hpEnemy allowDamage false;
_hpEnemy disableAI "ALL";
removeAllWeapons _hpEnemy;
_hpGrp setBehaviour "COMBAT";
_hpGrp setCombatMode "BLUE";
{ [_x, 8] call BCT_waitUnitInit; } forEach [_hpLdr, _hpUnit, _hpEnemy];
_hpUnit reveal [_hpEnemy, 4];
[{ ((_hpUnit targetKnowledge _hpEnemy) select 2) >= 0 }, 6, 0.1] call BCT_waitUntil;
_hpUnit setUnitPosWeak "Middle";
_hpUnit setVariable ["bcombat_stance", "Middle"];
[{ stance _hpUnit == "CROUCH" }, 4, 0.05] call BCT_waitUntil;
isNil {
	doStop _hpUnit;
	[_hpUnit, _hpLdr, getPosATL _hpUnit, []] call bcombat_fnc_cover_claim_move;
	[_hpUnit, "move", ["STOP", getPosATL _hpUnit]] call bcombat_fnc_owner_note_issued;
	[_hpUnit, time + 5, time + 60, 5, _hpEnemy] call bcombat_fnc_cover_hold_begin;
	_hpUnit setVariable ["bcombat_mission_unitpos", "MIDDLE"];
	_hpUnit setVariable ["bcombat_hold_decision", [time, "rise", 52, [], createHashMap]];
	if (!isNil "bcombat_fnc_cover_note_inspected") then {
		[_hpUnit, _hpEnemy, getPosASL _hpEnemy, time] call bcombat_fnc_cover_note_inspected;
	};
	_hpGrp setCombatMode "YELLOW";
	[_hpUnit, "bcombat_fnc_task_fire", bcombat_task_prio_initiative, [_hpEnemy, 1]] call bcombat_fnc_task_set;
	_hpUnit setVariable ["bcombat_peek_stance", "Up"];
};
_hpUnit enableAI "PATH";
[{ ([_hpUnit] call bcombat_fnc_has_task) }, 3, 0.02] call BCT_waitUntil;
_hpGrp setCombatMode "BLUE";
[_hpGrp setGroupOwner _hcOwner, "transfer cover-hold peeker to HC"] call BCT_assertTrue;
[[{ !local _hpUnit && { owner _hpUnit == _hcOwner } }, 10, 0.05] call BCT_waitUntil, "HC received cover-hold peeker"] call BCT_assertTrue;
[isNil { _hpUnit getVariable "bcombat_peek_stance" }, "hold transfer clears peek_stance on old owner"] call BCT_assertTrue;
[isNil { _hpUnit getVariable "bcombat_hold_decision" }, "hold transfer clears hold_decision on old owner"] call BCT_assertTrue;
[isNil { _hpUnit getVariable "bcombat_mission_unitpos" }, "hold transfer clears mission_unitpos on old owner"] call BCT_assertTrue;
[isNil { _hpUnit getVariable "bcombat_owner" }, "hold transfer drops owner record including inspected entry"] call BCT_assertTrue;
[_hpGrp setGroupOwner 2, "return cover-hold peeker to server"] call BCT_assertTrue;
[[{ local _hpUnit && { _hpUnit getVariable ["bcombat_init_done", false] } }, 10, 0.05] call BCT_waitUntil, "cover-hold peeker returned"] call BCT_assertTrue;
[getForcedSpeed _hpUnit, -1, "cover-hold peeker round trip restores forceSpeed"] call BCT_assertEqual;
[isNil { _hpUnit getVariable "bcombat_task_ai_state" } && { isNil { _hpUnit getVariable "bcombat_stop_ai_state" } }, "cover-hold peeker round trip leaves no leaked AI state"] call BCT_assertTrue;
[_hpUnit checkAIFeature "AUTOTARGET", "cover-hold peeker round trip restores AUTOTARGET"] call BCT_assertTrue;
[[_hpLdr, _hpUnit, _hpEnemy, _hpFence, _hpGrp]] call BCT_cleanup;
