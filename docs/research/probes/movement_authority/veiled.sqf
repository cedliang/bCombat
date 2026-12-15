// Test a moving ATTACK with a known earlier STOP. Never add a new order to the untreated arm.
// Calibration's three panels behind a sight screen yielded distant self-led plans after a pre-contact Stop.
call compile preprocessFileLineNumbers "common.sqf";
call compile preprocessFileLineNumbers "fight.sqf";
private _screens = [];
for "_i" from 0 to 8 do {
    private _base = [950 + 3000 * (_i mod 3),1000 + 3000 * floor (_i/3),0];
    {
        private _p = _base vectorAdd [4 + _x,426,0];
        _screens pushBack (createVehicle ["Land_CncWall4_F",_p,[],0,"CAN_COLLIDE"]);
    } forEach [-4,0,4];
};
call { private _case = "prior"; [true] call MA_fights };
MA_actors append _screens;
{ MA_rows pushBack ["screen",_forEachIndex,getPosATL _x] } forEach _screens;
private _last = [];
for "_i" from 0 to 8 do { _last pushBack [[],[],[],[]] };
private _live = [];
private _done = [];
private _deadline = time + 22;
waitUntil {
    sleep 0.09;
    isNil {
        {
            _x params ["_i","_u","_team","_enemy","_t","_gone"];
            if (time - _t > 38) then { continue };
            [_team,_enemy] call MA_isolated;
            [_i,"frame",_u,_team] call MA_sample;
            if (!_gone && { time - _t >= 21 }) then {
                [_i,"withdraw",_u,_team] call MA_sample;
                deleteVehicle _enemy;
                _x set [5,true];
            };
        } forEach _live;
        if (time < _deadline) then {
            {
                _x params ["_i","_team","_enemy"];
                if (_i in _done) then { continue };
                [_team,_enemy] call MA_isolated;
                private _eligible = [_team,_enemy] call MA_attackers;
                private _memory = _last select _i;
                {
                    private _u = _x;
                    private _j = _team find _u;
                    private _plan = expectedDestination _u;
                    private _speed = vectorMagnitude velocity _u;
                    private _d = _u distance2D (_plan select 0);
                    if (!(_u in _eligible) || { _plan select 1 != "LEADER PLANNED" } ||
                        { _d <= 30 || _d >= 1200 || _speed <= 1 }) then { _memory set [_j,[]]; continue };
                    private _old = _memory select _j;
                    private _p = getPosATL _u;
                    if (_old isEqualTo []) then { _memory set [_j,[time,_p,_plan,_speed]]; continue };
                    if (time - (_old select 0) < 0.5) then { continue };
                    if (_p distance2D (_old select 1) < 0.5) then { _memory set [_j,[]]; continue };
                    if (MA_loaded && { [_u] call bcombat_fnc_has_task || { [_u,"move"] call bcombat_fnc_owner_holds } })
                        then { continue };
                    private _spot = _p vectorAdd [[-16,16] select ((_i + _cycles) mod 2 == 0),-2,0];
                    _spot set [2,0];
                    private _offer = MA_loaded && { (_i + _cycles) mod 3 != 0 };
                    [_i,_u,_team] call MA_listen;
                    [_i,"pre",_u,_team] call MA_sample;
                    private _accepted = false;
                    if (_offer) then {
                        _accepted = [_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,
                            [[_spot,objNull,2,createHashMap],_enemy,"request"]] call bcombat_fnc_task_set;
                    };
                    MA_rows pushBack ["input",_i,_j,time,_spot,_old,_offer,_accepted,netId _enemy];
                    _live pushBack [_i,_u,_team,_enemy,time,false];
                    _done pushBack _i;
                    break;
                } forEach (_team select [1]);
            } forEach MA_sites;
        };
    };
    (count _done == 9 || { time >= _deadline }) && {
        _live isEqualTo [] || { time - ((_live select -1) select 4) > 38 }
    }
};
{
    _x params ["_i","_u","_team"];
    [_i,"end",_u,_team] call MA_sample;
    if (MA_loaded) then {
        { MA_rows pushBack ["owner",_i,_x] } forEach ([_u] call BCT_ownerEntries);
    };
} forEach _live;
{
    if !(_forEachIndex in _done) then {
        MA_rows pushBack ["miss",_forEachIndex];
        deleteVehicle (_x select 2);
    };
} forEach MA_sites;
call MA_finish
