// Watching from a corner (lib/corner_watch.sqf). Each soldier holds behind a house and a second house, 17 m on, stands before the place
// where his enemy was seen. Past the end of his own a lane is open 10 to 15 degrees aside of that place.
//   W1: He is seated, looks down the lane and goes back. Nobody comes: two looks at most, no round, then he is given back. An enemy
//       who died unseen is looked for all the same.
//   W2: A man steps into the lane while he looks: he sees him, the corner becomes one against him in the same turn, and he fires.
//       That goes for the man he remembers and for one he knew nothing of.
//   W3: No look: a blank wall ahead, a sighting 40 s old, a friend in the lane, an enemy who would see him out there from the side.
//   W4: A second man of his squad does not take the same lane from the same side. Another lane, side or squad, or a man far off, is no matter.
//   W5: An order, hold fire or a PATH lock ends it in the middle of a look.
//   W6: The worth of a look: once more after an empty one, not after two, and not under heavy suppression.
//   W7: With bcombat_dev_body off nobody looks.
//   W8: An enemy whom Arma still counts as seen behind a wall is not one he sees.
//   W9: A slanting face beside the seat keeps the lean from moving him. He steps on the first try. Time to his first look.
//   W11: With bcombat_look_corner a sighting a minute old gives a lane too, and he looks. Not when a squadmate has just looked, nor after
//       three looks that showed nobody. In a hold that lasts he looks for a corner again, for a new sighting or an old one worth it.
//   W10: A single small shift after the stop shows, against a full jump or a second one.

private _saved = [bcombat_dev_body, bcombat_degradation_distance, bcombat_allow_initiative, bcombat_allow_grenades, bcombat_look_corner];
bcombat_look_corner = false;
bcombat_dev_body = true;
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_grenades = false;

