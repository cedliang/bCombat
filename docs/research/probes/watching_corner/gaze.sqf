// Does a soldier who comes out at a corner keep looking where he was turned, while Arma knows an enemy elsewhere? Plain Arma.
// One rifleman a lane, kneeling inside the corner of a house, in COMBAT and free to fire. The lane he is to watch runs ahead of him (0 degrees).
// Another enemy stands SC_range metres off, hidden from every place he takes here by a wall or by the house itself, SC_bearings degrees to
// the side: positive on the open side of the corner, negative on the closed one.
//   know   "none"  he knows of nobody
//          "told"  the hidden enemy is revealed to him in full, as a squad mate's report leaves it
//          "seen"  he has seen that enemy himself and fired twice at him, before a wall closed the view (open side only)
//   aid    "once"  he is turned down the lane when he goes in, and again with the word to come out
//          "kept"  he is turned back down the lane, at a man's rate, whenever he has turned more than 5 degrees off it, hidden or out
//          "watch" doWatch at a point 100 m down the lane from the moment he is hidden, for comparison
//   lane   "empty" nobody is there; "still": an enemy he does not know of stands SC_range metres down the lane, set there with the word to come out
// He stays hidden SC_hide seconds, comes out by a lean or by a step for SC_dwell seconds, and goes back.
// One line a lane:
//   G <n> know bearing aid lane method mirror rep | s from the word until he is out | body, weapon, eyes: degrees off the lane as he is told to come
//     out, then the middle and the largest from out to the word back, then the share of that time within 15 degrees of the lane | the
//     same for the weapon to the hidden enemy: smallest angle | s from the word: own sight of the man in the lane, first round | is the hidden enemy his target |
//     rounds | turns given | metres his eye is past the edge as he is told to come out | ok or what went wrong
// Angles are to his side of the corner: positive towards the open side.
call compile preprocessFileLineNumbers "sc_tool.sqf";
call compile preprocessFileLineNumbers "sc_corner.sqf";
if (isNil "SC_reps") then { SC_reps = 8; };
if (isNil "SC_knows") then { SC_knows = ["none", "told", "seen"]; };
if (isNil "SC_bearings") then { SC_bearings = [-90, -45, 45, 90]; };
if (isNil "SC_aids") then { SC_aids = ["once", "kept", "watch"]; };
if (isNil "SC_lanesOf") then { SC_lanesOf = ["empty", "still"]; };
if (isNil "SC_methods") then { SC_methods = ["lean", "step"]; };
if (isNil "SC_range") then { SC_range = 30; };
if (isNil "SC_hide") then { SC_hide = 5; };
if (isNil "SC_dwell") then { SC_dwell = 4; };
if (isNil "SC_mode") then { SC_mode = "YELLOW"; };
private _cells = [];
{
	private _know = _x;
	{
		private _bearing = _x;
		if (_know != "told" && { _bearing != 45 }) then { continue };
		{
			private _aid = _x;
			{
				private _lane = _x;
				{
					private _method = _x;
					for "_r" from 0 to (SC_reps - 1) do { _cells pushBack [_know, _bearing, _aid, _lane, _method, [1, -1] select ((floor (_r / SC_missions)) mod 2), _r]; };
				} forEach SC_methods;
			} forEach SC_lanesOf;
		} forEach SC_aids;
	} forEach SC_bearings;
} forEach SC_knows;
_cells = _cells select { ((_x select 6) mod SC_missions) == (SC_mission mod SC_missions) };
["PANEL gaze cells=%1 reps=%2 range=%3 hide=%4 dwell=%5 mode=%6", count _cells, SC_reps, SC_range, SC_hide, SC_dwell, SC_mode] call SC_log;

// Degrees off the lane, positive towards the open side.
SCG_off = {
	params ["_dir", "_mirror"];
	([(_dir select 0) atan2 (_dir select 1), 0] call SC_angle) * _mirror
};
SCG_spawnEnemy = {
	params ["_where"];
	private _e = [east, ASLToATL _where] call BCT_spawnUnit;
	_e setPosASL _where;
	_e setDir 180;
	_e allowDamage false;
	_e allowFleeing 0;
	_e setUnitPos "UP";
	removeAllWeapons _e;
	(group _e) setBehaviourStrong "CARELESS";
	(group _e) setCombatMode "BLUE";
	{ _e disableAI _x; } forEach ["TARGET", "AUTOTARGET", "AUTOCOMBAT", "FSM", "COVER", "SUPPRESSION"];
	SC_units pushBack _e;
	_e
};

