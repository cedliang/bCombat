// Real adapter and task admission in one simultaneous burst. No forced destination.
// One mission with a single initial order is a distinct control for continuing it.
private _savedHalt = bcombat_allow_halt_cover;
bcombat_allow_halt_cover = false;
private _town = _case == "townBurst";
private _grouped = _case in ["group","groupReverse","groupWide"];
private _smokeFixture = _case in ["smokeEmpty","smokeTurn"];
private _controlled = _case == "controls";
private _sites = call compile preprocessFileLineNumbers "sites_town.sqf";
private _all = [];
private _actors = [];
private _add = {
    params ["_centre","_angle"];
    private _wall = createVehicle ["Land_CncWall4_F",_centre,[],0,"CAN_COLLIDE"];
    _wall setDir _angle;
    _wall setPosATL _centre;
    _all pushBack _wall;
    _wall
};
RC_subjects = [];
RC_fires = 0;
{
    _x params ["_site","_arm","_kind","_flip","_alternate"];
    private _base = [1200+3100*(_site mod 2),1200+3100*floor(_site/2),0];
    private _source = _base vectorAdd [0,15,0];
    private _goal = _base vectorAdd [7*_flip,0,0];
    private _barrier = objNull;
    if (_smokeFixture) then {
        _source = _base vectorAdd [-60*_flip,104,0];
        if (_case == "smokeTurn") then {
            _barrier = [_base vectorAdd [6*_flip,0,0],[90,270] select (_alternate == 1)] call _add;
        };
        _goal = [];
    } else {
        if (_town) then {
            ((_sites select _site) select _alternate) params ["_road","_other"];
            _base = _road;
            _source = _other;
            _goal = [];
        } else {
            if (_kind in ["straight","continue","locked","stop"]) then {
                [_goal vectorAdd [0,1.45,0],0] call _add;
            } else {
                _barrier = [_base vectorAdd [6*_flip,0,0],[90,270] select (_alternate == 1)] call _add;
                if (_kind == "stay") then { [_base vectorAdd [0,1.2,0],0] call _add };
                if (_grouped) then { [_base vectorAdd [14*_flip,1.45,0],0] call _add };
            };
        };
    };
    if (_case in ["groupReverse","groupWide"]) then {
        private _other = _all select -1;
        RC_rows pushBack ["laneObjects",_site,(getPosATL _barrier) vectorDiff _base,getDir _barrier,
            (getPosATL _other) vectorDiff _base,getDir _other,typeOf _other];
    };
    private _s = [east,_source] call BCT_spawnUnit;
    _s setPosATL _source;
    [_s] call BCB_prepUnarmed;
    _s disableAI "ALL";
    [_s,_site] call BCB_watchTrialUnit;
    _actors pushBack _s;
    _all pushBack _s;
    private _grp = createGroup [west,true];
    {
        private _start = _base vectorAdd [0,_x,0];
        private _u = _grp createUnit ["B_Soldier_F",_start,[],0,"CAN_COLLIDE"];
        private _id = count RC_subjects;
        [_u,_site] call BCB_watchTrialUnit;
        [_u] call BCB_prepPassive;
        _u forceSpeed 0;
        _u setPosATL _start;
        _u setDir (_u getDir _s);
        _u setUnitPos (["MIDDLE","UP"] select _smokeFixture);
        if (_smokeFixture) then {
            // Scripted smoke load from benchmark.
        };
        _u addEventHandler ["FiredMan",{
            params ["_u","_what","","","_ammo"];
            if (_what == "Throw" && { _ammo isKindOf "SmokeShell" }) then {
                RC_rows pushBack ["smokeReleased",_u getVariable "RC_id",time];
            } else { RC_fires = RC_fires + 1 };
        }];
        _u setVariable ["RC_id",_id];
        _u setVariable ["RC_arm",_arm];
        _u setVariable ["RC_origin",_start];
        _u setVariable ["RC_source",_s];
        _actors pushBack _u;
        _all pushBack _u;
        RC_subjects pushBack [_u,_s,_start,_site,_arm,_kind,_forEachIndex,_goal,_barrier];
    } forEach (if (_case == "groupWide") then { [0,-3.5,3.5] } else { [[0],[0,-2.45,2.45]] select _grouped });
} forEach _design;
{ [[_x select 0,8] call BCT_waitUnitInit,"subject init"] call BCT_assertTrue } forEach RC_subjects;
sleep 0.6;
{ (_x select 0) reveal [_x select 1,4] } forEach RC_subjects;
sleep 1.55;
{ (_x select 0) setPosATL (_x select 2) } forEach RC_subjects;
sleep 0.25;
if (_controlled) then {
    {
        _x params ["_u","","","","","_kind","","_goal"];
        if (_kind == "continue") then { _u forceSpeed -1; _u doMove _goal };
        if (_kind == "stop") then { doStop _u };
        if (_kind == "locked") then { _u disableAI "PATH" };
    } forEach RC_subjects;
    sleep 0.3;
};
RC_people = _actors;
RC_readBody = {
    params ["_u","_s"];
    private _h = [1,0.35] select (stance _u == "PRONE");
    private _hits = lineIntersectsSurfaces [eyePos _s,getPosASL _u vectorAdd [0,0,_h],_u,_s,true,-1,"FIRE","GEOM"];
    _hits findIf { !((_x select 2) isKindOf "CAManBase") && { !((_x select 3) isKindOf "CAManBase") } } >= 0
};
RC_seen = {
    private _elapsed = time - RC_zero;
    if (_elapsed >= RC_limit) exitWith {};
    {
        _x params ["_u","_s","_start","_site","_arm","_kind","_role","_goal","_wall"];
        private _last = _u getVariable ["RC_last",getPosASL _u];
        private _now = getPosASL _u;
        private _near = _u getVariable ["RC_near",100];
        { if (_x != _u) then { _near = _near min (_u distance2D _x) } } forEach units group _u;
        _u setVariable ["RC_near",_near];
        _u setVariable ["RC_last",_now];
        if (!isNull _wall && { _u distance2D _wall < 5 } && { _last distance2D _now > .001 }) then {
            private _a = _last vectorAdd [0,0,1];
            private _b = _now vectorAdd [0,0,1];
            private _clip = {
                params ["_a","_b"];
                (lineIntersectsSurfaces [_a,_b,_u,objNull,true,-1,"GEOM","NONE"]) findIf {
                    _x select 2 == _wall || { _x select 3 == _wall }
                } >= 0
            };
            if ([_a,_b] call _clip || { [_b,_a] call _clip }) then {
                RC_rows pushBack ["contact",_forEachIndex,_elapsed,diag_frameNo,[_u] call bcombat_fnc_hop_active];
            };
        };
        if (_elapsed < .1*RC_tick) then { continue };
        if (_elapsed >= 14 && { RC_limit > 20 } && { !captive _s }) then { _s setCaptive true };
        private _ed = expectedDestination _u;
        private _slot = formationPosition _u;
        RC_rows pushBack ["feet",_forEachIndex,_elapsed,getPosATL _u vectorDiff _start,vectorMagnitude velocity _u,
            [_u,_s] call RC_readBody,[_u] call bcombat_fnc_cover_moving,[_u,"move"] call bcombat_fnc_owner_holds,
            [_u] call bcombat_fnc_hop_active,currentCommand _u,_ed param [1,""],(_ed param [0,_start]) vectorDiff _start,
            _u checkAIFeature "PATH",if (_goal isEqualTo []) then { -1 } else { _u distance2D _goal },
            if (count _slot<2) then { -1 } else { _u distance2D _slot },local _u,alive _u,diag_frameNo];
    } forEach RC_subjects;
    if (_elapsed >= .1*RC_tick) then {
        RC_tick = RC_tick + 1;
        RC_people call BCB_sampleTrialTargets;
    };
};
isNil {
    RC_zero = time;
    RC_limit = _window;
    RC_tick = 0;
    {
        _x params ["_u","_s","_start","_site","_arm","_kind","_role","_goal"];
        _u forceSpeed -1;
        private _ed = expectedDestination _u;
        RC_rows pushBack ["subject",_forEachIndex,_site,_arm,_kind,_role,_start,_u distance2D _start,
            _u knowsAbout _s,stance _u,currentCommand _u,_ed param [1,""],(_ed param [0,_start]) vectorDiff _start,
            _u checkAIFeature "PATH",leader _u == _u,[_u,_s] call RC_readBody,
            if (_goal isEqualTo [] || { (_ed param [0,[]]) isEqualTo [] }) then { -1 } else { _goal distance2D (_ed select 0) }];
    } forEach RC_subjects;
    call RC_seen;
    private _order = +RC_subjects;
    if (((_cycles mod 4) in [0,3]) != (_case == "groupReverse")) then { reverse _order };
    private _frame = diag_frameNo;
    private _stamp = diag_tickTime;
    {
        _x params ["_u","_s"];
        private _out = "";
        if (_smokeFixture) then {
            private _loaded = ([_u,"smoke"] call bcombat_fnc_find_throwable_muzzle) != "";
            private _id = _u getVariable "RC_id";
            RC_rows pushBack ["smokeInput",_id,_loaded,_u distance2D _s,[_u,_s] call BCB_isExposed];
            _u setVariable ["bcombat_suppression_level",100];
            _u setVariable ["bcombat_move_to_cover_checktime",-99];
            [_u,_s] call BCB_closePass;
            private _applied = RC_rows findIf { (_x select 0) == "apply" && { _x select 1 == _id } };
            if (_applied >= 0) then { _out = (RC_rows select _applied) select 4 };
        } else {
            _out = [_u,_s,true,true,[],"incoming fire",1] call bcombat_fnc_evasive_cover;
        };
        RC_rows pushBack ["adapter",_u getVariable "RC_id",_out,diag_frameNo,time];
    } forEach _order;
    RC_rows pushBack ["burst",RC_zero,_frame,diag_frameNo,(diag_tickTime-_stamp)*1000,count _order];
    RC_started = _stamp;
    RC_first = addMissionEventHandler ["EachFrame",{
        RC_rows pushBack ["afterBurst",diag_frameNo,time-RC_zero,(diag_tickTime-RC_started)*1000];
        removeMissionEventHandler ["EachFrame",RC_first];
    }];
    RC_reader = addMissionEventHandler ["EachFrame",RC_seen];
};
waitUntil { time-RC_zero >= _window };
isNil {
    removeMissionEventHandler ["EachFrame",RC_reader];
    {
        private _u = _x select 0;
        RC_rows pushBack ["endSubject",_forEachIndex,_u getVariable ["RC_near",100],
            [_u,"move"] call bcombat_fnc_owner_holds,currentCommand _u,_u checkAIFeature "PATH",
            _u checkAIFeature "MOVE",getForcedSpeed _u,local _u,alive _u];
    } forEach RC_subjects;
    RC_rows pushBack ["endBurst",RC_tick,time-RC_zero,RC_fires];
};
bcombat_allow_halt_cover = _savedHalt;
[_all] call BCT_cleanup;
true
