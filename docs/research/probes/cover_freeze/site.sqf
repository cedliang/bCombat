// Only the planned position and move length survived from this earlier Altis example.
// Approach the same point one at a time. No enemy or mission props. Only room loads bCombat.
private _room = _case == "room";
if (_native == _room || { worldName != "Altis" }) exitWith { false };
if (_room) then {
    bcombat_allowed_sides = [west];
    call compile preprocessFileLineNumbers "variants.sqf";
    ["settings",bcombat_allow_direct_hop,bcombat_allow_cover,bcombat_degradation_distance] call BCR_log;
};
private _goal = [14118.5,18624.2,0.766451];
if (!_room && { _cycles mod 2 == 0 }) then { _goal set [2,0] };
["world",worldName,0] call BCR_log;
["landmark",_goal,surfaceIsWater _goal,isOnRoad _goal,getTerrainHeightASL _goal] call BCR_log;
private _nearest = [];
private _distance = 100000;
private _house = objNull;
{
    if (_x isKindOf "House") then {
        private _object = _x;
        {
            private _d = _x distance [14118.5,18624.2,0.766451];
            ["slot",_forEachIndex,_x,_d] call BCR_log;
            if (_d < _distance) then { _nearest = _x; _distance = _d; _house = _object };
        } forEach (_x buildingPos -1);
    };
    ["near",typeOf _x,(getModelInfo _x) param [0,""],getPosATL _x,_goal distance2D _x] call BCR_log;
} forEach nearestTerrainObjects [_goal,[],10,true];
if (_room || { _cycles in [5,6] }) then {
    [_distance < 0.2,"recorded point matches a house position"] call BCT_assertTrue;
    if (_nearest isNotEqualTo []) then { _goal = _nearest };
};
["actual",_goal] call BCR_log;
private _rows = [];
for "_i" from 0 to 7 do {
    private _angle = _i * 45;
    private _start = [_goal select 0,_goal select 1,0] vectorAdd [15 * sin _angle,15 * cos _angle,0];
    private _u = [west,_start] call BCT_spawnUnit;
    _u setPosATL _start;
    _u setDir (_u getDir _goal);
    (group _u) setBehaviour "COMBAT";
    if (_room) then {
        [[_u,8] call BCT_waitUnitInit,"subject init"] call BCT_assertTrue;
        _u setVariable ["BCR_arm",["hit","lightEventHit"] select (_cycles == 2)];
        _u setVariable ["BCR_checks",[]];
        _u setVariable ["bcombat_owner_log",[]];
    } else {
        _u disableAI "TARGET";
        _u disableAI "AUTOTARGET";
        _u doWatch objNull;
    };
    sleep 1;
    _u setVariable ["BCR_site",[_i,_goal,time]];
    _u setVariable ["BCR_result",[]];
    _u setVariable ["BCR_path",_u getVariable "BCR_result"];
    _u addEventHandler ["PathCalculated",{
        params ["_u","_path"];
        (_u getVariable "BCR_site") params ["_i","_goal","_t"];
        private _d = if (_path isEqualTo []) then { -1 } else { (_path select -1) distance2D _goal };
        (_u getVariable "BCR_result") pushBack ["route",_i,time-_t,count _path,_d];
    }];
    private _p = ATLToASL _start vectorAdd [0,0,1];
    private _q = ATLToASL [_goal select 0,_goal select 1,1];
    private _solid = lineIntersectsSurfaces [_p,_q,_u,objNull,true,1,"GEOM","NONE"];
    _rows pushBack ["start",_i,_start,getPosATL _u,_u distance2D _start,_u distance2D _goal,
        count _solid,alive _u,local _u,currentCommand _u,behaviour _u];
    if (_cycles == 6) then {
        _u setCombatBehaviour "CARELESS";
        _u addEventHandler ["PathCalculated",{
            params ["_u"];
            _u removeEventHandler ["PathCalculated",_thisEventHandler];
            if (isNil { _u getVariable "BCR_back" }) then {
                _u setVariable ["BCR_back",[time,"callback"]];
                _u setCombatBehaviour "COMBAT";
            };
        }];
    };
    private _runTrace = _room && { _i == 0 };
    private _trace = scriptNull;
    if (_runTrace) then {
        missionNamespace setVariable ["U",_u];
        _trace = call compile preprocessFileLineNumbers "trace.sqf";
        missionNamespace setVariable ["U",nil];
        sleep 0.1;
    };
    private _origin = time;
    if (_room) then {
        private _move = [[_goal,_house,1,createHashMap],objNull,"hit"];
        private _yes = [_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,_move] call bcombat_fnc_task_set;
        [_yes,"building move admitted"] call BCT_assertTrue;
    } else {
        _u doMove _goal;
        _u forceSpeed 20;
    };
    private _t = 0;
    while { time - _origin < _window } do {
        if (_cycles == 6 && { time - _origin >= 1 } && { isNil { _u getVariable "BCR_back" } }) then {
            _u setVariable ["BCR_back",[time,"limit"]];
            _u setCombatBehaviour "COMBAT";
        };
        if (time - _origin >= _t * 0.1) then {
            if (_room) then { [_u] call BCR_release };
            private _ed = expectedDestination _u;
            _rows pushBack ["feet",_i,time - _origin,_u distance2D _goal,getPosATL _u,
                currentCommand _u,getUnitState _u,_ed param [1,""],(_ed param [0,[0,0,0]]) distance2D _goal,
                vectorMagnitude velocity _u,stance _u,getDir _u];
            _t = _t + 1;
        };
        sleep 0.01;
    };
    if (_runTrace) then {
        [_trace isEqualType scriptNull && { scriptDone _trace },"building trace complete"] call BCT_assertTrue;
    };
    _rows append (_u getVariable "BCR_result");
    if (_room) then {
        [_u,true] call BCR_release;
        { _rows pushBack ["history",_i,_origin,_x] } forEach (_u getVariable "bcombat_owner_log");
        { _rows pushBack ["control",_i,_origin,_x] } forEach (_u getVariable "BCR_checks");
    };
    if (_cycles == 6) then {
        (_u getVariable "BCR_back") params ["_back","_method"];
        _rows pushBack ["restored",_i,_back - _origin,_method,behaviour _u];
    };
    _rows pushBack ["finish",_i,_t,alive _u,local _u];
    [_u] call BCT_cleanup;
    sleep 0.25;
};
{ _x call BCR_log } forEach _rows;
if (_room) then {
    bcombat_fnc_hop_probe = BCR_originalHop;
    bcombat_fnc_cover_travel = BCR_originalTravel;
};
["done",_case,count _rows] call BCR_log;
true
