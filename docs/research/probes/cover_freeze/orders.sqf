// Compare a replacement inside the engine callback or immediately before the observer's decision.
// The handler records a group event. It cannot identify the member receiving the instruction.
BCR_listen = {
    params ["_u"];
    private _grp = group _u;
    _grp setVariable ["BCR_subject",_u];
    private _id = _grp addEventHandler ["CommandChanged", {
        params ["_grp","_label"];
        private _u = _grp getVariable "BCR_subject";
        (_u getVariable "BCR_checks") pushBack [time,"command",_label,currentCommand _u];
    }];
    _grp setVariable ["BCR_index",_id];
};
BCR_replace = {
    params ["_u"];
    private _trip = _u getVariable "BCR_trip";
    private _new = (_trip select 2) vectorAdd [0,-16,0];
    _u doMove _new;
    (_u getVariable "BCR_checks") pushBack [time,"replacement",_new,
        currentCommand _u,((expectedDestination _u) param [0,[0,0,0]]) distance2D _new];
};
BCR_finishListening = {
    params ["_u"];
    private _grp = group _u;
    private _id = _grp getVariable ["BCR_index",-1];
    if (_id >= 0) then {
        _grp removeEventHandler ["CommandChanged",_id];
        _grp setVariable ["BCR_subject",nil];
        _grp setVariable ["BCR_index",nil];
    };
};
