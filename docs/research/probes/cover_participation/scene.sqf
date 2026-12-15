CP_case = _case;
CP_window = _window;
CP_design = (call compile preprocessFileLineNumbers "params.sqf") select 6;
CP_lanes = [];
CP_men = [];
CP_walls = [];
CP_live = false;
CP_serial = 0;
private _initial = bcombat_allow_initiative;
if (CP_case=="quiet") then { bcombat_allow_initiative = false };
CP_rows pushBack ["active",bcombat_allow_initiative];
CP_index = 0;
call compile preprocessFileLineNumbers "observer.sqf";
call compile preprocessFileLineNumbers "opportunities.sqf";
call compile preprocessFileLineNumbers "compare.sqf";
call compile preprocessFileLineNumbers "lateral.sqf";
CP_wall = {
    params ["_id","_base","_plan"];
    _plan params ["","_model","","","","_position","_dir","_tilt"];
    if (_model=="") exitWith { objNull };
    private _at = _base vectorAdd _position;
    private _wall = createVehicle [_model,ASLToATL _at,[],0,"CAN_COLLIDE"];
    _wall setDir _dir;
    if (_tilt != 0) then { _wall setVectorDirAndUp [[0,1,0],[sin _tilt,0,cos _tilt]] };
    _wall setPosASL _at;
    CP_walls pushBack _wall;
    CP_rows pushBack ["obstacle",_id,typeOf _wall,getPosASL _wall vectorDiff _base,
        getDir _wall,(_wall buildingPos 0) select 0 != 0,vectorUp _wall];
    _wall
};
{
    _x params ["_name","_model","_point","_pose","_mode","_position","_dir","_tilt","_enemy","_start"];
    private _base = [1150+3050*(_forEachIndex mod 3),1150+3050*floor(_forEachIndex/3),0];
    private _wall = if (CP_case=="cold") then { [_forEachIndex,ATLToASL _base,_x] call CP_wall } else {objNull};
    private _u = [west,_base vectorAdd _start] call BCT_spawnUnit;
    private _e = [east,_base vectorAdd _enemy] call BCT_spawnUnit;
    {
        [_x] call BCB_prepPassive;
        _x disableAI "PATH";
    } forEach [_u,_e];
    _u setPosATL (_base vectorAdd _start);
    _e setPosATL (_base vectorAdd _enemy);
    _u setDir 0;
    _e setDir 180;
    _u setUnitPos _pose;
    _e setUnitPos "UP";
    [_u,_forEachIndex,false] call CP_watch;
    [_e,_forEachIndex,true] call CP_watch;
    CP_men append [_u,_e];
    CP_lanes pushBack [_u,_e,_wall,ATLToASL _base,_x];
} forEach CP_design;
{ [[_x,8] call BCT_waitUnitInit,"actor init"] call BCT_assertTrue } forEach CP_men;

// Only the cold arm starts with the obstacle. Nobody may fire or move yet.
// Hold the clock fixed even when a soldier never makes personal contact.
sleep 3;
{ [group (_x select 0)] call bcombat_fnc_group_halt_state } forEach CP_lanes;
sleep 5;
isNil {
    CP_zero = time;
    {
        _x params ["_u","_e","_wall","_base","_plan"];
        CP_rows pushBack ["start",_forEachIndex,_plan,_base,[_u,_base] call CP_state,
            [_u,_e,_wall,_base] call CP_view];
        if (CP_case != "cold") then {
            _x set [2,[_forEachIndex,_base,_plan] call CP_wall];
        };
    } forEach CP_lanes;
    CP_live = true;
    CP_rows pushBack ["clock",time,diag_frameNo];
    {
        _x params ["_u","_e","_wall","_base","_plan"];
        if (_plan select 4 != "blue") then {
            (group _u) setCombatMode "YELLOW";
            _u setUnitCombatMode "YELLOW";
        };
        [_forEachIndex,_u,_wall,_base,_plan] call CP_start;
        if (CP_case=="duel") then {
            (group _e) setCombatMode "YELLOW";
            _e setUnitCombatMode "YELLOW";
        };
    } forEach CP_lanes;
    CP_period = [0.1,1] select CP_light;
    call CP_poll;
    CP_handle = addMissionEventHandler ["EachFrame",{
        private _t = time - CP_zero;
        [_t] call CP_changes;
        if (_t < CP_window && { _t >= CP_index * CP_period }) then { call CP_poll };
    }];
};
waitUntil { time - CP_zero >= CP_window };
isNil {
    removeMissionEventHandler ["EachFrame",CP_handle];
    CP_live = false;
    bcombat_fnc_owner_log = CP_originalOwner;
    bcombat_fnc_initiative_try = CP_originalInitiative;
    bcombat_fnc_hop_start = CP_originalHop;
    {
        _x params ["_u","_e","_wall","_base"];
        CP_rows pushBack ["finish",_forEachIndex,time-CP_zero,[_u,_base] call CP_state,
            [_u,_e,_wall,_base] call CP_view];
        CP_rows pushBack ["history",_forEachIndex,+(_u getVariable ["bcombat_owner_log",[]])];
    } forEach CP_lanes;
    CP_rows pushBack ["close",time-CP_zero,CP_index,CP_serial];
};
bcombat_allow_initiative = _initial;
[CP_men+CP_walls] call BCT_cleanup;
true
