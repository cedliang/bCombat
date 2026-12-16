// Compare a leader leaving two followers with two followers leaving
// the leader. Require the relationships only on real local departures.
// A personal order here has exactly the group waypoint's destination.
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
private _saved = [bcombat_degradation_distance,bcombat_allow_direct_hop,bcombat_allow_halt_cover,bcombat_allow_initiative];
bcombat_degradation_distance = -1;
bcombat_allow_direct_hop = false;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
private _actors = [];
private _cases = [];
{
	private _base = [1125+1260*_forEachIndex,3580,0];
	private _u = [west,_base] call BCT_spawnUnit;
	private _p = (group _u) createUnit ["B_Soldier_F",_base vectorAdd [5,-5,0],[],0,"NONE"];
	private _q = (group _u) createUnit ["B_Soldier_F",_base vectorAdd [-5,-5,0],[],0,"NONE"];
	group _u setBehaviour "AWARE";
	_actors append [_u,_p,_q];
	_cases pushBack [_u,_p,_q,_x,_base vectorAdd [0,500,0],_forEachIndex<3];
} forEach ["promotion","promoted point","departure","peers","leader point","intervening"];
{ [[_x] call BCT_waitUnitInit,"three-person route initialized"] call BCT_assertTrue; } forEach _actors;
{ group (_x select 0) addWaypoint [_x select 4,0]; } forEach _cases;
[[{
	_cases findIf {
		_x params ["_u","_p","_q","","_goal"];
		!([_u,_goal] call BCT_routePlan) || { count formationMembers _u != 3 }
			|| { [_p,_q] findIf { formLeader _x != _u || { formationLeader _x != _u } } >= 0 }
	} < 0
},8] call BCT_waitUntil,"all direct followers on an editable plan"] call BCT_assertTrue;
sleep 2;
{
	_x params ["_u","_p","","_case","","_promote"];
	private _first = [_p,_u] select _promote;
	[[_first,"ordinary","control"] call BCT_submitCoverLaunch,_case+" first request"] call BCT_assertTrue;
} forEach _cases;
private _departed = {
	params ["_who"];
	private _sent = [_who] call bcombat_fnc_cover_issued_move;
	_sent isNotEqualTo [] && { [_who,_sent] call BCT_routePlan }
};
[[{ _cases findIf { !([[_x select 1,_x select 0] select (_x select 5)] call _departed) } < 0 },
	4,0.02] call BCT_waitUntil,"first native leg in progress"] call BCT_assertTrue;
