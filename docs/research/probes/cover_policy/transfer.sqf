// Supplemental ownership study. The unchanged transfer suite runs on
// the same worker. Long holds and a stalled probe are fixture delays.
if !([{ !isNil "HC1" && { !isNull HC1 } && { owner HC1 > 2 } }, 15, 0.1] call BCT_waitUntil) exitWith {
	["HC1 not connected"] call BCT_skip;
};
private _hc = owner HC1;
private _settings = [bcombat_degradation_distance,bcombat_debug_enable,bcombat_allow_direct_hop,
	bcombat_allow_halt_cover,bcombat_allow_smoke_grenades,bcombat_allow_initiative];
bcombat_degradation_distance = -1;
bcombat_debug_enable = true;
bcombat_allow_direct_hop = false;
bcombat_allow_halt_cover = false;
bcombat_allow_smoke_grenades = false;
bcombat_allow_initiative = false;
call compile preprocessFileLineNumbers "tests\cover_launch_helpers.sqf";
call compile preprocessFileLineNumbers "tests\cover_waypoint_helpers.sqf";
call compile preprocessFileLineNumbers "bench\helpers.sqf";
private _tracking = !isNil "bcombat_fnc_cover_replan_schedule";
private _hasPeer = !isNil "bcombat_fnc_cover_route_peer";
private _people = [];
private _groups = [];
private _goals = [];
private _pairs = [];
private _make = {
	params ["_base","_solo"];
	private _u = [west,_base] call BCT_spawnUnit;
	private _grp = group _u;
	private _team = [_u];
	if (!_solo) then { _team pushBack (_grp createUnit ["B_Soldier_F",_base vectorAdd [5,-5,0],[],0,"NONE"]); };
	{ _x setDir 0; _x allowDamage false; _x allowFleeing 0; } forEach _team;
	_grp setBehaviour "AWARE";
	_grp setCombatMode "BLUE";
	_groups pushBack _grp;
	_goals pushBack (_base vectorAdd [0,480,0]);
	_people append _team;
	_pairs pushBack _team;
	_u
};
private _leader = [[1010,4480,0],false] call _make;
private _control = [[1770,4480,0],false] call _make;
private _peer = _people select 1;
private _solo = objNull;
private _enemy = objNull;
private _wall = objNull;
if (_tracking) then {
	_solo = [[4210,1450,0],true] call _make;
	[[4960,1450,0],true] call _make;
	_enemy = [east,[4210,1615,0]] call BCT_spawnUnit;
	[_enemy] call BCB_prepUnarmed;
	_enemy disableAI "ALL";
	[_solo] call BCB_prepPassive;
	_solo setUnitPos "UP";
	_solo reveal [_enemy,4];
};
{ [[_x] call BCT_waitUnitInit,"transfer actor ready"] call BCT_assertTrue; } forEach _people;
{ _x addWaypoint [_goals select _forEachIndex,0]; } forEach _groups;
[[{
	_groups findIf { !([leader _x,_goals select (_groups find _x)] call BCT_routePlan) } < 0
		&& { formLeader _peer == _leader && { formationLeader _peer == _leader } }
},8] call BCT_waitUntil,"native plans and a direct follower"] call BCT_assertTrue;
// Both leaders receive the same temporary mission speed cap when
// the follower is the leaver. Otherwise the moving leader can exceed
// the 25 m cohesion limit well before the owner can be transferred.
private _subordinate = CP_transferFollower;
private _holder = [_leader,_peer] select _subordinate;
private _mate = [_peer,_leader] select _subordinate;
if (_subordinate) then {
	{ _x forceSpeed 0; } forEach [_leader,_control];
};
sleep 3;
private _g = group _leader;
private _status = {
	params ["_stage"];
	{
		private _unit = _x;
		diag_log format ["[BCOMBAT_TEST] INFO local state %1 %2 %3", _stage, _forEachIndex, [
			diag_frameNo,time,local _unit, local group _unit,owner _unit,currentCommand _unit,
			getPosATL _unit,getForcedSpeed _unit,_unit checkAIFeature "PATH",
			[_unit] call bcombat_fnc_task_get_name,[_unit,"move"] call bcombat_fnc_owner_holds,
			[_unit,"routePeer",[]] call bcombat_fnc_cover_field,count (_unit getVariable ["bcombat_cover_replan",[]]),
			(group _unit) getVariable ["bcombat_owner_watch",-1],(group _unit) getVariable ["bcombat_cover_blacklist",[]]]];
	} forEach _people;
};
["before"] call _status;
_g setVariable ["CP_subject",_holder];
private _event = _g addEventHandler ["CommandChanged",{
	params ["_g","_cmd"];
	private _who = _g getVariable ["CP_subject",objNull];
	if (isNull _who) exitWith {};
	diag_log format ["[BCOMBAT_TEST] INFO policy edge %1 %2 peer %3 hold %4 state %5",
		diag_frameNo,_cmd,[_who,"routePeer",[]] call bcombat_fnc_cover_field,
		[_who] call bcombat_fnc_cover_owns_stop,(units _g) apply { [currentCommand _x,expectedDestination _x] }];
}];
[[_holder,["ordinary","whole"] select _subordinate,"control"] call BCT_submitCoverLaunch,"route member accepted"] call BCT_assertTrue;
[[{
	currentCommand _holder == "STOP" && { !([_holder] call bcombat_fnc_has_task) }
		&& { [_holder,"move"] call bcombat_fnc_owner_holds }
},14,0.05] call BCT_waitUntil,"real hold on a route"] call BCT_assertTrue;
[[_holder,time + 60,time + 60] call bcombat_fnc_cover_hold_begin,"extend only for transfer"] call BCT_assertTrue;
private _activePeer = {
	(([_holder,"routePeer",[]] call bcombat_fnc_cover_field) param [0,objNull]) == _mate
};
[call _activePeer,_hasPeer,"original named peer at the hold"] call BCT_assertEqual;

