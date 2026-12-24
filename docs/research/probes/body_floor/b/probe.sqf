// Two separate scenes. Sample only on the men's owner. No captive, lock,
// animation or posture on the contact observers before the first report.
BFB_seen = [];
BFB_runs = [];
BFB_enemy = objNull;

BFB_report = -1;
BFB_sample = {
    private _now = time;
    {
        _x params ["_u","_treatment","_born","_owned","_first","_opening","_known","_late","_ready","_leave"];
        if (!local _u || {!alive _u}) then { _x set [3,false] };
        private _state = animationState _u;
        private _idle = _state select [0,4] == "aidl";
        if (_idle && {_first < 0} && {BFB_report < 0}) then { _x set [4,_now-_born] };
        if (BFB_report >= 0) then {
            private _dt = _now - BFB_report;
            if (_u knowsAbout BFB_enemy <= 0) then { _x set [6,false] };
            if (!_idle && {_leave < 0}) then { _x set [9,_dt] };
            if (_dt >= 3) then {
                if (_idle) then { _x set [7,true] };
                if !(_state in ["amovpercmstpsraswrfldnon","amovpknlmstpsraswrfldnon","amovppnemstpsraswrfldnon"]) then { _x set [8,false] };
            };
        };
    } forEach BFB_seen;
};
BFB_measure = {
    {
        _x params ["_u","_method","_pose","_owned","_mark","_goal","_hop","_opening","_exit","_run","_brake","_projection","_crouch"];
        if (!local _u || {!alive _u}) then { _x set [3,false] };
        if (_mark isNotEqualTo []) then {
            private _state = animationState _u;
            private _dt = time - (_mark select 0);
            if (_exit < 0 && {_state != (_opening select 0)}) then { _x set [8,_dt] };
            if (_run == "" && {(_state select [8,4]) in ["mrun","meva","mwlk","mtac","mspr"]}) then { _x set [9,_state] };
            [_u,_mark] call BF_clock;
            for "_i" from 0 to 1 do {
                if (_projection select _i < -90 && {_mark select (_i+2) >= 0}) then {
                    _projection set [_i,((_mark select 1) distance2D _goal) - (_u distance2D _goal)];
                };
            };
            if (_method == "direct" && {_brake < 0} && {(_mark select 3) >= 0 || {_dt >= 4}}) then {
                _u playMoveNow (["AmovPercMstpSrasWrflDnon","AmovPknlMstpSrasWrflDnon"] select _crouch);
                _x set [10,_dt];
            };
            if (_method == "direct" && {_brake >= 0} && {_dt >= _brake + 0.75} && {!(_u checkAIFeature "MOVE")}) then {
                _u enableAI "MOVE";
            };
        };
    } forEach BFB_runs;
};
private _eh = addMissionEventHandler ["EachFrame", { call BFB_sample; call BFB_measure }];
private _cleanup = [];
{
    _x params ["_method","_crouch"];
    {
        private _pose = _x;
        for "_i" from 0 to 23 do {
            private _p = [5200 + 20*_i,2800 + 25*floor (count BFB_runs/24),0];
            private _u = [west,_p] call BCT_spawnUnit;
            _cleanup pushBack _u;
            _u setDir 0;
            if (!_crouch) then { _u setUnitPos "UP" };
            BFB_runs pushBack [_u,_method,_pose,local _u,[],[],createHashMap,[],-1,"",-1,[-99,-99],_crouch];
        };
    } forEach ["ready","idle"];
} forEach (if (BF_mod) then {[["hop",false],["hop",true]]} else {[["direct",false],["doMove",false],["direct",true],["doMove",true]]});
for "_i" from 0 to 63 do {
    private _treatment = ["aware","safe","report","prompt"] select (_i mod 4);
    private _p = [1800 + 12*floor (_i/4),3000 - 8*(_i mod 4),0];
    private _u = [west,_p] call BCT_spawnUnit;
    _cleanup pushBack _u;
    _u setDir 0;
    (group _u) setCombatMode "BLUE";
    (group _u) setBehaviour (["AWARE","SAFE"] select (_treatment == "safe"));
    BFB_seen pushBack [_u,_treatment,time,local _u,-1,[],true,false,true,-1];
};
if (BF_mod) then {
    ["settings",bcombat_degradation_distance,bcombat_allow_direct_hop] call BF_log;
    waitUntil { time - ((BFB_seen select 0) select 2) > 5 || { _cleanup findIf {!(_x getVariable ["bcombat_init_done",false])} < 0 } };
};
for "_i" from 0 to 46 do {
    _cleanup pushBack createVehicle ["Land_CncWall4_F",[1790+4.4*_i,2988,0],[],0,"CAN_COLLIDE"];
};
sleep 2;
isNil {
    {
        _x params ["_u","_method","_pose"];
        private _crouch = _x select 12;
        if (_pose == "ready") then {_u switchMove "AmovPercMstpSrasWrflDnon"};
        private _goal = _u getPos [6,getDir _u];
        _x set [5,_goal];
        _x set [7,[animationState _u,stance _u,getDir _u,vectorMagnitude velocity _u]];
        private _plan = if (BF_mod) then {[_u,_goal] call bcombat_fnc_hop_probe} else {createHashMap};
        _x set [4,[_u] call BF_clock];
        switch _method do {
            case "direct": {
                _u disableAI "MOVE";
                private _move = ["AmovPercMrunSrasWrflDf","AmovPknlMrunSrasWrflDf"] select _crouch;
                _u playMoveNow _move;
                _u playMove _move;
            };
            case "doMove": { if (_crouch) then { _u setUnitPos "MIDDLE" }; _u doMove _goal };
            case "hop": { _x set [6,[_u,_plan] call bcombat_fnc_hop_start] };
        };
    } forEach BFB_runs;
};
sleep 2;
isNil {
    BFB_enemy = [east,[1890,3100,0]] call BCT_spawnUnit;
    BFB_enemy disableAI "ALL";
    _cleanup pushBack BFB_enemy;
    BFB_report = time;
    {
        _x params ["_u","_treatment","_born"];
        private _view = [_u,"VIEW",BFB_enemy] checkVisibility [eyePos _u,eyePos BFB_enemy];
        _x set [5,[animationState _u,stance _u,getDir _u,behaviour _u,_u knowsAbout BFB_enemy,_view,time-_born]];
        _u reveal [BFB_enemy,4];
        if (_treatment == "prompt") then {_u playMoveNow "AmovPercMstpSrasWrflDnon"};
    } forEach BFB_seen;
};
sleep 7;
removeMissionEventHandler ["EachFrame",_eh];
{
    _x params ["_u","_treatment","_born","_owned","_first","_opening","_known","_late","_ready","_leave"];
    ["contact",_forEachIndex,_treatment,_owned,_first,_opening,_known,_late,_ready,_leave,
        animationState _u,stance _u,behaviour _u,_u knowsAbout BFB_enemy,time-BFB_report,
        [_u,"VIEW",BFB_enemy] checkVisibility [eyePos _u,eyePos BFB_enemy]] call BF_log;
} forEach BFB_seen;
{
    _x params ["_u","_method","_pose","_owned","_mark","_goal","_hop","_opening","_exit","_run","_brake","_projection","_crouch"];
    ["move",_forEachIndex,_method,_pose,_owned,_mark,_goal,_hop getOrDefault ["result",""],_opening,
        _exit,_run,_brake,_projection,animationState _u,_u distance2D _goal,_u checkAIFeature "MOVE",
        vectorMagnitude velocity _u,currentCommand _u,_crouch,_hop getOrDefault ["move",""],stance _u,getForcedSpeed _u,_u checkAIFeature "TARGET",_u checkAIFeature "AUTOTARGET"] call BF_log;
} forEach BFB_runs;
[_cleanup] call BCT_cleanup;
