// The paths the developer overlay draws (lib/debug.sqf). The test server has no screen, so this checks what the overlay
// collects on the soldier's machine and sends, not the picture.
//   P1  nobody looking: soldiers walk and run, and no handler, record or loop exists
//   P2  a run along a planned route round a wall: the whole route with its bends, "direct route", gone when the run ends
//   P3  a short hop: one leg straight, two round a corner, "hop", gone when it ends
//   P4  a hop that opens a longer cover move: its own leg, and the cover as the way on
//   P5  a walk Arma plans round a wall: the plan Arma reported, replaced with the order and gone on a stop
//   P6  a plan ordered during a hop is kept for the walk after it
//   P7  requests and replies: a path is sent once, and again only when it changes
//   P8  the listening ends by itself, at once when the overlay goes off here, and when the soldier dies
//   P9  thinning and drawing keep every bend, and the drawing code runs
private _savedDev = bcombat_diagnostic_overlays;
private _savedLinger = bcombat_debug_watch_linger;
bcombat_diagnostic_overlays = false;
private _cleanup = [];
private _base = [6510, 1612, 0];
private _spawn = {
	params ["_row"];
	private _at = _base vectorAdd [0, 25 * _row, 0];
	private _u = [west, _at] call BCT_spawnUnit;
	_u setPosATL _at;
	_u setDir 90;
	_u allowDamage false;
	(group _u) setBehaviour "AWARE";
	(group _u) setCombatMode "BLUE";
	_cleanup pushBack _u;
	_u
};
private _wall = {
	params ["_at"];
	private _w = createVehicle ["Land_CncWall4_F", _at, [], 0, "CAN_COLLIDE"];
	_w setDir 90;
	_w setPosATL _at;
	_cleanup pushBack _w;
};
private _listens = { !isNil { _this getVariable "bcombat_debug_watch" } || { (_this getEventHandlerInfo ["PathCalculated", 0]) param [0, false] } };
// What a viewer would be sent now, as [move, onward, own, points].
private _look = {
	params ["_u"];
	private _out = [];
	isNil {
		[_u] call bcombat_fnc_debug_watch;
		([_u] call bcombat_fnc_debug_unit_sample) params ["", "", "_move", "_onward", "_path"];
		_out = [_move, _onward, _path param [0, false], _path param [1, []]];
	};
	_out
};
private _length = {
	private _sum = 0;
	for "_i" from 1 to count _this - 1 do { _sum = _sum + ((_this select _i) distance2D (_this select (_i - 1))) };
	_sum
};
private _hop = {
	params ["_u", "_plan"];
	[_plan get "why", "", "the hop may start"] call BCT_assertEqual;
	private _record = [_u, _plan] call bcombat_fnc_hop_start;
	[_record getOrDefault ["result", "?"], "", "the hop started"] call BCT_assertEqual;
	_record
};
private _ended = {
	params ["_u", "_label"];
	[[{ !([_u] call bcombat_fnc_hop_active) }, 12, 0.02] call BCT_waitUntil, _label + " the hop ended"] call BCT_assertTrue;
	private _seen = [_u] call _look;
	[_seen select 3, [], format ["%1 no path left behind (%2)", _label, _seen]] call BCT_assertEqual;
};

private _men = [0, 1, 2, 3, 4, 5] apply { [_x] call _spawn };
_men params ["_runner", "_short", "_corner", "_launcher", "_walker", "_turner"];
[_base vectorAdd [6, 0, 0]] call _wall;
[_base vectorAdd [4, 51.5, 0]] call _wall;
[_base vectorAdd [12, 100, 0]] call _wall;
{ [[_x] call BCT_waitUnitInit, "soldier initialized"] call BCT_assertTrue } forEach _men;
sleep 1;

// P1
private _home = getPosATL _turner;
_turner doMove (_home vectorAdd [6, 0, 0]);
[_short, [_short, _base vectorAdd [5, 25, 0], "", -1, false] call bcombat_fnc_hop_probe] call _hop;
[[{ _turner distance2D _home > 3 && { !([_short] call bcombat_fnc_hop_active) } }, 10, 0.05] call BCT_waitUntil, "P1 both moved"] call BCT_assertTrue;
[_men select { _x call _listens }, [], "P1 nobody is listened to while nobody looks"] call BCT_assertEqual;
[[bcombat_debug_watched, bcombat_debug_watch_pfh], [[], -1], "P1 no list and no loop while nobody looks"] call BCT_assertEqual;

