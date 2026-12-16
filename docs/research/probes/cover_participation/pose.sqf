// Isolated mission animation test. A neutral trial gets the same clock and no lateral command.
CP_case = _case;
CP_window = _window;
CP_design = (call compile preprocessFileLineNumbers "params.sqf") select 6;
CP_lanes = [];
CP_index = 0;
CP_phase = 0;
private _all = supportInfo "";
CP_rows pushBack ["api",count _all,_all select {
    private _label = toLower _x;
    ["getlean","setlean"," lean",":lean","adjuststance","unitpos"] findIf {_x in _label} >= 0
}];
if (_case in ["leanPose","finePose"]) then {
    {
        private _item = toLower _x;
        if (["lean",":stance","adjust","input","action","anim","unitpos"] findIf {_x in _item}>=0) then {
            CP_rows pushBack ["command",_x];
        };
    } forEach _all;
    private _moves = configFile >> "CfgMovesMaleSdr";
    {
        private _table = _moves >> "Actions" >> _x;
        private _fields = configProperties [_table,"'lean' in toLower configName _x || 'adjust' in toLower configName _x",true];
        CP_rows pushBack ["bindings",_x,_fields apply {[configName _x,getText _x,getNumber _x,getArray _x]}];
    } forEach ["RifleStandActions","RifleKneelActions"];
    {
        CP_rows pushBack ["leanClasses",_x,(configProperties [_moves >> _x,"'lean' in toLower configName _x",true]) apply {configName _x}];
    } forEach ["States","Actions"];
};
CP_pulses = switch (_case) do {
    case "fineRepeat";
    case "cycles": {[[1.5,"pose"],[4.5,"restore"],[7,"pose"],[9.5,"restore"],[12,"pose"],[14.5,"restore"]]};
    case "fineLock";
    case "restricted": {[[1.5,"pose"],[4.5,"restore"]]};
    case "fineAfter";
    case "after": {[[1.5,"pose"],[4.5,"restore"],[8.1,"order"]]};
    default {[[1.5,"pose"],[4.5,"restore"],[7,"pose"],[8.1,"order"]]};
};
CP_live = false;
{
    _x params ["_role","_pose","_verb","_token","_guard"];
    private _base = [2400+_forEachIndex*30,3400,0];
    private _u = [west,_base] call BCT_spawnUnit;
    [_u] call BCB_prepPassive;
    _u setPosATL _base;
    _u setDir 0;
    _u setUnitPos _pose;
    if (_guard=="path") then { _u disableAI "PATH" };
    if (_guard=="stop") then { doStop _u };
    [_u,_forEachIndex] call BCB_watchTrialUnit;
    _u setVariable ["CP_slot",_forEachIndex];
    _u addEventHandler ["AnimChanged",{
        if (CP_live) then {
            CP_rows pushBack ["changed",(_this select 0) getVariable "CP_slot",time-CP_zero,_this select 1];
        };
    }];
    private _class = ["RifleStandActions","RifleKneelActions"] select (_pose=="MIDDLE");
    private _conf = configFile >> "CfgMovesMaleSdr" >> "Actions" >> _class;
    private _state = getText (_conf >> _token);
    if ("Lean" in _token && {_state==""}) then { _state = "<no mapped animation>" };
    if (_verb=="vertical") then { _state = getText (configFile >> "CfgMovesMaleSdr" >> "Actions" >> "RifleStandActions" >> "Stop") };
    private _normal = getText (_conf >> "Stop");
    [_state!="" && {_normal!=""},"configured pose"] call BCT_assertTrue;
    private _after = getText (configFile >> "CfgMovesMaleSdr" >> "States" >> _state >> "actions");
    private _actions = configFile >> "CfgMovesMaleSdr" >> "Actions" >> _after;
    CP_rows pushBack ["return",_forEachIndex,_after,["AdjustL","AdjustR","AdjustF","AdjustB","Stop","Default",
        "Up","Stand","Crouch","PlayerStand","PlayerCrouch"] apply {getText (_actions >> _x)}];
    CP_lanes pushBack [_u,ATLToASL _base,_x,_state,_normal];
    CP_rows pushBack ["subject",_forEachIndex,_x,_state,_normal];
} forEach CP_design;
{ [[_x select 0,8] call BCT_waitUnitInit,"local actor init"] call BCT_assertTrue } forEach CP_lanes;
sleep 5;
CP_doPose = {
    params ["_u","_spec","_state","_normal","_restore"];
    _spec params ["","_pose","_verb","_token"];
    if (_verb=="none") exitWith {};
    private _name = [_state,_normal] select _restore;
    switch (_verb) do {
        case "native": {
            private _other = switch (_token) do {
                case "AdjustF": {"AdjustB"};
                case "AdjustB": {"AdjustF"};
                case "AdjustR": {"AdjustL"};
                case "AdjustL": {"AdjustR"};
                default {_token};
            };
            _u playActionNow ([_token,_other] select _restore);
        };
        case "action": { _u playActionNow ([_token,"Stop"] select _restore) };
        case "reverse": {
            private _opposite = ["AdjustL","AdjustR"] select (_token=="AdjustL");
            _u playActionNow ([_token,_opposite] select _restore);
        };
        case "move": { _u playMoveNow _name };
        case "vertical": { _u setUnitPos (["UP",_pose] select _restore) };
    };
};
CP_poseTick = {
    private _t = time-CP_zero;
    if (_t>=CP_window) exitWith {};
    private _event = CP_pulses param [CP_phase,[1e6,""]];
    _event params ["_due","_what"];
    if (_t>=_due) then {
        CP_rows pushBack ["signal",CP_phase,_t,_due,_what];
        {
            _x params ["_u","_base","_spec","_state","_normal"];
            if (_what=="order") then {
                _u doMove (ASLToAGL (_base vectorAdd [0,12,0]));
            } else {
                [_u,_spec,_state,_normal,_what=="restore"] call CP_doPose;
            };
        } forEach CP_lanes;
        CP_phase = CP_phase+1;
    };
    private _at = diag_tickTime;
    {
        _x params ["_u","_base"];
        private _p = getPosASL _u;
        private _limbs = ["leftfoot","rightfoot","pelvis","spine3"] apply {
            (_u modelToWorldWorld (_u selectionPosition [_x,"HitPoints"])) vectorDiff _base
        };
        private _plan = expectedDestination _u;
        CP_rows pushBack ["pose",_forEachIndex,_t,animationState _u,stance _u,unitPos _u,getLeaning _u,getDir _u,
            _p vectorDiff _base,eyePos _u vectorDiff _base,_limbs,currentCommand _u,vectorMagnitude velocity _u,
            _u checkAIFeature "PATH",_u checkAIFeature "MOVE",local _u,alive _u,_plan param [1,""],
            (_plan param [0,[0,0,0]]) distance2D (_base vectorAdd [0,12,0])];
    } forEach CP_lanes;
    CP_rows pushBack ["tick",CP_index,_t,diag_frameNo,1000*(diag_tickTime-_at)];
    CP_index = CP_index+1;
};
isNil {
    CP_zero = time;
    CP_live = true;
    CP_rows pushBack ["clock",time,diag_frameNo];
    CP_handle = addMissionEventHandler ["EachFrame",CP_poseTick];
};
waitUntil {time-CP_zero>=CP_window};
isNil {
    removeMissionEventHandler ["EachFrame",CP_handle];
    CP_live = false;
    CP_rows pushBack ["close",time-CP_zero,CP_index,0];
};
[CP_lanes apply {_x select 0}] call BCT_cleanup;
true
