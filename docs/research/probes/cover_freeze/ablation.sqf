// Remove one possible source of interference at a time. Keep the cover owner and native travel.
BCR_originalAccumulate = bcombat_fnc_suppression_accumulate;
bcombat_fnc_suppression_accumulate = {
    if ((_this select 0) getVariable ["BCR_arm", ""] in ["zeroHit","zeroFocusHit"]) exitWith { false };
    _this call BCR_originalAccumulate
};
BCR_originalStance = bcombat_fnc_stance_set;
bcombat_fnc_stance_set = {
    params ["_u"];
    private _st = _this call BCR_originalStance;
    if ([_u] call bcombat_fnc_cover_moving && { _st != "" }) then {
        private _label = _u getVariable ["BCR_arm", ""];
        if (_label in ["onceHit","bothHit","autoHit"]) then { _st = "" };
        if (_label == "lowHit") then { _st = "Middle" };
        (_u getVariable "BCR_checks") pushBack [time, "posture", _st];
    };
    _st
};
BCR_originalSave = bcombat_fnc_save_ai_state;
bcombat_fnc_save_ai_state = {
    params ["_u", "_key", "_features"];
    private _args = +_this;
    if (_key == "bcombat_task_ai_state" && { _u getVariable ["BCR_arm",""] in ["targetHit","bothHit"] }
        && { _features isEqualTo ["TARGET","AUTOTARGET"] }) then {
        _args set [2, []];
        (_u getVariable "BCR_checks") pushBack [time, "keep targeting"];
    };
    _args call BCR_originalSave
};
