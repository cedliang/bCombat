// Who reaches the danger FSM's fallback, and what does it do to him? Squads of four walk up to an armed enemy in plain
// sight 150 m ahead who does nothing. One lane for each kind of soldier bCombat does not run, all in scope and within
// the detail distance. Run it on a build before the removal and on one after it.
//
// Columns of a row: [soldiers seen held at forced speed 0, those of them held while they met the lane's description,
// held s in all, soldiers who ran the signal's handler, freeze gestures begun, rounds, frames in which a danger event
// reached the FSM, those it left to bCombat, causes it saw, mean metres walked, most soldiers who met the lane's
// description at once, their sides at the end].
private _saved = [bcombat_degradation_distance, civilian getFriend east, east getFriend civilian];
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
civilian setFriend [east, 0];
east setFriend [civilian, 0];

// danger.fsm asks is_ai_unit in the state every danger event enters, and SQF called from an FSM sees the FSM's variables.
BCT_dfAsk = bcombat_fnc_is_ai_unit;
bcombat_fnc_is_ai_unit = {
	private _answer = _this call BCT_dfAsk;
	if (!isNil "_dangerCause" && { !isNil "_dangerUntil" }) then {
		private _u = _this select 0;
		if ((_u getVariable ["BCT_dfFrame", -1]) != diag_frameNo) then {
			_u setVariable ["BCT_dfFrame", diag_frameNo];
			_u setVariable ["BCT_dfRuns", (_u getVariable ["BCT_dfRuns", 0]) + 1];
			if (_answer) then { _u setVariable ["BCT_dfOurs", (_u getVariable ["BCT_dfOurs", 0]) + 1]; };
			private _causes = _u getVariable ["BCT_dfCauses", []];
			_causes pushBackUnique _dangerCause;
			if (!isNil "_queue") then { { _causes pushBackUnique (_x select 0) } forEach _queue; };
			_u setVariable ["BCT_dfCauses", _causes];
		};
	};
	_answer
};

private _spawned = [];
private _count = {
	params ["_u"];
	_u allowDamage false;
	_u addEventHandler ["FiredMan", { params ["_who"]; _who setVariable ["BCT_shots", (_who getVariable ["BCT_shots", 0]) + 1]; }];
	_u addEventHandler ["GestureChanged", { params ["_who", "_gesture"]; if ("freeze" in toLower _gesture) then { _who setVariable ["BCT_freeze", (_who getVariable ["BCT_freeze", 0]) + 1]; }; }];
	_spawned pushBack _u;
};
private _squad = {
	params ["_kind", "_x0", "_y0"];
	private _g = createGroup [[west, civilian] select (_kind == "civilian side"), true];
	private _men = [];
	for "_i" from 0 to 3 do {
		private _u = _g createUnit ["B_Soldier_F", [_x0 - 5 * _i, _y0, 0], [], 0, "NONE"];
		_u setPosATL [_x0 - 5 * _i, _y0 + 3 * (_i mod 2), 0];
		_u setDir 90;
		_u allowFleeing 0;
		[_u] call _count;
		_men pushBack _u;
	};
	// A soldier created into another side's group keeps his class's side until he joins it.
	if (_kind == "civilian side") then { _men joinSilent _g; };
	_g setBehaviour "AWARE";
	_g setCombatMode "YELLOW";
	private _enemy = [east, [_x0 + 150, _y0, 0]] call BCT_spawnUnit;
	_enemy allowDamage false;
	_enemy setDir 270;
	{ _enemy disableAI _x } forEach ["TARGET", "AUTOTARGET", "FIREWEAPON", "MOVE", "PATH"];
	_enemy setUnitPos "UP";
	(group _enemy) setCombatMode "BLUE";
	_spawned pushBack _enemy;
	if (_kind in ["riding", "driving", "riding, may fire"]) then {
		private _car = createVehicle ["B_MRAP_01_F", [_x0, _y0 + 10, 0], [], 0, "NONE"];
		if (_kind == "riding") then { _car = createVehicle ["B_Truck_01_transport_F", [_x0, _y0 - 15, 0], [], 0, "NONE"]; };
		if (_kind == "riding, may fire") then { deleteVehicle _car; _car = createVehicle ["C_Offroad_01_F", [_x0, _y0, 0], [], 0, "NONE"]; };
		_car setDir 90;
		_car allowDamage false;
		_spawned pushBack _car;
		(_men select 0) moveInDriver _car;
		{ if (_forEachIndex > 0) then { _x moveInAny _car; }; } forEach _men;
	};
	(_g addWaypoint [[_x0 + 400, _y0, 0], 0]) setWaypointType "MOVE";
	private _test = { false };
	switch (_kind) do {
		case "captive": { { _x setCaptive true } forEach _men; _test = { captive _this } };
		// Arma decides on flight itself, and flees from a tank these men cannot hurt within 6 to 12 s (24 of 24 men).
		// It holds its fire. The riflemen stand where they run to.
		case "fleeing": {
			_test = { fleeing _this };
			private _tank = createVehicle ["O_MBT_02_cannon_F", [_x0 + 150, _y0, 0], [], 0, "NONE"];
			_tank setDir 270;
			_tank allowDamage false;
			createVehicleCrew _tank;
			(group driver _tank) setCombatMode "BLUE";
			{ _x disableAI "PATH" } forEach crew _tank;
			_spawned append crew _tank;
			_spawned pushBack _tank;
			_enemy setPosATL [_x0 - 130, _y0 + 15, 0];
			_enemy setDir 90;
			_g allowFleeing 1;
			{ _x allowFleeing 1; _x setSkill ["courage", 0]; } forEach _men;
			private _behind = [east, [_x0 - 130, _y0, 0]] call BCT_spawnUnit;
			_behind allowDamage false;
			_behind setDir 90;
			{ _behind disableAI _x } forEach ["TARGET", "AUTOTARGET", "FIREWEAPON", "MOVE", "PATH"];
			_behind setUnitPos "UP";
			(group _behind) setCombatMode "BLUE";
			_spawned pushBack _behind;
		};
		case "unconscious": { { _x setUnconscious true } forEach _men; _test = { lifeState _this == "INCAPACITATED" } };
		case "module's mark": { { _x setVariable ["BIS_fnc_moduleRemoteControl_owner", _enemy] } forEach _men; _test = { !isNull (_this getVariable ["BIS_fnc_moduleRemoteControl_owner", objNull]) } };
		case "civilian side": { _test = { side _this == civilian && { !captive _this } } };
		case "uninitialised": { _test = { !(_this getVariable ["bcombat_init_done", false]) } };
		case "riding": { _test = { !isNull objectParent _this } };
		case "riding, may fire": { _test = { !isNull objectParent _this } };
		case "driving": { _test = { !isNull objectParent _this } };
		case "run by bCombat": { _test = { [_this] call BCT_dfAsk } };
	};
	[_kind, _men, _test]
};