if (!isNil "bcombat_fnc_cover_peer_left") then {
	[(_g getVariable ["bcombat_owner_leave",-1]) >= 0,"local departure listener at the real hold"] call BCT_assertTrue;
};
["holding"] call _status;
private _pending = scriptNull;
if (_tracking) then {
	// Renew only after a real veto. Delay the scheduled probe of the
	// resulting task until Local cancels it on the old owner.
	bcombat_allow_direct_hop = true;
	_solo reveal [_enemy,4];
	[[{ [_solo,_enemy] call bcombat_fnc_fresh_contact },3,0.05] call BCT_waitUntil,"eligible contact before the opening"] call BCT_assertTrue;
	(group _solo) setVariable ["CP_solo",_solo];
	(group _solo) addEventHandler ["CommandChanged",{
		params ["_g","_cmd"];
		private _u = _g getVariable ["CP_solo",objNull];
		if (!isNull _u) then {
			diag_log format ["[BCOMBAT_TEST] INFO second command %1", [diag_frameNo,time,_cmd,currentCommand _u,
				expectedDestination _u,(_u getVariable ["bcombat_cover_replan",[]]) param [8,""]]];
		};
	}];
	private _pos = (getPosATL _solo) vectorAdd [-12,0,0];
	_wall = createVehicle ["Land_Stone_8m_F",_pos,[],0,"CAN_COLLIDE"];
	_wall setDir 0;
	_wall setPosATL _pos;
	_solo setVariable ["CP_edit",true];
	call BCT_beginCoverLaunch;
	CP_originalPoll = bcombat_fnc_cover_replan;
	bcombat_fnc_cover_replan = {
		_this params ["_u","_obs"];
		private _opening = _obs select 0;
		private _enemy = _opening select 1;
		diag_log format ["[BCOMBAT_TEST] INFO reconsider state %1",[
			time,diag_frameNo,(_u getVariable ["bcombat_cover_replan",[]]) isEqualRef _obs,
			(_u getVariable ["bcombat_bullet_last_window",[]]) isEqualRef _opening,
			_u getVariable ["bcombat_suppression_time",-1],_opening select 0,
			_u getVariable ["bcombat_suppression_level",0],currentCommand _u,expectedDestination _u,
			count formationMembers _u,_obs select 6,_obs param [8,""],
			[_u] call bcombat_fnc_is_ai_unit,[_u] call bcombat_fnc_is_in_detail_range,
			[_u,_enemy] call bcombat_fnc_search_source_allowed,[_u,_enemy] call bcombat_fnc_fresh_contact,
			[_u] call bcombat_fnc_has_task,[_u] call bcombat_fnc_can_move_to_cover,
			[_u,bcombat_task_prio_cover,"move"] call bcombat_fnc_owner_may_act,
			[_u,_obs] call bcombat_fnc_cover_replan_valid,_u targetKnowledge _enemy]];
		_this call CP_originalPoll;
	};
	CP_originalGuard = bcombat_fnc_cover_launch;
	bcombat_fnc_cover_launch = {
		private _u = _this select 0;
		if (count _this >= 4 && { _u getVariable ["CP_edit",false] }) then {
			_u setVariable ["CP_edit",nil];
			private _grp = group _u;
			[_grp,currentWaypoint _grp] setWaypointPosition [[4010,1610,0],0];
		};
		_this call CP_originalGuard
	};
	isNil {
		_solo setVariable ["bcombat_suppression_level",100];
		[_solo,_enemy,getPosATL _enemy,1] call bcombat_fnc_bullet_incoming;
	};
	[[{ (_solo getVariable ["bcombat_cover_replan",[]]) param [5,false] },0.9,0.02] call BCT_waitUntil,
		"reconsideration confirmed"] call BCT_assertTrue;
	diag_log format ["[BCOMBAT_TEST] INFO second choice %1", [diag_frameNo,time,currentCommand _solo,expectedDestination _solo,
		(_solo getVariable ["bcombat_cover_decision",[]]) param [1,""],[_solo] call BCT_ownerEntries]];
	_solo setVariable ["BCT_launchCase",["ordinary","transfer",{
		params ["_u"];
		_u setVariable ["CP_pending",canSuspend && { (((_u getVariable ["bcombat_task",[]]) select 3) param [9,[]]) isNotEqualTo [] }];
		private _deadline = diag_tickTime + 45;
		if (canSuspend) then { waitUntil { !local _u || { diag_tickTime >= _deadline } }; };
	}]];
	[[{ _solo getVariable ["CP_pending",false] },3,0.03] call BCT_waitUntil,"second probe open on real task"] call BCT_assertTrue;
	_pending = (_solo getVariable ["bcombat_task",[]]) param [0,scriptNull];
	[[_solo,"move"] call bcombat_fnc_owner_holds,"no premature renewed claim"] call BCT_assertFalse;
};
private _lastPeer = false;
private _lastToken = false;
private _lastStop = false;
// The leader can reach the HC seconds before the partner. The fixture
// maintains the same mission cap on both leaders until the pair arrives,
// then gives back the value observed on the receiving machine.
CP_caps = nil;
if (_subordinate) then {
	[[_leader,_control,_holder,_people select 3],{
		params ["_left","_right","_a","_b"];
		private _deadline = diag_tickTime + 42;
		private _v = [-99,-99];
		waitUntil {
			{
				if (local _x && { (_v select _forEachIndex) == -99 }) then {
					_v set [_forEachIndex,getForcedSpeed _x];
					_x forceSpeed 0;
				};
			} forEach [_left,_right];
			([_left,_right,_a,_b] findIf { !local _x } < 0) || { diag_tickTime >= _deadline }
		};
		{ if (local _x && { (_v select _forEachIndex) >= -1 }) then { _x forceSpeed (_v select _forEachIndex); }; } forEach [_left,_right];
		CP_caps = _v;
		publicVariableServer "CP_caps";
	}] remoteExec ["spawn",_hc];
};
CP_unwatch = bcombat_fnc_owner_unwatch_group;
bcombat_fnc_owner_unwatch_group = {
	private _group = _this select 0;
	private _before = _group getVariable ["bcombat_owner_watch",-1];
	_this call CP_unwatch;
	if (_before >= 0) then {
		diag_log format ["[BCOMBAT_TEST] INFO departing watch %1",[
			_group,diag_frameNo,time,local _group,{ local _x } count units _group,_before,_group getVariable ["bcombat_owner_watch",-1]]];
	};
};
["request"] call _status;
private _at = time;
{ [_x setGroupOwner _hc,"initiate server to HC transfer"] call BCT_assertTrue; } forEach _groups;
[[{
	if (local _holder) then { _lastPeer = call _activePeer; _lastStop = [_holder] call bcombat_fnc_cover_owns_stop; };
	if (_tracking && { local _solo }) then { _lastToken = !isNil { _solo getVariable "bcombat_cover_replan" } && { !scriptDone _pending }; };
	_people findIf { local _x || { owner _x != _hc } } < 0
},38,0.03] call BCT_waitUntil,"all original members arrived on HC"] call BCT_assertTrue;
diag_log format ["[BCOMBAT_TEST] INFO policy transfer %1 s, last local peer %2, renewed probe %3",time - _at,_lastPeer,_lastToken];
["received"] call _status;
[_lastStop,"the original cover hold survived until the locality change"] call BCT_assertTrue;
[_lastPeer,_hasPeer,"last local peer evidence"] call BCT_assertEqual;
[_lastToken,_tracking,"last local renewed probe"] call BCT_assertEqual;
if (_tracking) then {
	bcombat_fnc_cover_launch = CP_originalGuard;
	bcombat_fnc_cover_replan = CP_originalPoll;
	CP_originalGuard = nil;
	CP_originalPoll = nil;
	call BCT_endCoverLaunch;
	[[{ scriptDone _pending },4] call BCT_waitUntil,"old renewal ended"] call BCT_assertTrue;
	deleteVehicle _enemy;
};
private _noBorrow = {
	_people findIf {
		!isNil { _x getVariable "bcombat_cover_replan" } || { [_x] call bcombat_fnc_has_task }
			|| { ([_x,"routePeer",[]] call bcombat_fnc_cover_field) isNotEqualTo [] }
			|| { [_x,"move"] call bcombat_fnc_owner_holds }
	} < 0
};
[[{ call _noBorrow && { _groups findIf {
	!isNil { _x getVariable "bcombat_owner_watch" } || { !isNil { _x getVariable "bcombat_owner_leave" } }
			|| { (_x getVariable ["bcombat_cover_blacklist",[]]) isNotEqualTo [] }
} < 0 } },6] call BCT_waitUntil,"old owner dropped all evidence, watches and reservations"] call BCT_assertTrue;

