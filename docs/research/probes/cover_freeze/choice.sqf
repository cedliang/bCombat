// One extra check on existing outdoor finalists. No new destinations or orders.
// The normal movement owner checks the actual winner from scratch at dispatch.
BCR_evaluate = bcombat_fnc_cover_evaluate;
BCR_testAlternative = {
    params ["_unit","_enemy","_intent","_pool","_options","_stances",["_switch",0],["_contact",false]];
    if (_contact || { _unit getVariable ["BCR_arm",""] != "nextBend" }) exitWith {};
    private _top = [_options] call bcombat_fnc_utility_best;
    if (_top isEqualTo [] || { _top select 0 != "cover" }) exitWith {};
    private _current = _top select 2;
    if (_current select 2 != 2 || { isNull (_current select 1) }) exitWith {};
    private _credit = bcombat_cover_approach_bonus;
    private _others = _options select {
        _x select 0 == "cover" && { (_x select 1) + _credit > (_top select 1) }
        && { private _which = _x select 2;
            _which select 2 == 2 && { !isNull (_which select 1) } && { _which select 1 != _current select 1 }
            && { private _m = _which select 3;
                _m get "class" == "hard" && { _m get "height" == "full" } && { _m get "routeStatus" == "sampled" }
            }
        }
    };
    if (_others isEqualTo []) exitWith {};
    private _second = [_others] call bcombat_fnc_utility_best;
    private _offer = _second select 2;
    private _meta = _offer select 3;
    private _score = _second select 1;
    private _now = diag_tickTime;
    private _frame = diag_frameNo;
    private _base = [_unit,_current select 0,"",18,true] call BCR_originalHop;
    private _why = "unneeded";
    private _added = 0;
    private _path = [];
    if (_base get "why" in ["obstacle","low obstacle","too far"]) then {
        private _test = [_unit,_offer select 0,"",18,true] call BCR_originalHop;
        _why = _test get "why";
        if (_why == "") then {
            _path = _test get "path";
            private _back = if (count _path > 1) then { _path select 0 } else { getPosASL _unit };
            private _end = _test get "dest";
            private _short = _end vectorAdd ((vectorNormalized (_back vectorDiff _end)) vectorMultiply 0.50);
            _short set [2,getTerrainHeightASL _short];
            private _threatASL = _meta get "threatASL";
            if ([_short,0.60,_threatASL,_unit,_enemy,true] call bcombat_fnc_cover_destination_protected &&
                { [_short,1.35,_threatASL,_unit,_enemy,true] call bcombat_fnc_cover_destination_protected }) then {
                _added = _credit;
                (_meta get "terms") set ["access",_added];
                _meta set ["score",_score + _added];
                _second set [1,_score + _added];
            } else { _why = "exposed short" };
        };
    };
    (_unit getVariable "BCR_checks") pushBack [time,"alternative",_current select 0,_top select 1,
        _base get "why",_offer select 0,_score,_why,_added,count _path,(diag_tickTime - _now)*1000,diag_frameNo - _frame];
};
bcombat_fnc_cover_evaluate = {
    private _result = _this call BCR_evaluate;
    _this call BCR_testAlternative;
    _result
};
