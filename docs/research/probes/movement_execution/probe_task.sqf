// bCombat's own cover task, with hops along a route and without, side by side in one mission. Scenes in the case name:
//   contact  the shooter turns hostile and known in the frame of the order
//   arrive   the same, but he was never seen before: he is put there from kilometres away, instead of turning hostile
//   mid      a shooter is known all along, and a second one opens from the flank 1.5 s into the walk
//   attack   a RED squad member already in an engine ATTACK
//   peace    nobody else about
// "crouch" orders the walk crouched instead of upright; "blue" holds everyone's fire; "now" hops along a route from the
// start instead of once the engine has held him.
// with "block" (a wall across the way), "man" (a squadmate standing in the way), "member" (a follower of a standing leader), "hit" (no launch hop).
if ("why" in _case) then {
	MX_lane = bcombat_fnc_hop_man_in_lane; MX_clear = bcombat_fnc_hop_boxes_clear; MX_ray = bcombat_fnc_hop_ray_blocked;
	bcombat_fnc_hop_man_in_lane = { private _r = _this call MX_lane; if (_r) then { MX_last = ["man", _this select [1, 2], ((_this select 1) nearEntities ["CAManBase", 5]) apply { [str _x, (getPosASL _x) vectorDiff (_this select 1)] }] }; _r };
	bcombat_fnc_hop_boxes_clear = { private _r = _this call MX_clear; if (!_r) then { MX_last = ["box", _this select [1, 3]] }; _r };
	bcombat_fnc_hop_ray_blocked = { private _r = _this call MX_ray; if (_r) then { MX_last = ["ray", _this select [0, 2], (lineIntersectsSurfaces [_this select 0, _this select 1, _this select 2, objNull, true, 1, "GEOM", "FIRE"]) apply { str (_x select 2) }] }; _r };
	MX_check = bcombat_fnc_hop_check;
	bcombat_fnc_hop_check = { MX_last = []; private _r = _this call MX_check; if (_r == "blocked") then { diag_log text format ["[WHY] %1 pos=%2 dir=%3 aim=%4 dest=%5 left=%6 last=%7", _this select 0, getPosASL (_this select 0), getDir (_this select 0), (_this select 1) getOrDefault ["aim", []], (_this select 1) get "dest", (_this select 1) getOrDefault ["left", -1], MX_last] }; _r };
};
MX_request = bcombat_fnc_route_request;
bcombat_fnc_route_request = { if ((_this select 0) getVariable ["MX_steer", true]) then { _this call MX_request } else { createHashMapFromArray [["points", []], ["why", "stock"]] } };
MX_end = bcombat_fnc_hop_end;
bcombat_fnc_hop_end = {
	params ["_u", "_hop", ["_why", ""]];
	if ("route" in _hop && { (_hop get "result") == "" } && { (_hop get "braking") == "" }) then {
		_u setVariable ["MX_why", (_u getVariable ["MX_why", []]) + [_why]];
		_u setVariable ["MX_ran", (_u getVariable ["MX_ran", 0]) + time - (_hop get "start")];
		private _man = _u getVariable ["MX_man", objNull];
		if (!isNull _man && { _why != "arrived" }) then {
			diag_log text ("[MAN] " + toJSON [_why, (time - (_hop get "start")) toFixed 2, ((_man getPos [_u distance2D _man, _man getDir _u]) distance2D _man) toFixed 2,
				round ((((_u getDir _man) - getDir _u + 540) mod 360) - 180), round ((((_u getDir (_hop get "aim")) - getDir _u + 540) mod 360) - 180), (_u distance2D (_hop get "aim")) toFixed 1, (vectorMagnitude velocity _u) toFixed 1, animationState _u]);
		};
	};
	_this call MX_end
};
// "why" logs which check of the way ahead ended a hop as "blocked".
// "drawn" writes down where each soldier is drawn on every frame, for drawn.py.
// "cost" adds up the time spent in the functions a hop along a route runs.
if ("cost" in _case) then {
	MX_cost = createHashMap;
	{
		private _name = _x;
		missionNamespace setVariable ["MX_was_" + _name, missionNamespace getVariable _name];
		missionNamespace setVariable [_name, compile format ["private _t = diag_tickTime; private _r = _this call MX_was_%1; private _c = MX_cost getOrDefault ['%1', [0, 0, 0], true]; private _d = diag_tickTime - _t; _c set [0, (_c select 0) + 1]; _c set [1, (_c select 1) + _d]; _c set [2, (_c select 2) max _d]; if (!isNil '_r') then { _r }", _name]];
	} forEach ["bcombat_fnc_route_aim", "bcombat_fnc_hop_check", "bcombat_fnc_hop_tick", "bcombat_fnc_route_request", "bcombat_fnc_route_on_path"];
};
if ("track" in _case) then {
	MX_onPath = bcombat_fnc_route_on_path;
	bcombat_fnc_route_on_path = {
		params ["_agent", "_path"];
		private _for = _agent getVariable ["bcombat_route_for", []];
		_this call MX_onPath;
		if (_for isNotEqualTo []) then { diag_log text ("[PATH] " + toJSON [["unit", str (_for select 0)], ["at", time toFixed 2], ["took", (time - ((_for select 1) get "at")) toFixed 2], ["nodes", count _path], ["why", (_for select 1) get "why"], ["points", count ((_for select 1) get "points")]]) };
	};
	MX_probe = bcombat_fnc_hop_probe;
	bcombat_fnc_hop_probe = {
		private _plan = _this call MX_probe;
		if (count _this > 6) then { diag_log text ("[PLAN] " + toJSON [["unit", str (_this select 0)], ["at", time toFixed 2], ["why", _plan get "why"], ["points", count ((_this select 6) get "points")], ["anim", animationState (_this select 0)], ["there", ((nearestObjects [_this select 1, ["CAManBase"], 0.8]) - [_this select 0]) apply { [str _x, typeOf _x, alive _x, isAgent teamMember _x, (_x distance2D (_this select 1)) toFixed 2] }]]) };
		_plan
	};
};
private _attack = "attack" in _case;
private _mid = "mid" in _case;
private _trigger = ["incoming fire", "hit"] select ("hit" in _case);
private _length = [14, 22] select ("far" in _case);
MX_travel = bcombat_fnc_cover_travel;
if ("crouch" in _case) then { bcombat_fnc_cover_travel = { private _args = +_this; _args set [2, "Middle"]; _args call MX_travel } };
if ("now" in _case) then { bcombat_route_first_wait = 0; bcombat_route_wait = 0 };
if ("track" in _case) then { MX_trackAll = true };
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
	if ("man" in _case) then {
		private _m = (group _u) createUnit ["B_Soldier_F", _start vectorAdd [_sign * 5, 0, 0], [], 0, "CAN_COLLIDE"];
		_m setPosATL (_start vectorAdd [_sign * 5, 0, 0]);
		_m allowDamage false;
		{ _m disableAI _x } forEach ["PATH", "MOVE"];
		_m setVariable ["MX_steer", false];
		_u setVariable ["MX_man", _m];
		_all pushBack _m;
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
		if !("peace" in _case) then { _s setCaptive false };
		if ("arrive" in _case) then { _s setPosATL (_u getVariable "MX_spot") };
		_u forceSpeed -1;
		if !("peace" in _case) then { (group _u) reveal [_s, 4] };
		if (!_attack && { !("peace" in _case) }) then { [_u, _s, time + _window] call MX_stream };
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
if ("drawn" in _case) then {
	MX_drawn = _lanes apply { [] };
	MX_drawnPfh = [{
		params ["_lanes"];
		{
			private _u = _x select 0;
			private _p = getPosWorldVisual _u;
			private _from = _u getVariable "MX_from";
			if (isNil "_from") then { _from = _p; _u setVariable ["MX_from", _p] };
			(MX_drawn select _forEachIndex) pushBack ([(diag_tickTime * 1000) toFixed 1, ((_p select 0) - (_from select 0)) toFixed 3, ((_p select 1) - (_from select 1)) toFixed 3,
				(getDirVisual _u) toFixed 2, animationState _u, (_u getVariable ["bcombat_hop", createHashMap]) getOrDefault ["braking", "-"]] joinString ",");
		} forEach _lanes;
	}, 0, _lanes] call CBA_fnc_addPerFrameHandler;
};
sleep _window;
if ("drawn" in _case) then {
	[MX_drawnPfh] call CBA_fnc_removePerFrameHandler;
	{
		_x params ["_u", "", "", "_on"];
		private _rows = MX_drawn select _forEachIndex;
		for "_i" from 0 to count _rows - 1 step 12 do { diag_log text format ["[DRAWN] %1 %2 %3 #", _forEachIndex, ["stock", "steer"] select _on, (_rows select [_i, 12]) joinString " "] };
	} forEach _lanes;
};
{
	_x params ["_u", "_foes", "_goal", "_on", "_cmd", "_rec"];
	private _t0 = _rec get "t0";
	if (_forEachIndex < 3) then { diag_log text format ["[KNOWS] order at %1: %2", _t0 toFixed 2, (group _u) getVariable ["MX_knows", []]] };
	private _log = _u getVariable ["bcombat_owner_log", []];
	if ("track" in _case) then { diag_log text ("[LOG] " + toJSON [_forEachIndex, _on, _log apply { [((_x select 0) - _t0) toFixed 1] + (_x select [1, 5]) }]) };
	private _end = _log select { (_x select 1) == "cover" && { (_x select 2) in ["holding", "arrived", "abandoned"] } } param [0, []];
	private _hop = _log findIf { (_x select 4) == "direct hop" } >= 0;
	[_rec, [
		["arm", ["stock", "steer"] select _on], ["was", _cmd], ["hop", _hop],
		["outcome", if (_end isEqualTo []) then { "none" } else { _end select 2 }], ["reason", _end param [5, ""]],
		["took", if (_end isEqualTo []) then { -1 } else { round (((_end select 0) - _t0) * 100) / 100 }],
		["why", str (_u getVariable ["MX_why", []])], ["back", _u checkAIFeature "TARGET" && { getForcedSpeed _u < 0 }]
	]] call MX_result;
} forEach _lanes;
if ("cost" in _case) then { { diag_log text format ["[COST] %1 calls %2 mean %3 ms max %4 ms", _x, _y select 0, (1000 * (_y select 1) / (_y select 0)) toFixed 3, (1000 * (_y select 2)) toFixed 2] } forEach MX_cost };
[_all] call BCT_cleanup;
bcombat_fnc_route_request = MX_request;
bcombat_fnc_hop_end = MX_end;
bcombat_fnc_cover_travel = MX_travel;
true
