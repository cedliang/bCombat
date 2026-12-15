// Independent people occupy the proposed corner or landing. They are ordinary
// physical obstructions, not members of the group or inputs to its knowledge.
RC_place = {
    params ["_kind","_sign","_start","_id","_u","_actors","_all"];
    private _props = [];
    if (_kind in ["lane","taken"]) then {
        private _xAt = [3.9,6.9] select (_kind == "taken");
        private _at = _start vectorAdd [_sign*_xAt,-3.4,0];
        private _person = [west,_at] call BCT_spawnUnit;
        _person setPosATL _at;
        _person setVariable ["RC_id",100+_id];
        _person setVariable ["RC_origin",_at];
        _person allowDamage false;
        _person allowFleeing 0;
        { _person disableAI _x } forEach ["PATH","MOVE","TARGET","AUTOTARGET","AUTOCOMBAT","FIREWEAPON"];
        _person setUnitPos "UP";
        [_person,_id] call BCB_watchTrialUnit;
        _props pushBack _person;
        _actors pushBack _person;
    };
    private _points = switch (_kind) do {
        case "return": { [[3,-3.8,0]] };
        case "long": { [[6,-5.24,90],[6,5.24,90]] };
        default { [] };
    };
    {
        _x params ["_dx","_dy","_dir"];
        private _p = _start vectorAdd [_sign*_dx,_dy,0];
        private _wing = createVehicle ["Land_CncWall4_F",_p,[],0,"CAN_COLLIDE"];
        _wing setDir _dir;
        _wing setPosATL _p;
        _props pushBack _wing;
    } forEach _points;
    _all append _props;
    _u setVariable ["RC_blockers",_props];
};
RC_extraStart = {
    RC_sensors = _lanes apply {
        private _unit = _x select 0;
        private _id = _x select 6;
        private _base = _x select 5;
        private _blocks = _unit getVariable ["RC_blockers",[]];
        RC_rows pushBack ["block",_id,_blocks apply { [typeOf _x,getPosATL _x vectorDiff _base,getDir _x] }];
        [_unit,_id,_base,getPosASL _unit,_blocks,100,0]
    };
    RC_sensor = addMissionEventHandler ["EachFrame",{
        {
            _x params ["_u","_id","_base","_last","_props","_closest","_contacts"];
            private _current = getPosASL _u;
            _x set [3,_current];
            private _stepped = _last distance2D _current >= 0.001;
            {
                if (_x isKindOf "CAManBase") then {
                    _closest = _closest min (_u distance2D _x);
                } else {
                    if (_stepped && { _u distance2D _x < 5 }) then {
                        private _a = _last vectorAdd [0,0,1];
                        private _b = _current vectorAdd [0,0,1];
                        if ([_a,_b,_u,_x] call BCR_wallHit || { [_b,_a,_u,_x] call BCR_wallHit }) then {
                            _contacts = _contacts + 1;
                        };
                    };
                };
            } forEach _props;
            _x set [5,_closest];
            _x set [6,_contacts];
        } forEach RC_sensors;
    }];
};
RC_extraEnd = {
    removeMissionEventHandler ["EachFrame",RC_sensor];
    {
        _x params ["_u","_id","_base","","_props","_nearest","_contacts"];
        RC_rows pushBack ["clearance",_id,_nearest,_contacts,_props apply { getPosATL _x vectorDiff _base }];
    } forEach RC_sensors;
};
