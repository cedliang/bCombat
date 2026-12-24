// Real rounds from an enemy nobody can see or hear keep bCombat's COMBAT order, whatever his range (lib/combat_order.sqf).
// Arma raises an alarm of its own at each round and lets it lapse 15 s later. So one round falls every 17 s: long
// enough for the alarm to lapse in between, and shorter than the quiet, set to 19.5 s here. Three rounds are 34 s of fire.
//   near     rounds pass 2 m from the leader, shooter at 395 m
//   close    rounds pass 4 m from him, shooter at 160 m with a suppressed rifle
// Each squad is ordered into COMBAT first, as by a shot heard close by.
private _saved = [bcombat_combat_order_quiet, bcombat_combat_order_settle, bcombat_allow_combat_handback, bcombat_features_clock];
bcombat_combat_order_quiet = 19.5;
bcombat_combat_order_settle = 0;
bcombat_allow_combat_handback = true;
bcombat_features_clock = 0.5;

private _hidden = [east, [7825, 3650, 0]] call BCT_spawnUnit;
_hidden allowDamage false;
_hidden disableAI "ALL";
_hidden hideObjectGlobal true;
_hidden addPrimaryWeaponItem "muzzle_snds_H";
[[_hidden] call BCT_waitUnitInit, "hidden shooter initialized"] call BCT_assertTrue;

// A round of his on the line between them, passing _side metres from _u's chest. It starts 100 m short of him and flies
// through the engine. Arma reports a pass only when the shooter stands where the round comes from.
private _round = {
	params ["_u", "_side"];
	private _to = (getPosASL _u) vectorAdd [0, 0, 1.2];
	private _dir = (eyePos _hidden) vectorDiff _to;
	_dir set [2, 0];
	_dir = vectorNormalized _dir;
	_to = _to vectorAdd ([-(_dir select 1), _dir select 0, 0] vectorMultiply _side);
	isNil {
		private _b = createVehicle ["B_65x39_Caseless", [0, 0, 1000], [], 0, "CAN_COLLIDE"];
		_b setPosASL (_to vectorAdd (_dir vectorMultiply 100));
		_b setShotParents [_hidden, _hidden];
		_b setVectorDirAndUp [_dir vectorMultiply -1, [0, 0, 1]];
		_b setVelocity (_dir vectorMultiply -800);
	};
};

private _cases = [];
{
	_x params ["_label", "_pos", "_side"];
	private _g = createGroup [west, true];
	{
		private _u = _g createUnit ["B_Soldier_F", _pos vectorAdd _x, [], 0, "NONE"];
		_u setPosATL (_pos vectorAdd _x);
		_u disableAI "PATH";
		_u allowDamage false;
		_u addEventHandler ["Suppressed", { (_this select 0) setVariable ["BCT_pass", time] }];
	} forEach [[0, 0, 0], [4, -4, 0], [-4, -4, 0]];
	_cases pushBack [_label, _g, leader _g, _side];
} forEach [["near", [7500, 3875, 0], 2], ["close", [7760, 3800, 0], 4]];
{
	_x params ["", "_g"];
	{
		[[_x] call BCT_waitUnitInit, "soldier initialized"] call BCT_assertTrue;
		// In detail range, as with a player near.
		_x setVariable ["bcombat_degradation_cache", [true, 1e9, bcombat_degradation_distance]];
	} forEach units _g;
	_g setBehaviour "AWARE";
	_g setCombatMode "BLUE";
	private _wp = _g addWaypoint [(getPosATL leader _g) vectorAdd [0, 900, 0], 0];
	_wp setWaypointType "MOVE";
} forEach _cases;
private _is = { params ["_g", "_beh"]; ((units _g) findIf { combatBehaviour _x != _beh }) < 0 };
sleep 0.5;
{ [leader (_x select 1), objNull] call bcombat_fnc_danger } forEach _cases;

private _from = time;
private _last = time;
private _fired = 0;
private _left = createHashMap;
private _back = createHashMap;
private _lapsed = createHashMap;
while { time - _from < 80 && { count _back < count _cases } } do {
	if (_fired < 3 && { time - _from >= 17 * _fired }) then {
		{ [_x select 2, _x select 3] call _round } forEach _cases;
		_last = time;
		_fired = _fired + 1;
	};
	{
		_x params ["_label", "_g"];
		if (_fired < 3) then {
			if (!(_label in _left) && { !([_g, "COMBAT"] call _is) }) then { _left set [_label, time - _from] };
			if (time - _last > 5 && { combatBehaviour _g != "COMBAT" }) then { _lapsed set [_label, true] };
		} else {
			if (!(_label in _back) && { [_g, "AWARE"] call _is }) then { _back set [_label, time - _last] };
		};
	} forEach _cases;
	sleep 0.1;
};
{
	_x params ["_label", "_g", "_l"];
	[_label in _lapsed, format ["%1: Arma's own alarm lapsed between two rounds, so it is not what kept the order (knows the shooter %2)", _label, _l knowsAbout _hidden]] call BCT_assertTrue;
	private _sensed = _l getVariable ["BCT_pass", -1];
	[abs (_sensed - _last) < 1, format ["%1: the last round reached him (%2 against %3)", _label, _sensed, _last]] call BCT_assertTrue;
	[!(_label in _left), format ["%1: order kept while rounds came (gone after %2 s)", _label, _left getOrDefault [_label, -1]]] call BCT_assertTrue;
	private _at = _back getOrDefault [_label, -1];
	[_at >= bcombat_combat_order_quiet - 0.5, format ["%1: order back a whole quiet after the last round (%2 s)", _label, _at]] call BCT_assertTrue;
} forEach _cases;
{ [units (_x select 1)] call BCT_cleanup } forEach _cases;
[[_hidden]] call BCT_cleanup;

bcombat_combat_order_quiet = _saved select 0;
bcombat_combat_order_settle = _saved select 1;
bcombat_allow_combat_handback = _saved select 2;
bcombat_features_clock = _saved select 3;
