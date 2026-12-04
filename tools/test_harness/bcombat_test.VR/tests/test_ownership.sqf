// B3a (roadmap): the owner record lets a new order end bCombat's cover STOP (lib/owner.sqf). A mission doStop or
// a leader-radio commandStop during a hold used to be overridden when the hold expired (command_ownership.md
// §4.1); now the hold ends at once, without a command, and the new STOP stands. A mission doMove is still
// followed (§4.3), and bCombat's own new cover move from a hold is not taken for a new order. Step 2: the owner's
// admission rule, which every bCombat action asks before it acts (O6), and the hearing scout on the record (O7).
// Fighting from a hold is no new order (O8).

private _cleanupUnits = [];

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

// 4. bCombat's own new cover move from a hold is not a new order: the soldier moves on and holds again, and that
// hold ends with bCombat's doFollow once its quiet window is over (no enemy: "threat lost", roadmap A8).
private _o4 = ["O4 own move", 3300, 5500] call _hold;
if (_o4 isNotEqualTo []) then {
	_o4 params ["_ldr", "_sub"];
	sleep 0.5;
	private _next = [3310, 5510, 0];
	private _started = [_sub, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_next, objNull, 2]]] call bcombat_fnc_task_set;
	[_started, "O4 own move: the second cover move should dispatch from the hold"] call BCT_assertTrue;
	private _holdingAgain = [{
		!([_sub] call bcombat_fnc_has_task)
		&& { currentCommand _sub == "STOP" }
		&& { (([_sub] call bcombat_fnc_cover_hold) param [3, -1]) > 0 }
		&& { (_sub distance2D _next) < 2.5 }
	}, 15, 0.05] call BCT_waitUntil;
	[_holdingAgain, format ["O4 own move: the soldier should hold at the second spot (cmd=%1 log=%2)", currentCommand _sub, [_sub] call BCT_ownerEntries]] call BCT_assertTrue;
	private _released = [{ !([_sub, "move"] call bcombat_fnc_owner_holds) }, 6 + bcombat_features_clock + 2, 0.1] call BCT_waitUntil;
	[_released, format ["O4 own move: the second hold should expire (cmd=%1)", currentCommand _sub]] call BCT_assertTrue;
	private _log = [_sub] call BCT_ownerEntries;
	[_log apply { _x select 2 }, ["requested", "moving", "holding", "requested", "moving", "holding", "released"], format ["O4 own move: the log should show two holds and one release (log=%1)", _log]] call BCT_assertEqual;
	private _last = [_sub] call BCT_ownerLastEntry;
	[[_last param [4, ""], _last param [5, ""]], ["doFollow anchor", "threat lost"], format ["O4 own move: the second hold should end on its own (entry=%1)", _last]] call BCT_assertEqual;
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

