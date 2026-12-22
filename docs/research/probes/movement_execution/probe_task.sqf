// bCombat's own cover task, steered and not, side by side in one mission. Scenes in the case name:
//   contact  the shooter turns hostile and known in the frame of the order
//   arrive   the same, but he was never seen before: he is put there from kilometres away, instead of turning hostile
//   mid      a shooter is known all along, and a second one opens from the flank 1.5 s into the walk
//   attack   a RED squad member already in an engine ATTACK
// "anim" lets a direct hop (movement by animation alone) cover the whole way, and nobody is steered.
// "crouch" orders the walk crouched instead of upright; "blue" holds everyone's fire.
// "gap20" .. "gap100": steering writes the destination at most every so many ms instead of every frame.
// "planned" writes the destination as "LEADER PLANNED" instead of "LEADER DIRECT".
// with "block" (a wall across the way), "member" (a follower of a standing leader), "hit" (no launch hop).
private _begin = bcombat_fnc_steer_begin;
MX_begin = _begin;
bcombat_fnc_steer_begin = { if ((_this select 0) getVariable ["MX_steer", true]) then { _this call MX_begin } };
MX_end = bcombat_fnc_steer_end;
bcombat_fnc_steer_end = {
	params ["_u", ["_why", ""]];
	if (_why == "order") then {
		_why = format ["order %1 %2 %3m", currentCommand _u, (expectedDestination _u) select 1, round (((expectedDestination _u) select 0) distance2D ((_u getVariable "bcombat_steer") get "pos"))];
		diag_log text format ["[ORDER] %1 t=%2 goal=%3m planned=%4 lead=%5 ready=%6 speed=%7", _why, time - (_u getVariable ["MX_rec", createHashMap] getOrDefault ["t0", time]), _u distance2D ((_u getVariable "bcombat_steer") get "pos"),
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
MX_travel = bcombat_fnc_cover_travel;
if ("crouch" in _case) then { bcombat_fnc_cover_travel = { private _args = +_this; _args set [2, "Middle"]; _args call MX_travel } };
MX_tick = bcombat_fnc_steer_tick;
if ("planned" in _case) then {
	private _source = toString MX_tick;
	private _at = _source find '"LEADER DIRECT"';
	[_at >= 0, "steer_tick changed, update probe_task"] call BCT_assertTrue;
	bcombat_fnc_steer_tick = compile ((_source select [0, _at]) + '"LEADER PLANNED"' + (_source select [_at + count '"LEADER DIRECT"']));
};
MX_gap = 0;
{ if (("gap" + str _x) in _case) then { MX_gap = _x / 1000 } } forEach [20, 33, 50, 100];
if (MX_gap > 0) then {
	private _source = toString bcombat_fnc_steer_tick;
	private _call = '_unit setDestination [_steer get "aim", "LEADER DIRECT", false];';
	private _cut = _source find _call;
	[_cut >= 0, "steer_tick changed, update probe_task"] call BCT_assertTrue;
	bcombat_fnc_steer_tick = compile ((_source select [0, _cut]) + 'if (diag_tickTime >= (_steer getOrDefault ["MX_at", 0])) then { _steer set ["MX_at", diag_tickTime + MX_gap]; ' + _call + ' };' + (_source select [_cut + count _call]));
};
if ("anim" in _case) then { bcombat_hop_max_dist = 60; bcombat_hop_corner_stretch = 3; bcombat_fnc_steer_begin = {} };
// "now" steers from the start instead of once the engine has held him; "w3" .. "w10" wait that many tenths of a second.
// "step" lets the engine take the first step and steers from there.
if ("step" in _case) then { bcombat_steer_wait = 0 };
if ("now" in _case) then { bcombat_steer_first_wait = 0; bcombat_steer_wait = 0 };
{ if (("w" + str _x) in _case) then { bcombat_steer_wait = _x / 10 } } forEach [3, 4, 6, 8, 10];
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
	if (!_mid && { !_attack }) then { if ("arrive" in _case) then { _s setPosATL [-3000 - 60 * _i, -3000, 0] } else { _s setCaptive true } };
	_u setVariable ["MX_spot", _start vectorAdd [0, _far, 0]];
	(group _u) addEventHandler ["KnowsAboutChanged", {
		params ["_group", "_target", "_new", "_old"];
		private _seen = _group getVariable ["MX_knows", []];
		if (count _seen < 12) then { _seen pushBack [time toFixed 2, side group _target, captive _target, _old toFixed 1, _new toFixed 1, local _group] };
		_group setVariable ["MX_knows", _seen];
	}];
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
	if ("blue" in _case) then { (group _u) setCombatMode "BLUE" };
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
		if ("arrive" in _case) then { _s setPosATL (_u getVariable "MX_spot") };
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
	if (_forEachIndex < 3) then { diag_log text format ["[KNOWS] order at %1: %2", _t0 toFixed 2, (group _u) getVariable ["MX_knows", []]] };
	private _log = _u getVariable ["bcombat_owner_log", []];
	private _end = _log select { (_x select 1) == "cover" && { (_x select 2) in ["holding", "arrived", "abandoned"] } } param [0, []];
	private _hop = _log findIf { (_x select 4) == "direct hop" } >= 0;
	[_rec, [
		["arm", if ("anim" in _case) then { "anim" } else { ["stock", "steer"] select _on }], ["was", _cmd], ["hop", _hop],
		["outcome", if (_end isEqualTo []) then { "none" } else { _end select 2 }], ["reason", _end param [5, ""]],
		["took", if (_end isEqualTo []) then { -1 } else { round (((_end select 0) - _t0) * 100) / 100 }],
		["why", str (_u getVariable ["MX_why", []])], ["back", _u checkAIFeature "TARGET" && { getForcedSpeed _u < 0 }]
	]] call MX_result;
} forEach _lanes;
[_all] call BCT_cleanup;
bcombat_fnc_steer_begin = MX_begin;
bcombat_fnc_steer_end = MX_end;
bcombat_fnc_steer_tick = MX_tick;
bcombat_fnc_cover_travel = MX_travel;
true
