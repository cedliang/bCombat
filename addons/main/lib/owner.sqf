// ----------------------------------------
// bCombat Library: owner.sqf
// ----------------------------------------
// The per-soldier owner record: what bCombat holds on a soldier beyond a running task script,
// and for which activity. It is machine-local, like the engine state it describes, and locality loss drops it
// without issuing commands. A soldier bCombat holds nothing on has no record. Every bCombat action asks one
// admission rule before it acts, bcombat_fnc_owner_may_act (below), which knows the running task and every holder.
//
// bcombat_owner (HashMap):
//   "claims" resource -> [activity, since, value, frame, optional issuing group until the MOVE callback]
//            Step 1 has one resource, "move" (the movement order). The cover activity takes it just before
//            its doMove and keeps it through the hold until task_rejoin releases it. value is the command
//            bCombat last issued under the claim (["MOVE", pos] or ["STOP", pos]) and frame its diag_frameNo,
//            so that a change by anyone else can be told apart from bCombat's own.
//   "cover"  the cover activity's state:
//            "movingTo"   cover position, from task_set until the move task's cleanup
//            "issuedMove" destination of the doMove the task issued
//            "routePeer"  [direct peer, group, route XY, departure frame, leader] until departure, a later MOVE or release
//                         For several direct followers, index 0 is null and index 5 names those present at issue.
//                         Frame -2 awaits the sent destination. Frame -1 consumed the first MOVE.
//            "anchorMove" group where the direct leader was moving on another MOVE event
//            "recentRoute" one observed self-follow, kept without movement authority for at most ten seconds
//            "resumed"    the present hold cannot renew an earlier isolated return
//            "routeGroup" group whose shared waypoint move the hold interrupted, if any
//            "hold"       [anchor, destination, priorMove, holdUntil, maxHold, quiet, threat, anchorDist0,
//                         coverWaitUntil], present exactly while cover holds the "move" claim. The first three are
//                         set with the claim, the rest on arrival (the cover hold): the earliest release, the cap, the
//                         soldier's quiet window, the threat the move fled, the anchor's distance at arrival (-1
//                         without one) and the covered rejoin's deadline (-1 while not waiting).
//            "trigger"    what asked for the move, for the decision log; kept until the move ends without a
//                         claim or the claim is released
//            "halt"       the group's halt epoch when the halt posture asked for the move
//                         (bcombat_fnc_group_halt_state); kept and dropped with "trigger". Its hold ends once the
//                         epoch has moved on
//            "heldPolicy" release rules of a prior hold while its replacement is still pending
//            "retained"   the reason last logged for keeping the claim (see "retained" below)
//   "scout"  a hearing scout, which holds the soldier's movement by time alone:
//            "until"      when the hold ends
//            "trigger"    "sound", for the decision log
//
// bcombat_owner_log (array): the decision log, the soldier's last bcombat_owner_log_size
// transitions, oldest first, each [time, activity, phase, trigger, outcome, reason]. It sits beside the record
// rather than in it, so that the record is still dropped once it holds nothing; locality loss drops both.
// trigger is what started the activity: "incoming fire", "hit", "request" (react_cover), "halt" (the halt posture)
// or "direct" (task_set called without one), or "sound" for a scout. outcome is the command bCombat issued, or "none". The cover phases:
//   requested  task_set accepted a cover move. reason: distance and cover kind
//   waiting    existing independent starts may issue first, for at most 0.25 s
//   moving     the doMove is issued and the movement order claimed
//   abandoned  the move ended before arrival. reason: what ended it. If another order took over, the claim is
//              dropped at once; otherwise a released or retained entry follows
//   arrived    reached cover with no anchor or prior move to return to, so no hold
//   holding    reached cover and stopped there. reason: the soldier's quiet window
//   released   the claim is let go. reason: the first hold condition that failed, or what let the soldier go
//              (a cover hold: "threat lost", "order resumed", "leader moved off", or "covered" when a groupmate's
//              fire covered the way back after the leader; for a halt hold: "squad moving" or
//              "combat over")
//   retained   the claim is kept because bCombat cannot command the soldier yet, or because it waits for
//              covering fire ("waiting for cover"). reason: why; logged once per reason and hold
// The scout phases:
//   moving     the doMove to the heard position is issued. reason: its distance
//   released   the hold ended. reason: "expired"; logged by the maintenance tick up to a tick late, or by the
//              soldier's next scout if that comes first
//
// A new order ends bCombat's STOP (docs/command_ownership.md §4.1). Once bCombat has
// issued a STOP under the "move" claim, the soldier's group gets a CommandChanged handler on this machine. When
// the soldier's command changes from STOP more than bcombat_owner_own_frames frames after bCombat's own command,
// someone else gave an order: a mission doStop or doMove, a leader-radio or player order. The handler then
// releases the claim at once, without commands, and logs "released" with the reason "new order". Only this event
// can see a STOP issued to a soldier already in STOP: currentCommand reads "STOP" before and after it.

// The record, created on demand. Readers use the queries below, which never create one.
bcombat_fnc_owner_record = {
	params ["_unit"];

	private _record = _unit getVariable "bcombat_owner";
	if (isNil "_record") then {
		_record = createHashMapFromArray [["claims", createHashMap], ["cover", createHashMap], ["scout", createHashMap]];
		_unit setVariable ["bcombat_owner", _record];
	};
	_record
};

// Drops the record once it holds nothing, so an idle soldier carries no owner state.
bcombat_fnc_owner_compact = {
	params ["_unit", "_record"];

	if (((values _record) findIf { count _x > 0 }) < 0) then {
		_unit setVariable ["bcombat_owner", nil];
	};
};

