// A direct hop whose per-frame handler is lost in mid-run. All the hop does runs in that handler, its own time limit
// included, so the cover task that waits for it has to end it: MOVE and the soldier's speed come back.
//   run     The handler is taken away while he runs, upright and crouched. Not before the limit and at it he is free, the
//           log says that the hop fell silent, his cover move goes on and ends, and he obeys a doMove.
//   brake   The same once he has begun to brake, on one knee after an upright run and crouched.
//   order   A doMove given meanwhile is not taken for bCombat's: the move is given up and he follows it.
//   control Left alone the handler ends the hop, well before the limit, and nothing is said of silence.
//   limit   When the task counts a hop as silent, at the edge and with a deadline that has been moved.

private _names = ["bcombat_degradation_distance", "bcombat_player_positions_until", "bcombat_allow_smoke_grenades", "bcombat_allow_driven_movement", "bcombat_allowed_sides"];
private _saved = _names apply { [_x, missionNamespace getVariable _x] };
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
bcombat_allow_driven_movement = true;
bcombat_allowed_sides = [west];

// Seconds of mission time from the deadline to the limit: the longest settle and the margin.
private _after = { params ["_hop"]; 1 + ([0.75, 2] select ("kneels" in _hop)) };

// ============================================================================
// limit
// ============================================================================
private _verdicts = [];
isNil {
	private _hop = createHashMapFromArray [["result", ""], ["deadline", time - 1.7]];
	private _ask = { _verdicts pushBack ([_hop] call bcombat_fnc_hop_silent) };
	if (isNil "bcombat_fnc_hop_silent") exitWith {};
	call _ask;
	_hop set ["deadline", time - 1.8];
	call _ask;
	_hop set ["kneels", true];
	call _ask;
	_hop set ["deadline", time - 3.05];
	call _ask;
	_hop set ["result", "arrived"];
	call _ask;
};
[_verdicts, [false, true, false, true, false], "limit: 1.75 s after the deadline, 3 s where he kneels, never with a result"] call BCT_assertEqual;

