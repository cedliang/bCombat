// Observe a sustained halt both with and without a one-off intervention.
// Do not use the source position, the exposure ray, or the state label to trigger recovery.
params ["_u", "_s", "_goal", "_name", "_burst", "_start", "_arm"];
private _rescue = _case == "rescue";
if (_u getVariable ["BCR_changed", false] || { _tick > ([65,80] select _rescue) }) exitWith {};
private _heading = getDir _u;
private _rounds = count (_u getVariable "BCR_rounds");
if (_rescue) then { _goal = [_u] call bcombat_fnc_cover_target };
if (_rescue && {
    _goal isEqualTo [] || { stance _u != "STAND" } || { !([_u,"move"] call bcombat_fnc_owner_holds) }
    || { !(([_u,"trigger",""] call bcombat_fnc_cover_field) in ["hit","incoming fire"]) }
    || { time - (_u getVariable ["bcombat_suppression_time",-100]) > 2 }
    || { ((expectedDestination _u) param [0,[0,0,0]]) distance2D _goal > 1.5 }
}) exitWith { _u setVariable ["BCR_slow",nil] };
if (!(local _u && { alive _u } && { [_u] call bcombat_fnc_cover_moving }
    && { !([_u] call bcombat_fnc_hop_active) } && { currentCommand _u == "MOVE" }
    && { _u distance2D _goal > 8 && { vectorMagnitude velocity _u < 0.5 } }
    && { _u checkAIFeature "AUTOCOMBAT" && { behaviour _u in ["COMBAT","AWARE"] } }
    && { !([_u] call bcombat_fnc_in_engine_attack) }
    && { [_u, _goal] call bcombat_fnc_can_move_to_cover })) exitWith {
    _u setVariable ["BCR_slow",nil];
};
private _ref = _u getVariable ["BCR_slow", []];
if (_ref isEqualTo [] || { _u distance2D (_ref select 1) > 0.4 } || {
    _rescue && {
        _rounds != (_ref select 3) || { (_ref select 4) isNotEqualTo _goal }
        || { abs (((_heading - (_ref select 2) + 540) mod 360) - 180) > 20 }
    }
}) exitWith {
    _u setVariable ["BCR_slow", [_tick, getPosATL _u, _heading, _rounds, _goal]];
};
if (_tick < 35 || { _tick - (_ref select 0) < ([10,12] select _rescue) }) exitWith {};
_u setVariable ["BCR_changed", true];
_rows pushBack ["waiting", _arm, _t, _tick - (_ref select 0), _u distance2D _goal,
    _u distance2D _start, getUnitState _u, stance _u, currentCommand _u, expectedDestination _u];
if (_rescue) then {
    // Would the stock end-of-leg hop have a route now, if it were considered outside 8 m?
    private _snap = [_u,_goal] call BCR_originalHop;
    _rows pushBack ["clearance",_arm,_snap get "why", count (_snap getOrDefault ["path",[]])];
    _rows pushBack ["permission", _arm, _goal, time - (_u getVariable "bcombat_suppression_time"),
        _rounds - (_ref select 3), _heading, _ref select 2, [_u,"move"] call bcombat_fnc_owner_holds];
};
if (_name in ["hit","lightHit","natural","lightPass"]) exitWith {};
if (_name in ["lateCareHit","renewHit","lateCare","renew"]) then {
    _u setVariable ["BCR_window", [time, count (_u getVariable "BCR_path"), "AUTOCOMBAT", behaviour _u, true]];
    private _before = behaviour _u;
    _u setCombatBehaviour "CARELESS";
    (_u getVariable "BCR_checks") pushBack [time,"begin","AUTOCOMBAT",_before,behaviour _u,_u checkAIFeature "AUTOCOMBAT"];
};
if (_name in ["againHit","renewHit","again","renew"]) then {
    [_u, _goal, [_u, "moveStance", "Up"] call bcombat_fnc_cover_field] call bcombat_fnc_cover_travel;
};
if (_name == "lateLowHit") then {
    _u setUnitPosWeak "Middle";
    _u setVariable ["bcombat_stance","Middle"];
};
_rows pushBack ["action", _arm, _t, _u distance2D _start, _u distance2D _goal, getUnitState _u];