// True while an activity holds _resource on the soldier.
bcombat_fnc_owner_holds = {
	params ["_unit", "_resource"];

	private _record = _unit getVariable "bcombat_owner";
	!isNil "_record" && { _resource in (_record get "claims") }
};

// Records the command bCombat just issued under a claim it holds. A STOP is watched for a new order.
bcombat_fnc_owner_note_issued = {
	params ["_unit", "_resource", "_value"];

	private _record = _unit getVariable "bcombat_owner";
	if (isNil "_record") exitWith {};
	private _claims = _record get "claims";
	private _claim = _claims get _resource;
	if (isNil "_claim") exitWith {};
	_claim set [2, _value];
	_claim set [3, diag_frameNo];
	if (_resource == "move" && { (_value param [0,""]) == "MOVE" }) then { _claim set [4,group _unit]; };
	_claims set [_resource, _claim];
	if ((_value param [0, ""]) == "STOP") then {
		[group _unit] call bcombat_fnc_owner_watch_group;
	};
};

// Releases a claim without issuing commands; the caller has already handed the resource back. Releasing
// "move" ends the cover hold.
bcombat_fnc_owner_release = {
	params ["_unit", "_resource"];

	private _record = _unit getVariable "bcombat_owner";
	if (isNil "_record") exitWith {};
	(_record get "claims") deleteAt _resource;
	if (_resource == "move") then {
		private _cover = _record get "cover";
		_cover deleteAt "hold";
		_cover deleteAt "resumed";
		_cover deleteAt "routeGroup";
		_cover deleteAt "routePeer";
		_cover deleteAt "anchorMove";
		_cover deleteAt "retained";
		// A new cover request still on its way keeps its own trigger.
		if !("movingTo" in _cover) then {
			_cover deleteAt "trigger";
			_cover deleteAt "contactGroup";
			_cover deleteAt "halt";
		};
	};
	[_unit, _record] call bcombat_fnc_owner_compact;
};

// Locality loss: forget everything without touching the now-remote unit.
bcombat_fnc_owner_clear = {
	params ["_unit"];
	_unit setVariable ["bcombat_owner", nil];
	_unit setVariable ["bcombat_owner_log", nil];
};

// --- Admission ---

// The one rule for every bCombat action, in the task registry and outside it: may an
// activity at _priority act on the soldier now, or is bCombat already acting on it?
// - A running task at the same or a higher priority is in the way. One task runs per soldier and it holds
//   everything it touches, so the resource does not matter to it.
// - With _resource, so is an activity that holds the resource beyond any task:
//     "move"   the cover hold (the "move" claim) and a hearing scout
//     "fire"   a suppressive burst still running (bcombat_fnc_suppress)
//   Nothing holds "watch" or "stance" beyond a task: target and watch are fire-and-forget, and the stance tags
//   keep their own ownership (bcombat_stance).
// - While an enemy grenade is near (bcombat_fnc_grenade_evading), nothing may act at all.
// It issues nothing and ends nothing. The mission and engine guards (is_ai_unit, can_reposition,
// is_command_busy) stay with the caller. A caller that issues its own commands ends a lower-priority task first
// (task_yield_initiative); task_set preempts through task_clear. Side systems ask at bcombat_owner_prio_background
// or bcombat_owner_prio_reaction (task.sqf).
bcombat_fnc_owner_may_act = {
	params [["_unit", objNull, [objNull]], ["_priority", 0, [0]], ["_resource", "", [""]]];

	// An enemy grenade is near: bCombat stays off the soldier until it has gone off.
	if ([_unit] call bcombat_fnc_grenade_evading) exitWith { false };

	private _task = _unit getVariable "bcombat_task";
	if (
		!isNil "_task"
		&& { _task isEqualType [] }
		&& { count _task >= 3 }
		&& { (_task select 0) isEqualType scriptNull }
		&& { !scriptDone (_task select 0) }
		&& { _priority <= (_task select 2) }
	) exitWith { false };

	switch (_resource) do {
		case "move": {
			!([_unit, "move"] call bcombat_fnc_owner_holds)
				&& { !([_unit] call bcombat_fnc_scout_active) }
				&& { !([_unit] call bcombat_fnc_hop_active) }
		};
		case "fire": { time >= (_unit getVariable ["bcombat_lof_suppress_until", 0]) };
		default { true };
	}
};

// --- Decision log ---

bcombat_owner_log_size = 10;

// Appends a transition to the decision log, with the trigger of _activity's current request, and prints it
// at debug level 70.
bcombat_fnc_owner_log = {
	params ["_unit", "_activity", "_phase", ["_outcome", ""], ["_reason", ""], ["_trigger", ""]];

	private _record = _unit getVariable "bcombat_owner";
	if (_trigger == "" && { !isNil "_record" }) then {
		_trigger = (_record getOrDefault [_activity, createHashMap]) getOrDefault ["trigger", ""];
	};
	private _log = _unit getVariable ["bcombat_owner_log", []];
	_log pushBack [time, _activity, _phase, _trigger, _outcome, _reason];
	if (count _log > bcombat_owner_log_size) then { _log deleteAt 0; };
	_unit setVariable ["bcombat_owner_log", _log];

	[{
		format ["owner %1: %2 %3 [%4] %5%6", _unit, _activity, _phase, _trigger, _reason, ["", " -> " + _outcome] select (_outcome != "")]
	}, 70] call bcombat_fnc_debug;
};

// The newest decision-log entry, of _activity when given, else []. Activities share the log, so a reader that
// explains one activity's state asks for that activity's entry.
bcombat_fnc_owner_log_last = {
	params [["_unit", objNull, [objNull]], ["_activity", "", [""]]];

	private _log = _unit getVariable ["bcombat_owner_log", []];
	if (_activity != "") then { _log = _log select { (_x select 1) == _activity }; };
	if (_log isEqualTo []) exitWith { [] };
	_log select -1
};