// 6. The owner's admission rule (B3a step 2): a running task is in the way of every resource at its priority and
// below; the cover hold and a scout hold "move"; a running burst holds "fire"; nothing holds "watch" beyond a task.
// A task request (no resource) is never blocked by a holder. Each holder is set up and dropped inside one atomic
// block, so neither the maintenance tick nor a task can change it in between.
private _u6 = [west, [3500, 5500, 0]] call BCT_spawnUnit;
_u6 allowDamage false;
(group _u6) setCombatMode "BLUE";
_cleanupUnits pushBack _u6;
[_u6, 8] call BCT_waitUnitInit;
// [background move, background fire, background watch, reaction move, reaction fire, reaction watch, cover task]
private _o6Matrix = {
	(
		[
			[bcombat_owner_prio_background, "move"], [bcombat_owner_prio_background, "fire"], [bcombat_owner_prio_background, "watch"],
			[bcombat_owner_prio_reaction, "move"], [bcombat_owner_prio_reaction, "fire"], [bcombat_owner_prio_reaction, "watch"]
		] apply { [_u6, _x select 0, _x select 1] call bcombat_fnc_owner_may_act }
	) + [[_u6, bcombat_task_prio_cover] call bcombat_fnc_owner_may_act]
};
private _o6Task = {
	params ["_priority"];
	private _handle = [] spawn { sleep 10; };
	_u6 setVariable ["bcombat_task", [_handle, "BCT_o6_task", _priority, []]];
	private _seen = call _o6Matrix;
	terminate _handle;
	_u6 setVariable ["bcombat_task", nil];
	_seen
};
private _o6Seen = [];
isNil {
	_o6Seen pushBack ["idle", call _o6Matrix, [true, true, true, true, true, true, true]];
	_o6Seen pushBack ["initiative task", [bcombat_task_prio_initiative] call _o6Task, [false, false, false, true, true, true, true]];
	_o6Seen pushBack ["reactive task", [bcombat_task_prio_fire_normal] call _o6Task, [false, false, false, false, false, false, true]];
	_o6Seen pushBack ["cover task", [bcombat_task_prio_cover] call _o6Task, [false, false, false, false, false, false, false]];

	[_u6, objNull, getPosATL _u6, [], time + 60, time + 60] call BCT_fakeCoverHold;
	_o6Seen pushBack ["cover hold", call _o6Matrix, [false, true, true, false, true, true, true]];
	[_u6, "move"] call bcombat_fnc_owner_release;

	[_u6, getPosATL _u6, time + 20] call bcombat_fnc_scout_begin;
	_o6Seen pushBack ["scout", call _o6Matrix, [false, true, true, false, true, true, true]];
	((_u6 getVariable "bcombat_owner") get "scout") set ["until", time - 1];
	[_u6] call bcombat_fnc_scout_expire;

	_u6 setVariable ["bcombat_lof_suppress_until", time + 5];
	_o6Seen pushBack ["burst", call _o6Matrix, [true, false, true, true, false, true, true]];
	_u6 setVariable ["bcombat_lof_suppress_until", nil];
};
{
	_x params ["_label", "_seen", "_expected"];
	[_seen, _expected, format ["O6 admission: %1 (background move/fire/watch, reaction move/fire/watch, cover task)", _label]] call BCT_assertEqual;
} forEach _o6Seen;
[isNil { _u6 getVariable "bcombat_owner" }, "O6 admission: the released hold and the ended scout should leave no record"] call BCT_assertTrue;

// A soldier sent to scout again before the maintenance tick has dropped its ended scout: the ended one is logged as
// released first. The log is shared, so owner_log_last finds one activity's newest entry behind another's (the
// developer overlay reads the cover's). Atomic, so the tick cannot drop the ended scout itself.
private _rescout = [];
isNil {
	[_u6, getPosATL _u6, time + 20] call bcombat_fnc_scout_begin;
	((_u6 getVariable "bcombat_owner") get "scout") set ["until", time - 1];
	[_u6, "cover", "retained", "none", "O6 test"] call bcombat_fnc_owner_log;
	[_u6, getPosATL _u6, time + 20] call bcombat_fnc_scout_begin;
	private _entries = [_u6] call BCT_ownerEntries;
	_rescout = [
		(_entries select [count _entries - 3, 3]) apply { _x select [1, 2] },
		(_entries select (count _entries - 2)) select [1, 5],
		[_u6] call bcombat_fnc_scout_active,
		([_u6, "cover"] call bcombat_fnc_owner_log_last) select [1, 2]
	];
	((_u6 getVariable "bcombat_owner") get "scout") set ["until", time - 1];
	[_u6] call bcombat_fnc_scout_expire;
};
_rescout params ["_rescoutPhases", "_rescoutRelease", "_rescoutActive", "_rescoutCover"];
[_rescoutPhases, [["cover", "retained"], ["scout", "released"], ["scout", "moving"]], "O6 scout: a new scout should log the ended one's release first"] call BCT_assertEqual;
[_rescoutRelease, ["scout", "released", "sound", "none", "expired"], "O6 scout: the ended scout's release should give its reason"] call BCT_assertEqual;
[_rescoutActive, "O6 scout: the new scout should hold the soldier's movement"] call BCT_assertTrue;
[_rescoutCover, ["cover", "retained"], "O6 log: owner_log_last should find the cover's newest entry behind the scout's"] call BCT_assertEqual;
[isNil { _u6 getVariable "bcombat_owner" }, "O6 scout: the ended scouts should leave no record"] call BCT_assertTrue;

