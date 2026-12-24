// The mission to watch run on a server, without its screen: every scene of StepAndCorner.VR/scene.sqf once, in both stances and on
// both hands, and the word to stop in the middle. What each says of itself is logged as [SCW] lines. The menu and the drawing
// (initPlayerLocal.sqf) can only be compiled here. run.py --sqm loads the mission's own mission.sqm.
//   V <scene> <options> | how it ended | turns begun, done | rounds, hits | m from the anchor at the end
if (isNil "SC_cases") then { SC_cases = [["kneel", 1], ["stand", 1], ["kneel", -1], ["stand", -1]]; };
SCW_folder = "sc_";
SC_ui = compile preprocessFileLineNumbers "sc_initPlayerLocal.sqf";
call compile preprocessFileLineNumbers "sc_scene.sqf";
SCW_modLoaded = SC_mod;
if (SC_mod) then { bcombat_degradation_distance = -1; bcombat_player_positions_until = -1; };
// "slots" is what the mission file brings: with run.py --sqm the one civilian a player takes.
["PANEL watch mod=%1 ui=%2 mission=%3 slots=%4", SC_mod, SC_ui isEqualType {}, briefingName, playableSlotsNumber civilian] call SC_log;
private _show = {
	params ["_what", "_args", "_set", ["_seconds", 25], ["_stop", false]];
	{ SCW_options set _x; } forEach _set;
	private _handle = _args spawn (missionNamespace getVariable _what);
	private _t0 = time;
	waitUntil { sleep 0.1; scriptDone _handle || { time - _t0 > _seconds } };
	if (_stop) then { call SCW_stopNow; };
	private _u = SCW_soldier;
	private _r = _u getVariable ["SCR", createHashMap];
	["V %1 %2 %3 | %4 | %5 %6 | %7 %8 | %9 | %10", _what, _args joinString "", _set apply { _x select 1 }, SCW_status, _r getOrDefault ["begun", 0], _r getOrDefault ["turns", 0], SCW_rounds, SCW_hits,
		if (count SCW_offer == 0) then { "-" } else { ((getPosASL _u) distance2D (SCW_offer get "anchor")) toFixed 2 }, currentCommand _u] call SC_log;
	call SCW_clear;
	sleep 0.5;
};
if (isNil "SC_steps") then { SC_steps = ["kneel", "stand", "prone"]; };
if (isNil "SC_kinds") then { SC_kinds = ["corner", "wall", "crate", "crateE", "jog", "house"]; };
{ ["SCW_steps", [_x], [["stopBy", "move"]], 60] call _show; ["SCW_steps", [_x], [["stopBy", "switch"]], 60] call _show; } forEach SC_steps;
{
	_x params ["_stance", "_side"];
	private _set = [["stance", _stance], ["side", _side], ["stopBy", ["move", "switch"] select (_side > 0)], ["method", "auto"], ["enemy", "quiet"], ["mode", "YELLOW"], ["who", "routine"]];
	["SCW_seating", [], _set, 60] call _show;
	{ ["SCW_fight", [_x], _set, [12, 5] select (_x in ["crate", "jog"])] call _show; } forEach SC_kinds;
	["SCW_fight", ["corner"], _set + [["mode", "RED"], ["enemy", "firing"]], 13, true] call _show;
} forEach SC_cases;
["SCW_fight", ["corner"], [["who", "arma"]], 10] call _show;
if (SC_mod) then { ["SCW_fight", ["corner"], [["who", "bcombat"]], 30] call _show; };
// "mod" is there in a build that has the corner routine (run.py --ref).
if (SC_mod && { !isNil "bcombat_fnc_corner_state" }) then {
	{ ["SCW_fight", [_x select 0], [["who", "mod"], ["stance", "kneel"], ["side", _x select 1], ["enemy", "quiet"], ["mode", "YELLOW"]], 30] call _show; } forEach [["corner", 1], ["corner", -1], ["wall", 1], ["crate", 1]];
};
call SCW_clear;
true