// --- New orders ---

// bCombat's own commands fire CommandChanged in the frame they are issued and in the next one. A change within
// this many frames of the command a claim records is taken for bCombat's own.
bcombat_owner_own_frames = 3;

// Adds the group's CommandChanged handler on this machine, once per group. On 2.22 it is a group event,
// [group, newCommand], that does not name the member. A change can fire
// "NO CMD" first and the new command a frame later. Another MOVE can also arrive alone. A clear can fire inside the
// command, before it returns, so task_rejoin releases the claim before it issues its hand-back.
bcombat_fnc_owner_watch_group = {
	params ["_grp", ["_withPeer", false]];

	if (isNull _grp) exitWith {};
	// Two squadmates' scheduled arrivals must not both install it.
	isNil {
		if (isNil { _grp getVariable "bcombat_owner_watch" }) then {
			_grp setVariable ["bcombat_owner_watch", _grp addEventHandler ["CommandChanged", {
				_this call bcombat_fnc_owner_on_command_changed
			}]];
		};
		if (_withPeer && { isNil { _grp getVariable "bcombat_owner_leave" } }) then {
			_grp setVariable ["bcombat_owner_leave", _grp addEventHandler ["UnitLeft", {
				_this call bcombat_fnc_cover_peer_left
			}]];
		};
	};
};

// A short gap can separate two independent reactions. Once our own
// shared return has entered JOIN, it can still explain a leader's MOVE
// when the original partner no longer has a live detour to inspect.
bcombat_fnc_cover_note_return = {
	params ["_unit", "_point"];
	private _group = group _unit;
	if (!local _group || { leader _group != _unit } || { currentCommand _unit != "JOIN" }) exitWith {};
	private _mates = units _group - [_unit];
	if (count _mates != 1) exitWith {};
	private _mate = _mates select 0;
	if (!alive _mate || { !local _mate } || { isPlayer _mate }) exitWith {};
	private _active = _group call bcombat_fnc_group_get_waypoint;
	if ((_active param [2,""]) != "MOVE" || { (_active select 0) distance2D _point >= 0.1 }) exitWith {};

	// No movement claim, command, reservation or change to either cooldown.
	private _recent = [_group, _mate, _point select [0,2], currentWaypoint _group, time + 10, diag_frameNo];
	// The JOIN can clear on the next simulation update, many rendered
	// frames later on a fast server. Remember only its own residual plan.
	private _join = expectedDestination _unit;
	if ((_join param [1,""]) == "DoNotPlan" && { ((_join select 0) select [0,2]) isNotEqualTo [0,0] }) then {
		_recent append [time + 0.12, (_join select 0) select [0,2]];
	};
	private _record = [_unit] call bcombat_fnc_owner_record;
	(_record get "cover") set ["recentRoute",_recent];
	[_group,true] call bcombat_fnc_owner_watch_group;
	[{
		params ["_unit","_recent"];
		if (isNull _unit || { !local _unit }) exitWith {};
		private _record = _unit getVariable "bcombat_owner";
		if (isNil "_record") exitWith {};
		private _cover = _record get "cover";
		if ((_cover getOrDefault ["recentRoute",[]]) isEqualRef _recent) then {
			_cover deleteAt "recentRoute";
			[_unit,_record] call bcombat_fnc_owner_compact;
		};
	}, [_unit,_recent], 10] call CBA_fnc_waitAndExecute;
};

// The final soldier's Local event can precede the group handover.
// Keep the shared listener for any other local member until then.
bcombat_fnc_owner_unwatch_group = {
	params ["_grp", ["_leaving", objNull]];

	if (isNull _grp) exitWith {};
	private _handler = _grp getVariable "bcombat_owner_watch";
	if (isNil "_handler") exitWith {};
	if (local _grp && { (units _grp) findIf { _x != _leaving && { local _x } } >= 0 }) exitWith {};
	_grp removeEventHandler ["CommandChanged", _handler];
	_grp setVariable ["bcombat_owner_watch", nil];
	private _departure = _grp getVariable "bcombat_owner_leave";
	if (!isNil "_departure") then {
		_grp removeEventHandler ["UnitLeft", _departure];
		_grp setVariable ["bcombat_owner_leave", nil];
	};
};

// A Move while the other actor is away cannot reach its record
// through the old group's CommandChanged. UnitLeft fires during
// joinSilent, with the departing soldier already absent from units.
bcombat_fnc_cover_peer_left = {
	params ["_group", "_leaver"];
	{
		if (!local _x) then { continue };
		private _record = _x getVariable "bcombat_owner";
		if (isNil "_record") then { continue };
		if (_x == _leaver) then {
			private _claim = (_record get "claims") get "move";
			if (!isNil "_claim" && { (_claim param [4,grpNull]) == _group }) then { _claim set [4,grpNull]; };
		};
		private _cover = _record get "cover";
		if ("recentRoute" in _cover && { ((_cover get "recentRoute") select 0) == _group }) then {
			_cover deleteAt "recentRoute";
			[_x,_record] call bcombat_fnc_owner_compact;
		};
		if ((_cover getOrDefault ["anchorMove",grpNull]) == _group) then {
			_cover deleteAt "anchorMove";
		};
		private _peer = _cover get "routePeer";
		if (!isNil "_peer" && { (_peer select 1) == _group }
			&& { _leaver in [_x, _peer select 0, _peer select 4] || { _leaver in (_peer param [5,[]]) } }) then {
			_cover deleteAt "routePeer";
		};
	} forEach ((units _group) + [_leaver]);
	[_group, _leaver] call bcombat_fnc_owner_unwatch_group;
};

