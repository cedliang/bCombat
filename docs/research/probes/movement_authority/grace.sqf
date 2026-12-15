// Give an outside order at a measured offset from the real cover Stop.
// Offset zero uses a deliberately nested injection after the "holding" log.
// Later offsets use EachFrame. Observers measure the actual frame, not the requested one.
if (_mode == "native") exitWith { false };
call compile preprocessFileLineNumbers "common.sqf";
bcombat_allow_direct_hop = false;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
MA_lanes = [];
{
    private _act = _x;
    for "_lag" from 0 to 5 do {
        private _i = count MA_lanes;
        private _base = [1650 + 440 * (_i mod 6),1800 + 640 * floor (_i / 6),0];
        private _team = [_base,3] call MA_new;
        private _u = _team select 1;
        private _west = _base vectorAdd [-100,0,0];
        private _a = _act;
        if (_act == "control" && { _lag mod 2 == 1 }) then { _a = "sibling" };
        private _lane = [_i,_u,_team,_a,_lag,_west,-1,false];
        MA_lanes pushBack _lane;
        _u setVariable ["MA_trial",_i];
    };
} forEach ["direct","radio","move","control"];
call MA_ready;
MA_repeat = {
    params ["_i","_u","_team","_act","_lag","_west","_issued","_done"];
    if (_done || { _issued < 0 } || { diag_frameNo - _issued < _lag }) exitWith {};
    _this set [7,true];
    private _held = [_u] call bcombat_fnc_cover_owns_stop;
    [_i,"before",_u,_team] call MA_sample;
    switch (_act) do {
        case "direct": { doStop _u };
        case "radio": { commandStop _u };
        case "move": { _u doMove _west };
        case "sibling": { doStop (_team select 2) };
    };
    [_i,"after",_u,_team] call MA_sample;
    MA_rows pushBack ["repeat",_i,_issued,diag_frameNo,_held,[_u] call bcombat_fnc_cover_owns_stop];
};
MA_log = bcombat_fnc_owner_log;
bcombat_fnc_owner_log = {
    _this call MA_log;
    if (_this select 1 == "cover" && { _this select 2 == "holding" }) then {
        isNil {
            private _u = _this select 0;
            private _n = _u getVariable ["MA_trial",-1];
            if (_n < 0) exitWith {};
            private _lane = MA_lanes select _n;
            private _move = ((_u getVariable "bcombat_owner") get "claims") get "move";
            _lane set [6,_move select 3];
            MA_rows pushBack ["hold",_n,time,diag_frameNo,_move select 3,bcombat_owner_own_frames];
            if (_lane select 4 == 0) then { _lane call MA_repeat };
        };
    };
};
MA_eh = addMissionEventHandler ["EachFrame",{
    { if !(_x select 7) then { _x call MA_repeat } } forEach MA_lanes;
}];
private _jobs = +MA_lanes;
if (MA_reverse) then { reverse _jobs };
isNil {
    {
        _x params ["_i","_u","_team","_act","_lag","_west"];
        [_i,_u,_team] call MA_listen;
        [_i,"pre",_u,_team] call MA_sample;
        private _spot = (getPosATL _u) vectorAdd [9,0,0];
        private _ok = [_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,
            [[_spot,objNull,2],objNull,"request"]] call bcombat_fnc_task_set;
        MA_rows pushBack ["input",_i,_act,_lag,_west,_ok];
    } forEach _jobs;
};
private _watch = {
    private _until = time + _this;
    waitUntil {
        sleep 0.12;
        { [_x select 0,"frame",_x select 1,_x select 2] call MA_sample } forEach MA_lanes;
        time >= _until
    };
};
9 call _watch;
removeMissionEventHandler ["EachFrame",MA_eh];
bcombat_fnc_owner_log = MA_log;
isNil {
    {
        _x params ["_i","_u","_team"];
        [_i,"expiry",_u,_team] call MA_sample;
        private _owned = [_u] call bcombat_fnc_cover_owns_stop;
        if (_owned) then {
            [_u,time,time] call bcombat_fnc_cover_hold_begin;
            [_u] call bcombat_fnc_task_rejoin;
        };
        MA_rows pushBack ["result",_i,_owned,[_u,"move"] call bcombat_fnc_owner_holds];
    } forEach MA_lanes;
};
8 call _watch;
{
    _x params ["_i","_u","_team"];
    [_i,"end",_u,_team] call MA_sample;
    { MA_rows pushBack ["owner",_i,_x] } forEach ([_u] call BCT_ownerEntries);
} forEach MA_lanes;
call MA_finish