sleep 0.25;
private _peer = { [_this,"routePeer",[]] call bcombat_fnc_cover_field };
{
	_x params ["_u","_p","_q","_case","","_promote"];
	if (_promote) then {
		private _list = (_u call _peer) param [5,[]];
		[count _list==2 && { _p in _list && { _q in _list } },_case+" both original direct followers"] call BCT_assertTrue;
		doStop _q;
	} else {
		[(_p call _peer) param [0,objNull],_u,_case+" actual original anchor"] call BCT_assertEqual;
		[[_q,"ordinary","control"] call BCT_submitCoverLaunch,_case+" second departure"] call BCT_assertTrue;
	};
} forEach _cases;
[[{
	_cases findIf {
		_x params ["_u","_p","_q","","_goal","_promote"];
		private _carrier = [_u,_p] select _promote;
		!([_carrier,_goal] call BCT_routePlan) || { count formationMembers _carrier != 1 }
			|| { !_promote && { !([_q] call _departed) } }
	} < 0
},4,0.02] call BCT_waitUntil,"carrier alone and remaining follower accounted for"] call BCT_assertTrue;
// Intervene as soon as the second native plan becomes visible. On a
// fast server the event can precede publication and suspend both peers.
private _extra = _cases select 5;
_extra params ["_boss","_firstMover","_secondMover","","_point"];
isNil {
	private _stages = [_firstMover,_secondMover] apply { (_x call _peer) param [3,-3] };
	diag_log format ["[BCOMBAT_TEST] INFO intervening Move %1 stages %2 frame %3",clientOwner,_stages,diag_frameNo];
	if (-2 in _stages) then {
		[_stages,[-2,-2],"unpublished second leg also suspended the earlier peer"] call BCT_assertEqual;
		[([_boss,expectedDestination _boss] call bcombat_fnc_cover_waypoint_alignment) param [2,false],
			"neither suspended relationship lends the route"] call BCT_assertFalse;
	};
	_boss doMove _point;
};
sleep 0.25;
private _shared = {
	params ["_who"];
	([_who,expectedDestination _who] call bcombat_fnc_cover_waypoint_alignment) param [2,false]
};
{
	_x params ["_u","_p","_q","_case","_goal","_promote"];
	private _carrier = [_u,_p] select _promote;
	if (_case=="intervening") then {
		[_p call _peer,[],"earlier peer invalidated by the real intervening Move"] call BCT_assertEqual;
		[_q call _peer,[],"later peer invalidated by the real intervening Move"] call BCT_assertEqual;
		[[_carrier] call _shared,"no confirmation after a new personal Move"] call BCT_assertFalse;
		continue
	};
	[[_carrier] call _shared,_case+" editable with current departures"] call BCT_assertTrue;
	if (!_promote) then {
		[(_p call _peer) param [0,objNull],_u,_case+" another issue did not consume the first peer"] call BCT_assertEqual;
		[(_q call _peer) param [0,objNull],_u,_case+" later departure still names its anchor"] call BCT_assertEqual;
	};
	if (_case in ["promoted point","leader point"]) then { _carrier doMove _goal; };
	if (_case=="departure") then {
		private _group = group _u;
		isNil {
			[_q] joinSilent (createGroup [west,true]);
			[group _q != _group,"original follower left before reattachment"] call BCT_assertTrue;
			[_u call _peer,[],"departure immediately invalidates the original list"] call BCT_assertEqual;
			[_q] joinSilent _group;
		};
	};
} forEach _cases;
sleep 0.35;
{
	_x params ["_u","_p","_q","_case","_goal","_promote"];
	private _carrier = [_u,_p] select _promote;
	diag_log format ["[BCOMBAT_TEST] INFO three-person %1 %2 plans %3, peers %4",clientOwner,_case,
		[[_u,_p,_q]] call BCT_routeRoster,[_u,_p,_q] apply { _x call _peer }];
	if (_case=="departure") then {
		[_u call _peer,[],"rejoining cannot restore a stale roster"] call BCT_assertEqual;
	} else {
		[[_carrier,_goal] call BCT_routePlan,_case+" original XY"] call BCT_assertTrue;
		[count formationMembers _carrier,1,_case+" alone after assignment"] call BCT_assertEqual;
		[[_carrier] call _shared,_case in ["promotion","peers"],_case+" actual intervening command wins"] call BCT_assertEqual;
	};
	{ [_x] call bcombat_fnc_task_clear; } forEach [_u,_p,_q];
} forEach _cases;
private _remaining = {
	params ["_unit"];
	private _owner = _unit getVariable "bcombat_owner";
	if (isNil "_owner") exitWith { [] };
	private _cover = _owner get "cover";
	["routePeer","anchorMove"] select { _x in _cover }
};
[[{ _actors findIf {
	([_x] call _remaining) isNotEqualTo [] || { [_x,"move"] call bcombat_fnc_owner_holds }
} < 0 },4,0.05] call BCT_waitUntil,"released claims and evidence after interruption"] call BCT_assertTrue;
{
	private _observed = [_x,"anchorMove",grpNull] call bcombat_fnc_cover_field;
	diag_log format ["[BCOMBAT_TEST] INFO after group departure %1 member %2 anchor %3 unequal %4 remaining %5 held %6",
		clientOwner,_forEachIndex,_observed,_observed != grpNull,[_x] call _remaining,[_x,"move"] call bcombat_fnc_owner_holds];
	[_observed,grpNull,"no previous independent anchor"] call BCT_assertEqual;
	[_x call _peer,[],"no remaining direct relationship"] call BCT_assertEqual;
} forEach _actors;
[_actors] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_direct_hop = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
bcombat_allow_initiative = _saved select 3;
