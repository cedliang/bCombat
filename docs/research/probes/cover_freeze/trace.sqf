// Local debug console, Execute once with the subject stored as U. Do not put this in Watch.
private _subject = missionNamespace getVariable ["U",objNull];
if (!(_subject isEqualType objNull) || { isNull _subject } || { !alive _subject }) exitWith { "Select a live soldier as U" };
if (!local _subject) exitWith { ["Run on the AI owner",owner _subject] };
if (isNil "bcombat_fnc_cover_target" || { isNil "bcombat_fnc_hop_active" }) exitWith { "bCombat unavailable" };
// Optional fixed contact. Log the soldier's own knowledge only.
private _other = missionNamespace getVariable ["BCR_contact",objNull];
if !(_other isEqualType objNull) then { _other = objNull };
[_subject,_other] spawn {
    params ["_u","_other"];
    private _start = time;
    private _id = netId _u;
    private _samples = [];
    private _until = _start + 15;
    private _extended = false;
    private _handler = _u addEventHandler ["PathCalculated", {
        params ["_u","_path"];
        if (!local _u) exitWith {};
        private _goal = [_u] call bcombat_fnc_cover_target;
        private _delta = if (_goal isEqualTo [] || { _path isEqualTo [] }) then { -1 } else {
            (_path select -1) distance2D _goal
        };
        diag_log text format ["[cover trace] %1",["path",time,netId _u,count _path,_delta,currentCommand _u]];
    }];
    diag_log text format ["[cover trace] %1",["start",_start,_id,_handler]];
    while { time < _until && { alive _u } && { local _u } } do {
        private _goal = [_u] call bcombat_fnc_cover_target;
        private _d = if (_goal isEqualTo []) then { -1 } else { _u distance2D _goal };
        private _last = _u getVariable ["bcombat_owner_log",[]];
        private _ed = expectedDestination _u;
        private _cue = _u getVariable ["bcombat_suppression_time",-1];
        private _task = _u getVariable ["bcombat_task",[]];
        private _kind = -1;
        if ((_task param [1,""]) == "bcombat_fnc_task_move_to_cover") then {
            _kind = ((_task param [3,[]]) param [0,[]]) param [2,-1];
        };
        // Watch the first building move through its longer deadline, once.
        if (_kind == 1 && { !_extended }) then { _until = time + 31; _extended = true };
        private _knowledge = [];
        if (!isNull _other) then {
            private _raw = _u targetKnowledge _other;
            _knowledge = [netId _other,_u knowsAbout _other,_raw select 0,_raw select 1,
                _raw select 2,str (_raw select 4),assignedTarget _u == _other];
        };
        _samples pushBack ["feet",time,_id,getPosATL _u,getDir _u,vectorMagnitude velocity _u,_d,
            currentCommand _u,getUnitState _u,_ed param [1,""],stance _u,behaviour _u,
            [_u] call bcombat_fnc_hop_active,_u getVariable ["bcombat_suppression_level",0],getSuppression _u,
            if (_cue < 0) then { -1 } else { time - _cue },getForcedSpeed _u,
            _u checkAIFeature "TARGET",_u checkAIFeature "AUTOTARGET",_u checkAIFeature "AUTOCOMBAT",
            if (_last isEqualTo []) then { [] } else { _last select -1 },
            +_goal,_kind,_ed param [0,[]],_u checkAIFeature "MOVE",_u checkAIFeature "PATH",
            _u getVariable ["bcombat_stance",""],_knowledge,
            missionNamespace getVariable ["bcombat_allow_reveal",false]];
        sleep 0.1;
    };
    if (!isNull _u) then { _u removeEventHandler ["PathCalculated",_handler] };
    { diag_log text format ["[cover trace] %1",_x] } forEach _samples;
    diag_log text format ["[cover trace] %1",["end",time,_id,_handler,count _samples]];
}