// A native MOVE can publish DoNotPlan for the first frame. The
// relationship stays unavailable until the actual issued leg is visible.
// Any intervening MOVE has already invalidated this claim's evidence.
bcombat_fnc_cover_confirm_peer = {
	params ["_actor", "_peer", "_sent"];
	if (isNull _actor || { !local _actor }) exitWith { false };
	private _record = _actor getVariable "bcombat_owner";
	if (isNil "_record") exitWith { false };
	private _cover = _record get "cover";
	if !((_cover getOrDefault ["routePeer", []]) isEqualRef _peer) exitWith { false };
	private _plan = expectedDestination _actor;
	if (alive _actor && { local group _actor } && { group _actor == (_peer select 1) }
		&& { leader _actor == (_peer select 4) } && { currentCommand _actor == "MOVE" }
		&& { (_plan param [1,""]) == "LEADER PLANNED" }
		&& { (_cover getOrDefault ["issuedMove",[]]) isEqualTo _sent }
		&& { (_plan select 0) distance2D _sent < 0.1 }) then {
		_peer set [3,-1];
		true
	} else {
		_cover deleteAt "routePeer";
		false
	};
};

// In a larger formation the same unpublished leg may also have
// suspended an earlier departure. Confirm the issuer once. Never
// recreate a relationship that a later event or cleanup removed.
bcombat_fnc_cover_confirm_departure = {
	params ["_actor", "_peer", "_sent", "_siblings"];
	private _confirmed = [_actor,_peer,_sent] call bcombat_fnc_cover_confirm_peer;
	{
		_x params ["_unit","_previous"];
		if (isNull _unit || { !local _unit }) then { continue };
		private _record = _unit getVariable "bcombat_owner";
		if (isNil "_record") then { continue };
		private _cover = _record get "cover";
		if !((_cover getOrDefault ["routePeer",[]]) isEqualRef _previous) then { continue };
		if (_confirmed && { alive _unit } && { group _unit == (_peer select 1) }
			&& { (_cover getOrDefault ["anchorMove",grpNull]) == group _unit }) then {
			_previous set [3,-1];
			_cover deleteAt "anchorMove";
		} else {
			_cover deleteAt "routePeer";
		};
	} forEach _siblings;
};

// Keep the admitted shared plan under observation until the first
// hop hands off. Its animation leaves the previous MOVE underneath. A
// matching next-frame refresh can explain the MOVE on its own.
// Otherwise return the actual admission record for the group check.
bcombat_fnc_cover_pending_move = {
	params ["_unit", "_command"];
	private _task = _unit getVariable ["bcombat_task", []];
	if ((_task param [1,""]) != "bcombat_fnc_task_move_to_cover") exitWith { [] };
	private _args = _task select 3;
	private _alignment = _args select 6;
	private _clear = _alignment param [3,-2];
	if (_clear == -2) exitWith { [] };
	private _through = (_args select 7) isEqualTo [];
	private _hop = _unit getVariable "bcombat_hop";
	if (_through && { isNil "_hop" || { _hop get "onEndRan" }
		|| { (_hop get "ownMoveDest") isNotEqualTo [] } }) exitWith { [] };

	private _plan = expectedDestination _unit;
	private _same = (_plan param [1,""]) == "LEADER PLANNED"
		&& { (_plan select 0) distance2D (_alignment select 0) < 0.1 };
	_alignment set [3,-1];
	if (_command == "NO CMD") exitWith {
		if (_same && { currentCommand _unit == "" }) then { _alignment set [3,diag_frameNo]; };
		[]
	};
	if (_same && { _clear == diag_frameNo - 1 } && { currentCommand _unit == "MOVE" }) exitWith { [] };
	[_alignment,_through]
};

// Consume at most one next-frame callback matching our own leg.
// The result names the peer that can account for this MOVE. An
// unexplained event withdraws the relationship without issuing orders.
bcombat_fnc_cover_peer_move = {
	params ["_unit", "_group", "_cover", "_peer", "_unpublished", "_earlier"];
	private _sent = _cover getOrDefault ["issuedMove", []];
	if (diag_frameNo == (_peer select 3) + 1 && { _sent isNotEqualTo [] }
		&& { currentCommand _unit == "MOVE" }) exitWith {
		private _plan = expectedDestination _unit;
		if ((_plan select 0) distance2D _sent < 0.1) exitWith {
			_peer set [3,-1];
			_peer select 0
		};
		if ((_plan param [1,""]) == "DoNotPlan" && { ((_plan select 0) select [0,2]) isEqualTo [0,0] }) exitWith {
			_peer set [3,-2];
			// The callback is already spent, even if a further MOVE
			// arrives in this frame after the native plan becomes visible.
			private _claim = ((_unit getVariable "bcombat_owner") get "claims") get "move";
			if (!isNil "_claim" && { count _claim > 4 }) then { _claim set [4,grpNull]; };
			_unpublished pushBack [_unit,_peer,+_sent,[]];
			_peer select 0
		};
		_cover deleteAt "routePeer";
		nil
	};

	// A MOVE while the other soldier is alone can change what it
	// means to follow that anchor when this soldier leaves cover.
	private _anchor = (_cover getOrDefault ["hold",[]]) param [0,objNull];
	if (_anchor == (_peer select 0) && { _anchor == leader _group }
		&& { (_peer select 1) == _group }
		&& { local _anchor } && { currentCommand _anchor == "MOVE" }
		&& { !([_anchor,"move"] call bcombat_fnc_owner_holds) }) exitWith {
		_cover set ["anchorMove",_group];
		// Finish this event after inspecting the whole roster. Even a
		// second event in the same frame ends a suspended relationship.
		if ((_peer select 3) == -1 && { (_peer select 4) == _anchor }) then {
			_earlier pushBack [_unit,_peer,_cover];
		} else {
			_cover deleteAt "routePeer";
		};
		nil
	};
	_cover deleteAt "routePeer";
	nil
};

