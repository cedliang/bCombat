// Separate scheduled observer. No call to hop_start or any movement issuer.
// A normal poll must have passed all travel guards after four unsuccessful probes.
CP_dry = {
    params ["_unit","_pos","_lane","_task","_progress","_deadline"];
    private _origin = _lane#1;
    private _snapshot = {
        [time,diag_frameNo,(getPosATL _unit) vectorDiff _origin,vectorMagnitude velocity _unit,
            getDir _unit,_unit distance2D _pos,currentCommand _unit,unitPos _unit,
            _unit getVariable ["bcombat_stance",""],_unit getVariable ["bcombat_suppression_time",-1e6],
            ((_unit getVariable ["bcombat_task",[]]) param [0,scriptNull]) isEqualTo _task,
            [_unit,"move"] call bcombat_fnc_owner_holds,
            [_unit,_pos] call bcombat_fnc_can_move_to_cover,[_unit,_pos] call bcombat_fnc_owner_move_intact,
            [_unit] call bcombat_fnc_hop_active]
    };
    private _before = call _snapshot;
    private _start = diag_tickTime;
    private _plan = [_unit,_pos,"",-1,true] call bcombat_fnc_hop_probe;
    private _cost = (diag_tickTime - _start)*1000;
    private _why = _plan get "why";
    private _path = _plan getOrDefault ["path",[]];
    private _angle = -1;
    private _check = "no plan";
    if (_why == "") then {
        _angle = abs ((((_unit getDir (_path#0)) - (getDir _unit) + 540) mod 360) - 180);
        // Mirror the read-only checks at the start boundary, including stale plans.
        _check = call {
            private _age = time - (_plan get "at");
            private _moved = (getPosASL _unit) distance2D (_plan get "from");
            if (_age > 0.5 || { _moved > ([0.3,0.65] select (_age <= 0.25)) }) exitWith { "stale" };
            ([_unit] call bcombat_fnc_hop_eligibility) params ["_reason",["_stance",""],["_weapon",""]];
            if (_reason != "") exitWith { _reason };
            if (_weapon != (_plan get "weapon")) exitWith { "weapon" };
            if !(_stance in ["AUTO",toUpper (_plan get "stance")]) exitWith { "mission stance" };
            private _cap = getForcedSpeed _unit;
            if (_cap >= 0 && { _cap < (_plan get "speed") }) exitWith { "speed cap" };
            if !([_unit,_path#0,_plan get "moveOff"] call bcombat_fnc_hop_can_join) exitWith { "no room to blend" };
            "pass"
        };
    };
    CP_log pushBack ["dry",_lane#0,_progress,_deadline,_before,call _snapshot,
        _why,_path apply { _x vectorDiff _origin },_angle,_check,_cost];
};
