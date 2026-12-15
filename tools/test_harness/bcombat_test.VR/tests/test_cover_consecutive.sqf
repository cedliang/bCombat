// Both soldiers independently depart. The original leader comes back
// first and has another detour before the other soldier returns. Vary
// the order in between. Identical visible points require opposite turns.
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
private _saved = [bcombat_degradation_distance, bcombat_allow_direct_hop, bcombat_allow_halt_cover];
bcombat_degradation_distance = -1;
bcombat_allow_direct_hop = false;
bcombat_allow_halt_cover = false;
private _people = [];
private _cases = [];
{
	private _base = [1800 + 1150 * _forEachIndex, 2520, 0];
	private _u = [west, _base] call BCT_spawnUnit;
	private _p = (group _u) createUnit ["B_Soldier_F", _base vectorAdd [5,-5,0], [], 0, "NONE"];
	(group _u) setBehaviour "AWARE";
	_people append [_u, _p];
	private _goal = _base vectorAdd [0, 410, 0];
	private _point = [_goal, _goal vectorAdd [65,0,0]] select (_x == "different");
	_cases pushBack [_u, _p, _goal, _point, _x, _base vectorAdd [-310,110,0]];
} forEach ["route", "immediate", "settled", "different", "absence"];
{ [[_x] call BCT_waitUnitInit, "second detour actor initialized"] call BCT_assertTrue; } forEach _people;
{ group (_x select 0) addWaypoint [_x select 2, 0]; } forEach _cases;
[[{
	_cases findIf {
		_x params ["_u", "_p", "_goal"];
		!([_u, _goal] call BCT_routePlan) || { formLeader _p != _u } || { formationLeader _p != _u }
	} < 0
}, 8] call BCT_waitUntil, "all pairs moving with one direct follower"] call BCT_assertTrue;
sleep 2;
private _held = {
	params ["_who"];
	currentCommand _who == "STOP" && { !([_who] call bcombat_fnc_has_task) }
		&& { [_who] call bcombat_fnc_cover_owns_stop }
};
private _send = {
	params ["_slot"];
	{
		[[_x select _slot, "ordinary", "control"] call BCT_submitCoverLaunch, (_x select 4) + " walk admitted"] call BCT_assertTrue;
	} forEach _cases;
	[[{ _cases findIf { !([_x select _slot] call _held) } < 0 }, 14, 0.05] call BCT_waitUntil,
		"actors walked into real cover holds"] call BCT_assertTrue;
	{
		[[_x select _slot, time + 44, time + 44] call bcombat_fnc_cover_hold_begin, "keep the two holds overlapping"] call BCT_assertTrue;
	} forEach _cases;
};
private _release = {
	params ["_actor"];
	[[_actor, time - 1, time - 1] call bcombat_fnc_cover_hold_begin, "release the actual hold"] call BCT_assertTrue;
	[_actor] call bcombat_fnc_task_rejoin;
};
private _peer = {
	params ["_actor"];
	([_actor, "routePeer", []] call bcombat_fnc_cover_field) param [0, objNull]
};
[0] call _send;
{
	_x params ["_u", "_p", "_goal"];
	[[_u] call _peer, _p, "leader still knows the original peer"] call BCT_assertEqual;
	[[_p, _goal] call BCT_routePlan && { count formationMembers _p == 1 }, "partner temporarily leads itself"] call BCT_assertTrue;
} forEach _cases;
[1] call _send;
{
	_x params ["_u", "_p", "", "_point", "_case"];
	[[_p] call _peer, _u, _case + " partner carries only the leader"] call BCT_assertEqual;
	[[_p, "routeGroup", grpNull] call bcombat_fnc_cover_field, group _p, _case + " same route"] call BCT_assertEqual;
	isNil {
		[_u] call _release;
		if (_case == "immediate") then { _u doMove _point; };
	};
} forEach _cases;
[[{ _cases findIf { !([_x select 0, _x select 2] call BCT_routePlan) } < 0 }, 6, 0.05] call BCT_waitUntil,
	"original XY active again before the next orders"] call BCT_assertTrue;
{
	_x params ["_u", "_p", "", "_point", "_case"];
	if (_case == "absence") then {
		// The mission will order the leader while the holder of the
		// reciprocal record cannot see commands to its former group.
		[_p] joinSilent (createGroup [west,true]);
		[group _p != group _u, "partner away at order"] call BCT_assertTrue;
		[[_p] call _peer, objNull, "left before the intervening order"] call BCT_assertEqual;
	};
	if (_case in ["settled","different","absence"]) then { _u doMove _point; };
} forEach _cases;
sleep 0.5;
{
	_x params ["_u", "_p", "", "_point", "_case"];
	if (_case == "absence") then {
		[_p] joinSilent (group _u);
		[group _p, group _u, "same partner rejoined before second choice"] call BCT_assertEqual;
	};
	[[_u, _point] call BCT_routePlan && { count formationMembers _u == 1 }, _case + " isolated again"] call BCT_assertTrue;
	[[_p] call _peer, [objNull, _u] select (_case == "route"), _case + " real replacement withdraws the relationship"] call BCT_assertEqual;
} forEach _cases;
[0] call _send;
{
	_x params ["_u", "_p", "", "_point", "_case"];
	[[_u] call _peer, objNull, _case + " no further loan while isolated"] call BCT_assertEqual;
	[[_u, "routeGroup", grpNull] call bcombat_fnc_cover_field, [grpNull, group _u] select (_case == "route"),
		_case + " obligation at second arrival"] call BCT_assertEqual;
	[_u] call _release;
	if (_case == "absence") then {
		[[_p, "move"] call bcombat_fnc_owner_holds, "membership change displaced the old hold"] call BCT_assertFalse;
	} else {
		[_p] call _release;
	};
} forEach _cases;
sleep 2;
{
	_x params ["_u", "_p", "", "", "", "_turn"];
	_x pushBack [getPosATL _u, getPosATL _p];
	[group _u, currentWaypoint group _u] setWaypointPosition [_turn, 0];
} forEach _cases;
sleep 20;
{
	_x params ["_u", "_p", "", "_point", "_case", "_turn", "_from"];
	private _duty = [_point, _turn] select (_case == "route");
	[[_u, _duty] call BCT_routePlan, _case + " leader kept its mission order"] call BCT_assertTrue;
	{
		private _goal = [_duty, _turn] select (_x == _p);
		private _gain = ((_from select _forEachIndex) distance2D _goal) - (_x distance2D _goal);
		diag_log format ["[BCOMBAT_TEST] INFO second trip %1 member %2 gain %3 plan %4 parents %5", _case, _forEachIndex,
			_gain, expectedDestination _x, [[_u,_p] find formLeader _x, [_u,_p] find formationLeader _x]];
		[_gain > 10, _case + " travelled on the later obligation"] call BCT_assertTrue;
		[[_x] call _peer, objNull, _case + " no relationship after release"] call BCT_assertEqual;
		[[_x, "move"] call bcombat_fnc_owner_holds, _case + " no movement claim"] call BCT_assertFalse;
	} forEach [_u, _p];
} forEach _cases;
[_people] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_direct_hop = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
