diag_log "[BCOMBAT_TEST] SUITE_START";
private _run = {
    call compile preprocessFileLineNumbers "options.sqf";
    call compile preprocessFileLineNumbers "tests\helpers.sqf";
    call compile preprocessFileLineNumbers "clock.sqf";
    waitUntil { time > 1 && { !BF_mod || { missionNamespace getVariable ["bcombat_init_done",false] && { missionNamespace getVariable ["cba_settings_ready",false] } } } };
    sleep 1;
    private _loaded = isClass (configFile >> "CfgPatches" >> "bcombat");
    ["boot",productVersion,isServer,hasInterface,BF_fps,_loaded,diag_fps] call BF_log;
    if (_loaded != BF_mod || { isServer == BF_hc } || { hasInterface }) then {
        ["arm or locality mismatch"] call BCT_fail;
    } else {
        private _start = [diag_frameNo,diag_tickTime,time];
        call compile preprocessFileLineNumbers "probe.sqf";
        ["elapsed",diag_frameNo - (_start select 0),diag_tickTime - (_start select 1),time - (_start select 2)] call BF_log;
    };
    BF_result = BCT_currentFailures;
    if (!isServer) then { publicVariableServer "BF_result" };
};
call compile preprocessFileLineNumbers "options.sqf";
if (BF_hc) then {
    waitUntil { !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } };
    BF_serverStart = [diag_frameNo,diag_tickTime];
    [[],_run] remoteExec ["spawn",owner HC1];
} else {
    call _run;
};
waitUntil { !isNil "BF_result" };
if (BF_hc) then { diag_log text format ["BODY_FLOOR %1",["server",diag_frameNo - (BF_serverStart select 0),diag_tickTime - (BF_serverStart select 1)]] };
if (BF_result isEqualTo []) then {
    diag_log "[BCOMBAT_TEST] PASS test_body_floor";
    diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=1 failed=0 skipped=0";
} else {
    diag_log text format ["[BCOMBAT_TEST] FAIL test_body_floor: %1",BF_result];
    diag_log "[BCOMBAT_TEST] SUITE_DONE total=1 passed=0 failed=1 skipped=0";
};