private _make = {
	params ["_cell", "_at", "_n"];
	_cell params ["_know", "_bearing", "_aid", "_laneOf", "_method", "_mirror"];
	private _lane = ["corner", _at, _mirror] call SCL_build;
	[_lane, SC_range] call SCL_screen;
	SC_things append (_lane get "things");
	private _anchor = [_lane, [-0.3, -0.35] select (_mirror > 0), -1.3] call SCL_at;
	private _out = [_lane, [0.45, 0.3] select (_mirror > 0), -1.3] call SCL_at;
	private _hiddenAt = [_lane, SC_range * sin _bearing, SC_range * cos _bearing] call SCL_at;
	// The wall between him and the hidden enemy on the open side, taken away until he has seen him.
	private _gap = [];
	if (_know == "seen") then {
		private _doors = (_lane get "things") select { private _p = [_lane, getPosASL _x] call SCL_rel; abs ((_p select 0) - 15) < 1 && { abs ((_p select 1) - 10) < 1 } };
		_gap = _doors apply { [_x, getPosATL _x] };
		{ _x setPosATL [100 + 30 * _n, 7600, 0]; } forEach _doors;
	};
	private _u = [ASLToATL ([_anchor, _out] select (_know == "seen")), [0, 45 * _mirror] select (_know == "seen"), "kneel", SC_mode] call SC_soldier;
	(group _u) enableAttack false;
	_u allowDamage false;
	SC_units pushBack _u;
	private _e = objNull;
	if (_know != "none") then { _e = [_hiddenAt] call SCG_spawnEnemy; _e disableAI "PATH"; };
	private _rec = createHashMapFromArray [["u", _u], ["e", _e], ["l", objNull], ["n", _n], ["cell", _cell], ["lane", _lane], ["phase", ["hide", "find"] select (_know == "seen")], ["born", time], ["since", time],
		["anchor", _anchor], ["out", _out], ["gap", _gap], ["side", ["L", "R"] select (_mirror > 0)], ["stop", toLowerANSI ((SC_stops get "kneel") select 0)], ["told", false],
		["samples", []], ["shots", []], ["turns", 0], ["turnAt", time], ["marks", createHashMap], ["why", "ok"]];
	_u setVariable ["SC_rec", _rec];
	_u addEventHandler ["Fired", { params ["_u"]; ((_u getVariable "SC_rec") get "shots") pushBack time; _u setAmmo [currentWeapon _u, 30]; }];
	_rec
};

private _tick = {
	params ["_rec"];
	private _u = _rec get "u";
	private _e = _rec get "e";
	private _lane = _rec get "lane";
	private _marks = _rec get "marks";
	(_rec get "cell") params ["_know", "_bearing", "_aid", "_laneOf", "_method", "_mirror"];
	private _l = _rec get "l";
	private _phase = _rec get "phase";
	private _body = [vectorDir _u, _mirror] call SCG_off;
	private _resting = toLowerANSI (animationState _u) in [_rec get "stop", ((SCT_leans get "kneel") get (_rec get "side")) select 1];
	if (_aid == "kept" && { _phase in ["hide", "out"] } && { _resting } && { abs _body > 5 || { _rec getOrDefault ["turning", false] } }) then {
		private _step = 300 * ((time - (_rec get "turnAt")) min 0.05);
		private _dir = _mirror * (_body - ((_body min _step) max -_step));
		_u setVectorDir [sin _dir, cos _dir, 0];
		if !(_rec getOrDefault ["turning", false]) then { _rec set ["turns", (_rec get "turns") + 1]; };
		_rec set ["turning", abs _body > _step];
	};
	_rec set ["turnAt", time];
	switch (_phase) do {
		// He finds the enemy himself and fires twice. Then the wall goes back and he goes in.
		case "find": {
			if (count (_rec get "shots") < 2 || { toLowerANSI (animationState _u) != (_rec get "stop") }) exitWith {
				if (time - (_rec get "born") > 40) then { _rec set ["done", true]; _rec set ["why", "never fired two rounds"]; };
			};
			{ (_x select 0) setPosATL (_x select 1); } forEach (_rec get "gap");
			_rec set ["step", [_u, _rec get "anchor", 0, createHashMapFromArray [["boxes", false]]] call SCT_step_start];
			_rec set ["phase", "in"];
		};
		case "in": {
			private _result = (_rec get "step") get "result";
			if (_result == "") exitWith {};
			if (_result != "arrived") exitWith { _rec set ["done", true]; _rec set ["why", "the step in: " + _result]; };
			_rec set ["phase", "hide"];
			_rec set ["since", time];
			_rec set ["kneeling", true];
		};
		case "hide": {
			if (toLowerANSI (animationState _u) != (_rec get "stop")) exitWith { if (time - (_rec get "since") > 12) then { _rec set ["done", true]; _rec set ["why", "not kneeling"]; }; };
			// The clock of the hiding begins when he kneels and has been turned down the lane.
			if !("hidAt" in _rec) exitWith {
				_u setVectorDir [0, 1, 0];
				_rec set ["hidAt", time];
				if (_know == "told") then { _u reveal [_e, 4]; };
				if (_aid == "watch") then { _u doWatch (ASLToATL ([_lane, 1, 100] call SCL_at)); };
				if (_laneOf != "empty") then {
					// Behind the wall at the end of the lane until the word.
					private _new = [[_lane, 2, SC_range + 40] call SCL_at] call SCG_spawnEnemy;
					_new disableAI "PATH";
					_rec set ["l", _new];
				};
			};
			if (time - (_rec get "hidAt") < SC_hide) exitWith {};
			_rec set ["atWord", [_body, [_u weaponDirection (currentWeapon _u), _mirror] call SCG_off, [eyeDirection _u, _mirror] call SCG_off]];
			_rec set ["wordAt", time];
			_rec set ["eyeAt", ([_lane, eyePos _u] call SCL_rel) select 0];
			if (!isNull _l) then { _l setPosASL ([_lane, 2, SC_range] call SCL_at); };
			_rec set ["target", _know != "none" && { assignedTarget _u == _e }];
			_rec set ["shotsBefore", count (_rec get "shots")];
			if (_aid != "watch") then { _u setVectorDir [0, 1, 0]; };
			if (_method == "lean") then {
				if !([_u, _rec get "side"] call SCT_lean_in) then { _rec set ["why", "no lean"]; _rec set ["done", true]; };
			} else { _rec set ["step", [_u, _rec get "out", 0, createHashMapFromArray [["boxes", false]]] call SCT_step_start]; };
			_rec set ["phase", "out"];
		};
		case "out": {
			private _at = time - (_rec get "wordAt");
			if (!isNull _l) then {
				private _seen = (_u targetKnowledge _l) select 2;
				if (!("seen" in _marks) && { _seen > (_rec get "wordAt") }) then { _marks set ["seen", _seen - (_rec get "wordAt")]; };
			};
			if !("out" in _marks) exitWith {
				private _there = if (_method == "lean") then { toLowerANSI (animationState _u) == (((SCT_leans get "kneel") get (_rec get "side")) select 1) } else { ((_rec get "step") get "result") == "arrived" };
				if (_there) then { _marks set ["out", _at]; };
				if (_at > 6) then { _rec set ["why", "never out"]; _rec set ["done", true]; };
			};
			// Until he has seen the man in the lane: from then on he aims at him.
			if (time - (_rec getOrDefault ["sampled", 0]) >= 0.1 && { !("seen" in _marks) }) then {
				_rec set ["sampled", time];
				private _weapon = _u weaponDirection (currentWeapon _u);
				(_rec get "samples") pushBack [_body, [_weapon, _mirror] call SCG_off, [eyeDirection _u, _mirror] call SCG_off,
					if (isNull _e) then { 180 } else { acos (((_weapon vectorDotProduct (vectorNormalized ((aimPos _e) vectorDiff (eyePos _u)))) min 1) max -1) }];
			};
			if (_at < (_marks get "out") + SC_dwell) exitWith {};
			if (_aid == "watch") then { _u doWatch objNull; };
			_rec set ["done", true];
		};
	};
};

