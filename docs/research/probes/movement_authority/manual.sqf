// Run once per peer in an isolated mission with [MA_subject,90] execVM "manual.sqf".
// Passive observer. Ends on timeout, death, a group change, or BCMA_stop = true on this machine.
params [["_subject",objNull,[objNull]],["_seconds",90,[0]]];
if (isNull _subject || { !isNil "BCMA_subject" }) exitWith { diag_log "[BCMA] missing subject or already active" };
BCMA_subject = _subject;
BCMA_stop = false;
BCMA_seq = 0;
BCMA_emit = {
    params ["_kind",["_arg",[]]];
    private _u = BCMA_subject;
    private _g = group _u;
    private _team = units _g;
    private _w = currentWaypoint _g;
    private _n = count waypoints _g;
    private _wp = if (_w >= 0 && _w < _n) then {
        [_w,_n,waypointType [_g,_w],waypointPosition [_g,_w],waypointCompletionRadius [_g,_w]]
    } else { [_w,_n] };
    private _own = "";
    private _record = _u getVariable "bcombat_owner";
    if (!isNil "_record" && { _record isEqualType createHashMap }) then {
        private _claims = _record getOrDefault ["claims",createHashMap];
        _own = (_claims getOrDefault ["move",[]]) param [0,""];
    };
    BCMA_seq = BCMA_seq + 1;
    diag_log text format ["[BCMA] %1",[
        clientOwner,BCMA_seq,serverTime,time,diag_frameNo,_kind,_arg,
        netId _u,local _u,local _g,isPlayer leader _g,isPlayer _u,
        currentCommand _u,expectedDestination _u,unitReady _u,stopped _u,
        _team find _u,_team find (leader _g),_team find (formLeader _u),_team find (formationLeader _u),
        (formationMembers _u) apply { _team find _x },formationTask _u,formationPosition _u,
        netId assignedTarget _u,netId getAttackTarget _u,getPosATL _u,vectorMagnitude velocity _u,
        _wp,_own,getForcedSpeed _u,["PATH","MOVE","COVER","AUTOCOMBAT"] apply { _u checkAIFeature _x },
        _team apply { [netId _x,currentCommand _x] }
    ]];
};
private _g = group _subject;
private _handlers = [];
{
    private _type = _x;
    private _eh = _g addEventHandler [_type,{
        private _v = _this select 1;
        if (_v isEqualType objNull) then { _v = netId _v };
        [_thisEvent,_v] call BCMA_emit;
    }];
    _handlers pushBack [_g,_type,_eh];
} forEach ["CommandChanged","LeaderChanged","FormationChanged","WaypointComplete"];
_handlers pushBack [_subject,"Local",_subject addEventHandler ["Local",{ ["Local",_this select 1] call BCMA_emit }]];
_handlers pushBack [_subject,"PathCalculated",_subject addEventHandler ["PathCalculated",{
    ["PathCalculated",count (_this select 1)] call BCMA_emit
}]];
{
    private _logic = _x;
    {
        private _eh = _logic addEventHandler [_x,{
            private _wp = if (_thisEvent == "CuratorWaypointDeleted") then { _this select 1 } else { _this select [1,2] };
            if ((_wp select 0) == group BCMA_subject) then { [_thisEvent,_wp select 1] call BCMA_emit };
        }];
        _handlers pushBack [_logic,_x,_eh];
    } forEach ["CuratorWaypointPlaced","CuratorWaypointEdited","CuratorWaypointDeleted"];
} forEach allCurators;
["start",[productVersion,isServer,hasInterface,count allCurators,
    getText (configFile >> "CfgPatches" >> "bcombat" >> "versionStr")]] call BCMA_emit;
BCMA_last = [];
BCMA_next = 0;
private _frame = addMissionEventHandler ["EachFrame",{
    private _u = BCMA_subject;
    if (isNull _u) exitWith {};
    private _g = group _u;
    private _now = [local _u,local _g,currentCommand _u,(expectedDestination _u) param [1,""],
        currentWaypoint _g,count waypoints _g,leader _g,formLeader _u,formationLeader _u];
    if (_now isNotEqualTo BCMA_last || { time >= BCMA_next }) then {
        [["beat","edge"] select (_now isNotEqualTo BCMA_last)] call BCMA_emit;
        BCMA_next = time + 0.4;
        BCMA_last = _now;
    };
}];
private _deadline = diag_tickTime + (5 max (_seconds min 180));
waitUntil {
    sleep 0.1;
    BCMA_stop || { diag_tickTime >= _deadline } || { !alive _subject } || { group _subject != _g }
};
removeMissionEventHandler ["EachFrame",_frame];
{
    _x params ["_source","_kind","_eh"];
    if (!isNull _source && { _eh >= 0 }) then { _source removeEventHandler [_kind,_eh] };
} forEach _handlers;
if (!isNull _subject) then { ["end",[alive _subject,group _subject == _g,BCMA_stop]] call BCMA_emit };
BCMA_subject = nil;
BCMA_emit = nil;
BCMA_last = nil;
BCMA_next = nil;
BCMA_stop = nil;
BCMA_seq = nil;
