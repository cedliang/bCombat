// Does steering ever keep a soldier from setting off? No enemy, AWARE, alone, facing any way. "fresh": ordered 1 s
// after he is spawned and initialized, else after 6 s. "few": two soldiers instead of forty, on a fast server. A soldier who has not moved after 8 s is reported with a trace.
MX_begin = bcombat_fnc_steer_begin;
bcombat_fnc_steer_begin = { if ((_this select 0) getVariable ["MX_steer", true]) then { _this call MX_begin } };
// "gap20", "gap33": steering writes the destination at most every 20 or 33 ms instead of every frame.
MX_tick = bcombat_fnc_steer_tick;
MX_gap = 0;
{ if (("gap" + str _x) in _case) then { MX_gap = _x / 1000 } } forEach [10, 20, 33];
if (MX_gap > 0) then {
	private _source = toString MX_tick;
	private _call = '_unit setDestination [_steer get "aim", "LEADER DIRECT", false];';
	private _cut = _source find _call;
	[_cut >= 0, "steer_tick changed, update probe_start"] call BCT_assertTrue;
	bcombat_fnc_steer_tick = compile ((_source select [0, _cut]) + 'if (diag_tickTime >= (_steer getOrDefault ["MX_at", 0])) then { _steer set ["MX_at", diag_tickTime + MX_gap]; ' + _call + ' };' + (_source select [_cut + count _call]));
};
// "now" steers from the start instead of once the engine has held him; "w3" .. "w10" wait that many tenths of a second.
// "step" lets the engine take the first step and steers from there.
if ("step" in _case) then { bcombat_steer_wait = 0 };
if ("now" in _case) then { bcombat_steer_first_wait = 0; bcombat_steer_wait = 0 };
{ if (("w" + str _x) in _case) then { bcombat_steer_wait = _x / 10 } } forEach [3, 4, 6, 8, 10];
bcombat_allowed_sides = [west];
private _all = [];
private _recs = [];
for "_i" from 0 to ([39, 1] select ("few" in _case)) do {
	private _start = [700 + (_i mod 8) * 800, 700 + floor (_i / 8) * 800, 0];
	private _u = [west, _start] call BCT_spawnUnit;
	_u setPosATL _start;
	if ("turned" in _case) then { _u setDir (45 * (_i mod 8)) };
	_u setVariable ["MX_steer", (_i + floor (_i / 8) + _rotation) mod 2 == 0];
	(group _u) setBehaviour "AWARE";
	_all pushBack _u;
	_recs pushBack createHashMapFromArray [["u", _u], ["start", getPosASL _u], ["first", -1], ["trace", []], ["next", 0]];
};
{ [_x] call BCT_waitUnitInit } forEach _all;
sleep ([6, 1] select ("fresh" in _case));
isNil {
	{
		private _u = _x get "u";
		[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[(ASLToATL (_x get "start")) vectorAdd [25, 0, 0], objNull, 2, createHashMap], objNull, "hit"]] call bcombat_fnc_task_set;
		_x set ["t0", time];
		[{
			params ["_rec", "_handle"];
			private _u = _rec get "u";
			if (isNull _u || { (_rec get "first") >= 0 }) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
			private _t = time - (_rec get "t0");
			if (_u distance2D (_rec get "start") >= 0.4) exitWith { _rec set ["first", _t] };
			if (time < (_rec get "next")) exitWith {};
			_rec set ["next", time + 0.5];
			(_rec get "trace") pushBack format ["%1 %2 dir%3 %4 %5 %6 v%7 %8", _t toFixed 1, animationState _u, round getDir _u, currentCommand _u, (expectedDestination _u) select 1,
				[_u] call bcombat_fnc_steer_active, (vectorMagnitude velocity _u) toFixed 1, getUnitState _u];
		}, 0, _x] call CBA_fnc_addPerFrameHandler;
	} forEach _recs;
};
sleep _window;
{
	private _u = _x get "u";
	private _first = _x get "first";
	if (_first < 0 || { _first > 4 }) then {
		diag_log text format ["[SLOW] steer=%1 first=%2", _u getVariable "MX_steer", _first];
		{ diag_log text ("[SLOW]   " + _x) } forEach ((_x get "trace") select [0, 20]);
	};
	[["arm", ["stock", "steer"] select (_u getVariable "MX_steer")], ["first", (round (_first * 100)) / 100], ["fps", round diag_fps]] call MX_row;
} forEach _recs;
[_all] call BCT_cleanup;
bcombat_fnc_steer_begin = MX_begin;
bcombat_fnc_steer_tick = MX_tick;
true
