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
		(_record get "cover") deleteAt "hold";
	};
	[_unit, _record] call bcombat_fnc_owner_compact;
};

// Locality loss: forget everything without touching the now-remote unit.
bcombat_fnc_owner_clear = {
	params ["_unit"];
	_unit setVariable ["bcombat_owner", nil];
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

// task_set accepted a cover move.
bcombat_fnc_cover_begin = {
	params ["_unit", "_pos"];
	(([_unit] call bcombat_fnc_owner_record) get "cover") set ["movingTo", _pos];
};

// The cover task takes the movement order just before its doMove. A hold already recorded (a new cover move
// from a hold) is replaced; the task inherits its anchor and prior move first.
bcombat_fnc_cover_claim_move = {
	params ["_unit", "_anchor", "_destination", "_priorMove"];

	private _record = [_unit] call bcombat_fnc_owner_record;
	(_record get "claims") set ["move", ["cover", time, [], -1]];
	(_record get "cover") set ["hold", [_anchor, _destination, _priorMove]];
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

// The move task's cleanup: the move is over, whether or not a hold follows.
bcombat_fnc_cover_end_move = {
	params ["_unit"];

	private _record = _unit getVariable "bcombat_owner";
	if (isNil "_record") exitWith {};
	private _cover = _record get "cover";
	_cover deleteAt "movingTo";
	_cover deleteAt "issuedMove";
	[_unit, _record] call bcombat_fnc_owner_compact;
};
