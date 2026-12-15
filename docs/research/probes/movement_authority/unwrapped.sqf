// No addon wrapper, no event subscription on a unit or group, no forced pause in a task.
// Time an ordinary script edit relative to a request. Do not read the plan while the task starts.
if (_mode == "native") exitWith { false };
call compile preprocessFileLineNumbers "common.sqf";
private _offer = compile preprocessFileLineNumbers "offer.sqf";
bcombat_allow_direct_hop = true;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
MA_lanes = [];
for "_n" from 0 to 4 do {
    {
        private _i = count MA_lanes;
        private _base = [1500 + 640 * (_i mod 6),1800 + 730 * floor (_i/6),0];
        private _team = [_base,3] call MA_new;
        private _goal = _base vectorAdd [0,300,0];
        private _west = _base vectorAdd [-235,55,0];
        private _turn = _base vectorAdd [-335,25,0];
        MA_lanes pushBack [_i,_team select 0,_team,_x,_goal,_west,_turn];
    } forEach ["control","steady","now","next","async","late"];
};
if (MA_reverse) then { reverse MA_lanes };
call MA_ready;
isNil {
    { group (_x select 1) addWaypoint [_x select 4,0] } forEach MA_lanes;
};
sleep 4;
MA_redirection = {
    params ["_i","_u","_team","_act","_goal","_west"];
    isNil {
        private _g = group _u;
        private _w = [_g,currentWaypoint _g];
        private _issued = [_u] call bcombat_fnc_cover_issued_move;
        private _claimed = [_u,"move"] call bcombat_fnc_owner_holds;
        private _entry = [_u,"cover"] call bcombat_fnc_owner_log_last;
        if (_act != "steady") then { _w setWaypointPosition [_west,0] };
        MA_rows pushBack ["redirect",_i,time,diag_frameNo,_issued,_claimed,_entry,waypointPosition _w];
    };
};
isNil {
    {
        _x params ["_i","_u","_team","_act","_goal","_west","_turn"];
        [_i,"pre",_u,_team] call MA_sample;
        private _ok = _act != "control" && { [_u,19] call _offer };
        MA_rows pushBack ["input",_i,_act,_goal,_west,_turn,_ok,netId _u];
        if (_act == "now") then { _x call MA_redirection };
        if (_act == "async") then { _x spawn MA_redirection };
    } forEach MA_lanes;
    MA_sent = diag_frameNo;
    addMissionEventHandler ["EachFrame",{
        if (diag_frameNo <= MA_sent) exitWith {};
        removeMissionEventHandler ["EachFrame",_thisEventHandler];
        { if ((_x select 3) in ["control","steady","next"]) then { _x call MA_redirection } } forEach MA_lanes;
    }];
};
sleep 1;
isNil {
    { if (_x select 3 == "late") then { _x call MA_redirection } } forEach MA_lanes;
};
sleep 14;
isNil {
    {
        _x params ["_i","_u","_team","_act","","","_turn"];
        [_i,"later",_u,_team] call MA_sample;
        private _g = group _u;
        [_g,currentWaypoint _g] setWaypointPosition [_turn,0];
    } forEach MA_lanes;
};
sleep 18;
{
    _x params ["_i","_u","_team"];
    [_i,"end",_u,_team] call MA_sample;
    MA_rows pushBack ["result",_i,[_u,"move"] call bcombat_fnc_owner_holds];
    { MA_rows pushBack ["owner",_i,_x] } forEach ([_u] call BCT_ownerEntries);
} forEach MA_lanes;
call MA_finish
