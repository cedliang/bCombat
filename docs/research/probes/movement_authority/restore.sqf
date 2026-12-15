// Post-choice challenge. Always compare to an untouched subject with the same history.
// Native arms are mechanism controls, never passed off as cover tasks.
call compile preprocessFileLineNumbers "common.sqf";
if (MA_loaded) then {
    bcombat_allow_direct_hop = false;
    bcombat_allow_halt_cover = false;
    bcombat_allow_initiative = false;
};
private _names = if (MA_loaded) then {
    ["route","personal","team","regroup","solo","isolated","follower","memberPoint","acting","actingPoint",
        "twice","teamTwice","cancelStop","cancelMove","groupOnly","sibling","refresh","early","earlyTeam","lateEdit"]
} else {
    ["route","personal","team","regroup","solo","follower","memberPoint","acting","isolated"]
};
if (MA_reverse) then { reverse _names };
private _lanes = [];
private _sign = [1,-1] select MA_reverse;
{
    private _name = _x;
    private _arms = if (MA_loaded) then { ["control","cover"] } else { ["control","point","self","anchor"] };
    {
        private _id = count _lanes;
        private _arm = _x;
        private _base = [1450 + 630 * (_id mod 8),1800 + 880 * floor (_id / 8),0];
        private _size = if (_name == "solo") then { 1 } else { [3,5] select MA_reverse };
        private _team = [_base,_size] call MA_new;
        private _k = [0,1] select (_name in ["acting","actingPoint","follower","memberPoint"]);
        private _u = _team select _k;
        private _g = group _u;
        private _goal = _base vectorAdd [0,270,0];
        private _turn = _base vectorAdd [-_sign * 215,55,0];
        private _alt = _base vectorAdd [_sign * 180,60,0];
        _lanes pushBack [_id,_u,_team,_name,_arm,_g,_goal,_turn,_alt,[]];
        MA_rows pushBack ["input",_id,_k,_name,_arm,_base,_goal,_turn,_alt,_size];
    } forEach _arms;
} forEach _names;
call MA_ready;
private _all = {
    params ["_phase"];
    { [_x select 0,_phase,_x select 1,_x select 2] call MA_sample } forEach _lanes;
};
isNil {
    {
        _x params ["_id","_u","_team","_name","_arm","_g","_goal"];
        [_id,_u,_team] call MA_listen;
        if (_name == "early") then { _u doMove _goal };
        if (_name == "earlyTeam") then { _team doMove _goal };
    } forEach _lanes;
};
sleep 1;
isNil {
    {
        _x params ["_id","_u","_team","_name","_arm","_g","_goal"];
        if (_name == "groupOnly") then { _g move _goal } else { _x set [9,_g addWaypoint [_goal,0]] };
    } forEach _lanes;
};
sleep 2;
isNil {
    ["route"] call _all;
    {
        _x params ["_id","_u","_team","_name","_arm","_g","_goal"];
        switch (_name) do {
            case "acting";
            case "actingPoint": { doStop leader _g };
            case "personal";
            case "twice";
            case "regroup";
            case "memberPoint": { _u doMove _goal };
            case "team";
            case "teamTwice": { _team doMove _goal };
            case "sibling": { (_team select 1) doMove _goal };
            case "isolated": { { doStop _x } forEach (_team select [1]) };
        };
    } forEach _lanes;
};
sleep 1.2;
isNil {
    {
        _x params ["_id","_u","_team","_name","_arm","_g","_goal"];
        switch (_name) do {
            case "actingPoint";
            case "twice": { _u doMove _goal };
            case "teamTwice": { _team doMove _goal };
            case "regroup": { { _x doFollow _u } forEach (_team select [1]) };
            case "refresh": { (_x select 9) setWaypointPosition [_goal,0] };
        };
    } forEach _lanes;
};
sleep 1.6;
private _start = time;
isNil {
    ["score"] call _all;
    {
        _x params ["_id","_u","_team","_name","_arm"];
        private _spot = (getPosATL _u) vectorAdd [_sign * 9,0,0];
        _spot set [2,0];
        private _ok = true;
        if (_arm == "cover") then {
            _ok = [_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,
                [[_spot,objNull,2],objNull,"request"]] call bcombat_fnc_task_set;
        };
        if !(_arm in ["control","cover"]) then { _u doMove _spot };
        MA_rows pushBack ["offer",_id,time,_spot,_ok];
        _x append [_spot,false];
    } forEach _lanes;
};
private _watch = {
    params ["_seconds"];
    private _until = time + _seconds;
    waitUntil {
        sleep 0.15;
        isNil {
            ["frame"] call _all;
            {
                _x params ["_id","_u","_team","_name","_arm","","","","","","_spot","_held"];
                if (_held || _arm == "control") then { continue };
                if (_arm == "cover") then {
                    if ((([_u] call bcombat_fnc_cover_hold) param [3,-1]) >= 0 && { currentCommand _u == "STOP" }
                        && { !([_u] call bcombat_fnc_cover_moving) }) then {
                        [_u,time+60,time+60] call bcombat_fnc_cover_hold_begin;
                        _x set [11,true];
                        MA_rows pushBack ["hold",_id,time,_u distance2D _spot,
                            ([_u,"routeGroup",false] call bcombat_fnc_cover_field) isEqualType grpNull];
                    };
                } else {
                    if (_u distance2D _spot <= 2 || { time - _start > 6 }) then {
                        doStop _u;
                        _x set [11,true];
                        MA_rows pushBack ["hold",_id,time,_u distance2D _spot,false];
                    };
                };
            } forEach _lanes;
        };
        time >= _until
    };
};
[8] call _watch;
isNil {
    ["held"] call _all;
    {
        _x params ["_id","_u","_team","_name","_arm","_g","_goal","_turn","_alt","_w"];
        if (_name == "cancelMove") then { _u doMove _alt };
        if (_name == "cancelStop") then { doStop _u };
        if (_name == "groupOnly") then { _g move _turn } else {
            if (_name != "lateEdit") then { _w setWaypointPosition [_turn,0] };
        };
    } forEach _lanes;
};
[1] call _watch;
isNil {
    ["beforeReturn"] call _all;
    {
        _x params ["_id","_u","_team","_name","_arm","_g","_goal"];
        switch (_arm) do {
            case "point": { _u doMove _goal };
            case "self": { _u doFollow _u };
            case "anchor": { _u doFollow leader _g };
            case "cover": {
                if (_x select 11) then {
                    [_u,time,time] call bcombat_fnc_cover_hold_begin;
                    [_u] call bcombat_fnc_task_rejoin;
                };
            };
        };
    } forEach _lanes;
    ["afterReturn"] call _all;
};
[3] call _watch;
isNil {
    ["turn"] call _all;
    {
        _x params ["_id","_u","_team","_name","_arm","_g"];
        if (_name in ["acting","actingPoint"]) then { (leader _g) doFollow leader _g };
        if (_name == "lateEdit") then { (_x select 9) setWaypointPosition [_x select 7,0] };
    } forEach _lanes;
};
[13] call _watch;
isNil {
    ["end"] call _all;
    {
        _x params ["_id","_u","_team"];
        private _next = (getPosATL _u) vectorAdd [0,-130,0];
        private _claim = MA_loaded && { [_u,"move"] call bcombat_fnc_owner_holds };
        MA_rows pushBack ["feet",_id,_team apply {getPosATL _x},_claim,_next];
        if (MA_loaded) then {
            { MA_rows pushBack ["owner",_id,_x] } forEach ([_u] call BCT_ownerEntries);
        };
        _u doMove _next;
    } forEach _lanes;
};
sleep 7;
["direct"] call _all;
call MA_finish
