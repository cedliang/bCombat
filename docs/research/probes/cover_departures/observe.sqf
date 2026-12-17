// Based on the participation observer and policy return journal.
// Never pass sampled contact positions or rays back into the decision.
CD_state = {
    params ["_u"];
    private _plan = expectedDestination _u;
    private _hold = [_u] call bcombat_fnc_cover_hold;
    private _anchor = _hold param [0,objNull];
    private _slot = formationPosition _u;
    private _group = group _u;
    private _index = currentWaypoint _group;
    [getPosATL _u,vectorMagnitude velocity _u,stance _u,currentCommand _u,
        _plan select [0,2],[_u] call bcombat_fnc_task_get_name,[_u,"move"] call bcombat_fnc_owner_holds,
        [_u] call bcombat_fnc_cover_owns_stop,[_u] call bcombat_fnc_cover_moving,
        _u getVariable ["bcombat_suppression_level",0],time - (_u getVariable ["bcombat_suppression_time",-1000]),
        CD_blue find _anchor,if (isNull _anchor) then {-1} else {_u distance2D _anchor},
        _hold param [7,-1],_hold param [2,[]],[_u,"trigger",""] call bcombat_fnc_cover_field,
        CD_blue find formLeader _u,CD_blue find formationLeader _u,CD_blue find leader _u,
        _u distance2D leader _u,_slot,_index,count waypoints _group,waypointType [_group,_index],
        CD_red find getAttackTarget _u,CD_red find assignedTarget _u,
        _u getVariable ["bcombat_debug_last_move",[]],getForcedSpeed _u,unitPos _u,
        _u getVariable ["bcombat_lof_sidestep_active",false],[_u] call bcombat_fnc_hop_active,
        CD_red find (_hold param [6,objNull]),_hold param [5,-1],
        (_hold param [4,-1]) - CD_zero,[_u] call bcombat_fnc_cover_target,
        local _u,alive _u,behaviour _u,animationState _u,_u getVariable ["bcombat_stop_overwatch",false],
        if (_index < count waypoints _group) then {waypointPosition [_group,_index]} else {[]}]
};

