// The lean as a move: in by its transition, held, out again, SC_turns times in a row from where the last one left him.
// One soldier a lane at rest under a stop order, nobody to fire at.
//   exit "action"  the stance's own action (PlayerCrouch, PlayerStand), as the shipped lean leaves
//        "move"    the exit transition, asked for by name
//        "stop"    the stance's stop, asked for by name
//   variant "plain" nothing else; "fix" after every restore a step of the tool back to where he first stood
// Records:
//   L <n> stance side exit variant rep | turns made | where he stands at the end: right, ahead, turn | anim
//   K <n> the turns: s to the leaned state, s from the exit to the stop, eye to the right and up while leaned, his place to the right
//             while leaned, his place after the restore to the right and ahead of where the turn began, the fix's error or -1,
//             s for the whole turn, how the fix ended (0 arrived, 1 he was there already, 2 no fix, -1 it failed)
//   P <n> the trace of the first two turns
call compile preprocessFileLineNumbers "sc_tool.sqf";
if (isNil "SC_reps") then { SC_reps = 3; };
if (isNil "SC_turns") then { SC_turns = 10; };
if (isNil "SC_hold") then { SC_hold = 1.5; };
if (isNil "SC_exits") then { SC_exits = ["action", "move", "stop"]; };
if (isNil "SC_variants") then { SC_variants = ["plain", "fix"]; };
private _cells = [];
{
	private _stance = _x;
	{
		private _side = _x;
		{
			private _exit = _x;
			{ private _variant = _x; for "_r" from 0 to (SC_reps - 1) do { _cells pushBack [_stance, _side, _exit, _variant, _r]; }; } forEach SC_variants;
		} forEach SC_exits;
	} forEach ["R", "L"];
} forEach ["kneel", "stand"];
_cells = _cells select { ((_x select 4) mod SC_missions) == (SC_mission mod SC_missions) };
["PANEL lean cells=%1 reps=%2 turns=%3 hold=%4", count _cells, SC_reps, SC_turns, SC_hold] call SC_log;

private _make = {
	params ["_cell", "_at", "_n"];
	_cell params ["_stance"];
	private _u = [_at, (_n * 47) mod 360, _stance] call SC_soldier;
	SC_units pushBack _u;
	createHashMapFromArray [["u", _u], ["n", _n], ["cell", _cell], ["phase", 0], ["since", time], ["born", time],
		["stop", toLowerANSI ((SC_stops get _stance) select 0)], ["turns", []], ["turn", 0]]
};

SC_leanRel = {
	params ["_rec", "_p", "_from"];
	private _d = _p vectorDiff _from;
	[_d vectorDotProduct (_rec get "right"), _d vectorDotProduct (_rec get "ahead"), _d select 2]
};

