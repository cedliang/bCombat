// The step that ends where it was asked to: tool.sqf's SCT_step_start, to marks around a soldier who stands at rest
// under a stop order with his rifle up. Each lane: one soldier, one mark SC_dists metres away at one of SC_bearings from
// the way he faces (to his right is positive), which he is to face again afterwards. With SC_turns he then goes back to
// where he stood and out again, that many times. Afterwards MOVE is his again for two seconds: does anything pull him?
// SC_classes are the soldiers (a machine gunner, a man with a launcher on his back), SC_gait "walk" or "tac", SC_stopBy
// "move" or "switch" (how the tool stops the stride).
// Records, read by read.py:
//   T <n> stance bearing metres rep class metres-from-(1000,1000) | the first leg | pulled m, turned deg | anim, frames, longest frame s
//   D <n> every leg, where there are several
//     a leg: result, error m, along m, across m, facing error deg, seconds to the order of the stride, to its showing,
//            to the first movement, to the stop being asked for, to rest, to the end, jumps, last jump m, stops, orders,
//            interval s, run-on s, times taken again
//   P <n> the trace of the first leg and what followed
if (isNil "SC_reps") then { SC_reps = 4; };
if (isNil "SC_dists") then { SC_dists = [0.1, 0.2, 0.3, 0.45, 0.6, 0.8, 1.0, 1.25, 1.5]; };
if (isNil "SC_bearings") then { SC_bearings = [-90, 90, 180, -135, 135, 0, -45, 45, 110, -20]; };
if (isNil "SC_stances") then { SC_stances = ["stand", "kneel", "prone"]; };
if (isNil "SC_classes") then { SC_classes = ["B_Soldier_F"]; };
if (isNil "SC_turns") then { SC_turns = 0; };
if (isNil "SC_gait") then { SC_gait = "walk"; };
if (isNil "SC_again") then { SC_again = 1; };
if (isNil "SC_stopBy") then { SC_stopBy = "move"; };
if (isNil "SC_origin") then { SC_origin = [1000, 1000, 0]; };
call compile preprocessFileLineNumbers "sc_tool.sqf";
private _cells = [];
{
	private _stance = _x;
	{
		private _class = _x;
		{
			private _bearing = _x;
			{ private _dist = _x; for "_r" from 0 to (SC_reps - 1) do { _cells pushBack [_stance, _bearing, _dist, _r, _class]; }; } forEach SC_dists;
		} forEach SC_bearings;
	} forEach SC_classes;
} forEach SC_stances;
_cells = _cells select { ((_x select 3) mod SC_missions) == (SC_mission mod SC_missions) };
["PANEL step cells=%1 reps=%2 turns=%3 gait=%4 origin=%5 stopBy=%6", count _cells, SC_reps, SC_turns, SC_gait, SC_origin, SC_stopBy] call SC_log;

private _make = {
	params ["_cell", "_at", "_n"];
	_cell params ["_stance", "_bearing", "_dist", "_rep", "_class"];
	private _u = [_at, (_n * 47) mod 360, _stance, "BLUE", _class] call SC_soldier;
	SC_units pushBack _u;
	createHashMapFromArray [["u", _u], ["n", _n], ["cell", _cell], ["phase", 0], ["since", time], ["born", time], ["far", _at distance2D [1000, 1000, 0]],
		["stop", toLowerANSI ((SC_stops get _stance) select 0)], ["wait", random 0.25], ["legs", []], ["left", 2 * SC_turns]]
};

SC_stepLeg = {
	params ["_rec", "_step"];
	private _u = _rec get "u";
	private _t0 = _step get "start";
	private _mark = _step get "mark";
	private _from = _step get "from";
	private _at = getPosASL _u;
	private _len = (_from distance2D _mark) max 0.001;
	private _fwd = [((_mark select 0) - (_from select 0)) / _len, ((_mark select 1) - (_from select 1)) / _len, 0];
	private _off = [(_at select 0) - (_mark select 0), (_at select 1) - (_mark select 1), 0];
	private _since = { params ["_k"]; private _v = _step getOrDefault [_k, -1]; if (_v < 0) then { "-1" } else { (_v - _t0) toFixed 3 } };
	(_rec get "legs") pushBack (format ["%1,%2,%3,%4,%5,%6,%7,%8,%9", _step get "result", (_at distance2D _mark) toFixed 3, (_off vectorDotProduct _fwd) toFixed 3,
		(_off vectorDotProduct [_fwd select 1, -(_fwd select 0), 0]) toFixed 3, ([getDir _u, _rec get "facing"] call SC_angle) toFixed 1,
		["orderAt"] call _since, ["shownAt"] call _since, ["firstAt"] call _since, ["stopAt"] call _since]
		+ format [",%1,%2,%3,%4,%5,%6,%7,%8", ["restAt"] call _since, ["end"] call _since, _step get "jumps", (_step get "jump") toFixed 3, _step get "stops", _step get "orders",
		(_step getOrDefault ["gap", -1]) toFixed 3, (_step getOrDefault ["ranOn", -1]) toFixed 3] + format [",%1", _step getOrDefault ["retried", 0]]);
};

