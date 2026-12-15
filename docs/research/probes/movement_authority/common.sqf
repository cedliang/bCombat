// One private observer per process. Only the driver knows what was issued.
// Rows are buffered to keep RPT traffic out of motion and callback timing.
MA_rows = [];
MA_actors = [];
MA_light = _window == 1;
MA_loaded = _mode != "native";
MA_reverse = _cycles % 2 == 0;
MA_bad = 0;
MA_new = {
    params ["_base",["_count",4],["_behaviour","AWARE"]];
    private _g = createGroup [west,true];
    private _team = [];
    {
        private _p = _base vectorAdd _x;
        private _u = _g createUnit ["B_Soldier_F",_p,[],0,"NONE"];
        _u setDir 0;
        _u setPosATL _p;
        _u allowDamage false;
        _u allowFleeing 0;
        _team pushBack _u;
    } forEach ([[0,0,0],[5,-5,0],[-5,-5,0],[10,-10,0],[-10,-10,0],[15,-15,0]] select [0,_count]);
    _g setBehaviour _behaviour;
    _g setCombatMode "BLUE";
    MA_actors append _team;
    _team
};
MA_ready = {
    if (MA_loaded) then {
        {
            [[_x,8] call BCT_waitUnitInit,"local subject initialised"] call BCT_assertTrue;
        } forEach MA_actors;
    };
    sleep 1;
    [MA_actors findIf { !local _x || { !alive _x } || { !local group _x } } < 0,"owner at entry"] call BCT_assertTrue;
};
MA_wp = {
    params ["_g"];
    private _i = currentWaypoint _g;
    private _n = count waypoints _g;
    if (_i < 0 || _i >= _n) exitWith { [_i,_n,"",[],0,"",formation _g] };
    private _w = [_g,_i];
    [_i,_n,waypointType _w,waypointPosition _w,waypointCompletionRadius _w,waypointName _w,formation _g]
};
MA_state = {
    params ["_u","_team"];
    private _e = expectedDestination _u;
    private _g = group _u;
    private _members = (formationMembers _u) apply { _team find _x };
    _members sort true;
    [currentCommand _u,_e param [1,""],_e param [0,[]],_e param [2,false],
        unitReady _u,stopped _u,getUnitState _u,_team find (leader _g),_team find (formLeader _u),
        _team find (formationLeader _u),_members,isFormationLeader _u,formationTask _u,formationPosition _u,
        netId (assignedTarget _u),netId (getAttackTarget _u),getForcedSpeed _u,
        ["MOVE","PATH","COVER","AUTOCOMBAT","TARGET","AUTOTARGET"] apply { _u checkAIFeature _x },
        getPosATL _u,velocity _u,moveToCompleted _u,moveToFailed _u,
        local _u,local _g,behaviour _u,canMove _u,_g == group (_team select 0)]
};
MA_sample = {
    params ["_id","_phase","_u","_team"];
    private _g = group _u;
    if (isNull _u || { !alive _u } || { !local _u } || { !local _g } || { count units _g != count _team }) then {
        MA_bad = MA_bad + 1;
    };
    MA_rows pushBack ["sample",_id,_phase,time,diag_frameNo,[_u,_team] call MA_state,[_g] call MA_wp,
        _team apply { [currentCommand _x,_team find (formLeader _x),_team find (formationLeader _x)] }];
};
MA_listen = {
    params ["_id","_u","_team"];
    if (MA_light) exitWith {};
    private _g = group _u;
    _g setVariable ["MA_watch",[_id,_u,_team]];
    {
        private _eh = _g addEventHandler [_x,{
            params ["_g","_arg"];
            (_g getVariable "MA_watch") params ["_id","_u","_team"];
            if (_arg isEqualType objNull) then { _arg = _team find _arg };
            MA_rows pushBack ["event",_id,_thisEvent,time,diag_frameNo,_arg,
                _team apply { [currentCommand _x,_team find (formLeader _x),_team find (formationLeader _x)] },
                expectedDestination _u,[_g] call MA_wp,local _g,local _u];
        }];
        if (_eh < 0) then { MA_bad = MA_bad + 1 };
    } forEach ["CommandChanged","LeaderChanged","FormationChanged","WaypointComplete"];
    _u addEventHandler ["PathCalculated",{
        params ["_u","_path"];
        private _id = ((group _u) getVariable "MA_watch") select 0;
        MA_rows pushBack ["path",_id,time,diag_frameNo,currentCommand _u,count _path,_path param [0,[]],
            if (_path isEqualTo []) then { [] } else { _path select -1 }];
    }];
};
MA_finish = {
    [MA_bad == 0,format ["invalid observations %1",MA_bad]] call BCT_assertTrue;
    private _rows = MA_rows;
    MA_rows = [];
    { _x call BCR_log } forEach _rows;
    ["rows",count _rows] call BCR_log;
    [MA_actors] call BCT_cleanup;
    ["end",_case] call BCR_log;
    true
};