// A sibling's native remainder can publish a MOVE well after its hop
// began. Account for at most one callback per observed doMove. A stale
// or incomplete plan cannot protect someone else's relationship.
bcombat_fnc_cover_native_departure = {
	params ["_members","_group"];
	private _actor = objNull;
	{
		if (!local _x || { !alive _x }) then { continue };
		private _record = _x getVariable "bcombat_owner";
		if (isNil "_record") then { continue };
		private _claim = (_record get "claims") get "move";
		if (isNil "_claim" || { (_claim select 3) != diag_frameNo - 1 }
			|| { (_claim param [4,grpNull]) != _group } || { currentCommand _x != "MOVE" }) then { continue };
		private _sent = _claim select 2;
		if ((_sent param [0,""]) != "MOVE" || { ((_record get "cover") getOrDefault ["via",""]) != "doMove" }) then { continue };
		private _plan = expectedDestination _x;
		if ((_plan param [1,""]) == "LEADER PLANNED" && { (_plan select 0) distance2D (_sent select 1) < 0.1 }) exitWith {
			_claim set [4,grpNull];
			_actor = _x;
		};
	} forEach _members;
	_actor
};

// CommandChanged: a local soldier whose claim's last command is bCombat's STOP, and whose command is no longer
// STOP after bCombat's own frames, has a new order. Whoever gave it owns the soldier now. The claim is released at
// once and without commands:
// - AI commands issued from this event crashed the engine before 2.22.
// - A release left to the next task_rejoin would leave can_reposition taking the new STOP for bCombat's own.
// - An engine ATTACK stacks on top of doStop without clearing it (VR probe, December 2026: 3/3 units return to STOP
//   once the target dies), so ATTACK keeps the claim alive until task_rejoin clears the buried STOP with doFollow.
bcombat_fnc_owner_on_command_changed = {
	params ["_grp", ["_command", ""]];

	private _waiting = [];
	private _unpublished = [];
	private _earlier = [];
	private _named = objNull;
	private _members = units _grp;
	private _native = if (_command == "MOVE" && { count _members >= 3 } && { local _grp }
		&& { !isNil { _grp getVariable "bcombat_owner_leave" } }) then {
		[_members,_grp] call bcombat_fnc_cover_native_departure
	} else { objNull };
	{
		if (local _x && { !isNil { _x getVariable "bcombat_cover_retry" } } && { !([_x] call bcombat_fnc_in_engine_attack) }) then {
			_x setVariable ["bcombat_cover_retry", nil];
		};
		private _record = _x getVariable "bcombat_owner";
		// A dead soldier's command change is no order.
		if (!isNil "_record" && { local _x } && { alive _x }) then {
			private _cover = _record get "cover";
			if ("recentRoute" in _cover) then {
				// Allow one matching clear of our JOIN. Even the very
				// first MOVE must still withdraw the observation.
				private _recent = _cover get "recentRoute";
				private _now = currentCommand _x;
				private _initial = _now in ["JOIN",""] && { diag_frameNo <= (_recent select 5) + 1 };
				if (_command == "NO CMD" && { _now == "" } && { count _recent > 6 }) then {
					private _plan = expectedDestination _x;
					_initial = _initial || { time <= (_recent select 6)
						&& { (_plan param [1,""]) == "DoNotPlan" }
						&& { (_plan select 0) distance2D (_recent select 7) < 0.1 } };
					_recent resize 6;
				};
				if (_command == "MOVE" || { _now != "MOVE" && { !_initial } }) then {
					_cover deleteAt "recentRoute";
					[_x,_record] call bcombat_fnc_owner_compact;
				};
			};
			if (_command in ["MOVE","NO CMD"] && { "movingTo" in _cover }) then {
				private _watch = [_x,_command] call bcombat_fnc_cover_pending_move;
				if (_watch isNotEqualTo []) then { _waiting pushBack [_x,_watch]; };
			};
			if (_command == "MOVE") then {
				private _peer = _cover get "routePeer";
				if (!isNil "_peer") then {
					if (isNull _native) then {
						private _actor = [_x,_grp,_cover,_peer,_unpublished,_earlier] call bcombat_fnc_cover_peer_move;
						if (!isNil "_actor") then { _named = _actor; };
					} else {
						if (_x == _native && { (_peer select 1) == _grp } && { (_peer select 3) != -2 }) then {
							_peer set [3,-1];
							_named = _peer select 0;
						};
					};
				};
			};
			private _claim = (_record get "claims") getOrDefault ["move", []];
			if (
				((_claim param [2, []]) param [0, ""]) == "STOP"
				&& { !(currentCommand _x in ["STOP", "ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"]) }
				&& { diag_frameNo - (_claim select 3) > bcombat_owner_own_frames }
			) then {
				[_x, _claim select 0, "released", "none", "new order"] call bcombat_fnc_owner_log;
				[_x, "move"] call bcombat_fnc_owner_release;
				// Only the cover activity takes the movement claim in step 1.
				[_x] call bcombat_fnc_cover_blacklist_release;
			};
		};
	} forEach _members;
	// Only one pending native leg to the same leader can explain the
	// change. The old relationship remains unavailable until publication.
	if (_earlier isNotEqualTo []) then {
		private _candidate = [];
		if (count _unpublished == 1 && { count _members >= 3 } && { local _grp }) then {
			(_unpublished select 0) params ["_actor","_peer"];
			if ((_peer select 0) == leader _grp && { (_peer select 1) == _grp }
				&& { (_peer select 4) == leader _grp }
				&& { ([_actor,"via",""] call bcombat_fnc_cover_field) == "doMove" }) then {
				_candidate = _peer;
			};
		};
		{
			_x params ["_unit","_previous","_cover"];
			if (_candidate isNotEqualTo [] && { (_candidate select 2) distance2D (_previous select 2) < 0.1 }) then {
				_previous set [3,-2];
				((_unpublished select 0) select 3) pushBack [_unit,_previous];
			} else {
				_cover deleteAt "routePeer";
			};
		} forEach _earlier;
	};
	{
		[bcombat_fnc_cover_confirm_departure, _x, 0.12] call CBA_fnc_waitAndExecute;
	} forEach _unpublished;
	// The departing member can be later in the roster. Only its named
	// peer can discount that first native MOVE. Never reset an earlier veto.
	{
		_x params ["_actor","_watch"];
		if (_actor != _named) then {
			_watch params ["_alignment","_through"];
			_alignment set [3,-2];
			if (_through) then {
				(_actor getVariable "bcombat_hop") set ["routeReplacement",true];
			};
		};
	} forEach _waiting;
};

