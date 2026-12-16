// Observer ground truth. No record written here supplies a decision input.
CP_landmark = {
    params ["_u","_bone"];
    _u modelToWorldWorld (_u selectionPosition [_bone,"HitPoints"])
};

CP_view = {
    params ["_u","_e","_wall","_base"];
    if (isNull _e || { !alive _e }) exitWith { [] };
    private _p = getPosASL _u;
    private _eyes = eyePos _u;
    private _source = eyePos _e;
    private _k = _u targetKnowledge _e;
    private _fix = [_u,_k,time] call bcombat_fnc_sight_fix;
    private _reported = _k select 6;
    private _seen = _k select 2;
    private _seenAt = if (_seen > 0) then {_seen - CP_zero} else {-999};
    private _bits = 0;
    private _other = 0;
    private _points = ["pelvis","spine2","spine3"] apply {[_u,_x] call CP_landmark};
    _points append [_eyes, _p vectorAdd [0,0,[1,0.35] select (stance _u == "PRONE")],
        _p vectorAdd [0,0,0.6], _u modelToWorldWorld (_u selectionPosition ["leftshoulder","Memory"]),
        _u modelToWorldWorld (_u selectionPosition ["rightshoulder","Memory"])];
    {
        private _hits = lineIntersectsSurfaces [_source,_x,_u,_e,true,1,"FIRE","GEOM"];
        if (_hits isNotEqualTo []) then {
            if (!isNull _wall && { _wall in ((_hits select 0) select [2,2]) }) then {
                _bits = _bits + 2^_forEachIndex;
            } else {
                _other = _other + 2^_forEachIndex;
            };
        };
    } forEach _points;
    private _test = [_u,"VIEW",_e];
    [_bits,_other,_test checkVisibility [_eyes,_source],_test checkVisibility [_eyes,aimPos _e],
        _k select 0,_k select 1,_seenAt,_k select 3,_k select 5,_fix isNotEqualTo [],
        _reported distance2D _e,_u knowsAbout _e,assignedTarget _u == _e,getAttackTarget _u == _e,
        _source vectorDiff _base,_eyes vectorDiff _p,(_points select 2) vectorDiff _p,
        _reported vectorDiff _base,stance _e]
};

CP_state = {
    params ["_u","_base"];
    private _plan = expectedDestination _u;
    private _goal = _plan param [0,[]];
    private _engine = [_u] call bcombat_fnc_in_engine_attack;
    [getPosASL _u vectorDiff _base,vectorMagnitude velocity _u,stance _u,animationState _u,getDir _u,
        currentCommand _u,unitPos _u,_u getVariable ["bcombat_stance",""],_u getVariable ["bcombat_peek_stance",""],
        [_u] call bcombat_fnc_task_get_name,[_u] call bcombat_fnc_cover_moving,[_u,"move"] call bcombat_fnc_owner_holds,
        [_u] call bcombat_fnc_hop_active,_u getVariable ["bcombat_suppression_level",0],
        _u checkAIFeature "PATH",_u checkAIFeature "MOVE",_u checkAIFeature "COVER",
        _u checkAIFeature "FIREWEAPON",combatMode group _u,unitCombatMode _u,getForcedSpeed _u,
        _plan param [1,""],if (count _goal==3) then {_goal vectorDiff ASLToAGL _base} else {[]},
        unitReady _u,[_u,_engine] call bcombat_fnc_initiative_can_shift,
        +(_u getVariable ["bcombat_initiative",[]]),local _u,alive _u]
};

