// Recreate the previous command sequence. Check DELAY rather than assuming the short order causes it.
params ["_u", "_s", "_goal", "_name", "_burst", "_start", "_arm"];
if (_name == "unchanged") exitWith {};
if (_tick == 15) then {
    private _here = getPosATL _u;
    private _short = _here vectorAdd ((vectorNormalized (_goal vectorDiff _here)) vectorMultiply 4);
    _u setVariable ["BCR_short", _short];
    _rows pushBack ["short", _arm, _t, getUnitState _u, _short, _u distance2D _goal];
    _u doMove _short;
};
if (_tick == 32) then {
    private _short = _u getVariable "BCR_short";
    _rows pushBack ["before", _arm, _t, getUnitState _u, currentCommand _u, _u distance2D _short, _u distance2D _goal];
    if (_name == "leaveShort") exitWith {};
    if (_name in ["awareRetry","careRetry","careUnit","careGroup"]) then {
        _u disableAI "AUTOCOMBAT";
        _u setCombatBehaviour (["CARELESS","AWARE"] select (_name == "awareRetry"));
        if (_name == "careGroup") then { (group _u) setBehaviour "CARELESS" };
        _u setVariable ["BCR_beforeRetry", count (_u getVariable "BCR_path")];
    };
    private _to = switch (_name) do {
        case "againShort": { _short };
        case "east": { _u getPos [10, _sign * 90] };
        default { _goal };
    };
    _u doMove _to;
    _rows pushBack ["retry", _arm, _t, _to];
};
if (_tick > 32 && { _name in ["awareRetry", "careRetry"] } && { !(_u getVariable ["BCR_changed", false]) }
    && { count (_u getVariable "BCR_path") > (_u getVariable "BCR_beforeRetry") || { _tick >= 42 } }) then {
    _u setCombatBehaviour "COMBAT";
    _u enableAI "AUTOCOMBAT";
    _u setVariable ["BCR_changed", true];
    _rows pushBack ["action", _arm, _t, _u distance2D _start, _u distance2D _goal, getUnitState _u];
};