private _tick = {
	params ["_rec"];
	private _u = _rec get "u";
	(_rec get "cell") params ["_stance", "_side", "_exit", "_variant"];
	private _anim = toLowerANSI (animationState _u);
	if ((_rec get "phase") > 0 && { (_rec get "turn") < 2 }) then { [_u, _rec] call SC_trace; };
	switch (_rec get "phase") do {
		case 0: {
			if (_anim != (_rec get "stop") || { vectorMagnitude velocity _u > 0.01 }) exitWith {
				_rec set ["since", time];
				if (time - (_rec get "born") > 14) then { _rec set ["done", true]; _rec set ["failed", "never settled in " + animationState _u]; };
			};
			if (time - (_rec get "since") < 1.2) exitWith {};
			[_u, _rec] call SC_traceStart;
			_rec set ["home", getPosASL _u];
			_rec set ["facing", getDir _u];
			_rec set ["phase", 1];
		};
		// In.
		case 1: {
			_rec set ["from", getPosASL _u];
			_rec set ["eye0", eyePos _u];
			_rec set ["t1", time];
			if !([_u, _side] call SCT_lean_in) exitWith { _rec set ["done", true]; _rec set ["failed", "no lean: " + ([_u] call SCT_locked)]; };
			_rec set ["phase", 2];
			_rec set ["shown", -1];
		};
		// Leaned for SC_hold seconds from the moment the settled state shows, then out.
		case 2: {
			private _settled = ((SCT_leans get _stance) get _side) select 1;
			if ((_rec get "shown") < 0) then {
				if (_anim == _settled) then { _rec set ["shown", time]; };
				if (time - (_rec get "t1") > 4) then { _rec set ["done", true]; _rec set ["failed", "the lean never showed, in " + _anim]; };
			} else {
				if (time - (_rec get "shown") < SC_hold) exitWith {};
				_rec set ["eye", [_rec, eyePos _u, _rec get "eye0"] call SC_leanRel];
				_rec set ["leaned", [_rec, getPosASL _u, _rec get "from"] call SC_leanRel];
				if (_exit == "stop") then { _u playMoveNow (SCT_stops get _stance); _u setVariable ["SCT_lean", nil]; } else { [_u, _exit] call SCT_lean_out; };
				_rec set ["t2", time];
				_rec set ["phase", 3];
				_rec set ["back", -1];
			};
		};
		// Out: the stop shows, and half a second more for his place to follow.
		case 3: {
			if ((_rec get "back") < 0) then {
				if (_anim == (_rec get "stop")) then { _rec set ["back", time]; };
				if (time - (_rec get "t2") > 5) then { _rec set ["done", true]; _rec set ["failed", "never back, in " + _anim]; };
			} else {
				if (time - (_rec get "back") < 0.5) exitWith {};
				_rec set ["residual", [_rec, getPosASL _u, _rec get "from"] call SC_leanRel];
				if (_variant == "fix") then {
					_rec set ["step", [_u, _rec get "home", _rec get "facing"] call SCT_step_start];
					_rec set ["phase", 4];
				} else { _rec set ["fixErr", -1]; _rec set ["phase", 5]; };
			};
		};
		case 4: {
			private _step = _rec get "step";
			if ((_step get "result") == "") exitWith {};
			_rec set ["fixErr", (getPosASL _u) distance2D (_rec get "home")];
			_rec set ["fixWhy", _step get "result"];
			_rec set ["phase", 5];
		};
		case 5: {
			(_rec get "turns") pushBack (format ["%1,%2,%3,%4,%5,%6,%7,%8,%9", ((_rec get "shown") - (_rec get "t1")) toFixed 2, ((_rec get "back") - (_rec get "t2")) toFixed 2,
				((_rec get "eye") select 0) toFixed 3, ((_rec get "eye") select 2) toFixed 3, ((_rec get "leaned") select 0) toFixed 3,
				((_rec get "residual") select 0) toFixed 3, ((_rec get "residual") select 1) toFixed 3, (_rec get "fixErr") toFixed 3, (time - (_rec get "t1")) toFixed 2]
				+ format [",%1", ["arrived", "there", "-"] find (_rec getOrDefault ["fixWhy", "-"])]);
			_rec set ["turn", (_rec get "turn") + 1];
			if ((_rec get "turn") >= SC_turns) then { _rec set ["done", true]; } else { _rec set ["phase", 6]; _rec set ["since", time]; };
		};
		case 6: { if (time - (_rec get "since") > 0.4) then { _rec set ["phase", 1]; }; };
	};
};

private _report = {
	params ["_rec"];
	private _u = _rec get "u";
	(_rec get "cell") params ["_stance", "_side", "_exit", "_variant", "_rep"];
	if (isNil { _rec get "home" }) exitWith { ["NOT %1 %2 %3 %4 %5 %6 %7", _rec get "n", _stance, _side, _exit, _variant, _rep, _rec getOrDefault ["failed", "unfinished"]] call SC_log; };
	private _end = [_rec, getPosASL _u, _rec get "home"] call SC_leanRel;
	["L %1 %2 %3 %4 %5 %6 | %7 | %8 %9 %10 | %11 %12", _rec get "n", _stance, _side, _exit, _variant, _rep, count (_rec get "turns"),
		(_end select 0) toFixed 3, (_end select 1) toFixed 3, ([getDir _u, _rec get "facing"] call SC_angle) toFixed 1, animationState _u, _rec getOrDefault ["failed", "ok"]] call SC_log;
	[format ["K %1", _rec get "n"], _rec get "turns", 6] call SC_rows;
	[format ["P %1", _rec get "n"], _rec get "path"] call SC_rows;
};

[_cells, 96, 10, 12, _make, _tick, _report, 30 + 8 * SC_turns, SC_origin] call SC_waves;
call SC_logNames;
true
