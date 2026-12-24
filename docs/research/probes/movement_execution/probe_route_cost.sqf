// What route planning costs where it is crowded: milliseconds per call of bcombat_fnc_route_request and of the answer's
// handler bcombat_fnc_route_on_path, which shortens the route (bcombat_fnc_route_shorten), and of their parts. Both run
// unscheduled in one call. Runs go between open spots 8 to 55 m apart whose straight lane is blocked, so that every one
// asks the planner, from a soldier standing on the first spot. After each request the same way is planned twice more
// with nothing deleted for 2 s, by calculatePath, by a hidden VirtualMan_F agent and by calculatePath with the exact
// class VirtualMan_F, to see what the call costs and how long an answer takes.
// Cases: an Altis town by name (kavala, pyrgos, athira, sofia, zaros, neochori: run with --world Altis), or vrdense,
// 196 placed houses, sheds, containers and walls on a 10 m grid on VR. --param is the number of runs (default 30).
private _say = { diag_log text format ["[TRACE] %1", _this] };
private _runs = if (_param == "") then { 30 } else { parseNumber _param };
private _k = 10;
private _centre = [3000, 3000, 0];
private _radius = 110;
if (_case == "vrdense") then {
	// 196 objects on a 10 m grid with jitter: blocks of houses, sheds and containers with walls between them.
	private _kinds = ["Land_i_House_Small_01_V1_F", "Land_i_Shed_Ind_F", "Land_Cargo_House_V1_F", "Land_Cargo20_military_green_F", "Land_CncWall4_F",
		"Land_HBarrier_5_F", "Land_Wall_IndCnc_4_F", "Land_BagFence_Long_F", "Land_i_Stone_HouseSmall_V1_F", "Land_Wall_Tin_4", "Land_CncWall4_F", "Land_HBarrier_5_F"];
	for "_i" from 0 to 13 do {
		for "_j" from 0 to 13 do {
			private _at = _centre vectorAdd [-65 + _i * 10 + random 3, -65 + _j * 10 + random 3, 0];
			(createVehicle [selectRandom _kinds, _at, [], 0, "CAN_COLLIDE"]) setDir random 360;
		};
	};
	_radius = 60;
} else {
	private _town = (nearestLocations [[worldSize / 2, worldSize / 2, 0], ["NameCityCapital", "NameCity", "NameVillage"], worldSize]) select { toLower text _x == _case };
	_centre = if (_town isEqualTo []) then { [] } else { locationPosition (_town select 0) };
};
["centre", worldName, _case, _centre] call _say;
if (_centre isEqualTo []) exitWith { false };
_centre set [2, 0];
private _u = [west, _centre] call BCT_spawnUnit;
_u allowDamage false;
_u disableAI "MOVE";
_u disableAI "PATH";
[[_u] call BCT_waitUnitInit, "asker initialised"] call BCT_assertTrue;

// Open spots: outdoors on the terrain, a man's room, not in water.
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
["spots", count _spots, "tries", _tries] call _say;

