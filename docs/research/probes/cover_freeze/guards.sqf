// Intervene during the longer hop. This fixture never issues a second cover order.
params ["_u", "_s", "_goal", "_name", "_burst", "_start", "_arm"];
if (_u getVariable ["BCR_changed", false]) exitWith {};
if (_tick == 0) exitWith {
    switch (_name) do {
        case "capHit": { _u forceSpeed 1 };
        case "hurtHit": { _u setDamage 0.55 };
        case "lockHit": { _u disableAI "ANIM" };
    };
    _rows pushBack ["guard", _arm, _t, damage _u, getForcedSpeed _u, _u checkAIFeature "ANIM"];
};
if (_tick != 26 || { !(_name in ["haltHit","newHit","lateHurtHit","lateBlockHit"]) }) exitWith {};
private _running = [_u] call bcombat_fnc_hop_active;
switch (_name) do {
    case "haltHit": { doStop _u };
    case "newHit": { _u doMove (_start vectorAdd [0,-16,0]) };
    case "lateHurtHit": { _u setDamage 0.55 };
    case "lateBlockHit": {
        private _wall = createVehicle ["Land_CncWall4_F", _start vectorAdd [_sign * 10,0,0], [], 0, "CAN_COLLIDE"];
        _wall setDir 90;
        _all pushBack _wall;
    };
};
_u setVariable ["BCR_changed", true];
_rows pushBack ["interrupt", _arm, _t, _running, damage _u, _u distance2D _start];
