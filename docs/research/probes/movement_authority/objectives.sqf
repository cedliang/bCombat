// Edit a live objective just before launch, then ask the same group to turn again.
// At the first real native travel call, read what the executor has already stored for release.
if (_mode == "native") exitWith { false };
call compile preprocessFileLineNumbers "common.sqf";
call compile preprocessFileLineNumbers "branch.sqf";
bcombat_allow_direct_hop = true;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
private _lanes = [];
private _names = ["steady","edit","settled","replace","advance","hold","append","refresh","private","team"];
if (MA_reverse) then { reverse _names };
{
    private _act = _x;
    {
        private _i = count _lanes;
        private _base = [1650 + 570 * (_i mod 6),1800 + 640 * floor (_i / 6),0];
        private _team = [_base,[3,5] select MA_reverse] call MA_new;
        private _goal = _base vectorAdd [0,265,0];
        private _west = _base vectorAdd [-205,45,0];
        private _turn = _base vectorAdd [-290,-35,0];
        _lanes pushBack [_i,_team select 0,_team,_act,_x,_goal,_west,_turn];
    } forEach [false,true];
} forEach _names;
call MA_ready;
isNil {
    {
        _x params ["_i","_u","_team","_act","","_goal","_west"];
        (group _u) addWaypoint [_goal,0];
        if (_act in ["advance","replace"]) then { (group _u) addWaypoint [_west,0] };
    } forEach _lanes;
};
sleep 2;
isNil {
    {
        _x params ["_i","_u","_team","_act","","_goal"];
        if (_act == "private") then { _u doMove _goal };
        if (_act == "team") then { _team doMove _goal };
    } forEach _lanes;
};
sleep 2;
MA_edit = {
    params ["_u","_act"];
    (_u getVariable "MA_driver") params ["_i","_team","_goal","_west"];
    isNil {
        private _g = group _u;
        private _w = [_g,currentWaypoint _g];
        [_i,"insert",_u,_team] call MA_sample;
        switch (_act) do {
            case "steady": {};
            case "append": { _g addWaypoint [_west,0] };
            case "refresh": { _w setWaypointPosition [_goal,0] };
            case "hold": { _w setWaypointType "HOLD" };
            case "replace": { deleteWaypoint _w };
            case "advance": { _g setCurrentWaypoint [_g,(_w select 1)+1] };
            default { _w setWaypointPosition [_west,0] };
        };
        [_i,"edited",_u,_team] call MA_sample;
    };
    if (_act == "settled") then { sleep 0.2 };
};
MA_travel = bcombat_fnc_cover_travel;
bcombat_fnc_cover_travel = {
    private _actor = _this select 0;
    private _info = _actor getVariable ["MA_driver",[]];
    if (_info isNotEqualTo [] && { isNil { _actor getVariable "MA_first" } }) then {
        _actor setVariable ["MA_first",true];
        _info params ["_i","_team"];
        private _hold = [_actor] call bcombat_fnc_cover_hold;
        MA_rows pushBack ["issue",_i,time,diag_frameNo,canSuspend,_hold param [2,[]],
            ([_actor,"routeGroup",false] call bcombat_fnc_cover_field) isEqualType grpNull];
        [_i,"travel",_actor,_team] call MA_sample;
    };
    _this call MA_travel
};
call BCT_beginCoverLaunch;
isNil {
    {
        _x params ["_i","_u","_team","_act","_offer","_goal","_west","_turn"];
        _u setVariable ["MA_driver",[_i,_team,_goal,_west]];
        [_i,_u,_team] call MA_listen;
        [_i,"pre",_u,_team] call MA_sample;
        private _ok = false;
        if (_offer) then {
            _ok = [_u,"ordinary",_act,MA_edit] call BCT_submitCoverLaunch;
        } else {
            [_u,_act] spawn MA_edit;
        };
        MA_rows pushBack ["input",_i,_act,_offer,_goal,_west,_turn,_ok];
    } forEach _lanes;
};
private _watch = {
    private _until = time + _this;
    waitUntil {
        sleep 0.16;
        { [_x select 0,"frame",_x select 1,_x select 2] call MA_sample } forEach _lanes;
        time >= _until
    };
};
14 call _watch;
isNil {
    {
        _x params ["_i","_u","_team","_act","","","","_turn"];
        [_i,"later",_u,_team] call MA_sample;
        private _g = group _u;
        private _w = [_g,currentWaypoint _g];
        if (_act == "hold") then { _w setWaypointType "MOVE" };
        _w setWaypointPosition [_turn,0];
    } forEach _lanes;
};
17 call _watch;
call BCT_endCoverLaunch;
bcombat_fnc_cover_travel = MA_travel;
{
    _x params ["_i","_u","_team"];
    [_i,"end",_u,_team] call MA_sample;
    MA_rows pushBack ["result",_i,_u getVariable ["BCT_launchSeen",[]],[_u,"move"] call bcombat_fnc_owner_holds];
    { MA_rows pushBack ["owner",_i,_x] } forEach ([_u] call BCT_ownerEntries);
} forEach _lanes;
call MA_finish