private _report = {
	params ["_rec"];
	(_rec get "cell") params ["_know", "_bearing", "_aid", "_laneOf", "_method", "_mirror", "_rep"];
	private _why = _rec get "why";
	if (_why == "ok" && { !(_rec get "done") }) then { _why = "unfinished in " + (_rec get "phase"); };
	private _marks = _rec get "marks";
	private _get = { if (_this in _marks) then { (_marks get _this) toFixed 2 } else { "-" } };
	private _samples = _rec get "samples";
	private _sum = {
		private _i = _this;
		private _abs = _samples apply { abs (_x select _i) };
		if (_abs isEqualTo []) exitWith { "- - -" };
		_abs sort true;
		format ["%1 %2 %3", (_abs select (floor ((count _abs) / 2))) toFixed 0, (selectMax _abs) toFixed 0, (({ _x <= 15 } count _abs) / count _abs) toFixed 2]
	};
	private _word = _rec getOrDefault ["atWord", [999, 999, 999]];
	private _wordAt = _rec getOrDefault ["wordAt", 1e9];
	private _after = (_rec get "shots") select { _x > _wordAt };
	["G %1 %2 %3 %4 %5 %6 %7 %8 | %9 | %10 %11 %12 | %13 | %14 | %15 | %16 | %17 %18 | %19 | %20 | %21 | %22 | %23", _rec get "n", _know, _bearing, _aid, _laneOf, _method, _mirror, _rep, "out" call _get,
		(_word select 0) toFixed 0, (_word select 1) toFixed 0, (_word select 2) toFixed 0, 0 call _sum, 1 call _sum, 2 call _sum,
		if (_samples isEqualTo []) then { "-" } else { (selectMin (_samples apply { _x select 3 })) toFixed 0 }, "seen" call _get,
		if (_after isEqualTo []) then { "-" } else { ((_after select 0) - _wordAt) toFixed 2 }, parseNumber (_rec getOrDefault ["target", false]), count _after, _rec get "turns", (_rec getOrDefault ["eyeAt", 9]) toFixed 2, _why] call SC_log;
};
[_cells, 48, 300, 24, _make, _tick, _report, 80, [400, 400, 0]] call SC_waves;
true
