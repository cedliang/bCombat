if !(call BCR_clearStock) exitWith {false};
(["settings",worldName,bcombat_allow_cover,bcombat_cover_mode,bcombat_cover_radius,bcombat_allow_direct_hop,
    bcombat_allow_halt_cover,bcombat_allow_contact_cover,bcombat_allow_smoke_grenades,bcombat_allow_reveal,
    bcombat_allow_hearing,bcombat_degradation_distance,bcombat_allow_initiative,bcombat_features_clock,
    bcombat_visibility_threshold,bcombat_cover_hold_max_prior,bcombat_cover_hold_max_anchor]) call BCR_log;
CD_rows = [];
CD_live = false;
CD_gone = false;
CD_serial = 0;
CD_blue = [];
CD_red = [];
CD_walls = [];
CD_case = _case;
private _opening = (call compile preprocessFileLineNumbers "params.sqf") select 5;
CD_base = [4020,3950,0];
CD_north = CD_base vectorAdd [0,510,0];
CD_turn = CD_base vectorAdd [-400,55,0];
CD_private = CD_base vectorAdd [300,-55,0];
CD_west = createGroup [west,true];
call compile preprocessFileLineNumbers "observe.sqf";
{
    _x params ["_dx","_dy",["_type","Land_Stone_8m_F"],["_z",0]];
    if (_opening && {_type == "Land_HBarrier_3_F"}) then {
        _z = [-0.38,-0.46,-0.16,-0.23] select (_forEachIndex - 4);
    };
    private _p = CD_base vectorAdd [_dx,_dy,_z];
    private _wall = createVehicle [_type,_p,[],0,"CAN_COLLIDE"];
    _wall setDir 0;
    _wall setPosATL _p;
    CD_walls pushBack _wall;
    CD_rows pushBack ["wall",0,_forEachIndex,[_type,getPosATL _wall]];
} forEach [[-11,6],[13,3],[10,35],[-10,50],
    [-20,-14,"Land_HBarrier_3_F",0.06],[20,-14,"Land_HBarrier_3_F",0.06],
    [-5,-1,"Land_HBarrier_3_F",0.06],[7.8,-1,"Land_HBarrier_3_F",0.06],
    [-29,-5,"Land_CncWall4_F"],[29,-5,"Land_CncWall4_F"]];
{
    private _u = CD_west createUnit ["B_Soldier_F",CD_base vectorAdd [_x select 0,_x select 1,0],[],0,"NONE"];
    _u allowDamage false;
    _u allowFleeing 0;
    _u setDir 0;
    CD_blue pushBack _u;
    [_u] call CD_watch;
} forEach [[0,0],[5,-5],[-5,-5],[10,-10],[-10,-10],[15,-15],[-15,-15],[20,-20],[-20,-20],[25,-25],[-25,-25],[30,-30]];
CD_west setBehaviour "AWARE";
CD_west setCombatMode "YELLOW";
{
    private _v = [east,CD_base vectorAdd [_x,120,0]] call BCT_spawnUnit;
    _v allowDamage false;
    _v allowFleeing 0;
    _v setDir 180;
    _v disableAI "PATH";
    group _v setBehaviour "COMBAT";
    group _v setCombatMode "YELLOW";
    CD_red pushBack _v;
    [_v] call CD_watch;
} forEach [-26,0,26];
{ [[_x,8] call BCT_waitUnitInit,"local actor initialized"] call BCT_assertTrue; } forEach (CD_blue + CD_red);
isNil {
    CD_zero = time;
    CD_live = true;
    CD_next = 0.25;
    switch (CD_case) do {
        case "route": { (CD_west addWaypoint [CD_north,0]) setWaypointType "MOVE"; };
        case "script": { CD_west move CD_north; };
    };
    CD_rows pushBack ["start",0,-1,[CD_base,CD_north,CD_turn,CD_private,CD_zero,CD_case]];
    call CD_poll;
    CD_handle = addMissionEventHandler ["EachFrame",{
        private _t = time-CD_zero;
        if (_t >= 62 && {isNil "CD_selected"}) then {
            CD_selected = CD_blue findIf {_x != leader _x && {[_x] call bcombat_fnc_cover_owns_stop}};
            CD_selected = CD_selected max 1;
            private _u = CD_blue select CD_selected;
            [_u,"private",[CD_private],true] call CD_event;
            _u doMove CD_private;
        };
        if (_t >= 72 && {isNil "CD_changed"}) then {
            CD_changed = true;
            private _idx = currentWaypoint CD_west;
            CD_rows pushBack ["turn",_t,-1,[CD_turn,_idx,count waypoints CD_west]];
            switch (CD_case) do {
                case "route": { [CD_west,_idx] setWaypointPosition [CD_turn,0]; };
                case "free": { CD_west setCurrentWaypoint (CD_west addWaypoint [CD_turn,0]); };
                case "script": { CD_west move CD_turn; };
            };
        };
        if (_t >= 78 && {!CD_gone}) then {
            CD_gone = true;
            CD_rows pushBack ["gone",_t,-1,[]];
            { deleteVehicle _x; } forEach CD_red;
        };
        if (_t >= CD_next) then {
            CD_next = CD_next + 0.25;
            call CD_poll;
        };
    }];
};
waitUntil {time-CD_zero >= _window};
isNil {
    removeMissionEventHandler ["EachFrame",CD_handle];
    call CD_poll;
    CD_live = false;
    bcombat_fnc_owner_log = CD_log;
    bcombat_fnc_cover_claim_move = CD_claim;
    bcombat_fnc_cover_choose = CD_choose;
    bcombat_fnc_close_cover_probe = CD_near;
    bcombat_fnc_cover_held = CD_held;
    bcombat_fnc_cover_decision_note = CD_decision;
    bcombat_fnc_try_refresh_formation = CD_refresh;
    bcombat_fnc_unstuck_unit = CD_unstuck;
    bcombat_fnc_task_set = CD_set;
    bcombat_fnc_task_rejoin = CD_release;
    CD_rows pushBack ["close",time-CD_zero,-1,[CD_serial,CD_selected]];
};
[CD_gone && {CD_changed} && {CD_blue findIf {!alive _x || {!local _x}} < 0},"full squad through duty"] call BCT_assertTrue;
[CD_blue + CD_walls] call BCT_cleanup;
{ _x call BCR_log } forEach CD_rows;
["end",_case,_cycles,count CD_rows] call BCR_log;
true
