// A replacement order in the scheduler gap wins even before its destination settles.
private _units = [];
{
	private _base = [1530,2600+80*_forEachIndex,0];
	private _u = [west,_base] call BCT_spawnUnit;
	_units pushBack _u;
	[[_u] call BCT_waitUnitInit, "launch fixture"] call BCT_assertTrue;
	private _east = _base vectorAdd [19,0,0];
	isNil {
		private _ok = [_u,"bcombat_fnc_task_move_to_cover",bcombat_task_prio_cover,[[_east,objNull,0],objNull,"incoming fire"]] call bcombat_fnc_task_set;
		[_ok,"accepted before replacement"] call BCT_assertTrue;
		[_u,_east,25] call bcombat_fnc_cover_blacklist_add;
		switch (_x) do {
			case "west": {
				_u doMove (_base vectorAdd [-50,0,0]);
				private _before = [_u] call bcombat_fnc_order_snapshot;
				_before set [3,[_east,"DoNotPlan"]];
				[[_u,_before,true] call bcombat_fnc_order_intact,"same MOVE string cannot hide a different destination"] call BCT_assertFalse;
			};
			case "stop": { doStop _u; };
			case "lock": { _u disableAI "PATH"; };
		};
	};
} forEach ["west","stop","lock","control"];
_units params ["_west","_stop","_lock","_control"];
[{ (getPosATL _west select 0) < 1527 && { (getPosATL _control select 0) > 1533 } },10,0.1] call BCT_waitUntil;
[(getPosATL _west select 0) < 1527,"mission Move progresses west"] call BCT_assertTrue;
[(getPosATL _control select 0) > 1533,"unchanged order progresses east"] call BCT_assertTrue;
[currentCommand _stop,"STOP","keep mission STOP"] call BCT_assertEqual;
[_lock checkAIFeature "PATH","keep PATH lock"] call BCT_assertFalse;
{
	[[_x,"move"] call bcombat_fnc_owner_holds,"no movement claim"] call BCT_assertFalse;
	[[_x,"moving"] call BCT_ownerEntries,[],"no cover command"] call BCT_assertEqual;
	[(group _x) getVariable ["bcombat_cover_blacklist",[]],[],"released reservation"] call BCT_assertEqual;
	[_x getVariable ["bcombat_stance",""],"","travel stance released"] call BCT_assertEqual;
} forEach [_west,_stop,_lock];
[_units] call BCT_cleanup;

// Later window. The task has accepted the order snapshot by the time it probes
// the lane. Return the real plan unchanged, giving the mission one turn at the
// end of that scheduled probe. No sleeps or changes to the actual issuers.
private _cases = [];
{
	private _path = _x;
	{
		private _u = [west, [1730, 2600 + 40 * count _cases, 0]] call BCT_spawnUnit;
		_u setDir ([90, 0] select (_path == "prior"));
		_cases pushBack [_u, _path, _x, 0];
	} forEach ([["Move", "Stop", "control"], ["Move", "control"]] select (_path == "prior"));
} forEach ["ordinary", "whole", "partial", "fallback", "prior"];
{ [[_x select 0] call BCT_waitUnitInit, "late order fixture"] call BCT_assertTrue; } forEach _cases;
// Both personal orders start north. Only one gets replaced.
private _prior = (_cases select { (_x select 1) == "prior" }) apply { _x select 0 };
{ _x doMove ((getPosATL _x) vectorAdd [0, 80, 0]); } forEach _prior;
[[{
	_prior findIf { currentCommand _x != "MOVE" || { (expectedDestination _x param [1, ""]) != "LEADER PLANNED" } } < 0
}, 4, 0.05] call BCT_waitUntil, "initial personal Moves planned"] call BCT_assertTrue;

