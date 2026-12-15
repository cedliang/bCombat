// No intervening mission command. Require an observed native leg or a stationary ATTACK.
// The light control keeps the same stimulation and outcome sample, without execution hooks.
if (_mode == "native") exitWith { false };
call compile preprocessFileLineNumbers "common.sqf";
call compile preprocessFileLineNumbers "fight.sqf";
private _far = _case == "march";
[false] call MA_fights;
MA_live = [];
MA_done = [];
if (!MA_light) then {
    MA_travel = bcombat_fnc_cover_travel;
    bcombat_fnc_cover_travel = {
        private _actor = _this select 0;
        private _i = _actor getVariable ["MA_trial",-1];
        if (_i >= 0) then {
            MA_rows pushBack ["issue",_i,time,diag_frameNo,canSuspend,currentCommand _actor,
                expectedDestination _actor,getPosATL _actor,velocity _actor,[_actor,"move"] call bcombat_fnc_owner_holds,
                _actor checkAIFeature "TARGET",_actor checkAIFeature "AUTOTARGET",getForcedSpeed _actor];
        };
        private _via = _this call MA_travel;
        if (_i >= 0) then {
            MA_rows pushBack ["issued",_i,time,diag_frameNo,_via,currentCommand _actor,expectedDestination _actor];
        };
        _via
    };
};
MA_next = time;
MA_eh = addMissionEventHandler ["EachFrame",{
    if (time < MA_next) exitWith {};
    MA_next = time + 0.09;
    {
        _x params ["_i","_u","_team","_enemy","_t"];
        if (time - _t > 21) then { continue };
        [_team,_enemy] call MA_isolated;
        if (MA_light) then {
            MA_rows pushBack ["position",_i,time,getPosATL _u,local _u,[_u] call bcombat_fnc_has_task];
        } else {
            [_i,"frame",_u,_team] call MA_sample;
            MA_rows pushBack ["own",_i,time,diag_frameNo,[_u] call bcombat_fnc_has_task,
                [_u,"move"] call bcombat_fnc_owner_holds,[_u] call bcombat_fnc_cover_moving];
        };
    } forEach MA_live;
}];
private _start = time;
private _last = [];
private _observed = [];
for "_i" from 0 to 8 do { _last pushBack [[],[],[],[]]; _observed pushBack [0,0,0] };
private _until = _start + 22;
waitUntil {
    sleep 0.1;
    isNil {
        {
            _x params ["_i","_team","_enemy"];
            if (_i in MA_done) then { continue };
            [_team,_enemy] call MA_isolated;
            private _count = _observed select _i;
            private _attackers = [_team,_enemy] call MA_attackers;
            {
                private _u = _x;
                private _j = _team find _u;
                private _memory = _last select _i;
                if !(_u in _attackers) then { _memory set [_j,[]]; continue };
                _count set [0,1];
                private _ep = expectedDestination _u;
                private _d = _u distance2D (_ep select 0);
                private _v = vectorMagnitude velocity _u;
                private _ok = (_ep select 1) == "LEADER PLANNED" && {
                    if (_far) then { _d > 30 && { _d < 1200 } && { _v > 1 } } else { _d < 8 && { _v < 0.3 } }
                };
                if (!_ok) then { _memory set [_j,[]]; continue };
                _count set [1,1];
                private _old = _memory select _j;
                if (_old isEqualTo []) then {
                    _memory set [_j,[time,getPosATL _u,_ep,_v]];
                    continue;
                };
                if (time - (_old select 0) < 0.5) then { continue };
                private _delta = _u distance2D (_old select 1);
                if (_delta < 0.5 && _far || { _delta > 0.3 && !_far }) then { _memory set [_j,[]]; continue };
                _count set [2,1];
                if ([_u] call bcombat_fnc_has_task || { [_u,"move"] call bcombat_fnc_owner_holds }) then { continue };
                private _p = getPosATL _u;
                private _goal = _p vectorAdd [[-16,16] select ((_i + _cycles) mod 2 == 0),-2,0];
                _goal set [2,0];
                _u setVariable ["MA_trial",_i];
                [_i,_u,_team] call MA_listen;
                [_i,"pre",_u,_team] call MA_sample;
                private _admit = [_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,
                    [[_goal,objNull,2,createHashMap],_enemy,"request"]] call bcombat_fnc_task_set;
                MA_rows pushBack ["input",_i,_j,time,_goal,_old,_admit,netId _enemy];
                MA_live pushBack [_i,_u,_team,_enemy,time];
                MA_done pushBack _i;
                break;
            } forEach (_team select [1]);
        } forEach MA_sites;
    };
    count MA_done == 9 || { time >= _until }
};
{ if !(_forEachIndex in MA_done) then { MA_rows pushBack ["miss",_forEachIndex,_x] } } forEach _observed;
if (MA_live isNotEqualTo []) then {
    private _end = ((MA_live select -1) select 4) + 21;
    waitUntil { sleep 0.2; time > _end };
};
removeMissionEventHandler ["EachFrame",MA_eh];
if (!MA_light) then { bcombat_fnc_cover_travel = MA_travel };
{
    _x params ["_i","_u","_team","_enemy","_t"];
    [_i,"end",_u,_team] call MA_sample;
    {
        if ((_x select 0) >= _t) then { MA_rows pushBack ["owner",_i,_x] };
    } forEach ([_u] call BCT_ownerEntries);
} forEach MA_live;
{ deleteVehicle (_x select 2) } forEach MA_sites;
call MA_finish
