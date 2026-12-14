// One decision on the first native path. This is an experiment, not an order source in the mod.
// The decision uses neither the source location nor the exposure measurement.
BCR_firstTravel = {
    params ["_u","_goal"];
    if !(isNil { _u getVariable "BCR_trip" }) exitWith {};
    _u setVariable ["BCR_trip",[time,_goal,getPosATL _u,count (_u getVariable "BCR_rounds")]];
    if (!isNil { _u getVariable "BCR_race" }) then { [_u] call BCR_listen };
    _u addEventHandler ["PathCalculated", {
        params ["_u","_path"];
        _u removeEventHandler ["PathCalculated",_thisEventHandler];
        private _trip = _u getVariable "BCR_trip";
        private _error = if (_path isEqualTo []) then { -1 } else { (_path select -1) distance2D (_trip select 1) };
        _u setVariable ["BCR_report", [time,_error]];
        if (((_u getVariable ["BCR_race",[-1]]) select 0) == 0) then { [_u] call BCR_replace };
        // A mission instruction can arrive between planning and the next observation.
        switch (_u getVariable "BCR_arm") do {
            case "stopHit": { doStop _u };
            case "replaceHit": { _u doMove ((_trip select 2) vectorAdd [0,-16,0]) };
            case "pathOffHit": { _u disableAI "PATH" };
            case "lockedHit": { _u disableAI "AUTOCOMBAT" };
            case "newModeHit": { _u setCombatBehaviour "STEALTH" };
            case "speedHit": { _u forceSpeed 1 };
            case "damageHit": { _u setDamage 0.55 };
        };
    }];
};

BCR_review = {
    params ["_u"];
    private _trip = _u getVariable ["BCR_trip",[]];
    if (_trip isEqualTo [] || { _u getVariable ["BCR_reviewed",false] }) exitWith {};
    _trip params ["_start","_goal","_origin","_shots"];
    private _report = _u getVariable ["BCR_report",[]];
    if (_report isEqualTo [] && { time - _start <= 2.5 }) exitWith {};
    _u setVariable ["BCR_reviewed",true];
    private _race = _u getVariable ["BCR_race",[-1,-1]];
    if (_race select 0 == 1) then { [_u] call BCR_replace };
    private _checks = _u getVariable "BCR_checks";
    private _commands = [];
    if (_race select 0 >= 0) then {
        _commands = (_checks select { _x select 1 == "command" }) apply { _x select 2 };
        _checks pushBack [time,"pending",_commands];
    };
    _report params [["_sent",-1],["_error",-1]];
    private _age = time - _start;
    private _offset = _u distance2D _origin;
    private _speed = vectorMagnitude velocity _u;
    private _cue = time - (_u getVariable ["bcombat_suppression_time",-100]);
    private _ed = expectedDestination _u;
    private _difference = (_ed param [0,[0,0,0]]) distance2D _goal;
    private _cap = getForcedSpeed _u;
    private _reason = call {
        if (!local _u || { !alive _u }) exitWith { "unavailable" };
        if (currentCommand _u != "MOVE" || { _difference > 1.5 }
            || { !([_u,_goal] call bcombat_fnc_owner_move_intact) }) exitWith { "order" };
        if (!([_u,"move"] call bcombat_fnc_owner_holds) || { ([_u] call bcombat_fnc_cover_target) isNotEqualTo _goal }
            || { !(([_u,"trigger",""] call bcombat_fnc_cover_field) in ["hit","incoming fire"]) }
            || { [_u] call bcombat_fnc_hop_active } || { [_u] call bcombat_fnc_in_engine_attack }) exitWith { "owner" };
        if (!(_u checkAIFeature "AUTOCOMBAT") || { !(behaviour _u in ["COMBAT","AWARE"]) }
            || { !(_u checkAIFeature "PATH") } || { !(_u checkAIFeature "MOVE") }
            || { !([_u,_goal] call bcombat_fnc_can_move_to_cover) }) exitWith { "permission" };
        if (_cap >= 0 && { _cap < 20 } || { damage _u >= 0.5 }) exitWith { "limited" };
        if (_race select 1 == 2 && { _commands isNotEqualTo ["MOVE"] }) exitWith { "group event" };
        if (_age > 2.5 || { _error < 0 }) exitWith { "no early path" };
        if (_error <= 4) exitWith { "near" };
        if (_cue > 2 || { _u distance2D _goal <= 8 }) exitWith { "range or cue" };
        if (_speed >= 0.5 || { _offset >= 0.8 } || { count (_u getVariable "BCR_rounds") != _shots }) exitWith { "active" };
        "eligible"
    };
    private _label = _u getVariable "BCR_arm";
    private _act = _reason == "eligible" && { _label != "observeHit" } && { _race select 1 != 0 };
    _checks pushBack [time,"review",_reason,_error,_sent,_age,_cue,_speed,_offset,_u distance2D _goal,
        _difference,_cap,damage _u,_act,currentCommand _u,behaviour _u,stance _u,_u checkAIFeature "AUTOCOMBAT"];
    if (!_act) exitWith {};
    if (_label != "sameHit") then {
        private _before = behaviour _u;
        _u setVariable ["BCR_window",[time,count (_u getVariable "BCR_path"),"AUTOCOMBAT",_before,true]];
        _u setCombatBehaviour "CARELESS";
        _checks pushBack [time,"begin","AUTOCOMBAT",_before,behaviour _u,_u checkAIFeature "AUTOCOMBAT"];
    };
    private _via = [_u,_goal,[_u,"moveStance","Up"] call bcombat_fnc_cover_field] call bcombat_fnc_cover_travel;
    _checks pushBack [time,"retry",_via];
};
