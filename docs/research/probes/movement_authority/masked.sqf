// An order that the launch guard may never see. Pair each intervention with no cover task.
// Use the pre-contact STOP fixture, then issue inside the real scheduled launch probe.
if (_mode == "native") exitWith { false };
call compile preprocessFileLineNumbers "common.sqf";
call compile preprocessFileLineNumbers "fight.sqf";
call compile preprocessFileLineNumbers "branch.sqf";
call { private _case = "prior"; [false] call MA_fights };
bcombat_allow_direct_hop = true;
sleep 4;
[{
    MA_sites findIf { ([_x select 1,_x select 2] call MA_attackers) isEqualTo [] } < 0
},10,0.1] call BCT_waitUntil;
MA_insert = {
    params ["_u","_act"];
    (_u getVariable "MA_driver") params ["_id","_team","_west"];
    isNil {
        [_id,"insert",_u,_team] call MA_sample;
        switch (_act) do {
            case "move": { _u doMove _west };
            case "radioMove": { _u commandMove _west };
            case "stop": { doStop _u };
        };
        [_id,"immediate",_u,_team] call MA_sample;
    };
    sleep 0.2;
    [_id,"resume",_u,_team] call MA_sample;
};
MA_live = [];
call BCT_beginCoverLaunch;
isNil {
    {
        _x params ["_i","_team","_enemy"];
        private _index = (_i + 2 * (_cycles - 1)) mod 9;
        private _action = ["move","move","radioMove","radioMove","none","none","stop","stop","move"] select _index;
        private _cover = _index mod 2 == 1 || { _index == 8 };
        [_team,_enemy] call MA_isolated;
        private _ok = [_team,_enemy] call MA_attackers;
        if (_ok isEqualTo []) then {
            MA_rows pushBack ["miss",_i,_action,_cover];
            continue;
        };
        private _u = _ok select 0;
        private _p = getPosATL _u;
        private _goal = _p vectorAdd [-85,0,0];
        _u setVariable ["MA_driver",[_i,_team,_goal]];
        [_i,_u,_team] call MA_listen;
        [_i,"pre",_u,_team] call MA_sample;
        private _accepted = false;
        if (_cover) then {
            _accepted = [_u,"ordinary",_action,MA_insert] call BCT_submitCoverLaunch;
        } else {
            [_u,_action] spawn MA_insert;
        };
        MA_rows pushBack ["input",_i,_team find _u,_action,_cover,_p,_goal,_accepted,netId _enemy];
        MA_live pushBack [_i,_u,_team,_enemy];
    } forEach MA_sites;
};
MA_stride = 0;
MA_next = time;
MA_eh = addMissionEventHandler ["EachFrame",{
    if (time < MA_next) exitWith {};
    MA_next = time + MA_stride;
    {
        _x params ["_i","_u","_team","_enemy"];
        [_team,_enemy] call MA_isolated;
        [_i,"frame",_u,_team] call MA_sample;
    } forEach MA_live;
}];
sleep 3.5;
isNil {
    { [_x select 0,"withdraw",_x select 1,_x select 2] call MA_sample } forEach MA_live;
    { deleteVehicle (_x select 2) } forEach MA_sites;
};
call BCT_endCoverLaunch;
MA_stride = 0.1;
sleep 21;
removeMissionEventHandler ["EachFrame",MA_eh];
{
    _x params ["_i","_u","_team"];
    [_i,"end",_u,_team] call MA_sample;
    MA_rows pushBack ["result",_i,_u getVariable ["BCT_launchSeen",[]],[_u,"move"] call bcombat_fnc_owner_holds];
    { MA_rows pushBack ["owner",_i,_x] } forEach ([_u] call BCT_ownerEntries);
} forEach MA_live;
call MA_finish
