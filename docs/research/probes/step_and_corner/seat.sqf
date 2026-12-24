// From how far can the routine fetch him onto its anchor, and how soon is he back when it is told to stop? One soldier a
// lane, at rest under a stop order SC_dists metres from the anchor at SC_bearings (0 is towards the enemy, 90 out past the edge), facing the
// threat or 120 degrees off it. There is no enemy: the scene says where the threat is, SC_range metres off. The corner is
// asked for from where he stands and the routine seats him. A second later it takes one turn, by the lean in one lane and by the
// step in the next, and is told to stop at a moment between none and 5 s after it began.
//   J <n> kind mirror stance m bearing facing-off | the offer: kind, m to the anchor, or what is missing | seating: s, result, m from the anchor,
//     degrees off his facing, body cells of 63 the threat then sees | method, s from the turn's beginning to the word to stop, state at that
//     moment, cells then | s from the word until the threat sees no more than before, until the routine had ended, m from the anchor, how it ended
call compile preprocessFileLineNumbers "sc_tool.sqf";
call compile preprocessFileLineNumbers "sc_corner.sqf";
if (isNil "SC_range") then { SC_range = 40; };
if (isNil "SC_kinds") then { SC_kinds = ["corner", "wall"]; };
if (isNil "SC_mirrors") then { SC_mirrors = [1, -1]; };
if (isNil "SC_stances") then { SC_stances = ["kneel", "stand"]; };
if (isNil "SC_dists") then { SC_dists = [0.2, 0.4, 0.7, 1.0, 1.5, 2.0, 2.5, 3.0]; };
if (isNil "SC_bearings") then { SC_bearings = [270, 225, 180, 135, 90]; };
if (isNil "SC_methods") then { SC_methods = ["lean", "step"]; };
SCR_catchment = 99;
SCR_patience = 99;
private _cells = [];
{
	private _kind = _x;
	{
		private _mirror = _x;
		{
			private _stance = _x;
			{ private _bearing = _x; { _cells pushBack [_kind, _mirror, _stance, _x, _bearing, [0, 120] select ((floor ((count _cells) * 0.618 * 2)) mod 2), SC_methods select ((floor ((count _cells) * 0.414 * 2)) mod (count SC_methods))]; } forEach SC_dists; } forEach SC_bearings;
		} forEach SC_stances;
	} forEach SC_mirrors;
} forEach SC_kinds;
["PANEL seat cells=%1 range=%2 stopBy=%3 leanBack=%4 backGait=%5", count _cells, SC_range, SCT_stop_by, SCR_lean_back, SCR_back_gait] call SC_log;

private _make = {
	params ["_cell", "_at", "_n"];
	_cell params ["_kind", "_mirror", "_stance", "_dist", "_bearing", "_off"];
	private _lane = [_kind, _at, _mirror] call SCL_build;
	SC_things append (_lane get "things");
	private _place = [_lane, -(([_stance, _mirror] call SCC_spot) select 0) + _dist * sin _bearing, -(SCC_standoffs select 0) + _dist * cos _bearing] call SCL_at;
	private _threat = [_lane, "N", SC_range] call SCL_threat;
	private _u = [ASLToATL _place, (_place getDir _threat) + _mirror * _off, _stance] call SC_soldier;
	SC_units pushBack _u;
	createHashMapFromArray [["u", _u], ["n", _n], ["cell", _cell], ["phase", 0], ["since", time], ["born", time], ["threat", _threat], ["lane", _lane], ["stopIn", 5 * ((_n * 0.618) mod 1)]]
};
SC_seenCells = { params ["_rec"]; ([_rec get "u", (_rec get "threat") vectorAdd [0, 0, 1.6]] call SCO_cells) select 0 };

