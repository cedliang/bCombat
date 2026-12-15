// Four independent six-person advances, one road per town. Mission setup uses
// the stock advance benchmark's group orders. Only west changes treatment.
private _sites = call compile preprocessFileLineNumbers "sites_town.sqf";
private _savedDanger = bcombat_danger_max_distance;
bcombat_danger_max_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allowed_sides = [];
RC_teams = [];
RC_liveUnits = [];
RC_live = false;
RC_same = _case in ["streetAA","lotsAA"];
RC_gate = _case in ["streetGate","streetGateDamage"];
RC_lots = _case in ["lots","lotsAA"];
RC_confirm = RC_gate || { _case in ["streetCheck","streetCheckDamage"] };
RC_scenery = [];
RC_fieldShots = 0;
RC_watch = {
    params ["_u","_id","_lane","_arm","_origin"];
    _u setVariable ["RC_id",_id];
    _u setVariable ["RC_arm",_arm];
    _u setVariable ["RC_origin",_origin];
    [_u,_lane] call BCB_watchTrialUnit;
    _u addEventHandler ["FiredMan",{
        params ["_u","_what"];
        RC_fieldShots = RC_fieldShots + 1;
        RC_rows pushBack ["fired",_u getVariable "RC_id",time,_what == "Throw"];
    }];
    _u addEventHandler ["Killed",{ RC_rows pushBack ["dead",(_this select 0) getVariable "RC_id",time] }];
    _u addEventHandler ["Suppressed",{ RC_rows pushBack ["pass",(_this select 0) getVariable "RC_id",time] }];
    RC_liveUnits pushBack _u;
};
private _damage = _case in ["streetDamage","streetCheckDamage","streetGateDamage"];
private _speedMode = "NORMAL";
private _startAt = time;
{
    _x params ["_t","_arm","_set"];
    ((_sites select _t) select _set) params ["_base","_target"];
    if (RC_lots) then {
        _base = [1200+3100*(_t mod 2),1200+3100*floor(_t/2),0];
        _target = _base vectorAdd [0,105,0];
        private _hand = [-1,1] select (_set==0);
        private _positions = [];
        {
            _x params ["_y","_side"];
            private _angle = [240,120] select (_side>0);
            private _point = _base vectorAdd [6*sin _angle,_y+6*cos _angle,0];
            private _wall = createVehicle ["Land_CncWall4_F",_point,[],0,"CAN_COLLIDE"];
            _wall setDir _angle;
            _wall setPosATL _point;
            RC_scenery pushBack _wall;
            _positions pushBack [typeOf _wall,getPosATL _wall vectorDiff _base,getDir _wall];
        } forEach [[-3,_hand],[16,-_hand]];
        RC_rows pushBack ["lots",_t,_positions];
    };
    private _v = vectorNormalized (_target vectorDiff _base);
    private _side = [_v select 1,-(_v select 0),0];
    private _goal = _base vectorAdd (_v vectorMultiply 155);
    private _wGrp = createGroup [west,true];
    private _w = [];
    {
        private _i = _forEachIndex;
        private _start = _base vectorAdd (_v vectorMultiply (-3 * floor (_i/2))) vectorAdd (_side vectorMultiply (_i mod 2 * 2.6 - 1.3));
        private _u = _wGrp createUnit [_x,_start,[],0,"NONE"];
        [_u,_t*10+_i,_t,_arm,_base] call RC_watch;
        _u setDir (_base getDir _target);
        _u allowFleeing 0;
        if (!_damage) then { _u allowDamage false };
        _w pushBack _u;
        RC_rows pushBack ["spawn",_t*10+_i,_t,_arm,getPosATL _u vectorDiff _base,_u distance2D _start,isDamageAllowed _u];
    } forEach ["B_Soldier_TL_F","B_Soldier_AR_F","B_Soldier_F","B_Soldier_F","B_Soldier_F","B_Soldier_F"];
    // Stock mission setup is injected here by the launcher.
    private _eGrp = createGroup [east,true];
    private _e = [];
    {
        private _i = _forEachIndex;
        private _start = _target vectorAdd (_side vectorMultiply (3*(_i-1)));
        private _u = _eGrp createUnit [_x,_start,[],0,"NONE"];
        [_u,_t*10+_i+6,_t,"A",_base] call RC_watch;
        _u setDir (_target getDir _base);
        _u allowFleeing 0;
        _u disableAI "PATH";
        if (!_damage) then { _u allowDamage false };
        _e pushBack _u;
        RC_rows pushBack ["spawn",_t*10+_i+6,_t,"A",getPosATL _u vectorDiff _base,_u distance2D _start,isDamageAllowed _u];
    } forEach ["O_Soldier_F","O_Soldier_F","O_Soldier_F"];
    _eGrp setBehaviour "COMBAT";
    _eGrp setCombatMode "YELLOW";
    RC_teams pushBack [_w,_e,_base,_goal,_wGrp];
    RC_rows pushBack ["street",_t,_arm,_set,_base,_target,_goal];
} forEach _design;
{ if (alive _x) then { [[_x,8] call BCT_waitUnitInit,"live actor init"] call BCT_assertTrue } } forEach RC_liveUnits;
RC_limits = [_window,0,time];
RC_snap = {
    RC_limits params ["_window","_step","_t0"];
    private _t = time - _t0;
    if (_t >= _window || { _t < _step*0.25 }) exitWith {};
    RC_liveUnits call BCB_sampleTrialTargets;
    {
        _x params ["_west","_east","_base","_goal","_grp"];
        private _alive = _east select { alive _x };
        {
            private _u = _x;
            private _id = _u getVariable "RC_id";
            if (!alive _u) then {
                RC_rows pushBack ["live",_id,_step,_t,false];
                continue
            };
            private _canSee = (_alive findIf { [_u,_x] call BCB_isExposed }) >= 0;
            private _slot = formationPosition _u;
            private _gap = if (_slot isEqualTo [] || { _u == leader _grp }) then { -1 } else { _u distance2D _slot };
            RC_rows pushBack ["live",_id,_step,_t,true,getPosATL _u vectorDiff _base,_u distance2D _goal,
                vectorMagnitude velocity _u,currentCommand _u,_gap,_canSee,count _alive,
                [_u] call bcombat_fnc_cover_moving,[_u,"move"] call bcombat_fnc_owner_holds,
                [_u] call bcombat_fnc_hop_active,local _u,stance _u];
        } forEach _west;
    } forEach RC_teams;
    RC_limits set [1,_step+1];
};
isNil {
    RC_limits set [2,time];
    // One initial report to each side's leader, as in the advance benchmark.
    {
        _x params ["_w","_e"];
        (leader (_w select 0)) reveal [leader (_e select 0),1.5];
        (leader (_e select 0)) reveal [leader (_w select 0),1.5];
    } forEach RC_teams;
    RC_rows pushBack ["field",time,_startAt,RC_fieldShots,RC_shadow,_damage];
    RC_live = true;
    call RC_snap;
    RC_fieldClock = addMissionEventHandler ["EachFrame",RC_snap];
};
waitUntil { time - (RC_limits select 2) >= _window };
isNil {
    RC_live = false;
    removeMissionEventHandler ["EachFrame",RC_fieldClock];
    RC_rows pushBack ["fieldEnd",time,RC_limits select 1,RC_fieldShots];
    // Cleanup can span a scheduler boundary. Keep its late events outside the field.
    RC_fieldClosed = count RC_rows;
};
bcombat_danger_max_distance = _savedDanger;
[RC_liveUnits+RC_scenery] call BCT_cleanup;
true
