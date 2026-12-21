// Count controller calls under observation. Nested logging and CPU
// contention are included. No corrected frame cost is inferred.
CD_originalAttack = bcombat_fnc_cover_attack_check;
bcombat_fnc_cover_attack_check = {
    private _actor = _this select 0;
    private _t0 = diag_tickTime;
    _this call CD_originalAttack;
    private _ms = 1000*(diag_tickTime-_t0);
    if (CD_live && {_actor in CD_blue}) then {
        CD_rows pushBack ["cost",time-CD_zero,CD_blue find _actor,["hold",_ms]];
    };
};
CD_originalChoice = bcombat_fnc_cover_attack_choice;
bcombat_fnc_cover_attack_choice = {
    private _t0 = diag_tickTime;
    private _result = _this call CD_originalChoice;
    private _ms = 1000*(diag_tickTime-_t0);
    if (CD_live && {(_this select 0) in CD_blue}) then {
        CD_rows pushBack ["cost",time-CD_zero,CD_blue find (_this select 0),["geometry",_ms,_result select 0]];
    };
    _result
};
CD_originalTravel = bcombat_fnc_cover_travel;
bcombat_fnc_cover_travel = {
    private _t0 = diag_tickTime;
    private _result = _this call CD_originalTravel;
    private _ms = 1000*(diag_tickTime-_t0);
    if (CD_live && {(_this select 0) in CD_blue}) then {
        CD_rows pushBack ["cost",time-CD_zero,CD_blue find (_this select 0),["planner",_ms,_result]];
    };
    _result
};
