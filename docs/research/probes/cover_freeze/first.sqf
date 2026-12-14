// A single order at the first near event. Leave the test soldier out of bCombat.
params ["_u"];
_u addEventHandler ["Suppressed", {
    params ["_u"];
    _u removeEventHandler ["Suppressed", _thisEventHandler];
    private _name = _u getVariable "BCR_arm";
    private _goal = _u getVariable "BCR_goal";
    (_u getVariable "BCR_checks") pushBack [time,"cue",behaviour _u,currentCommand _u,
        vectorMagnitude velocity _u,_u distance2D _goal,bcombat_allowed_sides isEqualTo [civilian]];
    _u disableAI "TARGET";
    _u disableAI "AUTOTARGET";
    _u doWatch objNull;
    if (_name == "inPath") exitWith { [_u,_goal,_name] call BCR_bound };
    if (_name == "aware") then {
        _u disableAI "AUTOCOMBAT";
        _u setCombatBehaviour "AWARE";
    };
    _u doMove _goal;
}];
