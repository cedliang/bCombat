// The owner record (lib/owner.sqf), continued from test_ownership. bCombat's own new cover move from a hold is not taken
// for a new order (O4). Step 2: the owner's admission rule, which every bCombat action asks before it acts (O6), and
// the hearing scout on the record (O7).

private _cleanupUnits = [];
(call compile preprocessFileLineNumbers "tests\ownership_helpers.sqf") params ["_hold", "_assertReleasedByOrder"];

// 4. bCombat's own new cover move from a hold is not a new order: the soldier moves on and holds again, and that
// hold ends with bCombat's doFollow once its quiet window is over (no enemy: "threat lost").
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

// 6. The owner's admission rule: a running task is in the way of every resource at its priority and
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

// 7. A hearing scout on the record: investigate sends the two nearest soldiers to the heard position.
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
private _source7 = [east,[3600,5900,0]] call BCT_spawnUnit;
_source7 disableAI "ALL";
_cleanupUnits pushBack _source7;
[leader _grp7, _heard7, 0, _source7] call bcombat_fnc_investigate;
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

[_cleanupUnits] call BCT_cleanup;
