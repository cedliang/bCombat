// Diagnostic replay only. No claims, admissions, cooldowns, command writes or feedback.
if (RC_shadow && { RC_live } && { _rcId >= 0 && { _rcId mod 10 < 6 } }
    && { _rcS get "incoming" } && { _rcReady }) then {
    private _rcClone = createHashMapFromArray ((keys _rcS) apply { [_x,_rcS get _x] });
    _rcClone set ["search","ready"];
    _rcClone deleteAt "smoke";
    _rcClone deleteAt "alternative";
    private _rcOverride = ["A","G"] select ((_rcU getVariable "RC_arm") == "A");
    if (RC_lots) then { _rcOverride = ["A","J"] select ((_rcU getVariable "RC_arm") == "A") };
    if (RC_same) then { _rcOverride = "A" };
    if (RC_confirm) then {
        private _baseArm = ["G","J"] select RC_gate;
        _rcOverride = [_baseArm,"K"] select ((_rcU getVariable "RC_arm") == _baseArm);
    };
    private _rcReservations = +((group _rcU) getVariable ["bcombat_cover_blacklist",[]]);
    private _rcHeld = [_rcClone] call bcombat_fnc_cover_held;
    private _rcOther = ([_rcClone,_rcHeld] call RC_choose) select 0;
    private _rcPosition = if ((_rcOther select 0) == "cover") then { ((_rcOther select 2) select 0) vectorDiff _origin } else { [] };
    RC_rows pushBack ["shadow",_rcId,_rcSerial,_rcOverride,_rcOther select 0,_rcOther select 1,_rcPosition,diag_frameNo,_f,
        _rcReservations isEqualTo ((group _rcU) getVariable ["bcombat_cover_blacklist",[]])];
};
