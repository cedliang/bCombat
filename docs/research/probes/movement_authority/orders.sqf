// One group per trial. No waypoint. Establish a prior state before scoring a replacement.
call compile preprocessFileLineNumbers "common.sqf";
private _trials = [];
{
    private _role = _x;
    {
        _x params ["_prior","_action"];
        private _id = count _trials;
        private _p = [1600 + 280 * (_id mod 8),2600 + 400 * floor (_id/8),0];
        private _team = [_p,3] call MA_new;
        private _u = _team select _role;
        private _point = _p vectorAdd [0,190,0];
        private _other = _p vectorAdd [[140,-140] select MA_reverse,70,0];
        _trials pushBack [_id,_u,_team,_prior,_action,_point,_other];
        MA_rows pushBack ["input",_id,_role,_prior,_action,_point,_other];
    } forEach [
        ["free","move"],["free","radioMove"],["free","stop"],["free","radioStop"],
        ["move","move"],["move","change"],["move","radioMove"],["move","radioChange"],
        ["move","none"],["move","sibling"],["move","stop"],["move","radioStop"],
        ["stop","stop"],["stop","radioStop"],["stop","none"],["stop","sibling"],
        ["move","follow"],["stop","radioFollow"],["move","brake"],["move","lock"],
        ["move","cap"],["move","moveLock"],["move","followSelf"]
    ];
} forEach [0,1];
if (MA_reverse) then { reverse _trials };
call MA_ready;
isNil {
    {
        _x params ["_id","_u","_team","_prior","","_point"];
        if (_prior == "move") then { _u doMove _point };
        if (_prior == "stop") then { doStop _u };
    } forEach _trials;
};
sleep 2;
MA_trials = _trials;
private _start = -1;
isNil {
    _start = time;
    {
        _x params ["_id","_u","_team","_prior","_action","_point","_other"];
        [_id,_u,_team] call MA_listen;
        [_id,"pre",_u,_team] call MA_sample;
        switch (_action) do {
            case "move": { _u doMove _point };
            case "change": { _u doMove _other };
            case "stop": { doStop _u };
            case "follow": { _u doFollow leader _u };
            case "followSelf": { _u doFollow _u };
            case "sibling": { doStop (_team select 2) };
            case "radioMove": { _u commandMove _point };
            case "radioChange": { _u commandMove _other };
            case "radioStop": { commandStop _u };
            case "radioFollow": { _u commandFollow leader _u };
            case "brake": { _u stop true };
            case "lock": { _u disableAI "PATH" };
            case "moveLock": { _u disableAI "MOVE" };
            case "cap": { _u forceSpeed 0 };
        };
        [_id,"post",_u,_team] call MA_sample;
        MA_rows pushBack ["repeat",_id,expectedDestination _u,expectedDestination _u];
    } forEach _trials;
    MA_eh = addMissionEventHandler ["EachFrame",{
        { [_x select 0,"frame",_x select 1,_x select 2] call MA_sample } forEach MA_trials;
    }];
};
waitUntil { time - _start > 3.5 };
removeMissionEventHandler ["EachFrame",MA_eh];
{ [_x select 0,"end",_x select 1,_x select 2] call MA_sample } forEach _trials;
call MA_finish
