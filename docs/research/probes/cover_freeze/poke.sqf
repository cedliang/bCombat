// External console interventions, after the sample that qualified the soldier.
// None changes the cover record. Watch whether bCombat relinquishes the order.
params ["_u","_s","_goal","_name","_burst","_start","_arm"];
private _requested = switch (_name) do {
    case "repeatHit": { _goal };
    case "eastHit": { _u getPos [8,90] };
    case "westHit": { _u getPos [8,270] };
    case "shiftHit": { _goal vectorAdd [1.2 * _sign,0,0] };
    case "cornerHit": { _start vectorAdd [6.23 * _sign,-3.66,0] };
    default { [] };
};
private _before = (expectedDestination _u) param [0,[]];
if (_requested isNotEqualTo []) then { _u doMove _requested };
switch (_name) do {
    case "meterHit": { _u setSuppression 0 };
    case "unlimitHit": { _u forceSpeed -1 };
    case "engageHit": { _u enableAI "TARGET"; _u enableAI "AUTOTARGET" };
};
_rows pushBack ["poke",_arm,_t,_before,_requested,getSuppression _u,getForcedSpeed _u,
    _u checkAIFeature "TARGET",_u checkAIFeature "AUTOTARGET",behaviour _u,_u checkAIFeature "AUTOCOMBAT"];
