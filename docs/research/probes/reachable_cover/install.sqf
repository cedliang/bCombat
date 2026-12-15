// Patches exist only for the lifetime of this one disposable mission.
RC_dry = bcombat_fnc_hop_probe;
RC_outdoor = bcombat_fnc_cover_eval_outdoor;
RC_pool = bcombat_fnc_cover_pool;
RC_bound = bcombat_fnc_cover_move_bound;
RC_armFor = {
    params ["_s"];
    if !(_s get "incoming") exitWith { "A" };
    (_s get "unit") getVariable ["RC_arm","A"]
};
bcombat_fnc_cover_pool = {
    private _rcArm = _this call RC_armFor;
    if (_rcArm in ["G","K","M","N","P","J"] && { !bcombat_allow_direct_hop }) then { _rcArm = "A" };
    private _rcState = [0,1];
    _this call RC_pool
};
bcombat_fnc_cover_eval_outdoor = {
    if (isNil "_rcArm" || { _rcArm == "A" && { !RC_detail } }) exitWith { _this call RC_outdoor };
    _this call RC_evaluateObject
};
bcombat_fnc_cover_move_bound = {
    private _limit = _this call RC_bound;
    if (bcombat_allow_direct_hop && { (_this call RC_armFor) in ["C","D","F","S"] }) then {
        _limit = _limit + bcombat_cover_approach_bonus;
    };
    _limit
};
