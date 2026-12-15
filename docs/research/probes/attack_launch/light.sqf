call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _savedLogSize = bcombat_owner_log_size;
bcombat_owner_log_size = 150;
private _scenarios = [
    ["active_attack", 54, 9, true]
];
private _saved = [bcombat_allow_direct_hop,bcombat_allow_halt_cover,bcombat_allow_initiative,bcombat_degradation_distance,bcombat_danger_max_distance,bcombat_allowed_sides,bcombat_allow_smoke_grenades,bcombat_cover_mode];
bcombat_allow_direct_hop = true;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
bcombat_degradation_distance = -1;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allowed_sides = [west,east];
bcombat_allow_smoke_grenades = false;
bcombat_cover_mode = 1;
{
    _x params ["_name", "_window", "_trials", "_advance"];
    if !([_name] call BCB_runScenario) then {continue};
    call BCB_beginIsolationCheck;
    private _cases = [];
    private _cleanup = [];
    private _all = [];
    for "_i" from 0 to (_trials - 1) do {
        private _base = [900 + (_i mod 3) * 3000, 900 + floor (_i / 3) * 3000, 0];
        private _g = createGroup [west, true];
        private _ldr = _g createUnit ["B_Soldier_TL_F", _base vectorAdd [-10, 0, 0], [], 0, "NONE"];
        if (!_advance) then {_ldr disableAI "PATH"};
        private _u = _g createUnit ["B_Soldier_AR_F", _base vectorAdd [-6,0,0], [], 0, "NONE"];
        if (_advance) then {
            for "_member" from 1 to 4 do {
                private _friend = _g createUnit ["B_Soldier_F",_base vectorAdd [4 * _member - 6,0,0],[],0,"NONE"];
                _friend allowDamage false;
                _friend allowFleeing 0;
                _friend setDir 0;
                [_friend,_i] call BCB_watchTrialUnit;
                _all pushBack _friend;
                _cleanup pushBack _friend;
            };
        };
        _g setCombatMode "RED";
        _g setBehaviour "COMBAT";
        private _e = [east, _base vectorAdd [-9,180,0],"O_Soldier_TL_F"] call BCT_spawnUnit;
        _e disableAI "PATH";
        if (_advance) then {
            private _eg = group _e;
            for "_j" from 1 to 3 do {
                private _op = _eg createUnit [["O_Soldier_F","O_Soldier_AR_F"] select (_j == 1),_base vectorAdd [6 * _j - 9,180,0],[],0,"NONE"];
                _op allowDamage false;
                _op allowFleeing 0;
                _op disableAI "PATH";
                _op setDir 180;
                [_op,_i] call BCB_watchTrialUnit;
                _all pushBack _op;
                _cleanup pushBack _op;
            };
            {
                private _screen = createVehicle ["Land_CncBarrier_F", _base vectorAdd [_x,177,0], [], 0, "CAN_COLLIDE"];
                _screen setDir 0;
                _cleanup pushBack _screen;
            } forEach [-9,-3,3,9];
            _eg setCombatMode "YELLOW";
            _eg setBehaviour "COMBAT";
        } else {
            _e disableAI "FIREWEAPON";
            _e setUnitPos "UP";
        };
        {
            _x allowDamage false;
            _x allowFleeing 0;
            _x setDir ([0,180] select (_x==_e));
            [_x, _i] call BCB_watchTrialUnit;
            _all pushBack _x;
        } forEach [_ldr,_u,_e];
        _cleanup append [_u,_ldr,_g,_e,group _e];
        private _delta = [[8,22,0],[24,0,0],[5,-16,0],[8,22,0],[24,0,0],[5,-16,0],[8,0,0],[8,22,0],[24,0,0]] select _i;
        private _trig = ["request","incoming fire"] select (_i in [3,4,5,6]);
        private _p = _base vectorAdd _delta;
        if (!_advance && {_i in [7,8]}) then {
            private _wall = createVehicle ["Land_CncBarrier_F", _p vectorAdd [0,1.7,0], [], 0, "CAN_COLLIDE"];
            _wall setDir 0;
            _cleanup pushBack _wall;
        };
        if (_advance) then {
            _delta = [[8,22,0],[24,0,0],[5,-16,0],[8,22,0],[24,0,0],[5,-16,0],[4,0,0],[16,0,0],[0,-4,0]] select _i;
        };
        _cases pushBack [_u,_e,_p,_trig,_i,_delta];
    };
    { [[_x,8] call BCT_waitUnitInit,"unit initialized"] call BCT_assertTrue } forEach _all;

    {
        _x params ["_u","_e","","","_i"];

        {_x reveal [_e,[4,2] select _advance]} forEach units group _u;
        if (_advance) then { {_x reveal [leader _u,2]} forEach units group _e };
    } forEach _cases;
    private _pending = +_cases;
    private _start = time;
    private _last = time;
    waitUntil {
        sleep 0.05;
        _all call BCB_sampleTrialTargets;
        if (time - _start <= 29) then {
            _pending = _pending select {
                _x params ["_u","_e","_p","_trig","_i","_delta"];
                if (_advance) then {
                    private _actors = units group _u select {
                        ([_x] call bcombat_fnc_in_engine_attack) &&
                        {(_x distance2D ((expectedDestination _x) param [0,[0,0,0]]) > 20) && {(expectedDestination _x) param [1,""] == "LEADER PLANNED"} && {vectorMagnitude velocity _x > 1.0 || {time - _start > 22}}}
                    };
                    if (_actors isEqualTo []) then {_u = objNull} else {
                        _u = _actors select 0;
                        _x set [0,_u];

                        _p = getPosATL _u vectorAdd _delta;
                        _p set [2,0];
                        _x set [2,_p];
                        _cases set [_i,_x];
                    };
                };
                if (isNull _u || {!([_u] call bcombat_fnc_in_engine_attack)}) then {true} else {
                    private _meta = createHashMapFromArray [["threatASL",eyePos _e]];
                    private _cover = [_p,objNull,2,_meta];
                    _last = time;
                    !([_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,[_cover,_e,_trig]] call bcombat_fnc_task_set)
                }
            };
        };
        time - _start >= _window
    };

    {
        _x params ["_u","","_dest","","_id"];
        private _events = (_u getVariable ["bcombat_owner_log",[]]) select {(_x select 1) == "cover"};
        {diag_log format ["[PLAIN] %1",[_id,_x]]} forEach _events;
        private _requested = _events findIf {(_x select 2) == "requested"} >= 0;
        private _started = _events findIf {(_x select 2) == "moving"} >= 0;
        private _arrived = _events findIf {(_x select 2) in ["holding","arrived"]} >= 0;
        [_name,_id,[["requested",parseNumber _requested],["started",parseNumber _started],["arrived",parseNumber _arrived],["left",_u distance2D _dest]]] call BCB_emit;
    } forEach _cases;
    [_name] call BCB_endIsolationCheck;
    [_cleanup] call BCT_cleanup;
} forEach _scenarios;
bcombat_allow_direct_hop = _saved select 0;
bcombat_allow_halt_cover = _saved select 1;
bcombat_allow_initiative = _saved select 2;
bcombat_degradation_distance = _saved select 3;
bcombat_danger_max_distance = _saved select 4;
bcombat_allowed_sides = _saved select 5;
bcombat_allow_smoke_grenades = _saved select 6;
bcombat_cover_mode = _saved select 7;

bcombat_owner_log_size = _savedLogSize;
