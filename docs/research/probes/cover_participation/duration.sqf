// Timing control only. Use the same task window or offer one return to the
// original holder at a known time. Neither arm can launch a second task.
CP_trialDuration = {
    params ["_u","_arm","_stamp"];
    if (_arm!="long") exitWith {};
    private _state = _u getVariable "bcombat_fire_state";
    _state set ["CP_previous",[_stamp,time+8]];
};

CP_trialCheck = {
    params ["_u","_state"];
    private _saved = _state getOrDefault ["CP_previous",[]];
    if (_saved isEqualTo []) exitWith {};
    private _id = (_u getVariable "CP_trial") select 0;
    private _t = time-CP_zero;
    if (([_u] call CP_stamp)!=(_saved select 0) || {isNil {_u getVariable "CP_rise"}}) exitWith {
        if (count _saved==3 && {(_state get "pauseUntil")==(_saved select 1)}) then {
            _state set ["pauseUntil",_saved select 2];
            CP_rows pushBack ["revoke",_id,_t];
        };
        _state deleteAt "CP_previous";
    };
    if (count _saved==2 && {_state get "paused"}) then {
        private _old = _state get "pauseUntil";
        _saved pushBack _old;
        _state set ["pauseUntil",_old max (_saved select 1)];
        CP_rows pushBack ["extend",_id,_t,_old-CP_zero,(_state get "pauseUntil")-CP_zero,
            (_state get "hardEnd")-CP_zero];
    };
};

CP_adjust = {
    params ["_id","_u","_plan"];
    if ((_plan select 10)!="late") exitWith {};
    private _stamp = _u getVariable ["CP_late",-1];
    _u setVariable ["CP_late",nil];
    private _why = switch (true) do {
        case (_stamp<0): {"not deferred"};
        case (([_u] call CP_stamp)!=_stamp): {"new owner"};
        case ([_u] call bcombat_fnc_has_task): {"busy"};
        case (!([_u] call CP_consent)): {"restricted"};
        case (animationState _u!="aadjpknlmstpsraswrfldup"): {"other pose"};
        default {""};
    };
    CP_rows pushBack ["lateReturn",_id,time-CP_zero,_why,animationState _u,[_u] call CP_stamp,
        [_u] call CP_features,[_u] call bcombat_fnc_task_get_name];
    if (_why=="") then { _u playActionNow "AdjustB" };
};