call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call BCT_beginCoverLaunch;
{
	_x params ["_u", "_path", "_order"];
	[[_u, _path, _order] call BCT_submitCoverLaunch, format ["%1 %2 accepted", _path, _order]] call BCT_assertTrue;
} forEach _cases;
// A hop can run east even while the new command is visible, then move west.
// Record the furthest excursion, including while the controls are travelling.
[{
	private _done = true;
	{
		_x params ["_u", "", "_order", "_peak"];
		private _dx = (getPosATL _u select 0) - 1730;
		_x set [3, _peak max _dx];
		if (_order == "control") then {
			if (_dx < 6) then { _done = false; };
		} else {
			if ([_u] call bcombat_fnc_has_task || { _order == "Move" && { _dx > -3 } }) then { _done = false; };
		};
	} forEach _cases;
	_done
}, 10, 0.05] call BCT_waitUntil;
call BCT_endCoverLaunch;
{
	_x params ["_u", "_path", "_order", "_peak"];
	private _log = [_u, "moving"] call BCT_ownerEntries;
	private _dx = (getPosATL _u select 0) - 1730;
	private _msg = format ["%1 %2", _path, _order];
	diag_log format ["[BCOMBAT_TEST] INFO launch %1, east peak %2 m, final %3 m, cmd %4, travel %5", _msg, _peak toFixed 1, _dx toFixed 1, currentCommand _u, _log];
	private _cmd = switch (_order) do { case "Move": { "MOVE" }; case "Stop": { "STOP" }; default { ["", "MOVE"] select (_path == "prior") }; };
	[_u getVariable ["BCT_launchSeen", []], [true, ["", "too far"] select (_path in ["ordinary", "prior"]), _cmd], _msg + " scheduled intervention before issue"] call BCT_assertEqual;
	if (_path == "fallback" || { _order != "control" }) then {
		[getForcedSpeed _u, [-1, 1.5] select (_path == "fallback"), _msg + " mission speed"] call BCT_assertEqual;
	};
	if (_order == "control") then {
		[(_log param [0, []]) param [4, ""], ["direct hop", "doMove"] select !(_path in ["whole", "partial"]), _msg + " launch method"] call BCT_assertEqual;
		[_dx >= 6, _msg + " travels east"] call BCT_assertTrue;
	} else {
		[_log isEqualTo [], _msg + " no stale launch"] call BCT_assertTrue;
		[_peak < 1 && { if (_order == "Move") then { _dx < -3 } else { abs _dx < 1 && { currentCommand _u == "STOP" } } }, _msg + " mission order wins"] call BCT_assertTrue;
		[[_u, "move"] call bcombat_fnc_owner_holds, _msg + " claim released"] call BCT_assertFalse;
		[(group _u) getVariable ["bcombat_cover_blacklist", []], [], _msg + " reservation released"] call BCT_assertEqual;
		[_u getVariable ["bcombat_stance", ""], "", _msg + " stance released"] call BCT_assertEqual;
	};
	[_u] call bcombat_fnc_task_clear;
} forEach _cases;
[_cases apply { _x select 0 }] call BCT_cleanup;

