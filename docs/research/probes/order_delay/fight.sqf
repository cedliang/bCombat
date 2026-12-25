// How often an order to move waits, in a fight: three squads against three on the broken ground of bench_teamfight, damage on.
// From the first west shot, every 1.5 s one living west soldier at random, none of whom had an order in the last 22 s, gets a personal
// order 30 m to his left or right: doMove and commandMove by turns. The east side is plain Arma in every arm.
//
// FO_params: [seconds, what if, defend, waypoint type], "what if" as in orders.sqf. "none": the mod runs on both sides, nobody is given an order, and
// the mod's own log says which orders it thought it saw ("order given in a fight"). With defend the west holds the north without waypoints and the east
// attacks it, instead of the other way round. A line per order: who gave it, state at the order, seconds since his last own
// shot (-1: none yet), seconds until the plan matched, 1 m, 3 m and 2 m/s, shots before the first metre, whether he lived 20 s, his how manieth order.
FO_params params [["_length", 140], ["_whatIf", ""], ["_defend", false], ["_waypoint", "MOVE"]];
call compile preprocessFileLineNumbers "bench\teamfight_layouts.sqf";
OD_isB = isClass (configFile >> "CfgPatches" >> "bcombat");
if (OD_isB && { _whatIf != "none" }) then { bcombat_allowed_sides = [west]; bcombat_danger_max_distance = -1; };
if (OD_isB && { _whatIf == "none" }) then { bcombat_debug_enable = true; bcombat_debug_levels = [6]; };
private _origin = [3000, 3000, 0];
[_origin] call BTF_buildBrokenGround;
private _west = [];
{
	_x params ["_side", "_off", "_dir", "_mode", "_form", "_beh", "_goal"];
	if (_defend) then { _side = [west, east] select (_side == west); };
	([_side, _origin vectorAdd _off, _dir, _mode, _form, 8, _beh] call BTF_spawnSquad) params ["_grp", "_units"];
	if (_side == west) then { _west append _units; };
	if (_goal isNotEqualTo []) then { (_grp addWaypoint [_origin vectorAdd _goal, 0]) setWaypointType _waypoint; };
} forEach [
	[west, [-68, 12, 0], 0, "YELLOW", "WEDGE", "AWARE", [-68, 178, 0]],
	[west, [56, 12, 0], 0, "RED", "WEDGE", "AWARE", [56, 178, 0]],
	[west, [0, 8, 0], 0, "YELLOW", "LINE", "AWARE", [0, 86, 0]],
	[east, [-6, 158, 0], 180, "YELLOW", "LINE", "COMBAT", []],
	[east, [0, 226, 0], 180, "YELLOW", "LINE", "COMBAT", [-64, 198, 0]],
	[east, [78, 248, 0], 180, "RED", "WEDGE", "AWARE", [-28, 168, 0]]
];
OD_first = -1;
{
	_x setVariable ["OD_shots", []];
	_x addEventHandler ["Fired", { (_this select 0) getVariable "OD_shots" pushBack time; if (OD_first < 0) then { OD_first = time; }; }];
} forEach _west;
private _wait = time + 90;
waitUntil { sleep 0.2; OD_first >= 0 || { time > _wait } };
if (OD_first < 0) exitWith { diag_log text "[OF NONE] no contact"; false };
OD_orders = [];
OD_eh = addMissionEventHandler ["EachFrame", {
	{
		_x params ["_u", "_order", "_t", "_goal", "_start", "_state", "_since", "_times"];
		private _dt = time - _t;
		if (_dt > 20 || { !alive _u }) then { continue };
		private _gone = _u distance2D _start;
		{ if (_x && { (_times select _forEachIndex) < 0 }) then { _times set [_forEachIndex, _dt]; }; } forEach [
			((expectedDestination _u) select 0) distance2D _goal < 3 && { (expectedDestination _u) select 1 != "DoNotPlan" },
			_gone >= 1, _gone >= 3, vectorMagnitude velocity _u >= 2
		];
	} forEach OD_orders;
}];
private _end = time + _length;
private _turn = 0;
while { time < _end && { _whatIf != "none" } } do {
	sleep 1.5;
	private _free = _west select { alive _x && { lifeState _x != "INCAPACITATED" } && { vectorMagnitude velocity _x < 0.5 } && { time - (_x getVariable ["OD_last", -100]) > 22 } };
	if (_free isEqualTo [] || { time > _end - 21 }) then { continue };
	isNil {
		private _u = selectRandom _free;
		_u setVariable ["OD_last", time];
		private _goal = _u getPos [30, (getDir _u) + selectRandom [90, -90]];
		_goal set [2, 0];
		private _task = ""; private _paused = false; private _look = false; private _held = false;
		if (OD_isB) then {
			_task = [_u] call bcombat_fnc_task_get_name; _paused = _u getVariable ["bcombat_fire_stopped", false];
			_look = "holdOrder" in (_u getVariable ["bcombat_fire_state", createHashMap]); _held = [_u] call bcombat_fnc_cover_owns_stop;
		};
		private _shots = _u getVariable "OD_shots";
		_u setVariable ["OD_count", (_u getVariable ["OD_count", 0]) + 1];
		_turn = _turn + 1;
		private _order = ["doMove", "commandMove"] select (_turn mod 2);
		OD_orders pushBack [_u, _order, time, _goal, getPosATL _u, [_task, _paused, _look, _held, getForcedSpeed _u, currentCommand _u, stance _u, _u == leader _u],
			if (_shots isEqualTo []) then { -1 } else { time - (_shots select -1) }, [-1, -1, -1, -1], _u getVariable "OD_count"];
		if (_order == "doMove") then { _u doMove _goal } else { _u commandMove _goal };
		if (_whatIf == "pause" && { _paused }) then {
			[_u] call bcombat_fnc_stop_clear;
			private _fire = _u getVariable ["bcombat_fire_state", createHashMap];
			_fire set ["paused", false]; _fire set ["coverTiming", true];
		};
	};
};
waitUntil { sleep 1; time >= _end };
removeMissionEventHandler ["EachFrame", OD_eh];
{
	_x params ["_u", "_order", "_t", "", "", "_state", "_since", "_times", "_count"];
	private _one = _times select 1;
	diag_log text format ["[OF] %1", [_order, _state, _since toFixed 2, _times apply { _x toFixed 2 },
		{ _x > _t && { _x <= _t + ([_one, 20] select (_one < 0)) } } count (_u getVariable "OD_shots"), alive _u, _count]];
} forEach OD_orders;
diag_log text format ["[OF END] west alive %1 of %2, east alive %3", { alive _x } count _west, count _west, east countSide allUnits];
true