private _kinds = ["run by bCombat", "captive", "fleeing", "module's mark", "civilian side", "uninitialised", "riding", "driving", "unconscious", "riding, may fire"];
for "_pass" from 0 to 2 do {
	private _lanes = [];
	{ _lanes pushBack ([_x, 2000 + 900 * (_forEachIndex mod 5), 1500 + 1300 * floor (_forEachIndex / 5) + 2900 * _pass] call _squad); } forEach _kinds;
	private _start = _lanes apply { (_x select 1) apply { getPosATL _x } };
	private _held = _lanes apply { [] };
	private _heldAs = _lanes apply { [] };
	private _heldS = _lanes apply { 0 };
	private _state = _lanes apply { 0 };
	private _end = time + 35;
	private _last = time;
	while { time < _end } do {
		{
			_x params ["_kind", "_men", "_test"];
			if (_kind == "uninitialised") then { { _x setVariable ["bcombat_init_done", false] } forEach _men; };
			private _seen = _held select _forEachIndex;
			private _while = _heldAs select _forEachIndex;
			{ if (getForcedSpeed _x == 0) then { _seen pushBackUnique _x; if (_x call _test) then { _while pushBackUnique _x; }; }; } forEach _men;
			_heldS set [_forEachIndex, (_heldS select _forEachIndex) + (time - _last) * ({ getForcedSpeed _x == 0 } count _men)];
			_state set [_forEachIndex, (_state select _forEachIndex) max ({ _x call _test } count _men)];
		} forEach _lanes;
		_last = time;
		sleep 0.05;
	};
	{
		_x params ["_kind", "_men"];
		private _from = _start select _forEachIndex;
		private _sum = { params ["_key"]; private _n = 0; { _n = _n + (_x getVariable [_key, 0]) } forEach _men; _n };
		private _causes = [];
		{ { _causes pushBackUnique _x } forEach (_x getVariable ["BCT_dfCauses", []]) } forEach _men;
		_causes sort true;
		private _walk = 0;
		{ _walk = _walk + (_x distance2D (_from select _forEachIndex)) / 4 } forEach _men;
		diag_log text format ["[BCOMBAT_TEST] INFO reach pass %1 %2: %3", _pass, _kind, [count (_held select _forEachIndex), count (_heldAs select _forEachIndex), (_heldS select _forEachIndex) toFixed 1,
			{ !isNil { _x getVariable "lastGestFreezeT" } } count _men, ["BCT_freeze"] call _sum, ["BCT_shots"] call _sum, ["BCT_dfRuns"] call _sum, ["BCT_dfOurs"] call _sum,
			_causes, round _walk, _state select _forEachIndex, _men apply { str side _x }]];
	} forEach _lanes;
};

// Does the freeze gesture play at all for a man in a seat, or out cold? Asked of the engine directly.
private _car = createVehicle ["B_Truck_01_transport_F", [6500, 1500, 0], [], 0, "NONE"];
_spawned pushBack _car;
private _buggy = createVehicle ["C_Offroad_01_F", [6540, 1500, 0], [], 0, "NONE"];
_spawned pushBack _buggy;
{ private _filler = [west, [6540, 1540, 0]] call BCT_spawnUnit; _filler moveInAny _buggy; _spawned pushBack _filler; } forEach [1, 2];
{
	_x params ["_label", "_put"];
	private _u = [west, [6500, 1520 + 5 * _forEachIndex, 0]] call BCT_spawnUnit;
	[_u] call _count;
	_u call _put;
	sleep 1.5;
	_u playAction "gestureFreeze";
	private _states = [];
	for "_i" from 0 to 20 do { _states pushBackUnique (gestureState _u); sleep 0.1; };
	diag_log text format ["[BCOMBAT_TEST] INFO gesture %1: begun %2, states %3, animation %4, seat %5", _label, _u getVariable ["BCT_freeze", 0], _states, animationState _u, assignedVehicleRole _u];
} forEach [["standing", {}], ["driver", { _this moveInDriver _car }], ["cargo", { _this moveInCargo _car }], ["seat he can fire from", { _this moveInAny _buggy }], ["unconscious", { _this setUnconscious true }]];

bcombat_fnc_is_ai_unit = BCT_dfAsk;
_saved params ["_distance", "_civEast", "_eastCiv"];
bcombat_degradation_distance = _distance;
bcombat_player_positions_until = -1;
civilian setFriend [east, _civEast];
east setFriend [civilian, _eastCiv];
[true, "logged"] call BCT_assertTrue;
[_spawned select { !isNull _x }] call BCT_cleanup;
