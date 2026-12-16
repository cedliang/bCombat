// A replacement STOP has a different issue frame even when its visible name is unchanged.
CP_stamp = {
    params ["_u"];
    if (!local _u || {!alive _u} || {currentCommand _u!="STOP"} ||
        {!([_u] call bcombat_fnc_cover_owns_stop)} || {count ([_u] call bcombat_fnc_cover_hold)<7} ||
        {[_u] call bcombat_fnc_cover_halt_epoch<0} || {[_u] call bcombat_fnc_cover_moving}) exitWith {-1};
    (((_u getVariable "bcombat_owner") get "claims") get "move") select 3
};
CP_features = {
    params ["_u"];
    ["PATH","MOVE","ANIM"] apply {_u checkAIFeature _x}
};
CP_consent = {
    params ["_u"];
    [_u] call bcombat_fnc_is_ai_unit && {[_u] call bcombat_fnc_can_move_to_cover} &&
    {!(false in ([_u] call CP_features))} && {(group _u call bcombat_fnc_group_get_waypoint) select 3} &&
    {vectorMagnitude velocity _u<.3} && {!([_u] call bcombat_fnc_hop_active)} &&
    {toUpper unitPos _u in ["AUTO",toUpper (_u getVariable ["bcombat_stance",""])]}
};
CP_decisionTick = {};
CP_decisionEnd = {};
