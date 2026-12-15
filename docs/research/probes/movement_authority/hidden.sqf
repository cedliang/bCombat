// Does a new order leave an attributable transition while the visible activity continues?
call compile preprocessFileLineNumbers "common.sqf";
call compile preprocessFileLineNumbers "fight.sqf";
private _release = _case == "unwind";
private _actions = if (_release) then {
    ["move","move","move","move","none","none","none","stop","stop"]
} else {
    ["none","sibling","move","radioMove","stop","radioStop","follow","bareMove","bare"]
};
if (_case == "prior") then {
    _actions set [7,"move"];
    _actions set [8,"none"];
};
private _returns = ["leave","follow","self","point","leave","follow","self","leave","follow"];
[_case == "hidden" && { _cycles % 2 == 0 }] call MA_fights;
sleep 4;
[{
    MA_sites findIf { ([_x select 1,_x select 2] call MA_attackers) isEqualTo [] } < 0
},10,0.1] call BCT_waitUntil;
MA_live = [];
isNil {
    {
        _x params ["_i","_team","_enemy"];
        [_team,_enemy] call MA_isolated;
        private _index = (_i + 2 * (_cycles - 1)) mod 9;
        private _action = _actions select _index;
        private _how = ["leave",_returns select _index] select _release;
        private _eligible = [_team,_enemy] call MA_attackers;
        if (_eligible isEqualTo []) then {
            MA_rows pushBack ["miss",_i,_action,_how,_team apply { [currentCommand _x,netId assignedTarget _x,netId getAttackTarget _x] }];
            continue;
        };
        private _u = _eligible select 0;
        private _other = (_team - [_u,leader _u]) select 0;
        private _p = getPosATL _u;
        private _goal = _p vectorAdd [-85,0,0];
        private _prior = _p vectorAdd [85,0,0];
        MA_rows pushBack ["input",_i,_team find _u,_action,_how,_goal,_prior,_team find _other,netId _enemy];
        [_i,_u,_team] call MA_listen;
        [_i,"original",_u,_team] call MA_sample;
        if (_case == "hidden" && { !(_action in ["bare","bareMove"]) }) then { doStop _u };
        [_i,"buried",_u,_team] call MA_sample;
        MA_live pushBack [_i,_u,_team,_enemy,_action,_other,_goal,_prior,_how];
    } forEach MA_sites;
    MA_stride = 0;
    MA_due = time;
    MA_eh = addMissionEventHandler ["EachFrame",{
        if (time < MA_due) exitWith {};
        MA_due = time + MA_stride;
        {
            _x params ["_i","_u","_team","_enemy"];
            [_team,_enemy] call MA_isolated;
            [_i,"frame",_u,_team] call MA_sample;
        } forEach MA_live;
    }];
};
sleep 1;
isNil {
    {
        _x params ["_i","_u","_team","_enemy","_action","_other","_goal"];
        [_i,"pre",_u,_team] call MA_sample;
        switch (_action) do {
            case "sibling": { _other doMove _goal };
            case "move";
            case "bareMove": { _u doMove _goal };
            case "radioMove": { _u commandMove _goal };
            case "stop": { doStop _u };
            case "radioStop": { commandStop _u };
            case "follow": { _u doFollow leader _u };
        };
        [_i,"post",_u,_team] call MA_sample;
    } forEach MA_live;
};
sleep 1.5;
isNil {
    {
        _x params ["_i","_u","_team","_enemy","_action","_other","_goal","_prior","_how"];
        [_i,"beforeReturn",_u,_team] call MA_sample;
        switch (_how) do {
            case "follow": { _u doFollow leader _u };
            case "self": { _u doFollow _u };
            case "point": { _u doMove _prior };
        };
        [_i,"afterReturn",_u,_team] call MA_sample;
    } forEach MA_live;
};
sleep 1.5;
isNil {
    { [_x select 0,"withdraw",_x select 1,_x select 2] call MA_sample } forEach MA_live;
    { deleteVehicle (_x select 2) } forEach MA_sites;
};
sleep 1;
MA_stride = 0.18;
sleep 13;
removeMissionEventHandler ["EachFrame",MA_eh];
{ [_x select 0,"end",_x select 1,_x select 2] call MA_sample } forEach MA_live;
call MA_finish
