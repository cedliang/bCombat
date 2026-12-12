// The owner record (lib/owner.sqf), continued from test_ownership: fighting from a hold is no new order (O8).

private _cleanupUnits = [];
(call compile preprocessFileLineNumbers "tests\ownership_helpers.sqf") params ["_hold", "_assertReleasedByOrder"];

private _fightFromHold = call compile preprocessFileLineNumbers "tests\ownership_fight_helpers.sqf";

// A leader on its own ordered 30 m move, holding cover 6 m to the side on its way.
{
	_x params ["_label", "_x0", "_aim"];
	private _grp8 = createGroup [west, true];
	private _ldr8 = _grp8 createUnit ["B_Soldier_F", [_x0, 5500, 0], [], 0, "NONE"];
	_ldr8 allowDamage false;
	_grp8 setBehaviour "COMBAT";
	_grp8 setCombatMode "BLUE";
	_cleanupUnits append [_ldr8, _grp8];
	[_ldr8, 8] call BCT_waitUnitInit;
	_ldr8 doMove [_x0, 5530, 0];
	// task_move_to_cover keeps the order to resume only if the leader is in MOVE on a planned path when the move
	// starts; otherwise the move ends "nothing to return to" and no hold follows. At 10 concurrent copies the doMove
	// did not take at all in 2 of about 60 runs (December 2026; the leader stayed with no command and "DoNotPlan"),
	// so the case waits for both and fails as a fixture with the leader's state rather than as a missing hold.
	private _planned8 = [{
		currentCommand _ldr8 == "MOVE" && { ((expectedDestination _ldr8) param [1, ""]) == "LEADER PLANNED" }
	}, 10, 0.05] call BCT_waitUntil;
	[_planned8, format [
		"%1 fixture: the leader should be on its planned move (cmd=%2 dest=%3 behaviour=%4 task=%5 known enemies=%6)",
		_label, currentCommand _ldr8, expectedDestination _ldr8, behaviour _ldr8, (_ldr8 getVariable ["bcombat_task", []]) param [1, ""],
		(_ldr8 targets [true, 400]) apply { [typeOf _x, round (_x distance2D _ldr8)] }
	]] call BCT_assertTrue;
	private _started8 = _planned8 && { [_ldr8, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[[_x0 + 6, 5504, 0], objNull, 2]]] call bcombat_fnc_task_set };
	private _holding8 = _started8 && { [{ (([_ldr8] call bcombat_fnc_cover_hold) param [3, -1]) > 0 }, 15, 0.05] call BCT_waitUntil };
	[_holding8, format ["%1: the leader should hold cover on its way (log=%2)", _label, [_ldr8] call BCT_ownerEntries]] call BCT_assertTrue;
	if (_holding8) then {
		sleep 0.5;
		[_label, _ldr8, [_x0 + 6, 5549, 0], "RED", _aim, "doMove prior move", ["none", "new order"]] call _fightFromHold;
	};
} forEach [
	["O8 leader, RED doTarget", 4100, { params ["_s", "_e"]; _s doTarget _e; }],
	["O8 leader, RED doFire", 4200, { params ["_s", "_e"]; _s doFire _e; }]
];

[_cleanupUnits] call BCT_cleanup;
