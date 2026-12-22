// Traces one direct-node follower per lane: the route, each change of the engine's expected destination, positions.
call compile preprocessFileLineNumbers "arms.sqf";
private _all = [];
private _lanes = [];
for "_i" from 0 to 3 do {
	private _start = [1000 + _i * 1900, 1000, 0];
	private _goal = _start vectorAdd [14, 0, 0];
	{
		_x params ["_off", "_dir"];
		private _wall = createVehicle ["Land_CncWall4_F", _start vectorAdd _off, [], 0, "CAN_COLLIDE"];
		_wall setDir _dir;
		_wall setPosATL (_start vectorAdd _off);
		_all pushBack _wall;
	} forEach [[[6, 0, 0], 90], [[14, 1.45, 0], 0]];
	private _u = [west, _start, "B_Soldier_F"] call BCT_spawnUnit;
	private _s = [east, _start vectorAdd [0, 18, 0], "O_Soldier_F"] call BCT_spawnUnit;
	_s setPosATL (_start vectorAdd [0, 18, 0]);
	_s setCaptive true;
	{ _x allowDamage false; _x allowFleeing 0; _all pushBack _x } forEach [_u, _s];
	{ _s disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON"];
	_lanes pushBack [_u, _s, _goal, _start];
};
sleep 2;
{
	_x params ["_u", "_s", "_goal", "_start"];
	_s setCaptive false;
	(group _u) reveal [_s, 4];
	[_u, _s, time + 10] call MX_stream;
	private _rec = [_u, _goal] call MX_observe;
	_u setVariable ["MX_log", []];
	_u setVariable ["MX_start", _start];
	[_u] call MX_base;
	private _once = _forEachIndex >= 2;
	_u setVariable ["MX_once", _once];
	[_u, _goal, {
		params ["_u", "_goal", "_path"];
		(_u getVariable "MX_log") pushBack ["route", (_path apply { (_x vectorDiff (_u getVariable "MX_start")) apply { _x toFixed 1 } })];
		if (_u getVariable "MX_once") then {
			_u doMove _goal;
			[{ params ["_u", "_p"]; _u setDestination [_p, "LEADER DIRECT", false]; }, [_u, ASLToAGL (_path select 2)], 0.1] call CBA_fnc_waitAndExecute;
		} else { _this call MX_nodes };
	}] call MX_route;
	[{
		params ["_a", "_h"];
		_a params ["_u", "_start", "_last", "_n"];
		if (isNull _u) exitWith { [_h] call CBA_fnc_removePerFrameHandler };
		_a set [3, _n + 1];
		private _e = expectedDestination _u;
		private _k = [((_e select 0) vectorDiff _start) apply { _x toFixed 1 }, _e select 1, currentCommand _u];
		if (_k isNotEqualTo _last || { _n mod 15 == 0 }) then {
			(_u getVariable "MX_log") pushBack [time toFixed 2, ((getPosATL _u) vectorDiff _start) apply { _x toFixed 1 }, (vectorMagnitude velocity _u) toFixed 1, _k];
			_a set [2, _k];
		};
	}, 0, [_u, _start, [], 0]] call CBA_fnc_addPerFrameHandler;
} forEach _lanes;
sleep 10;
{ { diag_log text format ["[TRACE] %1", _x] } forEach ((_x select 0) getVariable "MX_log"); diag_log text "[TRACE] ----" } forEach _lanes;
[["arm", "trace"]] call MX_row;
[_all] call BCT_cleanup;
true
