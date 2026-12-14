// Mission-only comparisons. Each launch gets one intervention at most.
// Repeat a length refusal. Only the dedicated corner comparisons can consider a bend.
BCR_originalHop = bcombat_fnc_hop_probe;
bcombat_fnc_hop_probe = {
    private _plan = _this call BCR_originalHop;
    private _u = _this select 0;
    private _label = _u getVariable ["BCR_arm", ""];
    private _earlyRoute = count _this == 2 && { _u getVariable ["BCR_earlyRoute",false] };
    if (_earlyRoute) then { _u setVariable ["BCR_earlyRoute",false] };
    private _corner = _earlyRoute || { _label in ["bendHit","farBend","nextBend"] };
    if (count _this == 2 && { _plan get "why" == "too far" }
        && { _corner || { _label in ["longHit", "longPass", "wideHit", "stretch", "stretchHit", "haltHit",
             "newHit", "capHit", "hurtHit", "lateHurtHit", "lateBlockHit", "lockHit"] } }
        && { ([_u, "trigger", ""] call bcombat_fnc_cover_field) in ["hit", "incoming fire"] }
    ) then {
        private _limit = [16,18] select (_earlyRoute || { _label in ["farBend","nextBend"] });
        private _other = [_u, _this select 1, "", _limit, _corner] call BCR_originalHop;
        (_u getVariable "BCR_checks") pushBack [time, ["straight", "bend"] select _corner,
            _other get "why", count (_other getOrDefault ["path",[]]), _limit];
        if (_other get "why" == "") then { _plan = _other };
    };
    if (count _this == 2 && { !isNil { _u getVariable "BCR_checks" } }) then {
        (_u getVariable "BCR_checks") pushBack [time, "initial", _plan get "why", _this select 1];
    };
    _plan
};

BCR_originalTravel = bcombat_fnc_cover_travel;
bcombat_fnc_cover_travel = {
    params ["_u", "_goal"];
    private _label = _u getVariable ["BCR_arm", ""];
    if (_label == "orderHit" && { isNil { _u getVariable "BCR_gate" } }) then {
        _u setVariable ["BCR_gate",time];
    };
    if (_label == "pathHit") then { _u setVariable ["BCR_listen",true] };
    if (_u getVariable ["BCR_monitor",false]) then { [_u,_goal] call BCR_firstTravel };
    private _light = _label find "light" == 0;
    private _feature = if (_light) then { "AUTOCOMBAT" } else { switch (_label) do {
        case "fsmHit"; case "fsmPass"; case "safeFSM"; case "safeFSMHit": { "FSM" };
        case "briefHit"; case "briefPass"; case "careHit"; case "carePass";
        case "coolHit"; case "coolPass";
        case "awareHit"; case "awarePass"; case "safeAware"; case "safeAwareHit": { "AUTOCOMBAT" };
        default { "" };
    } };
    if (_feature != "" && { local _u && { alive _u } } && { _u checkAIFeature _feature }
        && { ([_u, "trigger", ""] call bcombat_fnc_cover_field) in ["hit", "incoming fire"] }
        && { !([_u] call bcombat_fnc_in_engine_attack) }
        && { !(_u getVariable ["BCR_used", false]) } && { behaviour _u in ["COMBAT","AWARE"] }
    ) then {
        private _before = behaviour _u;
        _u setVariable ["BCR_used", true];
        _u setVariable ["BCR_window", [time, count (_u getVariable "BCR_path"), _feature, _before, _light]];
        if (_label in ["lightFrameHit","lightEventHit","lightShamHit","lightStealthHit","lightAwareHit","lightSafeHit"]) then {
            _u setVariable ["BCR_started",diag_frameNo];
            if (_label == "lightFrameHit") then {
                BCR_due pushBack _u;
            } else {
                private _id = _u addEventHandler ["PathCalculated", {
                    [_this select 0,"callback"] call BCR_signal;
                }];
                _u setVariable ["BCR_event",_id];
            };
        };
        if (!_light) then { [_u, "BCR_override", [_feature]] call bcombat_fnc_save_ai_state };
        private _beh = switch (true) do {
            case (_label == "lightShamHit"): { _before };
            case (_label == "lightStealthHit"): { "STEALTH" };
            case (_label == "lightAwareHit"): { "AWARE" };
            case (_label == "lightSafeHit"): { "SAFE" };
            case (_light || { _label find "care" == 0 }): { "CARELESS" };
            case (_label find "cool" == 0): { "SAFE" };
            default { "AWARE" };
        };
        if (_light) then { _u setVariable ["BCR_expectedMode",_beh] };
        if (_feature == "AUTOCOMBAT") then { _u setCombatBehaviour _beh };
        if (!isNil { _u getVariable "BCR_partner" }) then {
            (_u getVariable "BCR_checks") pushBack [time,"peer",behaviour (_u getVariable "BCR_partner")];
        };
        (_u getVariable "BCR_checks") pushBack [time, "begin", _feature, _before, behaviour _u, _u checkAIFeature _feature];
    };
    if (_label == "autoHit") exitWith {
        private _args = +_this;
        _args set [2, "AUTO"];
        _u setUnitPosWeak "AUTO";
        _u setVariable ["bcombat_stance", "AUTO"];
        _args call BCR_originalTravel
    };
    if (_label == "lowHit") exitWith {
        private _args = +_this;
        _args set [2, "Middle"];
        _u setUnitPosWeak "Middle";
        _u setVariable ["bcombat_stance", "Middle"];
        _args call BCR_originalTravel
    };
    private _result = _this call BCR_originalTravel;
    // A new mission instruction can arrive before restoration.
    if (_light && { !isNil { _u getVariable "BCR_window" } }) then {
        switch (_label) do {
            case "lightChangeHit": { _u disableAI "AUTOCOMBAT"; _u setCombatBehaviour "STEALTH" };
            case "lightStopHit": { doStop _u };
            case "lightMoveHit": { _u doMove (getPosATL _u vectorAdd [0,-16,0]) };
            case "lightPathHit": { _u disableAI "PATH" };
        };
    };
    _result
};

