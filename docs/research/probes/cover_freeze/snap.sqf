// Mission-only extension of the existing snap gate. Inserted in a copy of the task after
// its release and interruption checks. No observer data enters the choice.
if (
    !_done && { !_snapUsed } && { !(_unit getVariable ["BCR_tried",false]) }
    && { time >= _snapNext } && { time - _issuedAt >= _snapDelay }
    && { _trigger in ["hit","incoming fire"] }
    && { time - _progT >= (_unit getVariable ["BCR_wait",1]) } && { vectorMagnitude velocity _unit <= 0.5 }
    && { _unit distance2D _pos > bcombat_hop_snap_dist } && { _unit distance2D _pos <= 18 }
    && { ([_unit,"via",""] call bcombat_fnc_cover_field) == "doMove" }
) then {
    private _intact = {
        private _p = (expectedDestination _unit) param [0,[]];
        call _isCurrentTask && { local _unit && { alive _unit } }
            && { currentCommand _unit == "MOVE" } && { _p isNotEqualTo [] && { _p distance2D _pos <= 1 } }
            && { vectorMagnitude velocity _unit <= 0.5 } && { _unit distance2D _progPos < 0.4 }
            && { _unit distance2D _pos > bcombat_hop_snap_dist } && { _unit distance2D _pos <= 18 }
            && { time < _travelUntil } && { bcombat_allow_direct_hop }
            && { [_unit] call bcombat_fnc_is_ai_unit } && { [_unit,_pos] call bcombat_fnc_can_move_to_cover }
            && { [_unit,_pos,true] call bcombat_fnc_owner_move_intact }
            && { !([_unit] call bcombat_fnc_in_engine_attack) }
    };
    // A scheduled actor can already be moving by the time a later expression runs.
    // Take the decision and its record in the same frame. Let planning yield normally.
    private _attempt = [];
    private _limit = _unit getVariable "BCR_limit";
    isNil {
        if (call _intact) then {
            _unit setVariable ["BCR_tried",true];
            _attempt = [time,"extension",_limit,_pos,_unit distance2D _pos,
                time - _issuedAt,time - _progT,vectorMagnitude velocity _unit,
                time - (_unit getVariable ["bcombat_suppression_time",-1000]),
                getUnitState _unit,_travelUntil - time,getPosATL _unit];
        };
    };
    if (_attempt isNotEqualTo []) then {
        // Scripted mission replacements in the separate ownership comparison only.
        (_unit getVariable ["BCR_challenge",[-1,0]]) params ["_phase","_action"];
        if (_phase == 0) then { [_unit] call BCR_replace };
        private _started = diag_tickTime;
        private _frame = diag_frameNo;
        private _test = if (_limit == 0) then {
            createHashMapFromArray [["why","observe"]]
        } else {
            [_unit,_pos,"",_limit,true] call bcombat_fnc_hop_probe
        };
        isNil {
            if (_phase == 1) then { [_unit] call BCR_replace };
            private _why = _test get "why";
            private _valid = _why == "" && { call _intact }
                && { _unit distance2D (_attempt select 11) < 0.4 };
            if (_phase >= 0) then {
                private _checks = _unit getVariable "BCR_checks";
                private _commands = (_checks select { _x select 1 == "command" }) apply { _x select 2 };
                _checks pushBack [time,"pending",_commands];
                if (_action == 2 && { _commands isNotEqualTo ["MOVE"] }) then { _valid = false };
            };
            _attempt append [_why,count (_test getOrDefault ["path",[]]),_test getOrDefault ["dist",0],
                _valid,(diag_tickTime - _started)*1000,diag_frameNo - _frame,time];
            (_unit getVariable "BCR_checks") pushBack _attempt;
            if (_valid) then {
                // Reuse the existing owner, dispatch and release. Leave the normal snap available on refusal.
                _snapPlan = _test;
                _done = true;
            };
        };
    };
};
