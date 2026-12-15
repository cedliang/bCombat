// One read per local subject per frame. Flush only after the observation window.
AQ_rows = [];
AQ_observe = {
    params ["_u","_arm","_origin","_source"];
    private _goal = [];
    private _hop = false;
    private _knowledge = -1;
    if (!isNull _source) then {
        _goal = [_u] call bcombat_fnc_cover_target;
        _hop = [_u] call bcombat_fnc_hop_active;
        _knowledge = _u knowsAbout _source;
    };
    // Keep small relative coordinates for sub-centimetre travel in the RPT.
    private _p = getPosATL _u;
    private _ed = expectedDestination _u;
    private _dest = _ed param [0,[]];
    AQ_rows pushBack ["aq",_arm,time,diag_frameNo,_p vectorDiff _origin,
        vectorMagnitude velocity _u,getDir _u,currentCommand _u,getUnitState _u,
        _ed,animationState _u,getAnimationsQueue _u,getUnitMovesInfo _u,
        gestureState _u,stance _u,_knowledge,_hop,local _u,
        if (_goal isEqualTo []) then { [] } else { _goal vectorDiff _origin },
        if (_dest isEqualTo []) then { [] } else { _dest vectorDiff _origin }];
};
AQ_start = {
    AQ_subjects = _this;
    AQ_handler = addMissionEventHandler ["EachFrame", {
        { _x call AQ_observe } forEach AQ_subjects;
    }];
};
AQ_finish = {
    removeMissionEventHandler ["EachFrame",AQ_handler];
    AQ_rows pushBack ["aqCount",count AQ_rows];
};