private _all = [];
private _build = {
	params ["_cases"];
	private _lanes = [_cases apply { [_x select 0, "corner", _x select 1, "YELLOW", 36] }, [3200, 5200, 0]] call compile preprocessFileLineNumbers "tests\corner_fixture.sqf";
	{
		private _lane = _x;
		private _place = { [_lane get "origin", _lane get "mirror", _this select 0, _this select 1] call BCT_cornerAt };
		private _ahead = if ((_x get "label") == "blank") then { ["Land_VR_Block_01_F", ASLToATL ([0, 17] call _place), 90] } else { ["Land_VR_Block_05_F", ASLToATL ([1, 22] call _place)] };
		(_x get "things") pushBack (_ahead call BCT_cornerPut);
		_all append ([_x get "u", _x get "e"] + (_x get "things"));
	} forEach _lanes;
	{ [[_x get "u", 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _lanes;
	private _ready = [{ _lanes findIf { currentCommand (_x get "u") != "STOP" || { ([_x get "u"] call bcombat_fnc_step_pose) != "Middle" } } < 0 }, 14] call BCT_waitUntil;
	[_ready, "fixture: every soldier kneels under his STOP"] call BCT_assertTrue;
	_lanes
};
private _at = { params ["_lane", "_x1", "_y1"]; [_lane get "origin", _lane get "mirror", _x1, _y1] call BCT_cornerAt };
// The hold, with a sighting of _age seconds in his memory.
private _begin = {
	params ["_lane", ["_age", 3]];
	private _u = _lane get "u";
	private _e = _lane get "e";
	_u reveal [_e, 4];
	[_u, _e, (getPosASL _e) vectorAdd [0, 0, 1.4], time - _age, east] call bcombat_fnc_memory_note;
	[_lane] call BCT_cornerHold;
	_lane set ["looks", 0];
	_lane set ["was", ""];
};
private _state = { params ["_lane"]; ([_lane] call BCT_cornerState) + format [", kind '%1', looks %2, dry %3, tried %4", (_lane get "record") getOrDefault ["kind", ""], _lane get "looks", (_lane get "record") get "dry", count ((_lane get "record") getOrDefault ["tried", []])] };

private _cases = [["empty", 1], ["empty", -1], ["dead", 1], ["comes", 1], ["comes", -1], ["stranger", 1], ["stranger", -1],
	["blank", 1], ["old", 1], ["friend", 1], ["aside", 1], ["order", 1], ["holdFire", -1], ["path", 1]];
private _lanes = [_cases] call _build;
BCT_watchLanes = _lanes;
private _named = { private _name = _this; _lanes select { (_x get "label") == _name } };
// W9 adds the face after the offer so the same corner is judged under both rules.
private _slant = ("empty" call _named) select 0;
private _wall = ["Land_VR_Block_05_F", (_slant get "origin") vectorAdd [0, -10, 0]] call BCT_cornerPut;
_slant set ["wall", _wall];
_all pushBack _wall;
// The friend stands in the lane, and somebody he knows of looks at the corner from the side.
// A place _far m down the lane he will find, or on another bearing from the place out.
private _down = {
	params ["_lane", "_far", ["_aside", 0]];
	private _u = _lane get "u";
	private _place = (getPosASL (_lane get "e")) vectorAdd [0, 0, 1.4];
	private _lanes = [_u, getPosASL _u, _place] call bcombat_fnc_corner_lanes;
	private _index = _lanes findIf { ([_u, getPosASL _u, _x] call bcombat_fnc_corner_offer) select 1 == "" };
	[_index >= 0, "fixture: there is a lane"] call BCT_assertTrue;
	private _out = [_lane, 0.3, -1.3] call _at;
	private _to = _out getPos [_far, (_out getDir (_lanes select (_index max 0))) + _aside];
	_to set [2, getTerrainHeightASL _to];
	_to
};
{
	private _to = [_x, 10] call _down;
	private _mate = (group (_x get "u")) createUnit ["B_Soldier_F", ASLToATL _to, [], 0, "NONE"];
	_mate setPosASL _to;
	_mate allowDamage false;
	_mate disableAI "ALL";
	_all pushBack _mate;
} forEach ("friend" call _named);
{
	private _to = [_x, 8, 50] call _down;
	private _other = [east, ASLToATL _to] call BCT_spawnUnit;
	_other allowDamage false;
	_other disableAI "ALL";
	_other setPosASL _to;
	(group _other) setCombatMode "BLUE";
	_x set ["other", _other];
	_all pushBack _other;
} forEach ("aside" call _named);
{
	private _new = [east, ASLToATL ([_x, 1, 46] call _at)] call BCT_spawnUnit;
	_new allowDamage false;
	{ _new disableAI _x; } forEach ["MOVE", "PATH", "TARGET", "AUTOTARGET", "FSM"];
	(group _new) setCombatMode "BLUE";
	_new setPosASL ([_x, 1, 46] call _at);
	_new setVariable ["BCT_lane", _x];
	_new addEventHandler ["HitPart", { private _lane = ((_this select 0) select 0) getVariable "BCT_lane"; _lane set ["hits", (_lane get "hits") + 1]; }];
	_x set ["new", _new];
	_all pushBack _new;
} forEach ("stranger" call _named);
sleep 1;

// What happens in each look, frame by frame.
private _acts = createHashMapFromArray [
	["comes", { params ["_lane", "_to"]; (_lane get "e") setPosASL _to; }],
	["stranger", { params ["_lane", "_to"]; (_lane get "new") setPosASL _to; }],
	["order", { params ["_lane"]; private _u = _lane get "u"; _u doMove (_u getRelPos [25, 180]); }],
	["holdFire", { params ["_lane"]; (group (_lane get "u")) setCombatMode "BLUE"; }],
	["path", { params ["_lane"]; (_lane get "u") disableAI "PATH"; }]
];
private _eye = [{
	params ["_args"];
	_args params ["_acts", "_at"];
	{
		private _lane = _x;
		if !("record" in _lane) then { continue };
		private _r = _lane get "record";
		private _now = _r get "state";
		// A blind holder can leave watch in the frame he wins the lane. The point is set at the win and stays with him.
		if ("laneAt" in _r && { !("won" in _lane) }) then { _lane set ["won", time]; };
		if ("wall" in _lane && { _now == "seat" } && { !("before" in _lane) }) then {
			// The new face is 1.25 m off the spot, 30 degrees in to his left. Its end stays inside the edge.
			_lane set ["before", [_r, _lane get "u", _r get "laneAt"] call bcombat_fnc_corner_lean_free_now];
			private _anchor = (_r get "offer") get "anchor";
			private _dir = (_anchor getDir (_r get "laneAt")) - 30;
			private _centre = (_anchor getPos [5 + 1.25, _dir]) getPos [2.1, _dir - 90];
			_centre set [2, 0];
			(_lane get "wall") setDir _dir;
			(_lane get "wall") setPosATL _centre;
		};
		if ("wall" in _lane && { _now == "hold" } && { !("room" in _lane) }) then {
			private _check = [_r, _lane get "u", _r get "laneAt"];
			bcombat_dev_body = false;
			private _old = _check call bcombat_fnc_corner_lean_free_now;
			bcombat_dev_body = true;
			_lane set ["room", [(_r get "offer") get "lean", _old, _check call bcombat_fnc_corner_lean_free_now]];
		};
		if (_now == "out" && { !("first" in _lane) }) then { _lane set ["first", _r get "method"]; };
		if (_now == "look" && { (_lane get "was") != "look" }) then {
			if ((_lane get "looks") == 0 && { "won" in _lane }) then { _lane set ["elapsed", time - (_lane get "won")]; };
			_lane set ["looks", (_lane get "looks") + 1];
			_lane set ["lookAt", time];
			_lane set ["turned", abs ([getDir (_lane get "u"), (_lane get "u") getDir (_r get "laneAt")] call bcombat_fnc_step_angle)];
		};
		if (_now == "look" && { (_lane get "label") in _acts } && { !("actAt" in _lane) } && { time - (_lane get "lookAt") > 0.7 }) then {
			_lane set ["actAt", time];
			_lane set ["turnsThen", _r get "turns"];
			[_lane, [_lane, 6.6, 24] call _at] call (_acts get (_lane get "label"));
		};
		if ("actAt" in _lane && { (_lane get "was") == "look" } && { _now == "fire" }) then {
			_lane set ["met", [time - (_lane get "actAt"), _r get "kind", _r get "for", _r get "turns"]];
		};
		if ("actAt" in _lane && { !("left" in _lane) } && { !(_now in ["look", "out", "fire"]) }) then { _lane set ["left", [time - (_lane get "actAt"), _now, _r getOrDefault ["result", ""], _r getOrDefault ["last", ""]]]; };
		_lane set ["was", _now];
	} forEach BCT_watchLanes;
}, 0, [_acts, _at]] call CBA_fnc_addPerFrameHandler;

isNil {
	{
		if ((_x get "label") == "dead") then { (_x get "u") reveal [_x get "e", 4]; (_x get "e") allowDamage true; (_x get "e") setDamage 1; };
		if ((_x get "label") == "aside") then { (_x get "u") reveal [_x get "other", 4]; };
		[_x, [3, 40] select ((_x get "label") == "old")] call _begin;
	} forEach _lanes;
};
[{ _lanes findIf { !("result" in (_x get "record")) && { (_x get "label") in ["empty", "dead", "comes", "stranger"] } } < 0 }, 34] call BCT_waitUntil;
{ diag_log text ("[BCT_CORNER] watch: " + ([_x] call _state) + str [_x getOrDefault ["turned", -1], _x getOrDefault ["met", []], _x getOrDefault ["left", []]]); } forEach _lanes;

{
	private _text = "W1 " + ([_x] call _state);
	private _looks = _x get "looks";
	[_looks >= 1 && { _looks <= 2 }, "one look or two. " + _text] call BCT_assertTrue;
	[(_x get "rounds") == 0, "no round. " + _text] call BCT_assertTrue;
	[(_x getOrDefault ["turned", 99]) < 15, format ["he faces the lane, %1 degrees off. ", _x getOrDefault ["turned", 99]] + _text] call BCT_assertTrue;
	[!("laneAt" in (_x get "record")) && { !([_x get "u"] call bcombat_fnc_corner_seated) }, "he is given back. " + _text] call BCT_assertTrue;
} forEach (("empty" call _named) + ("dead" call _named));
[_slant getOrDefault ["before", false], "W9 Body on allows the lean with room"] call BCT_assertTrue;
[_slant getOrDefault ["room", []], [true, true, false], "W9 the offer and Body off allow the lean, Body on sees the slant"] call BCT_assertEqual;
[_slant getOrDefault ["first", ""], "step", "W9 a step on the first start"] call BCT_assertEqual;
// An occasional second stride to correct his landing takes longer. Check the two lanes against the same town distribution.
private _times = ("empty" call _named) apply { _x getOrDefault ["elapsed", -1] };
diag_log text format ["[BCT_CORNER] first looks in the empty lanes after %1 s", _times];
[selectMin _times > 0 && { selectMax _times < 6.16 }, format ["W9 both first looks before the town upper quartile, took %1 s", _times]] call BCT_assertTrue;
[((_times select 0) + (_times select 1)) / 2 < 4.56, format ["W9 already kneeling, median before the town median, took %1 s", _times]] call BCT_assertTrue;
{
	private _who = _x get (["e", "new"] select ((_x get "label") == "stranger"));
	private _text = "W2 " + ([_x] call _state) + str (_x getOrDefault ["met", []]);
	(_x getOrDefault ["met", [99, "", objNull, -1]]) params ["_after", "_kind", "_for", "_turns"];
	[_after < 3 && { _kind == "fight" } && { _for == _who } && { _turns == (_x getOrDefault ["turnsThen", -2]) }, "he sees him, and the corner is his in the same turn. " + _text] call BCT_assertTrue;
	[(_x get "rounds") >= 1, "he fires. " + _text] call BCT_assertTrue;
} forEach (("comes" call _named) + ("stranger" call _named));
// Whether a man at 26 m is hit within a turn or three is not his alone to say.
private _met = ("comes" call _named) + ("stranger" call _named);
[{ (_x get "hits") >= 1 } count _met >= 2, "W2 half of them at least hit him. " + str (_met apply { [_x] call _state })] call BCT_assertTrue;
{
	[(_x get "looks") == 0, "W3 no look. " + ([_x] call _state)] call BCT_assertTrue;
} forEach (("blank" call _named) + ("old" call _named) + ("friend" call _named) + ("aside" call _named));
{
	(_x getOrDefault ["left", [99, "", "", ""]]) params ["_after", "", "_result", "_last"];
	[_after < 0.5 && { _result != "" || { _last != "" } }, format ["W5 it ends at once (%1). ", _x getOrDefault ["left", []]] + ([_x] call _state)] call BCT_assertTrue;
} forEach (("order" call _named) + ("holdFire" call _named) + ("path" call _named));

// --- W4 ---
private _u = _lanes select 0 get "u";
private _place = (getPosASL (_lanes select 0 get "e")) vectorAdd [0, 0, 1.4];
diag_log text format ["[BCT_CORNER] watch: ms for the lanes past his edge %1, for the corner against one %2",
	((diag_codePerformance [{ params ["_u", "_place"]; [_u, getPosASL _u, _place] call bcombat_fnc_corner_lanes }, [_u, _place], 200]) select 0) toFixed 2,
	((diag_codePerformance [{ params ["_u", "_place"]; [_u, getPosASL _u, _place] call bcombat_fnc_corner_offer }, [_u, _place], 200]) select 0) toFixed 2];
private _mate = (group _u) createUnit ["B_Soldier_F", getPosATL _u, [], 0, "NONE"];
_all pushBack _mate;
private _taken = {
	params ["_side", "_far", "_turn", ["_state", "hold"], ["_who", _mate]];
	private _is = false;
	isNil {
		private _was = bcombat_corners;
		private _record = _who getVariable "bcombat_corner";
		private _here = getPosASL _u;
		private _r = createHashMapFromArray [["unit", _who], ["state", _state], ["offer", createHashMapFromArray [["side", _side], ["anchor", _here vectorAdd [_far, 0, 0]]]], ["laneAt", (_here vectorAdd [_far, 0, 0]) getPos [21, _turn]]];
		bcombat_corners = [_r];
		_who setVariable ["bcombat_corner", _r];
		_is = [_u, createHashMapFromArray [["side", "R"], ["anchor", _here]], _here getPos [21, 0]] call bcombat_fnc_corner_lane_taken;
		_who setVariable ["bcombat_corner", _record];
		bcombat_corners = _was;
	};
	_is
};
[[["R", 4, 10] call _taken, ["L", 4, 10] call _taken, ["R", 14, 10] call _taken, ["R", 4, 30] call _taken, ["R", 4, 10, "watch"] call _taken, ["R", 4, 10, "hold", _lanes select 1 get "u"] call _taken],
	[true, false, false, false, false, false], "W4 the same lane, the other side, far off, another lane, not there yet, another squad"] call BCT_assertEqual;

// --- W6 ---
private _worth = { params ["_level", "_age", "_dry", "_lean"]; ([createHashMapFromArray [["kind", "watch"], ["dry", _dry], ["current", true], ["offer", createHashMapFromArray [["side", "R"], ["lean", _lean]]]], _u, [0, 0, 0], _age] call bcombat_fnc_corner_weigh) select 0 };
private _was = [_u getVariable ["bcombat_suppression_level", 0], _u getVariable ["bcombat_disposition", 0.5]];
private _got = [];
isNil {
	_got = [[0, 0, 0, true] call _worth, [0, 29, 0, true] call _worth, [0, 0, 1, false] call _worth, [0, 0, 2, false] call _worth];
	_u setVariable ["bcombat_suppression_level", 60];
	_got pushBack ([60, 0, 0, true] call _worth);
	_u setVariable ["bcombat_suppression_level", _was select 0];
};
[_got, ["lean", "lean", "step", "wait", "wait"], "W6 at first, on a sighting 29 s old, after one empty look, after two, under heavy fire"] call BCT_assertEqual;

// --- W10: at 0.2 s between jumps the full wait is 0.30 s. The last shift came 0.20 s after the stop. ---
isNil {
	private _step = createHashMapFromArray [["stopBy", "move"], ["interval", 0.2], ["restJumps", 4], ["jumps", 5], ["jump", 0.015],
		["restAt", time - 0.32], ["stillAt", time - 0.12]];
	private _rested = { [_step, 0.91] call bcombat_fnc_step_rested };
	bcombat_dev_body = false;
	[call _rested, "W10 Body off waits the full time again"] call BCT_assertFalse;
	bcombat_dev_body = true;
	[call _rested, "W10 one small shift has settled"] call BCT_assertTrue;
	_step set ["restAt", time - 0.28];
	[call _rested, "W10 wait for the stop"] call BCT_assertFalse;
	_step set ["restAt", time - 0.32];
	_step set ["stillAt", time - 0.02];
	[call _rested, "W10 the last shift still needs its margin"] call BCT_assertFalse;
	_step set ["stillAt", time - 0.12];
	_step set ["jump", 0.15];
	[call _rested, "W10 a full jump restarts the wait"] call BCT_assertFalse;
	_step set ["jump", 0.015];
	_step set ["jumps", 6];
	[call _rested, "W10 still moving"] call BCT_assertFalse;
};
[_all select { !isNull _x }] call BCT_cleanup;

// --- W8 ---
_all = [];
private _site = [3200, 7000, 0];
private _eyeMan = [west, _site] call BCT_spawnUnit;
private _far = [east, _site vectorAdd [0, 85, 0]] call BCT_spawnUnit;
_all append [_eyeMan, _far];
// The edge of a house 0.4 m to his left. A step behind it Arma does not test his sight again at once.
_all pushBack (["Land_VR_Block_05_F", _site vectorAdd [-2.9, 7, 0]] call BCT_cornerPut);
_eyeMan setPosATL _site;
{ _x allowDamage false; } forEach [_eyeMan, _far];
{ private _man = _x; { _man disableAI _x; } forEach ["MOVE", "PATH", "COVER", "AUTOCOMBAT"]; (group _man) setCombatMode "BLUE"; _man setUnitPos "UP"; } forEach [_eyeMan, _far];
_far setDir 0;
_eyeMan setDir 0;
_eyeMan reveal [_far, 4];
private _since = time;
[[{ ([_eyeMan, _since] call bcombat_fnc_corner_watch_sees) == _far }, 25, 0.1] call BCT_waitUntil, "W8 he sees him in the open"] call BCT_assertTrue;
// Where the next test falls due just then he tries again.
private _stale = [];
for "_i" from 1 to 10 do {
	_eyeMan setPosATL (_site vectorAdd [-0.9, 0, 0]);
	sleep 0.3;
	_since = time;
	sleep 0.5;
	_stale = [((_eyeMan targetKnowledge _far) select 2) > _since, isNull ([_eyeMan, _since] call bcombat_fnc_corner_watch_sees)];
	if (_stale select 0) exitWith {};
	_eyeMan setPosATL _site;
	_since = time;
	[{ ([_eyeMan, _since] call bcombat_fnc_corner_watch_sees) == _far }, 25, 0.1] call BCT_waitUntil;
};
[_stale, [true, true], "W8 behind the wall Arma still dates his sight, and he does not see him"] call BCT_assertEqual;
[_all select { !isNull _x }] call BCT_cleanup;

// --- W7 ---
_all = [];
_lanes = [[["empty", 1], ["empty", -1]]] call _build;
BCT_watchLanes = _lanes;
isNil { { [_x] call _begin; } forEach _lanes; };
bcombat_dev_body = false;
sleep 12;
{ [(_x get "looks") == 0 && { !("laneAt" in (_x get "record")) }, "W7 off. " + ([_x] call _state)] call BCT_assertTrue; } forEach _lanes;
[_all select { !isNull _x }] call BCT_cleanup;
bcombat_dev_body = true;

// --- W11 ---
_all = [];
bcombat_look_corner = true;
_lanes = [[["empty", 1], ["empty", -1], ["late", 1], ["mate", 1], ["spent", 1], ["back", 1]]] call _build;
BCT_watchLanes = _lanes;
private _eyes = { params ["_lane", "_view", "_look"]; (group (_lane get "u")) setVariable ["bcombat_squad_eyes", [time - _view, time - _look]]; };
private _kept = { ((((_this get "u") getVariable "bcombat_owner") get "cover")) };
isNil {
	{
		switch (_x get "label") do {
			case "late": { [_x, 150] call _begin; };
			// His hold began with nothing to look for, and his routine is over.
			case "back": {
				[_x, 80] call _begin;
				[(_x get "u") getVariable "bcombat_corner", "no corner"] call bcombat_fnc_corner_end;
			};
			default { [_x, 60] call _begin; };
		};
	} forEach _lanes;
	[("mate" call _named) select 0, 60, 5] call _eyes;
	((("spent" call _named) select 0) call _kept) set ["empties", [3, time - 50]];
	private _back = ("back" call _named) select 0;
	private _u = _back get "u";
	private _has = { !isNil { _u getVariable "bcombat_corner" } };
	private _got = [];
	[_u] call bcombat_fnc_corner_return;
	_got pushBack (call _has);
	(_back call _kept) set ["cornerAt", time - 61];
	bcombat_look_corner = false;
	[_u] call bcombat_fnc_corner_return;
	_got pushBack (call _has);
	bcombat_look_corner = true;
	[_back, 60, 5] call _eyes;
	[_u] call bcombat_fnc_corner_return;
	_got pushBack (call _has);
	[_back, 60, 60] call _eyes;
	[_u] call bcombat_fnc_corner_return;
	_got pushBack (call _has);
	[_got, [false, false, false, true], "W11 back to the routine: not within a minute, not with the part off, not when a mate has just looked, then he does"] call BCT_assertEqual;
	[time - ([_u, "cornerAt", 0] call bcombat_fnc_cover_field) < 1, "W11 and the minute begins again"] call BCT_assertTrue;
	_back set ["record", _u getVariable ["bcombat_corner", createHashMap]];
};
[{ _lanes findIf { (_x get "looks") == 0 && { (_x get "label") in ["empty", "back"] } } < 0 }, 20] call BCT_waitUntil;
sleep 6;
{ diag_log text ("[BCT_CORNER] watch on memory: " + ([_x] call _state) + str [_x getOrDefault ["turned", -1], ((_x call _kept) getOrDefault ["empties", []])]); } forEach _lanes;
{
	[(_x get "looks") == 1 && { (_x get "rounds") == 0 }, "W11 one look at where he was a while ago. " + ([_x] call _state)] call BCT_assertTrue;
	[((_x call _kept) getOrDefault ["empties", [0]]) select 0, 1, "W11 it counts as one that showed nobody. " + ([_x] call _state)] call BCT_assertEqual;
} forEach (("empty" call _named) + ("back" call _named));
{ [(_x get "looks") == 0, "W11 no look. " + ([_x] call _state)] call BCT_assertTrue; } forEach (("late" call _named) + ("mate" call _named) + ("spent" call _named));
[_eye] call CBA_fnc_removePerFrameHandler;
[_all select { !isNull _x }] call BCT_cleanup;

_saved params ["_dev", "_detail", "_initiative", "_grenades", "_lookCorner"];
bcombat_look_corner = _lookCorner;
bcombat_dev_body = _dev;
bcombat_degradation_distance = _detail;
bcombat_allow_initiative = _initiative;
bcombat_allow_grenades = _grenades;
bcombat_player_positions_until = -1;
