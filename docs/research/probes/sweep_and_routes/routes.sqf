// How long the planner needs against how long bCombat lets it live. Every walk is asked twice from the same spot to the
// same goal: through bcombat_fnc_route_request, polled as the walk under fire polls it (up to bcombat_route_answer_time),
// then with a planner of the same kind alone, waiting up to 3 s and deleting nobody. The kind is the build's own:
// calculatePath, or the VirtualMan_F of claude/route_planner_agent.
//   open    14 m round one wall and 40 m round two, eight askers by turns
//   crowd   the same, eight askers in the same frame (first part only)
//   dense   196 houses, sheds, containers and walls on a 10 m grid, runs of 8 to 55 m between open spots whose
//           straight lane is blocked. The scene is that of probe_route_cost.sqf on claude/route_planner_agent, but
//           seeded, so that every frame rate gets the same runs.
// first lost   the first request got no answer while its planner lived
// late         answers that reached a request already replaced by a newer one
// no answer    the walk's wait ended without a route or a reason
// over life    the undeleted planner needed longer than 0.15 s and 5 frames, the life of a planner on master
// planners     seconds hidden planners stood about for one walk, and the most at any moment
params ["_base", "_n"];
call compile preprocessFileLineNumbers "probes\common.sqf";
CM_onPath = bcombat_fnc_route_on_path;
CM_request = bcombat_fnc_route_request;
bcombat_fnc_route_on_path = {
	params ["_agent", "_path"];
	(_agent getVariable ["bcombat_route_for", []]) params [["_u", objNull], "_request"];
	if (!isNull _u && { count _path >= 2 }) then {
		_request set ["cmAnswer", [diag_frameNo - (_request get "cm"), 1000 * (time - (_request get "at")), !((_u getVariable ["bcombat_route", createHashMap]) isEqualRef _request)]];
	};
	_this call CM_onPath
};
bcombat_fnc_route_request = {
	params ["_u"];
	private _r = _this call CM_request;
	if !("cm" in _r) then { _r set ["cm", diag_frameNo]; (_u getVariable "cmAsked") pushBack _r; };
	_r
};
CM_planners = { (agents apply { agent _x }) select { !isNil { _x getVariable "bcombat_route_agent" } } };
CM_stood = 0;
CM_most = 0;
CM_watch = addMissionEventHandler ["EachFrame", {
	private _n = count (call CM_planners);
	CM_stood = CM_stood + _n * (time - (missionNamespace getVariable ["CM_last", time]));
	CM_last = time;
	CM_most = CM_most max _n;
}];
// Scheduled: one walk, as task_move_to_cover asks for it.
CM_ask = {
	params ["_u", "_pos", "_rows"];
	isNil { _u setVariable ["bcombat_route", nil]; _u setVariable ["cmAsked", []]; };
	private _start = time;
	private _end = time + bcombat_route_answer_time;
	private _request = createHashMap;
	waitUntil {
		_request = [_u, _pos] call bcombat_fnc_route_request;
		(_request get "points") isNotEqualTo [] || { (_request get "why") != "" } || { time >= _end }
	};
	private _row = [(_request get "points") isNotEqualTo [], _request get "why", 1000 * (time - _start), []];
	// Until the last planner is gone, so that a late answer still counts.
	private _patience = time + 3;
	waitUntil { count (call CM_planners) == 0 || { time >= _patience } };
	_row set [3, (_u getVariable "cmAsked") apply { _x getOrDefault ["cmAnswer", []] }];
	_rows pushBack _row;
};
CM_patientAsk = {
	params ["_u", "_pos", "_rows"];
	private _from = getPosASL _u;
	isNil {
		CM_got = [];
		private _to = ASLToATL AGLToASL _pos;
		private _virtual = "VirtualMan_F" in str CM_request;
		CM_agent = if (_virtual) then { createAgent ["VirtualMan_F", ASLToATL _from, [], 0, "CAN_COLLIDE"] } else { calculatePath ["man", "CARELESS", ASLToATL _from, _to] };
		CM_agent setVariable ["cm", [diag_frameNo, time]];
		CM_agent allowDamage false;
		CM_agent addEventHandler ["PathCalculated", {
			params ["_agent", "_path"];
			if (count _path >= 2 && { CM_got isEqualTo [] }) then { (_agent getVariable "cm") params ["_f", "_t"]; CM_got = [diag_frameNo - _f, 1000 * (time - _t)]; };
		}];
		if (_virtual) then {
			CM_agent setPosASL _from;
			if (isServer) then { hideObjectGlobal CM_agent } else { hideObject CM_agent };
			CM_agent setBehaviour "CARELESS";
			CM_agent setDestination [_to, "LEADER PLANNED", true];
		};
	};
	private _end = time + 3;
	waitUntil { CM_got isNotEqualTo [] || { time >= _end } };
	_rows pushBack +CM_got;
	deleteVehicle CM_agent;
};
CM_q = { params ["_a", "_f"]; _a sort true; (_a param [floor ((count _a - 1) * _f), -1]) toFixed 0 };
CM_report = {
	params ["_scene", "_rows", "_free"];
	private _first = _rows select { count (_x select 3) > 0 };
	private _lost = { ((_x select 3) select 0) isEqualTo [] } count _first;
	private _late = 0;
	private _asked = 0;
	private _answered = 0;
	{ { _asked = _asked + 1; if (_x isNotEqualTo []) then { _answered = _answered + 1; if (_x select 2) then { _late = _late + 1; }; }; } forEach (_x select 3); } forEach _rows;
	private _waits = _rows apply { _x select 2 };
	["%1 walks=%2 route=%3 reason=%4 no answer=%5 | requests=%6 answered=%7 late=%8 first lost=%9", _scene, count _rows, { _x select 0 } count _rows,
		{ (_x select 1) != "" } count _rows, { !(_x select 0) && { (_x select 1) == "" } } count _rows, _asked, _answered, _late, _lost] call CM_say;
	private _sum = 0;
	{ _sum = _sum + _x; } forEach _waits;
	["%1 wait ms p50=%2 p90=%3 max=%4 mean=%5", _scene, [_waits, 0.5] call CM_q, [_waits, 0.9] call CM_q, [_waits, 1] call CM_q, (_sum / count _waits) toFixed 0] call CM_say;
	["%1 planners ms a walk=%2 most at once=%3", _scene, (1000 * CM_stood / count _rows) toFixed 0, CM_most] call CM_say;
	CM_stood = 0;
	CM_most = 0;
	if (_free isEqualTo []) exitWith {};
	private _hit = _free select { _x isNotEqualTo [] };
	private _fr = _hit apply { _x select 0 };
	private _ms = _hit apply { _x select 1 };
	["%1 undeleted asked=%2 never=%3 over life=%4 over150ms=%5 over400ms=%6", _scene, count _free, count _free - count _hit,
		{ (_x select 1) > 150 && { (_x select 0) > 5 } } count _hit, { _x > 150 } count _ms, { _x > 400 } count _ms] call CM_say;
	["%1 undeleted frames p50=%2 p90=%3 max=%4 ms p50=%5 p90=%6 max=%7", _scene, [_fr, 0.5] call CM_q, [_fr, 0.9] call CM_q, [_fr, 1] call CM_q,
		[_ms, 0.5] call CM_q, [_ms, 0.9] call CM_q, [_ms, 1] call CM_q] call CM_say;
};

