// The step, first pass: every sideways, backward and forward stride a rifleman has, started from rest with the rifle up and
// ended by time. One soldier a lane, MOVE off, one playMoveNow, one playMoveNow of the stop. Nothing steers him.
//   arm "cycle"  no stop is asked for: what does one request do by itself?
//       "two"    the stride queued a second time behind itself, no stop
//       "anim"   the stop in the frame in which the stride shows as his animation, before he has moved
//       "min"    the stop in the frame of his first movement
//       0.05 ... the stop that many seconds after the order. The early ones come before the stride has begun.
// SC_reps trials a cell (default 4), spread over the missions of the call. SC_dirs are the strides' directions (default
// l r b bl br f; fl and fr exist as well). SC_only keeps the strides whose name holds one
// of its words. SC_origin is the first lane's place: a Headless Client's unit stands at (1000, 1000), and how near a
// client is decides how often the engine moves a soldier. Records, read by read.py:
//   S <n> stance anim arm rep metres-from-(1000,1000) | settle s | first movement s | stop asked s | at rest s | end right ahead turn | anim at the end, ok or what went wrong, frames, longest frame s
//   P <n> rows of the trace: t, right, ahead, turn, animation number
if (isNil "SC_reps") then { SC_reps = 4; };
if (isNil "SC_dirs") then { SC_dirs = ["l", "r", "b", "bl", "br", "f"]; };
if (isNil "SC_arms") then { SC_arms = ["cycle", "two", "anim", "min", 0.05, 0.15, 0.25, 0.4, 0.5, 0.6, 0.7, 0.85, 1.0]; };
private _gaits = createHashMapFromArray [
	["stand", [["AmovPercM", "SrasWrflD", ["wlk", "tac", "run"]]]],
	["kneel", [["AmovPknlM", "SrasWrflD", ["wlk", "tac", "run"]]]],
	["prone", [["AmovPpneM", "SlowWrflD", ["run", "spr"]]]]
];
private _cells = [];
{
	private _stance = _x;
	{
		_x params ["_pre", "_mid", "_paces"];
		{
			private _pace = _x;
			{
				private _anim = _pre + _pace + _mid + _x;
				{ private _arm = _x; for "_r" from 0 to (SC_reps - 1) do { _cells pushBack [_stance, _anim, _arm, _r]; }; } forEach SC_arms;
			} forEach SC_dirs;
		} forEach _paces;
	} forEach (_gaits get _stance);
} forEach ["stand", "kneel", "prone"];
if (!isNil "SC_only") then { _cells = _cells select { private _a = toLowerANSI (_x select 1); (SC_only findIf { (toLowerANSI _x) in _a }) >= 0 }; };
if (isNil "SC_origin") then { SC_origin = [1000, 1000, 0]; };
// This mission's share.
_cells = _cells select { ((_x select 3) mod SC_missions) == (SC_mission mod SC_missions) };
["PANEL survey cells=%1 reps=%2 arms=%3", count _cells, SC_reps, SC_arms] call SC_log;

private _make = {
	params ["_cell", "_at", "_n"];
	_cell params ["_stance", "_anim", "_arm", "_rep"];
	private _u = [_at, 0, _stance] call SC_soldier;
	SC_units pushBack _u;
	createHashMapFromArray [["u", _u], ["n", _n], ["cell", _cell], ["phase", 0], ["since", time], ["born", time], ["far", _at distance2D [1000, 1000, 0]],
		["stop", toLowerANSI ((SC_stops get _stance) select 0)], ["wait", random 0.25]]
};