// 7. A hearing scout on the record (B3a step 2): investigate sends the two nearest soldiers to the heard position.
// Each holds its movement for 20 s by time alone, logged as "scout moving"; the maintenance tick drops an ended
// scout ("released", "expired") together with the record.
private _grp7 = createGroup [west, true];
private _units7 = [[3600, 5500, 0], [3604, 5500, 0], [3596, 5500, 0]] apply { _grp7 createUnit ["B_Soldier_F", _x, [], 0, "NONE"] };
{ _x allowDamage false; } forEach _units7;
_grp7 setBehaviour "AWARE";
_grp7 setCombatMode "YELLOW";
_cleanupUnits append (_units7 + [_grp7]);
{ [_x, 8] call BCT_waitUnitInit; } forEach _units7;
private _heard7 = [3600, 5560, 0];
[leader _grp7, _heard7, 0] call bcombat_fnc_investigate;
private _scouts7 = _units7 select { [_x] call bcombat_fnc_scout_active };
[count _scouts7, 2, format ["O7 scout: investigate should send two scouts (sent=%1)", _scouts7]] call BCT_assertEqual;
{
	private _s = _x;
	private _until = ((_s getVariable ["bcombat_owner", createHashMap]) getOrDefault ["scout", createHashMap]) getOrDefault ["until", -1];
	[abs (_until - time - 20) < 1, format ["O7 scout: the hold should last 20 s (left=%1)", _until - time]] call BCT_assertTrue;
	[[_s, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act, "O7 scout: the scout should hold the soldier's movement"] call BCT_assertFalse;
	[[_s, bcombat_owner_prio_background, "watch"] call bcombat_fnc_owner_may_act, "O7 scout: the scout should not hold its watch"] call BCT_assertTrue;
	private _last = [_s] call BCT_ownerLastEntry;
	[_last select [1, 4], ["scout", "moving", "sound", "doMove"], format ["O7 scout: the log should record the scout's doMove (entry=%1)", _last]] call BCT_assertEqual;
	[(_last param [5, ""]) == format ["%1 m", round (_s distance2D _heard7)], format ["O7 scout: the entry should give the distance (entry=%1)", _last]] call BCT_assertTrue;
	private _label = ([_s] call bcombat_fnc_debug_unit_sample) select 1;
	[(_label find "scout moving") >= 0, format ["O7 scout: the developer overlay should show the scout's entry (label=%1)", _label]] call BCT_assertTrue;
} forEach _scouts7;
// End the holds now rather than in 20 s; the maintenance tick should notice within a cycle.
{ ((_x getVariable "bcombat_owner") get "scout") set ["until", time - 1]; } forEach _scouts7;
private _dropped7 = [{ (_scouts7 findIf { !isNil { _x getVariable "bcombat_owner" } }) < 0 }, bcombat_features_clock + 2, 0.1] call BCT_waitUntil;
[_dropped7, format ["O7 scout: the maintenance tick should drop the ended scouts' records (logs=%1)", _scouts7 apply { [_x] call BCT_ownerEntries }]] call BCT_assertTrue;
{
	private _last = [_x] call BCT_ownerLastEntry;
	[_last select [1, 5], ["scout", "released", "sound", "none", "expired"], format ["O7 scout: the log should record the end of the hold (entry=%1)", _last]] call BCT_assertEqual;
	[[_x, bcombat_owner_prio_background, "move"] call bcombat_fnc_owner_may_act, "O7 scout: an ended scout should free the soldier's movement"] call BCT_assertTrue;
} forEach _scouts7;

// 8. Fighting from a hold (review R1). For a formation member a VR probe found that doFire and doTarget,
// bCombat's fire task and its standalone suppression all leave bCombat's STOP in place: the soldier fires from
// cover and the hold runs to its end. The enemy stays in view, so under roadmap A8 the soldier would hold until its
// cap; the case shortens the cap to 6 s, and the hold ends there ("max hold reached"), or earlier if the leader moves off ("leader moved off", or
// "covered" when a groupmate fires as it goes). In RED the group's engine attack can still replace the STOP with ATTACK
// before then; the hold ends at once ("new order") and the soldier keeps the engine's attack, not a STOP bCombat
// no longer owns. A leader holding on its way to an ordered move is the same, except that in RED a doFire
// (bCombat's fire task issues one) can put it in ATTACK at once. Its order is not resumed: a probe found that the
// engine drops a RED leader's doMove for ATTACK once it knows an enemy, cover or not, and overrides a doMove
// re-issued then. These units are outside the detail range, so the vanilla danger-FSM fallback may add its 4-8 s
// Stop_to_fire pause, which holds the release back.
private _fightFromHold = {
	params ["_label", "_unit", "_enemyPos", "_mode", "_aim", "_handBack", "_onAttack"];

	private _eg = createGroup [east, true];
	private _en = _eg createUnit ["O_Soldier_F", _enemyPos, [], 0, "NONE"];
	_en allowDamage false;
	_en disableAI "ALL";
	removeAllWeapons _en;
	_cleanupUnits append [_en, _eg];
	(group _unit) setCombatMode _mode;
	// unitCombatMode follows the group's a moment later; bCombat fires only once both allow it.
	[{ [_unit] call bcombat_fnc_may_open_fire }, 2, 0.05] call BCT_waitUntil;
	_unit reveal [_en, 4];
	[_unit, ([_unit] call bcombat_fnc_cover_hold) param [3, time], time + 6] call bcombat_fnc_cover_hold_begin;
	[_unit, _en] call _aim;
	BCT_o8Shots = 0;
	private _fired = _unit addEventHandler ["Fired", { BCT_o8Shots = BCT_o8Shots + 1; }];

	private _until = ((([_unit] call bcombat_fnc_cover_hold) param [3, time]) max time) + bcombat_features_clock + 10;
	private _released = [{ !([_unit, "move"] call bcombat_fnc_owner_holds) }, _until - time, 0.05] call BCT_waitUntil;
	private _cmd = currentCommand _unit;
	_unit removeEventHandler ["Fired", _fired];
	private _last = [_unit] call BCT_ownerLastEntry;
	private _how = [_last param [2, ""], _last param [4, ""], _last param [5, ""]];
	// A leader who moves off ends the hold before the cap, at once when a groupmate's fire covers the way back.
	private _byExpiry = _how in [
		["released", _handBack, "max hold reached"], ["released", _handBack, "leader moved off"], ["released", _handBack, "covered"]
	];
	private _byAttack = _mode == "RED" && { _how isEqualTo (["released"] + _onAttack) };
	[_released && { _byExpiry || _byAttack }, format ["%1: the hold should run to its cap or end on the leader moving off, or in RED end by an attack (cmd=%2 log=%3)", _label, _cmd, [_unit] call BCT_ownerEntries]] call BCT_assertTrue;
	if (_byAttack) then {
		[_cmd, "ATTACK", format ["%1: a soldier released by the attack should keep it", _label]] call BCT_assertEqual;
	};
	// Whether the engine fires in time is its own affair (none under load once in 10 runs), so it is only logged.
	diag_log format ["[BCOMBAT_TEST] INFO test_ownership %1: the hold ended %2; %3 shots from the hold", _label, ["by the attack", "at its cap"] select _byExpiry, BCT_o8Shots];
	BCT_o8Shots = nil;
};

{
	_x params ["_label", "_x0", "_mode", "_aim"];
	private _fixture = [_label, _x0, 5500] call _hold;
	if (_fixture isNotEqualTo []) then {
		sleep 0.5;
		[_label, _fixture select 1, [_x0 + 4, 5545, 0], _mode, _aim, "doFollow anchor", ["none", "new order"]] call _fightFromHold;
	};
} forEach [
	["O8 member, YELLOW doFire", 3800, "YELLOW", { params ["_s", "_e"]; _s doFire _e; }],
	["O8 member, YELLOW fire task", 3900, "YELLOW", {
		params ["_s", "_e"];
		private _set = [_s, "bcombat_fnc_task_fire", bcombat_task_prio_hit_return_fire, [_e, 2]] call bcombat_fnc_task_set;
		[_set, "O8 member, YELLOW fire task: the fire task should start from the hold"] call BCT_assertTrue;
	}],
	["O8 member, RED doFire", 4000, "RED", { params ["_s", "_e"]; _s doFire _e; }]
];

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
	[{ ((expectedDestination _ldr8) param [1, ""]) == "LEADER PLANNED" }, 5, 0.05] call BCT_waitUntil;
	private _started8 = [_ldr8, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[[_x0 + 6, 5504, 0], objNull, 2]]] call bcombat_fnc_task_set;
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