// True when bCombat's own order still stands: no busy command (HEAL, GET IN, ...) and, if the unit moves,
// the planned destination is _destination. A mission or player order that replaced it fails this check.
// _attackKeeps: an engine ATTACK does not replace the move. The cover move goes first; the ATTACK stays
// the soldier's command underneath and resumes once the move has ended.
bcombat_fnc_owner_move_intact = {
	params ["_unit", "_destination", ["_attackKeeps", false]];

	if ([_unit] call bcombat_fnc_is_command_busy) exitWith { false };
	private _cmd = currentCommand _unit;
	if (_attackKeeps && { _cmd in bcombat_engine_attack_commands }) exitWith { true };
	!(_cmd in ["MOVE", "ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"]) || {
		(expectedDestination _unit) params [["_planned", []], ["_mode", ""]];
		_mode == "DoNotPlan" || { _planned isNotEqualTo [] && { _planned distance2D _destination <= 2 } }
	}
};

// --- Hearing scout ---

// A scout walks to a heard position (hearing.sqf). Its doMove is the engine's to finish: a subordinate returns to
// formation by itself after it (command_ownership.md §2.2). So the scout claims no command and releases nothing;
// it holds the soldier's movement by time alone, so that no other side system sends the soldier elsewhere
// meanwhile (owner_may_act) and the initiative layer leaves it alone.
bcombat_fnc_scout_begin = {
	if (canSuspend) exitWith { [bcombat_fnc_scout_begin, _this] call CBA_fnc_directCall };
	params [["_unit", objNull, [objNull]], ["_destination", [], [[]]], ["_until", 0, [0]]];

	// The investigate cooldown (15 s) is shorter than the hold, so a soldier can be sent again before the
	// maintenance tick has dropped its ended scout; log that one's release first.
	_unit setVariable ["bcombat_cover_retry", nil];
	[_unit] call bcombat_fnc_scout_expire;
	private _scout = ([_unit] call bcombat_fnc_owner_record) get "scout";
	_scout set ["until", _until];
	_scout set ["trigger", "sound"];
	[_unit, "scout", "moving", "doMove", format ["%1 m", round (_unit distance2D _destination)]] call bcombat_fnc_owner_log;
};

// True while a scout holds the soldier's movement.
bcombat_fnc_scout_active = {
	params [["_unit", objNull, [objNull]]];

	private _record = _unit getVariable "bcombat_owner";
	!isNil "_record" && { time < ((_record getOrDefault ["scout", createHashMap]) getOrDefault ["until", -1]) }
};

// The maintenance tick drops a scout whose hold has ended. Its end needs no command, so this only keeps the record
// and the decision log tidy; scout_active reads the time itself. The tick is scheduled, so the check and the drop
// run as one step: a scout begun between them would be dropped with the ended one.
bcombat_fnc_scout_expire = {
	if (canSuspend) exitWith { [bcombat_fnc_scout_expire, _this] call CBA_fnc_directCall };
	params [["_unit", objNull, [objNull]]];

	private _record = _unit getVariable "bcombat_owner";
	if (isNil "_record") exitWith {};
	private _scout = _record getOrDefault ["scout", createHashMap];
	if (count _scout == 0 || { time < (_scout getOrDefault ["until", -1]) }) exitWith {};
	[_unit, "scout", "released", "none", "expired"] call bcombat_fnc_owner_log;
	_record set ["scout", createHashMap];
	[_unit, _record] call bcombat_fnc_owner_compact;
};

// --- Cover activity ---

bcombat_fnc_cover_field = {
	params ["_unit", "_field", "_default"];

	private _record = _unit getVariable "bcombat_owner";
	if (isNil "_record") exitWith { _default };
	(_record get "cover") getOrDefault [_field, _default]
};

// True while the soldier is on its way to cover (from task_set until the move task's cleanup).
bcombat_fnc_cover_moving = {
	params ["_unit"];
	([_unit, "movingTo", []] call bcombat_fnc_cover_field) isNotEqualTo []
};

// The cover position while moving, else [].
bcombat_fnc_cover_target = {
	params ["_unit"];
	[_unit, "movingTo", []] call bcombat_fnc_cover_field
};

// Destination of the doMove the cover task issued, else [].
bcombat_fnc_cover_issued_move = {
	params ["_unit"];
	[_unit, "issuedMove", []] call bcombat_fnc_cover_field
};