private _tick = {
	params ["_rec"];
	private _u = _rec get "u";
	(_rec get "cell") params ["", "_anim", "_arm"];
	switch (_rec get "phase") do {
		// Settled: a second in the stop of his stance, and a part of a simulation step more, so that the order does not
		// always fall on the same moment of it.
		case 0: {
			if (toLowerANSI (animationState _u) != (_rec get "stop") || { vectorMagnitude velocity _u > 0.01 }) exitWith {
				_rec set ["since", time];
				if (time - (_rec get "born") > 14) then { _rec set ["done", true]; _rec set ["failed", "never settled in " + animationState _u]; };
			};
			if (time - (_rec get "since") < 1 + (_rec get "wait")) exitWith {};
			_rec set ["settle", time - (_rec get "born")];
			_rec set ["frame0", diag_frameNo];
			[_u, _rec] call SC_traceStart;
			_u disableAI "MOVE";
			_u playMoveNow _anim;
			if (_arm isEqualTo "two") then { _u playMove _anim; };
			_rec set ["phase", 1];
		};
		case 1: {
			private _moved = [_u, _rec] call SC_trace;
			private _t = time - (_rec get "t0");
			if (_moved > 0.0005 && { isNil { _rec get "first" } }) then { _rec set ["first", _t]; };
			private _brake = switch (true) do {
				case (_arm isEqualTo "min"): { !isNil { _rec get "first" } };
				case (_arm isEqualTo "anim"): { toLowerANSI (animationState _u) != (_rec get "stop") };
				case (_arm isEqualType 0): { _t >= _arm };
				default { false };
			};
			if (_brake) exitWith {
				_u playMoveNow (_rec get "stop");
				_rec set ["brake", _t];
				_rec set ["still", time];
				_rec set ["phase", 2];
			};
			// With no stop asked for: over when he has stood for a second after moving, or after eight seconds.
			if (_moved > 0.0005) then { _rec set ["still", time]; };
			if (!isNil { _rec get "first" } && { time - (_rec getOrDefault ["still", time]) > 1 }) exitWith { _rec set ["rest", (_rec get "still") - (_rec get "t0")]; _rec set ["phase", 3]; _rec set ["freed", time]; _u enableAI "MOVE"; };
			if (_t > 8) then { _u playMoveNow (_rec get "stop"); _rec set ["brake", _t]; _rec set ["still", time]; _rec set ["phase", 2]; _rec set ["failed", "ran on"]; };
		};
		case 2: {
			private _moved = [_u, _rec] call SC_trace;
			if (_moved > 0.0005) then { _rec set ["still", time]; };
			if (time - (_rec get "still") > 1 || { time - (_rec get "t0") - (_rec get "brake") > 4 }) then {
				_rec set ["rest", (_rec get "still") - (_rec get "t0")];
				_rec set ["phase", 3];
				_rec set ["freed", time];
				_u enableAI "MOVE";
			};
		};
		// MOVE is his again: does anything pull him?
		case 3: {
			[_u, _rec] call SC_trace;
			if (time - (_rec get "freed") > 2) then { _rec set ["done", true]; };
		};
	};
};

private _report = {
	params ["_rec"];
	private _u = _rec get "u";
	(_rec get "cell") params ["_stance", "_anim", "_arm", "_rep"];
	if (isNil { _rec get "t0" }) exitWith { ["NOT %1 %2 %3 %4 %5 %6", _rec get "n", _stance, _anim, _arm, _rep, _rec getOrDefault ["failed", "unfinished in " + animationState _u]] call SC_log; };
	private _rel = [_u, _rec] call SC_rel;
	["S %1 %2 %3 %4 %5 %12 | %6 | %7 | %8 | %9 | %10 | %11", _rec get "n", _stance, _anim, _arm, _rep, (_rec get "settle") toFixed 2,
		_rec getOrDefault ["first", -1], _rec getOrDefault ["brake", -1], _rec getOrDefault ["rest", -1],
		format ["%1 %2 %3", (_rel select 0) toFixed 3, (_rel select 1) toFixed 3, ([getDir _u, _rec get "dir0"] call SC_angle) toFixed 1],
		format ["%1 %2 %3 %4", animationState _u, _rec getOrDefault ["failed", "ok"], _rec get "frames", (_rec getOrDefault ["maxStep", 0]) toFixed 3], round (_rec get "far")] call SC_log;
	[format ["P %1", _rec get "n"], _rec get "path"] call SC_rows;
};

[_cells, 96, 10, 12, _make, _tick, _report, 45, SC_origin] call SC_waves;
call SC_logNames;
true
