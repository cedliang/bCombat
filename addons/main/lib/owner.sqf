// ----------------------------------------
// bCombat Library: owner.sqf
// ----------------------------------------
// The per-soldier owner record: what bCombat holds on a soldier beyond a running task script,
// and for which activity. It is machine-local, like the engine state it describes, and locality loss drops it
// without issuing commands. A soldier bCombat holds nothing on has no record. Every bCombat action asks one
// admission rule before it acts, bcombat_fnc_owner_may_act (below), which knows the running task and every holder.
//
// bcombat_owner (HashMap):
//   "claims" resource -> [activity, since, value, frame]
//            Step 1 has one resource, "move" (the movement order). The cover activity takes it just before
//            its doMove and keeps it through the hold until task_rejoin releases it. value is the command
//            bCombat last issued under the claim (["MOVE", pos] or ["STOP", pos]) and frame its diag_frameNo,
//            so that a change by anyone else can be told apart from bCombat's own.
//   "cover"  the cover activity's state:
//            "movingTo"   cover position, from task_set until the move task's cleanup
//            "issuedMove" destination of the doMove the task issued
//            "search"     generation of an interrupted voluntary search, while its prior point is owed
//            "routeGroup" group whose shared waypoint move the hold interrupted, if any
//            "episode"    original duty, area, deadlines and recent openings across voluntary transfers
//            "review"     [duty, plan] for a first incoming claim. Empty plan until ordinary expiry.
//                         Discarding this record spends the opportunity. Never recreate it on a hold.
//            "hold"       [anchor, destination, priorMove, holdUntil, maxHold, quiet, threat, anchorDist0,
//                         coverWaitUntil]. The first three are
//                         set with the claim, the rest on arrival (the cover hold): the earliest release, the cap, the
//                         soldier's quiet window, the threat the move fled, the anchor's distance at arrival (-1
//                         without one) and the covered rejoin's deadline (-1 while not waiting).
//            "handback"   only [anchor, destination, priorMove] after leaving a combat Halt. The claim still
//                         guards a pending STOP cleanup. No hold, spot or reservation survives.
//            "trigger"    what asked for the move, for the decision log; kept until the move ends without a
//                         claim or the claim is released
//            "halt"       the group's halt epoch when the halt posture asked for the move
//                         (bcombat_fnc_group_halt_state); kept and dropped with "trigger". Its hold ends once the
//                         epoch has moved on
//            "haltPoint"  perceived point at admission or renewal, for the local eye-height check
//            "haltPose"   weak stance requested by the idle hold review, until another owner takes it
//            "edge"       spent the one walk inside this hold (no new movement claim or deadline)
//            "leans"      native leans entered on this hold; each restore leaves a sideways residual (lib/lean.sqf)
//            "heldPolicy" release rules of a prior hold while its replacement is still pending
//            "retained"   the reason last logged for keeping the claim (see "retained" below)
//            "lock"       "hold" or "brake" while a speed cap holds the soldier, because his squad has no leader and
//                         a STOP would not be taken (bcombat_fnc_cover_lock). The claim still reads ["STOP", pos]
//            "lockOrder"  the command and plan he last showed under the lock, before anybody could order him
//   "peek"   a local initiative step, with its script handle until the first cleanup.
//            A surviving leader plan can be identified at cover claim. No movement reservation.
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
//   moving     the doMove is issued and the movement order claimed
//   abandoned  the move ended before arrival. reason: what ended it. If another order took over, the claim is
//              dropped at once; otherwise a released or retained entry follows
//   arrived    reached cover with no anchor or prior move to return to, so no hold
//   holding    reached cover and stopped there. reason: the soldier's quiet window
//   pulsed     interrupted ATTACK at a quiet Halt, restoring the individual mode in the same call
//   ended      left a Halt position. The ordinary hand-back can still be pending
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
	_claims set [_resource, _claim];
	if ((_value param [0, ""]) == "STOP") then {
		[group _unit] call bcombat_fnc_owner_watch_group;
	};
};

// Leave a changed mission speed alone. Loss of locality retains only
// this machine's restoration snapshot until the soldier returns.
bcombat_fnc_cover_unpause = {
	params ["_unit", "_why"];
	if (!local _unit || { isNil { _unit getVariable "bcombat_cover_pause" } }) exitWith {};
	private _locked = [_unit] call bcombat_fnc_cover_locked;
	if (_locked) then { [_unit] call bcombat_fnc_cover_lock_forget; };
	[_unit, "bcombat_cover_pause"] call bcombat_fnc_restore_ai_state;
	if (_locked) then {
		[_unit, "cover", "unlocked", "none", _why] call bcombat_fnc_owner_log;
	} else {
		[_unit, "attack", "resumed", "none", _why] call bcombat_fnc_owner_log;
	};
};

// --- Cover without a leader ---

// The states of bCombat's own actions that can cap the speed over or under a lock.
bcombat_speed_state_keys = ["bcombat_stop_ai_state", "bcombat_hop_ai_state", "bcombat_task_ai_state"];

// The speed cap beneath bCombat's running actions, that is the lock's or the mission's, and whether one of them hides it.
bcombat_fnc_speed_beneath = {
	params ["_unit"];
	private _speed = getForcedSpeed _unit;
	private _hidden = false;
	{
		(_unit getVariable [_x, []]) params ["", ["_saved", -1], ["_forced", -1], "", ["_speedSaved", false]];
		if (_speedSaved && { _forced == _speed }) then { _speed = _saved; _hidden = true; };
	} forEach bcombat_speed_state_keys;
	[_speed, _hidden]
};

bcombat_fnc_cover_locked = {
	params ["_unit"];
	([_unit, "lock", ""] call bcombat_fnc_cover_field) != ""
};

// The mission's own speed cap. The lock is none, so a hop may start from it and lift it in its first frame.
bcombat_fnc_mission_speed = {
	params ["_unit"];
	if ([_unit] call bcombat_fnc_cover_locked) exitWith { (_unit getVariable ["bcombat_cover_pause", []]) param [1, -1] };
	getForcedSpeed _unit
};