CP_poll = {
    private _start = diag_tickTime;
    private _t = time - CP_zero;
    CP_men call BCB_sampleTrialTargets;
    {
        _x params ["_u","_e","_wall","_base"];
        if (CP_group) then {
            private _lead = CP_leaders select _forEachIndex;
            private _slot = formationPosition _u;
            CP_rows pushBack ["formation",_forEachIndex,_t,getPosASL _lead vectorDiff _base,
                if (_slot isEqualTo []) then {[]} else {_slot vectorDiff ASLToAGL _base},
                leader _u==_lead,formLeader _u==_lead,formationLeader _u==_lead,currentCommand _lead,
                currentWaypoint group _lead,alive _lead,local _lead,vectorMagnitude velocity _lead,
                (waypointPosition [group _lead,currentWaypoint group _lead]) vectorDiff ASLToAGL _base,
                ((expectedDestination _lead) select 0) vectorDiff ASLToAGL _base,
                (expectedDestination _lead) param [1,""]];
        };
        if (!isNil "CP_finePose") then { [_forEachIndex,_u,_t] call CP_finePose };
        CP_rows pushBack ["poll",_forEachIndex,_t,[_u,_base] call CP_state,[_u,_e,_wall,_base] call CP_view];
    } forEach CP_lanes;
    CP_rows pushBack ["tick",CP_index,_t,diag_frameNo,1000*(diag_tickTime - _start)];
    CP_index = CP_index + 1;
};

CP_watch = {
    params ["_unit","_id","_east"];
    _unit setVariable ["CP_trial",[_id,_east]];
    [_unit,_id] call BCB_watchTrialUnit;
    _unit addEventHandler ["FiredMan",{
        if (!CP_live) exitWith {};
        _this params ["_who","_what","","","","","_proj"];
        (_who getVariable "CP_trial") params ["_id","_east"];
        (CP_lanes select _id) params ["_u","_e","_wall","_base"];
        private _whatKind = ["other","primary"] select (_what == primaryWeapon _who);
        private _data = [];
        if (!CP_light && { CP_pressure || { CP_case in ["offsetDuel","offsetBriefDuel","fineDuel","readDuel","fineReturn"] } || { !_east } }) then {
            _data = [_u,_e,_wall,_base] call CP_view;
        };
        CP_serial = CP_serial + 1;
        if (!isNull _proj) then { _proj setVariable ["CP_serial",CP_serial] };
        CP_rows pushBack ["shot",_id,time-CP_zero,_east,CP_serial,_whatKind,_data,
            getPosASL _who vectorDiff _base,currentCommand _who,stance _who,
            [_who] call bcombat_fnc_task_get_name,[_who,"move"] call bcombat_fnc_owner_holds,animationState _who];
    }];
    _unit addEventHandler ["HitPart",{
        if (!CP_live) exitWith {};
        (_this select 0) params ["_who","_from","_proj"];
        (_who getVariable "CP_trial") params ["_id","_east"];
        private _impact = ["impact",_id,time-CP_zero,_east,_proj getVariable ["CP_serial",-1],
            _from == ((CP_lanes select _id) select ([1,0] select _east))];
        if ((CP_pressure || { CP_case in ["offsetDuel","offsetBriefDuel","fineDuel","readDuel","fineReturn"] }) && { !CP_light } && { !_east }) then {
            (CP_lanes select _id) params ["_u","_e","_wall","_base"];
            _impact pushBack ([_u,_e,_wall,_base] call CP_view);
        };
        CP_rows pushBack _impact;
    }];
    _unit addEventHandler ["Suppressed",{
        if (!CP_live) exitWith {};
        ((_this select 0) getVariable "CP_trial") params ["_id","_east"];
        CP_rows pushBack ["near",_id,time-CP_zero,_east,_this select 1];
    }];
};

CP_originalOwner = bcombat_fnc_owner_log;
if (!CP_light) then {
    bcombat_fnc_owner_log = {
        _this call CP_originalOwner;
        private _cpActor = _this select 0;
        if (CP_live && {_this select 1 == "cover"}) then {
            (_cpActor getVariable ["CP_trial",[-1,true]]) params ["_cpNo","_cpEast"];
            if (!_cpEast) then {
                (CP_lanes select _cpNo) params ["_cpU","_cpE","_cpW","_cpBase"];
                private _cpTarget = [_cpU] call bcombat_fnc_cover_target;
                CP_rows pushBack ["owner",_cpNo,time-CP_zero,(_cpU getVariable "bcombat_owner_log") select -1,
                    getPosASL _cpU vectorDiff _cpBase,if (_cpTarget isEqualTo []) then {[]} else {_cpTarget vectorDiff ASLToAGL _cpBase},
                    [_cpU,_cpE,_cpW,_cpBase] call CP_view];
            };
        };
    };
};

