// Single fixed mission stimulus in isolated lanes. The existing cover owner keeps STOP.
// No forced direction, navigation command, claim edit or follow-up correction.
CP_steps = [];
CP_adjust = {
    params ["_id","_u","_plan"];
    private _arm = _plan select 10;
    private _stamp = [_u] call CP_stamp;
    private _task = [_u] call bcombat_fnc_task_get_name;
    private _at = getPosASL _u;
    private _dir = getDir _u;
    private _to = _at vectorAdd [1.6*cos _dir,-1.6*sin _dir,0];
    private _others = (group _u getVariable ["bcombat_cover_blacklist",[]]) select {
        (_x param [2,objNull])!=_u && {(_x select 1)>time}
    };
    private _reason = switch (true) do {
        case (_stamp<0): {"no hold"};
        case (!([_u] call CP_consent)): {"restricted"};
        case ([_u] call bcombat_fnc_has_task): {"busy"};
        case (animationState _u!="amovpknlmstpsraswrfldnon"): {"pose"};
        case (([_u] call bcombat_fnc_hop_eligibility) select 0!=""): {"ineligible"};
        case (getForcedSpeed _u>=0): {"speed limit"};
        case ([_u,_to,(bcombat_hop_gaits get "crouch") select 2] call bcombat_fnc_hop_path_clear!=""): {"blocked"};
        case ([group _u,_to,_others] call bcombat_fnc_cover_is_reserved): {"reserved"};
        case (_arm=="stay"): {"control"};
        default {""};
    };
    CP_rows pushBack ["step",_id,time-CP_zero,_arm,_reason,_stamp,_task,[_u] call CP_features,
        _at vectorDiff ((CP_lanes select _id) select 3),_dir,animationState _u];
    if (_reason=="") then {
        [_u,"CP_savedStep",["MOVE","PATH"]] call bcombat_fnc_save_ai_state;
        _u playMoveNow "AmovPknlMrunSrasWrflDr";
        CP_steps pushBack [_u,_id,_stamp,time+([.35,.30] select (_arm=="short"))];
    };
};
CP_decisionTick = {
    for "_j" from (count CP_steps-1) to 0 step -1 do {
        (CP_steps select _j) params ["_u","_id","_stamp","_due"];
        private _same = ([_u] call CP_stamp)==_stamp;
        private _can = _same && {!([_u] call bcombat_fnc_has_task)} && {_u checkAIFeature "ANIM"};
        if (time>=_due || {!_can}) then {
            private _issued = _can && {animationState _u=="amovpknlmrunsraswrfldr"};
            if (_issued) then {
                _u playMoveNow "AmovPknlMstpSrasWrflDnon";
            };
            [_u,"CP_savedStep"] call bcombat_fnc_restore_ai_state;
            CP_rows pushBack ["brake",_id,time-CP_zero,_same,_can,[_u] call CP_features,animationState _u,_issued];
            CP_steps deleteAt _j;
        };
    };
};
CP_decisionEnd = { [CP_steps isEqualTo [],"unfinished animation release"] call BCT_assertTrue };
