// Each machine keeps its own observations. Record both the individual and the group's entity.
BCR_journal = [];
BCR_recordOwner = {
    params ["_u","_phase"];
    private _ed = expectedDestination _u;
    BCR_journal pushBack ["ownership",clientOwner,netId _u,_phase,time,local _u,alive _u,
        behaviour _u,combatBehaviour _u,combatBehaviour (group _u),currentCommand _u,
        _u checkAIFeature "AUTOCOMBAT",_u checkAIFeature "TARGET",_u checkAIFeature "AUTOTARGET",
        [_u] call bcombat_fnc_cover_moving,!isNil { _u getVariable "BCR_window" },
        _ed param [1,""],getForcedSpeed _u,unitPos _u];
};
{
    _x addEventHandler ["Local", {
        params ["_u","_local"];
        [_u,["loss","gain"] select _local] call BCR_recordOwner;
        if (!_local && { isServer }) then {
            // Stop this trial on loss. No writes to the remote soldier's AI or the next owner's state.
            private _id = _u getVariable ["BCR_event",-1];
            if (_id >= 0) then { _u removeEventHandler ["PathCalculated",_id] };
            _u setVariable ["BCR_window",nil];
            _u setVariable ["BCR_gone",true];
        };
    }];
} forEach _this;
