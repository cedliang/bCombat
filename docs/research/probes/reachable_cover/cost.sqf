// Four pure, fresh comparisons in one frame, with an idle frame between batches.
// A separate workload measures requests through the live adapter.
private _allowHalt = bcombat_allow_halt_cover;
bcombat_allow_halt_cover = false;
private _town = _case == "costTown";
private _dense = _case == "costDense";
private _sites = call compile preprocessFileLineNumbers "sites_town.sqf";
private _all = [];
private _actors = [];
private _jobs = [];
private _add = {
    params ["_class","_pos","_angle"];
    private _wall = createVehicle [_class,_pos,[],0,"CAN_COLLIDE"];
    _wall setDir _angle;
    _wall setPosATL _pos;
    _all pushBack _wall;
};
private _side = (_cycles - 1) mod 2;
for "_i" from 0 to 3 do {
    private _start = [2400+250*_i,3100,0];
    private _source = _start vectorAdd [0,15,0];
    if (_town) then {
        ((_sites select _i) select _side) params ["_road","_other"];
        _start = _road;
        _source = _other;
    };
    if (_case == "costWall") then {
        private _hand = [-1,1] select ((_i + _cycles) mod 2);
        ["Land_CncWall4_F",_start vectorAdd [14*_hand,1.45,0],0] call _add;
        ["Land_CncWall4_F",_start vectorAdd [6*_hand,0,0],[90,270] select (_i>1)] call _add;
    };
    if (_case == "refPair") then {
        private _hand = [-1,1] select ((_i + _cycles) mod 2);
        ["Land_CncWall4_F",_start vectorAdd [5.5*_hand,0,0],[90,270] select (_i>1)] call _add;
        ["Land_CncWall4_F",_start vectorAdd [-6.5*_hand,0,0],[270,90] select (_i>1)] call _add;
    };
    if (_dense) then {
        _source = _start vectorAdd [0,27,0];
        {
            ["Land_Stone_8m_F",_start vectorAdd [_x select 0,_x select 1,0],0] call _add;
        } forEach [[-6,1.2],[6.1,1.2],[-6,-7.5],[6.1,-7.5],[-6,10],[6.1,10],[-15.5,1.2],[15.6,1.2],
            [-15.5,-7.5],[15.6,-7.5],[-15.5,10],[15.6,10],[-6,-18],[6.1,-18],[-6,19],[6.1,19]];
    };
    if (_case == "costStay") then {
        ["Land_CncWall4_F",_start vectorAdd [0,1.2,0],0] call _add;
        ["Land_CncWall4_F",_start vectorAdd [6,0,0],90] call _add;
    };
    private _u = [west,_start] call BCT_spawnUnit;
    private _s = [east,_source] call BCT_spawnUnit;
    _u setPosATL _start;
    _s setPosATL _source;
    [_u] call BCB_prepPassive;
    // An autonomous prone-to-crouch change can open collection partway through.
    // Fix the cost workload to the same available travel posture for every arm.
    _u setUnitPos "MIDDLE";
    [_s] call BCB_prepUnarmed;
    _s disableAI "ALL";
    _u setDir (_u getDir _s);
    {
        [_x,_i] call BCB_watchTrialUnit;
        _x addEventHandler ["FiredMan",{ RC_fires = RC_fires + 1 }];
    } forEach [_u,_s];
    _jobs pushBack [_u,_s,_start,_source];
    _actors append [_u,_s];
    _all append [_u,_s];
};
RC_fires = 0;
{ [[_x select 0,8] call BCT_waitUnitInit,"subject initialised"] call BCT_assertTrue } forEach _jobs;
sleep 0.6;
{ (_x select 0) reveal [_x select 1,4] } forEach _jobs;
sleep 1.55;
{ (_x select 0) setPosATL (_x select 2) } forEach _jobs;
sleep 0.25;
private _audit = {
    {
        _x params ["_u","_s","_start","_source"];
        private _state = [_u,_s,true,"incoming fire",1,bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
        RC_rows pushBack [_this,_forEachIndex,_start,_source,_u distance2D _start,_s distance2D _source,
            [_u,_s] call BCB_isExposed,_u knowsAbout _s,stance _u,currentCommand _u,_state get "search",
            _state get "canMove",_state get "explicit",_state get "source",count (_start nearObjects ["Static",40]),
            count (nearestTerrainObjects [_start,["WALL","FENCE"],12,true]),count (_u getVariable ["bcombat_owner_log",[]]),
            local _u,alive _u,local _s,alive _s];
    } forEach _jobs;
};
"before" call _audit;
call compile preprocessFileLineNumbers "meter.sqf";
RC_active = false;
if (_trace) then { call RC_installMeters };
RC_jobs = _jobs;
RC_schedule = [];
private _treatments = +_design;
if ((_cycles mod 4) in [3,0]) then { reverse _treatments };
for "_round" from 0 to 11 do {
    for "_i" from 0 to ((count _treatments)-1) do {
        RC_schedule pushBack [_round,_treatments select ((_i+_round+_cycles) mod count _treatments)];
    };
};
RC_rows pushBack ["cost",count RC_schedule,RC_meterNames,bcombat_allow_halt_cover,RC_fires,_trace];
RC_each = {
    private _now = diag_tickTime;
    private _frame = diag_frameNo;
    if (RC_phase mod 2 == 1) then {
        RC_rows pushBack ["next",RC_phase,_frame,time,(_now-RC_enter)*1000];
    } else {
        RC_enter = _now;
        private _index = RC_phase / 2;
        (RC_schedule select _index) params ["_round","_arm"];
        // The stock arm uses the original functions, including the early bound.
        if (!RC_metered) then {
            private _functions = [RC_variants,RC_stock] select (_arm == "A");
            { missionNamespace setVariable [_x,_functions select _forEachIndex] } forEach RC_names;
        };
        RC_ops = RC_meterNames apply { 0 };
        RC_ms = +RC_ops;
        RC_extra = [0,0,0,0,0,0];
        private _wins = [];
        { (_x select 0) setVariable ["RC_arm",_arm] } forEach RC_jobs;
        RC_active = true;
        private _start = diag_tickTime;
        {
            _x params ["_unit","_enemy"];
            private _s = [_unit,_enemy,true,"incoming fire",1,bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
            private _held = [_s] call bcombat_fnc_cover_held;
            private _result = [_s,_held] call bcombat_fnc_cover_choose;
            _result params ["_best","_options","","_checks"];
            private _pos = if ((_best select 0) == "cover") then { (_best select 2) select 0 } else { [] };
            _wins pushBack [_best select 0,_s get "search",count _options,_checks,
                _s get "inMotion",_s get "source",_s get "explicit",_pos];
        } forEach RC_jobs;
        private _elapsed = (diag_tickTime - _start)*1000;
        RC_active = false;
        RC_rows pushBack ["batch",RC_phase,_frame,time,_arm,_round,_elapsed,diag_frameNo,canSuspend,RC_extra];
        RC_rows pushBack ["counts",RC_phase,RC_ops];
        RC_rows pushBack ["nested",RC_phase,RC_ms];
        RC_rows pushBack ["results",RC_phase,_wins];
        if (_elapsed > 250) then { RC_over = true };
    };
    RC_phase = RC_phase + 1;
    if (RC_phase >= 2 * count RC_schedule || { RC_over && { RC_phase mod 2 == 0 } }) then {
        removeMissionEventHandler ["EachFrame",RC_meterId];
        RC_done = true;
    };
};
RC_phase = 0;
RC_over = false;
RC_done = false;
RC_metered = _trace;
isNil {
    private _prev = diag_tickTime;
    private _quantum = 1;
    for "_i" from 1 to 6000 do {
        private _now = diag_tickTime;
        if (_now > _prev) then { _quantum = _quantum min (_now - _prev) };
        _prev = _now;
    };
    RC_rows pushBack ["precision",_quantum*1000];
    RC_meterId = addMissionEventHandler ["EachFrame",RC_each];
};
[{RC_done},60,0.1] call BCT_waitUntil;
"after" call _audit;
RC_rows pushBack ["stop",RC_done,RC_over,RC_phase,RC_fires];
bcombat_allow_halt_cover = _allowHalt;
[_all] call BCT_cleanup;
RC_done
