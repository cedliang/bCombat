// How soon does a soldier who comes out at a corner see an enemy he did not know of? Plain Arma.
// One rifleman a lane, kneeling inside the corner of a house, in COMBAT and free to fire. He knows of nobody. An enemy is in the lane past
// the corner, SC_ranges metres off, unarmed and unhurt: "still" he stands there, "walk" he walks to and fro across it. After 8 to 20 s hidden
// the soldier comes out by a lean or by a step, facing down the lane, stays SC_dwells seconds once he is out, goes back, and rests 5 s. That
// up to SC_looks times, or until he has seen the man.
// One line a look:
//   U <n> range enemy method dwell mirror rep look | s hidden before | s from the word until he is out | s from the word to: his own sight time,
//     the man in his list of targets, knowsAbout above 0, his first round ("-" never while the lane was watched) | s of the word back |
//     how freely his eye saw the man a second after he was out | knew of him before he came out | ok or what went wrong
// The lane is watched until 4 s after he was told to go back, so a sight that comes too late shows as later than the word back.
call compile preprocessFileLineNumbers "sc_tool.sqf";
call compile preprocessFileLineNumbers "sc_corner.sqf";
if (isNil "SC_reps") then { SC_reps = 12; };
if (isNil "SC_ranges") then { SC_ranges = [30, 75]; };
if (isNil "SC_dwells") then { SC_dwells = [2, 3, 4, 14]; };
if (isNil "SC_methods") then { SC_methods = ["lean", "step"]; };
if (isNil "SC_enemies") then { SC_enemies = ["still", "walk"]; };
if (isNil "SC_looks") then { SC_looks = 3; };
if (isNil "SC_mode") then { SC_mode = "YELLOW"; };
// Below 0 the skill a soldier is created with.
if (isNil "SC_skill") then { SC_skill = -1; };
private _cells = [];
{
	private _range = _x;
	{
		private _enemy = _x;
		{
			private _method = _x;
			{
				private _dwell = _x;
				for "_r" from 0 to (SC_reps - 1) do { _cells pushBack [_range, _enemy, _method, _dwell, [1, -1] select ((floor (_r / SC_missions)) mod 2), _r]; };
			} forEach SC_dwells;
		} forEach SC_methods;
	} forEach SC_enemies;
} forEach SC_ranges;
_cells = _cells select { ((_x select 5) mod SC_missions) == (SC_mission mod SC_missions) };
["PANEL unseen cells=%1 reps=%2 mode=%3 skill=%4", count _cells, SC_reps, SC_mode, SC_skill] call SC_log;
SC_skillTold = false;

private _make = {
	params ["_cell", "_at", "_n"];
	_cell params ["_range", "_enemy", "_method", "_dwell", "_mirror"];
	private _lane = ["corner", _at, _mirror] call SCL_build;
	[_lane, _range] call SCL_screen;
	SC_things append (_lane get "things");
	private _anchor = [_lane, [-0.3, -0.35] select (_mirror > 0), -1.3] call SCL_at;
	private _u = [ASLToATL _anchor, 0, "kneel", SC_mode] call SC_soldier;
	(group _u) enableAttack false;
	_u allowDamage false;
	if (SC_skill >= 0) then { _u setSkill SC_skill; };
	if (!SC_skillTold) then { SC_skillTold = true; ["SKILL %1", ["general", "spotDistance", "spotTime"] apply { [_x, (_u skill _x) toFixed 2, (_u skillFinal _x) toFixed 2] }] call SC_log; };
	private _where = [_lane, [2, random 3.5] select (_enemy == "walk"), _range] call SCL_at;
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
	if (_enemy == "walk") then { _e forceWalk true; } else { _e disableAI "PATH"; };
	SC_units append [_u, _e];
	private _rec = createHashMapFromArray [["u", _u], ["e", _e], ["n", _n], ["cell", _cell], ["lane", _lane], ["phase", "hide"], ["until", time + 8 + random 12], ["from", time],
		["anchor", _anchor], ["out", [_lane, [0.45, 0.3] select (_mirror > 0), -1.3] call SCL_at], ["side", ["L", "R"] select (_mirror > 0)], ["stop", toLowerANSI ((SC_stops get "kneel") select 0)],
		["look", 0], ["rows", []], ["to", 1], ["shot", -1], ["why", "ok"]];
	_u setVariable ["SC_rec", _rec];
	_u addEventHandler ["Fired", { params ["_u"]; private _r = _u getVariable "SC_rec"; if ((_r get "shot") < 0) then { _r set ["shot", time]; }; }];
	_rec
};

