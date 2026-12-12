private _savedDegrade = bcombat_degradation_distance;
private _savedLofSafety = bcombat_allow_lof_safety;
private _savedLofSidestep = bcombat_allow_lof_sidestep;
private _savedSupFire = bcombat_allow_suppressive_fire;
private _savedSupDist = +bcombat_suppressive_fire_distance;
private _savedSupDur = +bcombat_suppressive_fire_duration;
private _savedFireBack = bcombat_allow_fire_back;
private _savedFireBackGrp = bcombat_allow_fire_back_group;
private _savedCqb = bcombat_allow_cqb_radar;
private _savedAllowCover = bcombat_allow_cover;
private _savedAllowSmoke = bcombat_allow_smoke_grenades;
private _savedWestInd = west getFriend independent;
private _savedIndWest = independent getFriend west;

bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_lof_safety = true;
bcombat_allow_lof_sidestep = false;
bcombat_allow_cover = false;
bcombat_allow_smoke_grenades = false;

private _cleanupObjs = [];
private _cleanupUnits = [];

// FIREWEAPON inhibit does not cut a burst the engine has already started: an MX SW AI burst is 8 rounds at
// ~0.2s spacing (up to ~1.6s). Wait until the shot counter _var on _u has been quiet for 0.6s (max 3s).
private _waitQuiet = {
	params ["_u", "_var"];
	private _n = _u getVariable [_var, 0];
	private _since = time;
	[{
		private _now = _u getVariable [_var, 0];
		if (_now != _n) then { _n = _now; _since = time; };
		(time - _since) >= 0.6
	}, 3, 0.05] call BCT_waitUntil
};
