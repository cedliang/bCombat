    if (_idx >= 0 && { RC_live && { _rcId mod 10 < 6 } }) then {
        RC_rows pushBack ["confirm",_rcId,_rcSerial,_rcArm,_idx,_why,_legs,
            (_bestCandidate select 0) vectorDiff (_unit getVariable "RC_origin"),
            (getModelInfo _obj) param [0,""],_minDim,_maxDim,diag_frameNo];
    };
