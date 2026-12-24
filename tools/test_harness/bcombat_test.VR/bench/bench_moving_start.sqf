// A soldier on the run, or one who stands, is given a cover, one man a flat lane, no enemy and no fire. Every scenario has
// one gait and four trials a cell (three where he stands), left and right in turn: three bearings of the cover from his
// motion (five from the way he faces where he stands), 3, 6 and 10 m away. They are asked one after the other once their
// gait is steady. The cover is a high wall 2.4 m beyond the spot, square to
// a threat 60 m off, which is a point and nobody.
//   _side     cover at 90, 135 and 180 degrees, where the dev feature Body takes a runner over
//   _ahead    cover at 45, 60 and 75 degrees with the limit on the bearing lowered to 45, to show where the gain begins
//   _off      the dev feature off: today's rule, a walk
// The slow gait is the upright tactical pace, where nobody is taken over: a run passes through it as it begins, and its stop
// is the least certain. Its two scenes show the walk he gets instead.
//   _wounded  overall damage 0.7 with the legs sound
//   stand, idle, kneel  he stands upright and ready, stands in one of Arma's idle animations, or is going down on a knee
//   idle_shut  the cover is a low barrier straight ahead of his run, from 0.6 m past the spot on
// A build from before the takeover gives today's behaviour in every scene, which makes it the control. Read it by cell: a
// mean over a scenario mixes them.
// Metrics: steady is 1 when he reached his gait and was asked. taken says that a hop took him over in his run and first
// what the cover move noted first. up is 1 when his hop began in the upright run. t05 and t2 are seconds from the request until he is 0.5 and 2 m nearer the spot, tNear
// until he is within 1 m of it, tStand until he stands there and tHold until the cover move notes him as arrived or
// holding. off is how far he left the checked ground, past how far he went beyond the spot, jump the most that a step had
// beyond his pace, miss his distance to the spot one second after the cover move ended. ms is the time of the ground check. low
// is 1 when he knelt at the spot and released says that MOVE, PATH and the hop's state were back.
call compile preprocessFileLineNumbers "bench\helpers.sqf";
call compile preprocessFileLineNumbers "tests\moving_start_helpers.sqf";
private _savedDetail = bcombat_degradation_distance;
private _hadDev = !isNil "bcombat_dev_body";
private _savedDev = missionNamespace getVariable ["bcombat_dev_body", false];
private _hasTakeover = !isNil "bcombat_fnc_hop_stop_ground";
bcombat_degradation_distance = -1;
if (_hasTakeover) then {
	BCB_msGround = bcombat_fnc_hop_stop_ground;
	bcombat_fnc_hop_stop_ground = {
		private _t = diag_tickTime;
		private _answer = _this call BCB_msGround;
		(_this select 0) setVariable ["BCB_msTime", (diag_tickTime - _t) * 1000];
		_answer
	};
};

// [id, window, trials, gait, bearings, the dev feature, overall damage]
private _scenarios = [
	["sprint_side", 55, 36, "sprint", [90, 135, 180], true, 0],
	["sprint_ahead", 55, 36, "sprint", [45, 60, 75], true, 0],
	["run_side", 55, 36, "run", [90, 135, 180], true, 0],
	["run_ahead", 55, 36, "run", [45, 60, 75], true, 0],
	["crouch_side", 55, 36, "crouch", [90, 135, 180], true, 0],
	["crouch_ahead", 55, 36, "crouch", [45, 60, 75], true, 0],
	["slow_side", 55, 36, "slow", [90, 135, 180], true, 0],
	["slow_ahead", 55, 36, "slow", [45, 60, 75], true, 0],
	["run_side_off", 55, 36, "run", [90, 135, 180], false, 0],
	["sprint_side_off", 55, 36, "sprint", [90, 135, 180], false, 0],
	["run_side_wounded", 55, 36, "run", [90, 135, 180], true, 0.7],
	["crouch_side_wounded", 55, 36, "crouch", [90, 135, 180], true, 0.7],
	["stand", 60, 45, "stand", [0, 45, 90, 135, 180], true, 0],
	["idle", 60, 45, "idle", [0, 45, 90, 135, 180], true, 0],
	["kneel", 60, 45, "kneel", [0, 45, 90, 135, 180], true, 0],
	["idle_shut", 60, 45, "idle", [0, 45, 90, 135, 180], true, 0]
];
private _lengths = [3, 6, 10];

