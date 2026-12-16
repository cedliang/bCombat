// Registered only in the opt-in mission, at the point the stock task would stand up.
// Exactly one opportunity per actor. No timer, new task or forced return.
CP_peekTry = {
    params ["_u","_enemy","_stance","_next"];
    (_u getVariable ["CP_trial",[-1,true]]) params ["_id","_east"];
    if (_east || {!CP_live} || {_stance!="Middle"} || {_next!="Up"} ||
        {_u getVariable ["CP_triedRise",false]}) exitWith {false};
    private _owner = [_u] call CP_stamp;
    if (_owner<0) exitWith {false};
    _u setVariable ["CP_triedRise",true];
    private _caseArm = (CP_design select _id) select 10;
    private _record = [_u] call CP_opening;
    private _ordinary = _record select 0;
    private _candidate = _ordinary=="ok" && {
        ((_record select 6) select 1) params ["","_blocked","_eye","_extra"];
        _blocked==3 && {_eye>.5} && {_extra>.5}
    };
    private _task = _u getVariable ["bcombat_task",[]];
    private _why = switch (true) do {
        case (!([_u] call CP_consent)): {"restricted"};
        case ((_task param [1,""])!="bcombat_fnc_task_fire"): {"different task"};
        case (_enemy!=([_u,_u findNearestEnemy _u] call bcombat_fnc_initiative_target)): {"other focus"};
        case (_ordinary!="ok"): {_ordinary};
        case (_caseArm in ["stock","repeat"]): {"control"};
        case (_caseArm=="continue"): {"wait once"};
        case (_caseArm=="choose" && {!_candidate}): {"keep stand"};
        default {""};
    };
    CP_rows pushBack ["offerRise",_id,time-CP_zero,_caseArm,_owner,_why,_candidate,_record,
        animationState _u,unitPos _u,_u getVariable ["bcombat_stance",""],[_u] call CP_features];
    if (_why!="") exitWith {_why=="wait once"};
    if (_caseArm=="long") then { [_u,_caseArm,_owner] call CP_trialDuration };
    _u setVariable ["CP_rise",[_owner,_task select 0]];
    _u setVariable ["bcombat_peek_stance","Middle"];
    _u playActionNow "AdjustF";
    true
};

CP_peekClear = {
    params ["_u","_handle","_interrupted","_cause","_marker","_before"];
    private _owner = _u getVariable ["CP_rise",[]];
    if (_owner isEqualTo []) exitWith {};
    _u setVariable ["CP_rise",nil];
    private _why = switch (true) do {
        case (_interrupted): {"preempted"};
        case ((_owner select 1) isNotEqualTo _handle): {"new task"};
        case (([_u] call CP_stamp)!=(_owner select 0)): {"new owner"};
        case (!([_u] call CP_consent)): {"restricted"};
        case (_marker!="Middle"): {"marker gone"};
        case (animationState _u!="aadjpknlmstpsraswrfldup"): {"other pose"};
        default {""};
    };
    private _id = (_u getVariable "CP_trial") select 0;
    if (_why=="" && {_cause=="task end"} && {time-CP_zero<22} && {((CP_design select _id) select 10)=="late"}) then {
        _u setVariable ["CP_late",_owner select 0];
        _why = "deferred";
    };
    CP_rows pushBack ["clearRise",_id,time-CP_zero,_cause,_why,
        animationState _u,[_u] call CP_stamp,[_u] call CP_features,_before,getForcedSpeed _u,unitPos _u,
        _u getVariable ["bcombat_stance",""]];
    if (_why=="") then { _u playActionNow "AdjustB" };
};
CP_savedUpdate = bcombat_fnc_task_fire_update_peek;
CP_savedClear = bcombat_fnc_peek_clear;
CP_savedTask = bcombat_task_registry get "bcombat_fnc_task_fire";
bcombat_fnc_task_fire_update_peek = CP_update;
bcombat_fnc_peek_clear = {
    private _cpU = _this select 0;
    if (isNil "_cpEnding" && {!(isNil {_cpU getVariable "CP_rise"})}) then {
        [_cpU,(_cpU getVariable ["bcombat_task",[]]) param [0,scriptNull],false,"clear",
            _cpU getVariable ["bcombat_peek_stance",""],getForcedSpeed _cpU] call CP_peekClear;
    };
    _this call CP_savedClear
};
bcombat_task_registry set ["bcombat_fnc_task_fire",[CP_savedTask select 0,{
    params ["_cpU","_cpTask","_cpInterrupted"];
    // Preserve the marker. Stock cleanup clears it and restores the task's own
    // speed limit. Test actual authority again only after that synchronous return.
    private _cpEnding = true;
    private _cpMarker = _cpU getVariable ["bcombat_peek_stance",""];
    private _cpBefore = getForcedSpeed _cpU;
    _this call (CP_savedTask select 1);
    [_cpU,_cpTask select 0,_cpInterrupted,"task end",_cpMarker,_cpBefore] call CP_peekClear;
}]];
CP_decisionEnd = {
    bcombat_fnc_task_fire_update_peek = CP_savedUpdate;
    bcombat_fnc_peek_clear = CP_savedClear;
    bcombat_task_registry set ["bcombat_fnc_task_fire",CP_savedTask];
};
