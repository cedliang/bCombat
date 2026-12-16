// A personal point for the leader leaves two other soldiers responsible
// for the editable route. Use actual independent trips and the later turn.
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
call compile preprocessFileLineNumbers "bench\launch_observe.sqf";
private _saved = [bcombat_degradation_distance,bcombat_allow_direct_hop,bcombat_allow_halt_cover,
	bcombat_allow_initiative,bcombat_debug_enable];
bcombat_degradation_distance = -1;
bcombat_allow_direct_hop = false;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
bcombat_debug_enable = true;
private _actors = [];
private _groups = [];
{
	private _base = [1780+2500*_forEachIndex,5500,0];
	private _north = _base vectorAdd [0,490,0];
	private _point = [_north,_north vectorAdd [90,0,0]] select (_x=="distinct");
	private _u = [west,_base] call BCT_spawnUnit;
	private _p = (group _u) createUnit ["B_Soldier_F",_base vectorAdd [5,-5,0],[],0,"NONE"];
	private _q = (group _u) createUnit ["B_Soldier_F",_base vectorAdd [-5,-5,0],[],0,"NONE"];
	group _u setBehaviour "AWARE";
	{ _x setUnitPos "UP"; _x setDir 0; } forEach [_u,_p,_q];
	_actors append [_u,_p,_q];
	_groups pushBack [_u,[_p,_q],_x,_north,_point,_base vectorAdd [-360,150,0]];
} forEach ["same","distinct","route"];
{ [[_x] call BCT_waitUnitInit,"anchor exercise initialized"] call BCT_assertTrue; } forEach _actors;
{ group (_x select 0) addWaypoint [_x select 3,0]; } forEach _groups;
[[{
	_groups findIf {
		_x params ["_lead","_mates","","_goal"];
		!([_lead,_goal] call BCT_routePlan) || { _mates findIf {
			formLeader _x != _lead || { formationLeader _x != _lead }
		} >= 0 }
	} < 0
},8] call BCT_waitUntil,"leader with both of its original followers"] call BCT_assertTrue;
sleep 2;
call BCB_launchObserve;
{
	private _index = _x;
	isNil {
		{
			_x params ["","_mates","_case"];
			private _u = _mates select _index;
			private _dest = (getPosATL _u) vectorAdd [[14,-14] select _index,0,0];
			private _s = [_u,objNull,false,"request",-1,bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
			[[_s,[_dest,objNull,2,createHashMap]] call bcombat_fnc_cover_dispatch,"move",_case+" admitted"] call BCT_assertEqual;
		} forEach _groups;
	};
	sleep 0.45;
} forEach [0,1];
{
	_x params ["_lead","_mates","_case","","_point"];
	[count formationMembers _lead,1,_case+" split before personal assignment"] call BCT_assertEqual;
	{
		private _first = (_x getVariable ["BCB_issues",[]]) param [0,[]];
		[_first param [0,"none"],"doMove",_case+" first native issue"] call BCT_assertEqual;
		[([_x,"routePeer",[]] call bcombat_fnc_cover_field) param [0,objNull],_lead,
			_case+" direct relationship at issue"] call BCT_assertEqual;
	} forEach _mates;
	if (_case!="route") then { _lead doMove _point; };
} forEach _groups;
sleep 0.5;
call BCB_launchRestore;
{
	_x params ["_lead","_mates","_case","","_point"];
	[[_lead,_point] call BCT_routePlan,_case+" actual leader plan"] call BCT_assertTrue;
	{
		private _marked = [_x,"anchorMove",grpNull] call bcombat_fnc_cover_field;
		[_marked,[group _lead,grpNull] select (_case=="route"),_case+" leader assignment recorded"] call BCT_assertEqual;
	} forEach _mates;
} forEach _groups;
sleep 18;
{
	_x params ["_lead","_mates","_case","","","_turn"];
	{
		[([_x,"holding"] call BCT_ownerEntries) isNotEqualTo [],_case+" follower arrived"] call BCT_assertTrue;
		private _end = ([_x,"released"] call BCT_ownerLastEntry) param [4,"none"];
		[_end,["doFollow self","doFollow anchor"] select (_case=="route"),_case+" return policy"] call BCT_assertEqual;
		[[_x,"anchorMove",grpNull] call bcombat_fnc_cover_field,grpNull,_case+" no active observation"] call BCT_assertEqual;
	} forEach _mates;
	_x pushBack (([_lead]+_mates) apply { getPosATL _x });
	[group _lead,currentWaypoint group _lead] setWaypointPosition [_turn,0];
} forEach _groups;
sleep 20;
{
	_x params ["_lead","_mates","_case","","_point","_turn","_before"];
	private _team = [_lead]+_mates;
	{
		private _goal = [_turn,_point] select (_forEachIndex==0 && { _case!="route" });
		private _gain = ((_before select _forEachIndex) distance2D _goal)-(_x distance2D _goal);
		private _carrier = formLeader _x;
		private _tag = format ["%1 member %2",_case,_forEachIndex];
		diag_log format ["[BCOMBAT_TEST] INFO anchor duty %1 %2 gain %3 plan %4 roster %5",
			clientOwner,_tag,_gain,expectedDestination _carrier,[_team] call BCT_routeRoster];
		[_carrier==formationLeader _x && { [_carrier,_goal] call BCT_routePlan },_tag+" own obligation"] call BCT_assertTrue;
		[_gain>10,_tag+" actual travel"] call BCT_assertTrue;
		[[_x] call BCT_routeClean,_tag+" released state"] call BCT_assertTrue;
	} forEach _team;
} forEach _groups;
[_actors] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_direct_hop = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
bcombat_allow_initiative = _saved select 3;
bcombat_debug_enable = _saved select 4;
