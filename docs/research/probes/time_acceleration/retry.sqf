// Observe the real callback before its first guard. Only the request is staged.
// A quiet soldier with no enemy cannot actually start the retry.
private _detail = bcombat_degradation_distance;
bcombat_degradation_distance = -1;
private _unit = [west,[4200,4700,0]] call BCT_spawnUnit;
[[_unit,6] call BCT_waitUnitInit,"retry actor ready"] call BCT_assertTrue;
BCR_saved = bcombat_fnc_cover_retry_check;
BCR_when = [];
BCR_ticks = [[],[]];
bcombat_fnc_cover_retry_check = {
    params ["_u","_request"];
    if (_u getVariable ["BCR_observe",false]) then {
        BCR_when = [time-BCR_t0,diag_tickTime-BCR_w0,(_request select 0)-BCR_t0,(_request select 1)-BCR_t0,
            time >= (_request select 0) && { time < (_request select 1) },
            (_u getVariable ["bcombat_cover_retry",[]]) isEqualRef _request];
    };
    _this call BCR_saved
};
_unit setVariable ["BCR_observe",true];
BCR_t0 = time;
BCR_w0 = diag_tickTime;
private _pfhs = [];
{
    _pfhs pushBack ([{ (BCR_ticks select (_this select 0)) pushBack time },_x,_forEachIndex] call CBA_fnc_addPerFrameHandler);
} forEach [0.1,0.2];
[_unit,objNull,"incoming fire",getPosATL _unit,true] call bcombat_fnc_cover_retry_schedule;
[!isNil {_unit getVariable "bcombat_cover_retry"},"staged request scheduled"] call BCT_assertTrue;
waitUntil { diag_tickTime - BCR_w0 >= 4 };
{ [_x] call CBA_fnc_removePerFrameHandler } forEach _pfhs;
bcombat_fnc_cover_retry_check = BCR_saved;
[count BCR_when == 6 && {BCR_when select 5},"observed the active request"] call BCT_assertTrue;
private _periods = BCR_ticks apply {
    private _n = count _x;
    [_n,((_x select -1)-(_x select 0))/((_n-1) max 1)]
};
diag_log format ["[PACE] retry %1",[BCR_when,_periods]];
[_unit] call BCT_cleanup;
bcombat_degradation_distance = _detail;
