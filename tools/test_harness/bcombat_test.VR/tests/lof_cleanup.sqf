// =========================================================================
// Cleanup & Setting Restoration
// =========================================================================
{ if (!isNull _x) then { [_x] call bcombat_fnc_task_clear; [_x, true] call bcombat_fnc_lof_watch_stop; }; } forEach _cleanupUnits;
{ if (!isNull _x) then { deleteVehicle _x; }; } forEach _cleanupObjs;
[_cleanupUnits] call BCT_cleanup;

bcombat_degradation_distance = _savedDegrade;
bcombat_allow_lof_safety = _savedLofSafety;
bcombat_allow_lof_sidestep = _savedLofSidestep;
bcombat_allow_suppressive_fire = _savedSupFire;
bcombat_suppressive_fire_distance = _savedSupDist;
bcombat_suppressive_fire_duration = _savedSupDur;
bcombat_allow_fire_back = _savedFireBack;
bcombat_allow_fire_back_group = _savedFireBackGrp;
bcombat_allow_cqb_radar = _savedCqb;
bcombat_allow_cover = _savedAllowCover;
bcombat_allow_smoke_grenades = _savedAllowSmoke;
west setFriend [independent, _savedWestInd];
independent setFriend [west, _savedIndWest];
bcombat_player_positions_until = -1;
