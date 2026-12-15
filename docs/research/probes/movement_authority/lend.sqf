// Can Arma keep the old relationship without a scripted return or STOP?
// Compare travelling alone to a side point and simply waiting, then test a route edit.
if (_mode != "native") exitWith { false };
call compile preprocessFileLineNumbers "common.sqf";
private _cases = ["route","personal","team","regroup","solo","acting","member","memberPoint"];
if (MA_reverse) then { reverse _cases };
private _sign = [1,-1] select MA_reverse;
private _lanes = [];
{
    private _caseName = _x;
    {
        private _method = _x;
        private _i = count _lanes;
        private _base = [1300 + 700 * (_i mod 8),1500 + 950 * floor (_i / 8),0];
        private _n = if (_caseName == "solo") then { 1 } else { [3,5] select MA_reverse };
        private _team = [_base,_n] call MA_new;
        private _k = [0,1] select (_caseName in ["acting","member","memberPoint"]);
        private _u = _team select _k;
        private _goal = _base vectorAdd [0,265,0];
        private _turn = _base vectorAdd [210 * _sign,70,0];
        _lanes pushBack [_i,_u,_team,_caseName,_method,_goal,_turn];
        MA_rows pushBack ["input",_i,_k,_caseName,_method,_base,_goal,_turn,_n];
    } forEach ["control","personal","moveTo","planned","direct"];
} forEach _cases;
call MA_ready;
private _sample = {
    params ["_phase"];
    { [_x select 0,_phase,_x select 1,_x select 2] call MA_sample } forEach _lanes;
};
isNil {
    {
        _x params ["_i","_u","_team","_name","_method","_goal"];
        [_i,_u,_team] call MA_listen;
        _x pushBack ((group _u) addWaypoint [_goal,0]);
    } forEach _lanes;
};
sleep 2;
isNil {
    {
        _x params ["_i","_u","_team","_name","_method","_goal"];
        switch (_name) do {
            case "acting": { doStop leader _u };
            case "team": { _team doMove _goal };
            case "memberPoint";
            case "personal";
            case "regroup": { _u doMove _goal };
        };
    } forEach _lanes;
};
sleep 1;
isNil {
    {
        _x params ["_i","_u","_team","_name"];
        if (_name == "regroup") then { { _x doFollow _u } forEach (_team select [1]) };
    } forEach _lanes;
};
sleep 2;
isNil {
    ["score"] call _sample;
    {
        _x params ["_i","_u","_team","_name","_method","_goal"];
        private _spot = (getPosATL _u) vectorAdd [-10 * _sign,0,0];
        _spot set [2,0];
        MA_rows pushBack ["offer",_i,time,_spot];
        switch (_method) do {
            case "moveTo": { _u moveTo _spot };
            case "planned": { _u setDestination [_spot,"LEADER PLANNED",true] };
            case "direct": { _u setDestination [_spot,"LEADER DIRECT",true] };
            case "personal": { _u doMove _spot };
        };
        [_i,"issue",_u,_team] call MA_sample;
    } forEach _lanes;
};
private _observe = {
    params ["_length"];
    private _end = time + _length;
    waitUntil {
        sleep 0.09;
        isNil { ["frame"] call _sample };
        time >= _end
    };
};
[12] call _observe;
isNil {
    ["edit"] call _sample;
    { (_x select 7) setWaypointPosition [_x select 6,0] } forEach _lanes;
};
[5] call _observe;
isNil {
    ["turn"] call _sample;
    {
        _x params ["_i","_u","_team","_name"];
        if (_name == "acting") then { (leader _u) doFollow leader _u };
    } forEach _lanes;
};
[11] call _observe;
["end"] call _sample;
call MA_finish
