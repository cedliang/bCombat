// Fire order probe: does a short interruption of the engine's ATTACK take a mission's doFire away?
//
// A doFire outranks hold fire until its target dies (docs/plans/fire_order_release.md), which makes it visible: a soldier
// who has one fires on under BLUE. Sixteen pairs, bCombat off, each 90 m from an enemy who cannot die and does not shoot.
// The leader may not fire. The other soldier gets a doFire, then after 4 s one of:
//   none; pulse: his own combat mode BLUE and back; both: the pulse and a doFollow; stopboth: a doStop before the doFire,
//   then both, as at the end of a cover hold
// and 2 s later his group is told BLUE. Rounds are counted from 2 s after that for 10 s.
private _savedSides = +bcombat_allowed_sides;
bcombat_allowed_sides = [resistance];
private _cleanup = [];
private _lanes = [];
for "_i" from 0 to 15 do {
	private _base = [700 + 420 * _i, 60, 0];
	private _grp = createGroup [west, true];
	for "_k" from 0 to 1 do {
		private _u = _grp createUnit ["B_Soldier_F", _base vectorAdd [_k * 4, 0, 0], [], 0, "NONE"];
		_u allowDamage false;
		_u allowFleeing 0;
		_u setDir 0;
		_u addEventHandler ["Fired", { (_this select 0) setVariable ["BCT_n", ((_this select 0) getVariable ["BCT_n", 0]) + 1]; }];
		_cleanup pushBack _u;
	};
	(leader _grp) disableAI "PATH";
	(leader _grp) disableAI "FIREWEAPON";
	_grp setBehaviour "COMBAT";
	_grp setCombatMode "RED";
	private _e = [east, _base vectorAdd [4, 90, 0]] call BCT_spawnUnit;
	_e allowDamage false;
	_e disableAI "FIREWEAPON";
	_e disableAI "MOVE";
	_e setUnitPos "UP";
	_cleanup append [_e, group _e, _grp];
	_lanes pushBack [_grp, _e, ["none", "pulse", "both", "stopboth"] select (_i mod 4)];
};
{ _x params ["_grp", "_e"]; { [_x, 8] call BCT_waitUnitInit; _x reveal [_e, 4]; } forEach units _grp; } forEach _lanes;
private _scripts = _lanes apply { _x spawn {
	params ["_grp", "_enemy", "_how"];
	private _u = (units _grp) select 1;
	if (_how == "stopboth") then { doStop _u; sleep 1; };
	_u doFire _enemy;
	sleep 4;
	private _was = currentCommand _u;
	private _below = "";
	isNil {
		if (_how != "none") then { _below = [_u] call bcombat_fnc_attack_pulse; };
		if (_how in ["both", "stopboth"]) then { _u doFollow leader _u; };
	};
	private _after = currentCommand _u;
	sleep 2;
	private _then = currentCommand _u;
	_grp setCombatMode "BLUE";
	sleep 2;
	private _blue = currentCommand _u;
	_u setVariable ["BCT_n", 0];
	sleep 10;
	diag_log text format ["[pulsedofire] %1", str [_how, _was, _below, _after, _then, _blue, currentCommand _u, _u getVariable "BCT_n"]];
} };
waitUntil { sleep 0.5; _scripts findIf { !scriptDone _x } < 0 };
[_cleanup] call BCT_cleanup;
bcombat_allowed_sides = _savedSides;
[true, "fire order probe ran"] call BCT_assertTrue;
