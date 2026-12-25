// The record of the speed cap that holds a soldier in cover while nobody leads his squad (bcombat_fnc_cover_lock in
// lib/owner.sqf). No way into either state is known. The cases set it up by hand.
//   C1: A pause of a STOP hold is still open when the lock comes. The pause is given back first: the lock stands on the
//       record, caps his speed, and gives back the speed he had before the pause.
//   C2: The lock's snapshot is gone. The review ends the hold and leaves no lock on record, so that the next one caps again.
//   C3: The same through any other release of the claim.
//   C4: An ordinary lock is not touched by a second call, and its release gives everything back.
private _base = [7825, 7175, 0];
private _names = ["bcombat_degradation_distance", "bcombat_allow_initiative", "bcombat_allow_halt_cover", "bcombat_dev_body"];
private _saved = _names apply { [_x, missionNamespace getVariable _x] };
bcombat_degradation_distance = -1;
bcombat_allow_initiative = false;
bcombat_allow_halt_cover = false;
bcombat_dev_body = true;

private _u = [west, _base] call BCT_spawnUnit;
private _g = group _u;
private _chief = _g createUnit ["B_Soldier_F", _base vectorAdd [0, 20, 0], [], 0, "CAN_COLLIDE"];
private _mate = _g createUnit ["B_Soldier_F", _base vectorAdd [20, 20, 0], [], 0, "CAN_COLLIDE"];
_g selectLeader _chief;
{ _x allowDamage false; _x allowFleeing 0; _x disableAI "PATH"; } forEach [_u, _chief, _mate];
{ [[_x, 8] call BCT_waitUnitInit, "unit init"] call BCT_assertTrue; } forEach [_u, _chief, _mate];
_u enableAI "PATH";
_u disableAI "FSM";
// Nobody leads for as long as the test runs, whatever Arma names meanwhile.
private _leaderless = bcombat_fnc_is_leaderless;
bcombat_fnc_is_leaderless = { true };

private _claim = {
	[_u, _mate, getPosATL _u, []] call bcombat_fnc_cover_claim_move;
};
private _hold = {
	[_u, getPosATL _u] call bcombat_fnc_cover_lock;
	[_u, time + 60, time + 60] call bcombat_fnc_cover_hold_begin;
};
private _field = { [_u, _this, ""] call bcombat_fnc_cover_field };
private _is = { [_u] call bcombat_fnc_cover_locked };
// Compared as numbers: a speed cap comes back as a single.
private _cap = { (getForcedSpeed _u) toFixed 2 };
private _pause = bcombat_cover_pause_speed toFixed 2;

isNil {
	// C1
	_u forceSpeed 3;
	call _claim;
	[_u, "bcombat_cover_pause", [], true, bcombat_cover_pause_speed] call bcombat_fnc_save_ai_state;
	_u forceSpeed bcombat_cover_pause_speed;
	call _hold;
	[["lock" call _field, call _cap], ["hold", _pause], "C1 the lock is on record and caps his speed"] call BCT_assertEqual;
	["lockOrder" call _field isNotEqualTo "", "C1 with the order he had under it"] call BCT_assertTrue;
	[((_u getVariable ["bcombat_cover_pause", []]) param [1, -9]) toFixed 2, 3 toFixed 2, "C1 it keeps the speed from before the pause"] call BCT_assertEqual;
	[[_u] call bcombat_fnc_cover_lock_review, "C1 the review leaves the hold standing"] call BCT_assertTrue;
	[_u, "move"] call bcombat_fnc_owner_release;
	[[call _is, call _cap], [false, 3 toFixed 2], "C1 the release gives the speed back"] call BCT_assertEqual;
	_u forceSpeed -1;

	// C2, C3
	{
		_x params ["_label", "_end"];
		call _claim;
		call _hold;
		[[call _is, call _cap], [true, _pause], format ["%1 fixture: locked", _label]] call BCT_assertEqual;
		_u setVariable ["bcombat_cover_pause", nil];
		_u forceSpeed -1;
		call _end;
		[["lock" call _field, "lockOrder" call _field], ["", ""], format ["%1 no lock is left on record", _label]] call BCT_assertEqual;
		[[_u, "move"] call bcombat_fnc_owner_holds, format ["%1 the hold is over", _label]] call BCT_assertFalse;
		call _claim;
		call _hold;
		[[call _is, call _cap], [true, _pause], format ["%1 the next lock caps his speed again", _label]] call BCT_assertEqual;
		[_u, "move"] call bcombat_fnc_owner_release;
		[[call _is, call _cap], [false, -1 toFixed 2], format ["%1 and gives it back", _label]] call BCT_assertEqual;
	} forEach [
		["C2 by the review:", { [[_u] call bcombat_fnc_cover_lock_review, "C2 the review ends the hold"] call BCT_assertFalse; }],
		["C3 by a release:", { [_u, "move"] call bcombat_fnc_owner_release; }]
	];

	// C4
	call _claim;
	call _hold;
	private _snapshot = +(_u getVariable ["bcombat_cover_pause", []]);
	[_u, getPosATL _u] call bcombat_fnc_cover_lock;
	[[_u getVariable ["bcombat_cover_pause", []], call _is], [_snapshot, true], "C4 a second call changes nothing"] call BCT_assertEqual;
	[_u, "move"] call bcombat_fnc_owner_release;
	[[call _is, call _cap, isNil { _u getVariable "bcombat_cover_pause" }, isNil { _u getVariable "bcombat_owner" }], [false, -1 toFixed 2, true, true], "C4 nothing is left after the release"] call BCT_assertEqual;
};

bcombat_fnc_is_leaderless = _leaderless;
{ missionNamespace setVariable _x; } forEach _saved;
[[_u, _chief, _mate]] call BCT_cleanup;
