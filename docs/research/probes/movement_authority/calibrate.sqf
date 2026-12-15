// Find native ATTACK with and without an existing distant leg. Never supply the leg.
call compile preprocessFileLineNumbers "common.sqf";
call compile preprocessFileLineNumbers "fight.sqf";
[false] call MA_fights;
private _start = time;
waitUntil {
    sleep 0.2;
    {
        _x params ["_i","_team","_enemy","_base","_dist"];
        [_team,_enemy] call MA_isolated;
        MA_rows pushBack ["cal",_i,time-_start,_team apply {
            private _p = expectedDestination _x;
            [currentCommand _x,(_p select 1),_x distance2D (_p select 0),vectorMagnitude velocity _x,
                _x distance2D _base,_team find (formLeader _x),assignedTarget _x == _enemy,
                getAttackTarget _x == _enemy,[_x,"VIEW",_enemy] checkVisibility [eyePos _x,eyePos _enemy]]
        }];
    } forEach MA_sites;
    time - _start > 23
};
{ deleteVehicle (_x select 2) } forEach MA_sites;
call MA_finish
