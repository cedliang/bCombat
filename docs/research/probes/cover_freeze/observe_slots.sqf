// Capture eligible cover options after path scoring. The score here still competes with
// holding, continuing, pressing or smoke. The actual first order is observed separately.
BCR_evaluate = bcombat_fnc_cover_evaluate;
bcombat_fnc_cover_evaluate = {
    private _result = _this call BCR_evaluate;
    private _unit = _this select 0;
    private _checks = _unit getVariable ["BCR_checks",[]];
    private _serial = 1 + (_unit getVariable ["BCR_set",0]);
    _unit setVariable ["BCR_set",_serial];
    {
        _x params ["_kind","_total","_payload"];
        if (_kind != "cover") then { continue };
        private _meta = _payload select 3;
        private _terms = _meta get "terms";
        _terms set ["access",_meta getOrDefault ["BCR_access",0]];
        _checks pushBack [time,"scored",_serial,_payload select 0,_total,
            _terms get "bonus",_terms get "travel",_terms get "path",_meta get "routeStatus",
            _terms getOrDefault ["access",0]];
    } forEach (_this select 4);
    _result
};
