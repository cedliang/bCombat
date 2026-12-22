// How to write a destination so that the engine acts on it at any frame rate. No enemy: soldiers steered from the
// frame of the order, 25 m over open ground with one bend, so the engine's own route is alive and pulls the other way.
//   stock     not steered
//   each      setDestination "LEADER DIRECT" on every frame
//   force     the same with forceReplan
//   gap33/66  at most every 33 or 66 ms
//   idle      every frame, but not while the engine reports PLANNING
//   twice     every frame from two handlers, one before and one after the other
//   fixed     every frame, to a point that only moves on when he is within 2 m of it
//   moveTo    moveTo to the aim twice a second instead of any setDestination
MX_arms = ["stock", "each", "force", "gap33", "gap66", "idle", "twice", "fixed", "moveTo"];
MX_begin = bcombat_fnc_steer_begin;
bcombat_fnc_steer_begin = { if (((_this select 0) getVariable ["MX_arm", "each"]) != "stock") then { _this call MX_begin } };
MX_tick = bcombat_fnc_steer_tick;
private _source = toString MX_tick;
private _call = '_unit setDestination [_steer get "aim", "LEADER DIRECT", false];';
private _cut = _source find _call;
if (_cut < 0) exitWith { diag_log text "[PROBE] steer_tick changed, update probe_write"; false };
bcombat_fnc_steer_tick = compile ((_source select [0, _cut]) + "[_unit, _steer] call MX_write;" + (_source select [_cut + count _call]));
bcombat_steer_first_wait = 0;
bcombat_steer_wait = 0;
MX_write = {
	params ["_unit", "_steer"];
	private _aim = _steer get "aim";
	switch (_unit getVariable ["MX_arm", "each"]) do {
		case "each"; case "twice": { _unit setDestination [_aim, "LEADER DIRECT", false]; _unit setVariable ["MX_aim", _aim] };
		case "force": { _unit setDestination [_aim, "LEADER DIRECT", true] };
		case "gap33": { if (diag_tickTime >= (_steer getOrDefault ["MX_at", 0])) then { _steer set ["MX_at", diag_tickTime + 0.033]; _unit setDestination [_aim, "LEADER DIRECT", false] } };
		case "gap66": { if (diag_tickTime >= (_steer getOrDefault ["MX_at", 0])) then { _steer set ["MX_at", diag_tickTime + 0.066]; _unit setDestination [_aim, "LEADER DIRECT", false] } };
		case "idle": { if (getUnitState _unit != "PLANNING") then { _unit setDestination [_aim, "LEADER DIRECT", false] } };
		case "fixed": {
			private _kept = _steer getOrDefault ["MX_kept", []];
			if (_kept isEqualTo [] || { _unit distance2D _kept < 2 }) then { _kept = _aim; _steer set ["MX_kept", _kept] };
			_unit setDestination [_kept, "LEADER DIRECT", false];
		};
		case "moveTo": { if (time >= (_steer getOrDefault ["MX_at", 0])) then { _steer set ["MX_at", time + 0.5]; _unit moveTo _aim } };
	};
};
MX_eh = addMissionEventHandler ["EachFrame", {
	{ if ((_x getVariable ["MX_arm", ""]) == "twice" && { [_x] call bcombat_fnc_steer_active } && { !isNil { _x getVariable "MX_aim" } }) then { _x setDestination [_x getVariable "MX_aim", "LEADER DIRECT", false] } } forEach bcombat_steer_units;
}];
bcombat_allowed_sides = [west];
private _all = [];
private _recs = [];
for "_i" from 0 to 44 do {
	private _start = [700 + (_i mod 9) * 800, 700 + floor (_i / 9) * 900, 0];
	private _u = [west, _start] call BCT_spawnUnit;
	_u setPosATL _start;
	_u setDir (90 * (_i mod 4));
	_u setVariable ["MX_arm", MX_arms select ((_i + _rotation) mod 9)];
	(group _u) setBehaviour "AWARE";
	_all pushBack _u;
	private _w = createVehicle ["Land_CncWall4_F", _start vectorAdd [12, 0, 0], [], 0, "CAN_COLLIDE"];
	_w setDir 90;
	_w setPosATL (_start vectorAdd [12, 0, 0]);
	_all pushBack _w;
	_recs pushBack createHashMapFromArray [["u", _u], ["start", getPosASL _u], ["first", -1], ["still", 0], ["took", -1], ["states", createHashMap]];
};
{ if (_x isKindOf "CAManBase") then { [_x] call BCT_waitUnitInit } } forEach _all;
sleep 3;
isNil {
	{
		private _u = _x get "u";
		private _goal = (ASLToATL (_x get "start")) vectorAdd [25, 0, 0];
		_x set ["goal", _goal];
		[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 2, createHashMap], objNull, "hit"]] call bcombat_fnc_task_set;
		_x set ["t0", time];
		_x set ["last", time];
		[{
			params ["_rec", "_handle"];
			private _u = _rec get "u";
			if (isNull _u || { (_rec get "took") >= 0 }) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
			private _t = time - (_rec get "t0");
			private _dt = time - (_rec get "last");
			_rec set ["last", time];
			if (time >= (_rec getOrDefault ["next", 0]) && { (_u getVariable "MX_arm") in ["each", "stock"] }) then {
				_rec set ["next", time + 0.5];
				private _s = _u getVariable ["bcombat_steer", createHashMap];
				private _p = (getPosASL _u) vectorDiff (_rec get "start");
				private _aim = _s getOrDefault ["aim", []];
				(_rec getOrDefault ["trace", [], true]) pushBack format ["%1:%2,%3 dir%4 v%5 %6 on=%7 leg%8/%9 aim=%10 %11", _t toFixed 1, (_p select 0) toFixed 1, (_p select 1) toFixed 1, round getDir _u,
					(vectorMagnitude velocity _u) toFixed 1, getUnitState _u, _s getOrDefault ["on", "-"], _s getOrDefault ["leg", -1], count (_s getOrDefault ["route", []]),
					if (_aim isEqualTo []) then { "-" } else { ((AGLToASL _aim) vectorDiff (_rec get "start")) apply { _x toFixed 1 } }, animationState _u];
			};
			if (_u distance2D (_rec get "goal") < 2.5) exitWith { _rec set ["took", _t] };
			if ((_rec get "first") < 0) exitWith { if (_u distance2D (_rec get "start") >= 0.4) then { _rec set ["first", _t] } };
			if (vectorMagnitude velocity _u < 0.5) then { _rec set ["still", (_rec get "still") + _dt] };
		}, 0, _x] call CBA_fnc_addPerFrameHandler;
	} forEach _recs;
};
sleep _window;
{
	private _u = _x get "u";
	private _r = { (round (_this * 100)) / 100 };
	if (_forEachIndex < 18 && { !isNil { _x get "trace" } }) then { { diag_log text format ["[TR] %1 %2 %3", _u getVariable "MX_arm", _forEachIndex, _x] } forEach (_x get "trace") };
	[["arm", _u getVariable "MX_arm"], ["first", (_x get "first") call _r], ["still", (_x get "still") call _r], ["took", (_x get "took") call _r], ["fps", round diag_fps]] call MX_row;
} forEach _recs;
removeMissionEventHandler ["EachFrame", MX_eh];
[_all] call BCT_cleanup;
bcombat_fnc_steer_begin = MX_begin;
bcombat_fnc_steer_tick = MX_tick;
true
