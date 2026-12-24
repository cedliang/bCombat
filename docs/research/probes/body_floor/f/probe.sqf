// Fresh local riflemen, one squad and lane per man. All orders face north.
BF_count = 16;
BF_foot = {
    params ["_u","_name","_origin"];
    (_u modelToWorldWorld (_u selectionPosition [_name,"Memory"])) vectorDiff _origin
};

// Smallest estimated height of this point while passing through the slab.
// Clip each successive segment at both faces, including any backwards travel.
BF_clearance = {
    params ["_track","_pt","_front","_back"];
    _track params ["_prev","_low","_jump"];
    private _y0 = _prev select 1;
    private _y1 = _pt select 1;
    private _lo = _front max (_y0 min _y1);
    private _hi = _back min (_y0 max _y1);
    if (_lo <= _hi) then {
        if (_y0 == _y1) then {
            _low = _low min (_prev select 2) min (_pt select 2);
        } else {
            private _slope = ((_pt select 2) - (_prev select 2)) / (_y1 - _y0);
            _low = _low min ((_prev select 2) + ((_lo - _y0) * _slope))
                        min ((_prev select 2) + ((_hi - _y0) * _slope));
        };
        _track set [1,_low];
        _track set [2,_jump max abs (_y1 - _y0)];
    };
    _track set [0,_pt];
};

// Verify the centre and both faces of the actual Geometry using rays.
BF_wall = {
    params ["_u","_at","_height","_trash"];
    if (_height == 0) exitWith { [0,0.623,0.883] };
    private _o = createVehicle ["Land_Wall_IndCnc_4_F",_at,[],0,"CAN_COLLIDE"];
    _trash pushBack _o;
    _o setDir 0;
    _o setPosATL _at;
    private _top = (_o modelToWorldWorld ((boundingBoxReal [_o,"Geometry"]) select 1)) select 2;
    private _ground = ATLToASL _at;
    _o setPosATL (_at vectorAdd [0,0,(_ground select 2) + _height - _top]);
    private _a = _ground vectorAdd [0,-1,0.1];
    private _b = _ground vectorAdd [0,1,0.1];
    private _rays = [[_ground vectorAdd [0,0,2],_ground,2],[_a,_b,1],[_b,_a,1]];
    _rays apply {
        _x params ["_from","_to","_axis"];
        private _hits = lineIntersectsSurfaces [_from,_to,_u,objNull,true,1,"GEOM","NONE"];
        if (_hits isEqualTo [] || {(_hits select 0) select 2 != _o}) then { -9 } else {
            ((((_hits select 0) select 0) vectorDiff _ground) select _axis) + ([0.75,0] select (_axis == 2))
        }
    }
};

BF_launch = {
    params ["_lane"];
    _lane params ["_id","_u","_act","_pose","_move","_cut","_wall","_geom"];
    private _stop = ["amovpercmstpsraswrfldnon","amovpknlmstpsraswrfldnon","amovppnemstpsraswrfldnon"] select _pose;
    _u switchMove _stop;
    _u setDir 0;
    private _origin = getPosASL _u;
    private _feet = [];
    if (_wall >= 0) then {
        _feet = ["LeftFoot","RightFoot"] apply { [[_u,_x,_origin] call BF_foot,9,0] };
    };
    private _setup = [stance _u,animationState _u,getDir _u,getStamina _u,getFatigue _u,isStaminaEnabled _u];
    private _hop = createHashMap;
    private _plan = createHashMap;
    private _own = [];
    if (BF_mod) then {
        private _dest = (getPosATL _u) vectorAdd [0,8,0];
        _dest set [2,0];
        _plan = [_u,_dest] call bcombat_fnc_hop_probe;
        _own = (expectedDestination _u) param [0,[]];
    };
    private _direct = !BF_mod && !(_act in ["order","over"]);
    if (_direct) then { _u disableAI "MOVE" };
    if (_act == "order") then { _u forceSpeed 20 };
    private _goal = (getPosATL _u) vectorAdd [0,50,0];
    private _mark = [_u] call BF_clock;
    switch (_act) do {
        case "order": { _u doMove _goal };
        case "over": { _u playActionNow "GetOver" };
        case "hop": { _hop = [_u,_plan,[],_own] call bcombat_fnc_hop_start };
        default {
            _u playMoveNow _move;
            if (_cut > 0) then { for "_i" from 1 to 6 do { _u playMove _move } };
        };
    };
    // Keep short arrays of directly observed values and emit at the end of the wave.
    _lane append [_mark,_feet,_hop,_setup,_stop,_direct,
        [local _u && alive _u,-1,"","",-1,-1,0,0,0],
        [-1,-1,-1,-1,-1,-1,-1,-1,-1,-1,-1], [0,0,-1,-1,-1,-1]];
};

