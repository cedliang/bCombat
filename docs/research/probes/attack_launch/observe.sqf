// Disposable dedicated-owner observer. No owner or task functions replaced here.
AL_rows = [];
AL_subjects = [];
AL_polls = [];
for "_site" from 0 to 8 do { AL_polls pushBack [0,0,0,0,0]; };

// Keep the approach separate from the engine's current velocity and target bearing.
AL_history = {
    params ["_actor", "_site"];
    private _pos = getPosATL _actor;
    private _history = _actor getVariable ["AL_history", []];
    private _attack = [_actor] call bcombat_fnc_in_engine_attack;
    private _plan = expectedDestination _actor;
    private _leg = _plan param [0, [0,0,0]];
    private _valid = _attack && {_plan param [1,""] == "LEADER PLANNED"}
        && {count _leg >= 2} && {_leg select [0,2] isNotEqualTo [0,0]};
    private _speed = vectorMagnitude velocity _actor;
    private _far = _valid && {_pos distance2D _leg > 20};
    private _fast = _far && {_speed > 1};
    private _counts = AL_polls select _site;
    {
        if (_x) then { _counts set [_forEachIndex, 1 + (_counts select _forEachIndex)]; };
    } forEach [true, _attack, _valid, _far, _fast];
    _history pushBack [time,_pos,_leg,_speed,_valid];
    while {count _history > 1 && {time - ((_history select 1) select 0) >= 0.5}} do {
        _history deleteAt 0;
    };
    _actor setVariable ["AL_history", _history];
};

// Stable panels alone. Restrict role, point history and net motion BEFORE the task.
AL_ready = {
    params ["_actor"];
    if (typeOf _actor != "B_Soldier_F" || {_actor == leader _actor}) exitWith { false };
    private _history = _actor getVariable ["AL_history", []];
    (_history select 0) params ["_when","_from","_prior"];
    if (time - _when < 0.5 || {time - _when > 0.75}) exitWith { false };
    private _prev = _when;
    private _still = AL_mode == "still";
    private _bad = _history findIf {
        _x params ["_t","_pos","_leg","_speed","_valid"];
        private _gap = _t - _prev;
        _prev = _t;
        !_valid || {_gap > 0.2} || {_prior distance2D _leg > 0.25} || {
            if (_still) then {
                _speed >= 0.3 || {_pos distance2D _leg > 8} || {_from distance2D _pos > 0.3}
            } else {
                _speed <= 1 || {_pos distance2D _leg <= 20}
            }
        }
    };
    if (_bad != -1) exitWith { false };
    if (_still) exitWith { true };
    private _to = getPosATL _actor;
    private _step = _from distance2D _to;
    _step >= 0.5 && {(_from distance2D _prior) - (_to distance2D _prior) >= 0.8 * _step}
};

AL_offset = {
    params ["_actor", "_site"];
    private _from = ((_actor getVariable "AL_history") select 0) select 1;
    private _bearing = if (AL_mode == "still") then { 0 } else { _from getDir (getPosATL _actor) };
    private _angle = _bearing + ([-90,90] select (_site mod 2));
    [16 * sin _angle, 16 * cos _angle, 0]
};

AL_offer = {
    params ["_actor","_site","_goal","_since"];
    private _history = _actor getVariable "AL_history";
    private _first = _history select 0;
    private _group = units group _actor;
    private _assignment = assignedTarget _actor;
    private _leg = expectedDestination _actor;
    _actor setVariable ["AL_site", _site];
    AL_rows pushBack [_site, "offer", time, diag_frameNo, [
        _since, netId _actor, _group find _actor, typeOf _actor, _actor == leader _actor,
        _group find (formationLeader _actor), getPosATL _actor, velocity _actor, getDir _actor,
        stance _actor, currentCommand _actor, _leg, _goal, _actor getVariable ["bcombat_suppression_level",-1],
        getSuppression _actor, getForcedSpeed _actor, _actor checkAIFeature "TARGET",
        _actor checkAIFeature "AUTOTARGET", netId _assignment, behaviour _actor, local _actor,
        local group _actor, _first, _history select -1, count _history, animationState _actor
    ]];
    if (AL_mode in ["steady","still"]) then {
        { AL_rows pushBack [_site, "before", time, diag_frameNo, _x]; } forEach _history;
    };
};

AL_sample = {
    params ["_id","_actor","_goal","_opponents","_at"];
    if (time - _at > 21.25) exitWith {};
    private _d = _actor distance2D _goal;
    // These are arbitrary points. Even a dwell near one does not guarantee screening.
    private _clear = if (_d > 3) then {-1} else {
        {alive _x && {[_actor, _x] call BCB_isExposed}} count _opponents
    };
    AL_rows pushBack [_id, "sample", time, diag_frameNo, [
        getPosATL _actor, _d, currentCommand _actor, expectedDestination _actor, velocity _actor,
        getDir _actor, stance _actor, getForcedSpeed _actor, _actor checkAIFeature "TARGET",
        _actor checkAIFeature "AUTOTARGET", [_actor, "move"] call bcombat_fnc_owner_holds,
        [_actor] call bcombat_fnc_hop_active, [_actor] call bcombat_fnc_cover_moving,
        _clear, local _actor, alive _actor, diag_tickTime
    ]];
};

AL_sampler = [{ { _x call AL_sample; } forEach AL_subjects; }, 0.1] call CBA_fnc_addPerFrameHandler;

AL_finish = {
    [AL_sampler] call CBA_fnc_removePerFrameHandler;
    {
        _x params ["_id","_actor","_goal"];
        AL_rows pushBack [_id, "end", time, diag_frameNo, [
            _actor distance2D _goal, currentCommand _actor, [_actor, "move"] call bcombat_fnc_owner_holds,
            [_actor] call bcombat_fnc_cover_moving, getForcedSpeed _actor, _actor checkAIFeature "TARGET",
            _actor checkAIFeature "AUTOTARGET", local _actor, alive _actor
        ]];
    } forEach AL_subjects;
    { AL_rows pushBack [_forEachIndex, "polls", time, diag_frameNo, _x]; } forEach AL_polls;
    diag_log format ["[AL_COUNT] %1", [AL_mode, count AL_rows]];
    { diag_log format ["[AL] %1", _x]; } forEach AL_rows;
};