CD_view = {
    params ["_u"];
    if (CD_gone) exitWith {[]};
    private _points = ["pelvis","spine2","spine3"] apply {
        _u modelToWorldWorld (_u selectionPosition [_x,"HitPoints"])
    };
    _points append [eyePos _u,_u modelToWorldWorld (_u selectionPosition ["leftshoulder","Memory"]),
        _u modelToWorldWorld (_u selectionPosition ["rightshoulder","Memory"])];
    CD_red apply {
        private _e = _x;
        private _src = eyePos _e;
        private _mask = 0;
        private _other = 0;
        {
            private _hits = lineIntersectsSurfaces [_src,_x,_u,_e,true,1,"FIRE","GEOM"];
            if (_hits isNotEqualTo []) then {
                if (((_hits select 0) select [2,2]) findIf {_x in CD_walls} >= 0) then {
                    _mask = _mask + 2^_forEachIndex;
                } else {
                    _other = _other + 2^_forEachIndex;
                };
            };
        } forEach _points;
        private _k = _u targetKnowledge _e;
        [_mask,_other,[_u,_k,time] call bcombat_fnc_sight_fix isNotEqualTo [],
            [_u,"VIEW",_e] checkVisibility [eyePos _u,_src],[_u,"VIEW",_e] checkVisibility [eyePos _u,aimPos _e],
            _k select 1,(_k select 2) - CD_zero,(_k select 6) distance2D _e]
    }
};
CD_event = {
    params ["_u","_name","_data",["_observe",false]];
    private _i = CD_blue find _u;
    if (!CD_live || {_i < 0}) exitWith {};
    // Scheduled owner callbacks can span a frame during a ray sweep.
    isNil {
        CD_rows pushBack [_name,time-CD_zero,_i,_data,[_u] call CD_state,if (_observe) then {[_u] call CD_view} else {[]},diag_frameNo];
    };
};
CD_watch = {
    params ["_u"];
    _u addEventHandler ["FiredMan",{
        if (!CD_live) exitWith {};
        params ["_who","_weapon","","","","","_proj"];
        CD_serial = CD_serial + 1;
        if (!isNull _proj) then { _proj setVariable ["CD_id",CD_serial] };
        private _primary = _weapon == primaryWeapon _who;
        if (_who in CD_blue) then {
            [_who,"shot",[CD_serial,_primary],true] call CD_event;
        } else {
            CD_rows pushBack ["enemy",time-CD_zero,CD_red find _who,
                [CD_serial,_primary,CD_blue find getAttackTarget _who,CD_blue find assignedTarget _who,getPosATL _who]];
        };
    }];
    _u addEventHandler ["HitPart",{
        if (!CD_live) exitWith {};
        (_this select 0) params ["_who","_from","_proj"];
        CD_rows pushBack ["impact",time-CD_zero,(CD_blue + CD_red) find _who,
            [_proj getVariable ["CD_id",-1],(CD_blue + CD_red) find _from]];
    }];
    if (_u in CD_blue) then {
        _u addEventHandler ["Suppressed",{
            if (!CD_live) exitWith {};
            params ["_who","_d","_shooter","_instigator","_proj"];
            CD_rows pushBack ["near",time-CD_zero,CD_blue find _who,
                [_d,CD_red find _shooter,CD_red find _instigator,_proj getVariable ["CD_id",-1]]];
        }];
    };
};
CD_log = bcombat_fnc_owner_log;
bcombat_fnc_owner_log = {
    _this call CD_log;
    private _cdU = _this select 0;
    [_cdU,"owner",([_cdU] call bcombat_fnc_owner_log_last) select [1,5],true] call CD_event;
};
CD_claim = bcombat_fnc_cover_claim_move;
bcombat_fnc_cover_claim_move = {
    _this params ["_cdU","_cdAnchor","_cdSpot","_cdSaved",["_cdShared",false]];
    [_cdU,"claim",[CD_blue find _cdAnchor,_cdSpot,_cdSaved,_cdShared],true] call CD_event;
    _this call CD_claim
};
CD_choose = bcombat_fnc_cover_choose;
bcombat_fnc_cover_choose = {
    private _cdS = _this select 0;
    private _cdBefore = _cdS get "search";
    private _cdAnswer = _this call CD_choose;
    private _cdScores = (_cdAnswer select 1) apply {[_x select 0,_x select 1]};
    [_cdS get "unit","choice",[_cdS get "trigger",CD_red find (_cdS get "enemy"),_cdS get "source",
        _cdS get "anchor",_cdS get "pressure",_cdS get "intent",_cdS get "canMove",_cdBefore,
        _cdS get "search",(_cdAnswer select 0) select 0,_cdScores,_cdS get "inMotion",
        _cdS get "duck",_cdS get "explicit",_cdS get "incoming",_cdS get "age"],true] call CD_event;
    _cdAnswer
};
// Capture the real heights and ray distances from Stay and Continue, including
// a distant wall that can screen the body but fail the 3 m close-cover rule.
CD_near = bcombat_fnc_close_cover_probe;
bcombat_fnc_close_cover_probe = {
    private _cdResult = _this call CD_near;
    if (!isNil "_cdRays") then {
        _cdRays pushBack [_this select 0,_this select 1,_cdResult select 0,_cdResult select 2];
    };
    _cdResult
};
CD_held = bcombat_fnc_cover_held;
bcombat_fnc_cover_held = {
    private _cdRays = [];
    private _cdResult = _this call CD_held;
    private _cdI = CD_blue find ((_this select 0) get "unit");
    if (CD_live && {_cdI>=0}) then {
        CD_rows pushBack ["held",time-CD_zero,_cdI,[_cdRays,_cdResult apply {_x select 0}]];
    };
    _cdResult
};
CD_decision = bcombat_fnc_cover_decision_note;
bcombat_fnc_cover_decision_note = {
    private _cdS = (_this select 0) select 4;
    private _cdI = CD_blue find (_cdS get "unit");
    if (CD_live && {_cdI>=0}) then {
        CD_rows pushBack ["outcome",time-CD_zero,_cdI,[_this select 1,_cdS getOrDefault ["applied",""],
            _cdS getOrDefault ["admission",""]]];
    };
    _this call CD_decision
};
CD_set = bcombat_fnc_task_set;
bcombat_fnc_task_set = {
    if (canSuspend || {(_this select 1) != "bcombat_fnc_task_move_to_cover"}) exitWith {_this call CD_set};
    private _cdU = _this select 0;
    private _cdBefore = [_cdU] call bcombat_fnc_task_get_name;
    private _cdResult = _this call CD_set;
    [_cdU,"admit",[_cdResult,_cdBefore,CD_red find ((_this select 3) param [1,objNull])]] call CD_event;
    _cdResult
};
CD_release = bcombat_fnc_task_rejoin;
bcombat_fnc_task_rejoin = {
    if (canSuspend) exitWith {_this call CD_release};
    private _cdU = _this select 0;
    private _cdHeld = [_cdU] call bcombat_fnc_cover_owns_stop;
    _this call CD_release;
    if (_cdHeld && {!([_cdU] call bcombat_fnc_cover_owns_stop)}) then {
        [_cdU,"after",[]] call CD_event;
    };
};
CD_poll = {
    private _start = diag_tickTime;
    { [_x,"poll",[],true] call CD_event; } forEach CD_blue;
    private _red = if (CD_gone) then {[]} else {
        CD_red apply {[getPosATL _x,CD_blue find getAttackTarget _x,CD_blue find assignedTarget _x,stance _x,alive _x,local _x]}
    };
    CD_rows pushBack ["tick",time-CD_zero,-1,[_red,1000*(diag_tickTime-_start),diag_frameNo]];
};

CD_refresh = bcombat_fnc_try_refresh_formation;
bcombat_fnc_try_refresh_formation = {
    if (canSuspend) exitWith {_this call CD_refresh};
    private _cdRefreshed = _this call CD_refresh;
    if (_cdRefreshed) then { [_this select 0,"refresh",[]] call CD_event; };
    _cdRefreshed
};
CD_unstuck = bcombat_fnc_unstuck_unit;
bcombat_fnc_unstuck_unit = {
    if (canSuspend) exitWith {_this call CD_unstuck};
    private _cdU = _this select 0;
    private _cdPlan = [currentCommand _cdU,expectedDestination _cdU];
    _this call CD_unstuck;
    if (_cdPlan isNotEqualTo [currentCommand _cdU,expectedDestination _cdU]) then {
        [_cdU,"unstuck",_cdPlan] call CD_event;
    };
};