// P2
private _goal = _base vectorAdd [22, 0, 0];
private _request = createHashMap;
[[{
	_request = [_runner, _goal] call bcombat_fnc_route_request;
	(_request get "points") isNotEqualTo [] || { (_request get "why") != "" }
}, 5, 0.02] call BCT_waitUntil, "P2 a route is answered"] call BCT_assertTrue;
private _record = [_runner, [_runner, _goal, "", -1, true, false, _request] call bcombat_fnc_hop_probe] call _hop;
([_runner] call _look) params ["_move", "_onward", "_own", "_points"];
diag_log text format ["[BCOMBAT_TEST] INFO overlay route move=%1 points=%2", _move, _points apply { _x vectorDiff _base }];
[_points, (_record getOrDefault ["route", []]) apply { ASLToAGL _x }, "P2 the whole route is drawn"] call BCT_assertEqual;
[count _points >= 3 && { _own }, "P2 with its bends, as bCombat's own"] call BCT_assertTrue;
[_move select 1, "direct route", "P2 the marker's name"] call BCT_assertEqual;
[_move select 2, _points call _length, 0.7, "P2 the marker shows the metres along the route"] call BCT_assertNear;
[(_move select 2) > (_runner distance2D _goal) + 0.3, "P2 which are more than the straight line"] call BCT_assertTrue;
[(_move select 0) distance2D _goal < 0.1 && { _onward isEqualTo [] }, "P2 the marker stands at the goal"] call BCT_assertTrue;
[[{ _runner distance2D _goal < 12 }, 8, 0.02] call BCT_waitUntil, "P2 half way"] call BCT_assertTrue;
private _later = [_runner] call _look;
if ([_runner] call bcombat_fnc_hop_active) then {
	[_later select 3, _points, "P2 the route stands while he runs"] call BCT_assertEqual;
	[(_later select 0) select 2, _runner distance2D _goal, 1.5, "P2 the metres count down"] call BCT_assertNear;
};
[_runner, "P2"] call _ended;

// P3
private _from = getPosATL _short;
private _to = _from vectorAdd [7, 0, 0];
[_short, [_short, _to] call bcombat_fnc_hop_probe] call _hop;
([_short] call _look) params ["_move", "", "_own", "_points"];
[[_move select 1, _own, count _points], ["hop", true, 2], "P3 a straight hop is one leg"] call BCT_assertEqual;
[(_points select 0) distance2D _from < 0.5 && { (_points select 1) distance2D _to < 0.1 }, "P3 from where he stood to the spot"] call BCT_assertTrue;
sleep 0.4;
if ([_short] call bcombat_fnc_hop_active) then {
	[([_short] call _look) select 3, _points, "P3 the leg does not shift with him"] call BCT_assertEqual;
};
[_short, "P3"] call _ended;
private _spot = _base vectorAdd [8, 50, 0];
_record = [_corner, [_corner, _spot] call bcombat_fnc_hop_probe] call _hop;
([_corner] call _look) params ["_move", "", "_own", "_points"];
[[_move select 1, _own, count _points], ["hop", true, 3], "P3 a corner hop is two legs"] call BCT_assertEqual;
[_points select [1, 2], (_record getOrDefault ["path", []]) apply { ASLToAGL _x }, "P3 by its corner"] call BCT_assertEqual;
[_corner, "P3 corner"] call _ended;

// P4
private _cover = _base vectorAdd [40, 75, 0];
[_launcher, _cover] call bcombat_fnc_cover_begin;
_record = [_launcher, [_launcher, _cover] call bcombat_fnc_hop_launch_probe] call _hop;
([_launcher] call _look) params ["_move", "_onward", "_own", "_points"];
[[_move select 1, _own, count _points], ["hop", true, 2], "P4 the opening hop is drawn as it is"] call BCT_assertEqual;
[_points select 1, ASLToAGL (_record getOrDefault ["dest", [0, 0, 0]]), "P4 to its own end"] call BCT_assertEqual;
[_onward, [_cover, "cover"], "P4 and the cover is the way on"] call BCT_assertEqual;
[_launcher, "P4"] call _ended;
[_launcher] call bcombat_fnc_owner_clear;

