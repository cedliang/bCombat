// Ways to hold the fire of an AI soldier who sees his enemy at 60 m, bCombat off: "flag" (disableAI "FIREWEAPON") and his weapon set
// back in every frame to the moment right after a shot, "timer" by all the time between two shots, "timer scaled" by 0.15 s of it.
// Also tried: the timer at most every 0.05 s, unit combat mode GREEN and BLUE. Two frame rates, three rounds each: 5 s of fire,
// 4.5 s held, 6 s after. In the third round his magazine is emptied as he is held.
// One line a soldier and round: [PHF] frame rate|round|weapon|way|rounds a second before|rounds while held|rounds a second after|
// seconds from the release to the first round|degrees his weapon points off the enemy while held|frames a second|seconds until his
// magazine is changed, -1 not in time|seconds between two shots
private _saved = bcombat_enable;
bcombat_enable = false;
private _cells = [];
{ private _m = _x; for "_i" from 1 to 4 do { _cells pushBack ["", _m]; }; } forEach ["flag", "timer", "timer scaled"];
{ private _w = _x; { _cells pushBack [_w, _x]; _cells pushBack [_w, _x]; } forEach ["flag", "timer", "timer scaled"]; } forEach ["LMG_Mk200_F", "srifle_GM6_F", "srifle_LRR_F"];
private _all = [];
private _lanes = [];
{
	_x params ["_weapon", "_method"];
	private _o = [2500 + 30 * (_forEachIndex mod 20), 2500 + 200 * floor (_forEachIndex / 20), 0];
	private _u = [west, _o] call BCT_spawnUnit;
	private _e = [east, _o vectorAdd [0, 60, 0]] call BCT_spawnUnit;
	{ _all pushBack (createVehicle ["Land_VR_Block_01_F", _o vectorAdd [_x select 0, _x select 1, 0], [], 0, "CAN_COLLIDE"]); } forEach [[-15, 0], [-15, 20], [-15, 40], [-15, 60]];
	if (_weapon != "") then {
		removeAllWeapons _u;
		private _mag = (compatibleMagazines _weapon) select 0;
		for "_i" from 1 to 4 do { _u addMagazine _mag; };
		_u addWeapon _weapon;
		_u selectWeapon _weapon;
	};
	{ _x allowDamage false; _x allowFleeing 0; (group _x) setBehaviour "COMBAT"; } forEach [_u, _e];
	(group _u) setCombatMode "RED";
	(group _e) setCombatMode "BLUE";
	{ _u disableAI _x } forEach ["PATH", "FSM", "COVER", "AUTOCOMBAT"];
	{ _e disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FSM", "COVER"];
	_u setUnitPos "MIDDLE"; _e setUnitPos "UP";
	_u setDir 0; _e setDir 180;
	private _l = createHashMapFromArray [["u", _u], ["e", _e], ["w", _weapon], ["m", _method], ["shots", []], ["aim", []]];
	_u setVariable ["PR_l", _l];
	_u addEventHandler ["Fired", { ((( _this select 0) getVariable "PR_l") get "shots") pushBack time; if (count (magazinesAmmo (_this select 0)) < 3) then { (_this select 0) setVehicleAmmo 1; }; }];
	_lanes pushBack _l;
	_all append [_u, _e];
} forEach _cells;
sleep 4;
{ (_x get "u") reveal [_x get "e", 4]; (_x get "u") doTarget (_x get "e"); } forEach _lanes;
PR_lanes = _lanes;
PR_on = false;
PR_burn = 0;
PR_frames = 0;
private _pfh = [{
	PR_frames = PR_frames + 1;
	if (PR_burn > 0) then { private _t = diag_tickTime; for "_a" from 1 to 20000 do { if (diag_tickTime - _t >= PR_burn) exitWith {}; for "_b" from 1 to 200 do { sqrt _b }; }; };
	if (!PR_on) exitWith {};
	{
		private _m = _x get "m";
		if (_m == "timer scaled") then {
			private _u = _x get "u"; private _z = currentMuzzle _u; private _w = currentWeapon _u;
			private _cfg = configFile >> "CfgWeapons" >> _w; if (_z != _w) then { _cfg = _cfg >> _z; };
			private _t = selectMin ((getArray (_cfg >> "modes")) apply { getNumber ((if (_x == "this") then { _cfg } else { _cfg >> _x }) >> "reloadTime") });
			_x set ["rt", _t];
			_u setWeaponReloadingTime [_u, _z, (0.15 / _t) min 1];
		};
		if (_m == "timer" || { _m == "timer 0.05 s" && { time >= (_x getOrDefault ["nx", 0]) } }) then {
			_x set ["nx", time + 0.05];
			private _u = _x get "u";
			_u setWeaponReloadingTime [_u, currentMuzzle _u, 1];
		};
	} forEach PR_lanes;
}, 0] call CBA_fnc_addPerFrameHandler;
private _on = {
	PR_on = true;
	{
		private _u = _x get "u";
		switch (_x get "m") do { case "flag": { _u disableAI "FIREWEAPON" }; case "green": { _u setUnitCombatMode "GREEN" }; case "blue": { _u setUnitCombatMode "BLUE" }; };
	} forEach PR_lanes;
};
private _off = {
	PR_on = false;
	{
		private _u = _x get "u";
		switch (_x get "m") do { case "flag": { _u enableAI "FIREWEAPON" }; case "green"; case "blue": { _u setUnitCombatMode "RED" }; };
	} forEach PR_lanes;
};
{
	_x params ["_label", "_burn"];
	PR_burn = _burn;
	sleep 8;
	for "_round" from 1 to 3 do {
		private _t0 = time; private _f0 = PR_frames; private _r0 = diag_tickTime;
		sleep 5;
		private _t1 = time;
		isNil _on;
		// Round 3: his magazine is emptied. Does he change it while his fire is held?
		if (_round == 3) then { sleep 0.3; { private _u = _x get "u"; _x set ["m0", count magazines _u]; _x set ["full", -1]; _u setAmmo [currentWeapon _u, 0]; } forEach _lanes; };
		sleep 1; { _x set ["aim", []] } forEach _lanes;
		for "_i" from 1 to 10 do { sleep 0.35; if (_round == 3) then { { private _u = _x get "u"; if ((_x get "full") < 0 && { _u ammo currentWeapon _u > 0 }) then { _x set ["full", time - _t1] } } forEach _lanes; }; { private _u = _x get "u"; (_x get "aim") pushBack (acos (((_u weaponDirection currentWeapon _u) vectorCos ((eyePos _u) vectorFromTo (aimPos (_x get "e")))) min 1)); } forEach _lanes; };
		private _t2 = time;
		isNil _off;
		sleep 6;
		{
			private _s = _x get "shots";
			private _after = _s select { _x > _t2 };
			diag_log text format ["[PHF] %1|%2|%3|%4|before %5|held %6|after %7|first %8|aim %9|fps %10|full %11|rt %12", _label, _round, _x get "w", _x get "m",
				(({ _x > _t0 && _x <= _t1 } count _s) / (_t1 - _t0)) toFixed 2, { _x > _t1 + 0.12 && _x <= _t2 } count _s, ((count _after) / 6) toFixed 2,
				(if (_after isEqualTo []) then { -1 } else { (_after select 0) - _t2 }) toFixed 2, ((_x get "aim") call BIS_fnc_arithmeticMean) toFixed 1, ((PR_frames - _f0) / (diag_tickTime - _r0)) toFixed 0, _x getOrDefault ["full", -9], _x getOrDefault ["rt", 0]];
		} forEach _lanes;
	};
} forEach [["normal", 0], ["10 fps", 0.095]];
[_pfh] call CBA_fnc_removePerFrameHandler;
{ deleteVehicle _x } forEach _all;
bcombat_enable = _saved;
[true, "ran"] call BCT_assertTrue;
