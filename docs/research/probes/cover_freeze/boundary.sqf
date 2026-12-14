// Native timing controls. Return in the command, next frame, path callback or observer tick.
// Keep targeting and AUTOCOMBAT identical across these lanes.
BCR_finish = {
    params ["_u","_why"];
    private _clock = _u getVariable ["BCR_timing",[]];
    if (_clock isEqualTo []) exitWith {};
    _clock params ["_start","_frame","_paths","_was"];
    _u setVariable ["BCR_timing",nil];
    private _now = behaviour _u;
    _u setCombatBehaviour _was;
    (_u getVariable "BCR_checks") pushBack [time,"return",_why,time - _start,diag_frameNo - _frame,
        count (_u getVariable "BCR_path") - _paths,_now,behaviour _u,combatBehaviour _u,combatBehaviour (group _u)];
};
BCR_bound = {
    params ["_u","_goal","_name"];
    private _was = behaviour _u;
    _u setVariable ["BCR_timing", [time,diag_frameNo,count (_u getVariable "BCR_path"),_was]];
    if (_name == "inPath") then {
        _u addEventHandler ["PathCalculated", {
            params ["_u"];
            [_u,"callback"] call BCR_finish;
            _u removeEventHandler ["PathCalculated", _thisEventHandler];
        }];
    };
    if (_name == "frame") then {
        BCR_frameUnit = _u;
        addMissionEventHandler ["EachFrame", {
            private _clock = BCR_frameUnit getVariable ["BCR_timing",[]];
            if (_clock isEqualTo [] || { diag_frameNo > (_clock select 1) }) then {
                [BCR_frameUnit,"frame"] call BCR_finish;
                removeMissionEventHandler ["EachFrame",_thisEventHandler];
            };
        }];
    };
    if (_name != "afterOrder") then {
        _u setCombatBehaviour (["CARELESS",_was] select (_name == "sham"));
    };
    if (_name == "beforeOrder") then { [_u,"before"] call BCR_finish };
    (_u getVariable "BCR_checks") pushBack [time,"atOrder",_was,behaviour _u,combatBehaviour _u,combatBehaviour (group _u)];
    _u doMove _goal;
    if (_name == "afterOrder") then { _u setCombatBehaviour "CARELESS" };
    if (_name == "sameFrame") then { [_u,"immediate"] call BCR_finish };
};
BCR_follow = {
    params ["_u","_s","_goal","_name"];
    private _clock = _u getVariable ["BCR_timing",[]];
    if (_clock isNotEqualTo []) then {
        private _path = count (_u getVariable "BCR_path") > (_clock select 2);
        if (_name == "nextTick" || { _name in ["onPath","afterOrder","sham"] && { _path } }) then {
            [_u,"tick"] call BCR_finish;
        };
        if (time - (_clock select 0) >= 1) then { [_u,"limit"] call BCR_finish };
    };
    // Separate follow-up after the ten-second outcome has been measured.
    if (_tick == 110) then {
        _u disableAI "AUTOCOMBAT";
        (group _u) setBehaviour "SAFE";
    };
    if (_tick == 125) then { (group _u) setBehaviourStrong "STEALTH" };
    if (_tick in [109,110,115,124,125,130,139]) then {
        (_u getVariable "BCR_checks") pushBack [time,"follow",_tick,behaviour _u,combatBehaviour _u,
            combatBehaviour (group _u),_u checkAIFeature "AUTOCOMBAT"];
    };
};
