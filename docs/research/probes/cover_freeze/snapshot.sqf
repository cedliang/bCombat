// Same readout for the regular clock and the autonomous corner comparison.
// Called in the sampling scope with the current lane, expected destination and log.
private _rel = getPosATL _u vectorDiff _start;
private _own = !_native && { [_u] call bcombat_fnc_cover_moving };
private _hop = !_native && { [_u] call bcombat_fnc_hop_active };
private _knowledge = -1;
private _exposed = if (isNil { _u getVariable "BCR_eye" }) then {
    _knowledge = _u knowsAbout _s;
    [_u, _s] call BCB_isExposed
} else {
    private _h = [1,0.35] select (stance _u == "PRONE");
    (lineIntersectsSurfaces [_u getVariable "BCR_eye", getPosASL _u vectorAdd [0,0,_h], _u, _s, true, 1, "FIRE", "GEOM"]) isEqualTo []
};
_rows pushBack ["sample", _arm, time - _t0, _rel select 0, _rel select 1, _u distance2D _goal,
    vectorMagnitude velocity _u, getDir _u, stance _u, currentCommand _u, getUnitState _u,
    _ed param [1, ""], (_ed param [0, [0,0,0]]) distance2D _goal, getSuppression _u,
    _u getVariable ["bcombat_suppression_level", 0], _knowledge, behaviour _u, unitCombatMode _u,
    _u checkAIFeature "TARGET", _u checkAIFeature "AUTOTARGET", getForcedSpeed _u,
    _exposed, _own, _hop, count (_u getVariable "BCR_rounds"),
    animationState _u, _u checkAIFeature "MOVE", _u checkAIFeature "PATH", weaponLowered _u,
    _u checkAIFeature "FSM", _u checkAIFeature "AUTOCOMBAT", _u checkAIFeature "FIREWEAPON",
    _u checkAIFeature "SUPPRESSION", unitPos _u];
