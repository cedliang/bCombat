if !(call BCR_clearStock) exitWith { false };
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _settings = [worldName,bcombat_allow_cover,bcombat_cover_mode,bcombat_cover_radius,bcombat_allow_direct_hop,
    bcombat_allow_halt_cover,bcombat_allow_contact_cover,bcombat_allow_smoke_grenades,bcombat_allow_reveal,
    bcombat_allow_hearing,bcombat_degradation_distance,bcombat_hop_max_dist,bcombat_cover_approach_bonus,
    bcombat_cover_path_finalists,bcombat_cover_fight_finalists,bcombat_allow_initiative,bcombat_features_clock,
    bcombat_cover_fight_min_pass,bcombat_danger_max_distance,bcombat_debug_enable,bcombat_visibility_threshold];
(["settings"] + _settings) call BCR_log;
CP_light = (call compile preprocessFileLineNumbers "params.sqf") select 5;
CP_rows = [];
call BCB_beginIsolationCheck;
private _ok = call compile preprocessFileLineNumbers "scene.sqf";
[_case] call BCB_endIsolationCheck;
{ _x call BCR_log } forEach CP_rows;
["end",_case,_cycles,CP_light,count CP_rows] call BCR_log;
_ok