// The shortening as merged in 9dedbdf, which tries the farthest point first without a bound on its checks, for
// comparison with the build's.
MX_shortenFar = {
	params ["_unit", "_points", "_boxes"];
	private _route = [_points select 0];
	private _at = 0;
	private _last = count _points - 1;
	while { _at < _last } do {
		private _next = _at + 1;
		for "_i" from _last to _at + 2 step -1 do {
			if ([_unit, _points select _at, _points select _i, _boxes] call MX_lane) exitWith { _next = _i; };
		};
		_at = _next;
		_route pushBack (_points select _at);
	};
	_route
};
MX_length = { private _l = 0; for "_i" from 1 to count _this - 1 do { _l = _l + ((_this select (_i - 1)) distance2D (_this select _i)) }; _l };
// Timing wrappers. A single call is measured once (diag_tickTime has about 1 ms resolution here), pure parts K times.
MX_shorten = bcombat_fnc_route_shorten;
MX_onPath = bcombat_fnc_route_on_path;
MX_lane = bcombat_fnc_route_lane_clear;
MX_lanes = 0;
MX_k = _k;
MX_ans = createHashMap;
bcombat_fnc_route_lane_clear = { MX_lanes = MX_lanes + 1; _this call MX_lane };
bcombat_fnc_route_shorten = {
	MX_lanes = 0;
	private _t = diag_tickTime;
	private _out = _this call MX_shorten;
	private _one = diag_tickTime - _t;
	private _checks = MX_lanes;
	_t = diag_tickTime;
	for "_j" from 1 to MX_k do { _this call MX_shorten };
	MX_ans set ["shorten", [_one * 1000, (diag_tickTime - _t) * 1000 / MX_k, count (_this select 1), count _out, _checks]];
	_t = diag_tickTime;
	private _far = _this call MX_shortenFar;
	MX_ans set ["far", [(diag_tickTime - _t) * 1000, count _far, _far call MX_length, _out call MX_length]];
	_out
};
bcombat_fnc_route_on_path = {
	private _t = diag_tickTime;
	private _before = MX_ans getOrDefault ["shorten", []];
	_this call MX_onPath;
	if ((MX_ans getOrDefault ["shorten", []]) isNotEqualTo _before) then {
		// Its own time without the K repeats of the shortening and the comparison.
		private _s = MX_ans get "shorten";
		MX_ans set ["handler", (diag_tickTime - _t) * 1000 - (_s select 1) * MX_k - ((MX_ans get "far") select 0)];
		MX_ans set ["raw", count (_this select 1)];
	};
};

