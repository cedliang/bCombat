// Same wall field as cover_departures. Isolated server, one scene per mission.
AA_cases params ["","_color","_duty","_risk","_arm"];
AA_arm = _arm;
AA_route = _duty=="route";
AA_damage = _risk=="live";
bcombat_degradation_distance = -1;
bcombat_allowed_sides = [[west],[civilian]] select (_arm=="excluded");
if (_arm in ["silent","deny"]) then {bcombat_allow_targeting = false};
CD_rows = [];
CD_live = false;
CD_gone = false;
CD_serial = 0;
CD_blue = [];
CD_red = [];
CD_walls = [];
CD_case = _case;
CD_base = [4020,3950,0];
CD_north = CD_base vectorAdd [0,510,0];
CD_turn = CD_base vectorAdd [-400,55,0];
CD_private = CD_base vectorAdd [300,-55,0];
CD_west = createGroup [west,true];
call compile preprocessFileLineNumbers "issues.sqf";
call compile preprocessFileLineNumbers "observe.sqf";
call compile preprocessFileLineNumbers "control.sqf";
{
    _x params ["_dx","_dy",["_type","Land_Stone_8m_F"],["_z",0]];
    private _p = CD_base vectorAdd [_dx,_dy,_z];
    private _wall = createVehicle [_type,_p,[],0,"CAN_COLLIDE"];
    _wall setDir 0;
    _wall setPosATL _p;
    CD_walls pushBack _wall;
    CD_rows pushBack ["wall",0,_forEachIndex,[_type,getPosATL _wall]];
} forEach [[-11,6],[13,3],[10,35],[-10,50],
    [-20,-14,"Land_HBarrier_3_F",-0.38],[20,-14,"Land_HBarrier_3_F",-0.46],
    [-5,-1,"Land_HBarrier_3_F",-0.16],[7.8,-1,"Land_HBarrier_3_F",-0.23],
    [-29,-5,"Land_CncWall4_F"],[29,-5,"Land_CncWall4_F"]];
{
    private _u = CD_west createUnit ["B_Soldier_F",CD_base vectorAdd [_x select 0,_x select 1,0],[],0,"NONE"];
    _u allowDamage AA_damage;
    _u allowFleeing 0;
    _u setDir 0;
    CD_blue pushBack _u;
    [_u] call CD_watch;
} forEach [[0,0],[5,-5],[-5,-5],[10,-10],[-10,-10],[15,-15],[-15,-15],[20,-20],[-20,-20],[25,-25],[-25,-25],[30,-30]];
CD_west setBehaviour "AWARE";
CD_west setCombatMode _color;
[CD_west] call AA_setup;
{ [[_x,8] call BCT_waitUnitInit,"west actor initialized"] call BCT_assertTrue; } forEach CD_blue;
["settings",worldName,bcombat_allow_cover,bcombat_cover_mode,bcombat_cover_radius,bcombat_allow_direct_hop,
    bcombat_allow_halt_cover,bcombat_allow_contact_cover,bcombat_allow_smoke_grenades,bcombat_allow_reveal,
    bcombat_allow_hearing,bcombat_degradation_distance,bcombat_allow_initiative,bcombat_features_clock,
    bcombat_visibility_threshold,bcombat_cover_hold_max_prior,bcombat_cover_hold_max_anchor,
    bcombat_allow_targeting,bcombat_allow_pursuit,bcombat_targeting_max_distance, str bcombat_allowed_sides] call BCR_log;
isNil {
    CD_zero = time;
    CD_live = true;
    CD_next = 0.25;
    if (AA_route) then { (CD_west addWaypoint [CD_north,0]) setWaypointType "MOVE"; };
    {
        private _v = [east,CD_base vectorAdd [_x,120,0]] call BCT_spawnUnit;
        _v allowDamage AA_damage;
        _v allowFleeing 0;
        _v setDir 180;
        if (_forEachIndex!=3) then {_v disableAI "PATH"};
        group _v setBehaviour "COMBAT";
        group _v setCombatMode "YELLOW";
        CD_red pushBack _v;
        [_v] call CD_watch;
    } forEach ([[-26,0,26],[-26,0,26,44]] select AA_damage);
    CD_rows pushBack ["start",0,-1,[CD_base,CD_north,CD_turn,CD_private,CD_zero,CD_case]];
    call CD_poll;
    CD_handle = addMissionEventHandler ["EachFrame",{
        private _t = time-CD_zero;
        call AA_tick;
        if (AA_damage && {_t>=12} && {isNil "AA_mobile"}) then {
            AA_mobile = true;
            private _v = CD_red select 3;
            if (alive _v) then {_v doMove (CD_base vectorAdd [55,20,0])};
        };
        if (_t >= 80 && {isNil "CD_selected"}) then {
            CD_selected = CD_blue findIf {alive _x && {_x != leader _x} && {[_x] call bcombat_fnc_cover_owns_stop}};
            if (CD_selected<0) then {CD_selected = CD_blue findIf {alive _x && {_x != leader _x}}};
            if (CD_selected>=0) then {
                private _u = CD_blue select CD_selected;
                [_u,"private",[CD_private],true] call CD_event;
                _u doMove CD_private;
            };
        };
        if (_t >= 90 && {isNil "CD_changed"}) then {
            CD_changed = true;
            private _idx = currentWaypoint CD_west;
            CD_rows pushBack ["turn",_t,-1,[CD_turn,_idx,count waypoints CD_west]];
            if (!isNull CD_west) then {
                if (AA_route) then {[CD_west,_idx] setWaypointPosition [CD_turn,0]} else {
                    CD_west setCurrentWaypoint (CD_west addWaypoint [CD_turn,0]);
                };
            };
        };
        if (_t >= 96 && {!CD_gone}) then {
            CD_gone = true;
            CD_rows pushBack ["gone",_t,-1,[{alive _x} count CD_red]];
            {deleteVehicle _x} forEach CD_red;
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
};
[CD_blue + CD_walls + CD_red] call BCT_cleanup;
{_x call BCR_log} forEach CD_rows;
["end",_case,_cycles,count CD_rows] call BCR_log;
true