private _made = [];
private _men = [];
for "_i" from 0 to 7 do {
	private _at = _base vectorAdd [0, 60 * _i, 0];
	private _u = (createGroup [west, true]) createUnit ["B_Soldier_F", _at, [], 0, "NONE"];
	_u setPosATL _at;
	_u disableAI "PATH";
	_u allowDamage false;
	_men pushBack _u;
	{
		private _w = createVehicle ["Land_CncWall4_F", _at vectorAdd [_x, 0, 0], [], 0, "CAN_COLLIDE"];
		_w setDir 90;
		_w setPosATL (_at vectorAdd [_x, 0, 0]);
		_made pushBack _w;
	} forEach [6, 28];
};
private _until = diag_tickTime + 15;
waitUntil { sleep 0.1; (_men findIf { !(_x getVariable ["bcombat_init_done", false]) }) < 0 || { diag_tickTime > _until } };
sleep 2;
private _f0 = diag_frameNo;
private _t0 = diag_tickTime;
private _rows = [];
private _free = [];
for "_i" from 1 to _n do {
	private _u = _men select (_i mod 8);
	private _pos = (getPosATL _u) vectorAdd [[14, 40] select (_i mod 2), 0, 0];
	[_u, _pos, _rows] call CM_ask;
	[_u, _pos, _free] call CM_patientAsk;
	sleep (random 0.1);
};
["open", _rows, _free] call CM_report;
_rows = [];
for "_i" from 1 to ceil (_n / 8) do {
	private _jobs = _men apply { [_x, (getPosATL _x) vectorAdd [[14, 40] select (_i mod 2), 0, 0], _rows] spawn CM_ask };
	waitUntil { sleep 0.05; (_jobs findIf { !scriptDone _x }) < 0 };
	sleep (random 0.1);
};
["crowd", _rows, []] call CM_report;
{ private _g = group _x; deleteVehicle _x; deleteGroup _g; } forEach (_men select [1, 7]);
{ deleteVehicle _x; } forEach _made;

