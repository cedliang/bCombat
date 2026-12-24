// Ways of stopping a stride. One soldier a lane at rest under a stop order, MOVE off, the stride played and the stop asked
// for at one of SC_whens: "jump1", "jump3" in the frame of his first or third move, "mid3" half way to the move after the
// third. How it is asked for, SC_ways:
//   "move"    playMoveNow of the stance's stop: the way the tool uses
//   "queue"   playMove of it (behind what plays)
//   "switch"  switchMove of it
//   "both"    switchMove of it on every machine (remoteExec), as a mod would have to give it
//   "action"  playActionNow of the stance's own action (PlayerStand, PlayerCrouch, PlayerProne)
//   "halt"    playActionNow "Stop"
//   "still"   playMoveNow of the stop and setVelocity [0,0,0] in the same frame
//   "freeze"  playMoveNow of the stop with ANIM taken from him in the same frame and given back 0.4 s later
//   "turn"    playMoveNow of the opposite stride, and of the stop in the frame in which that shows
// Records, read by read.py stop:
//   Z <n> stance anim way when rep | stop asked s | metres gone when asked, metres after it, sideways of it | moves after it, s until the last of
//     them | s until the stop shows | anim at the end, his turn deg | jump m, interval s
//   P <n> the trace
// With a client connected (run.py --client idle) the V rows say what the other machine saw.
call compile preprocessFileLineNumbers "sc_tool.sqf";
if (isNil "SC_reps") then { SC_reps = 6; };
if (isNil "SC_ways") then { SC_ways = ["move", "queue", "switch", "both", "action", "halt", "still", "freeze", "turn"]; };
if (isNil "SC_whens") then { SC_whens = ["jump1", "jump3", "mid3"]; };
if (isNil "SC_anims") then {
	SC_anims = [["kneel", "AmovPknlMwlkSrasWrflDl"], ["kneel", "AmovPknlMwlkSrasWrflDr"], ["kneel", "AmovPknlMwlkSrasWrflDb"], ["kneel", "AmovPknlMtacSrasWrflDr"],
		["stand", "AmovPercMwlkSrasWrflDl"], ["stand", "AmovPercMwlkSrasWrflDr"], ["stand", "AmovPercMwlkSrasWrflDb"], ["prone", "AmovPpneMrunSlowWrflDr"]];
};
private _cells = [];
{
	_x params ["_stance", "_anim"];
	{ private _way = _x; { private _when = _x; for "_r" from 0 to (SC_reps - 1) do { _cells pushBack [_stance, _anim, _way, _when, _r]; }; } forEach SC_whens; } forEach SC_ways;
} forEach SC_anims;
_cells = _cells select { ((_x select 4) mod SC_missions) == (SC_mission mod SC_missions) };
["PANEL stop cells=%1 reps=%2", count _cells, SC_reps] call SC_log;

private _make = {
	params ["_cell", "_at", "_n"];
	_cell params ["_stance"];
	private _u = [_at, (_n * 47) mod 360, _stance] call SC_soldier;
	SC_units pushBack _u;
	createHashMapFromArray [["u", _u], ["n", _n], ["cell", _cell], ["phase", 0], ["since", time], ["born", time],
		["stop", toLowerANSI ((SC_stops get _stance) select 0)], ["wait", random 0.25], ["moves", 0], ["after", 0], ["lastMove", -1], ["showed", -1], ["jump", 0], ["gap", -1], ["moveAt", -1]]
};

SC_askStop = {
	params ["_u", "_rec", "_stance", "_anim", "_way"];
	private _stop = _rec get "stop";
	switch (_way) do {
		case "move": { _u playMoveNow _stop; };
		case "queue": { _u playMove _stop; };
		case "switch": { _u switchMove _stop; };
		case "both": { [_u, _stop] remoteExecCall ["switchMove", 0]; };
		case "action": { _u playActionNow (["PlayerStand", "PlayerCrouch", "PlayerProne"] select (["stand", "kneel", "prone"] find _stance)); };
		case "halt": { _u playActionNow "Stop"; };
		case "still": { _u playMoveNow _stop; _u setVelocity [0, 0, 0]; };
		case "freeze": { _u playMoveNow _stop; _u disableAI "ANIM"; _rec set ["thaw", time + 0.4]; };
		case "turn": {
			private _last = _anim select [count _anim - 1];
			_rec set ["other", toLowerANSI ((_anim select [0, count _anim - 1]) + (["r", "l", "f"] select (["l", "r", "b"] find _last)))];
			_u playMoveNow (_rec get "other");
		};
	};
};

