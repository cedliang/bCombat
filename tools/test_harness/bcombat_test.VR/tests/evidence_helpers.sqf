// Keep the actual sweep available for deliberate calls at a known phase.
BCT_evidenceKeys = ["bcombat_fnc_maintenance_tick","bcombat_allow_grenades","bcombat_allow_initiative",
	"bcombat_allow_halt_cover","bcombat_degradation_distance","bcombat_allow_investigate","bcombat_allow_pursuit"];
BCT_evidenceSaved = BCT_evidenceKeys apply { missionNamespace getVariable _x };
bcombat_fnc_maintenance_tick = {};
bcombat_allow_grenades = false;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
bcombat_degradation_distance = -1;
bcombat_allow_investigate = true;
bcombat_allow_pursuit = true;
BCT_screened = {
	params ["_base",["_distance",90]];
	private _wall = createVehicle ["Land_Cargo20_blue_F",_base vectorAdd [0,20,0],[],0,"CAN_COLLIDE"];
	private _u = [west,_base] call BCT_spawnUnit;
	private _e = [east,_base vectorAdd [0,_distance,0]] call BCT_spawnUnit;
	_e disableAI "ALL";
	_e setPosATL (_base vectorAdd [0,_distance,0]);
	_u setPosATL _base;
	_u setDir 0;
	_u disableAI "FSM";
	_u disableAI "FIREWEAPON";
	(group _u) setBehaviour "COMBAT";
	(group _u) setCombatMode "YELLOW";
	[[_u] call BCT_waitUnitInit,"observer init"] call BCT_assertTrue;
	[[_u,_e] call bcombat_fnc_is_visible,"screened subject"] call BCT_assertFalse;
	[_u,_e,_wall]
};
BCT_endEvidence = {
	{ missionNamespace setVariable [_x,BCT_evidenceSaved select _forEachIndex] } forEach BCT_evidenceKeys;
	BCT_evidenceKeys = nil;
	BCT_evidenceSaved = nil;
	BCT_screened = nil;
	BCT_endEvidence = nil;
};