private _tick = {
	params ["_rec"];
	private _u = _rec get "u";
	(_rec get "cell") params ["", "", "_stance", "", "", "", "_method"];
	switch (_rec get "phase") do {
		case 0: {
			if (([_u] call SCT_stance) != _stance || { vectorMagnitude velocity _u > 0.01 }) exitWith {
				_rec set ["since", time];
				if (time - (_rec get "born") > 14) then { _rec set ["done", true]; };
			};
			if (time - (_rec get "since") < 1.2) exitWith {};
			private _offer = [_u, _rec get "threat", _stance] call SCR_offer;
			if (count _offer == 0) exitWith {
				private _all = [_u, getPosASL _u, _rec get "threat", _stance] call SCC_find;
				_rec set ["offer", "none: " + ((_all apply { _x get "why" }) joinString ", ")];
				_rec set ["done", true];
			};
			_rec set ["offer", format ["%1 %2", _offer get "kind", (_offer get "reach") toFixed 2]];
			_rec set ["o", _offer];
			_rec set ["t1", time];
			_rec set ["r", [_u, _offer] call SCR_begin];
			_rec set ["phase", 1];
		};
		case 1: {
			private _r = _rec get "r";
			private _over = (_r get "result") != "";
			if (!_over && { (_r get "state") == "seat" }) exitWith {};
			_rec set ["seat", [time - (_rec get "t1"), [(_r get "step") get "result", _r get "result"] select _over, _u distance2D ((_rec get "o") get "anchor"), [getDir _u, (_rec get "o") get "facing"] call SCT_angle, [_rec] call SC_seenCells]];
			_rec set ["t2", time];
			_rec set ["phase", 2];
			if (_over) then { _rec set ["done", true]; };
		};
		case 2: {
			if (time - (_rec get "t2") < 1) exitWith {};
			private _why = [_u, _method, 5] call SCR_turn;
			if (_why != "") exitWith { if (time - (_rec get "t2") > 5) then { _rec set ["turn", "refused: " + _why]; _rec set ["done", true]; }; };
			_rec set ["t3", time];
			_rec set ["phase", 3];
		};
		case 3: {
			if (time - (_rec get "t3") < (_rec get "stopIn")) exitWith {};
			_rec set ["turn", format ["%1 %2 %3 %4", _method, (time - (_rec get "t3")) toFixed 2, (_rec get "r") get "state", [_rec] call SC_seenCells]];
			[_u, "stopped"] call SCR_stop;
			_rec set ["t4", time];
			_rec set ["phase", 4];
			_rec set ["sample", 0];
		};
		case 4: {
			if (isNil { _rec get "hidden" } && { time - (_rec get "sample") >= 0.1 }) then { _rec set ["sample", time]; if (([_rec] call SC_seenCells) <= ((_rec get "seat") select 4)) then { _rec set ["hidden", time - (_rec get "t4")]; }; };
			if (isNil { _rec get "over" } && { ((_rec get "r") get "result") != "" }) then { _rec set ["over", [time - (_rec get "t4"), _u distance2D ((_rec get "o") get "anchor"), (_rec get "r") get "result"]]; };
			if ((!isNil { _rec get "over" } && { !isNil { _rec get "hidden" } }) || { time - (_rec get "t4") > 6 }) then { _rec set ["done", true]; };
		};
	};
};
private _report = {
	params ["_rec"];
	private _u = _rec get "u";
	private _cell = _rec get "cell";
	private _num = { _this apply { if (_x isEqualType 0) then { _x toFixed 2 } else { _x } } };
	["J %1 %2 | %3 | %4 | %5 | %6", _rec get "n", (_cell select [0, 6]) joinString " ", _rec getOrDefault ["offer", "never settled in " + animationState _u],
		((_rec getOrDefault ["seat", [-1, "-", -1, 0, -1]]) call _num) joinString " ; ", _rec getOrDefault ["turn", "-"],
		(([_rec getOrDefault ["hidden", -1]] + (_rec getOrDefault ["over", [-1, -1, "-"]])) call _num) joinString " ; "] call SC_log;
};
[_cells, 64, 40, 12, _make, _tick, _report, 40, SC_origin] call SC_waves;
true
