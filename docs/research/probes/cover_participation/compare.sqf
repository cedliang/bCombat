
// The collector and its terrain fallback run once. The variants price copies
// of the same retained pool plus, where specified, this wall's positive losers.
CP_copyOption = {
    params ["_ret"];
    if (_ret isEqualTo []) exitWith { [] };
    _ret params ["_pos","_obj","_kind","_m"];
    private _meta = createHashMapFromArray ((keys _m) apply { [_x,_m get _x] });
    if ("terms" in _m) then {
        private _t = _m get "terms";
        _meta set ["terms",createHashMapFromArray ((keys _t) apply { [_x,_t get _x] })];
    };
    [_pos,_obj,_kind,_meta]
};

CP_price = {
    params ["_actor","_other","_intent","_pool","_options","_stances"];
    _pool params ["_here","_anchor","_range","_reservations","_stock"];
    private _wider = _stock apply {_x};
    {
        private _c = _x select 1;
        if (_stock findIf {(_x select 1) select 1 == (_c select 1) &&
            {((_x select 1) select 0) isEqualTo (_c select 0)}} < 0) then {
            _wider pushBack _x;
        };
    } forEach _cpPoints;
    if (!CP_light) then {
        CP_rows pushBack ["pool",_cpId,_intent,_here vectorDiff _cpBase,_anchor select 0,
            if (_anchor select 0) then {(_anchor select 1) vectorDiff _cpBase} else {[]},
            _stances,count _stock,count _wider,diag_frameNo,_cpWide];
        private _variants = ["stock","priced","wide","full","path","view"];
        if (_cpReverse) then { reverse _variants };
        {
            private _arm = _x;
            private _all = _arm in ["priced","full","path","view"];
            private _inputs = [_stock,_wider] select !(_arm in ["stock","priced"]);
            private _trial = _inputs apply {[_x select 0,[_x select 1] call CP_copyOption]};
            private _list = _options apply {
                [_x select 0,_x select 1,[_x select 2] call CP_copyOption,_x select 3]
            };
            private _cpRouteQuota = [count _trial,0] select (_arm=="view");
            private _permitted = [_stances,[]] select (_arm=="path");
            private _counts = [_actor,_other,_intent,[_here,_anchor,_range,_reservations,_trial],_list,
                _permitted] call ([CP_stockEval,CP_full] select _all);
            private _winner = [_list] call bcombat_fnc_utility_best;
            private _idx = _list find _winner;
            CP_rows pushBack ["choice",_cpId,_arm,_idx,_counts,count _list,diag_frameNo];
            {
                _x params ["_kind","_score","_payload"];
                private _info = [];
                if (_payload isNotEqualTo []) then {
                    _payload params ["_p","_obj","","_meta"];
                    private _terms = _meta get "terms";
                    _info = [_p vectorDiff ASLToAGL _cpBase,_meta get "height",_meta get "routeStatus",
                        _meta get "engageStatus",_meta get "engage",typeOf _obj,
                        ["base","bonus","travel","exposure","direction","vertical","slot","path","engage"]
                            apply { _terms getOrDefault [_x,0] }];
                };
                CP_rows pushBack ["price",_cpId,_arm,_forEachIndex,_kind,_score,_info];
            } forEach _list;
        } forEach _variants;
    };

    // Evaluate and return the assigned list with normal budgets and tie rules.
    if (_cpWide) then { _pool set [4,_wider] };
    private _used = _this call CP_stockEval;
    private _best = [_options] call bcombat_fnc_utility_best;
    CP_rows pushBack ["actual",_cpId,_intent,_cpWide,_options find _best,_used,count _options,
        _best select 0,_best select 1,if (_best select 0=="cover") then {
            ((_best select 2) select 0) vectorDiff ASLToAGL _cpBase
        } else {[]},diag_frameNo];
    _used
};

CP_select = {
    params ["_cpId","_actor","_cpObject","_cpBase","_plan"];
    private _mode = _plan select 4;
    private _cpWide = (_plan select 10)=="wide";
    private _cpReverse = _cycles mod 2==0;
    private _cpPoints = [];
    private _target = _actor findNearestEnemy _actor;
    if (isNull _target || { ([_actor,_actor targetKnowledge _target,time] call bcombat_fnc_sight_fix) isEqualTo [] }) exitWith {
        CP_rows pushBack ["select",_cpId,"no personal fix"];
    };
    private _saved = bcombat_fnc_cover_eval_outdoor;
    CP_stockEval = bcombat_fnc_cover_evaluate;
    if (_cpWide || { !CP_light }) then {
        bcombat_fnc_cover_eval_outdoor = CP_outdoor;
        bcombat_fnc_cover_evaluate = CP_price;
    };
    private _out = if (_mode=="halt") then {
        [_actor,_target,false] call bcombat_fnc_halt_try
    } else {
        // One diagnostic adapter request, no physical event or additional knowledge.
        [_actor,_target,true,false,[],"incoming fire",[6,1] select (_mode=="evade")] call bcombat_fnc_evasive_cover
    };
    bcombat_fnc_cover_eval_outdoor = _saved;
    bcombat_fnc_cover_evaluate = CP_stockEval;
    CP_rows pushBack ["select",_cpId,_out];
};