BF_sample = {
    params ["_lane"];
    _lane params ["_id","_u","_act","_pose","_move","_cut","_wall","_geom","_mark","_feet","_hop","_setup","_stop","_direct","_seen","_travel","_energy"];
    [_u,_mark] call BF_clock;
    private _t = time - (_mark select 0);
    private _p = (getPosASL _u) vectorDiff (_mark select 1);
    private _y = _p select 1;
    private _state = toLower (animationState _u);
    private _velocity = vectorMagnitude velocity _u;
    if (!local _u || {!alive _u}) then { _seen set [0,false] };
    if (_state == _move && {_seen select 1 < 0}) then {
        _seen set [1,_t];
        _seen set [2,_state];
        _seen set [3,stance _u];
    };
    if (_mark select 2 >= 0 && {_seen select 4 < 0}) then { _seen set [4,_y] };
    if (_mark select 3 >= 0 && {_seen select 5 < 0}) then { _seen set [5,_y] };
    _seen set [6,(_seen select 6) max abs (_p select 0)];
    _seen set [7,(_seen select 7) max _y];
    _seen set [8,(_seen select 8) max ((_seen select 7) - _y)];
    if (_wall >= 0) then {
        {
            [_feet select _forEachIndex,[_u,_x,_mark select 1] call BF_foot,_geom select 1,_geom select 2] call BF_clearance;
        } forEach ["LeftFoot","RightFoot"];
    };
    // Forward speed between two observed samples starting at the first metre.
    if (_y >= 1 && {_travel select 0 < 0}) then {
        _travel set [0,_t]; _travel set [1,_y];
    };
    private _brake = _travel select 2;
    if (_brake < 0) then {
        private _due = if (BF_mod) then { _hop getOrDefault ["brakeAt",-1] >= 0 } else {
            if (_cut < 0) then { true } else { _y >= _cut }
        };
        if (_due) then {
            _brake = if (_cut < 0) then { 0 } else { _t };
            if (_cut > 0 && {!BF_mod}) then {
                if (_direct) then { _u playMoveNow _stop } else { doStop _u; _u forceSpeed -1 };
            };
            _travel set [2,_brake]; _travel set [3,_y];
        };
    };
    private _elapsed = _t - _brake;
    if (_brake >= 0 && {_direct} && {_elapsed >= ([1.25,2.5] select (_cut < 0))} && {!(_u checkAIFeature "MOVE")}) then {
        _u enableAI "MOVE";
    };
    if (_brake >= 0 && {(_cut > 0 || {_seen select 1 >= 0})}) then {
        if (_velocity < 0.05 && {_state find "mstp" >= 0} && {_state find "_" < 0 || {_state find "aidl" == 0}}) then {
            if (_travel select 4 < 0) then { _travel set [4,_elapsed]; _travel set [5,_y] };
        } else {
            _travel set [4,-1]; _travel set [5,-1];
        };
    };
    _travel set [6,_y]; _travel set [7,_velocity]; _travel set [8,getDir _u];
    _travel set [9,stance _u]; _travel set [10,_state];
    if (_wall < 0) then {
        private _spent = (_setup select 3) - getStamina _u;
        private _fatigue = getFatigue _u;
        _energy set [0,(_energy select 0) max _spent];
        _energy set [1,(_energy select 1) max _fatigue];
        if (_brake >= 0) then {
            if (_elapsed >= 1 && {_energy select 2 < 0}) then { _energy set [2,_spent]; _energy set [3,_fatigue] };
            if (_elapsed >= 3 && {_energy select 4 < 0}) then { _energy set [4,_spent]; _energy set [5,_fatigue] };
        };
    };
};