// Holds the soldier where he stands while nobody leads his squad and no doStop is taken. The speed cap leaves aiming, fire and
// PATH alone, so a PATH lock of the mission stays the mission's in every order. It uses the snapshot of the pause in
// cover (bcombat_fnc_cover_attack_check), which every release of the claim gives back.
// _kind "hold" is the cover hold under the claim, "brake" only stops him for his next hop.
bcombat_fnc_cover_lock = {
	params ["_unit", "_pos", ["_kind", "hold"]];
	private _cover = ([_unit] call bcombat_fnc_owner_record) get "cover";
	if (_kind == "hold") then { [_unit, "move", ["STOP", _pos]] call bcombat_fnc_owner_note_issued; };
	private _locked = "lock" in _cover;
	// Before the lock is on record: giving a pause back forgets the lock it finds there.
	if (!_locked) then { [_unit, "lock"] call bcombat_fnc_cover_unpause; };
	// His plan is still the one from before the hop, and no doStop replaces it. Arma would set him back on it, all the way in
	// one frame, as soon as MOVE is his again. A plan that ends where he stands does not.
	_unit setDestination [ASLToAGL getPosASL _unit, "DoNotPlan", true];
	_cover set ["lock", _kind];
	_cover set ["lockOrder", [currentCommand _unit, (expectedDestination _unit) select [0, 2]]];
	if (_locked) exitWith {};
	// A hop or the walk still caps the speed at this moment. Save what they found, not what they set.
	private _speed = ([_unit] call bcombat_fnc_speed_beneath) select 0;
	[_unit, "bcombat_cover_pause", [], true, bcombat_cover_pause_speed] call bcombat_fnc_save_ai_state;
	(_unit getVariable "bcombat_cover_pause") set [1, _speed];
	_unit forceSpeed bcombat_cover_pause_speed;
	[_unit, "cover", "locked", "forceSpeed", _kind] call bcombat_fnc_owner_log;
};

// Data only, also for a soldier this machine has just lost: a throw begun under the lock must not give the lock back.
bcombat_fnc_cover_lock_forget = {
	params ["_unit"];
	private _record = _unit getVariable "bcombat_owner";
	private _pause = _unit getVariable ["bcombat_cover_pause", []];
	if (isNil "_record" || { _pause isEqualTo [] }) exitWith {};
	private _cover = _record get "cover";
	if !("lock" in _cover) exitWith {};
	_cover deleteAt "lock";
	_cover deleteAt "lockOrder";
	{
		private _state = _unit getVariable [_x, []];
		if ((_state param [1, -1]) == bcombat_cover_pause_speed) then { _state set [1, _pause select 1]; };
	} forEach bcombat_speed_state_keys;
};

// Nobody can order him while the squad has no leader. So a command that differs from his last one there is the new
// leader's or the mission's. Formation, an ATTACK and the group's own waypoint are none.
bcombat_fnc_cover_lock_free = {
	params ["_unit"];
	if ([_unit] call bcombat_fnc_is_leaderless) exitWith { true };
	([_unit, "lockOrder", ["", []]] call bcombat_fnc_cover_field) params ["_before", "_plan"];
	private _cmd = currentCommand _unit;
	if (_cmd == "STOP") exitWith { _before == "STOP" };
	if (_cmd == "" || { _cmd in bcombat_engine_attack_commands }) exitWith { true };
	if (_cmd != "MOVE") exitWith { false };
	private _now = (expectedDestination _unit) select [0, 2];
	[_unit] call bcombat_fnc_in_formation || { _before == "MOVE" && { _now isEqualTo _plan } }
		|| { ([_unit, _now] call bcombat_fnc_cover_waypoint_alignment) param [1, false] }
};

// Reviews a hold under the lock. Returns true while it stands. Otherwise it is over, and the soldier has his speed back:
// either released without a command, since there is no STOP to clear, or passed on to the STOP of any other hold.
bcombat_fnc_cover_lock_review = {
	if (canSuspend) exitWith { [bcombat_fnc_cover_lock_review, _this] call CBA_fnc_directCall };
	params ["_unit"];

	private _led = !([_unit] call bcombat_fnc_is_leaderless);
	([_unit] call bcombat_fnc_speed_beneath) params ["_speed", "_hidden"];
	private _why = switch (true) do {
		case ([_unit] call bcombat_fnc_grenade_evading): { "grenade" };
		case (!([_unit] call bcombat_fnc_in_scope)): { "out of scope" };
		case (!bcombat_allow_driven_movement || { bcombat_leaderless_cover <= 0 }): { "switched off" };
		case (isNil { _unit getVariable "bcombat_cover_pause" } || { _speed != bcombat_cover_pause_speed }): { "new speed" };
		case (!([_unit] call bcombat_fnc_is_ai_unit)): { [_unit] call bcombat_fnc_describe_ineligibility };
		// A throw stands him still by a cap of its own.
		case (!_hidden && { !([_unit] call bcombat_fnc_can_reposition) }): { [_unit] call bcombat_fnc_describe_ineligibility };
		case (!([_unit] call bcombat_fnc_cover_at_hold)): { "left position" };
		// A return to formation from a new player leader would look like the formation he is in. So a player gets him free,
		// with whatever order he has by then, and never under a STOP.
		case (_led && { [_unit] call bcombat_fnc_is_player_led }): { "player leads" };
		case (_led && { !([_unit] call bcombat_fnc_cover_lock_free) }): { "new order" };
		default { "" };
	};
	if (_why != "") exitWith {
		[_unit, "cover", "released", "none", _why] call bcombat_fnc_owner_log;
		[_unit, "move"] call bcombat_fnc_owner_release;
		[_unit] call bcombat_fnc_cover_blacklist_release;
		false
	};
	private _cover = (_unit getVariable "bcombat_owner") get "cover";
	if (!_led) exitWith {
		_cover set ["lockOrder", [currentCommand _unit, (expectedDestination _unit) select [0, 2]]];
		true
	};
	// Arma has named a leader, so a STOP is taken again. From here on this is the hold of any squad.
	private _hold = _cover get "hold";
	if (currentCommand _unit == "MOVE" && { ([_unit, expectedDestination _unit] call bcombat_fnc_cover_waypoint_alignment) param [1, false] }) then {
		_cover set ["routeGroup", group _unit];
	};
	[_unit, _hold select 1, "STOP"] call bcombat_fnc_owner_move_order;
	[_unit, "leader named"] call bcombat_fnc_cover_unpause;
	[_unit, "cover", "retained", "doStop", "leader named"] call bcombat_fnc_owner_log;
	[_unit, _hold] call bcombat_fnc_cover_attack_watch;
	// Once the STOP shows. A hold already over ends here, not with the next sweep.
	[{
		params ["_unit", "_hold"];
		if (!local _unit || { !(([_unit] call bcombat_fnc_cover_hold) isEqualRef _hold) }) exitWith {};
		if (!([_unit] call bcombat_fnc_has_task) || { ([_unit] call bcombat_fnc_task_get_name) == "bcombat_fnc_task_fire" }) then {
			[_unit, bcombat_leaderless_cover == 2] call bcombat_fnc_task_rejoin;
		};
	}, [_unit, _hold], 0.3] call CBA_fnc_waitAndExecute;
	false
};

