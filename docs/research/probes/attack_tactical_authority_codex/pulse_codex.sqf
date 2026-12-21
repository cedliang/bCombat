// Same-frame reads matter here. Test subjects have no cover claim.
private _before = [currentCommand _f,unitCombatMode _f,expectedDestination _f];
private _modeBefore = unitCombatMode _f;
if (_name!="none") then {_f setUnitCombatMode "BLUE"};
private _during = [currentCommand _f,unitCombatMode _f,expectedDestination _f];
private _point = (getPosATL _f) vectorAdd [18,0,0];
if (_name=="restore") then {_f setUnitCombatMode _modeBefore};
if !(_name in ["private","halt","unmask"]) then {_f doMove _point};
if !(_name in ["none","restore"]) then {
    private _restore = {
        params ["_actor","_previous"];
        if (local _actor && {unitCombatMode _actor=="BLUE"}) then {_actor setUnitCombatMode _previous};
    };
    switch (_name) do {
        case "frame": {[_restore,[_f,_modeBefore]] call CBA_fnc_execNextFrame};
        case "long": {[_restore,[_f,_modeBefore],3] call CBA_fnc_waitAndExecute};
        default {[_f,_modeBefore] call _restore};
    };
};
["pulse",_t,_name,_before,_during,[currentCommand _f,unitCombatMode _f,expectedDestination _f],_point vectorDiff _p] call BCR_log;