// The hold array (see "hold" at the top) while cover holds the movement order, else [].
bcombat_fnc_cover_hold = {
	params ["_unit"];
	[_unit, "hold", []] call bcombat_fnc_cover_field
};

// task_set accepted a cover move. _trigger is kept for the decision log, and _haltEpoch (-1 for none) when the halt
// posture asked for it. A pending task from a STOP might still yield before issue.
bcombat_fnc_cover_begin = {
	params ["_unit", "_pos", ["_trigger", "direct"], ["_haltEpoch", -1], ["_fromStop", false]];

	private _cover = ([_unit] call bcombat_fnc_owner_record) get "cover";
	if (_fromStop) then {
		private _policy = createHashMap;
		{ if (_x in _cover) then { _policy set [_x, _cover get _x]; }; } forEach ["trigger", "contactGroup", "halt"];
		_cover set ["heldPolicy", _policy];
	};
	_cover set ["movingTo", _pos];
	_cover set ["trigger", _trigger];
	if (_trigger == "contact") then { _cover set ["contactGroup", group _unit]; } else { _cover deleteAt "contactGroup"; };
	if (_haltEpoch >= 0) then { _cover set ["halt", _haltEpoch]; } else { _cover deleteAt "halt"; };
};

// Read the recorded order. The visible command can lag behind doStop.
bcombat_fnc_cover_owns_stop = {
	params ["_unit"];
	private _record = _unit getVariable "bcombat_owner";
	if (isNil "_record") exitWith { false };
	private _move = (_record get "claims") getOrDefault ["move", []];
	((_move param [2, []]) param [0, ""]) == "STOP"
};

// A doStop can still show the old command during the watcher's own frames.
// A veto must not discard the only record able to release that STOP.
bcombat_fnc_cover_stop_pending = {
	params ["_unit"];
	private _record = _unit getVariable "bcombat_owner";
	if (isNil "_record") exitWith { false };
	private _move = (_record get "claims") getOrDefault ["move", []];
	((_move param [2, []]) param [0, ""]) == "STOP" && { diag_frameNo - (_move select 3) <= bcombat_owner_own_frames }
};

// Change the policy on an accepted contact walk or stop without replacing its
// command, anchor or reservation.
bcombat_fnc_cover_adopt = {
	params ["_unit", "_trigger", ["_epoch", -1]];
	private _cover = ([_unit] call bcombat_fnc_owner_record) get "cover";
	_cover set ["trigger", _trigger];
	_cover deleteAt "contactGroup";
	if (_epoch >= 0) then { _cover set ["halt", _epoch]; };
	[_unit, "cover", "retained", "none", "adopted contact cover"] call bcombat_fnc_owner_log;
};

// The group's halt epoch the current cover request was taken in, or -1 when the halt posture did not ask
// for it.
bcombat_fnc_cover_halt_epoch = {
	params ["_unit"];
	[_unit, "halt", -1] call bcombat_fnc_cover_field
};

// One live relationship at departure. Never lend the route to someone
// merely present in the group or to a follower who joined in the gap.
bcombat_fnc_cover_route_peer = {
	params ["_unit", "_anchor", "_prior", "_shared"];
	private _group = group _unit;
	if (!local _group || { !local _unit }) exitWith { [] };
	if (_shared && { leader _group == _unit || { count formationMembers _unit >= 3 } }) exitWith {
		private _attached = formationMembers _unit - [_unit];
		if (count _attached >= 2) exitWith {
			// After this detour any direct follower could carry the route.
			// Do not extend a claim to soldiers who attached after issue.
			if (_attached findIf {
				!local _x || { !alive _x } || { isPlayer _x } || { group _x != _group }
					|| { formLeader _x != _unit } || { formationLeader _x != _unit }
			} >= 0) exitWith { [] };
			[objNull, _group, _prior select [0, 2], diag_frameNo, leader _group, _attached]
		};
		if (count _attached != 1) exitWith { [] };
		private _mate = _attached select 0;
		if (!local _mate || { !alive _mate } || { formLeader _mate != _unit } || { formationLeader _mate != _unit }) exitWith { [] };
		[_mate, _group, _prior select [0, 2], diag_frameNo, _unit]
	};

	// The pair can separate twice before the first detour is over.
	// Carry the same live relationship back on the promoted member's
	// claim. An isolated nominal leader cannot pass it on again.
	if (_shared) exitWith {
		private _first = leader _group;
		if (count formationMembers _unit != 1 || { count units _group != 2 }
			|| { !local _first } || { !alive _first }) exitWith { [] };
		private _peer = [_first, "routePeer", []] call bcombat_fnc_cover_field;
		if ((_peer param [0, objNull]) != _unit || { (_peer select 1) != _group }
			|| { (_peer select 3) == -2 } || { (_peer select 4) != _first }
			|| { (_peer select 2) distance2D _prior >= 0.1 }) exitWith { [] };
		[_first, _group, _prior select [0, 2], diag_frameNo, _first]
	};

	if (isNull _anchor || { _anchor == _unit } || { !local _anchor } || { !alive _anchor }
		|| { group _anchor != _group } || { _anchor != formLeader _unit } || { _anchor != formationLeader _unit }
		|| { currentCommand _anchor != "MOVE" }) exitWith { [] };
	private _route = [_anchor, expectedDestination _anchor] call bcombat_fnc_cover_waypoint_alignment;
	if !(_route param [1, false]) exitWith { [] };
	[_anchor, _group, _route select 0, diag_frameNo, leader _group]
};

