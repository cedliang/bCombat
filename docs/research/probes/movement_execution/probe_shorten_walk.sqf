// Does a soldier get to cover as well along a route whose shortening ran out of checks as along the fully shortened one?
// Only runs that need more than 32 lane checks are used, since the bound changes nothing on the others. Each is walked
// twice by a fresh soldier under bCombat's own cover task, once with bcombat_route_shorten_checks as built and once
// without a bound, in alternating order. Four sites run side by side.
// Cases: towns (Kavala, Pyrgos, Athira and Sofia: run with --world Altis), or fields, four times 196 objects on a 10 m
// grid on VR, drawn anew in each mission. --param is the number of runs per site (default 8).
// A row per walk: checks and points of his first route and its length len, asked how many routes he had, ms the longest
// call that took an answer and shortened it, arrived within 2.5 m of the spot when the task let go of the walk or after
// 25 s, took, walked metres, wall frames with the body centre inside a footprint, still seconds below 0.5 m/s and
// longest the longest such stop, hops the reasons his hops along a route ended.
private _say = { diag_log text format ["[TRACE] %1", _this] };
private _runs = if (_param == "") then { 8 } else { parseNumber _param };
bcombat_allow_smoke_grenades = false;
bcombat_allowed_sides = [west];
MX_bound = bcombat_route_shorten_checks;
private _towns = _case == "towns";
MX_places = if (_towns) then {
	["kavala", "pyrgos", "athira", "sofia"] apply {
		private _name = _x;
		private _t = (nearestLocations [[worldSize / 2, worldSize / 2, 0], ["NameCityCapital", "NameCity", "NameVillage"], worldSize]) select { toLower text _x == _name };
		private _at = locationPosition (_t select 0);
		_at set [2, 0];
		[_name, _at, 110]
	}
} else { [["field1", [1500, 1500, 0], 60], ["field2", [1500, 4500, 0], 60], ["field3", [4500, 1500, 0], 60], ["field4", [4500, 4500, 0], 60]] };
if (!_towns) then {
	private _kinds = ["Land_i_House_Small_01_V1_F", "Land_i_Shed_Ind_F", "Land_Cargo_House_V1_F", "Land_Cargo20_military_green_F", "Land_CncWall4_F",
		"Land_HBarrier_5_F", "Land_Wall_IndCnc_4_F", "Land_BagFence_Long_F", "Land_i_Stone_HouseSmall_V1_F", "Land_Wall_Tin_4", "Land_CncWall4_F", "Land_HBarrier_5_F"];
	{
		for "_i" from 0 to 195 do {
			private _at = (_x select 1) vectorAdd [-65 + (_i mod 14) * 10 + random 3, -65 + floor (_i / 14) * 10 + random 3, 0];
			(createVehicle [selectRandom _kinds, _at, [], 0, "CAN_COLLIDE"]) setDir random 360;
		};
	} forEach MX_places;
};
// Per soldier: the bound his shortening gets, and what it cost.
MX_shorten = bcombat_fnc_route_shorten;
MX_onPath = bcombat_fnc_route_on_path;
MX_lane = bcombat_fnc_route_lane_clear;
MX_lanes = 0;
bcombat_fnc_route_lane_clear = { MX_lanes = MX_lanes + 1; _this call MX_lane };
bcombat_fnc_route_shorten = {
	params ["_u"];
	bcombat_route_shorten_checks = _u getVariable ["MX_checks", MX_bound];
	MX_lanes = 0;
	private _r = _this call MX_shorten;
	// The first route is the one the bound is compared on. A hop that ended early asks again from where he is.
	if (isNil { _u getVariable "MX_route" }) then { _u setVariable ["MX_route", [MX_lanes, count (_this select 1), _r]] };
	_u setVariable ["MX_asked", (_u getVariable ["MX_asked", 0]) + 1];
	bcombat_route_shorten_checks = MX_bound;
	_r
};
bcombat_fnc_route_on_path = {
	private _u = ((_this select 0) getVariable ["bcombat_route_for", [objNull]]) select 0;
	private _t = diag_tickTime;
	_this call MX_onPath;
	if (!isNull _u && { count (_this select 1) >= 2 }) then { _u setVariable ["MX_ms", (_u getVariable ["MX_ms", 0]) max ((diag_tickTime - _t) * 1000)] };
};
MX_end = bcombat_fnc_hop_end;
bcombat_fnc_hop_end = {
	params ["_u", "_hop", ["_why", ""]];
	if ("route" in _hop && { (_hop get "result") == "" } && { (_hop get "braking") == "" }) then { (_u getVariable ["MX_hops", []]) pushBack _why };
	_this call MX_end
};
MX_length = { private _l = 0; for "_i" from 1 to count _this - 1 do { _l = _l + ((_this select (_i - 1)) distance2D (_this select _i)) }; _l };
MX_soldier = {
	params ["_at", "_checks"];
	private _u = [west, _at] call BCT_spawnUnit;
	_u setPosATL _at;
	_u setVariable ["MX_checks", _checks];
	_u allowDamage false;
	_u allowFleeing 0;
	(group _u) setBehaviour "COMBAT";
	_u forceSpeed 0;
	[_u] call BCT_waitUnitInit;
	_u
};
MX_walk = {
	params ["_place", "_i", "_order", "_arm", "_from", "_to"];
	_place params ["_name", "_centre"];
	private _u = [_from, [1e9, MX_bound] select (_arm == "bound")] call MX_soldier;
	_u setVariable ["MX_hops", []];
	_u setDir random 360;
	private _s = _place select 3;
	sleep 2;
	_u setPosATL _from;
	private _rec = createHashMapFromArray [["u", _u], ["goal", _to], ["last", time], ["at", getPosASL _u], ["walked", 0], ["wall", 0], ["still", 0], ["stop", 0], ["longest", 0], ["end", -1]];
	_rec set ["boxes", [_u, (_from vectorAdd _to) vectorMultiply 0.5, (_from distance2D _to) / 2 + 20] call bcombat_fnc_hop_boxes_collect];
	private _ok = false;
	isNil {
		_u forceSpeed -1;
		(group _u) reveal [_s, 4];
		private _meta = createHashMapFromArray [["threatASL", (getPosASL _s) vectorAdd [0, 0, 1.4]]];
		_ok = [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_to, objNull, 2, _meta], _s, "incoming fire"]] call bcombat_fnc_task_set;
		_rec set ["t0", time];
		[{
			params ["_rec", "_handle"];
			private _u = _rec get "u";
			if (isNull _u) exitWith { [_handle] call CBA_fnc_removePerFrameHandler };
			private _now = time - (_rec get "t0");
			private _dt = time - (_rec get "last");
			_rec set ["last", time];
			if (_now > 25 || { _now > 0.5 && { !([_u] call bcombat_fnc_cover_moving) } }) exitWith {
				_rec set ["left", _u distance2D (_rec get "goal")];
				_rec set ["end", _now];
				[_handle] call CBA_fnc_removePerFrameHandler;
			};
			private _p = getPosASL _u;
			_rec set ["walked", (_rec get "walked") + (_p distance2D (_rec get "at"))];
			if !([_u, _rec get "at", _p, 0, _rec get "boxes", true] call bcombat_fnc_hop_boxes_clear) then { _rec set ["wall", (_rec get "wall") + 1] };
			_rec set ["at", _p];
			if (vectorMagnitude velocity _u < 0.5) then {
				_rec set ["still", (_rec get "still") + _dt];
				_rec set ["stop", (_rec get "stop") + _dt];
				_rec set ["longest", (_rec get "longest") max (_rec get "stop")];
			} else { _rec set ["stop", 0] };
		}, 0, _rec] call CBA_fnc_addPerFrameHandler;
	};
	waitUntil { sleep 0.1; (_rec get "end") >= 0 };
	private _r2 = { (round (_this * 100)) / 100 };
	(_u getVariable ["MX_route", [-1, -1, []]]) params ["_checks", "_raw", "_route"];
	[["place", _name], ["run", _i], ["order", _order], ["arm", _arm], ["dist", (_from distance2D _to) call _r2], ["fps", round diag_fps], ["accepted", _ok], ["checks", _checks],
		["raw", _raw], ["points", count _route], ["asked", _u getVariable ["MX_asked", 0]], ["ms", (_u getVariable ["MX_ms", -1]) call _r2], ["len", (_route call MX_length) call _r2],
		["arrived", parseNumber ((_rec get "left") <= 2.5)], ["left", (_rec get "left") call _r2], ["took", (_rec get "end") call _r2], ["walked", (_rec get "walked") call _r2],
		["wall", _rec get "wall"], ["still", (_rec get "still") call _r2], ["longest", (_rec get "longest") call _r2], ["hops", (_u getVariable ["MX_hops", []]) joinString " "]] call MX_row;
	[[_u]] call BCT_cleanup;
};
private _jobs = [];
{
	_jobs pushBack ([_x, _runs, _forEachIndex] spawn {
		params ["_place", "_runs", "_n"];
		_place params ["_name", "_centre", "_radius"];
		private _say = { diag_log text format ["[TRACE] %1", _this] };
		// Known to the soldiers, out of the way and harmless.
		private _s = [east, _centre vectorAdd [_radius + 60, 0, 0]] call BCT_spawnUnit;
		{ _s disableAI _x } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FIREWEAPON"];
		_s allowDamage false;
		_place pushBack _s;
		private _u = [_centre, 1e9] call MX_soldier;
		_u disableAI "MOVE";
		private _spots = [];
		private _tries = 0;
		while { count _spots < 90 && { _tries < 4000 } } do {
			_tries = _tries + 1;
			private _a = random 360;
			private _d = sqrt (random 1) * _radius;
			private _at = _centre vectorAdd [_d * sin _a, _d * cos _a, 0];
			private _asl = AGLToASL _at;
			if (!surfaceIsWater _asl && { [_u, _asl] call bcombat_fnc_route_on_ground } && { (_at isFlatEmpty [0.7, -1, 0.6, 1, 0, false, objNull]) isNotEqualTo [] }) then { _spots pushBack _at };
		};
		private _done = 0;
		private _asked = 0;
		private _planned = 0;
		private _until = time + 700;
		while { _done < _runs && { time < _until } && { _spots isNotEqualTo [] } } do {
			private _from = selectRandom _spots;
			private _cands = _spots select { _x distance2D _from > 8 && { _x distance2D _from < 45 } };
			if (_cands isEqualTo []) then { continue };
			private _to = selectRandom _cands;
			_u setPosATL _from;
			sleep 0.2;
			private _req = createHashMap;
			isNil {
				_u setVariable ["bcombat_route", nil];
				_u setVariable ["MX_route", nil];
				_req = [_u, _to] call bcombat_fnc_route_request;
			};
			private _t = time;
			waitUntil { sleep 0.02; (_req get "points") isNotEqualTo [] || { (_req get "why") != "" } || { time > _t + 0.5 } };
			_asked = _asked + 1;
			if (count (_req get "points") > 2) then { _planned = _planned + 1 };
			if ((_req get "points") isEqualTo [] || { ((_u getVariable ["MX_route", [0]]) select 0) <= MX_bound }) then { continue };
			_done = _done + 1;
			// The searcher must not stand in the way.
			_u setPosATL (_centre vectorAdd [_radius + 40, 30, 0]);
			private _first = (_done + _n) mod 2;
			{ [_place, _done, _x, ["bound", "free"] select ((_first + _x) mod 2), _from, _to] call MX_walk } forEach [0, 1];
		};
		["site", _name, "spots", count _spots, "asked", _asked, "planned round something", _planned, "over the bound", _done] call _say;
		[[_u, _s]] call BCT_cleanup;
	});
} forEach MX_places;
waitUntil { sleep 1; (_jobs findIf { !scriptDone _x }) < 0 };
bcombat_fnc_route_lane_clear = MX_lane;
bcombat_fnc_route_shorten = MX_shorten;
bcombat_fnc_route_on_path = MX_onPath;
bcombat_fnc_hop_end = MX_end;
true
