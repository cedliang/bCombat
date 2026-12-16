// One scheduled mission pose and one scheduled reset, both on the simulation
// clock. Never issue a walk, turn, attention command or AI override here.
CP_adjust = {
    params ["_id","_u","_plan","_reset"];
    _plan params ["","","","","_owner","","","","","","_token"];
    private _hold = [_u,"move"] call bcombat_fnc_owner_holds;
    private _pose = animationState _u;
    private _right = _token=="AdjustR";
    private _neutral = "amovpknlmstpsraswrfldnon";
    private _shifted = ["aadjpknlmstpsraswrfldleft","aadjpknlmstpsraswrfldright"] select _right;
    private _verb = [_token,["AdjustR","AdjustL"] select _right] select _reset;
    private _why = switch (true) do {
        case (_token==""): {"control"};
        case (!(local _u && {alive _u})): {"unavailable"};
        case (_owner=="admit" && {!_hold || {currentCommand _u!="STOP"}}): {"no hold"};
        case ([_u] call bcombat_fnc_cover_moving || { vectorMagnitude velocity _u >= .3 }): {"moving"};
        case ([_u] call bcombat_fnc_has_task): {"busy"};
        case (_owner=="free" && {currentCommand _u!="" || {_hold}}): {"not free"};
        case (_reset && {!(_u getVariable ["CP_sent",false])}): {"not issued"};
        case (_pose!=([_neutral,_shifted] select _reset)): {"different pose"};
        default {""};
    };
    CP_rows pushBack ["adjust",_id,time-CP_zero,_reset,_verb,_why,_pose,currentCommand _u,_hold,
        _u checkAIFeature "PATH",[_u] call bcombat_fnc_can_reposition];
    if (_why=="") then {
        _u playActionNow _verb;
        _u setVariable ["CP_sent",!_reset];
    };
};
