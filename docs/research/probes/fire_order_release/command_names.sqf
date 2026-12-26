// One question of fact: which names does currentCommand return for a soldier under a fire or attack order?
// Every line is what the engine answered: the distinct values seen on the soldier in the seconds after each order,
// each with the number of samples that showed it. Run on plain Arma (arm `native`).
private _say = { diag_log text format (["[FO] NAME " + (_this select 0)] + (_this select [1, 99])); };
private _g = createGroup [west, true];
private _a = _g createUnit ["B_Soldier_F", [2000, 2000, 0], [], 0, "CAN_COLLIDE"];
private _b = _g createUnit ["B_Soldier_F", [2004, 1998, 0], [], 0, "CAN_COLLIDE"];
private _c = _g createUnit ["B_Soldier_F", [1996, 1998, 0], [], 0, "CAN_COLLIDE"];
_g selectLeader _a;
_g setBehaviour "AWARE";
_g setCombatMode "YELLOW";
private _eg = createGroup [east, true];
private _e = _eg createUnit ["O_Soldier_F", [2000, 2070, 0], [], 0, "CAN_COLLIDE"];
_eg setCombatMode "BLUE";
_e disableAI "MOVE";
_e disableAI "TARGET";
_e disableAI "AUTOTARGET";
_e allowDamage false;
_e setUnitPos "UP";
{ _x setDir 0; } forEach [_a, _b, _c];
_e setDir 180;
sleep 3;

private _watch = {
	params ["_what", "_seconds", "_code", ["_men", [_b]]];
	private _seen = _men apply { createHashMap };
	call _code;
	private _until = time + _seconds;
	while { time < _until } do {
		{
			private _map = _seen select _forEachIndex;
			private _cmd = currentCommand _x;
			_map set [_cmd, (_map getOrDefault [_cmd, 0]) + 1];
		} forEach _men;
		sleep 0.05;
	};
	{
		private _map = _seen select _forEachIndex;
		["%1: man %2 values=%3 knows=%4 attackTarget=%5 assigned=%6", _what, _forEachIndex, (keys _map) apply { [_x, _map get _x] },
			_x knowsAbout _e, !isNull (getAttackTarget _x), !isNull (assignedTarget _x)] call _say;
	} forEach _men;
	// Back to a soldier with no order of his own.
	{ _x doWatch objNull; _x doTarget objNull; _x doFollow _a; } forEach _men;
	sleep 2;
};

["before any order", 2, {}] call _watch;
["doMove", 3, { _b doMove [2010, 2010, 0] }] call _watch;
["doStop", 3, { doStop _b }] call _watch;
["doWatch, enemy unknown", 3, { _b doWatch _e }] call _watch;
["doTarget, enemy unknown", 3, { _b doTarget _e }] call _watch;
["doFire, enemy unknown", 4, { _b doFire _e }] call _watch;
{ _x reveal [_e, 4]; } forEach [_a, _b, _c];
sleep 1;
["doTarget", 4, { _b doTarget _e }] call _watch;
["commandTarget", 4, { _b commandTarget _e }] call _watch;
["doFire", 5, { _b doFire _e }] call _watch;
["commandFire", 5, { _b commandFire _e }] call _watch;
["doSuppressiveFire", 5, { _b doSuppressiveFire _e }] call _watch;
["commandSuppressiveFire", 5, { _b commandSuppressiveFire _e }] call _watch;
["doTarget then doFire", 5, { _b doTarget _e; _b doFire _e }] call _watch;
["doFire in hold fire", 5, { _b setUnitCombatMode "BLUE"; _b doFire _e }] call _watch;
_b setUnitCombatMode "NO CHANGE";

// Arma's own attack: the leader sends his men at a known enemy in open fire with attack enabled.
_g enableAttack true;
_g setCombatMode "RED";
_g setBehaviour "COMBAT";
["engine attack, RED and COMBAT", 30, {}, [_b, _c]] call _watch;
["doFire under RED and COMBAT", 5, { _b doFire _e }] call _watch;
["commandFire under RED and COMBAT", 5, { _b commandFire _e }] call _watch;

{ deleteVehicle _x } forEach [_a, _b, _c, _e];
true
