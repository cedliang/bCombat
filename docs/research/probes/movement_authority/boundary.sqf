// Same real scheduled probe and submission helper as the pinned branch benchmark.
// Change only the intervening mission command and optional time to make it visible.
if (_mode == "native") exitWith { false };
call compile preprocessFileLineNumbers "common.sqf";
call compile preprocessFileLineNumbers "branch.sqf";
private _lanes = [];
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
bcombat_allow_direct_hop = true;
{
    private _route = _x;
    {
        private _id = count _lanes;
        private _op = _x;
        private _base = [1800 + 330 * (_id mod 8),2300 + 470 * floor (_id/8),0];
        private _team = [_base,3] call MA_new;
        private _role = [1,0] select (_op in ["same","array","route","edit","point","sameWait"]);
        private _u = _team select _role;
        _u setDir 90;
        private _goal = _base vectorAdd [0,220,0];
        _lanes pushBack [_id,_u,_team,_role,_route,_op,_goal];
    } forEach [
        "clear","move","stop","radioMove","radioStop","radioMoveWait","radioStopWait","sibling",
        "fromPoint","follow","followWait","same","sameWait","array","route","edit","point"
    ];
} forEach ["ordinary","whole"];
if (MA_reverse) then { reverse _lanes };
call MA_ready;
isNil {
    {
        _x params ["_id","_u","_team","_role","_route","_op","_goal"];
        if (_role == 0) then { (group _u) addWaypoint [_goal,0] };
        if (_op in ["follow","followWait","fromPoint","point"]) then { _u doMove _goal };
    } forEach _lanes;
};
sleep 3;
MA_insert = {
    params ["_u","_op"];
    (_u getVariable "MA_driver") params ["_id","_team","_goal","_west"];
    isNil {
        [_id,"insert",_u,_team] call MA_sample;
        switch (_op) do {
            case "move": { _u doMove _west };
            case "stop": { doStop _u };
            case "radioMove";
            case "radioMoveWait": { _u commandMove _west };
            case "radioStop";
            case "radioStopWait": { commandStop _u };
            case "sibling": { (_team select 2) doMove _west };
            case "follow";
            case "followWait": { _u doFollow leader _u };
            case "same";
            case "sameWait": { _u doMove _goal };
            case "array": { _team doMove _goal };
            case "edit": { [group _u,currentWaypoint group _u] setWaypointPosition [_west,0] };
        };
        [_id,"immediate",_u,_team] call MA_sample;
    };
    if (_op in ["radioMoveWait","radioStopWait","followWait","sameWait","array","edit"]) then { sleep 0.2 };
    [_id,"resume",_u,_team] call MA_sample;
};
call BCT_beginCoverLaunch;
{
    _x params ["_id","_u","_team","_role","_route","_op","_goal"];
    private _p = getPosATL _u;
    private _west = _p vectorAdd [-60,0,0];
    _u setVariable ["MA_driver",[_id,_team,_goal,_west]];
    [_id,_u,_team] call MA_listen;
    [_id,"pre",_u,_team] call MA_sample;
    private _ok = [_u,_route,_op,MA_insert] call BCT_submitCoverLaunch;
    MA_rows pushBack ["input",_id,_role,_route,_op,_p,_goal,_west,_ok];
} forEach _lanes;
private _until = time + 9;
waitUntil {
    sleep 0.06;
    {
        _x params ["_id","_u","_team"];
        [_id,"frame",_u,_team] call MA_sample;
    } forEach _lanes;
    time >= _until
};
call BCT_endCoverLaunch;
{
    _x params ["_id","_u","_team"];
    [_id,"end",_u,_team] call MA_sample;
    MA_rows pushBack ["result",_id,_u getVariable ["BCT_launchSeen",[]],[_u,"move"] call bcombat_fnc_owner_holds,
        [_u] call bcombat_fnc_has_task,_u getVariable ["bcombat_stance",""]];
    { MA_rows pushBack ["owner",_id,_x] } forEach ([_u] call BCT_ownerEntries);
    [_u] call bcombat_fnc_task_clear;
} forEach _lanes;
call MA_finish