private _tick = {
	params ["_rec"];
	private _u = _rec get "u";
	(_rec get "cell") params ["", "_bearing", "_dist"];
	switch (_rec get "phase") do {
		case 0: {
			if (toLowerANSI (animationState _u) != (_rec get "stop") || { vectorMagnitude velocity _u > 0.01 }) exitWith {
				_rec set ["since", time];
				if (time - (_rec get "born") > 14) then { _rec set ["done", true]; _rec set ["failed", "never settled in " + animationState _u]; };
			};
			if (time - (_rec get "since") < 1 + (_rec get "wait")) exitWith {};
			[_u, _rec] call SC_traceStart;
			private _dir = (getDir _u) + _bearing;
			private _home = getPosASL _u;
			private _mark = _home vectorAdd [_dist * sin _dir, _dist * cos _dir, 0];
			_mark set [2, getTerrainHeightASL _mark];
			_rec set ["home", _home];
			_rec set ["mark", _mark];
			_rec set ["facing", getDir _u];
			_rec set ["step", [_u, _mark, getDir _u, createHashMapFromArray [["gait", SC_gait], ["again", SC_again], ["stopBy", SC_stopBy]]] call SCT_step_start];
			_rec set ["phase", 1];
		};
		case 1: {
			[_u, _rec] call SC_trace;
			private _step = _rec get "step";
			if ((_step get "result") == "") exitWith {};
			[_rec, _step] call SC_stepLeg;
			if ((_rec get "left") > 0 && { (_step get "result") in ["arrived", "there"] }) exitWith { _rec set ["phase", 4]; _rec set ["paused", time]; };
			_rec set ["phase", 2];
			_rec set ["freed", time];
			_rec set ["freedAt", getPosASL _u];
			_rec set ["freedDir", getDir _u];
		};
		// A pause of half a second, then the next leg: home on the odd ones, out to the mark on the even ones.
		case 4: {
			[_u, _rec] call SC_trace;
			if (time - (_rec get "paused") < 0.5) exitWith {};
			private _left = _rec get "left";
			_rec set ["left", _left - 1];
			_rec set ["step", [_u, [_rec get "mark", _rec get "home"] select (_left mod 2 == 0), _rec get "facing", createHashMapFromArray [["gait", SC_gait], ["again", SC_again], ["stopBy", SC_stopBy]]] call SCT_step_start];
			_rec set ["phase", 1];
		};
		case 2: {
			[_u, _rec] call SC_trace;
			if (time - (_rec get "freed") > 1.5 && { isNil { _rec get "shown" } }) then { _rec set ["shown", true]; [_u, _rec get "n"] call SC_show; };
			if (time - (_rec get "freed") > 2) then { _rec set ["done", true]; };
		};
	};
};

private _report = {
	params ["_rec"];
	private _u = _rec get "u";
	(_rec get "cell") params ["_stance", "_bearing", "_dist", "_rep", "_class"];
	if (isNil { _rec get "freed" }) exitWith { ["NOT %1 %2 %3 %4 %5 %6 %7 legs=%8", _rec get "n", _stance, _bearing, _dist, _rep, _class, _rec getOrDefault ["failed", "unfinished in " + animationState _u], (_rec get "legs") joinString " "] call SC_log; };
	["T %1 %2 %3 %4 %5 %6 %7 | %8 | %9 %10 | %11 %12 %13", _rec get "n", _stance, _bearing, _dist, _rep, _class, round (_rec get "far"), (_rec get "legs") select 0,
		((getPosASL _u) distance2D (_rec get "freedAt")) toFixed 3, ([getDir _u, _rec get "freedDir"] call SC_angle) toFixed 1,
		animationState _u, _rec get "frames", (_rec getOrDefault ["maxStep", 0]) toFixed 3] call SC_log;
	if (count (_rec get "legs") > 1) then { [format ["D %1", _rec get "n"], _rec get "legs", 5] call SC_rows; };
	[format ["P %1", _rec get "n"], _rec get "path"] call SC_rows;
};

[_cells, 96, 10, 12, _make, _tick, _report, 30 + 8 * SC_turns, SC_origin] call SC_waves;
["RUNON %1", SCT_runOn] call SC_log;
call SC_logNames;
true
