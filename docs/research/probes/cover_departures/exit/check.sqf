// Read at the owner's release record, before the next command. Only the
// observer uses the roster index. No re-evaluation of a live decision.
CX_read = {
    params ["_actor"];
    private _target = [_actor,_actor findNearestEnemy _actor] call bcombat_fnc_initiative_target;
    private _original = ([_actor] call bcombat_fnc_cover_hold) param [6,objNull];
    private _stances = [_actor] call bcombat_fnc_cover_peek_stances;
    private _base = getPosASL _actor;
    private _choices = [_target,_original] apply {
        private _e = _x;
        private _row = [];
        if (!isNull _e) then {
            private _raw = _actor targetKnowledge _e;
            private _k = [_raw,time] call bcombat_fnc_knowledge_from_raw;
            ([_actor,_k] call bcombat_fnc_anchor_from_knowledge) params ["_valid","_point","_error"];
            private _age = _k select 1;
            private _allowed = _valid && {_age>=0} && {_error>=0} && {!(_raw param [7,true])};
            _row = [CD_red find _e,_age,_error,_allowed,([_actor,_raw,time] call bcombat_fnc_sight_fix) isNotEqualTo []];
            if (_allowed) then {
                _row append [
                    [_actor,"VIEW",_e] checkVisibility [eyePos _actor,_point],
                    [_actor,_base,_point,_e,_stances,-1] call bcombat_fnc_cover_spot_engage_stance,
                    [_age,_error,_actor distance2D _point] call bcombat_fnc_precise_fix
                ];
            };
        };
        _row
    };
    CD_rows pushBack ["opportunity",time-CD_zero,CD_blue find _actor,
        [_choices,_stances apply {_x select 0},stance _actor,diag_frameNo]];
};