BF_wave = {
    params ["_row","_cases","_window"];
    BF_lanes = [];
    private _trash = [];
    {
        _x params ["_act","_pose","_move","_cut",["_wall",-1]];
        for "_rep" from 1 to BF_count do {
            private _at = [2000 + 15 * count BF_lanes,2000 + 100 * _row,0];
            private _u = [west,_at] call BCT_spawnUnit;
            _trash pushBack _u;
            _u setPosATL _at;
            _u setUnitPos (["UP","MIDDLE","DOWN"] select _pose);
            _u setDir 0;
            private _geom = if (_wall >= 0) then {
                [_u,_at vectorAdd [0,0.75,0],_wall,_trash] call BF_wall
            } else { [] };
            BF_lanes pushBack [_rep,_u,_act,_pose,_move,_cut,_wall,_geom];
        };
    } forEach _cases;
    sleep 1;
    if (BF_mod) then {
        { [[_x select 1] call BCT_waitUnitInit,"Hop subject initialised"] call BCT_assertTrue } forEach BF_lanes;
    };
    isNil {
        { [_x] call BF_launch } forEach BF_lanes;
        BF_begin = [diag_frameNo,diag_tickTime,time];
        BF_observer = addMissionEventHandler ["EachFrame",{
            { [_x] call BF_sample } forEach BF_lanes;
        }];
    };
    waitUntil { time - (BF_begin select 2) >= _window };
    isNil {
        removeMissionEventHandler ["EachFrame",BF_observer];
        ["wave",_row,diag_frameNo - (BF_begin select 0),diag_tickTime - (BF_begin select 1),time - (BF_begin select 2)] call BF_log;
    };
    {
        _x params ["_id","_u","_act","_pose","_move","_cut","_wall","_geom","_mark","_feet","_hop","_setup","_stop","_direct","_seen","_travel","_energy"];
        ["trial",_row,_id,_act,_pose,_move,_cut,_wall,_geom,_mark,_setup,_seen,_travel,_energy,_feet,
            _u checkAIFeature "MOVE",getForcedSpeed _u,currentCommand _u,_hop getOrDefault ["result","-"]] call BF_log;
    } forEach BF_lanes;
    [_trash] call BCT_cleanup;
};

private _run = "amovpercmrunsraswrfldf";
private _crouch = "amovpknlmrunsraswrfldf";
private _sprint = "amovpercmevasraswrfldf";
private _low = "amovpknlmevasraswrfldf";
private _crawl = "amovppnemevaslowwrfldf";
private _step = "aovrpercmstpsraswrfldf";
if (BF_mod) then {
    [0,[["hop",0,_run,8],["hop",1,_crouch,8]],8] call BF_wave;
} else {
    [0,[["drive",0,_run,7.15],["drive",0,_sprint,6.9],["order",0,_sprint,6.9],
        ["drive",1,_crouch,7.37],["drive",1,_low,7.0]],8] call BF_wave;
    [1,[["drive",2,"amovppnemrunslowwrfldf",3],["drive",2,"amovppnemsprslowwrfldf",3],
        ["drive",2,_crawl,3],["order",2,_crawl,3]],10] call BF_wave;
    {
        private _cases = [];
        {
            _cases pushBack ["step",0,_step,-1,_x];
            _cases pushBack ["over",0,_step,-1,_x];
        } forEach _x;
        if (_forEachIndex == 3) then { _cases pushBack ["through",0,_run,0.5,1.2] };
        [2 + _forEachIndex,_cases,4] call BF_wave;
    } forEach [[0,0.25],[0.5,0.65],[0.8,0.95],[1.2]];
};
