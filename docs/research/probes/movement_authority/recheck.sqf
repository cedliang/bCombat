// A disposable first-issue experiment on the launch candidate. No new movement command.
// The judge sees only owner reads. Treatment assignment only chooses whether its answer matters.
if (isNil "bcombat_fnc_cover_launch") exitWith { false };
call compile preprocessFileLineNumbers "common.sqf";
call compile preprocessFileLineNumbers "branch.sqf";
bcombat_allow_direct_hop = true;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;

MA_basis = {
    params ["_u"];
    private _g = group _u;
    if (!local _u || { !local _g } || { currentCommand _u != "MOVE" }
        || { _u != formLeader _u } || { _u != formationLeader _u }
        || { [_u] call bcombat_fnc_is_player_led } || { [_u] call bcombat_fnc_cover_owns_stop }) exitWith { [] };
    (expectedDestination _u) params ["_p","_mode"];
    if (_mode != "LEADER PLANNED" || { count _p < 2 }) exitWith { [] };
    private _i = currentWaypoint _g;
    private _active = [];
    private _aligned = false;
    if (_i >= 0 && { _i < count waypoints _g }) then {
        private _w = [_g,_i];
        _active = [_i,waypointType _w,(waypointPosition _w) select [0,2],waypointCompletionRadius _w];
        _aligned = _active select 1 == "MOVE" && { _p distance2D (_active select 2) < 0.1 };
    };
    [_p select [0,2],_active,_aligned,[_u,_p,_mode] call bcombat_fnc_leads_waypoint_move]
};
MA_changed = {
    params ["_initial","_live"];
    _initial isNotEqualTo [] && { _live isNotEqualTo [] }
        && { _initial select 0 isEqualTo (_live select 0) }
        && { _initial select 1 isNotEqualTo (_live select 1) }
        && { (_initial select 2) || { _live select 2 } }
};

MA_originalLaunch = bcombat_fnc_cover_launch;
MA_originalIntact = bcombat_fnc_order_intact;
bcombat_fnc_cover_launch = {
    // Only the final launch call supplies a claim argument. Keep the startup and all other checks intact.
    private _MA_finalLaunch = count _this >= 4;
    _this call MA_originalLaunch
};
bcombat_fnc_order_intact = {
    private _passed = _this call MA_originalIntact;
    if (isNil "_MA_finalLaunch" || { !_MA_finalLaunch }) exitWith { _passed };
    private _actor = _this select 0;
    private _context = _actor getVariable ["MA_request",[]];
    if (_context isEqualTo []) exitWith { _passed };
    _context params ["_k","_initial","_enabled"];
    private _live = [_actor] call MA_basis;
    private _flag = [_initial,_live] call MA_changed;
    MA_rows pushBack ["judge",_k,time,diag_frameNo,canSuspend,_passed,_initial,_live,_flag,_enabled];
    _passed && { !(_enabled && _flag) }
};

private _lanes = [];
private _tests = ["turn","advance","solo","isolated","acting","team","align","private",
    "sibling","append","refresh","steady","sameTeam","settled"];
if (MA_reverse) then { reverse _tests };
private _path = ["ordinary","whole"] select ((_cycles mod 4) in [2,3]);
{
    private _act = _x;
    {
        private _i = count _lanes;
        private _base = [1300 + 610 * (_i mod 7),1800 + 730 * floor (_i/7),0];
        private _team = [_base,[3,1] select (_act == "solo")] call MA_new;
        private _u = _team select ([0,1] select (_act == "acting"));
        private _point = _base vectorAdd [0,320,0];
        private _west = _base vectorAdd [-230,75,0];
        private _turn = _base vectorAdd [-310,75,0];
        _lanes pushBack [_i,_u,_team,_act,_x,_point,_west,_turn];
    } forEach (if (MA_reverse) then { ["veto","shadow","control"] } else { ["control","shadow","veto"] });
} forEach _tests;
call MA_ready;
isNil {
    {
        _x params ["_i","_u","_team","_act","","_point","_west"];
        (group _u) addWaypoint [[_point,_west] select (_act == "align"),0];
        if (_act == "advance") then { (group _u) addWaypoint [_west,0] };
    } forEach _lanes;
};
sleep 2;
isNil {
    {
        _x params ["_i","_u","_team","_act","","_point"];
        switch (_act) do {
            case "private": { _u doMove _point };
            case "team";
            case "align": { _team doMove _point };
            case "isolated": { { doStop _x } forEach (_team select [1]) };
            case "acting": { doStop leader _u };
        };
    } forEach _lanes;
};
sleep 3;
MA_insert = {
    params ["_u","_act"];
    (_u getVariable "MA_driver") params ["_i","_team","_point","_west"];
    isNil {
        private _g = group _u;
        private _w = [_g,currentWaypoint _g];
        [_i,"insert",_u,_team] call MA_sample;
        switch (_act) do {
            case "steady": {};
            case "append": { _g addWaypoint [_west,0] };
            case "refresh";
            case "align": { _w setWaypointPosition [_point,0] };
            case "advance": { _g setCurrentWaypoint [_g,(_w select 1)+1] };
            case "sibling": { { doStop _x } forEach (_team select [1]) };
            case "sameTeam": { _team doMove _point };
            default { _w setWaypointPosition [_west,0] };
        };
        [_i,"edited",_u,_team] call MA_sample;
    };
    if (_act in ["settled","sameTeam","sibling"]) then { sleep 0.2 };
};
call BCT_beginCoverLaunch;
isNil {
    {
        _x params ["_i","_u","_team","_act","_arm","_point","_west","_turn"];
        _u setVariable ["MA_driver",[_i,_team,_point,_west]];
        [_i,_u,_team] call MA_listen;
        [_i,"pre",_u,_team] call MA_sample;
        private _ok = false;
        if (_arm == "control") then {
            [_u,_act] spawn MA_insert;
        } else {
            _u setVariable ["MA_request",[_i,[_u] call MA_basis,_arm == "veto"]];
            _ok = [_u,_path,_act,MA_insert] call BCT_submitCoverLaunch;
        };
        MA_rows pushBack ["input",_i,_act,_arm,_team find _u,_path,_point,_west,_turn,_ok];
    } forEach _lanes;
};
private _watch = {
    private _until = time + _this;
    waitUntil {
        sleep 0.2;
        { [_x select 0,"frame",_x select 1,_x select 2] call MA_sample } forEach _lanes;
        time >= _until
    };
};
15 call _watch;
isNil {
    {
        _x params ["_i","_u","_team","_act","","","","_turn"];
        [_i,"later",_u,_team] call MA_sample;
        private _g = group _u;
        [_g,currentWaypoint _g] setWaypointPosition [_turn,0];
    } forEach _lanes;
};
18 call _watch;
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
