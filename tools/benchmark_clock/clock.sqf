// Loaded by the generated benchmark mission after CBA readiness. Keep all boot,
// client and harness watchdogs on real time. Only the server changes speed.
params ["_scale", "_client"];
BCClock_ready = false;
BCClock_factor = _scale;
BCClock_client = _client;
BCClock_error = "";
BCClock_peer = -1;
BCClock_origin = [];
BCClock_steps = [];
BCClock_readPeer = {
    BCClock_stamp = nil;
    [{
        BCClock_stamp = [clientOwner, hasInterface, time, count (allUnits select { local _x })];
        publicVariableServer "BCClock_stamp";
    }] remoteExec ["call", BCClock_peer];
    private _until = diag_tickTime + 5;
    waitUntil { !isNil "BCClock_stamp" || { diag_tickTime > _until } };
    private _stamp = missionNamespace getVariable ["BCClock_stamp", []];
    if (count _stamp != 4 || { _stamp select 0 != BCClock_peer } || { _stamp select 1 }
        || { _stamp select 3 != 0 }) exitWith {
        diag_log text format ["[BC_CLOCK] refused invalid idle client stamp %1", _stamp];
        BCClock_error = "idle client stamp";
        -1
    };
    time - (_stamp select 2)
};

if (_client) then {
    private _until = diag_tickTime + 30;
    waitUntil { (!isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 }) || { diag_tickTime > _until } };
};
if (!isNil "HC1" && { !isNull HC1 }) then { BCClock_peer = owner HC1 };
if (!isDedicated || { (BCClock_peer > 2) != _client }) exitWith {
    diag_log text "[BC_CLOCK] refused server or idle client not ready"
};
if (_client) then { call BCClock_readPeer };
if (BCClock_error != "") exitWith {};

if (_scale > 1) then {
    call compile preprocessFileLineNumbers "clock_rewrite.sqf";
    // Recompile the live polling helper only after its boot check has finished.
    private _wait = str BCT_waitUntil;
    if (count (_wait regexFind ["\bdiag_tickTime\b"]) != 2) exitWith {
        ["BCT_waitUntil", "unexpected deadline"] call BCClock_reject
    };
    BCT_waitUntil = call compile (_wait regexReplace ["\bdiag_tickTime\b", "time"]);
};
if (BCClock_error != "") exitWith {};

BCClock_previous = time;
BCClock_handler = addMissionEventHandler ["EachFrame", {
    if (BCClock_factor > 1) then { setAccTime BCClock_factor };
    if (BCClock_origin isNotEqualTo []) then { BCClock_steps pushBack (time - BCClock_previous) };
    BCClock_previous = time;
    if (BCClock_client && { BCClock_error == "" } && {
        isNull HC1 || { owner HC1 != BCClock_peer } || { allUnits findIf { !local _x } >= 0 }
    }) then {
        BCClock_error = "idle client lost or soldier remote";
        diag_log text ("[BC_CLOCK] refused " + BCClock_error);
    };
}];
BCClock_end = {
    if (BCClock_origin isEqualTo []) exitWith {};
    private _trace = [];
    private _values = [];
    isNil {
        BCClock_origin params ["_bench", "_case", "_sim", "_wall", "_frame"];
        _values = [_bench, _case, time - _sim, diag_tickTime - _wall, diag_frameNo - _frame];
        BCClock_origin = [];
        _trace = BCClock_steps;
        BCClock_steps = [];
    };
    _trace sort true;
    private _n = count _trace;
    if (_n == 0 || { _n != _values select 4 }) exitWith {
        diag_log text format ["[BC_CLOCK] invalid frame coverage %1/%2", _n, _values]
    };
    _values append [1000 * (_trace select floor (_n * 0.5)), 1000 * (_trace select floor (_n * 0.95)),
        1000 * (_trace select -1), { _x >= 0.0999 } count _trace];
    if (BCClock_client) then { _values pushBack (call BCClock_readPeer) };
    diag_log text format ["[BC_CLOCK] scenario %1", _values];
};
BCClock_begin = {
    params ["_case"];
    call BCClock_end;
    isNil {
        BCClock_origin = [BCT_currentTest, _case, time, diag_tickTime, diag_frameNo];
    };
};
BCClock_finish = {
    removeMissionEventHandler ["EachFrame", BCClock_handler];
    if (BCClock_factor > 1) then { setAccTime 1 };
    diag_log text format ["[BC_CLOCK] finish %1", [BCClock_factor, BCClock_client]];
};
sleep 0.5;
BCClock_ready = BCClock_error == "";
