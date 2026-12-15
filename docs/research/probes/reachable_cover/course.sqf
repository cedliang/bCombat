// Same source, neutral setup, 3 s settling period, wall model and spacing as turnCourse.
private _obstacles = _case == "obstruction";
if (_obstacles) then { call compile preprocessFileLineNumbers "blockers.sqf" };
private _all = [];
private _actors = [];
private _lanes = [];
private _sites = call compile preprocessFileLineNumbers "sites.sqf";
private _fire = compile preprocessFileLineNumbers "stream.sqf";
{
    private _id = _forEachIndex;
    _x params ["_pair","_arm","_type","_along","_offset","_facing","_degrees"];
    private _start = [1000 + (_id mod 3) * 3050,1000 + floor (_id / 3) * 3050,0];
    if (_world == "Altis") then { _start = _sites select _id };
    private _goal = _start vectorAdd [_sign * 14,0,0];
    private _bearing = _sign * _degrees;
    private _source = _start vectorAdd [15 * sin _bearing,15 * cos _bearing,0];
    private _screen = createVehicle ["Land_CncWall4_F",_goal vectorAdd [0,1.45,0],[],0,"CAN_COLLIDE"];
    _screen setDir 0;
    private _p = _start vectorAdd [_sign * _along,_offset,0];
    private _wall = createVehicle [_type,_p,[],0,"CAN_COLLIDE"];
    _wall setDir _facing;
    _wall setPosATL _p;
    private _u = [west,_start,"B_Soldier_F"] call BCT_spawnUnit;
    private _s = [east,_source,"O_Soldier_AR_F"] call BCT_spawnUnit;
    _s setCaptive true;
    _u setPosATL _start;
    _s setPosATL _source;
    _u setDir (180 - 90 * _sign);
    (group _u) setBehaviour "AWARE";
    (group _u) setCombatMode "YELLOW";
    {
        _x allowDamage false;
        _x allowFleeing 0;
        [_x,_id] call BCB_watchTrialUnit;
        _x setVariable ["RC_shots",[]];
        _x addEventHandler ["FiredMan",{
            params ["_who","_what"];
            (_who getVariable "RC_shots") pushBack [time,_what == "Throw"];
        }];
    } forEach [_u,_s];
    { _s disableAI _x } forEach ["MOVE","PATH","TARGET","AUTOTARGET","AUTOCOMBAT"];
    _s setUnitPos "UP";
    (group _s) setBehaviour "COMBAT";
    (group _s) setCombatMode "BLUE";
    private _aim = _start vectorAdd [0,0,1];
    _s setDir (_s getDir _aim);
    _s doWatch _aim;
    if (_obstacles) then { [_x select 7,_sign,_start,_id,_u,_actors,_all] call RC_place };
    _u setVariable ["RC_pass",[]];
    _u addEventHandler ["Suppressed",{ ((_this select 0) getVariable "RC_pass") pushBack [time,_this select 1] }];
    _u addEventHandler ["Hit",{ RC_rows pushBack ["hit",(_this select 0) getVariable "RC_id",time,_this select 2] }];
    _u addEventHandler ["PathCalculated",{
        params ["_u","_path"];
        private _p = getPosATL _u;
        private _len = 0;
        { _len = _len + (_p distance2D _x); _p = _x } forEach _path;
        RC_rows pushBack ["path",_u getVariable "RC_id",time,count _path,_len,_p vectorDiff (_u getVariable "RC_origin")];
    }];
    _u setVariable ["RC_origin",_start];
    _u setVariable ["RC_source",_s];
    _u setVariable ["RC_arm",(_arm splitString "_") select 0];
    _u setVariable ["RC_id",_id];
    _u setVariable ["BCR_block",_wall];
    _lanes pushBack [_u,_s,_goal,_arm,11,_start,_id,_x];
    _actors append [_u,_s];
    _all append [_screen,_wall,_u,_s];
} forEach _design;
{ [[_x select 0,8] call BCT_waitUnitInit,"subject init"] call BCT_assertTrue } forEach _lanes;
sleep 3;
{
    _x params ["_u","_s","_goal","_arm","","_start","_id","_layout"];
    private _wall = _u getVariable "BCR_block";
    private _p = getPosASL _wall;
    private _isWall = {
        params ["_a","_b"];
        private _hits = lineIntersectsSurfaces [_a,_b,_s,_u,true,1,"GEOM"];
        _hits findIf { _x select 2 == _wall || { _x select 3 == _wall } } >= 0
    };
    private _width = [-1.5,0,1.5] apply { [_p vectorAdd [-2,_x,1],_p vectorAdd [2,_x,1]] call _isWall };
    private _across = [AGLToASL (_start vectorAdd [0,0,1]),AGLToASL (_goal vectorAdd [0,0,1])] call _isWall;
    private _atGoal = (lineIntersectsSurfaces [eyePos _s,AGLToASL (_goal vectorAdd [0,0,1]),_s,_u,true,1,"FIRE","GEOM"]) isNotEqualTo [];
    private _ready = _u distance2D _start < 0.25 && { vectorMagnitude velocity _u < 0.3 }
        && { _u checkAIFeature "MOVE" && { _u checkAIFeature "PATH" } }
        && { (_s getVariable "RC_shots") isEqualTo [] && { (_u getVariable "RC_shots") isEqualTo [] } }
        && { [_u,_s] call BCB_isExposed && { _atGoal } } && { local _u && { local _s } }
        && { captive _s && { !isDamageAllowed _u } };
    RC_rows pushBack ["lane",_id,_layout,_start,typeOf _wall,(getPosATL _wall) vectorDiff _start,getDir _wall,
        (getPosATL _s) vectorDiff _start,_width,_across,_ready,boundingBoxReal [_wall,"Geometry"],
        stance _u,behaviour _u,currentCommand _u,_u knowsAbout _s];
    [_ready && { _across } && { !(false in _width) },format ["initial geometry %1",_id]] call BCT_assertTrue;
} forEach _lanes;
call compile preprocessFileLineNumbers "sweep.sqf";
if (_obstacles) then { call RC_extraStart };
RC_frame = {
    RC_clock params ["_zero","_window","_lanes","_actors","_tick","_last","_gap","_fire"];
    private _t = time - _zero;
    if (_t >= _window) exitWith {};
    RC_clock set [5,time];
    RC_clock set [6,_gap max (time - _last)];
    if (_t < 0.1 * _tick) exitWith {};
    private _stamp = diag_tickTime;
    {
        _x params ["_u","_s","_goal","_arm","_burst","_start","_id"];
        if (_tick == 0) then {
            _s setCaptive false;
            _u reveal [_s,4];
            RC_rows pushBack ["known",_id,time,_u knowsAbout _s,captive _s,bcombat_allow_direct_hop];
        };
        if (_t < _burst) then { call _fire };
        private _p = getPosATL _u vectorDiff _start;
        private _ed = expectedDestination _u;
        private _exposed = [_u,_s] call BCB_isExposed;
        if (!isNil "RC_sensors") then {
            private _h = [1,0.35] select (stance _u == "PRONE");
            private _hits = lineIntersectsSurfaces [eyePos _s,getPosASL _u vectorAdd [0,0,_h],_u,_s,true,-1,"FIRE","GEOM"];
            private _solid = _hits findIf { !((_x select 2) isKindOf "CAManBase") && { !((_x select 3) isKindOf "CAManBase") } } >= 0;
            RC_rows pushBack ["nonperson",_id,_tick,_solid];
        };
        RC_rows pushBack ["sample",_id,_t,_p,vectorMagnitude velocity _u,getDir _u,stance _u,currentCommand _u,
            _exposed,[_u] call bcombat_fnc_cover_moving,[_u] call bcombat_fnc_hop_active,
            count (_u getVariable "RC_shots"),alive _u,alive _s,_u knowsAbout _s,
            _ed param [1,""],(_ed param [0,_start]) vectorDiff _start,_u getVariable ["bcombat_suppression_level",0],
            [_u,"move"] call bcombat_fnc_owner_holds,diag_frameNo];
    } forEach _lanes;
    _actors call BCB_sampleTrialTargets;
    RC_rows pushBack ["tick",_tick,_t,diag_frameNo,(diag_tickTime - _stamp)*1000];
    RC_clock set [4,_tick + 1];
};
isNil {
    RC_clock = [time,_window,_lanes,_actors,0,time,0,_fire];
    call RC_frame;
    RC_frameId = addMissionEventHandler ["EachFrame",RC_frame];
};
waitUntil { time - (RC_clock select 0) >= _window };
isNil {
    removeMissionEventHandler ["EachFrame",RC_frameId];
    removeMissionEventHandler ["EachFrame",BCR_sweepId];
    if (_obstacles) then { call RC_extraEnd };
    RC_rows append BCR_sweeps;
    RC_clock params ["_zero","","","","_ticks","_last","_gap"];
    RC_rows pushBack ["clock",_zero,_ticks,_last - _zero,_gap,time - _zero,_sign];
    { RC_rows pushBack (["steps",_x select 2] + (_x select [6,4]) + [(_x select 10)-_zero,_x select 11]) } forEach BCR_tracks;
    {
        _x params ["_u","_s","","","","","_id"];
        private _shots = _s getVariable "RC_shots";
        private _events = _u getVariable "RC_pass";
        private _responses = _u getVariable "RC_shots";
        RC_rows pushBack ["finish",_id,alive _u,alive _s,local _u,local _s,count _shots,count _events,count _responses,
            _u getVariable ["RC_count",0],currentCommand _u,[_u,"move"] call bcombat_fnc_owner_holds];
        { RC_rows pushBack ["source",_id,_x select 0] } forEach _shots;
        { RC_rows pushBack ["cue",_id,_x select 0,_x select 1] } forEach _events;
        { RC_rows pushBack ["response",_id,_x select 0,_x select 1] } forEach _responses;
    } forEach _lanes;
};
[_all] call BCT_cleanup;
true
