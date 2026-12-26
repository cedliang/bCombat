// The routine a soldier is in, as the developer overlay shows it (lib/debug.sqf, bcombat_fnc_routine_register). The test
// server has no screen, so this checks what a routine reports on the soldier's machine and what a viewer is sent.
//   R1  a soldier in no routine reports none, and the sample says so
//   R2  a routine registered here claims its soldier only: name, step and places come back, in the sample and to a viewer
//   R3  registering a name again replaces it, and the first routine that claims a soldier is the one shown
//   R4  the corner routine: nothing while he looks for a corner or another task has him, its state and both places otherwise
//   R5  the look on a squadmate's sighting: only during the fire task, only with the dev feature Cover on
//   R6  the drawing code runs, with places and without
private _savedDev = bcombat_diagnostic_overlays;
private _savedCover = bcombat_dev_cover;
private _savedRoutines = +bcombat_routines;
bcombat_diagnostic_overlays = false;

private _at = [6710, 1712, 0];
private _u = [west, _at] call BCT_spawnUnit;
private _other = [west, _at vectorAdd [0, 20, 0]] call BCT_spawnUnit;
{ _x allowDamage false; (group _x) setBehaviour "AWARE"; (group _x) setCombatMode "BLUE"; } forEach [_u, _other];
{ [[_x] call BCT_waitUnitInit, "init"] call BCT_assertTrue; } forEach [_u, _other];

// R1
[[_u] call bcombat_fnc_routine_of, [], "R1 no routine"] call BCT_assertEqual;
[([_u] call bcombat_fnc_debug_unit_sample) param [5, "missing"], [], "R1 the sample carries an empty routine"] call BCT_assertEqual;

// R2
private _place = _at vectorAdd [3, 0, 0];
BCT_orUnit = _u;
BCT_orPlace = _place;
["test routine", { params ["_unit"]; if (_unit != BCT_orUnit) exitWith { [] }; ["second step", [[BCT_orPlace, "there"]]] }] call bcombat_fnc_routine_register;
private _want = ["test routine", "second step", [[_place, "there"]]];
[[_u] call bcombat_fnc_routine_of, _want, "R2 the routine claims its soldier"] call BCT_assertEqual;
[[_other] call bcombat_fnc_routine_of, [], "R2 and nobody else"] call BCT_assertEqual;
[([_u] call bcombat_fnc_debug_unit_sample) param [5, "missing"], _want, "R2 the sample carries it"] call BCT_assertEqual;
// This machine is owner and viewer at once: the reply comes back here.
BCT_orRows = [];
private _replies = ["bcombat_debug_sample_reply", { BCT_orRows append _this }] call CBA_fnc_addEventHandler;
bcombat_diagnostic_overlays = true;
isNil { ["bcombat_debug_sample_request", [_u, [_u, _other], ["", ""]]] call CBA_fnc_localEvent; };
[[{ count BCT_orRows >= 2 }, 3, 0.01] call BCT_waitUntil, "R2 a reply for both"] call BCT_assertTrue;
{
	_x params ["_who", "_sample"];
	[_sample param [4, "missing"], [[], _want] select (_who == _u), format ["R2 what a viewer is sent for %1", ["the other", "the soldier"] select (_who == _u)]] call BCT_assertEqual;
} forEach BCT_orRows;
[((_u getVariable ["bcombat_debug_sample", [0, []]]) select 1) param [4, "missing"], _want, "R2 and what the viewer keeps to draw"] call BCT_assertEqual;
bcombat_diagnostic_overlays = false;
["bcombat_debug_sample_reply", _replies] call CBA_fnc_removeEventHandler;

// R3
private _count = count bcombat_routines;
["test routine", { params ["_unit"]; if (_unit != BCT_orUnit) exitWith { [] }; ["third step"] }] call bcombat_fnc_routine_register;
[count bcombat_routines, _count, "R3 the same name is one routine"] call BCT_assertEqual;
[[_u] call bcombat_fnc_routine_of, ["test routine", "third step", []], "R3 the newer function answers, places may be left out"] call BCT_assertEqual;
bcombat_routines = +_savedRoutines;
[[_u] call bcombat_fnc_routine_of, [], "R3 gone with its registration"] call BCT_assertEqual;

