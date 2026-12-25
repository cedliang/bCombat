// How tight the hold of his fire is: men who see their enemy in the open at 40, 60 and 100 m, bCombat off, held four times for six
// seconds by setting the shot timer back in every frame to the whole time between two shots ("one"), or to twice or five times that,
// which Arma cuts to one. "none" is not held.
// One line a man: [ZL] [way, metres, rounds while held (from 0.3 s on), rounds while free, fire modes of the first, seconds between
// them, state of the timer after it is set, mode at the end]
private _saved = bcombat_enable;
bcombat_enable = false;
ZL = [];
private _all = [];
private _ways = [["one", 1], ["two", 2], ["five", 5], ["none", 0]];
for "_i" from 0 to 63 do {
	private _o = [2500 + 30 * (_i mod 16), 2500 + 200 * floor (_i / 16), 0];
	private _range = [40, 60, 100, 40] select floor (_i / 16);
	private _u = [west, _o] call BCT_spawnUnit;
	private _e = [east, _o vectorAdd [0, _range, 0]] call BCT_spawnUnit;
	{ _all pushBack (createVehicle ["Land_VR_Block_01_F", _o vectorAdd [_x select 0, _x select 1, 0], [], 0, "CAN_COLLIDE"]); } forEach [[-15, 0], [-15, 20], [-15, 40], [-15, 60]];
	{ _x allowDamage false; _x allowFleeing 0; (group _x) setBehaviour "COMBAT"; } forEach [_u, _e];
	(group _u) setCombatMode "YELLOW"; (group _e) setCombatMode "BLUE";
	{ _u disableAI _x } forEach ["PATH", "FSM", "COVER", "AUTOCOMBAT"];
	{ _e disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FSM", "COVER"];
	_u setUnitPos "MIDDLE"; _e setUnitPos "UP"; _u setDir 0; _e setDir 180;
	private _l = createHashMapFromArray [["u", _u], ["e", _e], ["way", _ways select (_i mod 4)], ["range", _range], ["held", 0], ["modes", createHashMap], ["free", 0], ["gaps", []], ["last", 0], ["phase", -1]];
	_u setVariable ["ZL", _l];
	_u addEventHandler ["Fired", {
		private _l = (_this select 0) getVariable "ZL"; (_this select 0) setAmmo [_this select 1, 30];
		if (ZON && { time - ZON_AT > 0.3 }) then { _l set ["held", (_l get "held") + 1]; private _m = _this select 3; (_l get "modes") set [_m, ((_l get "modes") getOrDefault [_m, 0]) + 1]; (_l get "gaps") pushBack ((time - (_l get "last")) toFixed 2); } else { _l set ["free", (_l get "free") + 1]; };
		_l set ["last", time];
	}];
	ZL pushBack _l; _all append [_u, _e];
};
ZON = false; ZON_AT = 0;
sleep 4;
{ (_x get "u") reveal [_x get "e", 4]; (_x get "u") doTarget (_x get "e"); } forEach ZL;
private _pfh = [{ if (ZON) then { { private _k = (_x get "way") select 1; if (_k > 0) then { private _u = _x get "u"; _u setWeaponReloadingTime [_u, currentMuzzle _u, _k]; if ((_x get "phase") < 0) then { _x set ["phase", (weaponState _u) select 5]; }; }; } forEach ZL; }; }, 0] call CBA_fnc_addPerFrameHandler;
sleep 6;
for "_r" from 1 to 4 do { ZON = true; ZON_AT = time; sleep 6; ZON = false; sleep 5; };
{ diag_log text format ["[ZL] %1", str [(_x get "way") select 0, _x get "range", _x get "held", _x get "free", toArray (_x get "modes"), (_x get "gaps") select [0, 12], _x get "phase", currentWeaponMode (_x get "u")]]; } forEach ZL;
[_pfh] call CBA_fnc_removePerFrameHandler;
{ deleteVehicle _x } forEach _all;
bcombat_enable = _saved;
{ private _m = _x; diag_log text format ["[ZM] %1 reload %2 dispersion ai %3 %4", _m, getNumber (configFile >> "CfgWeapons" >> "arifle_MX_ACO_pointer_F" >> _m >> "reloadTime"), getNumber (configFile >> "CfgWeapons" >> "arifle_MX_ACO_pointer_F" >> _m >> "aiRateOfFire"), getNumber (configFile >> "CfgWeapons" >> "arifle_MX_ACO_pointer_F" >> _m >> "maxRange")]; } forEach getArray (configFile >> "CfgWeapons" >> "arifle_MX_ACO_pointer_F" >> "modes");
[true, "x"] call BCT_assertTrue;
