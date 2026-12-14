// Read-only single sample. Call with [soldier] on its AI owner.
params ["_u"];
if (isNull _u || { !alive _u }) exitWith { ["no live subject"] };
if (!local _u) exitWith { ["check the AI owner", owner _u] };
if (isNil "bcombat_fnc_cover_target") exitWith { ["bCombat unavailable"] };
private _goal = [_u] call bcombat_fnc_cover_target;
private _remaining = if (_goal isEqualTo []) then { -1 } else { _u distance2D _goal };
private _intent = expectedDestination _u;
private _last = _u getVariable ["bcombat_owner_log", []];
[
    time, currentCommand _u, getUnitState _u, _intent param [1,""],
    vectorMagnitude velocity _u, _remaining, [_u] call bcombat_fnc_hop_active,
    stance _u, _u getVariable ["bcombat_stance",""], behaviour _u,
    _u getVariable ["bcombat_suppression_level",0], getSuppression _u,
    _u checkAIFeature "TARGET", _u checkAIFeature "AUTOTARGET", getForcedSpeed _u,
    if (_last isEqualTo []) then { [] } else { _last select -1 }
]
