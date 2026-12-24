// One quiet VR mission, one group per lane. Measure the owner every frame.
// A ready start is set identically for all arms. Only the floor 'switch'
// methods put the body straight into the first frame of a rise clip.
BF_prone = "amovppnemstpsraswrfldnon";
BF_waves = if (BF_mod) then { 2 } else { 3 };
BF_cases = if (BF_mod) then {
    [["hop","crouch"],["hop","upright"]]
} else {
    [
        ["switch","crouch"], ["switch","upright"], ["switch","sprint"],
        ["queue","crouch"], ["queue","upright"],
        ["native","crouch"], ["native","upright"],
        ["copy","crouch"], ["ready","crouch"], ["double","sprint"]
    ]
};
BF_count = 18 / BF_waves;
BF_observe = {
    params ["_r"];
    _r params ["_u","_key","_method","_gait","_stop","_mark","_hop","_states","_checks","_brake","_end","_after"];
    private _t = time - (_mark select 0);
    private _p = getPosASL _u;
    private _delta = _p vectorDiff (_mark select 1);
    private _north = _delta select 1;
    private _state = animationState _u;
    private _eye = (eyePos _u select 2) - (_p select 2);
    if (!local _u || {!alive _u}) then { _checks set [0,false] };
    if (_end isEqualTo []) then {
        [_u,_mark] call BF_clock;
        private _prev = _checks select 1;
        _checks set [1,_north];
        _checks set [2,(_checks select 2) min (_north - _prev)];
        _checks set [3,(_checks select 3) max (_north - _prev)];
        _checks set [4,(_checks select 4) max abs (_delta select 0)];
        _checks set [5,(_checks select 5) max abs (_eye - (_checks select 6))];
        _checks set [6,_eye];
        if (_states isEqualTo [] || { (_states select -1 select 1) != _state }) then {
            _states pushBack [_t,_state,stance _u,_north,_eye];
        };
        if (_method == "hop") then {
            if ((_hop getOrDefault ["brakeAt",-1]) >= 0 && {_brake isEqualTo []}) then {
                _brake append [(_hop get "brakeAt") - (_mark select 0),((_hop get "endPos") select 1) - (_mark select 1 select 1)];
            };
        } else {
            if (_method != "native") then {
                // Common two-metre endpoint comes before any brake.
                if (_north >= 5 && {_brake isEqualTo []}) then {
                    _u playMoveNow _stop;
                    _brake append [_t,_north];
                };
                if (_brake isNotEqualTo [] && { _t - (_brake select 0) >= 0.75 } && {!(_u checkAIFeature "MOVE")}) then {
                    _u enableAI "MOVE";
                };
            };
        };
        if (_t >= 5.5 && { _after isEqualTo [] }) then { _after pushBack _north };
        if (_t >= 6) then {
            _end append [_delta,_state,stance _u,vectorMagnitude velocity _u,getDir _u,
                _u checkAIFeature "MOVE",_u checkAIFeature "TARGET",_u checkAIFeature "AUTOTARGET",
                _hop getOrDefault ["result","-"],currentCommand _u];
            _after pushBack _north;
            // One fresh native order after the observation, with no cleanup help.
            _u doMove ((getPosATL _u) vectorAdd [0,12,0]);
        };
    } else {
        if (count _after == 2 && {_north - (_after select 1) >= 0.5}) then { _after pushBack _t };
    };
};
for "_wave" from 0 to BF_waves - 1 do {
    BF_batch = [];
    for "_j" from 0 to BF_count - 1 do {
        private _number = _wave * BF_count + _j;
        {
            _x params ["_method","_gait"];
            private _xPos = 2100 + 20 * count BF_batch;
            private _u = [west,[_xPos,3000 + 100 * _wave,0]] call BCT_spawnUnit;
            _u setDir 0;
            _u setUnitPos (["Down","Middle"] select (_method == "ready"));
            BF_batch pushBack [_u,[_method,_gait,_number],_method,_gait];
        } forEach BF_cases;
    };
    sleep 1.5;
    {
        private _u = _x select 0;
        _u switchMove ([BF_prone,"amovpknlmstpsraswrfldnon"] select ((_x select 2) == "ready"));
    } forEach BF_batch;
    sleep 0.6;
    isNil {
        BF_t = time;
        BF_f = diag_frameNo;
        BF_wall = diag_tickTime;
        BF_samples = 0;
        {
            _x params ["_u","_key","_method","_gait"];
            private _low = _gait == "crouch";
            private _pose = ["Up","Middle"] select _low;
            private _stop = ["amovpercmstpsraswrfldnon","amovpknlmstpsraswrfldnon"] select _low;
            private _clip = BF_prone + "_" + _stop;
            private _run = ["amovpercmrunsraswrfldf","amovpknlmrunsraswrfldf"] select _low;
            if (_gait == "sprint") then {
                _clip = BF_prone + "_amovpercmsprslowwrfldf";
                _run = "amovpercmevasraswrfldf";
            };
            private _goal = (getPosATL _u) vectorAdd [0,6,0];
            private _before = [stance _u,animationState _u,(eyePos _u select 2) - (getPosASL _u select 2)];
            _u setUnitPos "AUTO";
            _u switchMove ([BF_prone,_stop] select (_method == "ready"));
            private _plan = if (BF_mod) then { [_u,_goal,_gait] call bcombat_fnc_hop_probe } else { createHashMap };
            private _hop = createHashMap;
            private _eye = (eyePos _u select 2) - (getPosASL _u select 2);
            private _initial = [_before,local _u,stance _u,animationState _u,getDir _u,vectorMagnitude velocity _u,
                currentWeapon _u,_eye,_goal,_u getVariable ["bcombat_init_done",false]];
            private _mark = [_u] call BF_clock;
            switch (_method) do {
                case "native": {
                    _u setUnitPos _pose;
                    _u doMove _goal;
                };
                case "hop": {
                    _hop = [_u,_plan] call bcombat_fnc_hop_start;
                };
                default {
                    _u disableAI "MOVE";
                    _u setUnitPosWeak _pose;
                    if (_method in ["queue","ready"]) then {
                        _u playMoveNow _run;
                    } else {
                        _u switchMove _clip;
                        if (_method == "double") then { _u playMove (_clip + "_2") };
                        _u playMove _run;
                    };
                    _u playMove _run;
                };
            };
            _x append [_stop,_mark,_hop,[],[local _u,0,0,0,0,0,_eye],[],[],[],_initial];
            [_x] call BF_observe;
        } forEach BF_batch;
        BF_handler = addMissionEventHandler ["EachFrame",{
            if (diag_frameNo > BF_f) then {
                BF_samples = BF_samples + 1;
                { [_x] call BF_observe } forEach BF_batch;
                if (time - BF_t >= 9) then {
                    removeMissionEventHandler ["EachFrame",BF_handler];
                    BF_handler = -1;
                    ["wave",diag_frameNo - BF_f,BF_samples,diag_tickTime - BF_wall,time - BF_t] call BF_log;
                };
            };
        }];
    };
    waitUntil {BF_handler < 0};
    {
        _x params ["_u","_key","_method","_gait","_stop","_mark","_hop","_states","_checks","_brake","_end","_after","_initial"];
        ["rise",_key,_initial,_mark,_checks,_brake,_end,_after] call BF_log;
        { ["state",_key,_x] call BF_log } forEach _states;
    } forEach BF_batch;
    [BF_batch apply {_x select 0}] call BCT_cleanup;
};
