// One soldier has actually returned with doFollow self. The partner has
// a mission STOP, no active detour and no evidence to lend. Use the same
// incoming dispatch, first-issue checks and real travel for both walks.
// Supply the two selected points directly. This is an executor check.
// The live comparisons retain the real danger and utility decisions.
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
call compile preprocessFileLineNumbers "bench\launch_observe.sqf";
private _saved = [bcombat_degradation_distance,bcombat_allow_direct_hop,bcombat_allow_halt_cover,bcombat_debug_enable];
bcombat_degradation_distance = -1;
bcombat_allow_direct_hop = false;
bcombat_allow_halt_cover = false;
bcombat_debug_enable = true;
private _cases = [];
// Keep the actual registration and record the transition through self-follow.
BCT_returnWatch = {
	params ["_group","_cmd","_where"];
	private _u = _group getVariable ["BCT_watchSoldier",objNull];
	if (isNull _u) exitWith {};
	private _note = [_u,"recentRoute",[]] call bcombat_fnc_cover_field;
	diag_log format ["[BCOMBAT_TEST] INFO return input %1",[
		clientOwner, diag_frameNo,time, _group getVariable "BCT_watchRole",_where,_cmd,
		currentCommand _u,expectedDestination _u,_note param [5,-1],
		_group getVariable ["bcombat_owner_watch",-1],_group getVariable ["bcombat_owner_leave",-1],
		local _group, local _u, isNull objectParent _u, count formationMembers _u,
		[_u,"move"] call bcombat_fnc_owner_holds
	]];
};
BCT_originalCommand = bcombat_fnc_owner_on_command_changed;
bcombat_fnc_owner_on_command_changed = {
	_this params ["_group",["_cmd",""]];
	[_group,_cmd,"before"] call BCT_returnWatch;
	_this call BCT_originalCommand;
	[_group,_cmd,"after"] call BCT_returnWatch;
};
private _actors = [];
{
	private _base = [1250 + 2800*(_forEachIndex mod 3),1050 + 2700*floor (_forEachIndex/3),0];
	private _u = [west,_base] call BCT_spawnUnit;
	private _p = (group _u) createUnit ["B_Soldier_F",_base vectorAdd [5,-5,0],[],0,"NONE"];
	(group _u) setBehaviour "AWARE";
	group _u setVariable ["BCT_watchSoldier",_u];
	group _u setVariable ["BCT_watchRole",_x];
	_actors append [_u,_p];
	private _goal = _base vectorAdd [0,500,0];
	private _point = [_goal,_goal vectorAdd [170,0,0]] select (_x == "distinct");
	_cases pushBack [_u,_p,_x,_goal,_point,_base vectorAdd [-380,125,0]];
} forEach ["route","immediate","next","same","distinct","leave","expire","cancel","late"];
{ [[_x] call BCT_waitUnitInit,"recent route subject"] call BCT_assertTrue; } forEach _actors;
{ group (_x select 0) addWaypoint [_x select 3,0]; } forEach _cases;
[[{
	_cases findIf {
		_x params ["_u","_p","","_goal"];
		!([_u,_goal] call BCT_routePlan) || { formLeader _p != _u || { formationLeader _p != _u } }
	} < 0
},8] call BCT_waitUntil,"initial paired native plans"] call BCT_assertTrue;
sleep 2;
private _offer = {
	params ["_u"];
	private _goal = (getPosATL _u) vectorAdd [12,0,0];
	private _s = [_u,objNull,true,"incoming fire",-1,bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
	([_s,[_goal,objNull,0,createHashMap]] call bcombat_fnc_cover_dispatch) == "move"
};
private _release = {
	params ["_u"];
	[[_u,time-1,time-1] call bcombat_fnc_cover_hold_begin,"end a real hold"] call BCT_assertTrue;
	[_u] call bcombat_fnc_task_rejoin;
};
private _held = {
	params ["_u"];
	currentCommand _u == "STOP" && { !([_u] call bcombat_fnc_has_task) }
		&& { [_u] call bcombat_fnc_cover_owns_stop }
};
private _recent = {
	params ["_u"];
	([_u,"recentRoute",[]] call bcombat_fnc_cover_field) isNotEqualTo []
};
call BCB_launchObserve;
isNil { { [[_x select 0] call _offer,"initial walk admitted"] call BCT_assertTrue; } forEach _cases; };
[[{ _cases findIf { !([_x select 0] call _held) } < 0 },14,0.05] call BCT_waitUntil,
	"arrived at the first hold"] call BCT_assertTrue;
{
	_x params ["_u","_p"];
	[[_u,"routeGroup",grpNull] call bcombat_fnc_cover_field,group _u,"shared first departure"] call BCT_assertEqual;
	[[_u,time+30,time+30] call bcombat_fnc_cover_hold_begin,"extend until return"] call BCT_assertTrue;
	doStop _p;
} forEach _cases;
sleep 0.4;
private _start = -1;
isNil {
	_start = time;
	{
		_x params ["_u","_p","_case","","_point"];
		[_u] call _release;
		[group _u,"","returned"] call BCT_returnWatch;
		diag_log format ["[BCOMBAT_TEST] INFO recent return %1 %2 initial %3 pending %4",
			clientOwner,_case,currentCommand _u,[_u] call _recent];
		[[_u,"move"] call bcombat_fnc_owner_holds,"return is not a claim"] call BCT_assertFalse;
		if (_case == "immediate") then { _u doMove _point; };
		if (_case == "next") then {
			[{ (_this select 0) doMove (_this select 1); },[_u,_point]] call CBA_fnc_execNextFrame;
		};
	} forEach _cases;
};
sleep 0.45;
{
	_x params ["_u","_p","_case","","_point"];
	if (_case == "leave") then {
		[_p] joinSilent (createGroup [west,true]);
		[[_u] call _recent,"partner departure removes observation immediately"] call BCT_assertFalse;
	};
	if (_case in ["leave","same","distinct"]) then { _u doMove _point; };
} forEach _cases;
sleep 0.45;
{
	_x params ["_u","_p","_case","","_point"];
	if (_case == "leave") then { [_p] joinSilent group _u; doStop _p; };
	[[_u,_point] call BCT_routePlan && { count formationMembers _u == 1 },_case + " isolated plan"] call BCT_assertTrue;
	[[_u] call _recent,_case in ["route","cancel","expire","late"],_case + " observation before choice"] call BCT_assertEqual;
} forEach _cases;
sleep 0.3;
isNil {
	{
		_x params ["_u","","_case","","_point"];
		if (_case == "expire") then { continue };
		if (_case == "late") then {
			_u setVariable ["BCT_recentPoint",_point];
			_u setVariable ["BCT_launchCase",["ordinary",_case,{
				params ["_u"];
				_u doMove (_u getVariable "BCT_recentPoint");
				_u setVariable ["BCT_during",true];
				sleep 0.15;
			}]];
		};
		[[_u] call _offer,_case + " second walk admitted"] call BCT_assertTrue;
		if (_case == "cancel") then { [_u] call bcombat_fnc_task_clear; };
	} forEach _cases;
};
private _walks = _cases select { !((_x select 2) in ["expire","cancel","late"]) };
[[{ _walks findIf { !([_x select 0] call _held) } < 0 },14,0.05] call BCT_waitUntil,
	"second physical arrivals"] call BCT_assertTrue;
{
	_x params ["_u","","_case"];
	[[_u] call _recent,_case + " observation consumed"] call BCT_assertFalse;
	[[_u,"routeGroup",grpNull] call bcombat_fnc_cover_field,[grpNull,group _u] select (_case == "route"),
		_case + " independent second obligation"] call BCT_assertEqual;
	[_u] call _release;
	[[_u] call _recent,_case + " no renewal chain"] call BCT_assertFalse;
} forEach _walks;
call BCB_launchRestore;
[[{ time > _start + 10.5 },12] call BCT_waitUntil,"bounded lifetime elapsed"] call BCT_assertTrue;
{
	_x params ["_u","_p","_case","","","_turn"];
	private _once = _case in ["cancel","expire","late"];
	[count (_u getVariable ["BCB_issues",[]]),[2,1] select _once,_case + " genuine travel count"] call BCT_assertEqual;
	if (_case == "late") then { [_u getVariable ["BCT_during",false],"real intervention during scheduled probe"] call BCT_assertTrue; };
	[[_u] call _recent,_case + " no observation after deadline"] call BCT_assertFalse;
	[_u getVariable ["bcombat_task",[]],[],_case + " no pending task"] call BCT_assertEqual;
	_x pushBack [getPosATL _u,getPosATL _p];
	[group _u,currentWaypoint group _u] setWaypointPosition [_turn,0];
} forEach _cases;
sleep 20;
{
	_x params ["_u","_p","_case","","_point","_turn","_from"];
	private _goal = [_point,_turn] select (_case in ["route","expire","cancel"]);
	private _gain = ((_from select 0) distance2D _goal) - (_u distance2D _goal);
	private _drift = _p distance2D (_from select 1);
	diag_log format ["[BCOMBAT_TEST] INFO recent duty %1 %2 leader %3 movement %4 partner %5 drift %6",
		clientOwner,_case,_gain,[currentCommand _u,expectedDestination _u,_goal],currentCommand _p,_drift];
	[[_u,_goal] call BCT_routePlan && { _gain > 10 },_case + " actual leader assignment"] call BCT_assertTrue;
	[currentCommand _p == "STOP" && { _drift < 1 },_case + " original partner STOP"] call BCT_assertTrue;
	{ [[_x] call BCT_routeClean,_case + " movement cleaned"] call BCT_assertTrue; } forEach [_u,_p];
} forEach _cases;
bcombat_fnc_owner_on_command_changed = BCT_originalCommand;
BCT_originalCommand = nil;
BCT_returnWatch = nil;
[_actors] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_allow_direct_hop = _saved select 1;
bcombat_allow_halt_cover = _saved select 2;
bcombat_debug_enable = _saved select 3;
