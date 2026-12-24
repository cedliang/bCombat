// Needs --hc. Three of bCombat's own actions, cut by a transfer from the server to the client. The "stay" soldiers do the
// same without one.
//   peek     a lone soldier ends his initiative peek with a look at a point to the east. He leaves during the look. When
//            he is back and the enemy gone he walks 40 m north. "old" is the bearing of the point from where he stops.
//   attack   a member of a RED squad in ATTACK walks 60 m back to a spot by moveTo, watching it, as a cover move does
//   dash     a lone soldier in a direct hop of 11 m
private _hc = [{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 12, 0.25] call BCT_waitUntil;
if (!_hc) exitWith { ["HC1 not connected"] call BCT_skip };
private _client = owner HC1;
call compile preprocessFileLineNumbers "tests\evidence_helpers.sqf";
bcombat_player_positions_until = -1;
private _shift = bcombat_fnc_initiative_shift_free;
bcombat_fnc_initiative_shift_free = { true };
private _all = [];
private _lanes = [];
private _log = {
	params ["_what", ["_only", ""]];
	{
		_x params ["_label", "_u"];
		if (_only == "" || { _only in _label }) then {
			diag_log text format ["[BCOMBAT_TEST] INFO actions at=%1 lane=%2 owner=%3 t=%4 dir=%5 x=%6 y=%7 command=%8 anim=%9 speed=%10", _what, _label, [_client, 2] find owner _u,
				time toFixed 1, round getDir _u, ((getPosATL _u) select 0) toFixed 1, ((getPosATL _u) select 1) toFixed 1, currentCommand _u, animationState _u, (vectorMagnitude velocity _u) toFixed 1];
		};
	} forEach _lanes;
};

// Peeks.
private _peeks = [];
for "_i" from 0 to 7 do {
	private _base = [900 + _i * 120, 6000, 0];
	([_base] call BCT_screened) params ["_u", "_target", "_wall"];
	_all append [_u, _target, _wall];
	_u disableAI "AUTOTARGET";
	(group _u) enableAttack false;
	_lanes pushBack [(["peek#", "peekStay#"] select (_i > 4)) + str _i, _u];
	_peeks pushBack [_u, _target, _base, _i <= 4];
};
sleep 4;
["start", "peek"] call _log;
{
	_x params ["_u", "_target", "_base"];
	private _look = AGLToASL (_base vectorAdd [90, 0, 1.6]);
	private _ok = [_u, "bcombat_fnc_task_peek", bcombat_task_prio_initiative, [_base vectorAdd [0, -8, 0], _target, "Middle", _look]] call bcombat_fnc_task_set;
	if (!_ok) then { diag_log "[BCOMBAT_TEST] INFO actions peek refused"; };
} forEach _peeks;
private _pending = _peeks select { _x select 3 };
private _until = time + 15;
while { _pending isNotEqualTo [] && { time < _until } } do {
	{
		private _u = _x select 0;
		if (_u getVariable ["bcombat_peek_watch", false]) then {
			diag_log text format ["[BCOMBAT_TEST] INFO actions peek look begins on %1 t=%2", _u, time toFixed 1];
			(group _u) setGroupOwner _client;
			_u setVariable ["BCT_sent", true];
		};
	} forEach _pending;
	_pending = _pending select { !((_x select 0) getVariable ["BCT_sent", false]) };
	sleep 0.02;
};
diag_log text format ["[BCOMBAT_TEST] INFO actions peeks not sent: %1", count _pending];
private _travellers = (_peeks select { _x select 3 }) apply { _x select 0 };
[{ _travellers findIf { owner _x != _client } < 0 }, 30, 0.05] call BCT_waitUntil;
diag_log text format ["[BCOMBAT_TEST] INFO actions peek marks left on the server: %1", _travellers apply { _x getVariable ["bcombat_peek_watch", false] }];
["away", "peek"] call _log;
sleep 10;
["before the return", "peek"] call _log;
{ (group _x) setGroupOwner 2 } forEach _travellers;
[{ _travellers findIf { !local _x } < 0 }, 40, 0.05] call BCT_waitUntil;
{ sleep _x; [format ["back +%1", [0, 5, 30] select _forEachIndex], "peek"] call _log; } forEach [0, 5, 25];
{
	_x params ["_u", "_target", "_base"];
	deleteVehicle _target;
	(group _u) setBehaviour "AWARE";
	_u enableAI "FSM";
	_u doMove (_base vectorAdd [0, 40, 0]);
} forEach _peeks;
sleep 25;
{
	_x params ["_u", "", "_base", "_goes"];
	diag_log text format ["[BCOMBAT_TEST] INFO actions peek went=%1 aims %2 old=%3 walked to %4 m of the point", _goes, round ((_u weaponDirection currentWeapon _u) call { ((_this select 0) atan2 (_this select 1) + 360) mod 360 }),
		round (_u getDir (_base vectorAdd [90, 0, 0])), round (_u distance2D (_base vectorAdd [0, 40, 0]))];
} forEach _peeks;

// Dashes.
bcombat_allow_direct_hop = true;
private _dashers = [];
for "_i" from 0 to 7 do {
	private _u = [west, [900 + _i * 60, 6500, 0]] call BCT_spawnUnit;
	_all pushBack _u;
	_u allowDamage false;
	_u setDir 90;
	(group _u) setBehaviour "AWARE";
	(group _u) setCombatMode "BLUE";
	_lanes pushBack [(["dash#", "dashStay#"] select (_i > 4)) + str _i, _u];
	_dashers pushBack [_u, _i <= 4];
};
sleep 4;
{
	_x params ["_u", "_goes"];
	private _hop = createHashMap;
	isNil { _hop = [_u, [_u, (getPosATL _u) vectorAdd [11, 0, 0]] call bcombat_fnc_hop_probe] call bcombat_fnc_hop_start; };
	_x pushBack (_hop getOrDefault ["result", "none"]);
	_x pushBack getPosATL _u;
} forEach _dashers;
["dash start", "dash"] call _log;
sleep 2.8;
{ if (_x select 1) then { (group (_x select 0)) setGroupOwner _client; }; } forEach _dashers;
for "_i" from 1 to 16 do { [format ["dash %1", _i], "dash"] call _log; sleep 0.5; };
{ diag_log text format ["[BCOMBAT_TEST] INFO actions dash went=%1 result='%2' ran=%3 m of 11", _x select 1, _x select 2, ((_x select 0) distance2D (_x select 3)) toFixed 1]; } forEach _dashers;

// Attacks.
private _squads = [];
{
	private _base = [350 + 500 * _forEachIndex, 1750, 0];
	private _g = createGroup [west, true];
	for "_i" from 0 to 5 do {
		private _u = _g createUnit ["B_Soldier_F", _base vectorAdd [_i * 5, 0, 0], [], 0, "NONE"];
		_u allowDamage false;
		_u allowFleeing 0;
		_all pushBack _u;
	};
	(leader _g) disableAI "PATH";
	_g setBehaviour "COMBAT";
	_g setCombatMode "RED";
	private _e = [east, _base vectorAdd [8, 110, 0]] call BCT_spawnUnit;
	_e allowDamage false;
	{ _e disableAI _x } forEach ["FIREWEAPON", "MOVE", "TARGET", "AUTOTARGET", "FSM"];
	_e setUnitPos "UP";
	_all pushBack _e;
	{ _x reveal [_e, 4]; } forEach units _g;
	_squads pushBack [_g, _x, _e, _base];
} forEach [true, false];
bcombat_allowed_sides = [civilian];
private _found = [[], []];
[{
	{ _found set [_forEachIndex, (units (_x select 0)) select { _x != leader _x && { currentCommand _x == "ATTACK" } }]; } forEach _squads;
	_found findIf { count _x < 3 } < 0
}, 40, 0.1] call BCT_waitUntil;
{
	private _who = ["attack#", "attackStay#"] select _forEachIndex;
	{ _lanes pushBack [_who + str _forEachIndex, _x]; } forEach _x;
} forEach _found;
["attack start", "attack"] call _log;
((_squads select 0) select 0) setGroupOwner _client;
{
	private _base = (_squads select _forEachIndex) select 3;
	{
		_x disableAI "TARGET"; _x disableAI "AUTOTARGET";
		private _spot = _base vectorAdd [_forEachIndex * 8, -60, 0];
		_x doWatch (_spot vectorAdd [0, 0, 1.5]);
		_x moveTo _spot;
	} forEach _x;
} forEach _found;
private _g = (_squads select 0) select 0;
for "_i" from 1 to 8 do { sleep 1; [format ["attack %1 s", _i], "attack"] call _log; };
[{ !local _g && { (units _g) findIf { local _x } < 0 } }, 30, 0.1] call BCT_waitUntil;
["away", "attack"] call _log;
sleep 8;
["before the return", "attack"] call _log;
_g setGroupOwner 2;
[{ (units _g) findIf { !local _x } < 0 }, 40, 0.05] call BCT_waitUntil;
{ { _x enableAI "TARGET"; _x enableAI "AUTOTARGET"; } forEach _x; } forEach _found;
for "_i" from 0 to 10 do { [format ["back +%1", _i * 4], "attack"] call _log; sleep 4; };

bcombat_allowed_sides = [];
bcombat_fnc_initiative_shift_free = _shift;
[_all] call BCT_cleanup;
call BCT_endEvidence;
