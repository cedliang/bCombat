// Mission-only observer. Keep samples in memory until after the measurement.
AIX_begin = {
    AIX_records = [];
    AIX_units = [];
    AIX_start = time;
    AIX_oldLog = bcombat_fnc_owner_log;
    AIX_oldClaim = bcombat_fnc_cover_claim_move;
    AIX_oldIssue = bcombat_fnc_owner_note_issued;
    AIX_take = {
        params ["_actor", "_event", ["_msg",""], ["_why",""]];
        private _key = _actor getVariable ["AIX_key", ""];
        if (_key == "") exitWith {};
        if (_event == "requested") then {
            private _goal = [_actor] call bcombat_fnc_cover_target;
            _actor setVariable ["AIX_spot", _goal];
            _actor setVariable ["AIX_n", 1 + (_actor getVariable ["AIX_n", 0])];
            _msg = [_actor,"trigger",""] call bcombat_fnc_cover_field;
        };
        private _spot = _actor getVariable ["AIX_spot", []];
        if (_spot isEqualTo []) exitWith {};
        (expectedDestination _actor) params [["_p",[]], ["_mode",""]];
        private _ep = if (count _p >= 2) then {_p} else {[0,0,0]};
        private _hop = _actor getVariable ["bcombat_hop",createHashMap];
        AIX_records pushBack [
            _key, _actor getVariable "AIX_n", time - AIX_start, diag_frameNo, _event, _msg, _why,
            currentCommand _actor, _mode, _actor distance2D _spot, _actor distance2D _ep, _ep distance2D _spot,
            abs ((((_actor getDir _spot) - (_actor getDir _ep)) + 540) mod 360 - 180),
            vectorMagnitude velocity _actor, getForcedSpeed _actor, _actor getVariable ["bcombat_suppression_level", -1],
            damage _actor, _actor getHitPointDamage "hitLegs", alive _actor, _actor == leader _actor, stance _actor,
            (_hop getOrDefault ["start",-1]) - AIX_start, _hop getOrDefault ["dist",-1], animationState _actor,
            moveToCompleted _actor, moveToFailed _actor, _actor checkAIFeature "TARGET", getPosATL _actor, _spot, _ep
        ];
        if (!alive _actor || {_event in ["holding","arrived","abandoned","cutoff"]}) then {_actor setVariable ["AIX_spot", nil]};
    };
    bcombat_fnc_owner_log = {
        _this call AIX_oldLog;
        if (_this select 1 == "cover" && {(_this select 2) in ["requested","moving","holding","arrived","abandoned"]}) then {
            [_this select 0,_this select 2,_this param [3,""],_this param [4,""]] call AIX_take;
        };
    };
    bcombat_fnc_cover_claim_move = {
        _this call AIX_oldClaim;
        [_this select 0,"claim"] call AIX_take;
    };
    bcombat_fnc_owner_note_issued = {
        _this call AIX_oldIssue;
        if ((_this select 1) == "move" && {(_this select 2) param [0,""] == "MOVE"}) then {
            [_this select 0,"issued",[_this select 0,"via",""] call bcombat_fnc_cover_field] call AIX_take;
        };
    };
    AIX_tick = [{
        {if (!isNil {_x getVariable "AIX_spot"}) then {[_x,"sample"] call AIX_take}} forEach AIX_units;
    },0.1] call CBA_fnc_addPerFrameHandler;
};
AIX_watch = {
    params ["_actor","_label"];
    _actor setVariable ["AIX_key",_label];
    AIX_units pushBack _actor;
};
AIX_end = {
    [AIX_tick] call CBA_fnc_removePerFrameHandler;
    bcombat_fnc_owner_log = AIX_oldLog;
    bcombat_fnc_cover_claim_move = AIX_oldClaim;
    bcombat_fnc_owner_note_issued = AIX_oldIssue;
    {[_x,"cutoff"] call AIX_take} forEach AIX_units;
    {diag_log format ["[AIX] %1", _x]} forEach AIX_records;
    AIX_records = nil; AIX_units = nil;
};
