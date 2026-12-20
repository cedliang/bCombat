// Which group settings produce native ATTACK, and does it matter whether bCombat is running?
// Layout follows bench_attack: a six-man west squad (TL, AR, four riflemen) in a line, scattered low barriers and
// two wall pieces in the field, a four-man east fire team 150 m north behind low barriers with PATH disabled.
// Contact is revealed both ways at level 2 at the start. Everyone is invulnerable so each arm keeps the same actors.
// Conditions rotate over the nine sites with the cycle number. Factors: west combat mode, enableAttack and an
// active MOVE waypoint 300 m north (through the east line). Condition 8 locks the west squad in AWARE
// (AUTOCOMBAT disabled), a probe of whether ATTACK needs COMBAT. In case incid_notgt the bCombat fire task's
// engage step sees a zero targeting distance, so it never issues doTarget (a decomposition arm, not a gameplay option).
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
private _fieldCover = [
	["Land_CncBarrier_F", -14, 25], ["Land_CncBarrier_F", 6, 30], ["Land_CncWall1_F", -4, 50],
	["Land_CncBarrier_F", 16, 60], ["Land_CncBarrier_F", -10, 80], ["Land_CncWall1_F", 8, 95],
	["Land_CncBarrier_F", -2, 115]
];
private _eastDy = 150;
private _westLine = [[-10,0,0], [-6,0,0], [-2,0,0], [2,0,0], [6,0,0], [10,0,0]];
private _eastLine = [[-9,0,0], [-3,0,0], [3,0,0], [9,0,0]];
call AA_fullDetail;
call AA_wrapOwner;
call AA_wrapCmds;
// incid_notgt: the bCombat fire task never hands the engine a target (doTarget) at any range.
private _variant = (AA_case splitString "_") param [1, ""];
AA_noTarget = AA_loaded && { _variant == "notgt" };
["variant", _variant, AA_noTarget] call AA_log;
private _objects = [];
private _all = [];
for "_i" from 0 to 8 do {
	private _base = [_i] call AA_site;
	private _c = _conds select ((_i + AA_cycle) mod 9);
	_c params ["_cm", "_atk", "_wp", "_aware"];
	{
		_x params ["_cls", "_dx", "_dy"];
		private _o = createVehicle [_cls, _base vectorAdd [_dx, _dy, 0], [], 0, "CAN_COLLIDE"];
		_o setDir 0;
		_objects pushBack _o;
	} forEach (_fieldCover + (_eastLine apply { ["Land_CncBarrier_F", _x select 0, _eastDy - 3] }));
	private _west = [west, _base, AA_westClasses, _westLine] call AA_squad;
	private _east = [east, _base vectorAdd [0, _eastDy, 0], AA_eastClasses, _eastLine, false, 180] call AA_squad;
	private _gw = group (_west select 0);
	private _ge = group (_east select 0);
	_gw setCombatMode _cm;
	_gw enableAttack _atk;
	if (_aware) then {
		{ _x disableAI "AUTOCOMBAT" } forEach _west;
		_gw setBehaviour "AWARE";
	} else {
		_gw setBehaviour "COMBAT";
	};
	if (_wp) then {
		private _w = _gw addWaypoint [_base vectorAdd [0, 300, 0], 0];
		_w setWaypointType "MOVE";
		_w setWaypointCompletionRadius 20;
		_gw setCurrentWaypoint _w;
	};
	_ge setCombatMode "YELLOW";
	_ge setBehaviour "COMBAT";
	{ _x disableAI "PATH"; } forEach _east;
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
{
	_x params ["_site", "_west", "_east"];
	{ _x reveal [_east select 0, 2]; } forEach _west;
	{ _x reveal [_west select 0, 2]; } forEach _east;
} forEach AA_tracks;
call AA_startSampler;
sleep _window;
{
	_x params ["_site", "_west"];
	["post", _site, attackEnabled group (_west select 0), combatMode group (_west select 0), behaviour (_west select 0)] call AA_log;
} forEach AA_tracks;
[_objects] call AA_finish;
_ok
