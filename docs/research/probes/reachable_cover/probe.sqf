if !(call BCR_clearStock) exitWith { false };
call compile preprocessFileLineNumbers "bench\helpers.sqf";
(call compile preprocessFileLineNumbers "design.sqf") params ["_world","_hops","_trace","_design","_sign"];
RC_detail = _trace;
RC_rows = [];
private _settings = [worldName,bcombat_allow_cover,bcombat_cover_mode,bcombat_cover_radius,bcombat_allow_direct_hop,
    bcombat_allow_halt_cover,bcombat_allow_contact_cover,bcombat_allow_smoke_grenades,bcombat_allow_reveal,
    bcombat_allow_hearing,bcombat_degradation_distance,bcombat_hop_max_dist,bcombat_cover_approach_bonus,
    bcombat_cover_path_finalists,bcombat_cover_fight_finalists,bcombat_debug_enable,bcombat_debug_levels];
(["settings"] + _settings) call BCR_log;
[(_settings select [0,15]),[_world,true,1,[40,25],true,true,false,true,true,true,-1,12,8,4,4],"release settings"] call BCT_assertEqual;
bcombat_allow_direct_hop = _hops;
bcombat_allowed_sides = [west];
call BCB_beginIsolationCheck;
call compile preprocessFileLineNumbers "selector.sqf";
call compile preprocessFileLineNumbers "observe.sqf";
private _ok = call compile preprocessFileLineNumbers "scene.sqf";
[_case] call BCB_endIsolationCheck;
bcombat_allow_direct_hop = _settings select 4;
private _rows = RC_rows;
RC_rows = [];
{ _x call BCR_log } forEach _rows;
["end",_case,count _rows,_hops,RC_detail] call BCR_log;
_ok