BCB_msAsk = {
	params ["_u", "_s"];
	[_u] call BCT_msFree;
	// Contact, as a request in a fight has it.
	(group _u) setBehaviour "COMBAT";
	private _course = if (vectorMagnitude velocity _u < 0.5) then { getDir _u } else { [0, 0, 0] getDir velocity _u };
	private _side = _s get "side";
	private _dir = _course + _side * (_s get "bearing");
	private _goal = (getPosATL _u) vectorAdd [(_s get "length") * sin _dir, (_s get "length") * cos _dir, 0];
	_goal set [2, 0];
	private _east = [_course + 90 * _side, _dir] select BCB_msShut;
	private _beyond = [2.4, 0.85] select BCB_msShut;
	private _at = _goal vectorAdd [_beyond * sin _east, _beyond * cos _east, 0];
	private _wall = createVehicle [["Land_CncWall4_F", "Land_CncBarrier_F"] select BCB_msShut, _at, [], 0, "CAN_COLLIDE"];
	_wall setDir _east;
	_wall setPosATL _at;
	BCB_msThings pushBack _wall;
	{ _s set _x; } forEach [["goal", _goal], ["start", time], ["d0", _u distance2D _goal], ["dirIn", _dir], ["pace0", vectorMagnitude velocity _u], ["phase", 1]];
	private _threat = (ATLToASL _goal) vectorAdd [60 * sin _east, 60 * cos _east, 1.4];
	_u setVariable ["bcombat_owner_log", []];
	_u setVariable ["bcombat_move_to_cover_checktime", time + 60];
	[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 2, createHashMapFromArray [["threatASL", _threat]]], objNull, "incoming fire"]] call bcombat_fnc_task_set;
};

BCB_msFollow = {
	params ["_u", "_s"];
	private _now = time - (_s get "start");
	private _dist = _u distance2D (_s get "goal");
	private _gain = (_s get "d0") - _dist;
	{
		_x params ["_key", "_at"];
		if (!(_key in _s) && { _gain >= _at }) then { _s set [_key, _now]; };
	} forEach [["t05", 0.5], ["t2", 2]];
	if (!("tNear" in _s) && { _dist <= 1 }) then { _s set ["tNear", _now]; };
	if (_gain > 1 && { _dist < 2.5 } && { vectorMagnitude velocity _u < 0.5 }) then {
		if !("tStand" in _s) then { _s set ["tStand", _now]; };
		if (stance _u == "CROUCH") then { _s set ["low", 1]; };
	};
	[_u, _s] call BCT_msSample;
	private _dir = _s get "dirIn";
	private _past = ((getPosATL _u) vectorDiff (_s get "goal")) vectorDotProduct [sin _dir, cos _dir, 0];
	if (_past > (_s getOrDefault ["past", -99]) && { !("finished" in _s) }) then { _s set ["past", _past]; };
	if ([_u] call bcombat_fnc_has_task) then {
		// Under fire until he is there, as in a fight.
		_u setVariable ["bcombat_suppression_time", time];
	} else {
		if !("finished" in _s) then { _s set ["finished", time]; };
		if (time - (_s get "finished") >= 1) then { _s set ["miss", _dist]; _s set ["phase", 2]; };
	};
	if (_now > 14) then { _s set ["phase", 2]; };
};

