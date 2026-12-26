// The corner routine and the driven step without their frame handlers (lib/corner.sqf, lib/step.sqf). All they do runs in two handlers,
// one for each on a machine, their own time limits included. If one falls silent, whoever looks after the soldier has to end it.
//   limit   When a step or a routine counts as silent: a second without a note, or by its own end, and never with a result.
//   seat, out, fire, home
//           The routine is no longer played while its task moves him: to the corner, out of it, while he fires, on the way back. The task
//           ends it about a second later. He is free: no step, no task of the routine, his fire his own, and he carries out a doMove.
//   hidden  The same while he sits at the corner, where no task runs, and ("asks") before he has gone there. Maintenance ends it.
//   order   He is given a doMove in the second of silence. The hold ends by its own rules, and the routine with it. The order stands.
//   step, stepOut
//           His step alone is no longer played, on the walk to the corner and on the way out. The routine goes on and ends the step.
//   control Left alone nothing is said of silence and he takes his turns.
//   gone    Both handlers are taken from CBA. One soldier is let go, another goes on with a handler that is set up anew, and so
//           does one whose hold begins afterwards.
//   deleted Both are taken from CBA, and the only soldier who had a routine and a step is deleted before anybody asks for him. The next
//           one's routine runs, and nothing of the first is left.
private _names = ["bcombat_degradation_distance", "bcombat_allow_grenades", "bcombat_allow_halt_cover"];
private _saved = _names apply { [_x, missionNamespace getVariable _x] };
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_grenades = false;
bcombat_allow_halt_cover = false;

// --- limit ---
private _verdicts = [];
isNil {
	{
		_x params ["_stamp", "_until", ["_result", ""]];
		_verdicts pushBack ([createHashMapFromArray [["result", _result], ["tickAt", time - _stamp], ["until", time + _until]]] call bcombat_fnc_step_silent);
	} forEach [[0, 5], [0.95, 5], [1.05, 5], [1.05, 5, "arrived"], [0, -0.95], [0, -1.05], [0, -1.05, "missed"]];
	{
		_x params ["_stamp", "_cap", ["_result", ""]];
		private _r = createHashMapFromArray [["tickAt", time - _stamp], ["hold", [[], 0, 0, 0, time + _cap]]];
		if (_result != "") then { _r set ["result", _result]; };
		_verdicts pushBack ([_r] call bcombat_fnc_corner_silent);
	} forEach [[0, 5], [0.95, 5], [1.05, 5], [1.05, 5, "hold over"], [0, -4.95], [0, -5.05], [0, -5.05, "hold over"]];
};
private _expected = [false, false, true, false, false, true, false];
[_verdicts, _expected + _expected, "limit: a second without a note, or a second past the end, never with a result"] call BCT_assertEqual;

