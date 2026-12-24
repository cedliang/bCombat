// Command to displacement and to actual gain on a goal. All men start facing north.
// The direct arm takes a directional rifle stride without steering. Brake on 2 m gained.
private _methods = [["doMove","moveTo","stopped","direct"],["launch","hop","doMove"]] select BF_mod;
["settings",BF_mod,missionNamespace getVariable ["bcombat_enable",false],missionNamespace getVariable ["bcombat_degradation_distance",-1],allPlayers apply {getPosATL _x}] call BF_log;
for "_wave" from 0 to 4 do {
    private _cases = [];
    for "_rep" from 0 to 3 do {
        {
            private _pose = _x;
            {
                private _angle = _x;
                { _cases pushBack [_pose,_angle,_x] } forEach _methods;
            } forEach [0,90,180];
        } forEach ["perc","pknl","ppne"];
        _cases pushBack ["perc",0,"still"];
        _cases pushBack ["perc",0,"duplicate"];
    };
    private _cut = 7 * _wave;
    _cases = (_cases select [_cut]) + (_cases select [0,_cut]);
    private _lanes = [];
    {
        _x params ["_pose","_angle","_method"];
        private _id = _forEachIndex;
        private _loc = [2000 + (_id mod 16)*50,2000 + 600*_wave + floor (_id / 16)*50,0];
        private _u = [west,_loc] call BCT_spawnUnit;
        if (_method == "stopped") then { doStop _u };
        private _idx = ["perc","pknl","ppne"] find _pose;
        private _ready = "amov" + _pose + "mstpsraswrfldnon";
        private _to = ["perc","pknl"] select (_idx != 0);
        private _run = "amov" + _to + "mrunsraswrfl" + (["df","dr","db"] select (_angle/90));
        private _stop = "amov" + _to + "mstpsraswrfldnon";
        _u setUnitPos (["UP","MIDDLE","DOWN"] select _idx);
        _lanes pushBack [_u,[_wave,_id,_pose,_angle,_method],_ready,_run,_stop];
    } forEach _cases;
    sleep 0.7;
    isNil {
        {
            _x params ["_u","","_ready"];
            _u disableAI "MOVE";
            _u setDir 0;
            _u switchMove _ready;
        } forEach _lanes;
    };
    sleep 0.28;
    BF_D_rows = [];
    isNil {
        {
            _x params ["_u","_key","_ready","_run","_stop"];
            _key params ["","","_pose","_angle","_method"];
            _u setUnitPos "AUTO";
            _u enableAI "MOVE";
            private _prior = [stance _u,animationState _u];
            _u switchMove _ready;
            private _len = [14,5] select (_method == "hop");
            private _goal = (getPosATL _u) vectorAdd [_len*sin _angle,_len*cos _angle,0];
            private _init = [stance _u,animationState _u,getDir _u,vectorMagnitude velocity _u,currentCommand _u,
                local _u,_u getVariable ["bcombat_init_done",false],getForcedSpeed _u,_prior,unitPos _u];
            private _plan = createHashMap;
            if (_method == "hop") then { _plan = [_u,_goal] call bcombat_fnc_hop_probe };
            if (_method == "launch") then { _plan = [_u,_goal] call bcombat_fnc_hop_launch_probe };
            private _hop = createHashMap;
            private _mark = [_u] call BF_clock;
            switch _method do {
                case "duplicate";
                case "doMove": { _u doMove _goal };
                case "stopped";
                case "moveTo": { _u moveTo _goal };
                case "direct": {
                    _u disableAI "MOVE";
                    _u playMoveNow _run;
                    _u playMove _run;
                };
                case "launch";
                case "hop": {
                    _hop = [_u,_plan] call bcombat_fnc_hop_start;
                    _run = _hop getOrDefault ["moveL",""];
                };
            };
            _init append [currentCommand _u,((expectedDestination _u) select 0) distance2D _goal];
            // First two gain thresholds, gain at both displacement thresholds, native destination,
            // requested stride, brake, release, maximum drift after release, locality, first facing.
            private _samples = [-1,-1,-99,-99,-1,-1,-1,-1,0,true,-1];
            BF_D_rows pushBack [_u,_key,_mark,_init,_goal,_len,_hop,_run,_stop,_samples,[],[],[]];
        } forEach _lanes;
        BF_D_start = [diag_frameNo,diag_tickTime,time];
        BF_D_handler = addMissionEventHandler ["EachFrame",{
            {
                _x params ["_u","_key","_mark","","_goal","_len","_hop","_run","_stop","_s","_brake","_release","_states"];
                private _method = _key select 4;
                private _dt = time - (_mark select 0);
                private _pos = getPosASL _u;
                private _gain = _len - (_pos distance2D _goal);
                private _state = animationState _u;
                [_u,_mark] call BF_clock;
                if (!local _u || {!alive _u}) then { _s set [9,false] };
                if (_gain >= 0.5 && {_s select 0 < 0}) then { _s set [0,_dt] };
                if (_gain >= 2 && {_s select 1 < 0}) then { _s set [1,_dt] };
                if (_mark select 2 >= 0 && {_s select 2 == -99}) then { _s set [2,_gain] };
                if (_mark select 3 >= 0 && {_s select 3 == -99}) then { _s set [3,_gain] };
                if (_s select 4 < 0 && {((expectedDestination _u) select 0) distance2D _goal < 0.6}) then { _s set [4,_dt] };
                if (_s select 5 < 0 && {_state == _run}) then { _s set [5,_dt] };
                if (_s select 10 < 0 && {abs (((getDir _u - (_key select 3) + 540) mod 360)-180) < 5}) then { _s set [10,_dt] };
                if (count _states < 8 && {_states isEqualTo [] || {(_states select -1 select 1) != _state}}) then { _states pushBack [_dt,_state] };
                if (_method == "direct") then {
                    if (_brake isEqualTo [] && {_gain >= 2 || {_dt > 3.7}}) then {
                        _u playMoveNow _stop;
                        _s set [6,_dt];
                        _x set [10,_pos];
                    };
                    if (_release isEqualTo [] && {_brake isNotEqualTo []} && {_dt - (_s select 6) >= 0.35} &&
                        {vectorMagnitude velocity _u < 0.25 || {_dt - (_s select 6) >= 0.75}}) then {
                        _u enableAI "MOVE";
                        _s set [7,_dt];
                        _x set [11,_pos];
                    };
                };
                if (_method in ["hop","launch"]) then {
                    if (_brake isEqualTo [] && {"endPos" in _hop}) then { _s set [6,_dt]; _x set [10,_hop get "endPos"] };
                    if (_release isEqualTo [] && {_hop get "result" != ""}) then { _s set [7,_dt]; _x set [11,_pos] };
                };
                if (_release isNotEqualTo []) then { _s set [8,(_s select 8) max (_pos distance2D _release)] };
            } forEach BF_D_rows;
        }];
    };
    waitUntil { time - (BF_D_start select 2) >= 5.5 };
    isNil {
        removeMissionEventHandler ["EachFrame",BF_D_handler];
        ["wave",_wave,diag_frameNo - (BF_D_start select 0),diag_tickTime - (BF_D_start select 1),time - (BF_D_start select 2)] call BF_log;
        {
            _x params ["_u","_key","_mark","_init","_goal","_len","_hop","_run","","_s","_brake","_release","_states"];
            private _pos = getPosASL _u;
            private _end = [time - (_mark select 0),_pos,vectorMagnitude velocity _u,animationState _u,getDir _u,
                currentCommand _u,_u checkAIFeature "MOVE",_u checkAIFeature "TARGET",_u checkAIFeature "AUTOTARGET",getForcedSpeed _u,
                _hop getOrDefault ["result",""],_hop getOrDefault ["dist",-1],_len - (_goal distance2D _pos),
                if (_brake isEqualTo []) then {-1} else {_pos distance2D _brake},moveToFailed _u,moveToCompleted _u];
            ["walk",_key,_init,_goal,_mark,_run,_s,_end] call BF_log;
            ["states",_key,_states] call BF_log;
        } forEach BF_D_rows;
    };
    [(_lanes apply {_x select 0})] call BCT_cleanup;
};