{
	_x params ["_name", "_window", "_trials", "_gait", "_bearings", "_dev", "_damage"];
	if !([_name] call BCB_runScenario) then { continue; };
	bcombat_dev_body = _dev;
	bcombat_hop_takeover_bearing = [90, 45] select ("_ahead" in _name);
	BCB_msShut = "_shut" in _name;
	BCB_msThings = [];
	BCB_msRuns = [];
	BCB_msNext = 0;
	private _n = count _bearings;
	for "_i" from 0 to _trials - 1 do {
		private _u = [[900 + 62 * _i, 1500, 0], _gait] call BCT_msRunner;
		_u removeItems "FirstAidKit";
		BCB_msRuns pushBack createHashMapFromArray [["unit", _u], ["phase", 0], ["bearing", _bearings select (_i mod _n)], ["length", _lengths select (floor (_i / _n) mod 3)], ["side", [1, -1] select (floor (_i / (3 * _n)) mod 2)]];
	};
	{ [[_x get "unit", 8] call BCT_waitUnitInit, format ["%1: soldier %2 initialised", _name, _forEachIndex]] call BCT_assertTrue; } forEach BCB_msRuns;
	{
		private _u = _x get "unit";
		if (_damage > 0) then { isNil { _u setDamage _damage; _u setHitPointDamage ["HitLegs", 0]; }; };
		[_u] call BCT_msRun;
	} forEach BCB_msRuns;
	BCB_msLoose = _damage > 0;
	private _eh = addMissionEventHandler ["EachFrame", {
		{
			private _u = _x get "unit";
			switch (_x get "phase") do {
				case 0: {
					// One man every 0.12 s, so that nobody's cover script waits for a place in the scheduler behind the others'.
					if ([_u, BCB_msLoose] call BCT_msSteady && { time >= BCB_msNext }) then { BCB_msNext = time + 0.12; [_u, _x] call BCB_msAsk; };
				};
				case 1: { [_u, _x] call BCB_msFollow; };
			};
		} forEach BCB_msRuns;
	}];
	[{ (BCB_msRuns findIf { (_x get "phase") < 2 }) < 0 }, _window - 10, 0.1] call BCT_waitUntil;
	removeMissionEventHandler ["EachFrame", _eh];
	{
		private _s = _x;
		private _u = _s get "unit";
		private _log = [_u] call BCT_ownerEntries;
		private _first = _log select { (_x select 2) == "moving" };
		private _held = _log select { (_x select 2) in ["arrived", "holding"] };
		private _note = if (_first isEqualTo [] || { !("start" in _s) }) then { "none" } else { (_first select 0) select [4, 2] joinString " " };
		private _t = { _s getOrDefault [_this, "na"] };
		[_name, _forEachIndex, [
			["bearing", _s get "bearing"], ["length", _s get "length"], ["side", _s get "side"], ["steady", parseNumber ("start" in _s)],
			["taken", parseNumber ("from motion" in _note)], ["up", parseNumber ("hop" in _s && { "Perc" in (_s get "hop" get "move") })], ["first", (_note splitString " ,") joinString "_"], ["pace0", "pace0" call _t],
			["t05", "t05" call _t], ["t2", "t2" call _t], ["tNear", "tNear" call _t], ["tStand", "tStand" call _t],
			["tHold", if (_held isEqualTo [] || { !("start" in _s) }) then { "na" } else { (_held select 0 select 0) - (_s get "start") }],
			["off", if ("hop" in _s && { "ground" in (_s get "hop") }) then { _s getOrDefault ["off", 0] } else { "na" }],
			["past", "past" call _t], ["jump", "jump" call _t], ["miss", "miss" call _t], ["ms", _u getVariable ["BCB_msTime", "na"]],
			["low", _s getOrDefault ["low", 0]], ["result", if ("hop" in _s) then { ((_s get "hop" get "result") splitString " ") joinString "_" } else { "none" }],
			["released", parseNumber (_u checkAIFeature "MOVE" && { _u checkAIFeature "PATH" } && { isNil { _u getVariable "bcombat_hop" } } && { isNil { _u getVariable "bcombat_hop_ai_state" } })]
		]] call BCB_emit;
		[_u] call bcombat_fnc_task_clear;
	} forEach BCB_msRuns;
	[(BCB_msRuns apply { _x get "unit" }) + BCB_msThings] call BCT_cleanup;
	sleep 0.5;
} forEach _scenarios;

BCB_msRuns = nil;
BCB_msThings = nil;
bcombat_degradation_distance = _savedDetail;
if (_hasTakeover) then { bcombat_fnc_hop_stop_ground = BCB_msGround; bcombat_hop_takeover_bearing = 90; };
if (_hadDev) then { bcombat_dev_body = _savedDev; } else { bcombat_dev_body = nil; };
