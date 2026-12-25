// A direct hop whose per-frame handler is lost in mid-run. All the hop does runs in that handler, its own time limit
// included, so the cover task that waits for it has to end it: MOVE and the soldier's speed come back.
//   limit   When the task counts a hop as silent: a second without a stamp, or by the deadline, and never with a result.
//   run     The handler is taken away soon after he began to run, upright and crouched. He is free about a second later, the
//           log says that the hop fell silent, he goes on to his cover and holds it, and he obeys a doMove.
//   late    The same just before he would brake, which is where he runs farthest past the spot.
//   brake   The same once he has begun to brake, on one knee after an upright run and crouched.
//   never   The handler does not run once.
//   stuck   The handler runs, but does nothing. Only the deadline ends this one.
//   order   A doMove given meanwhile is not taken for bCombat's: the move is given up and he follows it.
//   follow  He is sent back to his leader in the last metres of a walk. The handler has seen it and brakes for it when it is
//           taken away, and he comes so near the spot that the order no longer shows. It still goes first.
//   control Left alone the handler ends the hop, and nothing is said of silence.
//   long    Nor does a frame of two seconds in mid-run make the task end a hop whose handler is alive.

private _names = ["bcombat_degradation_distance", "bcombat_player_positions_until", "bcombat_allow_smoke_grenades", "bcombat_allow_driven_movement", "bcombat_allowed_sides", "bcombat_hop_snap_dist"];
private _saved = _names apply { [_x, missionNamespace getVariable _x] };
bcombat_degradation_distance = -1;
bcombat_player_positions_until = -1;
bcombat_allow_smoke_grenades = false;
bcombat_allow_driven_movement = true;
bcombat_allowed_sides = [west];
// For "follow": the run that ends his walk begins at 11 m instead of 8, so that there is time for an order before the last 3 m.
bcombat_hop_snap_dist = 11;

// ============================================================================
// limit
// ============================================================================
private _verdicts = [];
isNil {
	if (isNil "bcombat_fnc_hop_silent") exitWith {};
	private _hop = createHashMap;
	{
		_x params ["_stamp", "_deadline", ["_kneels", false], ["_result", ""]];
		_hop = createHashMapFromArray [["result", _result], ["tickAt", time - _stamp], ["deadline", time - _deadline]];
		if (_kneels) then { _hop set ["kneels", true]; };
		_verdicts pushBack ([_hop] call bcombat_fnc_hop_silent);
	} forEach [[0, -5], [0.95, -5], [1.05, -5], [1.05, -5, false, "arrived"], [0, 1.7], [0, 1.8], [0, 1.8, true], [0, 3.05, true], [0, 3.05, true, "arrived"]];
};
[_verdicts, [false, false, true, false, false, true, false, true, false],
	"limit: a second without a stamp, 1.75 s after the deadline or 3 s where he kneels, never with a result"] call BCT_assertEqual;