// Dense ground.
_made = [];
private _u = _men select 0;
private _centre = _base vectorAdd [600, 300, 0];
private _seed = 104729;
private _kinds = ["Land_i_House_Small_01_V1_F", "Land_i_Shed_Ind_F", "Land_Cargo_House_V1_F", "Land_Cargo20_military_green_F", "Land_CncWall4_F",
	"Land_HBarrier_5_F", "Land_Wall_IndCnc_4_F", "Land_BagFence_Long_F", "Land_i_Stone_HouseSmall_V1_F", "Land_Wall_Tin_4", "Land_CncWall4_F", "Land_HBarrier_5_F"];
for "_i" from 0 to 13 do {
	for "_j" from 0 to 13 do {
		private _s = _seed + 1000 * _i + 10 * _j;
		private _w = createVehicle [_kinds select floor (12 * (_s random 1)), _centre vectorAdd [-65 + _i * 10 + 3 * ((_s + 1) random 1), -65 + _j * 10 + 3 * ((_s + 2) random 1), 0], [], 0, "CAN_COLLIDE"];
		_w setDir (360 * ((_s + 3) random 1));
		_made pushBack _w;
	};
};
sleep 2;
private _spots = [];
for "_i" from 0 to 3999 do {
	if (count _spots >= 90) exitWith {};
	private _a = 360 * ((_seed + 500000 + 2 * _i) random 1);
	private _d = 60 * sqrt ((_seed + 500001 + 2 * _i) random 1);
	private _at = _centre vectorAdd [_d * sin _a, _d * cos _a, 0];
	private _asl = AGLToASL _at;
	if ([_u, _asl] call bcombat_fnc_route_on_ground && { (_at isFlatEmpty [0.7, -1, 0.6, 1, 0, false, objNull]) isNotEqualTo [] }) then { _spots pushBack _at; };
};
_rows = [];
_free = [];
private _k = 0;
private _sum = 0;
while { count _rows < _n && { _k < 1200 } && { count _spots > 1 } } do {
	_k = _k + 1;
	private _from = _spots select floor (count _spots * ((_seed + 600000 + 2 * _k) random 1));
	private _to = _spots select floor (count _spots * ((_seed + 600001 + 2 * _k) random 1));
	private _dist = _from distance2D _to;
	if (_dist < 8 || { _dist > 55 }) then { continue };
	_u setPosASL AGLToASL _from;
	sleep 0.2;
	private _boxes = [_u, (_from vectorAdd _to) vectorMultiply 0.5, _dist / 2 + 8] call bcombat_fnc_hop_boxes_collect;
	if ([_u, getPosASL _u, AGLToASL _to, _boxes] call bcombat_fnc_route_lane_clear) then { continue };
	_sum = _sum + _k * round _dist;
	[_u, _to, _rows] call CM_ask;
	[_u, _to, _free] call CM_patientAsk;
};
["dense spots=%1 tried=%2 checksum=%3", count _spots, _k, _sum] call CM_say;
["dense", _rows, _free] call CM_report;
["fps %1", ((diag_frameNo - _f0) / (diag_tickTime - _t0)) toFixed 1] call CM_say;
bcombat_fnc_route_on_path = CM_onPath;
bcombat_fnc_route_request = CM_request;
removeMissionEventHandler ["EachFrame", CM_watch];
private _g = group _u;
deleteVehicle _u;
deleteGroup _g;
{ deleteVehicle _x; } forEach _made;
["routes"] call CM_reply;
