// The assigned point is a fixture treatment. The live Halt guards, admission,
// travel, STOP, initiative and hand-back remain the stock implementation.
CP_nominate = {
    params ["_u","_target","","_area","","_intent"];
    _cpAssignment params ["_id","_point","_wall","_base"];
    private _p = _base vectorAdd _point;
    private _fix = [_u,_u targetKnowledge _target,time] call bcombat_fnc_sight_fix;
    ([_u,_target] call bcombat_fnc_get_threat_anchor) params ["_known","_anchor"];
    private _test = switch (true) do {
        case (_fix isEqualTo [] || {!_known}): {"no personal fix"};
        case (!(ASLToAGL _p inArea _area)): {"area"};
        case ([_p,_u] call bcombat_fnc_cover_is_occupied): {"occupied"};
        case ([group _u,_p] call bcombat_fnc_cover_is_reserved): {"reserved"};
        case (!([_p,_u] call bcombat_fnc_cover_pos_clear)): {"space"};
        case (!([_p,0.6,_anchor,_u,_target,true] call bcombat_fnc_cover_destination_protected)): {"exposed"};
        default {""};
    };
    if (_test!="") exitWith { CP_rows pushBack ["offer",_id,_test]; nil };
    private _full = [_p,1.35,_anchor,_u,_target,true] call bcombat_fnc_cover_destination_protected;
    private _stances = [_u] call bcombat_fnc_cover_peek_stances;
    private _view = [_u,_p,_anchor,_target,_stances,-1] call bcombat_fnc_cover_spot_engage_stance;
    private _height = ["low","full"] select _full;
    CP_rows pushBack ["offer",_id,"",_point,_height,_view,_intent,_anchor vectorDiff _base];
    private _info = createHashMapFromArray [["class","hard"],["height",_height],
        ["intent",_intent],["engage",_view],["threatASL",_anchor]];
    [ASLToAGL _p,_wall,2,_info]
};

// Remove only the first hop's optional early success callback in one pair.
// The executor still owns the route, normal braking and arrival after travel.
CP_originalHop = bcombat_fnc_hop_start;
if (CP_case=="precision") then {
    bcombat_fnc_hop_start = {
        // Launch and completion share the caller's mutable claim and handoff.
        // Keep those references intact. Only the optional predicate slot differs.
        private _cpArgs = _this;
        private _cpU = _cpArgs select 0;
        if (CP_live && { !canSuspend } && { !(_cpU getVariable ["CP_tried",false]) }) then {
            _cpU setVariable ["CP_tried",true];
            private _cpId = (_cpU getVariable "CP_trial") select 0;
            private _cpNear = ((CP_design select _cpId) select 10)=="near";
            CP_rows pushBack ["hop",_cpId,time-CP_zero,_cpNear,(_cpArgs select 2) isNotEqualTo []];
            if (_cpNear) then { _cpArgs set [2,[]] };
        };
        _cpArgs call CP_originalHop
    };
};

CP_start = {
    params ["_id","_u","_wall","_base","_plan"];
    _plan params ["","","_point","","_mode"];
    if (_mode in ["walk","stop","admit","halt","fight","evade","free","waitFire"]) then { _u enableAI "PATH" };
    if (_mode in ["halt","fight","evade"]) exitWith { _this call CP_select };
    if (_mode=="stop") then { doStop _u };
    if (_mode=="walk") then { _u doMove (ASLToAGL (_base vectorAdd _point)) };
    if (_mode=="admit") then {
        private _cpAssignment = [_id,_point,_wall,_base];
        private _old = bcombat_fnc_find_cover_pos;
        bcombat_fnc_find_cover_pos = CP_nominate;
        private _result = [_u,_u findNearestEnemy _u,false] call bcombat_fnc_halt_try;
        bcombat_fnc_find_cover_pos = _old;
        CP_rows pushBack ["admission",_id,_result];
    };
};

// These are mission changes on fixed clocks. No observer output feeds a command.
CP_agenda = if (CP_window==60) then {[[22,"away"],[29,"back"],[38,"gone"],[43,"order"]]} else {[]};
if (CP_case=="redirect") then { CP_agenda = [[22,"away"],[29,"back"],[34,"order"],[38,"gone"]] };
if (CP_case=="duel") then { CP_agenda = [[14,"lull"],[22,"away"],[29,"back"],[38,"gone"]] };
if (CP_case=="lateral") then { CP_agenda = [[12,"adjust"],[18,"return"],[26,"gone"],[32,"order"]] };
if (CP_case=="interrupt") then { CP_agenda = [[12,"adjust"],[13.5,"order"],[18,"gone"]] };
if (CP_case in ["vertical","quiet"]) then {
    CP_agenda = [[22,"closed"],[29,"reopen"],[38,"gone"],[43,"order"]];
    CP_shutters = [];
};
if (CP_case=="formation") then { CP_agenda = [[22,"gone"],[26,"depart"]] };
if (CP_case=="depart") then { CP_agenda = [[18,"depart"],[22,"gone"]] };
if (CP_case in ["existing","retained"]) then {
    CP_agenda = [[62,"gone"],[68,"order"]];
};
if (CP_pressure) then { CP_agenda = [[12,"oppose"],[34,"lull"],[44,"gone"],[49,"order"]] };
CP_changes = {
    params ["_t"];
    if (CP_agenda isEqualTo [] || {_t < ((CP_agenda select 0) select 0)}) exitWith {};
    (CP_agenda deleteAt 0) params ["_due","_phase"];
    CP_rows pushBack ["change",_phase,_t,_due];
    {
        _x params ["_u","_e","_wall","_base","_plan"];
        switch (_phase) do {
            case "adjust";
            case "return": { [_forEachIndex,_u,_plan,_phase=="return"] call CP_adjust };
            case "closed": {
                private _at = _base vectorAdd [0,71,0];
                private _screen = createVehicle ["Land_CncWall4_F",ASLToATL _at,[],0,"CAN_COLLIDE"];
                _screen setDir 0;
                _screen setPosASL _at;
                CP_shutters pushBack _screen;
            };
            case "reopen": { deleteVehicle (CP_shutters select _forEachIndex) };
            case "oppose": {
                (group _e) setCombatMode "YELLOW";
                _e setUnitCombatMode "YELLOW";
            };
            case "lull": {
                _e disableAI "FIREWEAPON";
                (group _e) setCombatMode "BLUE";
                _e setUnitCombatMode "BLUE";
            };
            case "away": {_e setPosASL (_base vectorAdd [-18,70,0])};
            case "back": {_e setPosASL (_base vectorAdd [8,70,0])};
            case "gone": {
                CP_men = CP_men - [_e];
                deleteVehicle _e;
            };
            case "depart": {
                private _lead = CP_leaders select _forEachIndex;
                private _goal = [((_plan select 9) select 0)-5,-42,0];
                if (_plan select 4=="wait") then { _u enableAI "PATH" };
                _lead enableAI "PATH";
                private _wp = (group _lead) addWaypoint [ASLToAGL (_base vectorAdd _goal),0];
                _wp setWaypointType "MOVE";
                CP_rows pushBack ["waypoint",_forEachIndex,_t,_goal,_wp select 1];
            };
            case "order": {
                if (_plan select 4 != "pin") then {
                    private _goal = [(_plan select 2) select 0,-20,0];
                    CP_rows pushBack ["order",_forEachIndex,_t,_goal,currentCommand _u,
                        [_u,"move"] call bcombat_fnc_owner_holds];
                    _u doMove (ASLToAGL (_base vectorAdd _goal));
                };
            };
        };
    } forEach CP_lanes;
};