// R4. The record is put on him by hand: the routine's own tests run it. No frame handler knows this record.
[bcombat_routines findIf { (_x select 0) == "corner" } >= 0, "R4 the corner routine is registered"] call BCT_assertTrue;
private _anchor = AGLToASL (_at vectorAdd [1, 0, 0]);
private _out = AGLToASL (_at vectorAdd [1, 1.2, 0]);
private _record = createHashMapFromArray [["unit", _u], ["state", "ask"], ["down", false], ["offer", createHashMap]];
isNil {
	_u setVariable ["bcombat_corner", _record];
	private _seen = [];
	{
		_record set ["state", _x];
		_seen pushBack ([_u] call bcombat_fnc_routine_of);
	} forEach ["ask", "away", "watch"];
	_record set ["offer", createHashMapFromArray [["anchor", _anchor], ["out", _out], ["side", "R"]]];
	{
		_record set ["state", _x];
		_seen pushBack ([_u] call bcombat_fnc_routine_of);
	} forEach ["hold", "out", "fire"];
	_u setVariable ["bcombat_corner", nil];
	BCT_orSeen = _seen;
};
private _places = [[ASLToAGL _anchor, "corner"], [ASLToAGL _out, "out"]];
[BCT_orSeen select [0, 3], [[], [], ["corner", "watch", []]], "R4 none while he looks or is away, the state without places before an offer"] call BCT_assertEqual;
[BCT_orSeen select [3, 3], ["hold", "out", "fire"] apply { ["corner", _x, _places] }, "R4 the state and both places"] call BCT_assertEqual;
[[_u] call bcombat_fnc_routine_of, [], "R4 none without the record"] call BCT_assertEqual;

// R5. The fire state is put on him by hand as well.
[bcombat_routines findIf { (_x select 0) == "look on a report" } >= 0, "R5 the look is registered"] call BCT_assertTrue;
private _point = AGLToASL (_at vectorAdd [0, 150, 1]);
// A task counts while its script runs.
BCT_orScript = [] spawn { sleep 20; };
isNil {
	private _was = _u getVariable "bcombat_fire_state";
	private _task = _u getVariable "bcombat_task";
	private _seen = [];
	_u setVariable ["bcombat_fire_state", createHashMapFromArray [["enemy", objNull], ["opening", ["Up", "Middle", _point, "", time]]]];
	bcombat_dev_cover = true;
	_seen pushBack ([_u] call bcombat_fnc_routine_of);
	_u setVariable ["bcombat_task", [BCT_orScript, "bcombat_fnc_task_fire", bcombat_task_prio_return_fire, []]];
	_seen pushBack ([_u] call bcombat_fnc_routine_of);
	bcombat_dev_cover = false;
	_seen pushBack ([_u] call bcombat_fnc_routine_of);
	bcombat_dev_cover = true;
	// An ordinary opening has no sighting behind it.
	_u setVariable ["bcombat_fire_state", createHashMapFromArray [["enemy", objNull], ["opening", ["Up", "Middle", _point]]]];
	_seen pushBack ([_u] call bcombat_fnc_routine_of);
	_u setVariable ["bcombat_fire_state", _was];
	_u setVariable ["bcombat_task", _task];
	BCT_orSeen = _seen;
};
terminate BCT_orScript;
BCT_orScript = nil;
[BCT_orSeen, [[], ["look on a report", "rising", [[ASLToAGL _point, "reported"]]], [], []], "R5 only during the fire task, with Cover on, on a sighting"] call BCT_assertEqual;

// R6. A machine without a screen draws nothing, but a script error would show.
isNil {
	private _pos = ASLToAGL getPosASL _u;
	[_pos, ["corner", "out", _places]] call bcombat_fnc_debug_draw_routine;
	[_pos, ["corner", "watch", []]] call bcombat_fnc_debug_draw_routine;
	[_pos, ["look on a report", "rising"]] call bcombat_fnc_debug_draw_routine;
};

BCT_orUnit = nil;
BCT_orPlace = nil;
BCT_orRows = nil;
BCT_orSeen = nil;
bcombat_routines = _savedRoutines;
bcombat_dev_cover = _savedCover;
bcombat_diagnostic_overlays = _savedDev;
[[_u, _other]] call BCT_cleanup;
