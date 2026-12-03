// Initiative in lulls must yield to mission locks and recent combat.

private _savedDetail = bcombat_degradation_distance;
private _savedAllow = bcombat_allow_initiative;
private _savedLull = bcombat_initiative_lull;
private _savedEnable = bcombat_enable;
private _savedCover = bcombat_allow_cover;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_initiative = false;
bcombat_initiative_lull = 4;

(call compile preprocessFileLineNumbers "tests\initiative_helpers.sqf") params ["_iniMake", "_iniQuiet", "_iniTry"];

private _wall = [["Land_Stone_8m_F", [0, 0, 0]]];

private _lockCases = [
	["path_lock", { params ["_u"]; _u disableAI "PATH"; }],
	["cover_lock", { params ["_u"]; _u disableAI "COVER"; }],
	["cover_setting_off", { bcombat_allow_cover = false; }],
	["target_lock", { params ["_u"]; _u disableAI "TARGET"; }],
	["fireweapon_lock", { params ["_u"]; _u disableAI "FIREWEAPON"; }],
	["hold_fire_blue", { params ["_u"]; _u setVariable ["BCT_mode", "BLUE"]; }],
	["hold_fire_green", { params ["_u"]; _u setVariable ["BCT_mode", "GREEN"]; }],
	["mission_dostop", { params ["_u"]; doStop _u; }],
	["mission_forcespeed", { params ["_u"]; _u forceSpeed 0; }],
	// A HOLD waypoint pins the soldier, but firing from where it stands stays allowed.
	// The waypoint itself may walk the leader onto its exact position, so movement is not checked.
	["hold_waypoint", { params ["_u"]; private _wp = (group _u) addWaypoint [getPosATL _u, 0]; _wp setWaypointType "HOLD"; }, ["", "fire"], false],
	["recent_fire", { params ["_u"]; [_u] call _iniQuiet; _u setVariable ["bcombat_fire_time", time]; }],
	["recent_incoming", { params ["_u"]; [_u] call _iniQuiet; _u setVariable ["bcombat_suppression_time", time]; }],
	["suppressed", { params ["_u"]; [_u] call _iniQuiet; _u setVariable ["bcombat_suppression_level", 90]; }],
	["bcombat_disabled", { bcombat_enable = false; }]
];
{
	_x params ["_label", "_apply", ["_allowed", [""]], ["_checkMove", true]];
	([[1600 + _forEachIndex * 300, 7400, 0], _wall, [2.5, -1.2, 0], [0, 50, 0]] call _iniMake) params ["_u", "_t", "_o"];
	[{ unitReady _u && { vectorMagnitude (velocity _u) < 0.1 } }, 6, 0.1] call BCT_waitUntil;
	[_u] call _apply;
	sleep 1;
	[{ vectorMagnitude (velocity _u) < 0.1 }, 4, 0.1] call BCT_waitUntil;
	if !(_label in ["recent_fire", "recent_incoming", "suppressed"]) then { [_u] call _iniQuiet; };
	private _start = getPosATL _u;
	private _res = [_u, _t, true] call _iniTry;
	bcombat_enable = _savedEnable;
	bcombat_allow_cover = _savedCover;
	[_res in _allowed, format ["%1: initiative must not act (got %2)", _label, _res]] call BCT_assertTrue;
	[([_u] call bcombat_fnc_task_get_name) in ["", ["", "bcombat_fnc_task_fire"] select (_res == "fire")], format ["%1: no initiative task should start", _label]] call BCT_assertTrue;
	sleep 1.5;
	if (_checkMove) then {
		[(getPosATL _u) distance2D _start < 0.5, format ["%1: the soldier must not move (moved=%2)", _label, (getPosATL _u) distance2D _start]] call BCT_assertTrue;
	};
	[[_u, _t] + _o] call BCT_cleanup;
} forEach _lockCases;

bcombat_degradation_distance = _savedDetail;
bcombat_allow_initiative = _savedAllow;
bcombat_initiative_lull = _savedLull;
bcombat_allow_cover = _savedCover;
bcombat_player_positions_until = -1;
bcombat_enable = _savedEnable;
