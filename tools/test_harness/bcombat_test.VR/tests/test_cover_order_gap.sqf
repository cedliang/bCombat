// A matching Move can be given while the leader's start is pending,
// or to that leader alone while the original follower is already away.
// Require the physical result for both soldiers after the next turn.
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
call compile preprocessFileLineNumbers "bench\launch_observe.sqf";
private _saved = [bcombat_degradation_distance,bcombat_debug_enable,bcombat_allow_halt_cover,bcombat_allow_direct_hop];
bcombat_degradation_distance = -1;
bcombat_debug_enable = true;
bcombat_allow_halt_cover = false;
bcombat_allow_direct_hop = false;
private _people = [];
private _cases = [];
{
	private _base = [920 + 1150 * _forEachIndex, 6610, 0];
	private _u = [west,_base] call BCT_spawnUnit;
	private _p = (group _u) createUnit ["B_Soldier_F",_base vectorAdd [5,-5,0],[],0,"NONE"];
	private _team = [_u,_p];
	private _north = _base vectorAdd [0,490,0];
	private _point = [_north,_north vectorAdd [150,0,0]] select (_x == "different");
	_u setVariable ["BCT_routeInput",[_team,_point]];
	(group _u) setBehaviour "AWARE";
	{ _x setUnitPos "UP"; _x setDir 0; } forEach _team;
	_people append _team;
	_cases pushBack [_u,_p,_x,_north,_point,_base vectorAdd [-380,100,0]];
} forEach ["leader","waiting","earlier","personal","different","route"];
{ [[_x] call BCT_waitUnitInit,"paired order actor initialized"] call BCT_assertTrue; } forEach _people;
{ group (_x select 0) addWaypoint [_x select 3,0]; } forEach _cases;
[[{
	_cases findIf {
		_x params ["_u","_p","","_north"];
		!([_u,_north] call BCT_routePlan) || { formLeader _p != _u } || { formationLeader _p != _u }
	} < 0
},8] call BCT_waitUntil,"paired orders start on an editable route"] call BCT_assertTrue;
(_cases select 2) params ["_early","_mate","","_fixed"];
[_early,_mate] doMove _fixed;
sleep 2;

private _replace = {
	params ["_subject","_case"];
	private _u = leader _subject;
	(_u getVariable "BCT_routeInput") params ["_team","_point"];
	if (_case == "waiting") then {
		[[{ ([_u,"waiting"] call BCT_ownerEntries) isNotEqualTo [] },1,0.01] call BCT_waitUntil,
			"leader already yielding to this follower"] call BCT_assertTrue;
	};
	[[_u,"move"] call bcombat_fnc_owner_holds,_case + " unissued leader"] call BCT_assertFalse;
	_u setVariable ["BCT_teamAt",time];
	_team doMove _point;
	// A transient empty native destination must have settled again.
	sleep 0.15;
	[[_u,_point] call BCT_routePlan,_case + " same MOVE visible after replacement"] call BCT_assertTrue;
};
call BCB_launchObserve;
isNil {
	{
		_x params ["_u","_p","_case"];
		if (_case in ["leader","waiting"]) then {
			private _probe = [{},_replace] select (_case == "leader");
			[[_u,"ordinary",_case,_probe,true] call BCT_submitCoverLaunch,_case + " leader admitted"] call BCT_assertTrue;
		};
		if (_case != "leader") then {
			private _probe = [{},_replace] select (_case == "waiting");
			[[_p,"whole",_case,_probe] call BCT_submitCoverLaunch,_case + " partner admitted"] call BCT_assertTrue;
		};
	} forEach _cases;
};
sleep 1.2;
{
	_x params ["_u","_p","_case","_north","_point"];
	if (_case in ["leader","waiting"]) then {
		[!isNil { _u getVariable "BCT_teamAt" },_case + " real input in the probe"] call BCT_assertTrue;
		[_u getVariable ["BCB_issues",[]],[],_case + " settled team order vetoes launch"] call BCT_assertEqual;
		[isNil { _u getVariable "bcombat_move_to_cover_checktime" },_case + " no long charge on veto"] call BCT_assertTrue;
		[[_u] call bcombat_fnc_cover_moving,_case + " pending handle released"] call BCT_assertFalse;
		[((group _u) getVariable ["bcombat_cover_blacklist",[]]) findIf { (_x select 2) == _u },-1,
			_case + " original reservation released"] call BCT_assertEqual;
	} else {
		[[_p,"move"] call bcombat_fnc_owner_holds,_case + " active partner claim"] call BCT_assertTrue;
		[count (_p getVariable ["BCB_issues",[]]),1,_case + " partner started"] call BCT_assertEqual;
		[([_p,"routePeer",[]] call bcombat_fnc_cover_field) param [0,objNull],_u,
			_case + " direct relationship at issue"] call BCT_assertEqual;
		if (_case in ["personal","different"]) then { _u doMove _point; };
		if (_case == "route") then { [group _u,currentWaypoint group _u] setWaypointPosition [_north,0]; };
	};
} forEach _cases;
call BCB_launchRestore;
[[{
	_people findIf { [_x,"move"] call bcombat_fnc_owner_holds || { [_x] call bcombat_fnc_cover_moving } } < 0
},32,0.1] call BCT_waitUntil,"all original movements handed back"] call BCT_assertTrue;
sleep 3;
{
	_x params ["_u","_p","_case","","","_turn"];
	if !(_case in ["leader","waiting"]) then {
		[([_p,"holding"] call BCT_ownerEntries) isNotEqualTo [],_case + " partner arrived and held"] call BCT_assertTrue;
	};
	_x pushBack [getPosATL _u,getPosATL _p];
	[group _u,currentWaypoint group _u] setWaypointPosition [_turn,0];
} forEach _cases;
sleep 20;
{
	_x params ["_u","_p","_case","","_point","_turn","_from"];
	private _personal = _case in ["personal","different"];
	{
		private _leader = [_u,_p] select (_personal && { _x == _p });
		private _goal = [_point,_turn] select (_case == "route" || { _personal && { _x == _p } });
		private _gain = ((_from select _forEachIndex) distance2D _goal) - (_x distance2D _goal);
		diag_log format ["[BCOMBAT_TEST] INFO paired duty %1 %2 member %3 gain %4 plan %5 roster %6",
			clientOwner,_case,_forEachIndex,_gain,expectedDestination _x,[[_u,_p]] call BCT_routeRoster];
		[_gain > 10,_case + " travel on the subsequent order"] call BCT_assertTrue;
		[formLeader _x == _leader && { formationLeader _x == _leader }
			&& { [_leader,_goal] call BCT_routePlan },_case + " actual carrier and destination"] call BCT_assertTrue;
		[[_x] call BCT_routeClean,_case + " movement cleanup"] call BCT_assertTrue;
		[[_x,"routePeer",[]] call bcombat_fnc_cover_field,[],_case + " no live peer"] call BCT_assertEqual;
		[[_x,"anchorMove",grpNull] call bcombat_fnc_cover_field,grpNull,_case + " no anchor change"] call BCT_assertEqual;
	} forEach [_u,_p];
} forEach _cases;
[_people] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_debug_enable = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
bcombat_allow_direct_hop = _saved select 3;
