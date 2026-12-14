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

BCT_launchProbe = bcombat_fnc_hop_probe;
bcombat_fnc_hop_probe = {
	private _plan = _this call BCT_launchProbe;
	private _u = _this select 0;
	private _case = _u getVariable ["BCT_launchCase", []];
	// For a partial hop, wait until the short first leg itself has been checked.
	if (_case isNotEqualTo [] && { (_this param [5, false]) == ((_case select 0) == "partial") }) then {
		_u setVariable ["BCT_launchCase", nil];
		private _before = canSuspend && { !([_u] call bcombat_fnc_hop_active) } && { ([_u] call bcombat_fnc_cover_issued_move) isEqualTo [] };
		private _old = [_u] call bcombat_fnc_order_snapshot;
		// A speed cap after the probe rules out the hop but permits a walk.
		if ((_case select 0) == "fallback") then { _u forceSpeed 1.5; };
		switch (_case select 1) do {
			case "Move": { _u doMove ((getPosATL _u) vectorAdd [-50, 0, 0]); };
			case "Stop": { doStop _u; };
		};
		if ((_case select 0) == "prior") then {
			[_old select 2, "MOVE", "prior Move visible"] call BCT_assertEqual;
			[[_u, _old] call bcombat_fnc_order_intact, (_case select 1) == "control", format ["replacement distinguishable %1 vs %2", _old select 3, expectedDestination _u]] call BCT_assertEqual;
		};
		_u setVariable ["BCT_launchSeen", [_before, _plan get "why", currentCommand _u]];
	};
	_plan
};
{
	_x params ["_u", "_path", "_order"];
	private _east = (getPosATL _u) vectorAdd [[19, 8] select (_path in ["whole", "fallback"]), 0, 0];
	private _trigger = ["request", "incoming fire"] select (_path == "partial");
	isNil {
		_u setVariable ["BCT_launchCase", [_path, _order]];
		private _ok = [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_east, objNull, 0], objNull, _trigger]] call bcombat_fnc_task_set;
		[_ok, format ["%1 %2 accepted", _path, _order]] call BCT_assertTrue;
		[_u, _east, 25] call bcombat_fnc_cover_blacklist_add;
	};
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
bcombat_fnc_hop_probe = BCT_launchProbe;
BCT_launchProbe = nil;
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