// ============================================================================
// The runs, side by side
// ============================================================================
private _cleanup = [];
private _runs = [];
{
	_x params ["_label", "_crouched", "_when"];
	private _base = [7300 + 14 * _forEachIndex, 4375, 0];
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
	_runs pushBack createHashMapFromArray [["label", _label], ["leader", _leader], ["unit", _u], ["crouched", _crouched], ["when", _when]];
} forEach [
	["run, upright", false, "run"], ["run, crouched", true, "run"], ["late, upright", false, "late"], ["late, crouched", true, "late"],
	["brake, upright", false, "brake"], ["brake, crouched", true, "brake"], ["never", false, "never"], ["stuck", false, "stuck"],
	["order", false, "order"], ["follow", false, "follow"], ["control", false, ""], ["long", false, "long"]
];
{ [[_x, 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach _cleanup;
sleep 1;

// CBA keeps the code it is given, so a hop's handler is this one from its start.
BCT_hsTick = bcombat_fnc_hop_tick;
bcombat_fnc_hop_tick = {
	params ["_hop"];
	private _dead = (_hop get "unit") getVariable ["BCT_hsDead", ""];
	if (_dead == "never") exitWith {};
	if (_dead == "stuck") exitWith { _hop set ["tickAt", time]; };
	_this call BCT_hsTick
};
private _send = {
	params ["_rec"];
	private _u = _rec get "unit";
	_u setVariable ["bcombat_owner_log", []];
	_u setVariable ["bcombat_move_to_cover_checktime", time + 90];
	_u setVariable ["BCT_hsDead", _rec get "when"];
	_u enableAI "PATH";
	// Too far for one run: he walks, and a run takes the last metres.
	private _walks = (_rec get "when") == "follow";
	private _goal = (getPosATL _u) vectorAdd [0, [8, 20] select _walks, 0];
	_rec set ["goal", _goal];
	_rec set ["order", _goal vectorAdd [0, -40, 0]];
	// Out of an idle animation, so that the upright ones run at once and upright.
	if !(_rec get "crouched") then { _u switchMove "AmovPercMstpSrasWrflDnon"; };
	[[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 2, createHashMap], objNull, ["incoming fire", "request"] select _walks]] call bcombat_fnc_task_set, format ["%1: the cover task starts", _rec get "label"]] call BCT_assertTrue;
	// As bcombat_fnc_cover_dispatch does.
	[_u, _goal, 45] call bcombat_fnc_cover_blacklist_add;
};

private _reserved = { params ["_rec"]; [group (_rec get "unit"), AGLToASL (_rec get "goal")] call bcombat_fnc_cover_is_reserved };
BCT_hsReserved = _reserved;
// Takes the handlers away and notes, frame by frame, when each man is free again and how far past the spot he came. Not a
// CBA handler: those are what is lost.
BCT_hsRuns = _runs;
private _eh = addMissionEventHandler ["EachFrame", {
	{
		private _rec = _x;
		private _u = _rec get "unit";
		if (!("hop" in _rec) && { "goal" in _rec }) then {
			private _hop = _u getVariable "bcombat_hop";
			if (!isNil "_hop") then { _rec set ["hop", _hop]; };
			// Under fire, or the last metres of a walk stay a walk.
			if ((_rec get "when") == "follow") then { _u setVariable ["bcombat_suppression_time", time]; };
		};
		if ("hop" in _rec) then {
			private _hop = _rec get "hop";
			private _when = _rec get "when";
			private _left = _u distance2D (_hop get "dest");
			private _running = (_hop get "runAt") >= 0 && { time - (_hop get "runAt") >= 0.3 } && { (_hop get "braking") == "" };
			if (!("lost" in _rec) && { (_hop get "result") == "" } && {
				switch (_when) do {
					case "never": { true };
					case "brake": { (_hop get "braking") != "" };
					// He brakes from about 0.5 m more than his slide, and one step of the simulation takes him up to 0.8 m on.
					case "late": { _running && { _left < (_hop get "slide") + 1.4 } };
					case "run"; case "order": { _running };
					case "follow": { (_hop get "braking") == "order" };
					default { false };
				}
			}) then {
				if (_when != "never") then { [_hop get "pfh"] call CBA_fnc_removePerFrameHandler; };
				if (_when == "follow") then {
					// The order shows only more than 3 m from the spot. How far he slides varies, so the spot comes to him.
					private _seen = [_u, _hop] call bcombat_fnc_hop_order_replaced;
					_hop set ["dest", getPosATL _u];
					_rec set ["shows", [_seen, [_u, _hop] call bcombat_fnc_hop_order_replaced]];
				};
				_rec set ["lost", [[time, _hop get "start"] select (_when == "never"), _left toFixed 1]];
			};
			if (_when == "order" && { "lost" in _rec } && { !("ordered" in _rec) } && { time - ((_rec get "lost") select 0) > 0.5 }) then {
				_rec set ["ordered", time];
				_rec set ["from", _u distance2D (_rec get "order")];
				_u doMove (_rec get "order");
			};
			// As soon as he runs. He needs up to a third of a second for that, and moves on by up to 1 m at a time.
			if (_when == "follow" && { !("ordered" in _rec) } && { (_hop get "runAt") >= 0 } && { (_hop get "braking") == "" } && { _left > 4.2 }) then {
				_rec set ["ordered", time];
				_rec set ["given", [(time - (_hop get "start")) toFixed 2, _left toFixed 1]];
				_u doFollow (_rec get "leader");
				// Seen in the next frame, before he is too near.
				_hop set ["nextCheck", 0];
			};
			private _free = _rec getOrDefault ["free", -1];
			if (_free < 0 && { !(_u getVariable ["bcombat_hop", createHashMap] isEqualRef _hop) }) then {
				_free = time;
				_rec set ["free", time];
				// A further run of the same cover move has a handler that works.
				_u setVariable ["BCT_hsDead", nil];
				_rec set ["state", [_u checkAIFeature "MOVE", isNil { _u getVariable "bcombat_hop_ai_state" }]];
				_rec set ["leaderAt", _u distance2D (_rec get "leader")];
			};
			// The hold at the end of his cover move, long over when the slowest of them is done.
			if (_free >= 0 && { !("held" in _rec) } && { !([_u] call bcombat_fnc_cover_moving) } && { ([_u] call bcombat_fnc_cover_hold) isNotEqualTo [] }) then {
				_rec set ["held", [_u distance2D (_rec get "goal"), [_u, "move"] call bcombat_fnc_owner_holds, [_rec] call BCT_hsReserved]];
			};
			// Until he has come to rest or has turned back.
			private _pos = getPosATL _u;
			if (_free < 0 || { time - _free < 2 }) then {
				_rec set ["past", (_rec getOrDefault ["past", -99]) max ((_pos select 1) - ((_rec get "goal") select 1))];
				_rec set ["step", (_rec getOrDefault ["step", 0]) max (_pos distance2D (_rec getOrDefault ["pos", _pos]))];
				_rec set ["pos", _pos];
			};
		};
	} forEach BCT_hsRuns;
}];

// The long frame would hold up everybody, so he goes first and alone.
private _long = _runs select -1;
[_long] call _send;
[[{ ((_long getOrDefault ["hop", createHashMap]) getOrDefault ["runAt", -1]) >= 0 }, 5, 0.02] call BCT_waitUntil, "long fixture: he runs"] call BCT_assertTrue;
private _lag = [2] call BCT_longFrame;
[_lag > 1.5, format ["long fixture: mission time fell behind (%1 s)", _lag]] call BCT_assertTrue;
[{ "free" in _long && { !([_long get "unit"] call bcombat_fnc_cover_moving) } }, 6, 0.05] call BCT_waitUntil;

{ [_x] call _send; } forEach (_runs select [0, count _runs - 1]);
// Only the deadline ends the stuck one, some nine seconds after his start.
[{ (_runs findIf { !("free" in _x) }) < 0 }, 16, 0.1] call BCT_waitUntil;
[{ (_runs findIf {
	time - (_x getOrDefault ["free", time]) < 2 || { [_x get "unit"] call bcombat_fnc_cover_moving } || { !("held" in _x) && { !((_x get "when") in ["order", "follow"]) } }
}) < 0 }, 14, 0.1] call BCT_waitUntil;
removeMissionEventHandler ["EachFrame", _eh];
isNil { bcombat_fnc_hop_tick = BCT_hsTick; };

private _log = { params ["_u"]; ([_u] call BCT_ownerEntries) apply { [(_x select 0) toFixed 2, _x select 2, _x select 4, _x select 5] } };
{
	private _u = _x get "unit";
	private _label = _x get "label";
	private _when = _x get "when";
	private _hop = _x getOrDefault ["hop", createHashMap];
	private _entries = [_u] call _log;
	private _free = _x getOrDefault ["free", 1e6];
	private _after = _free - ((_x getOrDefault ["lost", [0]]) select 0);
	private _past = _x getOrDefault ["past", 99];
	diag_log text format ["[BCOMBAT_TEST] INFO test_hop_silent_handler %1: lost=%2 free after %3 s, past the spot %4 m, longest step %5 m, hop took %6 s, result=%7 held=%9 stance=%10 order given=%11 log=%8", _label, _x getOrDefault ["lost", []],
		_after toFixed 2, _past toFixed 2, (_x getOrDefault ["step", 0]) toFixed 2, (_free - (_hop getOrDefault ["start", 0])) toFixed 2, _hop getOrDefault ["result", "no hop"], _entries, _x getOrDefault ["held", []], unitPos _u, _x getOrDefault ["given", []]];
	private _ordered = _when in ["order", "follow"];
	if (_when != "follow") then { ["kneel" in _hop, !(_x get "crouched"), format ["%1 fixture: his gait (%2)", _label, _hop getOrDefault ["move", ""]]] call BCT_assertEqual; };
	if (_when in ["", "long"]) then {
		[_hop getOrDefault ["result", "no hop"], "arrived", format ["%1: the handler ends the hop", _label]] call BCT_assertEqual;
		[_entries findIf { "fell silent" in (_x select 3) } < 0, format ["%1: no word of silence (%2)", _label, _entries]] call BCT_assertTrue;
	} else {
		if (_when == "stuck") then {
			private _late = _free - (_hop getOrDefault ["deadline", 0]);
			[_late >= 1.75 && { _late < 2.75 }, format ["%1: free by the deadline (%2 s after it)", _label, _late]] call BCT_assertTrue;
		} else {
			["lost" in _x, format ["%1 fixture: the handler was taken away (order given %2, %3)", _label, _x getOrDefault ["given", []], _entries]] call BCT_assertTrue;
			[_after > 0.9 && { _after < 1.5 }, format ["%1: free a second after the loss (%2 s)", _label, _after]] call BCT_assertTrue;
			[_past < 4, format ["%1: how far past the spot he came (%2 m)", _label, _past]] call BCT_assertTrue;
		};
		if (_when == "brake") then { ["kneels" in _hop, !(_x get "crouched"), format ["%1 fixture: whether he kneels as he brakes", _label]] call BCT_assertEqual; };
		[_x getOrDefault ["state", []], [true, true], format ["%1: MOVE and the hop's snapshot at that moment", _label]] call BCT_assertEqual;
		[_hop getOrDefault ["result", "no hop"], ["fell silent", "order"] select _ordered, format ["%1: the hop's result", _label]] call BCT_assertEqual;
		[_entries findIf { (_x select 2) == "none" && { "fell silent" in (_x select 3) } } >= 0, format ["%1: the log names the fault (%2)", _label, _entries]] call BCT_assertTrue;
	};
	[[_u] call bcombat_fnc_cover_moving, format ["%1: the cover task has ended (%2)", _label, _entries]] call BCT_assertFalse;
	[[isNil { _u getVariable "bcombat_hop" }, _u checkAIFeature "MOVE", _u checkAIFeature "TARGET", _u checkAIFeature "AUTOTARGET", getForcedSpeed _u, toUpper unitPos _u],
		[true, true, true, true, -1, ["AUTO", "MIDDLE"] select (_x get "crouched")],
		format ["%1: no hop, MOVE and targeting on, no speed or stance of bCombat's", _label]] call BCT_assertEqual;
	if (_ordered) then {
		private _then = _entries select [(_entries findIf { "fell silent" in (_x select 3) }) + 1];
		[_then apply { _x select [1, 3] }, [["abandoned", "none", "order replaced"]], format ["%1: the move is given up for it and no cover command follows", _label]] call BCT_assertEqual;
		[[[_u, "move"] call bcombat_fnc_owner_holds, [_x] call _reserved, "held" in _x], [false, false, false], format ["%1: no claim, no place kept, no hold", _label]] call BCT_assertEqual;
	} else {
		(_x getOrDefault ["held", [99, false, false]]) params ["_off", "_claim", "_place"];
		[_off < 3 && { _claim } && { _place }, format ["%1: he comes to his cover and holds it, claim and place kept (%2 m, %3, %4)", _label, _off, _claim, _place]] call BCT_assertTrue;
	};
	if (_when == "follow") then {
		[_x getOrDefault ["shows", []], [true, false], "follow fixture: the order shows when it is seen and no longer at the spot"] call BCT_assertEqual;
		private _leader = _x get "leader";
		private _leaderAt = _x getOrDefault ["leaderAt", 0];
		[[{ _leaderAt - (_u distance2D _leader) > 3 }, 8, 0.1] call BCT_waitUntil, format ["follow: he goes back to his leader (%1 m, was %2 m)", _u distance2D _leader, _leaderAt]] call BCT_assertTrue;
	};
	if (_when != "order") then {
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
// Whatever a failed case has left running ends here. CBA keeps calling the handler it was given.
isNil {
	{
		private _u = _x get "unit";
		[_u] call bcombat_fnc_task_clear;
		[_u, "test over"] call bcombat_fnc_hop_stop;
	} forEach _runs;
};
[_cleanup] call BCT_cleanup;
BCT_hsReserved = nil;
BCT_hsRuns = nil;
BCT_hsTick = nil;