["dropped"] call _status;
bcombat_fnc_owner_unwatch_group = CP_unwatch;
CP_unwatch = nil;
if (_subordinate) then {
	[[{ !isNil "CP_caps" },8] call BCT_waitUntil,"both leaders reported their original local cap"] call BCT_assertTrue;
	if (!isNil "CP_caps") then { [CP_caps,[-1,-1],"neither leader inherited a server cap"] call BCT_assertEqual; };
};
CP_caps = nil;
CP_hcAnswer = nil;
[[_pairs],{
	params ["_teams"];
	private _people = [];
	{ _people append _x; } forEach _teams;
	private _until = diag_tickTime + 10;
	waitUntil {
		_people findIf { !local _x || { !local group _x } || { !(_x getVariable ["bcombat_init_done",false]) } } < 0
		|| { diag_tickTime >= _until }
	};
	private _result = [];
	private _state = {
		_people apply {
			[local _x && { local group _x } && { isNil { _x getVariable "bcombat_cover_replan" } }
				&& { !([_x] call bcombat_fnc_has_task) } && { !([_x,"move"] call bcombat_fnc_owner_holds) }
				&& { ([_x,"routePeer",[]] call bcombat_fnc_cover_field) isEqualTo [] }
				&& { isNil { (group _x) getVariable "bcombat_owner_leave" } }
				&& { ((group _x) getVariable ["bcombat_cover_blacklist",[]]) isEqualTo [] }
				&& { getForcedSpeed _x == -1 } && { _x checkAIFeature "MOVE" } && { _x checkAIFeature "PATH" },
				currentCommand _x, getPosATL _x]
		}
	};
	private _initial = call _state;
	private _turnPlan = [];
	private _target = [];
	{
		private _g = group (_x select 0);
		private _point = (getPosATL (_x select 0)) vectorAdd [-600,120,0];
		[_g,currentWaypoint _g] setWaypointPosition [_point,0];
		_turnPlan pushBack [currentWaypoint _g,waypointPosition [_g,currentWaypoint _g],_point];
		{ _target pushBack [getPosATL _x,_point]; } forEach _x;
	} forEach _teams;
	private _measure = {
		private _progress = [];
		{
			private _unit = _x;
			(_target select _forEachIndex) params ["_from","_dest"];
			private _parent = formLeader _unit;
			private _goal = if (isNull _parent) then { [] } else { expectedDestination _parent };
			private _ok = !isNull _parent && { _parent == formationLeader _unit } && { currentCommand _parent == "MOVE" }
				&& { (_goal param [1,""]) == "LEADER PLANNED" } && { (_goal select 0) distance2D _dest < 0.15 };
			_progress pushBack [_ok,(_from distance2D _dest) - (_unit distance2D _dest),currentCommand _unit,
				_people find _parent,_people find formationLeader _unit,_goal];
		} forEach _people;
		_progress
	};
	sleep 20;
	private _early = call _measure;
	sleep 42;
	private _late = call _measure;
	private _before = _people apply { getPosATL _x };
	{ _x doMove ((getPosATL _x) vectorAdd [0,-80,0]); } forEach _people;
	sleep 12;
	{
		private _from = _before select _forEachIndex;
		private _goal = _from vectorAdd [0,-80,0];
		private _dest = expectedDestination _x;
		private _personal = currentCommand _x == "MOVE" && { (_dest param [1,""]) == "LEADER PLANNED" }
			&& { (_dest select 0) distance2D _goal < 0.15 };
		_result pushBack [_personal,80 - (_x distance2D _goal)];
	} forEach _people;
	CP_hcAnswer = [_initial,_early,_late,_result,call _state,_turnPlan];
	publicVariableServer "CP_hcAnswer";
}] remoteExec ["spawn",_hc];
[[{ !isNil "CP_hcAnswer" },102,0.1] call BCT_waitUntil,"HC reported both edits"] call BCT_assertTrue;
if (!isNil "CP_hcAnswer") then {
	CP_hcAnswer params ["_before","_early","_late","_personal","_after","_goals"];
	diag_log format ["[BCOMBAT_TEST] INFO policy HC goals %1",_goals];
	[count _before,count _people,"all original actors"] call BCT_assertEqual;
	{
		private _idx = _forEachIndex;
		private _route = [_early select _idx,_late select _idx];
		private _point = _personal select _idx;
		diag_log format ["[BCOMBAT_TEST] INFO policy HC member %1 initial %2 turn %3 point %4 final %5",
			_idx,_x,_route,_point,_after select _idx];
		[_x select 0,"no borrowed state on new owner"] call BCT_assertTrue;
		[(_point select 0) && { (_point select 1) > 10 },"actual travel on replacement mission Move"] call BCT_assertTrue;
		[(_after select _idx) select 0,"no delayed start on HC"] call BCT_assertTrue;
	} forEach _before;
};
CP_hcAnswer = nil;
{ [_x setGroupOwner 2,"return group to server"] call BCT_assertTrue; } forEach _groups;
[[{ _people findIf { !local _x || { !local group _x } || { !(_x getVariable ["bcombat_init_done",false]) } } < 0 },
	36,0.1] call BCT_waitUntil,"server owns the original roster again"] call BCT_assertTrue;
["back"] call _status;
[_groups findIf { !isNil { _x getVariable "bcombat_owner_leave" } },-1,"no departure listener restored on return"] call BCT_assertEqual;
[call _noBorrow,"no revival after round trip"] call BCT_assertTrue;
if (_subordinate) then { { _x forceSpeed -1; } forEach [_leader,_control]; };
_g removeEventHandler ["CommandChanged",_event];
[_people + [_wall]] call BCT_cleanup;
bcombat_degradation_distance = _settings select 0;
bcombat_debug_enable = _settings select 1;
bcombat_allow_direct_hop = _settings select 2;
bcombat_allow_halt_cover = _settings select 3;
bcombat_allow_smoke_grenades = _settings select 4;
bcombat_allow_initiative = _settings select 5;
