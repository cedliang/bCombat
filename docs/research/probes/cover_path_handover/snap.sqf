// Called in the task's dynamic scope. Do not re-run guard or geometry helpers.
CP_log = [];
CP_snap = {
    params ["_event","_details"];
    isNil {
        private _home = _cpLane#1;
        CP_log pushBack ["cp",_cpLane#0,time,diag_frameNo,_event,_details,
            (getPosATL _unit) vectorDiff _home,getDir _unit,vectorMagnitude velocity _unit,
            _unit distance2D _pos,abs ((((_unit getDir _pos) - (getDir _unit) + 540) mod 360) - 180),
            _issuedAt,_travelUntil,_progT,_unit getVariable ["bcombat_suppression_time",-1e6],
            _snapTries,_snapUsed,_snapNext,_snapDelay,currentCommand _unit,
            [_unit,"move"] call bcombat_fnc_owner_holds,_unit checkAIFeature "MOVE",
            _unit checkAIFeature "PATH",getForcedSpeed _unit,
            ((_unit getVariable ["bcombat_task",[]]) param [0,scriptNull]) isEqualTo _thisScript,
            _unit getVariable ["bcombat_suppression_level",0]];
    };
};
