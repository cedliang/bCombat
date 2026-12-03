// ----------------------------------------
// bCombat Library: owner.sqf
// ----------------------------------------
// The per-soldier owner record (roadmap B3a): what bCombat holds on a soldier beyond a running task script,
// and for which activity. It is machine-local, like the engine state it describes, and locality loss drops it
// without issuing commands. A soldier bCombat holds nothing on has no record.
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
//            "hold"       [anchor, destination, priorMove, holdUntil, maxHold], present exactly while cover
//                         holds the "move" claim. holdUntil and maxHold are set on arrival.
//            "trigger"    what asked for the move, for the decision log; kept until the move ends without a
//                         claim or the claim is released
//            "retained"   the reason last logged for keeping the claim (see "retained" below)
//
// bcombat_owner_log (array): the decision log (roadmap H2 slice), the soldier's last bcombat_owner_log_size
// transitions, oldest first, each [time, activity, phase, trigger, outcome, reason]. It sits beside the record
// rather than in it, so that the record is still dropped once it holds nothing; locality loss drops both.
// trigger is what started the activity: "incoming fire", "hit", "request" (react_cover) or "direct" (task_set
// called without one). outcome is the command bCombat issued, or "none". The cover phases:
//   requested  task_set accepted a cover move. reason: distance and cover kind
//   moving     the doMove is issued and the movement order claimed
//   abandoned  the move ended before arrival. reason: what ended it. If another order took over, the claim is
//              dropped at once; otherwise a released or retained entry follows
//   arrived    reached cover with no anchor or prior move to return to, so no hold
//   holding    reached cover and stopped there. reason: the hold length
//   released   the claim is let go. reason: the first hold condition that failed
//   retained   the claim is kept because bCombat cannot command the soldier yet. reason: why not; logged once
//              per reason and hold

// The record, created on demand. Readers use the queries below, which never create one.
bcombat_fnc_owner_record = {
	params ["_unit"];

	private _record = _unit getVariable "bcombat_owner";
	if (isNil "_record") then {
		_record = createHashMapFromArray [["claims", createHashMap], ["cover", createHashMap]];
		_unit setVariable ["bcombat_owner", _record];
	};
	_record
};

// Drops the record once it holds nothing, so an idle soldier carries no owner state.
bcombat_fnc_owner_compact = {
	params ["_unit", "_record"];

	if (count (_record get "claims") == 0 && { count (_record get "cover") == 0 }) then {
		_unit setVariable ["bcombat_owner", nil];
	};
};

// True while an activity holds _resource on the soldier.
bcombat_fnc_owner_holds = {
	params ["_unit", "_resource"];

	private _record = _unit getVariable "bcombat_owner";
	!isNil "_record" && { _resource in (_record get "claims") }
};

// Records the command bCombat just issued under a claim it holds.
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
		_cover deleteAt "trigger";
		_cover deleteAt "retained";
	};
	[_unit, _record] call bcombat_fnc_owner_compact;
};

// Locality loss: forget everything without touching the now-remote unit.
bcombat_fnc_owner_clear = {
	params ["_unit"];
	_unit setVariable ["bcombat_owner", nil];
	_unit setVariable ["bcombat_owner_log", nil];
};

// --- Decision log ---

bcombat_owner_log_size = 10;

// Appends a transition to the decision log, with the trigger of _activity's current request, and prints it
// at debug level 70.
bcombat_fnc_owner_log = {
	params ["_unit", "_activity", "_phase", ["_outcome", ""], ["_reason", ""]];

	private _trigger = "";
	private _record = _unit getVariable "bcombat_owner";
	if (!isNil "_record") then {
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

// The newest decision-log entry, else [].
bcombat_fnc_owner_log_last = {
	params ["_unit"];

	private _log = _unit getVariable ["bcombat_owner_log", []];
	if (_log isEqualTo []) exitWith { [] };
	_log select -1
};

// True when bCombat's own order still stands: no busy command (HEAL, GET IN, ...) and, if the unit moves,
// the planned destination is _destination. A mission or player order that replaced it fails this check.
bcombat_fnc_owner_move_intact = {
	params ["_unit", "_destination"];

	if ([_unit] call bcombat_fnc_is_command_busy) exitWith { false };
	!(currentCommand _unit in ["MOVE", "ATTACK", "ATTACKFIRE", "ATTACK AND FIRE"]) || {
		(expectedDestination _unit) params [["_planned", []], ["_mode", ""]];
		_mode == "DoNotPlan" || { _planned isNotEqualTo [] && { _planned distance2D _destination <= 2 } }
	}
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

// [anchor, destination, priorMove, holdUntil, maxHold] while cover holds the movement order, else [].
bcombat_fnc_cover_hold = {
	params ["_unit"];
	[_unit, "hold", []] call bcombat_fnc_cover_field
};

// task_set accepted a cover move. _trigger is kept for the decision log.
bcombat_fnc_cover_begin = {
	params ["_unit", "_pos", ["_trigger", "direct"]];

	private _cover = ([_unit] call bcombat_fnc_owner_record) get "cover";
	_cover set ["movingTo", _pos];
	_cover set ["trigger", _trigger];
};

// The cover task takes the movement order just before its doMove. A hold already recorded (a new cover move
// from a hold) is replaced; the task inherits its anchor and prior move first.
bcombat_fnc_cover_claim_move = {
	params ["_unit", "_anchor", "_destination", "_priorMove"];

	private _record = [_unit] call bcombat_fnc_owner_record;
	(_record get "claims") set ["move", ["cover", time, [], -1]];
	private _cover = _record get "cover";
	_cover set ["hold", [_anchor, _destination, _priorMove]];
	// A new hold logs its retained reasons afresh.
	_cover deleteAt "retained";
};

bcombat_fnc_cover_issue_move = {
	params ["_unit", "_pos"];
	(([_unit] call bcombat_fnc_owner_record) get "cover") set ["issuedMove", _pos];
};

// Arrival: the hold runs until _holdUntil (or longer while suppressed), and never past _maxHold.
bcombat_fnc_cover_hold_begin = {
	params ["_unit", "_holdUntil", "_maxHold"];

	private _hold = [_unit] call bcombat_fnc_cover_hold;
	if (_hold isEqualTo []) exitWith {};
	_hold set [3, _holdUntil];
	_hold set [4, _maxHold];
	(([_unit] call bcombat_fnc_owner_record) get "cover") set ["hold", _hold];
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
	if !("move" in (_record get "claims")) then {
		_cover deleteAt "trigger";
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
