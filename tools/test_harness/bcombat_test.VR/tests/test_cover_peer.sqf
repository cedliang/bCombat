// The departing actor can carry the last direct relationship for this
// route. A local MOVE between the two choices must withdraw it.
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
private _saved = [bcombat_degradation_distance,bcombat_allow_direct_hop,bcombat_allow_halt_cover];
bcombat_degradation_distance = -1;
bcombat_allow_direct_hop = false;
bcombat_allow_halt_cover = false;
private _cases = [];
private _people = [];
{
	private _base = [1070 + 400 * _forEachIndex, 4820, 0];
	private _u = [west,_base] call BCT_spawnUnit;
	private _p = (group _u) createUnit ["B_Soldier_F",_base vectorAdd [5,-5,0],[],0,"NONE"];
	(group _u) setBehaviour "AWARE";
	_people append [_u,_p];
	private _promote = (_forEachIndex mod 2) == 1;
	_cases pushBack [_u,_p,[_p,_u] select _promote,[_u,_p] select _promote,_base vectorAdd [0,300,0],_x];
} forEach ["leader","acting","leader point","acting point","leader waiting","acting waiting"];
{ [[_x] call BCT_waitUnitInit,"route peer initialized"] call BCT_assertTrue; } forEach _people;
{ group (_x select 0) addWaypoint [_x select 4,0]; } forEach _cases;
[[{
	_cases findIf {
		_x params ["_u","_p","","","_goal"];
		!([_u,_goal] call BCT_routePlan) || { formLeader _p != _u } || { formationLeader _p != _u }
	} < 0
},6] call BCT_waitUntil,"one direct follower on each route"] call BCT_assertTrue;
sleep 2;
{
	_x params ["","","_leaver","","","_case"];
	[[_leaver,"ordinary","control"] call BCT_submitCoverLaunch,_case + " separate first departure"] call BCT_assertTrue;
} forEach _cases;
private _separate = {
	_cases findIf {
		_x params ["","","_leaver","_actor","_goal"];
		!([_actor,_goal] call BCT_routePlan) || { count formationMembers _actor != 1 }
			|| { ([_leaver] call bcombat_fnc_cover_issued_move) isEqualTo [] }
	} < 0
};
[[_separate,5,0.03] call BCT_waitUntil,"actor now carries a plan alone"] call BCT_assertTrue;
sleep 0.15;
private _shared = {
	params ["_actor"];
	([_actor,expectedDestination _actor] call bcombat_fnc_cover_waypoint_alignment) param [2,false]
};
{
	_x params ["","","_leaver","_actor","_goal","_case"];
	private _peer = [_leaver,"routePeer",[]] call bcombat_fnc_cover_field;
	[_peer param [0,objNull], _actor,_case + " owns only the original relationship"] call BCT_assertEqual;
	[[_actor] call _shared,_case + " shared while the peer is away"] call BCT_assertTrue;
	if (_forEachIndex >= 4 && { _peer isNotEqualTo [] }) then {
		// Seed just the transient state observed on a fast server. Keep
		// the real departure, replacement command and group callbacks.
		_peer set [3,-2];
		[[_actor] call _shared,_case + " no authority while destination is pending"] call BCT_assertFalse;
		_x pushBack [_leaver,_peer,[_leaver] call bcombat_fnc_cover_issued_move];
	};
	if (_forEachIndex >= 2) then { _actor doMove _goal; };
} forEach _cases;
sleep 0.3;
{
	_x params ["","","_leaver","_actor","_goal","_case"];
	[[_actor,_goal] call BCT_routePlan,_case + " still on the same visible XY"] call BCT_assertTrue;
	[count formationMembers _actor,1,_case + " still separated"] call BCT_assertEqual;
	[[_actor] call _shared,_forEachIndex < 2,_case + " later Move voids the exception"] call BCT_assertEqual;
	if (_forEachIndex >= 4 && { count _x > 6 }) then {
		[[_leaver,"routePeer",[]] call bcombat_fnc_cover_field,[],_case + " replacement erased the pending peer"] call BCT_assertEqual;
		(_x select 6) call bcombat_fnc_cover_confirm_peer;
		[[_actor] call _shared,_case + " late confirmation cannot reinstate a replaced order"] call BCT_assertFalse;
	};
	if (_forEachIndex < 2) then {
		// In one pair the departing actor holds the record. In the
		// other it is the named peer. Do not yield during the round trip.
		private _g = group _leaver;
		private _member = [_leaver,_actor] select (_forEachIndex == 1);
		private _old = [_leaver,"routePeer",[]] call bcombat_fnc_cover_field;
		private _sent = [_leaver] call bcombat_fnc_cover_issued_move;
		[_old isNotEqualTo [],_case + " named before group change"] call BCT_assertTrue;
		isNil {
			[_member] joinSilent (createGroup [west,true]);
			[group _member != _g,_case + " left the group"] call BCT_assertTrue;
			[[_leaver,"routePeer",[]] call bcombat_fnc_cover_field,[],_case + " gone at departure"] call BCT_assertEqual;
			[_member] joinSilent _g;
			[_leaver,_old,_sent] call bcombat_fnc_cover_confirm_peer;
			[[_leaver,"routePeer",[]] call bcombat_fnc_cover_field,[],_case + " no same-frame revival"] call BCT_assertEqual;
		};
	};
	[_leaver] call bcombat_fnc_task_clear;
} forEach _cases;
[[{ _people findIf { ([_x,"routePeer",[]] call bcombat_fnc_cover_field) isNotEqualTo [] } < 0 },4,0.05]
	call BCT_waitUntil,"no peer evidence after claim release"] call BCT_assertTrue;
[_people] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_direct_hop = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
