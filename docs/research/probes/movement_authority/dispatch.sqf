// The launcher prepends the preamble from recheck.sqf, including the same optional veto.
// Use real admission. No search, artificial hit, enemy, or second offer.
private _lanes = [];
private _cases = ["turn","settled","steady","radius","index","reuse","type","gone"];
if (MA_reverse) then { reverse _cases };
{
    private _act = _x;
    {
        private _i = count _lanes;
        private _base = [1550 + 610 * (_i mod 6),1800 + 730 * floor (_i / 6),0];
        private _team = [_base,3] call MA_new;
        private _point = _base vectorAdd [0,280,0];
        private _west = _base vectorAdd [-235,60,0];
        private _turn = _base vectorAdd [-320,35,0];
        _lanes pushBack [_i,_team select 0,_team,_act,_x,_point,_west,_turn];
    } forEach (if (MA_reverse) then { ["veto","shadow","control"] } else { ["control","shadow","veto"] });
} forEach _cases;
call MA_ready;
isNil {
    {
        _x params ["","_u","","_act","","_point"];
        group _u addWaypoint [_point,0];
        if (_act in ["index","reuse"]) then { group _u addWaypoint [_point,0] };
    } forEach _lanes;
};
sleep 4;
MA_insert = {
    params ["_u","_act"];
    (_u getVariable "MA_driver") params ["_i","_team","_west"];
    isNil {
        private _g = group _u;
        private _w = [_g,currentWaypoint _g];
        [_i,"insert",_u,_team] call MA_sample;
        switch (_act) do {
            case "steady": {};
            case "radius": { _w setWaypointCompletionRadius 22 };
            case "index": { _g setCurrentWaypoint [_g,(_w select 1)+1] };
            case "type": { _w setWaypointType "SAD" };
            case "reuse";
            case "gone": { deleteWaypoint _w };
            default { _w setWaypointPosition [_west,0] };
        };
        [_i,"edited",_u,_team] call MA_sample;
    };
    if (_act == "settled") then { sleep 0.2 };
};
MA_read = {
    params ["_u","_label"];
    (_u getVariable "MA_driver") params ["_i","","","_p"];
    private _search = [];
    if (_label != 0) then {
        {
            private _s = [_u,objNull,_x == "hit",_x,0,bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
            _search pushBack [_s get "search",_s get "canMove",_s get "explicit"];
        } forEach ["request","hit"];
    };
    MA_rows pushBack ["cost",_i,_label,time,_u getVariable ["bcombat_move_to_cover_checktime",-100],
        [group _u,AGLToASL _p] call bcombat_fnc_cover_is_reserved,[_u,"move"] call bcombat_fnc_owner_holds,
        [_u] call bcombat_fnc_has_task,[_u] call bcombat_fnc_hop_active,_u getVariable ["bcombat_stance",""],_search];
};
call BCT_beginCoverLaunch;
private _t = time;
isNil {
    _t = time;
    {
        _x params ["_i","_u","_team","_act","_arm","_point","_west","_turn"];
        private _spot = (getPosATL _u) vectorAdd [19,0,0];
        _spot set [2,0];
        _u setVariable ["MA_driver",[_i,_team,_west,_spot]];
        [_i,"pre",_u,_team] call MA_sample;
        private _s = [_u,objNull,false,"request",0,bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
        private _out = "";
        if (_arm == "control") then {
            [_u,_act] spawn MA_insert;
        } else {
            _u setVariable ["MA_request",[_i,[_u] call MA_basis,_arm == "veto"]];
            _u setVariable ["BCT_launchCase",["ordinary",_act,MA_insert]];
            _out = [_s,[_spot,objNull,2,createHashMap]] call bcombat_fnc_cover_dispatch;
        };
        MA_rows pushBack ["input",_i,_act,_arm,_point,_west,_turn,_spot,_s get "search",_out];
        [_u,0] call MA_read;
    } forEach _lanes;
};
{
    private _label = _x;
    waitUntil { time >= _t + _label };
    isNil { { [_x select 1,_label] call MA_read } forEach _lanes };
} forEach [1,9,10.3,11.3];
waitUntil { time >= _t + 15 };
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
        [_i,"second",_u,_team] call MA_sample;
    } forEach _lanes;
};
sleep 18;
call BCT_endCoverLaunch;
bcombat_fnc_cover_launch = MA_originalLaunch;
bcombat_fnc_order_intact = MA_originalIntact;
{
    _x params ["_i","_u","_team"];
    [_i,"end",_u,_team] call MA_sample;
    MA_rows pushBack ["result",_i,_u getVariable ["BCT_launchSeen",[]],[_u,"move"] call bcombat_fnc_owner_holds,
        [_u] call bcombat_fnc_has_task,[_u] call bcombat_fnc_hop_active,_u getVariable ["bcombat_stance",""]];
    { MA_rows pushBack ["owner",_i,_x] } forEach ([_u] call BCT_ownerEntries);
    _u setVariable ["MA_request",nil];
} forEach _lanes;
call MA_finish
