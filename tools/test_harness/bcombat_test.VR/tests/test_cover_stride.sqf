// Give the order while the first animation is actually playing. The
// original MOVE can still be visible under a whole hop or an opening leg.
// Keep every method miss distinct from obeying the later instruction.
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
call compile preprocessFileLineNumbers "bench\launch_observe.sqf";
private _saved = [bcombat_degradation_distance,bcombat_debug_enable,bcombat_allow_direct_hop,
	bcombat_allow_halt_cover,bcombat_allow_initiative];
bcombat_degradation_distance = -1;
bcombat_debug_enable = true;
bcombat_allow_direct_hop = true;
bcombat_allow_halt_cover = false;
bcombat_allow_initiative = false;
private _pairs = [];
private _actors = [];
{
	private _i = _forEachIndex;
	private _base = [1530+1900*(_i mod 4),2450+3650*floor (_i/4),0];
	private _u = [west,_base] call BCT_spawnUnit;
	private _p = (group _u) createUnit ["B_Soldier_F",_base vectorAdd [5,-5,0],[],0,"NONE"];
	{ _x disableAI "AUTOCOMBAT"; _x setUnitPos "UP"; _x setDir 0; } forEach [_u,_p];
	group _u setBehaviour "AWARE";
	group _u setCombatMode "BLUE";
	_actors append [_u,_p];
	private _method = ["whole","partial"] select (_i>=4);
	_pairs pushBack [_u,_p,_method,_x,_base vectorAdd [0,510,0],_base vectorAdd [-400,110,0],createHashMap];
} forEach ["personal","team","steady","refresh","personal","team","steady","refresh"];
{ [[_x] call BCT_waitUnitInit,"cover stride actor initialized"] call BCT_assertTrue; } forEach _actors;
{ group (_x select 0) addWaypoint [_x select 4,0]; } forEach _pairs;
private _ready = time;
[[{
	time-_ready>3 && { _pairs findIf {
		_x params ["_u","_p","","","_goal"];
		!([_u,_goal] call BCT_routePlan) || { vectorMagnitude velocity _u < 1 }
			|| { formLeader _p != _u || { formationLeader _p != _u } }
	} < 0 }
},12,0.05] call BCT_waitUntil,"running leaders with a direct follower"] call BCT_assertTrue;
call BCB_launchObserve;
private _begin = time;
isNil {
	_begin = time;
	{
		_x params ["_u","","_method","_case"];
		private _opening = _method=="partial";
		private _target = (getPosATL _u) vectorAdd [0,[8,19] select _opening,0];
		_target set [2,0];
		_u setVariable ["BCT_launchCase",[_method,"control",{}]];
		private _trigger = ["request","incoming fire"] select _opening;
		private _s = [_u,objNull,false,_trigger,0,bcombat_task_prio_cover] call bcombat_fnc_cover_situation;
		[[_s,[_target,objNull,2,createHashMap]] call bcombat_fnc_cover_dispatch,"move",
			_method+" "+_case+" admitted"] call BCT_assertEqual;
	} forEach _pairs;
};
[[{
	isNil {
		{
			_x params ["_u","_p","_method","_case","_goal","","_state"];
			if ("played" in _state) then { continue };
			private _hop = _u getVariable ["bcombat_hop",createHashMap];
			if (!([_u] call bcombat_fnc_hop_active) || { (_hop get "animAt") < 0 }
				|| { (_hop get "braking") != "" } || { (_hop get "moveOff") != 0 }
				|| { (_hop get "ownMoveDest") isNotEqualTo [] }
				|| { (_hop get "moveL") != toLowerANSI animationState _u }) then {
				_state deleteAt "from";
				continue
			};
			if !("from" in _state) then { _state set ["from",getPosATL _u]; };
			private _call = (_u getVariable ["BCB_issues",[]]) param [0,[]];
			if ((_call param [0,""]) != "hop") then { continue };
			private _end = _call select 3;
			private _remaining = _u distance2D _end;
			private _stride = ((_state get "from") distance2D _end)-_remaining;
			if (_stride < 1 || { ((_call select 2) distance2D _end)-_remaining < 2 }) then { continue };
			_state set ["played",true];
			diag_log format ["[BCOMBAT_TEST] INFO playing %1 %2 %3 time %4 stride %5 first %6",
				clientOwner,_method,_case,time-_begin,_stride,_call];
			switch (_case) do {
				case "personal": { _u doMove _goal; };
				case "team": { [_u,_p] doMove _goal; };
				case "refresh": { [group _u,currentWaypoint group _u] setWaypointPosition [_goal,0]; };
			};
		} forEach _pairs;
	};
	_pairs findIf { !("played" in (_x select 6)) } < 0
},3,0.025] call BCT_waitUntil,"all eight stride interventions reached"] call BCT_assertTrue;
sleep 5;
call BCB_launchRestore;
{
	_x params ["_u","","_method","_case","","","_state"];
	private _tag = _method+" "+_case;
	["played" in _state,_tag+" requested animation playing with real approach"] call BCT_assertTrue;
	private _attempt = (_u getVariable ["BCB_issues",[]]) param [0,[]];
	[_attempt param [0,"none"],"hop",_tag+" hop issued first"] call BCT_assertEqual;
	[(_u getVariable ["BCT_launchSeen",[]]) param [1,"missing"],"",_tag+" intended probe passed"] call BCT_assertEqual;
	private _stop = ([_u,"abandoned"] call BCT_ownerLastEntry) param [5,""];
	private _replaced = _case in ["personal","team"];
	[_stop=="order replaced",_replaced,_tag+" interrupt only on replacement"] call BCT_assertEqual;
	if (_replaced) then {
		[[_u,"move"] call bcombat_fnc_owner_holds,_tag+" relinquished after replacement"] call BCT_assertFalse;
		[[_u] call bcombat_fnc_cover_moving,_tag+" ended the task"] call BCT_assertFalse;
	};
} forEach _pairs;
sleep 12;
{
	_x params ["_u","_p","","","","_turn"];
	_x pushBack [getPosATL _u,getPosATL _p];
	[group _u,currentWaypoint group _u] setWaypointPosition [_turn,0];
} forEach _pairs;
sleep 18;
{
	_x params ["_u","_p","_method","_case","_goal","_turn","","_before"];
	{
		private _fixed = _case=="team" || { _case=="personal" && { _x==_u } };
		private _spot = [_turn,_goal] select _fixed;
		private _gain = ((_before select _forEachIndex) distance2D _spot)-(_x distance2D _spot);
		private _parent = formLeader _x;
		private _tag = format ["%1 %2 member %3",_method,_case,_forEachIndex];
		diag_log format ["[BCOMBAT_TEST] INFO stride end %1 %2 gain %3 plan %4 roster %5",
			clientOwner,_tag,_gain,expectedDestination _parent,[[_u,_p]] call BCT_routeRoster];
		[_parent==formationLeader _x && { [_parent,_spot] call BCT_routePlan },_tag+" current plan"] call BCT_assertTrue;
		[_gain>10,_tag+" physical progress"] call BCT_assertTrue;
		[[_x] call BCT_routeClean,_tag+" clean movement"] call BCT_assertTrue;
	} forEach [_u,_p];
} forEach _pairs;
[_actors] call BCT_cleanup;
bcombat_degradation_distance = _saved select 0;
bcombat_debug_enable = _saved select 1;
bcombat_allow_direct_hop = _saved select 2;
bcombat_allow_halt_cover = _saved select 3;
bcombat_allow_initiative = _saved select 4;