// Sampled on the next 100 ms tick after a path callback, or at the time limit.
BCR_release = {
    params ["_u", ["_end", false]];
    private _window = _u getVariable ["BCR_window", []];
    if (_window isEqualTo []) exitWith {};
    _window params ["_start", "_paths", "_feature", "_before", "_light"];
    private _path = count (_u getVariable "BCR_path") > _paths;
    private _brief = (_u getVariable "BCR_arm") find "brief" == 0;
    private _immediate = (_u getVariable "BCR_arm") in ["lightFrameHit","lightEventHit","lightShamHit","lightStealthHit","lightAwareHit","lightSafeHit"];
    if (!_end && { !_brief && { !_path || { _immediate } } } && { time - _start < 1 } && { [_u] call bcombat_fnc_cover_moving }) exitWith {};
    if (!local _u || { !alive _u }) exitWith {};
    if (_feature == "AUTOCOMBAT" && { !_light || { behaviour _u == (_u getVariable ["BCR_expectedMode","CARELESS"]) } }) then {
        _u setCombatBehaviour _before;
    };
    if (!_light) then { [_u, "BCR_override"] call bcombat_fnc_restore_ai_state };
    if (!isNil { _u getVariable "BCR_event" }) then {
        _u removeEventHandler ["PathCalculated",_u getVariable "BCR_event"];
        _u setVariable ["BCR_event",nil];
    };
    _u setVariable ["BCR_window", nil];
    _u setVariable ["BCR_expectedMode", nil];
    (_u getVariable "BCR_checks") pushBack [time, "restore", _feature, _path, behaviour _u, _u checkAIFeature _feature];
};

BCR_signal = {
    params ["_u","_signal"];
    if (isNil { _u getVariable "BCR_window" }) exitWith {};
    (_u getVariable "BCR_checks") pushBack [time,"signal",_signal,diag_frameNo - (_u getVariable "BCR_started"),behaviour _u];
    [_u,true] call BCR_release;
};
