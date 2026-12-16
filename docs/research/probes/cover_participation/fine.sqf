// A mission offers a single action. No response from the observer or evaluation can issue one.
CP_adjust = {
    params ["_id","_u","_plan","_back"];
    private _arm = _plan select 10;
    if (_back && {(_arm=="nudge")!=(round (time-CP_zero) in [9,13])}) exitWith {};
    if (_back && {(_arm=="late")!=(round (time-CP_zero)==27)}) exitWith {};
    if (!_back && {!isNil "CP_opening"}) then {
        private _t = diag_tickTime;
        private _record = [_u] call CP_opening;
        CP_rows pushBack ["forecast",_id,time-CP_zero,_record,1000*(diag_tickTime-_t)];
    };
    private _tag = _plan select 3;
    private _normal = ["amovpknlmstpsraswrfldnon","amovpercmstpsraswrfldnon"] select (_tag=="UP");
    private _actual = animationState _u;
    private _state = ["RifleKneelActions","RifleStandActions"] select (_tag=="UP");
    private _verb = switch (_arm) do {
        case "late";
        case "up": {"AdjustF"};
        case "down": {"AdjustB"};
        case "rise": {"UP"};
        case "lower": {"DOWN"};
        case "nudge";
        case "edge": {"AdjustR"};
        default {""};
    };
    private _coarse = _verb in ["UP","DOWN"];
    private _expected = if (_coarse) then {
        ["amovpercmstpsraswrfldnon","amovppnemstpsraswrfldnon"] select (_verb=="DOWN")
    } else {
        toLower getText (configFile >> "CfgMovesMaleSdr" >> "Actions" >> _state >> _verb)
    };
    if (_back) then {
        _verb = switch (_verb) do {
            case "AdjustF": {"AdjustB"};
            case "AdjustB": {"AdjustF"};
            case "AdjustR": {"AdjustL"};
            default {_tag};
        };
    };
    private _held = [_u] call bcombat_fnc_cover_owns_stop && {currentCommand _u=="STOP"}
        && {count ([_u] call bcombat_fnc_cover_hold)>=7} && {[_u] call bcombat_fnc_cover_halt_epoch>=0};
    private _allowed = [_u] call bcombat_fnc_can_move_to_cover && {_u checkAIFeature "ANIM"}
        && {(group _u call bcombat_fnc_group_get_waypoint) select 3};
    private _task = [_u] call bcombat_fnc_task_get_name;
    private _why = switch (true) do {
        case (_arm in ["stay","repeat"]): {"control"};
        case (!([_u] call bcombat_fnc_is_ai_unit)): {"unavailable"};
        case (!_held): {"no Halt"};
        case (!_allowed): {"restricted"};
        case ([_u] call bcombat_fnc_cover_moving || {vectorMagnitude velocity _u>=.3}): {"moving"};
        case ([_u] call bcombat_fnc_has_task): {"busy"};
        case (_back && {!(_u getVariable ["CP_sent",false])}): {"no entry"};
        case (_actual!=([_normal,_expected] select _back)): {"other pose"};
        default {""};
    };
    CP_rows pushBack ["fine",_id,time-CP_zero,_back,_verb,_why,_actual,_expected,_task,_held,_allowed,
        getPosASL _u vectorDiff ((CP_lanes select _id) select 3),unitPos _u,getLeaning _u];
    if (_why=="") then {
        if (_coarse) then { _u setUnitPos _verb } else { _u playActionNow _verb };
        _u setVariable ["CP_sent",!_back];
    };
};

CP_finePose = {
    params ["_id","_u","_t"];
    CP_rows pushBack ["lean",_id,_t,getLeaning _u];
};