// The cover task takes the movement order just before its doMove. A hold already recorded (a new cover move
// from a hold) is replaced; the task inherits its anchor and prior move first.
bcombat_fnc_cover_claim_move = {
	params ["_unit", "_anchor", "_destination", "_priorMove", ["_sharedRoute", false]];

	private _record = [_unit] call bcombat_fnc_owner_record;
	(_record get "claims") set ["move", ["cover", time, [], -1]];
	private _cover = _record get "cover";
	// The first subsequent claim consumes the observation. Never
	// propagate an isolated return through a chain of further detours.
	if ("recentRoute" in _cover) then {
		_cover deleteAt "recentRoute";
		if (_sharedRoute && { count formationMembers _unit == 1 }) then { _cover set ["resumed",true]; };
	};
	_cover deleteAt "heldPolicy";
	_cover deleteAt "routePeer";
	_cover deleteAt "anchorMove";
	private _peer = [_unit, _anchor, _priorMove, _sharedRoute] call bcombat_fnc_cover_route_peer;
	if (_peer isNotEqualTo []) then {
		_cover set ["routePeer", _peer];
		[group _unit, true] call bcombat_fnc_owner_watch_group;
	};
	// A second walk from a hold inherits the original route with the prior move.
	if (_sharedRoute) then { _cover set ["routeGroup", group _unit]; };
	if (_priorMove isEqualTo []) then { _cover deleteAt "routeGroup"; };
	_cover set ["hold", [_anchor, _destination, _priorMove]];
	// A new hold logs its retained reasons afresh.
	_cover deleteAt "retained";
};

bcombat_fnc_cover_issue_move = {
	params ["_unit", "_pos", ["_stance", "Up"], ["_via", "doMove"]];
	private _cover = ([_unit] call bcombat_fnc_owner_record) get "cover";
	_cover set ["issuedMove", _pos];
	_cover set ["moveStance", _stance];
	_cover set ["via", _via];
	_cover deleteAt "inHop";
};

// A direct hop (lib/hop.sqf) carried the move in _stance, which the move's cleanup releases like a doMove's "Up".
// "inHop" keeps stance_set from flipping to "Up" in the 0.05 s gap between hop_end and task_move_to_cover waking up.
bcombat_fnc_cover_note_hop = {
	params ["_unit", "_stance"];
	private _cover = ([_unit] call bcombat_fnc_owner_record) get "cover";
	_cover set ["hopStance", _stance];
	_cover set ["inHop", true];
};

// Arrival: the hold may end once _holdUntil has passed and the threat lets the soldier go
// (bcombat_fnc_cover_exit_reason), and never lasts past _maxHold. _quiet is the soldier's quiet window and _threat
// what the move fled. A later call that leaves them out (a test moving the deadlines) keeps the recorded ones.
// Returns false when there is no hold any more: a new order released it after the arrival doStop. Unscheduled, so
// that release cannot land between the check and the update.
bcombat_fnc_cover_hold_begin = {
	if (canSuspend) exitWith { [bcombat_fnc_cover_hold_begin, _this] call CBA_fnc_directCall };
	params ["_unit", "_holdUntil", "_maxHold", ["_quiet", -1], "_threat"];

	private _hold = [_unit] call bcombat_fnc_cover_hold;
	if (_hold isEqualTo [] || { !([_unit, "move"] call bcombat_fnc_owner_holds) }) exitWith { false };
	private _anchor = _hold param [0, objNull];
	if (_quiet < 0) then { _quiet = _hold param [5, bcombat_cover_quiet_default]; };
	if (isNil "_threat") then { _threat = _hold param [6, objNull]; };
	_hold set [3, _holdUntil];
	_hold set [4, _maxHold];
	_hold set [5, _quiet];
	_hold set [6, _threat];
	if (count _hold < 8) then {
		_hold set [7, [-1, _unit distance2D _anchor] select (!isNull _anchor && { _anchor != _unit })];
		_hold set [8, -1];
	};
	true
};

// The covered rejoin's deadline: until then the hold waits for a squadmate's covering fire.
// -1 ends the wait. The hold array is the record's own, so this updates it in place.
bcombat_fnc_cover_hold_wait = {
	params ["_unit", "_until"];

	private _hold = [_unit] call bcombat_fnc_cover_hold;
	if (count _hold < 9) exitWith {};
	_hold set [8, _until];
};

// The move task's cleanup: the move is over, whether or not a hold follows. Without a claim the request is
// over too.
bcombat_fnc_cover_end_move = {
	params ["_unit"];

	private _record = _unit getVariable "bcombat_owner";
	if (isNil "_record") exitWith {};
	private _cover = _record get "cover";
	_cover deleteAt "movingTo";
	_cover deleteAt "issuedMove";
	_cover deleteAt "moveStance";
	_cover deleteAt "via";
	_cover deleteAt "hopStance";
	_cover deleteAt "inHop";
	// A pending replacement might end before taking over the prior hold.
	private _policy = _cover deleteAt "heldPolicy";
	private _held = "move" in (_record get "claims");
	if (!_held || { !isNil "_policy" }) then {
		_cover deleteAt "trigger";
		_cover deleteAt "contactGroup";
		_cover deleteAt "halt";
		if (_held) then { { _cover set [_x, _y]; } forEach _policy; };
	};
	[_unit, _record] call bcombat_fnc_owner_compact;
};

// task_rejoin keeps the claim because bCombat cannot command the soldier yet. Logs once per reason, since the
// maintenance tick asks again every few seconds.
bcombat_fnc_cover_log_retained = {
	params ["_unit", "_reason"];

	private _record = _unit getVariable "bcombat_owner";
	if (isNil "_record") exitWith {};
	private _cover = _record get "cover";
	if ((_cover getOrDefault ["retained", ""]) == _reason) exitWith {};
	_cover set ["retained", _reason];
	[_unit, "cover", "retained", "none", _reason] call bcombat_fnc_owner_log;
};