// P5
[_walker] call bcombat_fnc_debug_watch;
BCT_overlayPlans = [];
_walker addEventHandler ["PathCalculated", { params ["", "_path"]; BCT_overlayPlans pushBack (_path apply { ASLToAGL _x }) }];
private _far = _base vectorAdd [45, 100, 0];
_walker doMove _far;
[[{ (([_walker] call _look) select 3) isNotEqualTo [] }, 5, 0.02] call BCT_waitUntil, "P5 Arma's plan arrives"] call BCT_assertTrue;
([_walker] call _look) params ["_move", "", "_own", "_points"];
private _heard = BCT_overlayPlans param [count BCT_overlayPlans - 1, [[0, 0, 0]]];
diag_log text format ["[BCOMBAT_TEST] INFO overlay walk move=%1 points=%2 of %3", _move, _points apply { _x vectorDiff _base }, count _heard];
[[_move param [1, ""], _own], ["move", false], "P5 as Arma's own"] call BCT_assertEqual;
[count _points >= 3, "P5 with its bends"] call BCT_assertTrue;
[[_points param [0, []], _points param [count _points - 1, []]], [_heard select 0, _heard select -1], "P5 from end to end"] call BCT_assertEqual;
[_heard findIf { (([_points, _x] call bcombat_fnc_debug_path_left) select 0) > bcombat_debug_path_slack + 0.01 }, -1, "P5 no point of it lies off the line drawn"] call BCT_assertEqual;
[_points call _length, _heard call _length, 1, "P5 and as long"] call BCT_assertNear;
[[{ _walker distance2D (_base vectorAdd [0, 100, 0]) > 6 }, 12, 0.05] call BCT_waitUntil, "P5 he walks"] call BCT_assertTrue;
[(([_points, getPosATL _walker] call bcombat_fnc_debug_path_left) select 0) < 1.5, "P5 along the line drawn"] call BCT_assertTrue;
private _back = _base vectorAdd [-20, 100, 0];
_walker doMove _back;
[(([_walker] call _look) select 3) isEqualTo _points, "P5 the old plan goes with the old order"] call BCT_assertFalse;
[[{ (((([_walker] call _look) select 3) param [1, [0, 0, 0]]) distance2D _back) < 40 }, 5, 0.02] call BCT_waitUntil, "P5 the next plan arrives"] call BCT_assertTrue;
[[{ ((([_walker] call _look) select 3) param [0, _points select 0]) isNotEqualTo (_points select 0) }, 5, 0.02] call BCT_waitUntil, "P5 and is another"] call BCT_assertTrue;
doStop _walker;
[[{ (([_walker] call _look) select 3) isEqualTo [] }, 2, 0.02] call BCT_waitUntil, "P5 nothing is drawn after a stop"] call BCT_assertTrue;

// P6
[_turner] call bcombat_fnc_debug_watch;
[[{ vectorMagnitude velocity _turner < 0.2 }, 8, 0.05] call BCT_waitUntil, "P6 at rest"] call BCT_assertTrue;
[_turner, [_turner, (getPosATL _turner) vectorAdd [9, 0, 0]] call bcombat_fnc_hop_probe] call _hop;
sleep 0.6;
_turner doMove (_base vectorAdd [0, 165, 0]);
[[{ [_turner] call _look; !([_turner] call bcombat_fnc_hop_active) }, 8, 0.02] call BCT_waitUntil, "P6 the order ends the hop"] call BCT_assertTrue;
[[{ private _seen = [_turner] call _look; (_seen select 3) isNotEqualTo [] && { !(_seen select 2) } }, 3, 0.02] call BCT_waitUntil, "P6 the walk after it is drawn"] call BCT_assertTrue;

// P7. This machine is owner and viewer at once: the reply comes back here.
BCT_overlayRows = [];
private _replies = ["bcombat_debug_sample_reply", { BCT_overlayRows append _this }] call CBA_fnc_addEventHandler;
private _ask = {
	params ["_u"];
	BCT_overlayRows = [];
	isNil {
		["bcombat_debug_sample_request", [_u, [_u], [(_u getVariable ["bcombat_debug_path", [""]]) select 0]]] call CBA_fnc_localEvent;
	};
	[[{ BCT_overlayRows isNotEqualTo [] }, 3, 0.01] call BCT_waitUntil, "P7 a reply"] call BCT_assertTrue;
	BCT_overlayRows param [0, []]
};
bcombat_diagnostic_overlays = true;
private _first = [_turner] call _ask;
// The sample sent is [suppression, label, move, onward, routine]: the path travels beside it.
[[count _first, count (_first param [1, []])], [4, 5], format ["P7 the first reply carries the path (%1)", _first]] call BCT_assertEqual;
[(_turner getVariable ["bcombat_debug_path", ["", []]]) select [0, 2], [_first param [2, "?"], (_first param [3, []]) param [1, ["?"]]], "P7 the viewer keeps it by name"] call BCT_assertEqual;
private _second = [_turner] call _ask;
[count _second, 3, "P7 the second only names it"] call BCT_assertEqual;
[_second param [2, "?"], _first param [2, ""], "P7 by the same name"] call BCT_assertEqual;
_turner doMove (_base vectorAdd [45, 125, 0]);
[[{ private _row = [_turner] call _ask; count _row == 4 && { (_row select 2) != (_first select 2) } }, 5, 0.05] call BCT_waitUntil, "P7 a new plan is sent under a new name"] call BCT_assertTrue;
// P9: with a path, with a stale one, and with none. A machine without a screen draws nothing, but a script error would show.
isNil {
	private _sample = _turner getVariable "bcombat_debug_sample";
	private _pos = getPosATL _turner;
	{ [_turner, _pos, (_sample select 1) select 2, [_cover, "cover"], _x] call bcombat_fnc_debug_draw_move } forEach [_sample select 2, "old", ""];
	[_turner, _pos, [_walker, "attack", -1], [], ""] call bcombat_fnc_debug_draw_move;
};
doStop _turner;
[[{ (([_turner] call _ask) select 2) == "" }, 3, 0.05] call BCT_waitUntil, "P7 a stopped soldier has none"] call BCT_assertTrue;
bcombat_diagnostic_overlays = false;
private _was = _turner getVariable "bcombat_debug_sample";
[_turner] call _ask;
[_turner getVariable "bcombat_debug_sample", _was, "P7 a machine that shows no overlay keeps nothing"] call BCT_assertEqual;
["bcombat_debug_sample_reply", _replies] call CBA_fnc_removeEventHandler;