// One callback chain on the hold it began with, so that an old one can never end a successor.
bcombat_fnc_cover_lock_check = {
	params ["_unit", "_hold"];
	if (!local _unit || { !alive _unit } || { !(([_unit] call bcombat_fnc_cover_hold) isEqualRef _hold) }
		|| { !([_unit] call bcombat_fnc_cover_locked) }) exitWith {};
	if ([_unit] call bcombat_fnc_cover_lock_review) then {
		[bcombat_fnc_cover_lock_check, _this, bcombat_cover_lock_interval] call CBA_fnc_waitAndExecute;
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
		[_unit, "release"] call bcombat_fnc_cover_unpause;
		[_unit] call bcombat_fnc_corner_release;
		private _cover = _record get "cover";
		if ("haltPoint" in _cover) then { _cover deleteAt "haltPoint"; [_unit, _cover] call bcombat_fnc_cover_drop_stance; };
		// Without its snapshot cover_unpause leaves a lock on record, and a later one would then cap nothing. For a soldier
		// this machine has just lost it stays: bcombat_fnc_cover_lock_forget still has to read it (unit.sqf).
		if (local _unit) then {
			_cover deleteAt "lock";
			_cover deleteAt "lockOrder";
		};
		_cover deleteAt "hold";
		_cover deleteAt "handback";
		_cover deleteAt "episode";
		_cover deleteAt "holdAt";
		_cover deleteAt "review";
		_cover deleteAt "looks";
		_cover deleteAt "empties";
		_cover deleteAt "cornerAt";
		_cover deleteAt "blindFrom";
		_cover deleteAt "edge";
		_cover deleteAt "leans";
		_cover deleteAt "routeGroup";
		if ("search" in _cover) then {
			_cover deleteAt "search";
			_unit setVariable ["bcombat_search_move", nil];
		};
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
	_unit setVariable ["bcombat_halt_still", nil];
	_unit setVariable ["bcombat_owner_log", nil];
	_unit setVariable ["bcombat_search_move", nil];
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
	if (bcombat_action_record > 0) then { _this call bcombat_fnc_action_owner; };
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
// [group, newCommand], that does not name the member. A command given to a soldier who already has one fires
// "NO CMD" first, with currentCommand "", and the new command a frame later. The first event can fire inside the
// command, before it returns, so task_rejoin releases the claim before it issues its hand-back.
bcombat_fnc_owner_watch_group = {
	params ["_grp"];

	if (isNull _grp) exitWith {};
	// Two squadmates' scheduled arrivals must not both install it.
	isNil {
		if (isNil { _grp getVariable "bcombat_owner_watch" }) then {
			_grp setVariable ["bcombat_owner_watch", _grp addEventHandler ["CommandChanged", {
				_this call bcombat_fnc_owner_on_command_changed
			}]];
		};
	};
};

// The group left this machine: drop its handler and the mark, so that a group that comes back is watched afresh
// rather than trusting a handler the transfer may not have kept.
bcombat_fnc_owner_unwatch_group = {
	params ["_grp", ["_departing", objNull]];

	if (isNull _grp) exitWith {};
	private _handler = _grp getVariable "bcombat_owner_watch";
	if (isNil "_handler") exitWith {};
	// A solo unit can lose locality before its group. No later unit event
	// will retire those handlers once the last local soldier has left.
	if (local _grp && { (units _grp) findIf { _x != _departing && { local _x } } >= 0 }) exitWith {};
	_grp removeEventHandler ["CommandChanged", _handler];
	_grp setVariable ["bcombat_owner_watch", nil];
	private _watch = _grp getVariable "bcombat_origin_watch";
	if (!isNil "_watch") then {
		// Group locality can turn before the last member loses locality.
		{ [_x] call bcombat_fnc_owner_forget_origins; } forEach units _grp;
		_grp removeEventHandler ["LeaderChanged", _watch select 0];
		_grp removeEventHandler ["UnitLeft", _watch select 1];
		_grp setVariable ["bcombat_origin_watch", nil];
	};
};

// CommandChanged: a local soldier whose claim's last command is bCombat's STOP, and whose command is no longer
// STOP after bCombat's own frames, has a new order. Whoever gave it owns the soldier now. The claim is released at
// once and without commands:
// - AI commands issued from this event crashed the engine before 2.22.
// - A release left to the next task_rejoin would leave can_reposition taking the new STOP for bCombat's own.
// - An engine ATTACK stacks on top of doStop without clearing it (VR probe, December 2026: 3/3 units return to STOP
//   once the target dies), so ATTACK keeps the claim alive until task_rejoin clears the buried STOP with doFollow.
bcombat_fnc_owner_on_command_changed = {
	params ["_grp", ["_event", ""]];

	{
		if (local _x && { !isNil { _x getVariable "bcombat_cover_retry" } } && { !([_x] call bcombat_fnc_in_engine_attack) }) then {
			_x setVariable ["bcombat_cover_retry", nil];
		};
		private _record = _x getVariable "bcombat_owner";
		// A replacement can clear this member synchronously even if the
		// next Move is to the very same point. A sibling's order need not.
		private _search = _x getVariable "bcombat_search_move";
		if (!isNil "_search") then {
			private _cmd = currentCommand _x;
			if (_cmd == "" && { "clearing" in _search }) then {
				_search deleteAt "clearing";
			} else {
				if (_cmd != "MOVE" && { _cmd != "STOP" || { !([_x] call bcombat_fnc_cover_owns_stop) } }) then {
					_x setVariable ["bcombat_search_move", nil];
				};
			};
		};
		// A dead soldier's command change is no order.
		if (!isNil "_record" && { local _x } && { alive _x }) then {
			if ("peek" in _record) then { [_x, _event] call bcombat_fnc_owner_peek_intact; };
			private _claim = (_record get "claims") getOrDefault ["move", []];
			if (
				((_claim param [2, []]) param [0, ""]) == "STOP"
				// Under the lock he has no STOP to lose. bcombat_fnc_cover_lock_review looks for a new order.
				&& { !([_x] call bcombat_fnc_cover_locked) }
				&& { !(currentCommand _x in bcombat_engine_stop_attack_commands) }
				&& { diag_frameNo - (_claim select 3) > bcombat_owner_own_frames }
			) then {
				[_x, _claim select 0, "released", "none", "new order"] call bcombat_fnc_owner_log;
				[_x, "move"] call bcombat_fnc_owner_release;
				// Only the cover activity takes the movement claim in step 1.
				[_x] call bcombat_fnc_cover_blacklist_release;
			};
		};
	} forEach units _grp;
};

// True when bCombat's own order still stands: no busy command (HEAL, GET IN, ...) and, if the unit moves,
// the planned destination is _destination. A mission or player order that replaced it fails this check.
// _attackKeeps: an engine ATTACK does not replace the move. The cover move goes first; the ATTACK stays
// the soldier's command underneath and resumes once the move has ended.
bcombat_fnc_owner_move_intact = {
	params ["_unit", "_destination", ["_attackKeeps", false]];

	if ([_unit] call bcombat_fnc_is_command_busy) exitWith { false };
	// Under the lock the command is still the one from before the leader fell.
	if ([_unit] call bcombat_fnc_cover_locked) exitWith { [_unit] call bcombat_fnc_cover_lock_free };
	private _cmd = currentCommand _unit;
	if (_attackKeeps && { _cmd in bcombat_engine_attack_commands }) exitWith { true };
	// A walk to cover can be ordered to a goal past the spot (bcombat_fnc_cover_walk_goal). Then that is where the plan leads.
	private _past = [_unit, "past", []] call bcombat_fnc_cover_field;
	if (_past isNotEqualTo [] && { ([_unit] call bcombat_fnc_cover_issued_move) isEqualTo _destination }) then { _destination = _past; };
	!(_cmd in ["MOVE", "ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"]) || {
		(expectedDestination _unit) params [["_planned", []], ["_mode", ""]];
		_mode == "DoNotPlan" || { _planned isNotEqualTo [] && { _planned distance2D _destination <= 2 } }
	}
};

bcombat_fnc_owner_forget_origins = {
	params ["_unit"];
	[_unit] call bcombat_fnc_cover_spend_review;
	_unit setVariable ["bcombat_search_move", nil];
	[_unit] call bcombat_fnc_owner_forget_peek;
};

// Movement evidence is valid only while this machine observes the original group.
bcombat_fnc_owner_watch_origin = {
	params ["_grp"];
	[_grp] call bcombat_fnc_owner_watch_group;
	// Even a change and return between two maintenance samples breaks continuity.
	if (isNil { _grp getVariable "bcombat_origin_watch" }) then {
		_grp setVariable ["bcombat_origin_watch", [
			_grp addEventHandler ["LeaderChanged", {
				{ [_x] call bcombat_fnc_owner_forget_origins; } forEach units (_this select 0);
			}],
			_grp addEventHandler ["UnitLeft", { [_this select 1] call bcombat_fnc_owner_forget_origins; }]
		]];
	};
};

// Never infer authorship from its point. Check that a recorded issue still
// belongs to this soldier on this machine, including after an interruption.
bcombat_fnc_owner_origin_local = {
	params ["_unit", "_origin"];
	private _leader = leader _unit;
	_unit == (_origin get "unit") && { group _unit == (_origin get "group") } && { local group _unit }
		&& { !isNil { (group _unit) getVariable "bcombat_origin_watch" } }
		&& { _leader == (_origin get "leader") } && { !([_unit] call bcombat_fnc_is_player_led) }
		&& { [_unit] call bcombat_fnc_is_ai_unit } && { [_unit] call bcombat_fnc_can_reposition }
		&& { _unit == _leader || { [_leader] call bcombat_fnc_is_ai_unit } }
		&& { !([_unit] call bcombat_fnc_in_engine_attack) }
};

bcombat_fnc_owner_origin_planned = {
	params ["_unit", "_origin"];
	if (currentCommand _unit != "MOVE") exitWith { false };
	(expectedDestination _unit) params ["_point", "_mode"];
	_mode == "LEADER PLANNED" && { _point distance2D (_origin get "point") < 0.1 }
};

// --- Initiative steps ---

bcombat_fnc_owner_has_peek = {
	params ["_unit"];
	private _record = _unit getVariable "bcombat_owner";
	!isNil "_record" && { "peek" in _record }
};

bcombat_fnc_owner_forget_peek = {
	params ["_unit"];
	private _record = _unit getVariable "bcombat_owner";
	if (isNil "_record" || { !("peek" in _record) }) exitWith {};
	private _peek = _record deleteAt "peek";
	if ("task" in _peek) then {
		private _reason = ["lost movement authority", "arrival observation ended"] select ("settling" in _peek);
		[_unit, "peek", "released", "none", _reason, "initiative"] call bcombat_fnc_owner_log;
	};
	[_unit, _record] call bcombat_fnc_owner_compact;
};

// A clear always ends movement authority, even on a same-point replacement.
bcombat_fnc_owner_peek_move = {
	params ["_unit", "_handle", "_pos"];
	private _group = group _unit;
	[_group] call bcombat_fnc_owner_watch_origin;
	private _record = [_unit] call bcombat_fnc_owner_record;
	_record set ["peek", createHashMapFromArray [
		["unit", _unit], ["group", _group], ["leader", leader _unit],
		["task", _handle], ["point", +_pos]
	]];
	[_unit, "peek", "moving", "doMove", "shift", "initiative"] call bcombat_fnc_owner_log;
	[_unit] call bcombat_fnc_order_own;
	_unit doMove _pos;
};

// A notification, maintenance or the walk can see MOVE before the first
// plan. Keep observing only a live walk. Pending grants no authority.
bcombat_fnc_owner_peek_intact = {
	params ["_unit", ["_event", ""]];
	private _record = _unit getVariable "bcombat_owner";
	if (isNil "_record" || { !("peek" in _record) }) exitWith { false };
	private _peek = _record get "peek";
	private _cmd = currentCommand _unit;
	// CommandChanged is group-wide. Once the soldier has cleared, a Move
	// visible on a sibling alone need not cancel the look. If nobody has
	// the Move it may already have been cancelled, so still withdraw.
	private _newMove = _event == "MOVE" && {
		_cmd != "" || { !("cleared" in _peek) } || { !unitReady _unit }
			|| { (units group _unit) findIf { currentCommand _x == "MOVE" } < 0 }
	};
	// A new personal Move can detach the soldiers who rejoined this
	// leader without ever clearing its MOVE in a callback. Losing all
	// of those followers on a Move makes even an equal point uncertain.
	if (_newMove && { "followers" in _peek }
		&& { (_peek get "followers") findIf { formLeader _x == _unit } < 0 }) exitWith {
		[_unit] call bcombat_fnc_owner_forget_peek;
		false
	};
	if (_event == "JOIN" && { leader _unit == _unit }) then {
		private _followers = formationMembers _unit - [_unit];
		if (_followers isNotEqualTo []) then { _peek set ["followers", _followers]; };
	};
	if (!([_unit, _peek] call bcombat_fnc_owner_origin_local)
		|| { !bcombat_allow_cover || { !(_unit checkAIFeature "COVER") } }) exitWith {
		[_unit] call bcombat_fnc_owner_forget_peek;
		false
	};
	private _settling = "settling" in _peek;
	if (!_settling && { [_unit, _peek] call bcombat_fnc_owner_origin_planned }) exitWith {
		_peek set ["planned", true];
		true
	};
	(expectedDestination _unit) params ["_point", "_mode"];
	if (_cmd == "MOVE" && { _mode == "DoNotPlan" } && { "task" in _peek && { !("planned" in _peek) } }) exitWith { false };

	// The last stride can outlive the plan and even MOVE. At the transition
	// DoNotPlan still names the old point. Once the command clears Arma can
	// zero it. Never accept a new MOVE or restore a stop or cover handoff.
	if ("planned" in _peek && { "task" in _peek }
		&& { !isNull (_peek get "task") }
		&& { ((_unit getVariable ["bcombat_task", []]) param [0, scriptNull]) isEqualTo (_peek get "task") }
		&& { !_newMove && { _mode == "DoNotPlan" } }
		&& { _cmd == "" || { _cmd == "MOVE" && { !("cleared" in _peek) } } }
		&& { _unit distance2D (_peek get "point") <= 1.25 }
		&& { _point distance2D (_peek get "point") < 0.1 || { _settling && { _cmd == "" } && { _point distance2D [0,0] == 0 } } }) exitWith {
		if (!_settling) then {
			_peek set ["settling", time + 0.5];
			[_unit, "peek", "settling", "none", "plan ended near step", "initiative"] call bcombat_fnc_owner_log;
		};
		if (_cmd == "") then { _peek set ["cleared", true]; };
		false
	};
	[_unit] call bcombat_fnc_owner_forget_peek;
	false
};

// The deadline bounds the wait for arrival. An ensuing watch has its own limit.
bcombat_fnc_owner_peek_settle_until = {
	params ["_unit", "_handle"];
	private _record = _unit getVariable "bcombat_owner";
	if (isNil "_record" || { !("peek" in _record) }) exitWith { -1 };
	private _peek = _record get "peek";
	if ((_peek getOrDefault ["task", scriptNull]) isNotEqualTo _handle) exitWith { -1 };
	_peek getOrDefault ["settling", -1]
};

// Take cleanup authority before any command. The scheduled walk exit and
// registry cleanup can both get here, including after asynchronous terminate.
bcombat_fnc_owner_end_peek = {
	params ["_unit", "_handle"];
	private _record = _unit getVariable "bcombat_owner";
	if (isNil "_record" || { !("peek" in _record) }) exitWith { false };
	private _peek = _record get "peek";
	if (!("task" in _peek) || { (_peek get "task") isNotEqualTo _handle }) exitWith { false };
	if !([_unit] call bcombat_fnc_owner_peek_intact) exitWith {
		// No observer remains to confirm a pending step after timeout or preemption.
		[_unit] call bcombat_fnc_owner_forget_peek;
		false
	};
	_peek deleteAt "task";
	// Only an original self-led leader can leave a spent step for cover.
	if (_unit != leader _unit) then {
		[_unit] call bcombat_fnc_owner_forget_peek;
	};
	true
};

// At first issue only. Self-follow need not have cleared the leader's
// plan when squadmates rejoined. Never pass the step into a second trip.
bcombat_fnc_owner_take_peek = {
	params ["_unit"];
	private _record = _unit getVariable "bcombat_owner";
	if (isNil "_record" || { !("peek" in _record) }) exitWith { false };
	private _spent = !("task" in (_record get "peek")) && { _unit == leader _unit }
		&& { _unit == formLeader _unit } && { _unit == formationLeader _unit }
		&& { [_unit] call bcombat_fnc_owner_peek_intact };
	[_unit] call bcombat_fnc_owner_forget_peek;
	_spent
};

// --- Voluntary searches ---
//
// Local evidence, never an admission or a resource claim. An investigation's
// 20 s reservation and a pursuit's spent sight have independent lifetimes.
bcombat_search_generation = 0;

bcombat_fnc_search_move = {
	params ["_unit", "_point", "_issuer", "_source", "_observed"];
	private _grp = group _unit;
	private _ldr = leader _grp;
	_unit setVariable ["bcombat_search_move", nil];
	if (((_grp call bcombat_fnc_group_get_waypoint) select 3) && { [_ldr] call bcombat_fnc_is_ai_unit }) then {
		[_grp] call bcombat_fnc_owner_watch_origin;
		bcombat_search_generation = bcombat_search_generation + 1;
		_unit setVariable ["bcombat_search_move", createHashMapFromArray [
			["generation", bcombat_search_generation], ["unit", _unit], ["group", _grp], ["leader", _ldr],
			["point", +_point], ["issuer", _issuer], ["source", _source], ["observed", _observed], ["issued", time]
		]];
	};
	[_unit, _point] call bcombat_fnc_owner_move_order;
};

// A new MOVE reserves the leader at activation. A member may continue
// searching within its leash. Follow only a free leader on the actual route.
bcombat_fnc_search_successor = {
	params ["_unit", "_origin"];
	private _wp = (group _unit) call bcombat_fnc_group_get_waypoint;
	_wp params ["_point", "_radius", "_type"];
	private _ldr = leader _unit;
	if (_type != "MOVE" || { _ldr distance2D _point <= _radius }
		|| { _point distance2D (_origin get "point") < 0.1 }) exitWith { objNull };
	if (_unit == _ldr) exitWith { [_unit] call bcombat_fnc_cover_handback_target };
	if (combatMode group _unit in ["GREEN", "BLUE"]
		|| { [_unit, _origin get "point", _wp] call bcombat_fnc_unit_can_inspect_pos }
		|| { currentCommand _ldr != "MOVE" } || { !([_ldr] call bcombat_fnc_can_reposition) }
		|| { !([_ldr, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act) }
		|| { !(([_ldr, expectedDestination _ldr, _wp] call bcombat_fnc_cover_waypoint_alignment) param [1, false]) }) exitWith { objNull };
	[_unit, _ldr] call bcombat_fnc_cover_handback_target
};

// A new waypoint can arrive after a replay, or without a detour at all.
// The current owner and the live command must agree at the sweep itself.
bcombat_fnc_search_rejoin = {
	if (canSuspend) exitWith { [bcombat_fnc_search_rejoin, _this] call CBA_fnc_directCall };
	params ["_unit"];
	private _origin = _unit getVariable "bcombat_search_move";
	if (isNil "_origin") exitWith { false };
	if !([_unit, _origin] call bcombat_fnc_owner_origin_local) exitWith {
		_unit setVariable ["bcombat_search_move", nil];
		false
	};
	if ([_unit, "move"] call bcombat_fnc_owner_holds || { diag_frameNo <= (_origin get "frame") }) exitWith { false };
	if !([_unit, _origin] call bcombat_fnc_owner_origin_planned) exitWith {
		_unit setVariable ["bcombat_search_move", nil];
		false
	};
	if !([_unit, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act) exitWith { false };
	private _follow = [_unit, _origin] call bcombat_fnc_search_successor;
	if (isNull _follow) exitWith { false };
	_unit setVariable ["bcombat_search_move", nil];
	[_unit, "search", "released", ["doFollow leader", "doFollow self"] select (_follow == _unit), "new waypoint", _origin get "issuer"] call bcombat_fnc_owner_log;
	[_unit] call bcombat_fnc_order_own;
	_unit doFollow _follow;
	true
};

// Both doMove and doStop can synchronously clear the old command. Allow
// one such clear inside the actual issue, never a grace period afterwards.
// Only cover records the resulting command under a movement claim.
bcombat_fnc_owner_move_order = {
	if (canSuspend) exitWith { [bcombat_fnc_owner_move_order, _this] call CBA_fnc_directCall };
	params ["_unit", "_point", ["_coverOrder", ""]];
	private _origin = _unit getVariable "bcombat_search_move";
	if (!isNil "_origin") then {
		if (currentCommand _unit != "") then { _origin set ["clearing", true]; };
		if (_coverOrder == "") then { _origin set ["frame", diag_frameNo]; };
	};
	if (_coverOrder == "STOP") then { doStop _unit; } else { [_unit] call bcombat_fnc_order_own; _unit doMove _point; };
	if (!isNil "_origin") then {
		_origin deleteAt "clearing";
		if (_coverOrder == "" && { currentCommand _unit != "MOVE" }) then { _unit setVariable ["bcombat_search_move", nil]; };
	};
	if (_coverOrder != "") then {
		[_unit, "move", [_coverOrder, _point]] call bcombat_fnc_owner_note_issued;
	};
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
		if (_trigger != "position") then { _cover deleteAt "review"; };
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

// After leaving a combat Halt, ATTACK can hide our STOP even though
// there is no longer a hold. Nobody should inherit that STOP by following.
bcombat_fnc_cover_follow_free = {
	params ["_unit"];
	currentCommand _unit != "STOP" && { ([_unit] call bcombat_fnc_cover_hold) isEqualTo [] }
		&& { !([_unit] call bcombat_fnc_cover_owns_stop) }
};

// The STOP can still need cleanup after native movement has left the
// original position. Never give a later pass by that wall a fresh hold.
bcombat_fnc_cover_at_hold = {
	params ["_unit"];
	private _at = [_unit, "holdAt", []] call bcombat_fnc_cover_field;
	_at isNotEqualTo [] && { _unit distance2D _at <= 3 }
};

// Called inside the owner's unscheduled review, including during ATTACK.
bcombat_fnc_cover_note_departure = {
	params ["_unit"];
	private _cover = (_unit getVariable "bcombat_owner") get "cover";
	if !("holdAt" in _cover) exitWith {};
	_cover deleteAt "holdAt";
	_cover deleteAt "review";
	[_unit, "left position"] call bcombat_fnc_cover_unpause;
	[_unit, "cover", "departed", "none", "outside held position"] call bcombat_fnc_owner_log;
};

// Only the return obligation survives. Someone may still own the command
// below ATTACK, or a stopped leader may have nobody safe to follow. Keep
// the move claim until task_rejoin can tell, without keeping a fictitious
// position, a reservation or a clock to renew.
bcombat_fnc_cover_leave_halt = {
	params ["_unit", "_hold"];
	private _cover = (_unit getVariable "bcombat_owner") get "cover";
	_cover set ["handback", _hold select [0,3]];
	_cover deleteAt "hold";
	_cover deleteAt "halt";
	_cover deleteAt "episode";
	[_unit] call bcombat_fnc_corner_release;
	if ("haltPoint" in _cover) then { _cover deleteAt "haltPoint"; [_unit, _cover] call bcombat_fnc_cover_drop_stance; };
	[_unit] call bcombat_fnc_cover_blacklist_release;
	[_unit, "cover", "ended", "none", "left halt cover"] call bcombat_fnc_owner_log;
};

// A spent sight belongs to this stop, independent of initiative's backoff.
// Remember only the most recent issue per focus, never its position.
bcombat_fnc_cover_note_look = {
	params ["_unit", "_target"];
	private _cover = (_unit getVariable "bcombat_owner") get "cover";
	private _looks = _cover getOrDefault ["looks", []];
	private _index = _looks findIf { _x select 0 == _target };
	if (_index < 0) then { _index = count _looks; };
	_looks set [_index, [_target, time]];
	_cover set ["looks", _looks];
};

// How a look from this hold went, once it is over: [looks in a row that showed nobody, when the last look ended]. Over his cover and round
// its corner count alike (bcombat_fnc_look_spent). A hold that is over already keeps nothing.
bcombat_fnc_cover_note_seen = {
	params ["_unit", "_found"];
	if (!bcombat_dev_body || { !local _unit } || { ([_unit] call bcombat_fnc_cover_hold) isEqualTo [] }) exitWith {};
	[_unit, -1, time] call bcombat_fnc_memory_note_eyes;
	private _cover = (_unit getVariable "bcombat_owner") get "cover";
	(_cover getOrDefault ["empties", [0, -1e6]]) params ["_count", "_at"];
	// A sighting of his squad since then starts the count afresh.
	if ((([_unit] call bcombat_fnc_memory_eyes) select 0) > _at) then { _count = 0; };
	_cover set ["empties", [[_count + 1, 0] select _found, time]];
};

// When a corner was last looked for from this hold (bcombat_fnc_corner_return).
bcombat_fnc_cover_note_corner = {
	params ["_unit"];
	((_unit getVariable "bcombat_owner") get "cover") set ["cornerAt", time];
};

// Since when he has had no view of an enemy at this stop (lib/blind_hold.sqf). It goes with the claim of his next cover move.
bcombat_fnc_cover_note_blind = {
	params ["_unit", "_from"];
	((_unit getVariable "bcombat_owner") get "cover") set ["blindFrom", _from];
};

// Count leans on this stop. Each restore leaves a sideways residual (lib/lean.sqf).
bcombat_fnc_cover_note_lean = {
	params ["_unit"];
	private _record = _unit getVariable "bcombat_owner";
	if (isNil "_record") exitWith {};
	private _cover = _record get "cover";
	_cover set ["leans", (_cover getOrDefault ["leans", 0]) + 1];
};

// moveTo runs underneath STOP without replacing it. Keep its original
// issue frame so even a Stop during the first stride is an outside order.
bcombat_fnc_owner_edge_move = {
	params ["_unit", "_pos"];
	private _cover = (_unit getVariable "bcombat_owner") get "cover";
	_cover set ["edge", true];
	[_unit, "edge", "moving", "moveTo", "blocked view", "initiative"] call bcombat_fnc_owner_log;
	_unit moveTo _pos;
};

// Only withdraw a live local leg while the original held command and
// exact engine plan still agree. The synchronous clear inside this one
// doStop is our own. No new grace frames, claim or hold after cleanup.
bcombat_fnc_owner_edge_stop = {
	params ["_unit", "_pos", "_hold", "_order"];
	if (!([_unit, true] call bcombat_fnc_is_ai_unit) || { !local group _unit }
		|| { !([_unit, _order] call bcombat_fnc_order_intact) }
		|| { currentCommand _unit != "STOP" || { !([_unit] call bcombat_fnc_cover_owns_stop) } }
		|| { !(([_unit] call bcombat_fnc_cover_hold) isEqualRef _hold) }
		|| { moveToCompleted _unit || { moveToFailed _unit } }) exitWith { false };
	(expectedDestination _unit) params ["_planned", "_mode"];
	if (_mode != "LEADER PLANNED" || { _planned distance2D _pos >= 0.1 }) exitWith { false };
	private _claim = ((_unit getVariable "bcombat_owner") get "claims") get "move";
	private _stop = _claim select 2;
	_claim set [2, []];
	doStop _unit;
	_claim set [2, _stop];
	true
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
	_cover deleteAt "review";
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

// The cover task takes the movement order just before its doMove. A hold already recorded (a new cover move
// from a hold) is replaced; the task inherits its anchor and prior move first.
bcombat_fnc_cover_claim_move = {
	params ["_unit", "_anchor", "_destination", "_priorMove", ["_sharedRoute", false], ["_duty", []]];

	[_unit, "new claim"] call bcombat_fnc_cover_unpause;
	private _record = [_unit] call bcombat_fnc_owner_record;
	(_record get "claims") set ["move", ["cover", time, [], -1]];
	private _cover = _record get "cover";
	if ("haltPoint" in _cover) then { _cover deleteAt "haltPoint"; [_unit, _cover] call bcombat_fnc_cover_drop_stance; };
	_cover deleteAt "review";
	if (_duty isNotEqualTo [] && { !("hold" in _cover) } && { _cover get "trigger" == "incoming fire" }
		&& { (_duty select 3) == _sharedRoute && { (_duty select 2) isEqualTo _anchor } }
		&& { [_unit, _duty] call bcombat_fnc_cover_duty_intact }) then {
		[group _unit] call bcombat_fnc_owner_watch_origin;
		_cover set ["review", [_duty, ""]];
	};
	// An initiative walk continues the same episode. Emergency cover
	// starts afresh and never inherits a ban on a previous shelter.
	if ((_cover getOrDefault ["trigger", ""]) != "position") then {
		_cover deleteAt "episode";
		// Only the executor witnessing the original duty can start one.
		if ("movingTo" in _cover && { !("hold" in _cover) || { _priorMove isEqualTo [] && { !isNull _anchor } } }
			&& { (_cover get "trigger") != "contact" }
			&& { !([_unit] call bcombat_fnc_is_player_led) }
			&& { _sharedRoute || { _priorMove isEqualTo [] && { !isNull _anchor } } }) then {
			private _group = group _unit;
			private _wp = _group call bcombat_fnc_group_get_waypoint;
			private _area = [_unit, "hold"] call bcombat_fnc_leash_area;
			// A waypointless soldier can operate beyond the formation
			// slot. Keep this centre fixed even if the leader is the mover.
			if (_wp select 3) then {
				_area = [_unit] call bcombat_fnc_position_area;
			};
			if ((_wp select 3 || { _wp select 2 == "MOVE" }) && { _area isNotEqualTo [] }
				&& { _destination inArea _area }) then {
				private _duty = [_group, leader _unit, _anchor, _sharedRoute, currentWaypoint _group, count waypoints _group, _wp];
				_cover set ["episode", createHashMapFromArray [
					["duty", _duty], ["area", _area], ["legs", 0], ["history", []]
				]];
			};
		};
	} else {
		private _episode = _cover get "episode";
		(_episode get "history") pushBack [getPosATL _unit, _destination, time];
		_episode set ["legs", 1 + (_episode get "legs")];
		[_unit, _destination, 25] call bcombat_fnc_cover_blacklist_add;
	};
	_cover deleteAt "heldPolicy";
	// Transfer a proven search exactly once. From STOP only its original
	// generation can accompany a second detour.
	private _origin = _unit getVariable "bcombat_search_move";
	if (!isNil "_origin") then {
		private _intact = if ("hold" in _cover) then {
			currentCommand _unit == "STOP" && { (_cover getOrDefault ["search", -1]) == (_origin get "generation") }
		} else { [_unit, _origin] call bcombat_fnc_owner_origin_planned };
		if (_intact && { !_sharedRoute } && { isNull _anchor } && { _priorMove isNotEqualTo [] }
			&& { _priorMove distance2D (_origin get "point") < 0.1 } && { [_unit, _origin] call bcombat_fnc_owner_origin_local }) then {
			_cover set ["search", _origin get "generation"];
		} else {
			_unit setVariable ["bcombat_search_move", nil];
		};
	};
	// A second walk from a hold inherits the original route with the prior move.
	if (_sharedRoute) then { _cover set ["routeGroup", group _unit]; };
	if (_priorMove isEqualTo []) then { _cover deleteAt "routeGroup"; };
	_cover deleteAt "looks";
	_cover deleteAt "empties";
	_cover deleteAt "cornerAt";
	_cover deleteAt "blindFrom";
	_cover deleteAt "edge";
	_cover deleteAt "leans";
	_cover deleteAt "holdAt";
	_cover deleteAt "handback";
	_cover set ["hold", [_anchor, _destination, _priorMove]];
	// A new hold logs its retained reasons afresh.
	_cover deleteAt "retained";
};

bcombat_fnc_cover_issue_move = {
	params ["_unit", "_pos", ["_stance", "Up"], ["_via", "doMove"], ["_past", []]];
	[_unit] call bcombat_fnc_order_own;
	private _cover = ([_unit] call bcombat_fnc_owner_record) get "cover";
	// Where Arma walks him to if that is not _pos (bcombat_fnc_cover_walk_goal).
	_cover set ["past", _past];
	_cover set ["issuedMove", _pos];
	_cover set ["moveStance", _stance];
	_cover set ["via", _via];
	// An ATTACK can bury this doMove, and a later moveTo then runs above it (bcombat_fnc_cover_end_leg).
	if (_via == "doMove") then { _cover set ["ownMove", true]; };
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
// (bcombat_fnc_cover_exit_reason). _maxHold is the ordinary cap. _quiet is the soldier's quiet window and _threat
// what the move fled. A later call that leaves them out (a test moving the deadlines) keeps the recorded ones.
// Returns false when there is no hold any more: a new order released it after the arrival doStop. Unscheduled, so
// that release cannot land between the check and the update.
bcombat_fnc_cover_hold_begin = {
	if (canSuspend) exitWith { [bcombat_fnc_cover_hold_begin, _this] call CBA_fnc_directCall };
	params ["_unit", "_holdUntil", "_maxHold", ["_quiet", -1], "_threat", ["_point", []]];

	private _hold = [_unit] call bcombat_fnc_cover_hold;
	if (_hold isEqualTo [] || { !([_unit, "move"] call bcombat_fnc_owner_holds) }) exitWith { false };
	if (count _hold >= 5) then { [_unit] call bcombat_fnc_cover_spend_review; };
	private _anchor = _hold param [0, objNull];
	if (_quiet < 0) then { _quiet = _hold param [5, bcombat_cover_quiet_default]; };
	if (isNil "_threat") then { _threat = _hold param [6, objNull]; };
	_hold set [3, _holdUntil];
	_hold set [4, _maxHold];
	_hold set [5, _quiet];
	_hold set [6, _threat];
	if (bcombat_dev_cover && { _point isNotEqualTo [] } && { ([_unit] call bcombat_fnc_cover_halt_epoch) >= 0 }
		&& { [_unit] call bcombat_fnc_halt_combat_allowed }) then {
		private _cover = ([_unit] call bcombat_fnc_owner_record) get "cover";
		_cover set ["haltPoint", _point];
		private _episode = _cover get "episode";
		if (!isNil "_episode" && { "limits" in _episode } && { count _hold >= 8 }) then {
			(_episode get "limits") set [1, _maxHold];
		};
	};
	if (count _hold < 8) then {
		_hold set [7, [-1, _unit distance2D _anchor] select (!isNull _anchor && { _anchor != _unit })];
		_hold set [8, -1];
		private _position = getPosATL _unit;
		private _cover = ([_unit] call bcombat_fnc_owner_record) get "cover";
		_cover set ["holdAt", _position];
		private _episode = _cover get "episode";
		if (!isNil "_episode") then {
			if ("limits" in _episode) then {
				// Neither the return clock nor the leader's head start resets at B or C.
				{ _hold set [_x, (_episode get "limits") select _forEachIndex]; } forEach [3,4,5,7];
				// A lateral walk by the follower is not the leader moving off.
				// Compare both anchor positions from the new landing.
				private _at = _episode getOrDefault ["anchorAt", []];
				if (_at isNotEqualTo [] && { (_hold select 7) >= 0 }) then { _hold set [7, _unit distance2D _at]; };
			} else {
				_episode set ["limits", [ _hold select 3, _hold select 4, _quiet, _hold select 7 ]];
				if ((_hold select 7) >= 0) then { _episode set ["anchorAt", getPosATL _anchor]; };
			};
			private _delay = 1.2 + (1 - ([_unit] call bcombat_fnc_initiative_disposition));
			if ((_episode get "legs") > 0 || { [_unit,_threat] call bcombat_fnc_position_check }) then {
				_delay = _delay * 0.4;
				// Wait on mission time, which "next" is judged on; a CBA delay runs ahead of it after a long frame.
				[{ time >= (_this select 3) }, bcombat_fnc_position_landing, [_unit, _hold, _threat, time + _delay]] call CBA_fnc_waitUntilAndExecute;
			};
			_episode set ["next", time + _delay];
		};
		if ([_unit] call bcombat_fnc_cover_locked) then {
			[bcombat_fnc_cover_lock_check, [_unit, _hold], bcombat_cover_lock_interval] call CBA_fnc_waitAndExecute;
		} else {
			[_unit, _hold] call bcombat_fnc_cover_attack_watch;
		};
		[_unit] call bcombat_fnc_corner_consider;
	};
	true
};

// Suppression has its own refresh and cleanup. Between spells of fire
// ask the same resolver on the ordinary hold review, without a new clock.
bcombat_fnc_cover_review_stance = {
	params ["_unit"];
	if ([_unit] call bcombat_fnc_suppression_is_active || { [_unit] call bcombat_fnc_has_task }
		|| { [_unit] call bcombat_fnc_corner_seated } || { [_unit] call bcombat_fnc_cover_moving }
		|| { (_unit getVariable ["bcombat_peek_stance", ""]) != "" }) exitWith { false };
	private _cover = ([_unit] call bcombat_fnc_owner_record) get "cover";
	if !("haltPoint" in _cover) exitWith { false };
	private _pose = [_unit, 0, 0, 0, true] call bcombat_fnc_stance_set;
	if (_pose == "") exitWith {
		[_unit, _cover] call bcombat_fnc_cover_drop_stance;
		false
	};
	if (toUpperANSI unitPos _unit != toUpperANSI _pose) then {
		[_unit, _pose] call bcombat_fnc_suppression_request_stance;
	};
	// A strong order can match the previous tag and refuse the new
	// request. Arma keeps that weak request under the order.
	if (toUpperANSI unitPos _unit != toUpperANSI _pose) exitWith {
		_cover deleteAt "haltPose";
		[_unit] call bcombat_fnc_suppression_restore_stance;
		false
	};
	if ((_unit getVariable ["bcombat_stance", ""]) == _pose) then { _cover set ["haltPose", _pose]; };
	true
};

bcombat_fnc_cover_drop_stance = {
	params ["_unit", "_cover"];
	private _pose = _cover deleteAt "haltPose";
	if (isNil "_pose" || { !local _unit || { !alive _unit } || { isPlayer _unit } }
		|| { [_unit] call bcombat_fnc_suppression_is_active }
		|| { (_unit getVariable ["bcombat_peek_stance", ""]) != "" }
		|| { (_unit getVariable ["bcombat_stance", ""]) != _pose }) exitWith {};
	// Withdraw only the weak request, even when a stronger one masks it.
	[_unit] call bcombat_fnc_suppression_restore_stance;
};

// Lets a hold that has just begun watch for an engine ATTACK (bcombat_fnc_cover_attack_check).
bcombat_fnc_cover_attack_watch = {
	params ["_unit", "_hold"];
	private _group = group _unit;
	private _wp = _group call bcombat_fnc_group_get_waypoint;
	if ((_wp select 3 || { (_wp select 2) == "MOVE" }) && { !([_unit] call bcombat_fnc_is_player_led) }
		&& { [_unit] call bcombat_fnc_cover_owns_stop }) then {
		private _duty = [_group, leader _unit, currentWaypoint _group, count waypoints _group, _wp];
		[bcombat_fnc_cover_attack_check, [_unit, _hold, getPosATL _unit, _duty, -1, -1, objNull], 0.2] call CBA_fnc_waitAndExecute;
	};
};

// One opportunity belongs to this claim. Losing it must survive subsequent
// changes of the most recently logged retention reason.
bcombat_fnc_cover_spend_review = {
	params ["_unit"];
	private _record = _unit getVariable "bcombat_owner";
	if (!isNil "_record") then { (_record get "cover") deleteAt "review"; };
};

bcombat_fnc_cover_extra_time = {
	params ["_unit", "_hold"];
	private _review = [_unit, "review", []] call bcombat_fnc_cover_field;
	(_review param [1, ""]) != "" && { time < (_hold select 4) + bcombat_cover_reassessment_window }
		&& { [_unit, _review select 0] call bcombat_fnc_cover_duty_intact }
};

bcombat_fnc_cover_extend = {
	params ["_unit", "_review", "_plan"];
	if (_review select 1 == _plan) exitWith {};
	_review set [1, _plan];
	[_unit, "cover", "retained", "none", _plan] call bcombat_fnc_owner_log;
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
	_cover deleteAt "past";
	_cover deleteAt "via";
	_cover deleteAt "ownMove";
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
	_cover deleteAt "review";
	if ((_cover getOrDefault ["retained", ""]) == _reason) exitWith {};
	_cover set ["retained", _reason];
	[_unit, "cover", "retained", "none", _reason] call bcombat_fnc_owner_log;
};