// ============================================================================
// The runs, side by side
// ============================================================================
private _cleanup = [];
private _runs = [];
{
	_x params ["_label", "_crouched", "_when"];
	private _base = [7340 + 14 * _forEachIndex, 4375, 0];
	// A leader who stays gives him a place to come back to, so that he holds his cover.
	private _leader = [west, _base vectorAdd [0, -8, 0]] call BCT_spawnUnit;
	private _u = (group _leader) createUnit ["B_Soldier_F", _base, [], 0, "CAN_COLLIDE"];
	_u setDir 0;
	(group _u) setBehaviour "AWARE";
	(group _u) setCombatMode "BLUE";
	if (_crouched) then { _u setUnitPos "MIDDLE"; };
	// So that he does not walk to his place in the formation before he is sent.
	{ _x disableAI "PATH"; _x allowDamage false; _x allowFleeing 0; } forEach [_leader, _u];
	_cleanup append [_leader, _u];
	_runs pushBack createHashMapFromArray [["label", _label], ["unit", _u], ["crouched", _crouched], ["when", _when]];
} forEach [
	["run, upright", false, "run"], ["run, crouched", true, "run"], ["brake, upright", false, "brake"], ["brake, crouched", true, "brake"],
	["order", false, "order"], ["control", false, ""]
];
{ [[_x, 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _cleanup;
sleep 1;
BCT_hsRuns = _runs;
{
	private _u = _x get "unit";
	_u setVariable ["bcombat_owner_log", []];
	_u setVariable ["bcombat_move_to_cover_checktime", time + 90];
	_u enableAI "PATH";
	private _goal = (getPosATL _u) vectorAdd [0, 8, 0];
	_x set ["order", _goal vectorAdd [0, -40, 0]];
	// Out of an idle animation, so that the upright ones run at once and upright.
	if !(_x get "crouched") then { _u switchMove "AmovPercMstpSrasWrflDnon"; };
	[[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 2, createHashMap], objNull, "incoming fire"]] call bcombat_fnc_task_set, format ["%1: the cover task starts", _x get "label"]] call BCT_assertTrue;
} forEach _runs;

// Takes the handlers away and notes, frame by frame, when each man is free again. Not a CBA handler: those are what is lost.
private _eh = addMissionEventHandler ["EachFrame", {
	{
		private _rec = _x;
		private _u = _rec get "unit";
		if !("hop" in _rec) then {
			private _hop = _u getVariable "bcombat_hop";
			if (!isNil "_hop") then { _rec set ["hop", _hop]; };
		};
		if ("hop" in _rec) then {
			private _hop = _rec get "hop";
			private _when = _rec get "when";
			if (!("lost" in _rec) && { _when != "" } && { (_hop get "result") == "" } && {
				if (_when == "brake") exitWith { (_hop get "braking") != "" };
				(_hop get "runAt") >= 0 && { time - (_hop get "runAt") >= 0.3 } && { (_hop get "braking") == "" }
			}) then {
				[_hop get "pfh"] call CBA_fnc_removePerFrameHandler;
				_rec set ["lost", [time, _hop get "move", (_u distance2D (_hop get "dest")) toFixed 1, "kneels" in _hop]];
			};
			if (_when == "order" && { "lost" in _rec } && { !("ordered" in _rec) } && { time - ((_rec get "lost") select 0) > 1 }) then {
				_rec set ["ordered", time];
				_rec set ["from", _u distance2D (_rec get "order")];
				_u doMove (_rec get "order");
			};
			if (!("free" in _rec) && { !(_u getVariable ["bcombat_hop", createHashMap] isEqualRef _hop) }) then {
				_rec set ["free", time];
				_rec set ["state", [_u checkAIFeature "MOVE", isNil { _u getVariable "bcombat_hop_ai_state" }]];
				_rec set ["where", (_u distance2D (_hop get "dest")) toFixed 1];
			};
		};
	} forEach BCT_hsRuns;
}];
// The longest limit is about 10 s after the start.
[{ (_runs findIf { !("free" in _x) }) < 0 }, 16, 0.1] call BCT_waitUntil;
[{ (_runs findIf { [_x get "unit"] call bcombat_fnc_cover_moving }) < 0 }, 12, 0.1] call BCT_waitUntil;
removeMissionEventHandler ["EachFrame", _eh];

private _log = { params ["_u"]; ([_u] call BCT_ownerEntries) apply { [(_x select 0) toFixed 2, _x select 2, _x select 4, _x select 5] } };
{
	private _u = _x get "unit";
	private _label = _x get "label";
	private _when = _x get "when";
	private _hop = _x getOrDefault ["hop", createHashMap];
	private _entries = [_u] call _log;
	private _limit = (_hop getOrDefault ["deadline", 0]) + ([_hop] call _after);
	private _late = (_x getOrDefault ["free", 1e6]) - _limit;
	diag_log text format ["[BCOMBAT_TEST] INFO test_hop_silent_handler %1: lost=%2 free %3 s after the limit, %4 m from the spot, hop took %5 s, result=%6 log=%7", _label, _x getOrDefault ["lost", []],
		_late toFixed 2, _x getOrDefault ["where", "?"], ((_x getOrDefault ["free", 1e6]) - (_hop getOrDefault ["start", 0])) toFixed 2, _hop getOrDefault ["result", "no hop"], _entries];
	private _noted = _entries findIf { (_x select 2) == "none" && { "fell silent" in (_x select 3) } } >= 0;
	private _task = [_u] call bcombat_fnc_cover_moving;
	if (_when == "") then {
		[_hop getOrDefault ["result", "no hop"], "arrived", format ["%1: the handler ends the hop", _label]] call BCT_assertEqual;
		[_late < -2, format ["%1: well before the limit (%2 s)", _label, _late]] call BCT_assertTrue;
		[_entries findIf { "fell silent" in (_x select 3) } < 0, format ["%1: no word of silence (%2)", _label, _entries]] call BCT_assertTrue;
	} else {
		["kneel" in _hop, !(_x get "crouched"), format ["%1 fixture: his gait (%2)", _label, _hop getOrDefault ["move", ""]]] call BCT_assertEqual;
		if (_when == "brake") then { ["kneels" in _hop, !(_x get "crouched"), format ["%1 fixture: whether he kneels as he brakes", _label]] call BCT_assertEqual; };
		["lost" in _x, format ["%1 fixture: the handler was taken away (%2)", _label, _entries]] call BCT_assertTrue;
		[_late >= 0 && { _late < 1 }, format ["%1: free at the limit (%2 s after it)", _label, _late]] call BCT_assertTrue;
		[_x getOrDefault ["state", []], [true, true], format ["%1: MOVE and the hop's snapshot at that moment", _label]] call BCT_assertEqual;
		[_hop getOrDefault ["result", "no hop"], ["fell silent", "order"] select (_when == "order"), format ["%1: the hop's result", _label]] call BCT_assertEqual;
		[_noted, format ["%1: the log names the fault (%2)", _label, _entries]] call BCT_assertTrue;
	};
	[_task, format ["%1: the cover task has ended (%2)", _label, _entries]] call BCT_assertFalse;
	[[isNil { _u getVariable "bcombat_hop" }, _u checkAIFeature "MOVE", getForcedSpeed _u], [true, true, -1], format ["%1: no hop, MOVE on, no speed of bCombat's", _label]] call BCT_assertEqual;
	if (_when == "order") then {
		[_entries findIf { (_x select 1) == "abandoned" } >= 0 && { !([_u, "move"] call bcombat_fnc_owner_holds) }, format ["%1: the move is given up for it (%2)", _label, _entries]] call BCT_assertTrue;
	} else {
		_x set ["from", _u distance2D (_x get "order")];
		_u doMove (_x get "order");
	};
} forEach _runs;
private _gained = { (_this getOrDefault ["from", 0]) - ((_this get "unit") distance2D (_this get "order")) };
[{ (_runs findIf { _x call _gained < 5 }) < 0 }, 12, 0.1] call BCT_waitUntil;
{
	private _u = _x get "unit";
	[_x call _gained >= 5, format ["%1: he obeys a doMove (%2 m nearer, cmd=%3, anim=%4, log=%5)", _x get "label", (_x call _gained) toFixed 1, currentCommand _u, animationState _u, [_u] call _log]] call BCT_assertTrue;
} forEach _runs;

{ missionNamespace setVariable _x; } forEach _saved;
[_cleanup] call BCT_cleanup;
BCT_hsRuns = nil;