CP_originalInitiative = bcombat_fnc_initiative_try;
if (!CP_light) then {
    bcombat_fnc_initiative_try = {
        private _cpActor = _this select 0;
        private _cpBefore = +(_cpActor getVariable ["bcombat_initiative",[]]);
        private _cpResult = _this call CP_originalInitiative;
        (_cpActor getVariable ["CP_trial",[-1,true]]) params ["_cpNo","_cpEast"];
        if (CP_live && {!_cpEast}) then {
            private _cpAfter = +(_cpActor getVariable ["bcombat_initiative",[]]);
            CP_rows pushBack ["initiative",_cpNo,time-CP_zero,_this select 2,_cpBefore,_cpAfter,_cpResult,
                [_cpActor] call bcombat_fnc_task_get_name,currentCommand _cpActor];
        };
        _cpResult
    };
};

// At an ordinary destination search record the actual close-cover test.
// The supplementary engagement check uses its perceived anchor, never CP_view.
CP_find = bcombat_fnc_find_cover_pos;
CP_near = bcombat_fnc_unit_in_cover;
if (CP_pressure && { !CP_light }) then {
    bcombat_fnc_find_cover_pos = {
        private _cpIntent = _this param [5,"evade"];
        _this call CP_find
    };
    bcombat_fnc_unit_in_cover = {
        private _cpResult = _this call CP_near;
        if (CP_live && { !isNil "_cpIntent" }) then {
            _this params ["_cpU","_cpAnchor","_cpE"];
            (_cpU getVariable ["CP_trial",[-1,true]]) params ["_cpNo","_cpEast"];
            if (!_cpEast) then {
                private _cpStances = if (_cpIntent=="hold") then { [_cpU] call bcombat_fnc_cover_peek_stances } else {[]};
                private _cpHere = [_cpU,getPosASL _cpU,_cpAnchor,_cpE,_cpStances,-1] call bcombat_fnc_cover_spot_engage_stance;
                (CP_lanes select _cpNo) params ["","_cpOpponent","_cpWall","_cpBase"];
                CP_rows pushBack ["here",_cpNo,time-CP_zero,_cpIntent,_cpResult select 0,
                    _cpResult select 3,_cpHere,_cpAnchor vectorDiff _cpBase,
                    [_cpU,_cpOpponent,_cpWall,_cpBase] call CP_view];
            };
        };
        _cpResult
    };
};

// Only observe a search initiative actually makes. A fresh call could alter reservations.
CP_shift = bcombat_fnc_cover_find_peek_pos;
if (CP_case in ["step","still"] && { !CP_light }) then {
    bcombat_fnc_cover_find_peek_pos = {
        private _cpAnswer = _this call CP_shift;
        private _cpUnit = _this select 0;
        (_cpUnit getVariable ["CP_trial",[-1,true]]) params ["_cpNo","_cpEast"];
        if (CP_live && { !_cpEast }) then {
            private _cpBase = (CP_lanes select _cpNo) select 3;
            CP_rows pushBack ["peekSearch",_cpNo,time-CP_zero,(_this select 1) vectorDiff _cpBase,
                getPosASL _cpUnit vectorDiff _cpBase,
                if (_cpAnswer isEqualTo []) then {[]} else {(_cpAnswer select 0) vectorDiff ASLToAGL _cpBase},
                _cpAnswer param [1,""],[_cpUnit,"move"] call bcombat_fnc_owner_holds];
        };
        _cpAnswer
    };
};