private _tick = {
	params ["_rec"];
	private _u = _rec get "u";
	private _e = _rec get "e";
	(_rec get "cell") params ["_range", "_enemy", "_method", "_dwell"];
	if (_enemy == "walk" && { time - (_rec getOrDefault ["sentAt", -9]) > 1 }) then {
		// He walks slantwise across, 11 m a leg, where neither eye behind the corner reaches and every eye that is out does.
		private _y0 = (([_rec get "lane", getPosASL _e] call SCL_rel) select 1) - _range;
		private _to = _rec get "to";
		if (_y0 > 4) then { _to = -1; };
		if (_y0 < -4) then { _to = 1; };
		if (_to != (_rec get "to") || { !("sentAt" in _rec) }) then { _e doMove (ASLToATL ([_rec get "lane", [3.5, 0] select (_to > 0), _range + 5.5 * _to] call SCL_at)); };
		_rec set ["to", _to];
		_rec set ["sentAt", time];
	};
	private _phase = _rec get "phase";
	private _at = time - (_rec getOrDefault ["wordAt", time]);
	private _marks = _rec getOrDefault ["marks", createHashMap];
	if (_phase in ["out", "back", "rest"] && { "wordAt" in _rec }) then {
		private _seen = (_u targetKnowledge _e) select 2;
		if (!("seen" in _marks) && { _seen > (_rec get "wordAt") }) then { _marks set ["seen", _seen - (_rec get "wordAt")]; };
		if (!("listed" in _marks) && { (_u targets [true, 300]) findIf { _x == _e } >= 0 }) then { _marks set ["listed", _at]; };
		if (!("known" in _marks) && { _u knowsAbout _e > 0 }) then { _marks set ["known", _at]; };
		if (!("shot" in _marks) && { (_rec get "shot") > (_rec get "wordAt") }) then { _marks set ["shot", (_rec get "shot") - (_rec get "wordAt")]; };
	};
	switch (_phase) do {
		case "hide": {
			if (time < (_rec get "until")) exitWith {};
			if (toLowerANSI (animationState _u) != (_rec get "stop")) exitWith { if (time > (_rec get "until") + 8) then { _rec set ["done", true]; _rec set ["why", "not kneeling: " + animationState _u]; }; };
			_rec set ["look", (_rec get "look") + 1];
			_rec set ["wordAt", time];
			_rec set ["hid", time - (_rec get "from")];
			_rec set ["before", _u knowsAbout _e];
			_rec set ["marks", createHashMap];
			if (_method == "lean") then {
				_u setVectorDir [0, 1, 0];
				if !([_u, _rec get "side"] call SCT_lean_in) then { _rec set ["why", "no lean"]; _rec set ["done", true]; };
			} else { _rec set ["step", [_u, _rec get "out", 0, createHashMapFromArray [["boxes", false]]] call SCT_step_start]; };
			_rec set ["phase", "out"];
		};
		case "out": {
			if !("out" in _marks) exitWith {
				private _there = if (_method == "lean") then { toLowerANSI (animationState _u) == (((SCT_leans get "kneel") get (_rec get "side")) select 1) } else { ((_rec get "step") get "result") == "arrived" };
				if (_there) then { _marks set ["out", _at]; };
				if (_at > 6) then { _rec set ["why", "never out"]; _rec set ["done", true]; };
			};
			if (!("vis" in _marks) && { _at > (_marks get "out") + 1 }) then { _marks set ["vis", [_u, "VIEW", _e] checkVisibility [eyePos _u, eyePos _e]]; };
			if (_at < (_marks get "out") + _dwell) exitWith {};
			_marks set ["word", _at];
			_rec set ["backAt", time];
			if (_method == "lean") then { [_u, "action"] call SCT_lean_out; };
			_rec set ["phase", "back"];
		};
		case "back": {
			if (toLowerANSI (animationState _u) != (_rec get "stop") && { _method == "lean" }) exitWith { if (time > (_rec get "backAt") + 5) then { _rec set ["why", "never back"]; _rec set ["done", true]; }; };
			_rec set ["step", [_u, _rec get "anchor", 0, createHashMapFromArray [["boxes", false]]] call SCT_step_start];
			_rec set ["phase", "rest"];
		};
		case "rest": {
			if (((_rec get "step") get "result") == "" || { time < (_rec get "backAt") + 4 }) exitWith {};
			if (((_rec get "step") get "result") != "arrived" && { ((_rec get "step") get "result") != "there" }) then { _rec set ["why", "back: " + ((_rec get "step") get "result")]; };
			(_rec get "rows") pushBack [_rec get "look", _rec get "hid", _rec get "before", _marks];
			if ("seen" in _marks || { (_rec get "look") >= SC_looks } || { (_rec get "why") != "ok" } || { _dwell > 6 }) exitWith { _rec set ["done", true]; };
			_rec set ["from", _rec get "backAt"];
			_rec set ["until", time + 2];
			_rec set ["phase", "hide"];
		};
	};
};

private _report = {
	params ["_rec"];
	(_rec get "cell") params ["_range", "_enemy", "_method", "_dwell", "_mirror", "_rep"];
	private _why = _rec get "why";
	if (_why == "ok" && { !(_rec get "done") }) then { _why = "unfinished in " + (_rec get "phase"); };
	private _rows = _rec get "rows";
	if (_rows isEqualTo []) then { _rows = [[0, 0, 0, createHashMap]]; };
	{
		_x params ["_look", "_hid", "_before", "_marks"];
		private _get = { if (_this in _marks) then { (_marks get _this) toFixed 2 } else { "-" } };
		["U %1 %2 %3 %4 %5 %6 %7 %8 | %9 | %10 | %11 %12 %13 %14 | %15 | %16 | %17 | %18", _rec get "n", _range, _enemy, _method, _dwell, _mirror, _rep, _look, _hid toFixed 1, "out" call _get,
			"seen" call _get, "listed" call _get, "known" call _get, "shot" call _get, "word" call _get, "vis" call _get, _before toFixed 2, _why] call SC_log;
	} forEach _rows;
};
[_cells, 48, 300, 24, _make, _tick, _report, 90, [400, 400, 0]] call SC_waves;
true