private _tick = {
	params ["_rec"];
	private _u = _rec get "u";
	(_rec get "cell") params ["_stance", "_anim", "_way", "_when"];
	private _now = toLowerANSI (animationState _u);
	switch (_rec get "phase") do {
		case 0: {
			if (_now != (_rec get "stop") || { vectorMagnitude velocity _u > 0.01 }) exitWith {
				_rec set ["since", time];
				if (time - (_rec get "born") > 14) then { _rec set ["done", true]; };
			};
			if (time - (_rec get "since") < 1 + (_rec get "wait")) exitWith {};
			[_u, _rec] call SC_traceStart;
			_u disableAI "MOVE";
			_u playMoveNow _anim;
			_rec set ["phase", 1];
		};
		case 1: {
			private _moved = [_u, _rec] call SC_trace;
			private _t = time - (_rec get "t0");
			if (_moved > 0.0005) then {
				_rec set ["moves", (_rec get "moves") + 1];
				if ((_rec get "moveAt") >= 0) then { _rec set ["gap", _t - (_rec get "moveAt")]; };
				_rec set ["moveAt", _t];
				_rec set ["jump", _moved];
			};
			private _n = _rec get "moves";
			private _ask = switch (_when) do {
				case "jump1": { _n >= 1 };
				case "jump3": { _n >= 3 };
				default { _n >= 3 && { _t - (_rec get "moveAt") >= 0.5 * (_rec get "gap") } };
			};
			if (_ask) exitWith {
				[_u, _rec, _stance, _anim, _way] call SC_askStop;
				_rec set ["asked", _t];
				_rec set ["askedAt", [_u, _rec] call SC_rel];
				_rec set ["phase", 2];
			};
			if (_t > 6) then { _rec set ["done", true]; };
		};
		case 2: {
			private _moved = [_u, _rec] call SC_trace;
			private _t = (time - (_rec get "t0")) - (_rec get "asked");
			if (_moved > 0.0005) then { _rec set ["after", (_rec get "after") + 1]; _rec set ["lastMove", _t]; };
			if ((_rec get "showed") < 0 && { _now == (_rec get "stop") }) then { _rec set ["showed", _t]; };
			if (_way == "turn" && { _now == (_rec getOrDefault ["other", ""]) } && { isNil { _rec get "turned" } }) then { _rec set ["turned", true]; _u playMoveNow (_rec get "stop"); };
			if (!isNil { _rec get "thaw" } && { time > (_rec get "thaw") }) then { _u enableAI "ANIM"; _rec deleteAt "thaw"; };
			if (_t > 2.5 && { isNil { _rec get "shown" } }) then { _rec set ["shown", true]; [_u, _rec get "n"] call SC_show; };
			if (_t > 3) then { _u enableAI "MOVE"; _rec set ["done", true]; };
		};
	};
};

private _report = {
	params ["_rec"];
	private _u = _rec get "u";
	(_rec get "cell") params ["_stance", "_anim", "_way", "_when", "_rep"];
	if (isNil { _rec get "asked" }) exitWith { ["NOT %1 %2 %3 %4 %5 in %6", _rec get "n", _stance, _anim, _way, _when, animationState _u] call SC_log; };
	private _end = [_u, _rec] call SC_rel;
	private _a = _rec get "askedAt";
	private _gone = vectorMagnitude [_a select 0, _a select 1, 0];
	private _dir = if (_gone > 0.01) then { [(_a select 0) / _gone, (_a select 1) / _gone, 0] } else { [1, 0, 0] };
	private _d = [(_end select 0) - (_a select 0), (_end select 1) - (_a select 1), 0];
	["Z %1 %2 %3 %4 %5 %6 | %7 | %8 %9 %10 | %11 %12 | %13 | %14 | %15", _rec get "n", _stance, _anim, _way, _when, _rep, (_rec get "asked") toFixed 3,
		_gone toFixed 3, (_d vectorDotProduct _dir) toFixed 3, (_d vectorDotProduct [_dir select 1, -(_dir select 0), 0]) toFixed 3, _rec get "after", (_rec get "lastMove") toFixed 3, (_rec get "showed") toFixed 3,
		format ["%1 %2", animationState _u, ([getDir _u, _rec get "dir0"] call SC_angle) toFixed 1], format ["%1 %2", (_rec get "jump") toFixed 3, (_rec get "gap") toFixed 3]] call SC_log;
	[format ["P %1", _rec get "n"], _rec get "path"] call SC_rows;
};
[_cells, 96, 10, 12, _make, _tick, _report, 25, SC_origin] call SC_waves;
call SC_logNames;
true
