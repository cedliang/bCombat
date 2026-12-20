// First incidence fixture (December 2026), kept as case incidv1 because its native result contradicts the later
// fixture: here the east team is RED at 120 m and opens fire, and native RED squads with enableAttack false still
// attacked. Recovered verbatim from the study transcript; only this header was added.
// Which group settings produce native ATTACK, and does it matter whether bCombat is running?
// Nine AI-led west squads of six, each against a dug-in east fire team 120 m north behind low barriers.
// Everyone is invulnerable so every arm keeps the same actors for the whole window. No knowledge is supplied.
// Conditions rotate over the nine sites with the cycle number. Factors: group combat mode, enableAttack,
// and an active MOVE waypoint 300 m north (through the east position). Condition 8 locks the west
// squad in AWARE (AUTOCOMBAT disabled), a probe of whether ATTACK needs COMBAT.
params ["_window"];
private _conds = [
	["YELLOW", true, false, false],
	["YELLOW", true, true, false],
	["YELLOW", false, false, false],
	["YELLOW", false, true, false],
	["RED", true, false, false],
	["RED", true, true, false],
	["RED", false, false, false],
	["RED", false, true, false],
	["RED", true, false, true]
];
call AA_fullDetail;
call AA_wrapOwner;
private _objects = [];
private _all = [];
for "_i" from 0 to 8 do {
	private _base = [_i] call AA_site;
	private _c = _conds select ((_i + AA_cycle) mod 9);
	_c params ["_cm", "_atk", "_wp", "_aware"];
	private _west = [west, _base, AA_westClasses] call AA_squad;
	private _east = [east, _base vectorAdd [0, 120, 0], AA_eastClasses, AA_line, false, 180] call AA_squad;
	{
		private _b = createVehicle ["Land_CncBarrier_F", _base vectorAdd [_x, 116, 0], [], 0, "CAN_COLLIDE"];
		_b setDir 0;
		_objects pushBack _b;
	} forEach [-12, -6, 0, 6, 12];
	private _gw = group (_west select 0);
	private _ge = group (_east select 0);
	_gw setCombatMode _cm;
	_gw enableAttack _atk;
	if (_aware) then {
		{ _x disableAI "AUTOCOMBAT" } forEach _west;
		_gw setBehaviour "AWARE";
	} else {
		_gw setBehaviour "AWARE";
	};
	if (_wp) then {
		private _w = _gw addWaypoint [_base vectorAdd [0, 300, 0], 0];
		_w setWaypointType "MOVE";
		_w setWaypointCompletionRadius 20;
		_gw setCurrentWaypoint _w;
	};
	_ge setCombatMode "RED";
	_ge setBehaviour "COMBAT";
	{ _x disableAI "PATH"; _x setUnitPos "MIDDLE"; } forEach _east;
	{ [_x, _i, "w", _forEachIndex] call AA_watch } forEach _west;
	{ [_x, _i, "e", _forEachIndex] call AA_watch } forEach _east;
	_gw addEventHandler ["EnableAttackChanged", { params ["_g", "_on"]; ["ev", time - AA_t0, "EnableAttackChanged", _g getVariable ["AA_site", -1], _on] call AA_log; }];
	_gw setVariable ["AA_site", _i];
	["site", _i, _base, _c, attackEnabled _gw, combatMode _gw, behaviour (_west select 0)] call AA_log;
	AA_tracks pushBack [_i, _west, _east];
	_objects append _west;
	_objects append _east;
	_all append _west;
	_all append _east;
};
private _ok = [_all] call AA_waitInit;
["ready", _ok, time - AA_t0] call AA_log;
AA_t0 = time;
call AA_startSampler;
sleep _window;
{
	_x params ["_site", "_west"];
	["post", _site, attackEnabled group (_west select 0), combatMode group (_west select 0), behaviour (_west select 0)] call AA_log;
} forEach AA_tracks;
[_objects] call AA_finish;
_ok
