// Observe the same six groups on the headless client. Do not issue orders.
params ["_ids","_settle"];
private _limit = diag_tickTime + 15;
private _actors = [];
waitUntil {
    sleep 0.04;
    _actors = _ids apply { objectFromNetId _x };
    diag_tickTime > _limit || {
        !isNull player && { _actors findIf { isNull _x } == -1 }
        && { missionNamespace getVariable ["bcombat_init_done",false] }
        && { missionNamespace getVariable ["cba_settings_ready",false] }
    }
};
if (diag_tickTime > _limit || { isServer } || { hasInterface }) exitWith {};
private _save = bcombat_degradation_distance;
bcombat_degradation_distance = -1;
_actors call compile preprocessFileLineNumbers "observe_owner.sqf";
{ [_x,"before"] call BCR_recordOwner } forEach _actors;
BCR_ready = [clientOwner,productVersion,isServer,hasInterface,bcombat_degradation_distance,
    isClass (configFile >> "CfgPatches" >> "bcombat"),isClass (configFile >> "CfgPatches" >> "cba_main")];
publicVariableServer "BCR_ready";
_limit = diag_tickTime + 18;
waitUntil {
    sleep 0.01;
    if (_settle) then {
        {
            if (!local _x && { behaviour _x != (_x getVariable ["BCR_seen",""]) }) then {
                BCR_journal pushBack ["mirror",netId _x,time,behaviour _x];
                _x setVariable ["BCR_seen",behaviour _x];
            };
        } forEach _actors;
    };
    diag_tickTime > _limit || { _actors findIf { !local _x } == -1 }
};
if (diag_tickTime > _limit) exitWith { bcombat_degradation_distance = _save };
{
    _x params ["_pause","_phase"];
    sleep _pause;
    { [_x,_phase] call BCR_recordOwner } forEach _actors;
} forEach [[0.1,"early"],[1,"settled"],[2,"later"]];
BCR_reply = [clientOwner,BCR_journal];
publicVariableServer "BCR_reply";
bcombat_degradation_distance = _save;
