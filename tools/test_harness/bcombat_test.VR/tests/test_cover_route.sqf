// Start from the same northbound plan. A private Move can have exactly the
// waypoint's coordinates. Only a shared formation should take a later turn.
private _cases = [];
{
	private _base = [1200 + 350 * _forEachIndex, 7150, 0];
	private _g = createGroup [west, true];
	private _team = [];
	{
		private _u = _g createUnit ["B_Soldier_F", _base vectorAdd _x, [], 0, "NONE"];
		_u allowDamage false;
		_team pushBack _u;
	} forEach [[0,0,0], [5,-5,0], [-5,-5,0], [10,-10,0]];
	_g setBehaviour "COMBAT";
	_g setCombatMode "YELLOW";
	_cases pushBack [_x, _team, _team select (parseNumber (_x == "acting")), _base vectorAdd [0,250,0], _base vectorAdd [230,25,0]];
} forEach ["during", "after", "acting", "private", "replace", "chain", "lock", "scope", "regroup", "stop"];
{
	{ [[_x, 8] call BCT_waitUnitInit, "route member initialized"] call BCT_assertTrue } forEach (_x select 1);
} forEach _cases;
{
	_x params ["", "_team", "", "_goal"];
	private _wp = (group (_team select 0)) addWaypoint [_goal, 0];
	_wp setWaypointType "MOVE";
	_x pushBack _wp;
} forEach _cases;
private _planned = {
	params ["_u", "_pos"];
	private _plan = expectedDestination _u;
	currentCommand _u == "MOVE" && { (_plan param [1, ""]) == "LEADER PLANNED" }
		&& { (_plan select 0) distance2D _pos < 0.1 }
};
private _ready = [{
	(_cases findIf { !([(_x select 1) select 0, _x select 3] call _planned) }) == -1
}, 6] call BCT_waitUntil;
[_ready, "all original leaders planned the first waypoint"] call BCT_assertTrue;
{
	_x params ["_case", "_team", "_u", "_north"];
	if (_case == "acting") then { doStop (_team select 0) };
	if (_case == "private") then { _u doMove _north };
} forEach _cases;
private _walk = {
	params ["_u", "_case"];
	private _spot = (getPosATL _u) vectorAdd [7,0,0];
	private _started = [_u, "bcombat_fnc_task_move_to_cover", bcombat_task_prio_cover, [[_spot, objNull, 2]]] call bcombat_fnc_task_set;
	[_started, format ["%1 cover walk accepted", _case]] call BCT_assertTrue;
};
{
	_x params ["_case", "", "_u", "_north"];
	private _ok = [{
		[_u, _north] call _planned && { (count formationMembers _u > 1) == (_case != "private") }
	}, 4, 0.05] call BCT_waitUntil;
	[_ok, format ["%1 has expected formation at cover entry", _case]] call BCT_assertTrue;
	[_u, _case] call _walk;
} forEach _cases;
// Extend each real hold as it arrives so the slowest walker cannot race the edit.
private _holdAll = {
	params ["_pending"];
	private _held = [{
		{
			if (isNull _x) then { continue };
			if ((([_x] call bcombat_fnc_cover_hold) param [3, -1]) >= 0 && { currentCommand _x == "STOP" }
				&& { !([_x] call bcombat_fnc_cover_moving) }) then {
				[_x, time + 60, time + 60] call bcombat_fnc_cover_hold_begin;
				_pending set [_forEachIndex, objNull];
			};
		} forEach _pending;
		(_pending findIf { !isNull _x }) == -1
	}, 15, 0.05] call BCT_waitUntil;
	[_held, format ["all walkers reached a hold, pending %1", _pending]] call BCT_assertTrue;
};
[_cases apply { _x select 2 }] call _holdAll;
// Wait out the owner watcher's grace frames before issuing another STOP.
private _frame = diag_frameNo;
waitUntil { diag_frameNo - _frame > bcombat_owner_own_frames };
private _chain = objNull;
private _newLeader = objNull;
{
	_x params ["_case", "", "_u", "", "_east", "_wp"];
	if (_case != "after") then { _wp setWaypointPosition [_east, 0] };
	if (_case == "replace") then { _u doMove (_east vectorAdd [-420,0,0]) };
	if (_case == "stop") then { doStop _u };
	if (_case == "chain") then { _chain = _u; [_u, _case] call _walk };
	if (_case == "regroup") then {
		_newLeader = [west, (getPosATL _u) vectorAdd [5,0,0]] call BCT_spawnUnit;
		(group _newLeader) addWaypoint [_east, 0];
		// Joining this moving group replaces the STOP with native MOVE.
		[_u] joinSilent (group _newLeader);
	};
} forEach _cases;
[[{ count ([_chain, "holding"] call BCT_ownerEntries) == 2 }, 15] call BCT_waitUntil, "second walk acquired another hold"] call BCT_assertTrue;
{
	_x params ["_case", "_team", "_u", "_north", "_east", "_wp"];
	isNil {
		private _enabled = bcombat_enable;
		if (_case == "scope") then { bcombat_enable = false };
		if (_case == "acting") then {
			// Simulate player takeover while the actual group leader is stopped.
			// Use ordinary stopped-leader protection until AI control returns.
			private _playerLed = bcombat_fnc_is_player_led;
			bcombat_fnc_is_player_led = { true };
			[_u, time, time] call bcombat_fnc_cover_hold_begin;
			[_u] call bcombat_fnc_task_rejoin;
			bcombat_fnc_is_player_led = _playerLed;
			[[_u, "move"] call bcombat_fnc_owner_holds, "player takeover blocks shared route return"] call BCT_assertTrue;
		};
		if (_case == "lock") then {
			_u disableAI "PATH";
			[_u, time, time] call bcombat_fnc_cover_hold_begin;
			[_u] call bcombat_fnc_task_rejoin;
			[[_u, "move"] call bcombat_fnc_owner_holds, "PATH lock retains the stop"] call BCT_assertTrue;
			_u enableAI "PATH";
		};
		[_u, time, time] call bcombat_fnc_cover_hold_begin;
		[_u] call bcombat_fnc_task_rejoin;
		bcombat_enable = _enabled;
	};
	private _event = [_u, "released"] call BCT_ownerLastEntry;
	private _expect = switch (_case) do {
		case "private": { "doMove prior move" };
		case "stop"; case "replace"; case "regroup": { "none" };
		default { "doFollow self" };
	};
	[_event param [4, ""], _expect, format ["%1 return order, log %2", _case, [_u] call BCT_ownerEntries]] call BCT_assertEqual;
	[[_u, "routeGroup", false] call bcombat_fnc_cover_field, false, format ["%1 cleared its saved group", _case]] call BCT_assertEqual;
	[[_u, "move"] call bcombat_fnc_owner_holds, format ["%1 released movement", _case]] call BCT_assertFalse;
	if (_case == "after") then {
		[[{ [_u, _north] call _planned }, 4] call BCT_waitUntil, "north plan resumed before later edit"] call BCT_assertTrue;
		_wp setWaypointPosition [_east, 0];
	};
} forEach _cases;
{
	_x params ["_case", "_team", "_u", "_north", "_east"];
	if (_case == "stop") then {
		[currentCommand _u, "STOP", "replacement stop survives release"] call BCT_assertEqual;
		[_team] call BCT_cleanup;
		continue
	};
	private _goal = switch (_case) do {
		case "private": { _north };
		case "replace": { _east vectorAdd [-420,0,0] };
		default { _east };
	};
	private _ok = [{
		currentCommand _u != "STOP" && { [formLeader _u, _goal] call _planned }
	}, 5] call BCT_waitUntil;
	[_ok, format ["%1 follows the intended route, plan %2", _case, expectedDestination _u]] call BCT_assertTrue;
	if (_case == "regroup") then {
		[formLeader _u, _newLeader, "new group owns the move after regrouping"] call BCT_assertEqual;
	};
	if (_case == "acting") then {
		[currentCommand (_team select 0), "STOP", "acting leader left the original leader stopped"] call BCT_assertEqual;
	};
	[_team] call BCT_cleanup;
} forEach _cases;
[[_newLeader]] call BCT_cleanup;
