// One object may supply one new finalist. Restore the old winner if the estimate loses
// locally or if the single confirming plan fails. All finals still enter cover_evaluate.
if (_rcCheap && { _rcEligible }) then {
    private _idx = if (isNil "_bestCandidate") then { -100 } else { (_bestCandidate select 3) get "rcIndex" };
    private _why = ["no estimate","old better"] select _rcAdded;
    private _legs = 0;
    private _ms = 0; // timer
    if (_idx >= 0) then {
        _why = "";
        if (_rcArm == "J") then {
            // Test the space across this projected end, from 0.4 m before the near
            // face to the winning addition. One box sweep. No plan or reserved lane.
            private _tick = diag_tickTime; // timer
            private _last = AGLToASL (_bestCandidate select 0);
            private _length = 0.40 + _minDim + ([0.40,0.90,0.12] select _idx);
            private _from = _last vectorAdd ((vectorNormalized _rcNormal) vectorMultiply _length);
            _from set [2,getTerrainHeightASL _from];
            if !([_unit,_from,_last,0.40] call bcombat_fnc_hop_boxes_clear) then { _why = "end blocked" };
            _ms = (diag_tickTime - _tick)*1000; // timer
        };
        if (_rcArm == "K") then {
            private _tick = diag_tickTime; // timer
            private _candidate = _bestCandidate select 0;
            private _plan = [_unit,_candidate,"",12,true] call RC_dry;
            _why = _plan get "why";
            if (_why == "") then {
                private _path = _plan get "path";
                _legs = count _path;
                private _last = AGLToASL _candidate;
                private _back = if (_legs == 2) then { _path select 0 } else { _unitASL };
                private _short = _last vectorAdd ((vectorNormalized (_back vectorDiff _last)) vectorMultiply 0.50);
                _short set [2,getTerrainHeightASL _short];
                if !([_short,0.60,_threatASL,_unit,_enemy,true] call bcombat_fnc_cover_destination_protected &&
                    { [_short,1.35,_threatASL,_unit,_enemy,true] call bcombat_fnc_cover_destination_protected }) then {
                    _why = "exposed short";
                };
            };
            _ms = (diag_tickTime - _tick)*1000; // timer
        };
    };
    RC_rows pushBack ["reduce",_rcId,_rcSerial,_rcObject,_idx,_why,_legs,_ms,_rcBackup param [4,0]]; // timer
    if (_why != "") then {
        if (_rcBackup isEqualTo []) then { _bestCandidate = nil } else { _bestCandidate = _rcBackup };
    };
};
