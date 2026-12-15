// Optional stimulus in a disposable open VR mission. Execute locally, once per trial.
// [MA_subject,19] execVM "offer.sqf" requests cover to the east. This is an intervention.
params [["_u",objNull,[objNull]],["_distance",19,[0]]];
if (isNull _u || { !alive _u } || { isPlayer _u } || { !local _u } || { !local group _u }
    || { !(_distance in [8,19]) } || { isNil "bcombat_fnc_task_set" }
    || { !(_u getVariable ["bcombat_init_done",false]) }) exitWith {
    diag_log "[MA OFFER] skipped, check the subject, owner, distance and addon";
    false
};
private _ok = false;
isNil {
    private _p = (getPosATL _u) vectorAdd [_distance,0,0];
    _p set [2,0];
    private _busy = [_u] call bcombat_fnc_has_task || { [_u,"move"] call bcombat_fnc_owner_holds };
    if (!_busy) then {
        _ok = [_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,
            [[_p,objNull,2,createHashMap],objNull,"request"]] call bcombat_fnc_task_set;
    };
    diag_log text format ["[MA OFFER] %1",[clientOwner,time,diag_frameNo,netId _u,_p,_busy,_ok]];
};
_ok
