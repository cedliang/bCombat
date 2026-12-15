// Executed only in one disposable trace scenario, after AL_rows exists.
// No script is replaced on disk. Rebind the stored task as well as its name.
AL_mark = {
    params ["_actor","_phase","_detail"];
    private _id = _actor getVariable ["AL_site",-1];
    if (_id < 0) exitWith {};
    AL_rows pushBack [_id, _phase, time, diag_frameNo, [
        canSuspend, getPosATL _actor, currentCommand _actor, expectedDestination _actor,
        getForcedSpeed _actor, _actor checkAIFeature "TARGET", _actor checkAIFeature "AUTOTARGET",
        _actor checkAIFeature "MOVE", _actor checkAIFeature "PATH", local _actor,
        [_actor,"move"] call bcombat_fnc_owner_holds, netId assignedTarget _actor, _detail, diag_tickTime
    ]];
};

private _candidate = !isNil "bcombat_fnc_cover_launch";
diag_log format ["[AL_TRACE] %1", _candidate];
call compile preprocessFileLineNumbers (["bench\trace_release.sqf","bench\trace_candidate.sqf"] select _candidate);
(bcombat_task_registry get "bcombat_fnc_task_move_to_cover") set [0, bcombat_fnc_task_move_to_cover];

// Copy the transition before the retry loop mutates its timers in place.
AL_leg = bcombat_fnc_cover_leg_sample;
bcombat_fnc_cover_leg_sample = {
    private _result = _this call AL_leg;
    private _id = _unit getVariable ["AL_site",-1];
    if (_id >= 0) then {
        AL_rows pushBack [_id, "decision", time, diag_frameNo, [
            _this select 1, _this select 2, _this select 4, _this select 5, _this select 6,
            _this select 8, +(_result select 0), _result select 1, _result select 2,
            _reasserts, _reassertNext, _progT, _startDistance, _travelUntil
        ]];
    };
    _result
};