// --- Each soldier by himself. The handlers call these by name in every frame, so a soldier can be left out of one ---
private _cases = [["seat"], ["out", "corner", -1], ["fire"], ["home"], ["hidden", "corner", -1], ["asks"], ["order"], ["step"], ["stepOut", "corner", -1], ["control"]];
private _lanes = [_cases, [3200, 5200, 0]] call compile preprocessFileLineNumbers "tests\corner_fixture.sqf";
private _all = [];
{ _all append ([_x get "u", _x get "e"] + (_x get "things")); } forEach _lanes;
{ [[_x get "u", 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _lanes;
private _ready = { params ["_who"]; [{ _who findIf { currentCommand (_x get "u") != "STOP" || { ([_x get "u"] call bcombat_fnc_step_pose) != "Middle" } } < 0 }, 14] call BCT_waitUntil };
[[_lanes] call _ready, "every soldier kneels under his STOP"] call BCT_assertTrue;

BCT_csReal = [bcombat_fnc_corner_tick, bcombat_fnc_step_tick, bcombat_fnc_corner_ahead];
// He has no room to lean and has to step out.
bcombat_fnc_corner_ahead = {
	if ((((_this select 3) getVariable ["BCT_lane", createHashMap]) getOrDefault ["label", ""]) == "stepOut") exitWith { 0 };
	_this call (BCT_csReal select 2)
};
bcombat_fnc_corner_tick = {
	private _lane = (_this get "unit") getVariable ["BCT_lane", createHashMap];
	private _when = _lane getOrDefault ["label", ""];
	if !("lostAt" in _lane) then {
		private _states = createHashMapFromArray [["seat", "seat"], ["out", "out"], ["fire", "fire"], ["home", "fix"], ["hidden", "hold"], ["asks", "ask"], ["order", "seat"]] getOrDefault [_when, ""];
		private _step = (_this get "unit") getVariable "bcombat_step";
		// Not in the frame of a new state: he is to be on his way.
		if ((_this get "state") == _states && { !(_when in ["seat", "home", "order"]) || { !isNil "_step" && { (_step get "state") == "go" } } }) then { _lane set ["lostAt", time]; };
	};
	// The others get a new handler when one is found out, and with it a fresh note. He is to be silent by himself.
	if ("lostAt" in _lane && { !(_when in ["step", "stepOut"]) }) exitWith { _this set ["tickAt", _lane get "lostAt"]; };
	_this call (BCT_csReal select 0)
};
bcombat_fnc_step_tick = {
	private _lane = (_this get "unit") getVariable ["BCT_lane", createHashMap];
	private _state = [_this get "unit"] call bcombat_fnc_corner_state;
	if !("lostAt" in _lane) then {
		private _which = (_lane getOrDefault ["label", ""]) + _state;
		if (_which == "stepOutout" || { _which == "stepseat" && { (_this get "state") == "go" } }) then { _lane set ["lostAt", time]; _lane set ["lost", _this]; };
	};
	if ((_lane getOrDefault ["lost", createHashMap]) isEqualRef _this) exitWith { _this set ["tickAt", _lane get "lostAt"]; };
	_this call (BCT_csReal select 1)
};
BCT_csLanes = _lanes;
private _eye = addMissionEventHandler ["EachFrame", {
	{
		private _lane = _x;
		private _u = _lane get "u";
		if !("record" in _lane && { "lostAt" in _lane }) then { continue };
		if ((_lane get "label") == "order" && { !("orderedAt" in _lane) } && { time - (_lane get "lostAt") > 0.4 }) then {
			_lane set ["orderedAt", time];
			_lane set ["goal", _u getRelPos [25, 180]];
			_u doMove (_lane get "goal");
		};
		private _over = if ("lost" in _lane) then { (_lane get "lost") get "result" } else { (_lane get "record") getOrDefault ["result", ""] };
		if (_over == "" || { "overAt" in _lane }) then { continue };
		_lane set ["overAt", time];
		_lane set ["over", _over];
		_lane set ["after", [isNil { _u getVariable "bcombat_corner" }, [_u] call bcombat_fnc_step_active, [_u] call bcombat_fnc_corner_down, ([_u] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_corner",
			["MOVE", "PATH", "FIREWEAPON"] select { !(_u checkAIFeature _x) }]];
	} forEach BCT_csLanes;
}];
isNil { { [_x] call BCT_cornerHold; } forEach _lanes; };
private _lostOnes = _lanes select { (_x get "label") != "control" };
[{ _lostOnes findIf { !("overAt" in _x) } < 0 }, 30, 0.05] call BCT_waitUntil;
{
	_x params ["_lane"];
	private _name = _lane get "label";
	private _took = (_lane getOrDefault ["overAt", 1e6]) - (_lane getOrDefault ["lostAt", 0]);
	private _said = format ["%1: lost at %2, over after %3 s with '%4', then %5. %6", _name, _lane getOrDefault ["lostAt", -1], _took toFixed 2, _lane getOrDefault ["over", ""], _lane getOrDefault ["after", []], [_lane] call BCT_cornerState];
	diag_log text ("[BCT_CORNER] silent: " + _said);
	// Maintenance comes round every few seconds, the task ten times a second. An order ends the hold by the hold's own rules.
	// It can pass "asks" over a few times: another who is found out in the same frame gives everyone a fresh note, which only this test undoes.
	private _most = [1.6, 1.6 + 3.5 * bcombat_features_clock] select (_name in ["hidden", "asks"]);
	[(_took > 0.9 || { _name == "order" }) && { _took < _most }, "the silence is found out in time. " + _said] call BCT_assertTrue;
	if (_name in ["step", "stepOut"]) then {
		[_lane getOrDefault ["over", ""], "fell silent", "the step alone is ended. " + _said] call BCT_assertEqual;
		[!((_lane get "record") getOrDefault ["result", ""] == "fell silent"), "and not the routine for it. " + _said] call BCT_assertTrue;
	} else {
		if (_name == "order") then { _lane set ["over", "fell silent"]; };
		[[_lane getOrDefault ["over", ""], _lane getOrDefault ["after", []]], ["fell silent", [true, false, false, false, []]], "he is free. " + _said] call BCT_assertEqual;
	};
} forEach (_lostOnes apply { [_x] });
// He stands or kneels where he was let go, and obeys.
sleep 1.5;
private _free = _lostOnes select { !((_x get "label") in ["order", "step", "stepOut"]) };
{
	private _u = _x get "u";
	_x set ["goal", _u getRelPos [25, 180]];
	_x set ["stoodAt", getPosASL _u];
	_u doMove (_x get "goal");
} forEach _free;
private _sent = _free + (_lostOnes select { (_x get "label") == "order" });
[{ _sent findIf { (_x get "u") distance2D (_x get "goal") > 19 } < 0 }, 20] call BCT_waitUntil;
{
	private _left = (_x get "u") distance2D (_x get "goal");
	[_left <= 19, format ["he carries out a doMove: %1 m left of 25. %2", _left toFixed 1, [_x] call BCT_cornerState]] call BCT_assertTrue;
} forEach _sent;
private _control = _lanes select 9;
[{ ((_control get "record") get "turns") >= 1 }, 20] call BCT_waitUntil;
[((_control get "record") get "turns") >= 1 && { ((_control get "record") getOrDefault ["result", ""]) != "fell silent" }, "control: he takes his turns. " + ([_control] call BCT_cornerState)] call BCT_assertTrue;
removeMissionEventHandler ["EachFrame", _eye];
bcombat_fnc_corner_tick = BCT_csReal select 0;
bcombat_fnc_step_tick = BCT_csReal select 1;
bcombat_fnc_corner_ahead = BCT_csReal select 2;
[_all] call BCT_cleanup;
[[{ bcombat_corners isEqualTo [] && { bcombat_steps isEqualTo [] } && { bcombat_corner_pfh == -1 } && { bcombat_step_pfh == -1 } }, 5] call BCT_waitUntil, "no routine, step or handler is left"] call BCT_assertTrue;

// --- gone ---
_lanes = [[["moved"], ["hiding", "corner", -1], ["later"]], [3200, 5200, 0]] call compile preprocessFileLineNumbers "tests\corner_fixture.sqf";
_all = [];
{ _all append ([_x get "u", _x get "e"] + (_x get "things")); } forEach _lanes;
{ [[_x get "u", 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _lanes;
[[_lanes] call _ready, "gone: every soldier kneels under his STOP"] call BCT_assertTrue;
_lanes params ["_moved", "_hiding", "_later"];
isNil { [_hiding] call BCT_cornerHold; };
[[{ ([_hiding get "u"] call bcombat_fnc_corner_state) == "hold" }, 15, 0.02] call BCT_waitUntil, "gone fixture: one sits at his corner"] call BCT_assertTrue;
// The other sets out only now, so that his task finds the silence first.
isNil { [_moved] call BCT_cornerHold; };
[[{ ([_moved get "u"] call bcombat_fnc_corner_state) == "seat" && { [_moved get "u"] call bcombat_fnc_step_active } }, 15, 0.02] call BCT_waitUntil, "gone fixture: one is on his way"] call BCT_assertTrue;
private _handlers = [];
isNil {
	_handlers = [bcombat_corner_pfh, bcombat_step_pfh];
	{ [_x] call CBA_fnc_removePerFrameHandler; } forEach _handlers;
};
private _lostAt = time;
private _both = [_moved, _hiding];
private _over = { (_x get "record") getOrDefault ["result", ""] };
[{ _both findIf { "result" in (_x get "record") } >= 0 }, 5, 0.02] call BCT_waitUntil;
private _took = time - _lostAt;
sleep 0.2;
private _said = format ["after %1 s. %2. %3", _took toFixed 2, [_moved] call BCT_cornerState, [_hiding] call BCT_cornerState];
diag_log text ("[BCT_CORNER] gone: " + _said);
// Who is found first is chance: his task or maintenance asks. The other has a new handler before he is asked about.
[_took > 0.9 && { _took < 1.6 }, "gone: found out " + _said] call BCT_assertTrue;
[(_both apply { call _over }) in [["fell silent", ""], ["", "fell silent"]], "gone: one is let go, the other goes on " + _said] call BCT_assertTrue;
private _left = [_moved, _hiding] select ("result" in (_moved get "record"));
private _turns = (_left get "record") get "turns";
[[{ ((_left get "record") get "turns") > _turns }, 25, 0.05] call BCT_waitUntil, "gone: he takes his turns. " + ([_left] call BCT_cornerState)] call BCT_assertTrue;
isNil { [_later] call BCT_cornerHold; };
[[{ ((_later get "record") get "turns") >= 1 }, 25, 0.05] call BCT_waitUntil, "gone: a routine that begins afterwards runs. " + ([_later] call BCT_cornerState)] call BCT_assertTrue;
[_all] call BCT_cleanup;
[[{ bcombat_corners isEqualTo [] && { bcombat_corner_pfh == -1 } && { bcombat_step_pfh == -1 } }, 5] call BCT_waitUntil, "gone: no routine and no handler is left"] call BCT_assertTrue;

// --- deleted ---
_lanes = [[["deleted"], ["next", "corner", -1]], [3200, 5200, 0]] call compile preprocessFileLineNumbers "tests\corner_fixture.sqf";
_all = [];
{ _all append ([_x get "u", _x get "e"] + (_x get "things")); } forEach _lanes;
{ [[_x get "u", 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _lanes;
[[_lanes] call _ready, "deleted: every soldier kneels under his STOP"] call BCT_assertTrue;
_lanes params ["_first", "_next"];
isNil { [_first] call BCT_cornerHold; };
[[{ ([_first get "u"] call bcombat_fnc_corner_state) == "seat" && { [_first get "u"] call bcombat_fnc_step_active } }, 15, 0.02] call BCT_waitUntil, "deleted fixture: he is on his way"] call BCT_assertTrue;
isNil {
	{ [_x] call CBA_fnc_removePerFrameHandler; } forEach [bcombat_corner_pfh, bcombat_step_pfh];
	deleteVehicle (_first get "u");
};
sleep 1.5;
[[count bcombat_corners, count bcombat_steps], [1, 1], "deleted fixture: nobody has asked for him"] call BCT_assertEqual;
isNil { [_next] call BCT_cornerHold; };
[[{ ((_next get "record") get "turns") >= 1 }, 25, 0.05] call BCT_waitUntil, "deleted: the next one's routine runs. " + ([_next] call BCT_cornerState)] call BCT_assertTrue;
[_all select { !isNull _x }] call BCT_cleanup;
[[{ bcombat_corners isEqualTo [] && { bcombat_steps isEqualTo [] } && { bcombat_corner_pfh == -1 } && { bcombat_step_pfh == -1 } }, 5] call BCT_waitUntil, "deleted: no routine, step or handler is left"] call BCT_assertTrue;

BCT_csReal = nil;
BCT_csLanes = nil;
{ missionNamespace setVariable _x; } forEach _saved;
bcombat_player_positions_until = -1;
