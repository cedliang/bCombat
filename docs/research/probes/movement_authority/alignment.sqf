// Same owner-side comparison as recheck, with only alignment to a MOVE as extra evidence.
// No call to the scheduled-probe helper. The mission edits on its own clock.
MA_changed = {
    params ["_initial","_live"];
    _initial isNotEqualTo [] && { _live isNotEqualTo [] }
        && { _initial select 0 isEqualTo (_live select 0) }
        && { (_initial select 2) != (_live select 2) }
};

MA_lanes = [];
private _cases = ["early","turn","type","gone","index","radius","private","align","team","sameTeam","late","steady"];
if (MA_reverse) then { reverse _cases };
{
    private _act = _x;
    {
        private _i = count MA_lanes;
        private _base = [1400 + 650 * (_i mod 6),1750 + 700 * floor (_i / 6),0];
        private _team = [_base,4] call MA_new;
        private _point = _base vectorAdd [0,340,0];
        private _east = _base vectorAdd [245,20,0];
        private _turn = _base vectorAdd [325,85,0];
        MA_lanes pushBack [_i,_team select 0,_team,_act,_x,_point,_east,_turn];
    } forEach (if (MA_reverse) then { ["veto","shadow","control"] } else { ["control","shadow","veto"] });
} forEach _cases;
call MA_ready;
isNil {
    {
        _x params ["","_u","","_act","","_point","_east"];
        group _u addWaypoint [[_point,_east] select (_act == "align"),0];
        if (_act == "index") then { group _u addWaypoint [_point,0] };
    } forEach MA_lanes;
};
sleep 2;
isNil {
    {
        _x params ["","_u","_team","_act","","_point"];
        if (_act == "private") then { _u doMove _point };
        if (_act in ["team","align"]) then { _team doMove _point };
    } forEach MA_lanes;
};
sleep 3;
MA_edit = {
    params ["_i","_u","_team","_act","","_point","_east"];
    private _g = group _u;
    private _w = [_g,currentWaypoint _g];
    private _claimed = [_u,"move"] call bcombat_fnc_owner_holds;
    private _last = [_u,"cover"] call bcombat_fnc_owner_log_last;
    switch (_act) do {
        case "steady": {};
        case "radius": { _w setWaypointCompletionRadius 17 };
        case "index": { _g setCurrentWaypoint [_g,(_w select 1)+1] };
        case "type": { _w setWaypointType "SAD" };
        case "gone": { deleteWaypoint _w };
        case "align": { _w setWaypointPosition [_point,0] };
        case "sameTeam": { _team doMove _point };
        default { _w setWaypointPosition [_east,0] };
    };
    MA_rows pushBack ["edit",_i,time,diag_frameNo,_claimed,_last,[_g] call MA_wp];
};
isNil {
    {
        _x params ["_i","_u","_team","_act","_arm","_point","_east","_turn"];
        [_i,"pre",_u,_team] call MA_sample;
        if (_act == "early") then { _x call MA_edit };
        private _spot = (getPosATL _u) vectorAdd [-19,0,0];
        _spot set [2,0];
        private _s = [_u,objNull,false,"request",0,bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
        private _basis = [_u] call MA_basis;
        private _out = "";
        if (_arm != "control") then {
            _u setVariable ["MA_request",[_i,_basis,_arm == "veto"]];
            _out = [_s,[_spot,objNull,2,createHashMap]] call bcombat_fnc_cover_dispatch;
        };
        MA_rows pushBack ["input",_i,_act,_arm,_point,_east,_turn,_spot,_s get "search",_out,_basis];
    } forEach MA_lanes;
    MA_sent = diag_frameNo;
    addMissionEventHandler ["EachFrame",{
        if (diag_frameNo <= MA_sent) exitWith {};
        removeMissionEventHandler ["EachFrame",_thisEventHandler];
        { if !(_x select 3 in ["early","late"]) then { _x call MA_edit } } forEach MA_lanes;
    }];
};
sleep 1;
isNil {
    { if (_x select 3 == "late") then { _x call MA_edit } } forEach MA_lanes;
};
sleep 14;
isNil {
    {
        _x params ["_i","_u","_team","_act","","","","_turn"];
        [_i,"later",_u,_team] call MA_sample;
        private _g = group _u;
        if (_act == "gone") then {
            private _w = _g addWaypoint [_turn,0];
            _g setCurrentWaypoint _w;
        } else {
            private _w = [_g,currentWaypoint _g];
            if (_act == "type") then { _w setWaypointType "MOVE" };
            _w setWaypointPosition [_turn,0];
        };
    } forEach MA_lanes;
};
sleep 18;
bcombat_fnc_cover_launch = MA_originalLaunch;
bcombat_fnc_order_intact = MA_originalIntact;
{
    _x params ["_i","_u","_team"];
    [_i,"end",_u,_team] call MA_sample;
    MA_rows pushBack ["result",_i,[_u,"move"] call bcombat_fnc_owner_holds,
        [_u] call bcombat_fnc_has_task,[_u] call bcombat_fnc_hop_active,_u getVariable ["bcombat_stance",""]];
    { MA_rows pushBack ["owner",_i,_x] } forEach ([_u] call BCT_ownerEntries);
    _u setVariable ["MA_request",nil];
} forEach MA_lanes;
call MA_finish
