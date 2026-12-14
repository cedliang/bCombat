// Diagnostic filter around five specific statements in the pinned helper.
// Other sources of knowledge and attention remain available.
// Identify the caller through the synchronous SQF call stack. Keep all three handlers active.
if (_origins) then {
    BCR_hearing = bcombat_fnc_hearing_leader;
    BCR_incoming = bcombat_fnc_bullet_incoming;
    BCR_danger = bcombat_fnc_process_danger_queue;
    bcombat_fnc_hearing_leader = { private _bcrSource = "hearing"; _this call BCR_hearing };
    bcombat_fnc_bullet_incoming = { private _bcrSource = "incoming"; _this call BCR_incoming };
    bcombat_fnc_process_danger_queue = { private _bcrSource = "danger"; _this call BCR_danger };
};
BCR_accept = {
    params ["_u","_enemy","_amount"];
    private _name = _u getVariable ["BCR_arm",""];
    if (_name == "") exitWith { true };
    private _first = _u getVariable ["BCR_firstWrite",time];
    _u setVariable ["BCR_firstWrite",_first];
    private _before = _u knowsAbout _enemy;
    private _moving = [_u] call bcombat_fnc_cover_moving;
    private _sight = if (_name == "sightHit") then { (_u targetKnowledge _enemy) select 2 } else { -1 };
    private _current = _sight > 0 && { _sight <= time && { time - _sight <= 0.5 } };
    // For order and path timing the final field records the observed opening of the gate.
    if (_name in ["orderHit","pathHit"]) then { _sight = _u getVariable ["BCR_gate",-1] };
    private _allow = switch (_name) do {
        case "tickHit": { _amount < 0 || { time - _first >= 0.10 } };
        case "recognisedHit": { _amount < 0 || { _before > 0 } };
        case "orderHit";
        case "pathHit": { _amount < 0 || { _sight >= 0 } };
        case "sightHit": { _amount < 0 || { !_current } };
        case "secondHit": { _amount < 0 || { time - _first >= 1 } };
        case "boostHit": { _amount > 0 };
        case "zeroFocusHit";
        case "fullFocusHit";
        case "focusHit": { _amount < 0 };
        case "muteHit";
        case "fixedHit": { false };
        case "newInfoHit": { _amount < 0 || { _before < _amount } };
        case "travelHit": { _amount < 0 || { !_moving } };
        case "waitHit": { _amount < 0 || { time - _first >= 0.5 } };
        default { true };
    };
    private _record = [time,"write",_amount,_before,_moving,_allow,time - _first,_sight];
    if (!isNil { _u getVariable "BCR_sources" }) then {
        private _channel = if (isNil "_bcrSource") then { "unknown" } else { _bcrSource };
        _allow = _amount < 0 || { _channel in (_u getVariable "BCR_sources") };
        _record set [5,_allow];
        _record pushBack _channel;
    };
    (_u getVariable "BCR_checks") pushBack _record;
    _allow
};

// Leave the choice to seek cover and the dispatch time alone. Hold the outdoor goal
// constant across arms before the usual permission, ownership and reservation checks.
if (_case in ["suddenFixed","suddenGate","suddenMeter"]) then {
    BCR_dispatch = bcombat_fnc_cover_dispatch;
    bcombat_fnc_cover_dispatch = {
        params ["_s","_cover"];
        private _u = _s get "unit";
        if ((_s get "trigger") != "incoming fire" || { isNil { _u getVariable "BCR_goal" } }) exitWith {
            _this call BCR_dispatch
        };
        private _same = [_u getVariable "BCR_goal",_u getVariable "BCR_screen",2,_cover select 3];
        (_u getVariable "BCR_checks") pushBack [time,"fixed",_cover select 0,_same select 0,_cover select 2];
        [_s,_same] call BCR_dispatch
    };
};
