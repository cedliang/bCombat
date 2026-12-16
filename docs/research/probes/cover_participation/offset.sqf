// The mission offers a predetermined animation at fixed times only.
// Never walk, reissue a missed pulse or modify a task, claim, reservation or AI lock.
CP_adjust = {
    params ["_id","_u","_plan","_reset"];
    private _t = time-CP_zero;
    private _scheduled = _plan select 11;
    private _cycle = _scheduled findIf {round _t == (_x select _reset)};
    private _verb = _plan select 10;
    if (_reset) then { _verb = ["AdjustL","AdjustR"] select (_verb=="AdjustL") };
    private _pose = animationState _u;
    private _neutral = ["amovpknlmstpsraswrfldnon","amovpercmstpsraswrfldnon"];
    private _enter = _neutral find _pose;
    private _start = _u getVariable ["CP_lastAdjustment",[-1,-1]];
    private _expected = format ["aadj%1mstpsraswrfld%2",
        ["pknl","perc"] select ((_start select 1)==1),
        ["left","right"] select ((_plan select 10)=="AdjustR")];
    private _owned = [_u] call bcombat_fnc_cover_owns_stop;
    private _claim = [_u] call bcombat_fnc_cover_hold;
    private _epoch = [_u] call bcombat_fnc_cover_halt_epoch;
    private _permitted = [_u] call bcombat_fnc_can_move_to_cover;
    private _wp = group _u call bcombat_fnc_group_get_waypoint;
    private _task = [_u] call bcombat_fnc_task_get_name;
    private _reason = switch (true) do {
        case (_cycle<0): {"unassigned"};
        case (!([_u] call bcombat_fnc_is_ai_unit)): {"unavailable"};
        case (!_owned || {currentCommand _u!="STOP"} || {_epoch<0} || {count _claim<7}): {"no Halt"};
        case (!(_wp select 3) || {!_permitted} || {!(_u checkAIFeature "ANIM")}): {"restricted"};
        case ([_u] call bcombat_fnc_cover_moving || {vectorMagnitude velocity _u >= .3}): {"moving"};
        case ([_u] call bcombat_fnc_has_task): {"busy"};
        case (_reset && {_start select 0 != _cycle}): {"no entry"};
        case (_reset && {_pose!=_expected}): {"changed pose"};
        case (!_reset && {_enter<0}): {"other pose"};
        default {""};
    };
    CP_rows pushBack ["pulse",_id,_t,_cycle,_reset,_verb,_reason,_pose,_task,_owned,
        _epoch,_permitted,_wp select 3,currentCommand _u,getPosASL _u vectorDiff ((CP_lanes select _id) select 3)];
    if (_reason=="") then {
        _u playActionNow _verb;
        _u setVariable ["CP_lastAdjustment",[[_cycle,_enter],[-1,-1]] select _reset];
    };
};
