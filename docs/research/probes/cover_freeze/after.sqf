// One diagnostic intervention at most. Only these disposable native lanes receive it.
params ["_u", "_s", "_goal", "_name", "_burst", "_start", "_arm"];
if (_u getVariable ["BCR_changed", false]) exitWith {};
private _when = time - (_u getVariable "BCR_orderAt");
private _d = _u distance2D _start;
private _act = false;
switch (_case) do {
    case "wallQuiet": {
        if (_name == "emptyDirect" && { _when >= 1 }) then {
            _u setDestination [_goal,"LEADER DIRECT",true];
            _act = true;
        };
    };
    case "sequence";
    case "sequenceBend": {
        private _delay = switch (_name) do {
            case "first": { 0.05 };
            case "loose"; case "quarter": { 0.25 };
            case "one": { 1 };
            case "two": { 2 };
            case "three": { 3 };
            default { 99 };
        };
        if (_when >= _delay) then {
            _u setDestination [_goal, "LEADER DIRECT", _name != "loose"];
            _act = true;
        };
    };
    case "orders": {
        if (_when < 0.25) exitWith {};
        private _mode = switch (_name) do {
            case "noPlan": { "DoNotPlan" };
            case "noPlanFormation": { "DoNotPlanFormation" };
            case "direct": { "LEADER DIRECT" };
            case "planned": { "LEADER PLANNED" };
            case "formation": { "FORMATION PLANNED" };
            default { "" };
        };
        if (_mode != "") then { _u setDestination [_goal, _mode, true]; _act = true };
        if (_name == "moveTo") then { _u moveTo _goal; _act = true };
    };
    case "recover": {
        if (_name == "base" || { _when < 2.5 || { _d >= 0.8 } }) exitWith {};
        if (_name in ["lateFSM","lateBoth","retryFSM","retryBoth"]) then { _u disableAI "FSM" };
        if (_name in ["lateAware","lateBoth","retryAware","retryBoth"]) then {
            _u disableAI "AUTOCOMBAT";
            _u setCombatBehaviour "AWARE";
        };
        if (_name == "lateCrouch") then { _u setUnitPosWeak "Middle" };
        if (_name find "retry" == 0) then { _u doMove _goal };
        _act = true;
    };
    default {
        private _path = count (_u getVariable "BCR_path") > (_u getVariable "BCR_firstPath");
        if ((_name in ["fsmPath", "awarePath", "safePath", "carePath", "single", "careNoLock"] && { _path })
            || { _name == "tenth" }
            || { _name in ["fsmMotion", "awareMotion", "careMove"] && { _d >= 0.8 } }) then {
            if (_name find "fsm" == 0) then {
                _u enableAI "FSM";
            } else {
                _u setCombatBehaviour "COMBAT";
                if !(_name in ["single","careNoLock"]) then { _u enableAI "AUTOCOMBAT" };
            };
            _act = true;
        };
    };
};
if (_act) then {
    _u setVariable ["BCR_changed", true];
    _rows pushBack ["action", _arm, time - _t0, _d, _u distance2D _goal, getUnitState _u, currentCommand _u, expectedDestination _u];
};
