// Observers are installed after selector setup. Only the executor calls the wrapped hop probe.
RC_choose = bcombat_fnc_cover_choose;
bcombat_fnc_cover_choose = {
    private _rcS = _this select 0;
    private _rcU = _rcS get "unit";
    private _rcId = _rcU getVariable ["RC_id",-1];
    private _rcSerial = (_rcU getVariable ["RC_count",0]) + 1;
    _rcU setVariable ["RC_count",_rcSerial];
    private _f = diag_frameNo;
    private _stamp = diag_tickTime;
    private _rcResult = _this call RC_choose;
    private _ms = (diag_tickTime - _stamp)*1000;
    _rcResult params ["_win","_options","","_counts"];
    private _base = _rcS get "base";
    private _origin = _rcU getVariable ["RC_origin",_base];
    private _anchor = _rcS get "anchor";
    private _dest = if ((_win select 0) == "cover") then { ((_win select 2) select 0) vectorDiff _origin } else { [] };
    RC_rows pushBack ["choose",_rcId,_rcSerial,time,_f,diag_frameNo,_ms,_rcS get "trigger",
        _rcS get "search",_rcS get "intent",_rcS get "source",_rcS get "order",_rcS get "mode",
        _rcS get "speed",_rcS get "drive",_rcS get "pressure",_counts,_win select 0,_win select 1,
        _dest,_base vectorDiff _origin,if (_anchor select 0) then { (_anchor select 1) vectorDiff _base } else { [] },
        (_rcS getOrDefault ["smoke",[]]) param [0,""],_rcS get "explicit",_rcS get "canMove"];
    {
        _x params ["_kind","_value","_payload"];
        if (_kind in ["smoke","press"]) then {
            RC_rows pushBack ["option",_rcId,_rcSerial,_kind,_value];
        } else {
            private _m = _payload select 3;
            private _terms = _m get "terms";
            private _parts = ["base","bonus","travel","exposure","direction","vertical","slot","access","switch","path","engage"]
                apply { _terms getOrDefault [_x,0] };
            RC_rows pushBack ["option",_rcId,_rcSerial,_kind,_value,(_payload select 0) vectorDiff _origin,
                _payload select 2,_m get "height",_m getOrDefault ["rcIndex",-100],
                _m get "routeStatus",_m get "engageStatus",_parts,typeOf (_payload select 1)];
        };
    } forEach _options;
    _rcResult
};
RC_note = bcombat_fnc_cover_decision_note;
bcombat_fnc_cover_decision_note = {
    private _s = (_this select 0) select 4;
    private _u = _s get "unit";
    RC_rows pushBack ["apply",_u getVariable ["RC_id",-1],_u getVariable ["RC_count",0],
        time,_this select 1,_s getOrDefault ["admission",""],diag_frameNo];
    _this call RC_note
};
RC_exit = bcombat_fnc_cover_exit;
bcombat_fnc_cover_exit = {
    RC_rows pushBack ["skip",(_this select 0) getVariable ["RC_id",-1],time,_this select 1,_this select 2,_this select 3];
    _this call RC_exit
};
RC_ownerLog = bcombat_fnc_owner_log;
bcombat_fnc_owner_log = {
    _this call RC_ownerLog;
    private _u = _this select 0;
    private _id = _u getVariable ["RC_id",-1];
    if (_id >= 0 && { (_this select 1) == "cover" }) then {
        private _origin = _u getVariable "RC_origin";
        private _goal = [_u] call bcombat_fnc_cover_target;
        private _observer = _u getVariable ["RC_source",objNull];
        private _screened = if (isNull _observer) then { -1 } else { [1,0] select ([_u,_observer] call BCB_isExposed) };
        RC_rows pushBack ["owner",_id,(_u getVariable "bcombat_owner_log") select -1,
            getPosATL _u vectorDiff _origin,if (_goal isEqualTo []) then { [] } else { _goal vectorDiff _origin },diag_frameNo,_screened];
    };
};
bcombat_fnc_hop_probe = {
    private _f = diag_frameNo;
    private _stamp = diag_tickTime;
    private _p = _this call RC_dry;
    private _ms = (diag_tickTime - _stamp)*1000;
    private _u = _this select 0;
    private _id = _u getVariable ["RC_id",-1];
    if (_id >= 0) then {
        private _origin = _u getVariable "RC_origin";
        RC_rows pushBack ["probe",_id,time,count _this,(_this select 1) vectorDiff _origin,_p get "why",
            (_p getOrDefault ["path",[]]) apply { (ASLToAGL _x) vectorDiff _origin },
            _p getOrDefault ["dist",-1],_ms,_f,diag_frameNo];
    };
    _p
};
