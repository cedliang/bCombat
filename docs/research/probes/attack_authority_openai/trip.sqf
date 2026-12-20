// A known destination per subject bypasses search only. Real task, travel and hand-back.
AA_cases params ["","_arm","_input"];
AA_arm = _arm;
bcombat_allowed_sides = [west];
bcombat_degradation_distance = -1;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
bcombat_allow_pursuit = false;
bcombat_allow_smoke_grenades = false;
bcombat_allow_direct_hop = _input!="native";
CD_blue = [];
CD_red = [];
CD_walls = [];
CD_rows = [];
CD_serial = 0;
CD_gone = false;
CD_live = false;
call compile preprocessFileLineNumbers "issues.sqf";
call compile preprocessFileLineNumbers "observe.sqf";
call compile preprocessFileLineNumbers "control.sqf";
private _clean = [];
private _lanes = [];
for "_i" from 0 to 7 do {
    private _slot = (_i + _cycles*3) mod 8;
    private _p = [700+3000*(_i mod 3),700+3000*floor (_i/3),0];
    private _g = createGroup [west,true];
    private _l = _g createUnit ["B_Soldier_F",_p vectorAdd [-6,4,0],[],0,"NONE"];
    private _u = _g createUnit ["B_Soldier_F",_p,[],0,"NONE"];
    private _e = (createGroup [east,true]) createUnit ["O_Soldier_F",_p vectorAdd [0,90,0],[],0,"NONE"];
    {_x allowDamage false; _x allowFleeing 0; _x setDir 0} forEach [_l,_u,_e];
    _e disableAI "MOVE";
    _e disableAI "FIREWEAPON";
    _e setUnitPos "UP";
    _l disableAI "PATH";
    _l disableAI "FIREWEAPON";
    _g setBehaviour "COMBAT";
    _g setCombatMode (["YELLOW","RED"] select (_slot<2));
    [_g] call AA_setup;
    CD_blue pushBack _u;
    CD_red pushBack _e;
    [_u] call CD_watch;
    [_e] call CD_watch;
    _clean append [_l,_u,_e];
    private _goal = _p vectorAdd [[18,8,20,8,7,7,7,7] select _slot,0,0];
    private _low = _slot in [5,7];
    private _at = _goal vectorAdd [0,1.65,([0,-0.28] select _low)];
    private _wall = createVehicle [["Land_CncWall4_F","Land_HBarrier_3_F"] select _low,_at,[],0,"CAN_COLLIDE"];
    _wall setDir 0;
    _wall setPosATL _at;
    CD_walls pushBack _wall;
    _lanes pushBack [_slot,_u,_e,_goal,_wall,_p];
};
{[[_x,6] call BCT_waitUnitInit,"trip initialized"] call BCT_assertTrue} forEach CD_blue;
["settings",_case,bcombat_allow_direct_hop,bcombat_allow_halt_cover,bcombat_allow_initiative,bcombat_allow_pursuit] call BCR_log;
CD_zero = time;
CD_live = true;
{
    _x params ["_slot","_u","_e","_goal","_wall","_p"];
    group _u reveal [_e,4];
    [_u,"lane",[_slot,_p,_goal,getPosATL _wall]] call CD_event;
} forEach _lanes;
private _stage = -1;
private _next = 0;
while {time-CD_zero<_window} do {
    isNil {
        private _t = time-CD_zero;
        private _s = {_t>=_x} count [10,10.65,19,21,27,32,37];
        call AA_tick;
        if (_stage!=_s) then {
            {
                _x params ["_slot","_u","_e","_goal","_wall","_p"];
                switch (_s) do {
                    case 1: {
                        [_u,"offer",[_goal],true] call CD_event;
                        private _ok = [_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,
                            [[_goal,_wall,2,createHashMap],_e,"request"]] call bcombat_fnc_task_set;
                        [_u,"result",[_ok]] call CD_event;
                    };
                    case 2: {
                        if (_slot in [2,3]) then {
                            [_u,"engage",[]] call CD_event;
                            group _u setCombatMode "RED";
                            _u setUnitCombatMode "RED";
                            _u doFire _e;
                        };
                    };
                    case 3: {
                        if (_slot>=4) then {
                            [_u,"engage",[]] call CD_event;
                            group _u setCombatMode "RED";
                            _u setUnitCombatMode "RED";
                            _u doFire _e;
                        };
                    };
                    case 4: {
                        if (_slot in [5,7]) then {
                            private _ok = [_u,"bcombat_fnc_task_fire",bcombat_task_prio_return_fire,[_e,1]] call bcombat_fnc_task_set;
                            [_u,"return",[_ok]] call CD_event;
                        };
                    };
                    case 5: {
                        if (_slot in [6,7]) then {
                            private _private = _p vectorAdd [-60,0,0];
                            [_u,"private",[_private]] call CD_event;
                            _u doMove _private;
                        };
                    };
                    case 6: {deleteVehicle _wall};
                    case 7: {_e allowDamage true; _e setDamage 1};
                };
            } forEach _lanes;
            _stage=_s;
        };
        if (_t>=_next) then {
            call CD_poll;
            _next=_next+.2;
        };
    };
    sleep .05;
};
call CD_poll;
CD_live = false;
[_clean] call BCT_cleanup;
{_x call BCR_log} forEach CD_rows;
["end",_case,_cycles,count CD_rows] call BCR_log;
true