// P8
_walker removeAllEventHandlers "PathCalculated";
[_turner call _listens && { _turner in bcombat_debug_watched } && { bcombat_debug_watch_pfh >= 0 }, "P8 listening while asked"] call BCT_assertTrue;
[_turner] call bcombat_fnc_debug_unwatch;
[_turner call _listens, "P8 one soldier dropped"] call BCT_assertFalse;
[_turner] call bcombat_fnc_debug_watch;
call bcombat_fnc_debug_stop;
[[_men select { _x call _listens }, bcombat_debug_watched], [[], []], "P8 all of it goes when the overlay goes off"] call BCT_assertEqual;
bcombat_debug_watch_linger = 1000;
{ [_x] call bcombat_fnc_debug_watch } forEach [_turner, _short];
_short allowDamage true;
_short setDamage 1;
[[{ !(_short call _listens) }, 4, 0.05] call BCT_waitUntil, "P8 the dead are dropped"] call BCT_assertTrue;
bcombat_debug_watch_linger = 0.5;
[[{ bcombat_debug_watched isEqualTo [] && { bcombat_debug_watch_pfh < 0 } }, 5, 0.05] call BCT_waitUntil, "P8 it ends by itself soon after the last request"] call BCT_assertTrue;
[_men select { _x call _listens }, [], "P8 and leaves no handler"] call BCT_assertEqual;

// P9
private _line = [];
for "_i" from 0 to 10 do { _line pushBack [2 * _i, 0, 0] };
for "_i" from 1 to 5 do { _line pushBack [20, 3 * _i, 0] };
[[_line] call bcombat_fnc_debug_path_thin, [[0, 0, 0], [20, 0, 0], [20, 15, 0]], "P9 only the bend is kept"] call BCT_assertEqual;
private _zigzag = [];
for "_i" from 0 to 80 do { _zigzag pushBack [_i, 3 * (_i mod 2), 0] };
[count ([_zigzag] call bcombat_fnc_debug_path_thin), bcombat_debug_path_points, "P9 a path is never more than so many points"] call BCT_assertEqual;
[[_line, [20, 5, 0]] call bcombat_fnc_debug_path_left, [0, 10], "P9 metres left on the second leg"] call BCT_assertEqual;
private _solid = [true, [[0, 0, 0], [5, 0, 0], [5, 3, 0]]] call bcombat_fnc_debug_path_lines;
private _drawn = 0;
{ _drawn = _drawn + ((_x select 0) vectorDistance (_x select 1)) } forEach _solid;
[_drawn, 8, 0.01, "P9 bCombat's own path is drawn unbroken"] call BCT_assertNear;
_drawn = 0;
{ _drawn = _drawn + ((_x select 0) vectorDistance (_x select 1)) } forEach ([false, [[0, 0, 0], [30, 0, 0]]] call bcombat_fnc_debug_path_lines);
[_drawn > 12 && { _drawn < 20 }, format ["P9 Arma's is dashed (%1 of 30 m)", _drawn]] call BCT_assertTrue;

BCT_overlayPlans = nil;
BCT_overlayRows = nil;
bcombat_debug_watch_linger = _savedLinger;
bcombat_diagnostic_overlays = _savedDev;
[_cleanup] call BCT_cleanup;
