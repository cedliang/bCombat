// Ready riflemen in parallel, northbound. Plain first, then the shipped cover executor.
private _lanes = [
    ["leg","UP"], ["leg","MIDDLE"], ["leg","DOWN"],
    ["both","UP"], ["body","UP"], ["cut","UP"]
];
if (!BF_mod) then {
    _lanes append [
        ["well","UP"], ["below","UP"],
        ["leg","UP","amovpercmlmpsraswrfldf"],
        ["leg","UP","amovpercmlmpsraswrfldf","repeat"],
        ["leg","UP","amovpercmlmpslowwrfldf"],
        ["leg","MIDDLE","amovpknlmlmpsraswrfldf"],
        ["leg","MIDDLE","amovpknlmlmpslowwrfldf"],
        ["leg","DOWN","amovppnemrunslowwrfldf"],
        ["leg","DOWN","amovppnemsprslowwrfldf_injured"],
        ["cut","UP","amovpercmlmpsraswrfldf"],
        ["both","UP","amovpercmlmpsraswrfldf"],
        ["body","UP","amovpercmrunsraswrfldf"]
    ];
};
BF_issue = {
    params ["_u"];
    private _sample = _u getVariable "BF_sample";
    _sample set [0,[stance _u,animationState _u,getDir _u,damage _u,_u getHitPointDamage "HitLegs",
        lifeState _u,canMove _u,local _u,canSuspend,time - (_u getVariable "BF_call")]];
    _sample set [1,[_u] call BF_clock];
};
if (BF_mod) then {
    ["settings",bcombat_degradation_distance,bcombat_allow_direct_hop,bcombat_allow_cover] call BF_log;
    BF_order = bcombat_fnc_owner_move_order;
    bcombat_fnc_owner_move_order = {
        params ["_u","_p",["_cmd",""]];
        if (_cmd == "MOVE" && { !isNil { _u getVariable "BF_sample" } }
            && { ((_u getVariable "BF_sample") select 0) isEqualTo [] }) then {
            [_u] call BF_issue;
        };
        _this call BF_order
    };
};
for "_batch" from 0 to 4 do {
    private _pool = [];
    for "_r" from 0 to 3 do {
        {
            _x params ["_injury","_pose",["_motion",""],["_label",""]];
            private _n = count _pool;
            private _u = [west,[1300 + _n*65,1700 + _batch*850,0]] call BCT_spawnUnit;
            _u setUnitPos _pose;
            private _pre = ["amovpercmstpsraswrfldnon","amovpknlmstpsraswrfldnon","amovppnemstpsraswrfldnon"]
                select (["UP","MIDDLE","DOWN"] find _pose);
            private _sample = [[],[],[],true,-1,[],[],[],0,0,0,-1,[],false];
            _u setVariable ["BF_sample",_sample];
            _pool pushBack [_u,_injury,_pose,_motion,_label,_pre,_sample,4*_batch+_r];
        } forEach _lanes;
    };
    sleep 1.5;
    // Keep a short gap after wounding to minimise unsolicited self-treatment.
    isNil {
        {
            _x params ["_u","_injury","_pose","_motion","_label","_pre"];
            if (BF_mod && { !(_u getVariable ["bcombat_init_done",false]) }) then {
                ["uninitialised soldier"] call BCT_fail;
            };
            switch _injury do {
                case "leg": { _u setHitPointDamage ["HitLegs",0.7] };
                case "cut": { _u setHitPointDamage ["HitLegs",0.5] };
                case "below": { _u setHitPointDamage ["HitLegs",0.49] };
                case "body": { _u setDamage 0.7; _u setHitPointDamage ["HitLegs",0] };
                case "both": { _u setDamage 0.7 };
            };
            if (_motion != "") then { _u disableAI "MOVE" };
            _u switchMove _pre;
        } forEach _pool;
    };
    sleep 0.3;
    BF_pool = _pool;
    isNil {
        {
            _x params ["_u","_injury","_pose","_motion","_label","_pre","_s"];
            private _goal = (getPosATL _u) vectorAdd [0,10,0];
            _u setDir 0;
            _u switchMove _pre;
            _u setVariable ["BF_call",time];
            if (BF_mod) then {
                _u setVariable ["bcombat_owner_log",[]];
                [_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,
                    [[_goal,objNull,2,createHashMap],objNull,"hit"]] call bcombat_fnc_task_set;
            } else {
                if (_motion == "") then {
                    [_u] call BF_issue;
                    _u doMove _goal;
                } else {
                    [_u] call BF_issue;
                    _u playMoveNow _motion;
                    _u playMove _motion;
                    if (_pose == "DOWN") then { _u playMove _motion; _u playMove _motion };
                };
            };
        } forEach _pool;
        BF_frame = addMissionEventHandler ["EachFrame",{
            {
                _x params ["_u","_injury","_pose","_motion","_label","_pre","_s"];
                _s params ["_init","_mark","_path","_local","_stop","_half","_two","_last","_jump","_back","_side","_still","_finish","_heal"];
                if (!local _u || { !alive _u }) then { _s set [3,false] };
                if (_init isNotEqualTo [] && { _finish isEqualTo [] }) then {
                    private _p = getPosASL _u;
                    private _from = _mark select 1;
                    private _dt = time - (_mark select 0);
                    private _north = (_p select 1) - (_from select 1);
                    private _state = animationState _u;
                    private _count = count _path;
                    if (_count == 0 || { ((_path select (_count-1)) select 1) != _state }) then {
                        _path pushBack [_dt,_state,stance _u];
                    };
                    if (currentCommand _u == "HEAL SELF") then { _s set [13,true] };
                    if (_last isNotEqualTo []) then {
                        _s set [8,_jump max (_p distance2D _last)];
                        _s set [9,_back max ((_last select 1) - (_p select 1))];
                    };
                    _s set [10,_side max abs ((_p select 0) - (_from select 0))];
                    _s set [7,_p];
                    if (_stop < 0) then {
                        [_u,_mark] call BF_clock;
                        if (_half isEqualTo [] && { _mark select 2 >= 0 }) then {
                            _s set [5,[_north,_state,currentCommand _u]];
                        };
                        if (_mark select 3 >= 0 || { _dt >= 6.5 }) then {
                            _s set [4,_dt];
                            _s set [6,[_north,_state,currentCommand _u,stance _u,getDir _u]];
                            if (_motion != "") then { _u playMoveNow _pre };
                        };
                    } else {
                        private _brake = _dt - _stop;
                        if (_motion != "" && { _brake >= 0.8 } && { !(_u checkAIFeature "MOVE") }) then {
                            _u enableAI "MOVE";
                        };
                        private _quiet = vectorMagnitude velocity _u < 0.10 && { "mstp" in _state };
                        if (_quiet && { _still < 0 }) then { _s set [11,_brake] };
                        if (!_quiet) then { _s set [11,-1] };
                        if (_brake >= 1.8) then {
                            _s set [12,[_north,_state,currentCommand _u,stance _u,getDir _u,damage _u,
                                _u getHitPointDamage "HitLegs",_u checkAIFeature "MOVE",vectorMagnitude velocity _u]];
                        };
                    };
                };
            } forEach BF_pool;
        }];
    };
    private _limit = time + 10;
    waitUntil { time >= _limit || { (_pool findIf { ((_x select 6) select 12) isEqualTo [] }) < 0 } };
    removeMissionEventHandler ["EachFrame",BF_frame];
    {
        _x params ["_u","_injury","_pose","_motion","_label","_pre","_s","_i"];
        private _key = [_injury,_pose,_motion,_label,_i];
        private _orders = ([_u,"moving"] call BCT_ownerEntries) apply { [_x select 4,_x select 5] };
        ["trial",_key,_s select 0,_s select 1,_s select 3,_s select 4,_s select 5,_s select 6,
            _s select 8,_s select 9,_s select 10,_s select 11,_s select 12,_s select 13,_orders] call BF_log;
        ["path",_key,_s select 2] call BF_log;
    } forEach _pool;
    [_pool apply { _x select 0 }] call BCT_cleanup;
};
if (BF_mod) then { bcombat_fnc_owner_move_order = BF_order };
