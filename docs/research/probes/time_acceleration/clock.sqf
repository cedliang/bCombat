// Loaded only in the disposable mission, after CBA readiness, before any selected cases.
params ["_speed", "_hc"];
BCR_clockReady = false;
BCR_peer = -1;
BCR_readPeer = {
    if (BCR_peer < 0) exitWith { [] };
    BCR_stamp = nil;
    [{
        BCR_stamp = [clientOwner,hasInterface,time,serverTime,diag_frameNo,count (allUnits select {local _x})];
        publicVariableServer "BCR_stamp";
    }] remoteExec ["call",BCR_peer];
    private _until = diag_tickTime + 5;
    waitUntil { !isNil "BCR_stamp" || {diag_tickTime > _until} };
    missionNamespace getVariable ["BCR_stamp",[]]
};
if (_hc) then {
    private _until = diag_tickTime + 20;
    waitUntil { (!isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 }) || { diag_tickTime > _until } };
    if (!isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 }) then { BCR_peer = owner HC1 };
};
private _stamp = call BCR_readPeer;
diag_log format ["[PACE] boot %1",[productVersion,isDedicated,clientOwner,_speed,_hc,_stamp,time,serverTime]];
BCR_clockReady = isDedicated && { if (_hc) then {
    count _stamp == 6 && { _stamp select 0 == BCR_peer } && { !(_stamp select 1) }
} else { isNil "HC1" || { isNull HC1 } || { owner HC1 <= 2 } } };
BCR_factor = _speed;
BCR_steps = [];
BCR_previous = time;
BCR_delta = 0;
BCR_eh = addMissionEventHandler ["EachFrame", {
    if (BCR_factor > 1) then { setAccTime BCR_factor };
    BCR_steps pushBack (time - BCR_previous);
    BCR_previous = time;
    BCR_delta = BCR_delta + diag_deltaTime;
}];
BCR_begin = {
    BCR_steps = [];
    BCR_delta = 0;
    BCR_origin = [time, diag_tickTime, serverTime, dayTime, diag_frameNo, missionNamespace getVariable ["CBA_missionTime",-1]];
};
BCR_end = {
    BCR_origin params ["_sim","_real","_net","_day","_frames","_cba"];
    private _trace = BCR_steps;
    BCR_steps = [];
    private _values = [BCT_currentTest,time - _sim,diag_tickTime - _real,serverTime - _net,
        (dayTime - _day)*3600,diag_frameNo - _frames,(missionNamespace getVariable ["CBA_missionTime",-1]) - _cba,
        BCR_delta,count _trace];
    if (count _trace > 0) then {
        _trace sort true;
        _values append [1000*(_trace select (floor (count _trace*0.5))),1000*(_trace select (floor (count _trace*0.95))),
            1000*(_trace select -1),{ _x >= 0.0999 } count _trace];
    };
    diag_log format ["[PACE] case %1",_values];
};
BCR_finish = {
    removeMissionEventHandler ["EachFrame",BCR_eh];
    if (BCR_factor > 1) then { setAccTime 1 };
    private _stamp = call BCR_readPeer;
    diag_log format ["[PACE] end %1",[time,serverTime,_stamp]];
};
sleep 0.5;
