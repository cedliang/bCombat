// Unscheduled dispatch. The delay panel lets the burst start before the command.
params ["_u", "_s", "_goal", "_name"];
if (_duel || { _close && { !_gapTest } }) exitWith {};
if (!_native) exitWith {
    if (_case in ["real","events","injury","resume"] || { _name == "natural" } || { _case == "length" && { (_this select 6) < 3 } }) exitWith {
        if (_name find "Hit" >= 0) then { [_u, _s, 0.1, _s] call bcombat_fnc_eh_hit };
    };
    if (_case == "pokeAware") then {
        _u disableAI "AUTOCOMBAT";
        _u setCombatBehaviour "AWARE";
    };
    private _trigger = ["incoming fire", "hit"] select (_name == "hit" || { _name find "Hit" >= 0 });
    _u setVariable ["bcombat_move_to_cover_checktime", time + 10];
    private _meta = createHashMap;
    ([_u, _s] call bcombat_fnc_get_threat_anchor) params ["_known", "_asl"];
    if (_known) then { _meta set ["threatASL", _asl] };
    private _shelter = [_goal, objNull, 2, _meta];
    private _admitted = [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover,
        [_shelter, _s, _trigger]] call bcombat_fnc_task_set;
    [_admitted, "registry admission"] call BCT_assertTrue;
};

(group _u) setBehaviour "COMBAT";
if !(_name in ["free", "freeUp", "freeBlue", "freeGroup", "freeNoFire"]) then {
    _u disableAI "TARGET";
    _u disableAI "AUTOTARGET";
    _u doWatch objNull;
};
switch (_name) do {
    case "emptyFSM";
    case "fsmPath";
    case "fsmMotion";
    case "noFSM": { _u disableAI "FSM" };
    case "noSupp": { _u disableAI "SUPPRESSION" };
    case "noAuto": { _u disableAI "AUTOCOMBAT" };
    case "safePath": { _u disableAI "AUTOCOMBAT"; _u setCombatBehaviour "SAFE" };
    case "emptyCare";
    case "single": { _u setCombatBehaviour "CARELESS" };
    case "careNoLock": { _u setCombatBehaviour "CARELESS" };
    case "instant";
    case "tenth";
    case "careMove";
    case "careless";
    case "carePath": { _u disableAI "AUTOCOMBAT"; _u setCombatBehaviour "CARELESS" };
    case "awareSingle": { _u setCombatBehaviour "AWARE" };
    case "emptyAware";
    case "awareNoSupp";
    case "awareNoCover";
    case "awareTarget";
    case "awareBoth";
    case "awarePath";
    case "awareMotion";
    case "aware": { _u disableAI "AUTOCOMBAT"; _u setCombatBehaviour "AWARE" };
    case "stealth": { _u disableAI "AUTOCOMBAT"; _u setCombatBehaviour "STEALTH" };
    case "freeGroup";
    case "groupBlue": { (group _u) setCombatMode "BLUE" };
    case "blue": { _u setUnitCombatMode "BLUE" };
    case "freeNoFire";
    case "noFire": { _u disableAI "FIREWEAPON" };
    case "crouch": { _u setUnitPosWeak "Middle" };
    case "look": { _u doWatch (_goal vectorAdd [0,0,1.5]) };
};
if (_name == "careNoLock") then { _u enableAI "TARGET"; _u enableAI "AUTOTARGET" };
if (_name == "awareNoSupp") then { _u disableAI "SUPPRESSION" };
if (_name == "awareNoCover") then { _u disableAI "COVER" };
if (_name == "awareTarget") then { _u enableAI "TARGET"; _u enableAI "AUTOTARGET" };
if (_name == "awareBoth") then { _u disableAI "FSM" };
if (_name in ["onceUp","freeUp"]) then { _u setUnitPosWeak "Up" };
_u setVariable ["BCR_orderAt", time];
_u setVariable ["BCR_firstPath", count (_u getVariable "BCR_path")];
if (_boundary && { _name != "base" }) then {
    [_u,_goal,_name] call BCR_bound;
} else {
    if (_name != "only") then { _u doMove _goal };
};
if (_name == "instant") then { _u setCombatBehaviour "COMBAT"; _u enableAI "AUTOCOMBAT" };
if (_name in ["only", "same"]) then { _u setDestination [_goal, "LEADER DIRECT", true] };
if (_name != "noCap") then { _u forceSpeed 20 };