// Interrupt a real short move. A cancelled script deliberately keeps running
// until the next identity check, as can happen during asynchronous terminate.
private _guards = [];
{
	private _u = [west, [1980, 2600 + 40 * _forEachIndex, 0]] call BCT_spawnUnit;
	_u setDir 90;
	_u disableAI "AUTOTARGET";
	_guards pushBack [_u, _x];
} forEach ["PATH", "MOVE", "COVER", "speed", "cancel", "replace", "refresh", "holdLock", "holdMove", "holdStop", "ended"];
{
	_x params ["_u", "_case"];
	[[_u] call BCT_waitUnitInit, _case + " initialized"] call BCT_assertTrue;
	if (_case in ["holdLock", "holdMove", "holdStop"]) then {
		private _point = getPosATL _u;
		doStop _u;
		[_u, _u, _point, [], time + 60, time + 60] call BCT_fakeCoverHold;
		[_u, "move", ["STOP", _point]] call bcombat_fnc_owner_note_issued;
		private _epoch = ([group _u] call bcombat_fnc_group_halt_state) select 1;
		[_u, "halt", _epoch] call bcombat_fnc_cover_adopt;
		_u setVariable ["BCT_heldEpoch", _epoch];
	};
} forEach _guards;
private _frame = diag_frameNo;
waitUntil { diag_frameNo - _frame > bcombat_owner_own_frames };
private _interrupt = {
	params ["_u", "_case"];
	switch (_case) do {
		case "PATH"; case "MOVE"; case "COVER": { _u disableAI _case; };
		case "speed": { _u forceSpeed 0; };
		case "holdLock": { _u disableAI "PATH"; };
		case "holdMove": { _u doMove ((getPosATL _u) vectorAdd [-50, 0, 0]); };
		case "holdStop": { doStop _u; };
		case "cancel"; case "replace": {
			isNil {
				private _handle = (_u getVariable "bcombat_task") select 0;
				[_u, _handle, true] call bcombat_fnc_task_clear;
				if (_case == "replace") then {
					private _goal = (getPosATL _u) vectorAdd [-50, 0, 0];
					[[_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_goal, objNull, 0]]] call bcombat_fnc_task_set, "replacement accepted"] call BCT_assertTrue;
					[_u, _goal, 25] call bcombat_fnc_cover_blacklist_add;
				};
			};
		};
		case "refresh": {
			// Age just this plan. The new Move arrives during the real re-probe.
			_u setVariable ["BCT_launchCase", ["whole", "Move", {}]];
			if (canSuspend) then { sleep 0.6; };
		};
		case "ended": { _u setVariable ["BCT_interruptAfterStart", true]; };
	};
};
call BCT_beginCoverLaunch;
BCT_launchStart = bcombat_fnc_hop_start;
bcombat_fnc_hop_start = {
	private _hop = _this call BCT_launchStart;
	private _u = _this select 0;
	if (canSuspend && { _u getVariable ["BCT_interruptAfterStart", false] } && { "start" in _hop }) then {
		_u doMove ((getPosATL _u) vectorAdd [-50, 0, 0]);
		[{ (_hop get "result") != "" }, 3, 0.05] call BCT_waitUntil;
		_u setVariable ["BCT_hopResult", _hop get "result"];
	};
	_hop
};
{
	_x params ["_u", "_case"];
	[[_u, "whole", _case, _interrupt] call BCT_submitCoverLaunch, _case + " accepted"] call BCT_assertTrue;
} forEach _guards;
[{
	_guards findIf {
		_x params ["_u", "_case"];
		(_case != "replace" && { [_u] call bcombat_fnc_has_task })
			|| { _case in ["replace", "refresh", "holdMove", "ended"] && { (getPosATL _u select 0) >= 1977 } }
	} < 0
}, 8, 0.05] call BCT_waitUntil;
bcombat_fnc_hop_start = BCT_launchStart;
BCT_launchStart = nil;
call BCT_endCoverLaunch;
{
	_x params ["_u", "_case"];
	private _log = [_u, "moving"] call BCT_ownerEntries;
	private _seen = _u getVariable ["BCT_launchSeen", []];
	private _dx = (getPosATL _u select 0) - 1980;
	private _spots = (group _u) getVariable ["bcombat_cover_blacklist", []];
	[_seen select [0, 2], [true, ""], _case + " planned a short hop"] call BCT_assertEqual;
	if (_case == "replace") then {
		[_dx < -3 && { [_u, "move"] call bcombat_fnc_owner_holds } && { count _log == 1 }
			&& { count _spots == 1 && { (_spots select 0 select 0 select 0) < 1931 } }, "only the new task owns the westward walk and its reservation"] call BCT_assertTrue;
	} else {
		if (_case == "ended") then {
			[_u getVariable ["BCT_hopResult", ""], "order", "new order ended the first hop before the task resumed"] call BCT_assertEqual;
			[_log apply { _x select 4 }, ["direct hop"], "an ended hop cannot start fallback travel"] call BCT_assertEqual;
		} else {
			[_log, [], _case + " no launch"] call BCT_assertEqual;
		};
		if (_case in ["refresh", "holdMove", "ended"]) then {
			[_seen param [2, ""], ["MOVE", ""] select (_case == "ended"), _case + " command at probe return"] call BCT_assertEqual;
			[_dx < -3, _case + " moved west"] call BCT_assertTrue;
		} else {
			[abs _dx < 1, _case + " stayed put"] call BCT_assertTrue;
		};
		if (_case == "holdLock") then {
			[[_u, "trigger", ""] call bcombat_fnc_cover_field, "halt", "veto kept previous hold policy"] call BCT_assertEqual;
			[[_u] call bcombat_fnc_cover_halt_epoch, _u getVariable "BCT_heldEpoch", "veto kept previous halt epoch"] call BCT_assertEqual;
			[_u checkAIFeature "PATH", "prior hold kept mission lock"] call BCT_assertFalse;
		};
		if (_case in ["PATH", "MOVE", "COVER"]) then { [_u checkAIFeature _case, _case + " remained locked"] call BCT_assertFalse; };
		[currentCommand _u == "STOP", _case in ["holdLock", "holdStop"], _case + " STOP ownership"] call BCT_assertEqual;
		[[_u, "move"] call bcombat_fnc_owner_holds, _case == "holdLock", _case + " movement claim"] call BCT_assertEqual;
		[_spots, [], _case + " reservation released"] call BCT_assertEqual;
		[getForcedSpeed _u, [-1, 0] select (_case == "speed"), _case + " speed"] call BCT_assertEqual;
		[_u checkAIFeature "TARGET" && { !(_u checkAIFeature "AUTOTARGET") }, _case + " preserved AI features"] call BCT_assertTrue;
		{
			[isNil { _u getVariable _x }, _case + " cleared " + _x] call BCT_assertTrue;
		} forEach ["bcombat_stance", "bcombat_task", "bcombat_hop", "bcombat_task_ai_state", "bcombat_hop_ai_state"];
	};
	[_u] call bcombat_fnc_task_clear;
} forEach _guards;
[_guards apply { _x select 0 }] call BCT_cleanup;
