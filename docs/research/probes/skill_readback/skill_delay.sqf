// How long after a setSkill the engine applies it the second time, on a machine that is not the server.
// Run there. The written values lie well off the 1/254 steps, so the second application shows as a change of the value.
// Returns [frames per second, writes, writes whose second application was not seen within 8 s, sorted delays in seconds,
// largest change of a value in steps of 1/254, largest distance of a returned value from a step in steps].
params [["_base", [0, 0, 0]], ["_rounds", 10], ["_burn", 0]];

private _savedEnable = bcombat_enable;
bcombat_enable = false;
private _units = [];
for "_i" from 0 to 5 do {
	private _u = (createGroup [west, true]) createUnit ["B_Soldier_F", _base vectorAdd [8 * _i, 0, 0], [], 0, "NONE"];
	{ _u disableAI _x } forEach ["MOVE", "TARGET", "AUTOTARGET", "AUTOCOMBAT"];
	_units pushBack _u;
};
BCT_sd_burn = _burn;
private _slow = addMissionEventHandler ["EachFrame", {
	if (BCT_sd_burn > 0) then { private _t = diag_tickTime + BCT_sd_burn; for "_i" from 0 to 1e6 do { if (diag_tickTime > _t) exitWith {} } };
}];
BCT_sd_open = [];
BCT_sd_delays = [];
BCT_sd_change = 0;
BCT_sd_grid = 0;
private _ef = addMissionEventHandler ["EachFrame", {
	private _open = [];
	{
		_x params ["_u", "_raw", "_t"];
		private _v = _u skill "aimingAccuracy";
		if (abs (_v - _raw) < 0.00005) then {
			_open pushBack _x;
		} else {
			BCT_sd_delays pushBack (diag_tickTime - _t);
			BCT_sd_change = BCT_sd_change max (254 * abs (_v - _raw));
			BCT_sd_grid = BCT_sd_grid max abs (254 * _v - round (254 * _v));
		};
	} forEach BCT_sd_open;
	BCT_sd_open = _open;
}];
sleep 2;
private _f0 = diag_frameNo;
private _t0 = diag_tickTime;
private _missed = 0;
for "_i" from 1 to _rounds do {
	isNil {
		{
			_x setSkill ["aimingAccuracy", (60 + floor random 150 + 0.2 + random 0.6) / 254];
			BCT_sd_open pushBack [_x, _x skill "aimingAccuracy", diag_tickTime];
		} forEach _units;
	};
	private _until = diag_tickTime + 8;
	waitUntil { BCT_sd_open isEqualTo [] || { diag_tickTime > _until } };
	_missed = _missed + count BCT_sd_open;
	BCT_sd_open = [];
	sleep random 0.3;
};
private _fps = (diag_frameNo - _f0) / (diag_tickTime - _t0);
removeMissionEventHandler ["EachFrame", _ef];
removeMissionEventHandler ["EachFrame", _slow];
{ deleteVehicle _x } forEach _units;
bcombat_enable = _savedEnable;
BCT_sd_delays sort true;
[_fps, 6 * _rounds, _missed, BCT_sd_delays, BCT_sd_change, BCT_sd_grid]
