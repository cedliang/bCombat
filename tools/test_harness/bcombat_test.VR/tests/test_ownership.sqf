// B3a (roadmap): the owner record lets a new order end bCombat's cover STOP (lib/owner.sqf). A mission doStop or
// a leader-radio commandStop during a hold used to be overridden when the hold expired (command_ownership.md
// §4.1); now the hold ends at once, without a command, and the new STOP stands. A mission doMove is still
// followed (§4.3), and a new order to one soldier leaves a squadmate's hold alone (O5). bCombat's own moves, the
// owner's admission rule and the hearing scout are in test_ownership_rules; fighting from a hold is in
// test_ownership_fight.

private _cleanupUnits = [];
(call compile preprocessFileLineNumbers "tests\ownership_helpers.sqf") params ["_hold", "_assertReleasedByOrder"];

// 1, 2. A mission doStop, or the leader's radio commandStop, during a hold. The new STOP must outlive the hold's
// expiry and the next maintenance cycle, and bCombat must no longer take it for its own.
{
	_x params ["_label", "_x0", "_stopCode"];
	private _fixture = [_label, _x0, 5500] call _hold;
	if (_fixture isNotEqualTo []) then {
		_fixture params ["_ldr", "_sub", "_coverPos", "_holdRecord"];
		// Well clear of the frames in which bCombat's own arrival doStop fires CommandChanged.
		sleep 0.5;
		private _orderedAt = time;
		[_sub] call _stopCode;
		[_label, _sub] call _assertReleasedByOrder;
		diag_log format [
			"[BCOMBAT_TEST] INFO test_ownership %1: released %2 s after the order, which came %3 s before the hold's expiry",
			_label,
			((([_sub] call BCT_ownerLastEntry) param [0, time]) - _orderedAt) toFixed 2,
			((_holdRecord param [3, time]) - _orderedAt) toFixed 2
		];
		// The release runs in the order's "NO CMD" event; the new STOP shows from the next frame.
		[[{ currentCommand _sub == "STOP" }, 1, 0.05] call BCT_waitUntil, format ["%1: the soldier should be in the new STOP (cmd=%2)", _label, currentCommand _sub]] call BCT_assertTrue;
		[[_sub] call bcombat_fnc_can_reposition, format ["%1: the new STOP must pin the soldier (can_reposition)", _label]] call BCT_assertFalse;
		[!([group _sub, AGLToASL _coverPos] call bcombat_fnc_cover_is_reserved), format ["%1: the released hold must free its cover reservation", _label]] call BCT_assertTrue;

		private _until = ((_holdRecord param [3, time]) max time) + bcombat_features_clock + 2;
		private _stopHeld = true;
		waitUntil {
			sleep 0.1;
			if (currentCommand _sub != "STOP") then { _stopHeld = false; };
			!_stopHeld || { time > _until }
		};
		[_stopHeld, format ["%1: the STOP must outlive the hold's expiry (cmd=%2 log=%3)", _label, currentCommand _sub, [_sub] call BCT_ownerEntries]] call BCT_assertTrue;
		[(_sub distance2D _coverPos) < 2, format ["%1: the soldier should still be at the cover spot (%2 m away)", _label, (_sub distance2D _coverPos) toFixed 1]] call BCT_assertTrue;
		[([_sub, "released"] call BCT_ownerEntries) apply { _x select 5 }, ["new order"], format ["%1: nothing else should be released", _label]] call BCT_assertEqual;
		_sub doFollow _ldr;
	};
} forEach [
	["O1 mission doStop", 3000, { params ["_s"]; doStop _s; }],
	["O2 leader-radio commandStop", 3100, { params ["_s"]; commandStop _s; }]
];

// 3. A mission doMove during a hold is followed, never pulled back (control case, command_ownership.md §4.3).
private _o3 = ["O3 mission doMove", 3200, 5500] call _hold;
if (_o3 isNotEqualTo []) then {
	_o3 params ["_ldr", "_sub"];
	sleep 0.5;
	private _dest = [3204, 5520, 0];
	_sub doMove _dest;
	["O3 mission doMove", _sub] call _assertReleasedByOrder;
	private _reached = [{ (_sub distance2D _dest) < 2 }, 15, 0.1] call BCT_waitUntil;
	[_reached, format ["O3 mission doMove: the soldier should walk to the mission's destination (%1 m away, cmd=%2)", (_sub distance2D _dest) toFixed 1, currentCommand _sub]] call BCT_assertTrue;
	_sub doFollow _ldr;
};

// 5. A new order to one soldier leaves a squadmate's hold alone: the group's handler checks each member on its
// own. Both subordinates take cover together; the squadmate's hold must end on its own ("threat lost": there is no
// enemy), not as a new order.
private _grp5 = createGroup [west, true];
private _ldr5 = _grp5 createUnit ["B_Soldier_F", [3400, 5500, 0], [], 0, "NONE"];
private _subs5 = [[3404, 5500, 0], [3396, 5500, 0]] apply { _grp5 createUnit ["B_Soldier_F", _x, [], 0, "NONE"] };
{ _x allowDamage false; } forEach ([_ldr5] + _subs5);
_ldr5 disableAI "MOVE";
_ldr5 disableAI "PATH";
_grp5 setBehaviour "COMBAT";
_grp5 setCombatMode "BLUE";
_cleanupUnits append ([_ldr5, _grp5] + _subs5);
{ [_x, 8] call BCT_waitUnitInit; } forEach ([_ldr5] + _subs5);
{ _x doFollow _ldr5; } forEach _subs5;
[{ (_subs5 findIf { !([_x] call bcombat_fnc_in_formation) }) < 0 }, 3, 0.05] call BCT_waitUntil;
{
	[_x, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[(getPosATL _x) vectorAdd [0, 8, 0], objNull, 2]]] call bcombat_fnc_task_set;
} forEach _subs5;
private _bothHold = [{
	(_subs5 findIf {
		[_x] call bcombat_fnc_has_task
		|| { currentCommand _x != "STOP" }
		|| { (([_x] call bcombat_fnc_cover_hold) param [3, -1]) <= 0 }
	}) < 0
}, 15, 0.05] call BCT_waitUntil;
[_bothHold, format ["O5 squadmate: both subordinates should hold cover (logs=%1)", _subs5 apply { [_x] call BCT_ownerEntries }]] call BCT_assertTrue;
if (_bothHold) then {
	_subs5 params ["_stopped", "_mate"];
	sleep 0.5;
	doStop _stopped;
	["O5 squadmate", _stopped] call _assertReleasedByOrder;
	private _mateReleased = [{ !([_mate, "move"] call bcombat_fnc_owner_holds) }, 6 + bcombat_features_clock + 2, 0.1] call BCT_waitUntil;
	private _mateLast = [_mate] call BCT_ownerLastEntry;
	[_mateReleased && { [_mateLast param [4, ""], _mateLast param [5, ""]] isEqualTo ["doFollow anchor", "threat lost"] }, format ["O5 squadmate: the squadmate's hold should end on its own (log=%1)", [_mate] call BCT_ownerEntries]] call BCT_assertTrue;
	[[_stopped] call bcombat_fnc_can_reposition, "O5 squadmate: the stopped soldier should stay pinned"] call BCT_assertFalse;
};

[_cleanupUnits] call BCT_cleanup;
