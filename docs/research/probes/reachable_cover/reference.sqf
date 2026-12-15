// Evaluate the same perceived snapshot under each budget. This diagnostic never dispatches.
RC_reachable = {
    params ["_actor","_contact","_goal","_point","_here"];
    private _route = [_actor,_goal,"",12,true] call RC_dry;
    if (_route get "why" != "") exitWith { false };
    private _path = _route get "path";
    private _last = AGLToASL _goal;
    private _from = if (count _path == 2) then { _path select 0 } else { _here };
    private _short = _last vectorAdd ((vectorNormalized (_from vectorDiff _last)) vectorMultiply 0.50);
    _short set [2,getTerrainHeightASL _short];
    [_short,0.60,_point,_actor,_contact,true] call bcombat_fnc_cover_destination_protected &&
        { [_short,1.35,_point,_actor,_contact,true] call bcombat_fnc_cover_destination_protected }
};
RC_audit = {
    params ["_unit","_source","_id","_start","_reverse"];
    private _snapshot = [_unit,_source,true,"incoming fire",1,bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
    private _order = ["stock","price","old","estimate","confirm","slots","objects","verify"];
    if (_reverse) then { reverse _order };
    RC_rows pushBack ["snapshot",_id,_snapshot get "source",_snapshot get "intent",_snapshot get "search",
        _snapshot get "explicit",_snapshot get "inMotion",_snapshot get "base",_snapshot get "anchor",diag_frameNo];
    {
        private _label = _x;
        private _s = createHashMapFromArray ((keys _snapshot) apply { [_x,_snapshot get _x] });
        private _arm = if (_label in ["stock","price","old"]) then { "A" } else {
            ["G","K"] select (_label == "confirm")
        };
        _unit setVariable ["RC_arm",_arm];
        private _rcAllPoints = _label in ["old","slots","objects","verify"];
        private _rcAllObjects = _label in ["objects","verify"];
        private _rcVerify = _label == "verify";
        RC_expanded = [];
        RC_auditPlans = 0;
        RC_auditPass = 0;
        private _all = _rcAllPoints || { _label == "price" };
        bcombat_fnc_cover_evaluate = [RC_budget,RC_all] select _all;
        private _held = [_s] call bcombat_fnc_cover_held;
        private _result = [_s,_held] call bcombat_fnc_cover_choose;
        bcombat_fnc_cover_evaluate = RC_budget;
        _result params ["_best","_options","","_counts"];
        private _pick = _options find _best;
        RC_rows pushBack ["audit",_id,_label,_pick,_counts,count _options,_s get "search",diag_frameNo,RC_auditPlans,RC_auditPass,RC_expanded];
        {
            _x params ["_kind","_score","_payload"];
            private _more = [];
            if (_kind == "cover") then {
                private _meta = _payload select 3;
                private _o = _payload select 1;
                _more = [(_payload select 0) vectorDiff _start,_payload select 2,_meta getOrDefault ["rcIndex",-100],
                    if (isNull _o) then { [] } else { (getPosATL _o) vectorDiff _start },
                    (_meta get "terms") get "path",_meta get "routeStatus"];
            };
            RC_rows pushBack (["auditOption",_id,_label,_forEachIndex,_kind,_score]+_more);
        } forEach _options;
    } forEach _order;
    _unit setVariable ["RC_arm","A"];
};
{
    _x params ["_u","_s","_start"];
    isNil { [_u,_s,_forEachIndex,_start,_cycles mod 2 == 0] call RC_audit };
    sleep 0.1;
} forEach _jobs;
"after" call _audit;
RC_rows pushBack ["referenceEnd",RC_fires];
bcombat_allow_halt_cover = _allowHalt;
[_all] call BCT_cleanup;
true
