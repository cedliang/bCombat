// A 15 m walk under "incoming fire": an 8 m launch hop, then a short leg that the cover task wants crouched
// (setUnitPosWeak "Middle"). Which way of steering keeps him down? "contact": an enemy turns hostile as he starts.
// "contactlate": he turns hostile as the hop hands over to the crouched leg instead.
// "contacthit": no hop, and the whole walk is ordered crouched, which the engine does hold.
//   stock     not steered
//   direct    "LEADER DIRECT", as lib/steer.sqf writes it
//   planned   "LEADER PLANNED" each frame
//   formation "FORMATION PLANNED" each frame
//   far       "LEADER DIRECT" to a point at least 15 m on in the same direction, until 3 m from the cover
//   strong    "LEADER DIRECT" with setUnitPos "Middle" for the leg, "AUTO" after it
MX_arms = ["stock", "direct", "planned", "formation", "far", "strong"];
MX_begin = bcombat_fnc_steer_begin;
bcombat_fnc_steer_begin = {
	params ["_u"];
	private _s = _u getVariable ["MX_late", objNull];
	if (!isNull _s) then {
		_u setVariable ["MX_late", nil];
		[{ params ["_u", "_s"]; _s setCaptive false; (group _u) reveal [_s, 4]; [_u, _s, time + 10] call MX_stream }, [_u, _s]] call CBA_fnc_execNextFrame;
	};
	private _arm = _u getVariable ["MX_arm", "direct"];
	if (_arm == "stock") exitWith {};
	_this call MX_begin;
	if (_arm == "strong" && { [_u] call bcombat_fnc_steer_active } && { (_u getVariable ["bcombat_stance", ""]) == "Middle" }) then { _u setUnitPos "Middle"; _u setVariable ["MX_strong", true] };
};
MX_travel = bcombat_fnc_cover_travel;
if ("hit" in _case) then { bcombat_fnc_cover_travel = { private _args = +_this; _args set [2, "Middle"]; _args call MX_travel } };
MX_end = bcombat_fnc_steer_end;
bcombat_fnc_steer_end = {
	params ["_u"];
	if (_u getVariable ["MX_strong", false]) then { _u setUnitPos "AUTO"; _u setUnitPosWeak "Middle"; _u setVariable ["MX_strong", nil] };
	_this call MX_end
};
MX_tick = bcombat_fnc_steer_tick;
private _source = toString MX_tick;
private _call = '_unit setDestination [_steer get "aim", "LEADER DIRECT", false];';
if !(_call in _source) exitWith { diag_log text "[PROBE] steer_tick changed, update probe_crouch"; false };
private _cut = _source find _call;
bcombat_fnc_steer_tick = compile ((_source select [0, _cut]) + "[_unit, _steer] call MX_write;" + (_source select [_cut + count _call]));
MX_write = {
	params ["_unit", "_steer"];
	private _aim = _steer get "aim";
	private _arm = _unit getVariable ["MX_arm", "direct"];
	if (_arm == "far" && { _unit distance2D (_steer get "pos") > 3 }) then {
		private _way = _aim vectorDiff getPosATL _unit;
		_way set [2, 0];
		_aim = (getPosATL _unit) vectorAdd ((vectorNormalized _way) vectorMultiply (15 max vectorMagnitude _way));
	};
	_unit setDestination [_aim, switch (_arm) do { case "planned": { "LEADER PLANNED" }; case "formation": { "FORMATION PLANNED" }; default { "LEADER DIRECT" } }, false];
};
// The arms differ only while he is steered, so steer him from the start.
bcombat_steer_first_wait = 0;
bcombat_steer_wait = 0;
bcombat_allowed_sides = [west];
bcombat_allow_smoke_grenades = false;
bcombat_owner_log_size = 40;
private _all = [];
private _recs = [];
for "_i" from 0 to 17 do {
	private _start = [900 + (_i mod 6) * 1000, 900 + floor (_i / 6) * 2000, 0];
	private _goal = _start vectorAdd [15, 0, 0];
	_all pushBack createVehicle ["Land_Stone_8m_F", _goal vectorAdd [0, 1.5, 0], [], 0, "CAN_COLLIDE"];
	private _u = [west, _start] call BCT_spawnUnit;
	_u setPosATL _start;
	_u setDir 90;
	_u allowDamage false;
	(group _u) setBehaviour "COMBAT";
	(group _u) setCombatMode "BLUE";
	private _s = objNull;
	if ("contact" in _case) then {
		_s = [east, _start vectorAdd [0, 30, 0]] call BCT_spawnUnit;
		_s setPosATL (_start vectorAdd [0, 30, 0]);
		_s allowDamage false;
		_s setCaptive true;
		{ _s disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON"];
		_all pushBack _s;
	};
	_u setVariable ["MX_arm", MX_arms select ((_i + _rotation) mod 6)];
	_all pushBack _u;
	_recs pushBack createHashMapFromArray [["u", _u], ["s", _s], ["goal", _goal], ["leg", 0], ["stood", 0], ["still", 0], ["last", time], ["steered", 0]];
};
sleep 3;
isNil {
	{
		private _u = _x get "u";
		private _s = _x get "s";
		if ("late" in _case) then { _u setVariable ["MX_late", _s] };
		if (!isNull _s && { !("late" in _case) }) then { _s setCaptive false; (group _u) reveal [_s, 4]; [_u, _s, time + _window] call MX_stream };
		private _meta = if (isNull _s) then { createHashMap } else { createHashMapFromArray [["threatASL", (getPosASL _s) vectorAdd [0, 0, 1.4]]] };
		_u setVariable ["bcombat_move_to_cover_checktime", time + 60];
		[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_x get "goal", objNull, 2, _meta], _s, ["incoming fire", "hit"] select ("hit" in _case)]] call bcombat_fnc_task_set;
		_x set ["last", time];
		[{
			params ["_rec", "_handle"];
			private _u = _rec get "u";
			if (isNull _u) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
			private _dt = time - (_rec get "last");
			_rec set ["last", time];
			if ([_u] call bcombat_fnc_steer_active) then { _rec set ["steered", (_rec get "steered") + _dt] };
			if !([_u] call bcombat_fnc_cover_moving) exitWith {};
			if ([_u] call bcombat_fnc_hop_active || { ([_u, "moveStance", ""] call bcombat_fnc_cover_field) != "Middle" }) exitWith {};
			_rec set ["leg", (_rec get "leg") + _dt];
			if (stance _u == "STAND") then { _rec set ["stood", (_rec get "stood") + _dt] };
			if (vectorMagnitude velocity _u < 0.5) then { _rec set ["still", (_rec get "still") + _dt] };
		}, 0, _x] call CBA_fnc_addPerFrameHandler;
	} forEach _recs;
};
sleep _window;
{
	private _u = _x get "u";
	private _r = { (round (_this * 100)) / 100 };
	private _log = _u getVariable ["bcombat_owner_log", []];
	private _end = _log select { (_x select 1) == "cover" && { (_x select 2) in ["holding", "arrived", "abandoned"] } } param [0, []];
	private _hop = _log findIf { (_x select 4) == "direct hop" } >= 0;
	[["arm", _u getVariable "MX_arm"], ["hop", _hop], ["outcome", if (_end isEqualTo []) then { "none" } else { _end select 2 }], ["reason", _end param [5, ""]],
		["leg", (_x get "leg") call _r], ["stood", (_x get "stood") call _r], ["still", (_x get "still") call _r], ["steered", (_x get "steered") call _r],
		["left", (_u distance2D (_x get "goal")) call _r]] call MX_row;
} forEach _recs;
[_all] call BCT_cleanup;
bcombat_fnc_steer_begin = MX_begin;
bcombat_fnc_steer_end = MX_end;
bcombat_fnc_steer_tick = MX_tick;
bcombat_fnc_cover_travel = MX_travel;
true
