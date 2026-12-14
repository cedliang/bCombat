// Follow each new native leg at 5 Hz. The sightline belongs to the observer only.
BCR_watches = [];
BCR_nextSample = 0;
BCR_sample = addMissionEventHandler ["EachFrame", {
    if (time < BCR_nextSample || { BCR_watches isEqualTo [] }) exitWith {};
    BCR_nextSample = time + 0.19;
    private _still = [];
    {
        _x params ["_u","_goal","_trial","_id","_leg"];
        if (alive _u && { local _u } && { _u getVariable ["BCR_leg",-1] == _leg }
            && { [_u] call bcombat_fnc_cover_moving } && { !([_u] call bcombat_fnc_hop_active) }) then {
            private _actorSide = side (group _u);
            private _seen = allUnits findIf {
                _x getVariable ["BCB_trial",-1] == _trial && { side (group _x) != _actorSide }
                && { alive _x && { [_u,_x] call BCB_isExposed } }
            } >= 0;
            private _shots = if (isNil "BCB_shots") then { -1 } else { BCB_shots getOrDefault [_id,0] };
            BCR_fieldRows pushBack ["feet",_trial,_id,time,_leg,getPosATL _u,_u distance2D _goal,
                vectorMagnitude velocity _u,getDir _u,stance _u,_seen,_shots,getUnitState _u,currentCommand _u];
            _still pushBack _x;
        };
    } forEach BCR_watches;
    BCR_watches = _still;
}];
