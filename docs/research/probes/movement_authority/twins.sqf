// Hold the goal fixed across origins. The driver withholds the subsequent turn until after prediction.
call compile preprocessFileLineNumbers "common.sqf";
private _names = [
    "route","point","reform","pointReform","pointInstant","all","arrayOne","quietLeader",
    "solo","soloPoint","members","acting","actingPoint","teamReform","radioPoint","radioAll",
    "reset","recreate","editSame","replace","advance","complete","switch","groupMove","groupOverride",
    "formation","alignMember","split","pointSplit","stopTail","joinSelf","return","erase"
];
if (MA_reverse) then { reverse _names };
private _size = [4,6] select MA_reverse;
private _east = [1,-1] select MA_reverse;
MA_lanes = [];
{
    private _name = _x;
    private _base = [1700 + 570 * (_forEachIndex mod 8),2100 + 750 * floor (_forEachIndex/8),0];
    private _team = [_base,[_size,1] select (_name in ["solo","soloPoint"])] call MA_new;
    private _k = [0,1] select (_name in ["acting","actingPoint","alignMember","members"]);
    private _u = _team select _k;
    private _g = group _u;
    private _goal = _base vectorAdd [0,[260,14] select (_name == "complete"),0];
    private _turn = _base vectorAdd [_east * 210,35,0];
    MA_lanes pushBack [_name,_u,_team,_g,_goal,_turn,[]];
    MA_rows pushBack ["input",_name,_k,_base,_goal,_turn,count _team];
} forEach _names;
call MA_ready;
MA_all = {
    params ["_phase"];
    {
        _x params ["_id","_u","_team"];
        [_id,_phase,_u,_team] call MA_sample;
    } forEach MA_lanes;
};
isNil {
    {
        _x params ["_id","_u","_team","_g","_goal","_turn"];
        [_id,_u,_team] call MA_listen;
        [_id,"before",_u,_team] call MA_sample;
        if (_id == "groupMove") then {
            _g move _goal;
        } else {
            private _w = _g addWaypoint [_goal,0];
            _w setWaypointType "MOVE";
            _x set [6,_w];
            if (_id in ["advance","complete","replace"]) then { _g addWaypoint [_turn,0] };
        };
        [_id,"open",_u,_team] call MA_sample;
    } forEach MA_lanes;
    MA_due = time;
    MA_dense = time + 0.4;
    MA_eh = addMissionEventHandler ["EachFrame",{
        if (time >= MA_due || { time <= MA_dense }) then {
            ["frame"] call MA_all;
            MA_due = time + 0.25;
        };
    }];
};
sleep 2;
isNil {
    ["planned"] call MA_all;
    {
        _x params ["_id","_u","_team","_g"];
        if (_id in ["acting","actingPoint"]) then { doStop leader _g };
        if (_id == "switch") then { _g selectLeader (_team select 1) };
    } forEach MA_lanes;
    ["role"] call MA_all;
    MA_dense = time + 0.3;
};
sleep 2;
isNil {
    ["pre"] call MA_all;
    {
        _x params ["_id","_u","_team","_g","_goal","_turn","_w"];
        switch (_id) do {
            case "point";
            case "soloPoint";
            case "pointSplit";
            case "pointReform";
            case "actingPoint";
            case "alignMember";
            case "return": { _u doMove _goal };
            case "pointInstant": { _u doMove _goal; (_team select [1]) doFollow _u };
            case "arrayOne": { [_u] doMove _goal };
            case "all";
            case "teamReform": { _team doMove _goal };
            case "radioPoint": { _u commandMove _goal };
            case "radioAll": { _team commandMove _goal };
            case "groupOverride": { _g move _goal };
            case "quietLeader": { (_team select 1) doMove _goal };
            case "stopTail": { { doStop _x } forEach (_team select [1]) };
            case "formation": { _g setFormation "LINE" };
            case "editSame": { _w setWaypointPosition [_goal,0] };
            case "reset": { _g setCurrentWaypoint _w };
            case "recreate": {
                deleteWaypoint _w;
                private _new = _g addWaypoint [_goal,0];
                _g setCurrentWaypoint _new;
                _x set [6,_new];
            };
            case "joinSelf": { _u doFollow _u };
        };
        [_id,"post",_u,_team] call MA_sample;
    } forEach MA_lanes;
    MA_dense = time + 0.5;
};
sleep 2;
isNil {
    ["second"] call MA_all;
    {
        _x params ["_id","_u","_team","_g","_goal"];
        if (_id in ["pointReform","reform","teamReform"]) then {
            { _x doFollow _u } forEach (_team select [1]);
        };
        if (_id in ["split","pointSplit"]) then { { _x doMove _goal } forEach (_team select [1]) };
        if (_id == "return") then { _u doFollow _u };
    } forEach MA_lanes;
    ["later"] call MA_all;
    MA_dense = time + 0.4;
};
sleep ([4,7] select MA_reverse);
isNil {
    ["score"] call MA_all;
    {
        _x params ["_id","_u","_team","_g","_goal","_turn","_w"];
        MA_rows pushBack ["rosterState",_id,_team apply {
            [currentCommand _x,(expectedDestination _x) select 1,unitReady _x,formationTask _x,
                _team find (formationLeader _x),_team find (formLeader _x),isFormationLeader _x]
        }];
        switch (_id) do {
            case "groupMove": { _g move _turn };
            case "advance": { _g setCurrentWaypoint [_g,(_w select 1)+1] };
            case "complete": {};
            case "replace";
            case "erase": { deleteWaypoint _w };
            default { _w setWaypointPosition [_turn,0] };
        };
        [_id,"edit",_u,_team] call MA_sample;
    } forEach MA_lanes;
    MA_dense = time + 0.5;
};
sleep 4;
isNil {
    ["turn"] call MA_all;
    {
        _x params ["_id","_u","_team","_g"];
        if (_id in ["acting","actingPoint"]) then { (leader _g) doFollow leader _g };
    } forEach MA_lanes;
};
sleep 12;
removeMissionEventHandler ["EachFrame",MA_eh];
["end"] call MA_all;
{
    _x params ["_id","_u","_team"];
    MA_rows pushBack ["feet",_id,_team apply { getPosATL _x }];
} forEach MA_lanes;
call MA_finish
