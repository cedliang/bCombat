// bCombat's own cover task, steered and not, side by side in one mission. Scenes in the case name:
//   contact  the shooter turns hostile and known in the frame of the order
//   mid      a shooter is known all along, and a second one opens from the flank 1.5 s into the walk
//   attack   a RED squad member already in an engine ATTACK
// with "block" (a wall across the way), "member" (a follower of a standing leader), "hit" (no launch hop).
private _begin = bcombat_fnc_steer_begin;
MX_begin = _begin;
bcombat_fnc_steer_begin = { if ((_this select 0) getVariable ["MX_steer", true]) then { _this call MX_begin } };
MX_end = bcombat_fnc_steer_end;
bcombat_fnc_steer_end = {
	params ["_u", ["_why", ""]];
	if (_why == "order") then {
		_why = format ["order %1 %2 %3m", currentCommand _u, (expectedDestination _u) select 1, round (((expectedDestination _u) select 0) distance2D ((_u getVariable "bcombat_steer") get "pos"))];
		diag_log text format ["[ORDER] %1 t=%2 goal=%3m planned=%4 lead=%5 ready=%6 speed=%7", _why, time - ((_u getVariable "bcombat_steer") get "start"), _u distance2D ((_u getVariable "bcombat_steer") get "pos"),
			(expectedDestination _u) select 0, _u distance2D leader _u, unitReady _u, vectorMagnitude velocity _u];
	};
	if ([_u] call bcombat_fnc_steer_active) then { _u setVariable ["MX_why", (_u getVariable ["MX_why", []]) + [_why]] };
	_this call MX_end
};
private _attack = "attack" in _case;
private _mid = "mid" in _case;
private _trigger = ["incoming fire", "hit"] select ("hit" in _case);
private _length = [14, 22] select ("far" in _case);
// "lead1" .. "lead4": how far a turn is led. 1 aims straight at the point.
{ if (("lead" + str _x) in _case) then { bcombat_steer_lead = _x } } forEach [1, 2, 3, 4];
{ if (("cap" + str _x) in _case) then { bcombat_steer_lead_max = _x } } forEach [45, 60, 80, 110];
bcombat_allowed_sides = [west];
bcombat_allow_smoke_grenades = false;
bcombat_owner_log_size = 40;
private _all = [];
private _lanes = [];
for "_i" from 0 to 11 do {
	private _on = (_i + _rotation) mod 2 == 0;
	private _sign = [-1, 1] select ((floor (_i / 2) + _rotation) mod 2);
	private _start = [900 + (_i mod 4) * 1900, 900 + floor (_i / 4) * 2300, 0];
	private _goal = _start vectorAdd [_sign * _length, 0, 0];
	private _far = [18, 90] select _attack;
	private _wall = createVehicle ["Land_CncWall4_F", _goal vectorAdd [0, 1.45, 0], [], 0, "CAN_COLLIDE"];
	_all pushBack _wall;
	if ("block" in _case) then {
		private _w = createVehicle ["Land_CncWall4_F", _start vectorAdd [_sign * 6, 0, 0], [], 0, "CAN_COLLIDE"];
		_w setDir 90;
		_w setPosATL (_start vectorAdd [_sign * 6, 0, 0]);
		_all pushBack _w;
	};
	private _u = [west, _start, "B_Soldier_F"] call BCT_spawnUnit;
	_u setPosATL _start;
	private _s = [east, _start vectorAdd [0, _far, 0], "O_Soldier_F"] call BCT_spawnUnit;
	_s setPosATL (_start vectorAdd [0, _far, 0]);
	_s setDir 180;
	private _foes = [_s];
	if (_mid) then {
		private _b = [east, _start vectorAdd [-_sign * 14, 14, 0], "O_Soldier_F"] call BCT_spawnUnit;
		_b setCaptive true;
		_foes pushBack _b;
	};
	if (!_mid && { !_attack }) then { _s setCaptive true };
	if ("member" in _case || { _attack }) then {
		private _l = (group _u) createUnit ["B_Soldier_F", _start vectorAdd [0, -8, 0], [], 0, "CAN_COLLIDE"];
		(group _u) selectLeader _l;
		_l allowDamage false;
		_l disableAI "PATH";
		_l setVariable ["MX_steer", false];
		_all pushBack _l;
	};
	{ _x allowDamage false; _x allowFleeing 0; _all pushBack _x } forEach ([_u] + _foes);
	{ private _f = _x; { _f disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON"] } forEach _foes;
	(group _u) setBehaviour "COMBAT";
	if (_attack) then { (group _u) setCombatMode "RED"; (group _u) reveal [_s, 4] };
	if (_mid) then { (group _u) reveal [_s, 4] };
	_u setVariable ["MX_steer", _on];
	if (!_attack) then { _u forceSpeed 0 };
	_lanes pushBack [_u, _foes, _goal, _on];
};
if (_attack) then {
	[{ (_lanes findIf { currentCommand (_x select 0) != "ATTACK" }) < 0 }, 25, 0.2] call BCT_waitUntil;
} else { sleep 3 };
isNil {
	{
		_x params ["_u", "_foes", "_goal"];
		_foes params ["_s"];
		_x pushBack (currentCommand _u);
		_s setCaptive false;
		_u forceSpeed -1;
		(group _u) reveal [_s, 4];
		if (!_attack) then { [_u, _s, time + _window] call MX_stream };
		_u setVariable ["bcombat_owner_log", []];
		_x pushBack ([_u, _goal, 1, false] call MX_observe);
		private _meta = createHashMapFromArray [["threatASL", (getPosASL _s) vectorAdd [0, 0, 1.4]]];
		[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 2, _meta], _s, _trigger]] call bcombat_fnc_task_set;
		(_x select 5) set ["task", true];
	} forEach _lanes;
};
if (_mid) then {
	sleep 1.5;
	isNil { { (_x select 0) params ["_u"]; private _b = (_x select 1) select 1; _b setCaptive false; (group _u) reveal [_b, 4]; [_u, _b, time + _window] call MX_stream } forEach _lanes };
};
sleep _window;
{
	_x params ["_u", "_foes", "_goal", "_on", "_cmd", "_rec"];
	private _t0 = _rec get "t0";
	private _log = _u getVariable ["bcombat_owner_log", []];
	private _end = _log select { (_x select 1) == "cover" && { (_x select 2) in ["holding", "arrived", "abandoned"] } } param [0, []];
	private _hop = _log findIf { (_x select 4) == "direct hop" } >= 0;
	[_rec, [
		["arm", ["stock", "steer"] select _on], ["was", _cmd], ["hop", _hop],
		["outcome", if (_end isEqualTo []) then { "none" } else { _end select 2 }], ["reason", _end param [5, ""]],
		["took", if (_end isEqualTo []) then { -1 } else { round (((_end select 0) - _t0) * 100) / 100 }],
		["why", str (_u getVariable ["MX_why", []])], ["back", _u checkAIFeature "TARGET" && { getForcedSpeed _u < 0 }]
	]] call MX_result;
} forEach _lanes;
[_all] call BCT_cleanup;
bcombat_fnc_steer_begin = MX_begin;
bcombat_fnc_steer_end = MX_end;
true
