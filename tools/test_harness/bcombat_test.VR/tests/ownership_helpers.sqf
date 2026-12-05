// Shared fixtures for test_ownership, test_ownership_rules and test_ownership_fight. Returns
// [_hold, _assertReleasedByOrder]. _hold appends what it spawns to the caller's _cleanupUnits.

// A subordinate holding real cover 8 m ahead of its formation slot. Returns [leader, subordinate, cover position,
// hold] or, when the fixture fails (asserted), [].
private _hold = {
	params ["_label", "_x0", "_y0"];

	private _grp = createGroup [west, true];
	private _ldr = _grp createUnit ["B_Soldier_F", [_x0, _y0, 0], [], 0, "NONE"];
	private _sub = _grp createUnit ["B_Soldier_F", [_x0 + 4, _y0, 0], [], 0, "NONE"];
	{ _x allowDamage false; } forEach [_ldr, _sub];
	_ldr disableAI "MOVE";
	_ldr disableAI "PATH";
	_grp setBehaviour "COMBAT";
	_grp setCombatMode "BLUE";
	_cleanupUnits append [_ldr, _sub, _grp];
	{ [_x, 8] call BCT_waitUnitInit; } forEach [_ldr, _sub];
	_sub doFollow _ldr;
	[{ [_sub] call bcombat_fnc_in_formation }, 3, 0.05] call BCT_waitUntil;

	private _coverPos = [_x0 + 4, _y0 + 8, 0];
	private _started = [_sub, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_coverPos, objNull, 2]]] call bcombat_fnc_task_set;
	private _holding = _started && {
		[{
			!([_sub] call bcombat_fnc_has_task)
			&& { currentCommand _sub == "STOP" }
			&& { (([_sub] call bcombat_fnc_cover_hold) param [3, -1]) > 0 }
		}, 15, 0.05] call BCT_waitUntil
	};
	[_holding, format ["%1: the subordinate should reach a cover hold (started=%2 cmd=%3 log=%4)", _label, _started, currentCommand _sub, [_sub] call BCT_ownerEntries]] call BCT_assertTrue;
	if (!_holding) exitWith { [] };
	[_ldr, _sub, _coverPos, [_sub] call bcombat_fnc_cover_hold]
};

// Asserts that the hold ended because of the new order: no claim, and a "released" entry without a command.
private _assertReleasedByOrder = {
	params ["_label", "_sub"];

	private _released = [{ !([_sub, "move"] call bcombat_fnc_owner_holds) }, 2, 0.05] call BCT_waitUntil;
	[_released, format ["%1: the new order should end the hold at once (cmd=%2 record=%3)", _label, currentCommand _sub, _sub getVariable ["bcombat_owner", "NIL"]]] call BCT_assertTrue;
	private _last = [_sub] call BCT_ownerLastEntry;
	[[_last param [2, ""], _last param [4, ""], _last param [5, ""]], ["released", "none", "new order"], format ["%1: the log should record the release without a command (entry=%2)", _label, _last]] call BCT_assertEqual;
};

[_hold, _assertReleasedByOrder]
