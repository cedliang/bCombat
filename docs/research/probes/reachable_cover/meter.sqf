// Optional deep counters. All durations are nested except the first four.
// The repeated workload never uses the travel probe outside selection.
RC_meterNames = ["cover_situation","cover_held","cover_pool","cover_evaluate","cover_eval_outdoor",
    "cover_pos_clear","cover_is_occupied","cover_destination_protected","hard_occlusion_hit",
    "cover_score","cover_path_term","cover_spot_engage_stance","hop_probe","hop_corner",
    "hop_path_clear","hop_capsule_clear","hop_ray_blocked","hop_boxes_collect","hop_boxes_clear"];
RC_installMeters = {
    {
        private _name = "bcombat_fnc_" + _x;
        private _fn = missionNamespace getVariable _name;
        missionNamespace setVariable [format ["RC_old_%1",_forEachIndex],_fn];
        missionNamespace setVariable [_name,compile format ["
            if (!RC_active) exitWith { _this call RC_old_%1 };
            private _rcTimer = diag_tickTime;
            private _rcValue = _this call RC_old_%1;
            RC_ms set [%1,(RC_ms select %1)+(diag_tickTime-_rcTimer)*1000];
            RC_ops set [%1,1+(RC_ops select %1)];
            if (isNil '_rcValue') exitWith { nil };
            _rcValue
        ",_forEachIndex]];
    } forEach RC_meterNames;
    RC_dry = bcombat_fnc_hop_probe;
};