private _done = 0;
private _blockedClear = 0;
private _order = _spots call BIS_fnc_arrayShuffle;
{
	if (_done >= _runs) exitWith {};
	private _from = _x;
	private _cands = _spots select { _x distance2D _from > 8 && { _x distance2D _from < 55 } };
	if (_cands isEqualTo []) then { continue };
	private _to = selectRandom _cands;
	private _fromASL = AGLToASL _from;
	private _toASL = AGLToASL _to;
	_u setPosASL _fromASL;
	sleep 0.4;
	_fromASL = getPosASL _u;
	private _dist = _fromASL distance2D _toASL;
	private _row = [];
	private _go = true;
	isNil {
		private _t = diag_tickTime;
		for "_j" from 1 to _k do { [_u, _fromASL] call bcombat_fnc_route_on_ground; [_u, _toASL] call bcombat_fnc_route_on_ground };
		private _ground = (diag_tickTime - _t) * 1000 / _k;
		_t = diag_tickTime;
		private _boxes = [];
		for "_j" from 1 to _k do { _boxes = [_u, ASLToAGL ((_fromASL vectorAdd _toASL) vectorMultiply 0.5), _dist / 2 + 8] call bcombat_fnc_hop_boxes_collect };
		private _collect = (diag_tickTime - _t) * 1000 / _k;
		_t = diag_tickTime;
		private _clear = false;
		for "_j" from 1 to _k do { _clear = [_u, _fromASL, _toASL, _boxes] call MX_lane };
		private _lane = (diag_tickTime - _t) * 1000 / _k;
		if (_clear) exitWith { _go = false; _blockedClear = _blockedClear + 1; };
		MX_ans = createHashMap;
		_u setVariable ["bcombat_route", nil];
		_t = diag_tickTime;
		MX_req = [_u, _to] call bcombat_fnc_route_request;
		private _request = (diag_tickTime - _t) * 1000;
		_row = [["dist", round _dist], ["boxes", count _boxes], ["ground", _ground], ["collect", _collect], ["lane", _lane], ["request", _request]];
	};
	if (!_go) then { continue };
	private _t0 = time;
	waitUntil { (MX_req get "points") isNotEqualTo [] || { (MX_req get "why") != "" } || { time > _t0 + 0.6 } };
	private _route = MX_req get "points";
	private _aim = -1;
	if (_route isNotEqualTo []) then {
		isNil {
			private _hop = createHashMapFromArray [["route", _route], ["leg", 0], ["boxes", MX_req get "boxes"]];
			private _t = diag_tickTime;
			for "_j" from 1 to _k do { _hop set ["leg", 0]; [_u, _hop] call bcombat_fnc_route_aim };
			_aim = (diag_tickTime - _t) * 1000 / _k;
		};
	};
	// The same way planned again by each carrier, nothing deleted for 2 s.
	private _raw = [];
	{
		private _arm = _x;
		MX_raw = [-1, -1, 0, -1];
		MX_rawMs = -1;
		isNil {
			private _t = diag_tickTime;
			private _c = if (_arm in ["cp", "cpv"]) then { calculatePath [["man", "VirtualMan_F"] select (_arm == "cpv"), "CARELESS", ASLToATL _fromASL, ASLToATL _toASL] } else {
				private _a = createAgent ["VirtualMan_F", ASLToATL _fromASL, [], 0, "CAN_COLLIDE"];
				_a setPosASL _fromASL;
				hideObject _a;
				_a allowDamage false;
				_a setBehaviour "CARELESS";
				_a
			};
			_c setVariable ["MX_t", [time, diag_frameNo, _toASL]];
			_c addEventHandler ["PathCalculated", {
				params ["_c", "_path"];
				if (count _path < 2 || { (MX_raw select 0) >= 0 }) exitWith {};
				(_c getVariable "MX_t") params ["_t", "_f", "_to"];
				private _len = 0;
				for "_i" from 1 to count _path - 1 do { _len = _len + ((_path select (_i - 1)) distance2D (_path select _i)) };
				MX_raw = [time - _t, diag_frameNo - _f, _len, (_path select -1) distance2D _to];
			}];
			if (_arm == "virt") then { _c setDestination [ASLToATL _toASL, "LEADER PLANNED", true] };
			MX_rawMs = (diag_tickTime - _t) * 1000;
			MX_rawC = _c;
		};
		private _t0 = time;
		waitUntil { (MX_raw select 0) >= 0 || { time > _t0 + 2 } };
		deleteVehicle MX_rawC;
		_raw append [[_arm + "T", MX_raw select 0], [_arm + "F", MX_raw select 1], [_arm + "Len", MX_raw select 2], [_arm + "End", MX_raw select 3], [_arm + "Ms", MX_rawMs]];
		sleep 0.1;
	} forEach ["cp", "virt", "cpv"];
	(MX_ans getOrDefault ["shorten", [-1, -1, -1, -1, -1]]) params ["_sOne", "_sAvg", "_sIn", "_sOut", "_sChecks"];
	(MX_ans getOrDefault ["far", [-1, -1, -1, -1]]) params ["_farMs", "_farOut", "_farLen", "_len"];
	private _r2 = { (round (_this * 1000)) / 1000 };
	(([["arm", "cost"], ["run", _done + 1]] + (_row apply { [_x select 0, (_x select 1) call _r2] })) + [
		["answered", (MX_req get "points") isNotEqualTo [] || { (MX_req get "why") != "" }], ["why", MX_req get "why"], ["raw", MX_ans getOrDefault ["raw", -1]],
		["points", count _route], ["shortenOne", _sOne call _r2], ["shortenAvg", _sAvg call _r2], ["shortenIn", _sIn], ["shortenChecks", _sChecks],
		["handler", (MX_ans getOrDefault ["handler", -1]) call _r2], ["farMs", _farMs call _r2], ["farPoints", _farOut], ["farLen", _farLen call _r2], ["len", _len call _r2], ["aim", _aim call _r2], ["fps", round diag_fps]] + (_raw apply { [_x select 0, (_x select 1) call _r2] })) call MX_row;
	_done = _done + 1;
	sleep 0.2;
} forEach _order;
["runs", _done, "skipped as clear", _blockedClear] call _say;
bcombat_fnc_route_shorten = MX_shorten;
bcombat_fnc_route_on_path = MX_onPath;
bcombat_fnc_route_lane_clear = MX_lane;
[[_u]] call BCT_cleanup;
true
